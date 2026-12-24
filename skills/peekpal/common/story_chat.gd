# What a story knows about one chat, the same for every agent: recent messages, state and counts.
# An agent extends this with a reader of its log format, and its live reader returns that from story_chat().
# Only the scan worker builds it. No raw conversation goes into the activity timeline.
extends RefCounted
const DAY := 86400
const MIB := 1048576
var entries := []
var index := {}
var turn := ""
var state := ""
var changed := 0.0
var updated := ""
var partial := false
var earlier := false
var serial := 0
var size := 0
var commands := {}
var edits := {}
var calls := {}
var strip := RegEx.create_from_string(r"""\x1b\[[0-?]*[ -/]*[@-~]|[\x00-\x08\x0b-\x1f\x7f-\x9f\x{202a}-\x{202e}\x{2066}-\x{2069}]""")

func text_of(content, user: bool) -> String:
	var lines := PackedStringArray()
	if content is String: lines.append(content)
	elif content is Array:
		for part in content:
			if not part is Dictionary: continue
			if part.get("type") in ["Text","text","input_text","output_text"] and part.get("text") is String:
				lines.append(part.text)
			elif user and part.get("type") in ["image","local_image","input_image"]:
				lines.append("[Image attached]")
	return strip.sub("\n".join(lines).replace("\r\n","\n").replace("\r","\n"),"",true)

func discard(entry: Dictionary) -> void:
	entries.erase(entry)
	size -= entry.bytes
	for key in entry.keys_used:
		if is_same(index.get(key),entry): index.erase(key)
	earlier = true

func write(kind: String, content, origin: String, id, date: float, fresh: bool) -> void:
	var key := origin + ":" + str(id) if id is String and id != "" else ""
	var entry: Dictionary = index.get(key,{})
	if origin == "assistant" and (kind == "" or content == null):
		if not entry.is_empty(): discard(entry)
		return
	var text := text_of(content,kind == "user")
	if kind != "tool" and text.strip_edges() == "":
		if origin == "assistant" and not entry.is_empty(): discard(entry)
		return
	var first := text
	if kind == "user" and content is Array:
		for part in content:
			if part is Dictionary and part.get("type") in ["Text","text","input_text","output_text"] and part.get("text") is String and part.text.strip_edges() != "":
				first = text_of(part.text,true)
				break
	if kind == "user" and entry.is_empty() and not entries.is_empty():
		var last: Dictionary = entries.back()
		if last.turn == turn and last.kind == kind and not origin in last.sources and (last.text == text or last.first == first):
			entry = last
	if entry.is_empty():
		serial += 1
		entry = {"id":serial,"turn":turn,"date":date,"sources":[],"keys_used":[],"bytes":0,"prior":""}
		entries.append(entry)
	if origin != "item" and "item" in entry.sources: text = entry.text
	if not fresh: entry.prior = text
	if key != "":
		index[key] = entry
		if not key in entry.keys_used: entry.keys_used.append(key)
	if not origin in entry.sources: entry.sources.append(origin)
	size -= entry.bytes
	entry.merge({"kind":kind,"text":text,"first":first,"bytes":text.to_utf8_buffer().size()},true)
	size += entry.bytes
	while entries.size() > 500 or size > 4*MIB: discard(entries.front())

# A new turn. Keys of the last one can come back, so they are forgotten.
func open(id: String) -> void:
	turn = id
	state = "active"
	index.clear()
	calls.clear()
	commands = {"passed":0,"failed":0}
	edits = commands.duplicate()

# One row of the log. Each agent's reader translates its own format into open, write, state and counts.
func consume(_row: Dictionary, _fresh: bool) -> void: pass

func gap() -> void:
	earlier = true
	partial = true

func read(file: FileAccess, start: int, end: int, cursor: int, budget: int) -> int:
	var offset := maxi(start,end-mini(8*MIB,budget))
	file.seek(offset)
	var data := file.get_buffer(end-offset)
	var at := 0
	if offset > start:
		earlier = true
		at = data.find(10)+1
		if at == 0: return data.size()
	while at < data.size():
		var stop := data.find(10,at)
		if stop == -1: break
		var json := JSON.new()
		if stop-at > 2*MIB or json.parse(data.slice(at,stop).get_string_from_utf8()) != OK or not json.data is Dictionary:
			gap()
		else: consume(json.data, offset+stop+1 > cursor)
		at = stop+1
	return data.size()

func digest(number: int, now: float, initial: bool, budget: int, owners: Array) -> Dictionary:
	if turn == "" or changed > now or now-changed > DAY: return {}
	while not entries.is_empty() and entries.front().date < now-DAY: discard(entries.front())
	var visible := 0
	var recent := {}
	var fresh := {}
	var nonprogress := []
	for e in entries:
		if e.kind == "tool": continue
		visible += 1
		recent[e.kind] = e
		e.appended = (e.turn == turn and state == "active") if initial else e.text != e.prior
		if e.appended:
			fresh[e.kind] = e
			if e.kind != "progress": nonprogress.push_front(e)
	if initial and fresh.is_empty(): return {}
	var selected := {}
	var choices := [fresh.get("user"),fresh.get("answer"),recent.get("user"),recent.get("answer")]
	choices.append_array(nonprogress.slice(0,6))
	choices.append(fresh.get("progress"))
	for e in choices:
		if e == null or selected.has(e.id): continue
		var msg := {"id":e.id,"appended":e.appended,"kind":e.kind,"text":e.text}
		if e.text.length() > 1000:
			msg.text = e.text.left(750)+"\n[…excerpt shortened…]\n"+e.text.right(250)
			msg.shortened = true
		msg.text = preload("res://common/story.gd").redact(msg.text,owners)
		var cost := JSON.stringify(msg,"",false).to_utf8_buffer().size()
		if cost > budget: continue
		budget -= cost
		selected[e.id] = msg
	var messages := selected.values()
	messages.sort_custom(func(a,b): return a.id < b.id)
	var status := "unknown" if state == "active" and (now-changed > 30 or partial) else state
	var chat := {"session":number,"state":status,"updatedAt":updated,"commands":commands,"edits":edits}
	chat.merge(details())
	chat.merge({"historyIncomplete":partial or earlier,"omittedMessages":visible-messages.size(),"messages":messages})
	return {"remaining":budget,"chat":chat}

# Counts that only some agents record.
func details() -> Dictionary: return {}
