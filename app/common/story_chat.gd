# What a story knows about one chat, the same for every agent: recent messages, state and counts.
# An agent's log fills it, on the scan worker. It stays in memory, a day at most.
extends RefCounted
const DAY := 86400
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
var files := {} # For an agent that records them.
var oldest := 0.0
var said := 0 # Grows with every new or changed message.
var now := 0.0 # The time of the row being read. Rows without one are no part of a story.
var stamp := ""
var strip := RegEx.create_from_string(r"""\x1b\[[0-?]*[ -/]*[@-~]|[\x00-\x08\x0b-\x1f\x7f-\x9f\x{202a}-\x{202e}\x{2066}-\x{2069}]""")

func is_text(part: Dictionary) -> bool: return str(part.get("type")).to_lower().ends_with("text") and part.get("text") is String

func text_of(content, user: bool) -> String:
	var lines := PackedStringArray()
	if content is String: lines.append(content)
	elif content is Array:
		for part in content:
			if not part is Dictionary: continue
			if is_text(part):
				lines.append(part.text)
			elif user and str(part.get("type")).ends_with("image"):
				lines.append("[Image attached]")
	return strip.sub("\n".join(lines).replace("\r\n","\n").replace("\r","\n"),"",true)

func discard(entry: Dictionary) -> void:
	entries.erase(entry)
	size -= entry.bytes
	for key in entry.keys_used:
		if is_same(index.get(key),entry): index.erase(key)
	earlier = true

func clock(at: float, text: String) -> void:
	now = at
	stamp = text

func touch() -> void:
	if turn == "" or now <= 0 or now < changed: return
	changed = now
	updated = stamp.left(19)+"."+stamp.substr(20,3).trim_suffix("Z").rpad(3,"0")+"Z"

func count(kind: String, ok: bool) -> void:
	if turn == "": return # Work before the first message that was read.
	var totals = {"command":commands,"edit":edits}.get(kind)
	if totals != null: totals["passed" if ok else "failed"] += 1

# A story has been asked for. What is said from here on is new.
func mark() -> void:
	for e in entries: e.prior = e.text

func forget(before: float) -> void:
	oldest = before
	while not entries.is_empty() and entries.front().date < before: discard(entries.front())

# The same message can arrive from several places in a log, each an origin. The words of "full" win.
func write(kind: String, content, origin: String, id, original := "") -> void:
	if turn == "" or now <= 0: return
	if now < oldest:
		earlier = true
		return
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
			if part is Dictionary and is_text(part) and part.text.strip_edges() != "":
				first = text_of(part.text,true)
				break
	if kind == "user" and entry.is_empty() and not entries.is_empty():
		var last: Dictionary = entries.back()
		if last.turn == turn and last.kind == kind and not origin in last.sources and (last.text == text or last.first == first):
			entry = last
	if entry.is_empty():
		serial += 1
		entry = {"id":serial,"turn":turn,"date":now,"sources":[],"keys_used":[],"bytes":0,"prior":"","text":""}
		entries.append(entry)
	if origin != "full" and "full" in entry.sources: text = entry.text
	if kind != "tool" and text != entry.text: said += 1
	if key != "":
		index[key] = entry
		if not key in entry.keys_used: entry.keys_used.append(key)
	if not origin in entry.sources: entry.sources.append(origin)
	size -= entry.bytes
	if origin == "assistant": entry.original = original
	entry.merge({"kind":kind,"text":text,"first":first,"bytes":text.to_utf8_buffer().size()},true)
	size += entry.bytes
	while entries.size() > 500 or size > 4194304: discard(entries.front())

# A new turn. Keys of the last one can come back, so they are forgotten.
func open(id: String) -> void:
	turn = id
	state = "active"
	index.clear()
	commands = {"passed":0,"failed":0}
	edits = commands.duplicate()

func gap() -> void:
	earlier = true
	partial = true

# The question an answer ends with. A small model turns it into a statement, so it is taken as it is.
static var stops := RegEx.create_from_string(r"[.!?](?=\s)|[。！？]")
static func question(text: String) -> String:
	var line := text.strip_edges().split("\n")[-1].rstrip("*_\"”’) ")
	if not (line.ends_with("?") or line.ends_with("？")): return ""
	var before := stops.search_all(line.left(-1))
	line = line.substr(before[-1].get_end() if not before.is_empty() else 0).lstrip("*_->\"“ ")
	return line if line.length() <= 160 else "" # Too long for a headline.

func digest(number: int, time: float, initial: bool, budget: int, owners: Array, target := 0) -> Dictionary:
	if turn == "" or changed > time or time-changed > DAY: return {}
	forget(time-DAY)
	var visible := 0
	var recent := {}
	var fresh := {}
	var nonprogress := []
	var last = null
	for e in entries:
		if target > 0 and e.id > target: break
		if e.kind == "tool": continue
		last = e
		visible += 1
		recent[e.kind] = e
		e.appended = (e.turn == turn and state == "active") if initial else e.text != e.prior
		if target > 0 and e.kind != "user": e.appended = e.id == target
		if e.appended:
			fresh[e.kind] = e
			if e.kind != "progress": nonprogress.push_front(e)
	if initial and fresh.is_empty(): return {}
	var selected := {}
	var choices := [fresh.get("progress"),fresh.get("answer"),fresh.get("user"),recent.get("user"),recent.get("answer")]
	choices.append_array(nonprogress.slice(0,6))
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
	var status := "unknown" if state == "active" and (time-changed > 30 or partial) else state
	var chat := {"session":number,"state":status,"updatedAt":updated,"commands":commands.duplicate(),"edits":edits.duplicate()}
	if not files.is_empty(): chat.files = files.duplicate()
	var asks: String = question(last.text) if last != null and last.kind == "answer" and last.appended else ""
	if asks != "": chat.asks = preload("res://common/story.gd").redact(asks,owners)
	chat.merge({"historyIncomplete":partial or earlier,"omittedMessages":visible-messages.size(),"messages":messages})
	return {"remaining":budget,"chat":chat}
