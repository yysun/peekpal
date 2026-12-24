# One eligible Codex Desktop log for a story, with the rules of server/src/history.js.
extends "res://common/story_chat.gd"
var files := {}
var paths := {}
var counted := {}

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
		open(id)
		counted.clear()
		paths.clear()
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

func details() -> Dictionary:
	files.distinct = paths.size()
	return {"files":files}
