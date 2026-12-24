# One bounded snapshot of an eligible Desktop log. Only the scan worker
# builds this object. No raw conversation goes into the activity timeline.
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
var files := {}
var paths := {}
var calls := {}
var counted := {}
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

func assistant(item: Dictionary, date: float, fresh: bool) -> void:
	var kind: String = {"commentary":"progress","final_answer":"answer"}.get(item.get("phase"),"")
	write(kind,item.get("content") if item.get("role","assistant") == "assistant" else null,"assistant",item.get("id"),date,fresh)

func response(p: Dictionary, date: float, fresh: bool) -> void:
	var meta = p.get("internal_chat_message_metadata_passthrough")
	if p.get("type") != "message" or not meta is Dictionary or meta.get("turn_id") != turn or not p.get("content") is Array: return
	if p.get("role") == "assistant" and p.get("status") == "completed" and not index.has("assistant:" + str(p.get("id"))):
		if p.content.all(func(v): return v is Dictionary and v.get("type") == "output_text" and v.get("text") is String):
			assistant(p,date,fresh)
	if p.get("role") != "user": return
	var kinds = meta.get("content_item_kinds")
	var parts = meta.get("content_item_metadata")
	if not kinds is Array or not parts is Array or parts.size() != p.content.size() or kinds.size() != parts.size(): return
	var authored := []
	for i in parts.size():
		if not parts[i] is Dictionary or not parts[i].get("provenance") is Dictionary or parts[i].provenance.get("type") != "user": continue
		var part = p.content[i]
		if not part is Dictionary: continue
		if (kinds[i] == "user.text" and part.get("type") == "input_text") or (kinds[i] == "user.image" and part.get("type") == "input_image"): authored.append(part)
	write("user",authored,"response",p.get("id"),date,fresh)

func operation(id: String, kind: String, ok: bool, date: float, changes = null) -> bool:
	var recorded := not counted.has(id)
	if recorded:
		counted[id] = kind if ok else "failed"
		var totals := commands if kind == "command" else edits
		totals["passed" if ok else "failed"] += 1
		write("tool","","tool",id,date,false)
	if ok and counted[id] == "edit" and changes is Dictionary:
		for path in changes:
			if not changes[path] is Dictionary or str(path).strip_edges().is_empty(): continue
			var field = {"add":"added","update":"updated","delete":"deleted"}.get(changes[path].get("type"))
			if field:
				files[field] += 1
				paths[path] = true
				counted[id] = "counted"
				recorded = true
	return recorded

func consume(row: Dictionary, fresh: bool) -> void:
	var stamp = row.get("timestamp")
	var p = row.get("payload")
	if not stamp is String or stamp.length() < 19 or not p is Dictionary: return
	var date: float = Time.get_unix_time_from_datetime_string(stamp.left(19)) + stamp.substr(20,3).rpad(3,"0").to_float()/1000.0
	if date < changed or date <= 0: return
	if row.get("type") == "response_item" and state == "active": response(p,date,fresh)
	if row.get("type") != "event_msg": return
	var id = p.get("turn_id")
	var kind = p.get("type")
	if state == "active" and (not id or id == turn):
		if kind == "user_message": write("user",p.get("message"),"event",p.get("id"),date,fresh)
		if kind == "web_search_end" and p.get("call_id") is String: write("tool","","tool",p.call_id,date,false)
	if not id is String or id.is_empty() or id.length() > 256: return
	if kind == "task_started":
		if turn == id: return
		turn = id
		state = "active"
		index.clear()
		calls.clear()
		counted.clear()
		paths.clear()
		commands = {"passed":0,"failed":0}
		edits = commands.duplicate()
		files = {"added":0,"updated":0,"deleted":0}
		partial = false
	elif state != "active" or id != turn: return
	elif kind == "task_complete": state = "ended"
	elif kind == "turn_aborted": state = "interrupted"
	elif kind == "item_completed":
		var item = p.get("item")
		if not item is Dictionary or not item.get("id") is String or item.id.is_empty() or item.id.length() > 256: return
		var status = item.get("status")
		match item.get("type"):
			"UserMessage":
				if item.get("role","user") == "user": write("user",item.get("content"),"item",item.id,date,fresh)
				return
			"AgentMessage":
				assistant(item,date,fresh)
				if item.get("phase") not in ["commentary","final_answer"]: partial = true
			"CommandExecution":
				var code = item.get("exit_code")
				if not (code is int or code is float) or status != ("completed" if code == 0 else "failed") or not operation(item.id,"command",code == 0,date): return
			"FileChange":
				if status not in ["completed","failed"] or not operation(item.id,"edit",status == "completed",date,item.get("changes")): return
			_:
				if item.get("type") == "WebSearch" or item.get("kind") == "web.search" or (item.get("type") in ["McpToolCall","DynamicToolCall","CollabAgentToolCall"] and status in ["completed","failed"]):
					write("tool","","tool",item.id,date,false)
				return
	elif kind in ["exec_command_begin","exec_command_end","patch_apply_begin","patch_apply_end"]:
		var key = p.get("call_id")
		if not key is String or counted.has(key): return
		var op := "command" if kind.begins_with("exec") else "edit"
		if kind.ends_with("begin"): calls[key] = op
		elif calls.get(key) != op: return
		elif op == "edit" and p.get("success") is bool: operation(key,op,p.success,date)
		elif op == "command" and (p.get("exit_code") is float or p.get("exit_code") is int): operation(key,op,p.exit_code == 0,date)
		else: return
	else: return
	changed = date
	updated = stamp.left(19)+"."+stamp.substr(20,3).trim_suffix("Z").rpad(3,"0")+"Z"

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
			earlier = true
			partial = true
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
	files.distinct = paths.size()
	var status := "unknown" if state == "active" and (now-changed > 30 or partial) else state
	return {"remaining":budget,"chat":{"session":number,"state":status,"updatedAt":updated,"commands":commands,"edits":edits,"files":files,
		"historyIncomplete":partial or earlier,"omittedMessages":visible-messages.size(),"messages":messages}}
