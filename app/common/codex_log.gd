# Translates one eligible Codex Desktop log.
extends "res://common/agent_log.gd"

# The kind of each tool. Commands and edits have their own rules in consume.
const KINDS := {"ImageView":"read", "WebSearch":"web", "McpToolCall":"tool", "DynamicToolCall":"tool", "CollabAgentToolCall":"agent"}
var last_user := {}
var paths := {}

func _init(label: int, identity: Array, start: int, end: int) -> void:
	super(label, identity, start, end)
	app = "codex"

func accept(row: Dictionary, out: Array) -> void:
	if not row.get("payload") is Dictionary: return
	match row.get("type"):
		"event_msg": record(row, out)
		"turn_context": usage.model = str(row.payload.get("model",""))
		"response_item":
			var p: Dictionary = row.payload
			if p.get("name") in [ASK, WAIT] or running.has(p.get("call_id")) or questions.has(p.get("call_id")) or (not questions.is_empty() and p.get("role") == "user"):
				record(row, out)
			else:
				clock(row)
				response(p, out)

const ASK := "request_user_input_async"
const WAIT := "wait_agent" # Until a helper completes, or for a set time.
const REPLY := "<send_user_message_question_reply>"
const END_REPLY := "</send_user_message_question_reply>"

# The function result acknowledges delivery. Only a later user message identifies the answered items.
func request(p: Dictionary, out: Array) -> void:
	var id = p.get("call_id")
	if p.get("type") == "function_call" and p.get("name") in [ASK, WAIT] and id is String:
		var meta = p.get("internal_chat_message_metadata_passthrough")
		if meta is Dictionary and meta.get("turn_id", turn) != turn: return
		if p.name == WAIT:
			if turn != "" and not seen.has(id): work(id, "agent", "", out)
			return
		if p.get("status") == "failed" or not p.get("arguments") is String: return
		var args = decode(p.arguments)
		if args is Dictionary and args.get("questions") is Array: ask(id, args.questions.size(), out)
	elif p.get("type") == "function_call_output" and running.has(id): running.erase(id)
	elif p.get("type") == "function_call_output" and id is String and p.get("output") is String:
		var result = decode(p.output)
		if result is Dictionary and result.get("accepted") == false: answer(id, out)
	elif p.get("type") == "message" and p.get("role") == "user": replies(p.get("content"), out)

# Only form submissions identify specific questions. A normal user message clears the chat.
func replies(content, out: Array, from_user := false) -> void:
	if questions.is_empty(): return
	var form := false
	var parts: Array = content if content is Array else [{"text":content}]
	for part in parts:
		if not part is Dictionary or not part.get("text") is String: continue
		var text: String = part.text.strip_edges()
		if not text.begins_with(REPLY) or not text.ends_with(END_REPLY): continue
		form = true
		var items = decode(text.trim_prefix(REPLY).trim_suffix(END_REPLY))
		if not items is Array: continue
		for item in items:
			if not item is Dictionary or not item.get("questionItemId") is String or not item.has("answer"): continue
			var key = decode(item.questionItemId)
			if not key is Array or key.size() != 3 or key[0] != ASK or not key[1] is String: continue
			if key[2] is float and key[2] >= 0 and key[2] == floor(key[2]): answer(key[1], out, int(key[2]))
	if from_user and not form: clear_questions(out)

func continues(row: Dictionary) -> bool:
	return row.payload.get("turn_id", turn) == turn

func assistant(item: Dictionary) -> void:
	var kind: String = {"commentary":"progress","final_answer":"answer"}.get(item.get("phase"),"")
	story_message(kind,item.get("content") if item.get("role","assistant") == "assistant" else null,item.get("id"))

# The model's own copy identifies the parts a person typed, separate from injected context.
func response(p: Dictionary, out: Array) -> void:
	var meta = p.get("internal_chat_message_metadata_passthrough")
	if p.get("type") != "message" or not meta is Dictionary or meta.get("turn_id") != flown or not p.get("content") is Array: return
	if turn == "" and (questions.is_empty() or p.get("role") != "user"): return
	if p.get("role") == "assistant" and p.get("status") == "completed" and not chat.index.has("assistant:" + str(p.get("id"))):
		if p.content.all(func(v): return v is Dictionary and v.get("type") == "output_text" and v.get("text") is String): assistant(p)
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
	if not authored.is_empty(): replies(authored, out, true)
	if turn != "": chat.write("user",authored,"response",p.get("id"))

# The turn start covers its opening message. Pair mirrored event/item
# records without putting the message itself into the activity stream.
func user(source: String, id, content, out: Array) -> void:
	exclude(content)
	chat.write("user",content,"full" if source == "item" else source,id)
	if id is String and not id.is_empty():
		var key: String = "user:" + source + ":" + id
		if seen.has(key): return
		seen[key] = true
	var digest := RegEx.create_from_string(r"\s+").sub(plain(content)," ",true).sha256_text()
	if not last_user.is_empty() and last_user.source != source and last_user.digest == digest:
		last_user.digest = ""
		return
	replies(content, out, true)
	if not last_user.is_empty(): out.append(event("user.followup"))
	last_user = {"source":source,"digest":digest}
	cue(content, out)

func consume(row: Dictionary, out: Array) -> void:
	var p: Dictionary = row.payload
	if row.type == "response_item":
		request(p, out)
		response(p, out)
		return
	# A late reply can dismiss a prompt without reopening the finished turn.
	if turn == "" and not questions.is_empty():
		if p.get("type") == "user_message": return replies(p.get("message"), out, true)
		if p.get("type") == "item_completed" and p.get("item") is Dictionary and p.item.get("type") == "UserMessage" and p.item.get("role","user") == "user":
			return replies(p.item.get("content"), out, true)
	if p.get("type") == "token_count":
		var tokens := usage.read(p.get("info"), turn != "" and p.get("turn_id", turn) == turn)
		if not tokens.is_empty(): out.append(event("model.replied", {"tokens":tokens, "total":total()}))
		return
	var id = p.get("turn_id", turn)
	if id == null and p.get("type") == "user_message": id = turn
	if not id is String or id.is_empty(): return
	if p.get("type") == "task_started" and id != turn:
		finish(out, "interrupted")
		last_user.clear()
		paths.clear()
		begin(id, out)
		chat.files = {"added":0,"updated":0,"deleted":0,"distinct":0}
		chat.partial = false
		chat.touch()
	if id != turn: return
	match p.get("type"):
		"task_complete", "turn_aborted":
			finish(out, "completed" if p.type == "task_complete" else "interrupted")
			chat.touch()
		"user_message": user("event",p.get("id"),p.get("message"),out)
		"exec_command_begin", "exec_command_end": exclude_command(p)
		"item_completed":
			var item = p.get("item")
			if not item is Dictionary or not item.get("id") is String or item.id.is_empty(): return
			if item.get("type") == "SubAgentActivity":
				if item.get("kind") == "completed" and not seen.has(item.id): helped(item.id, out)
				return
			# The end of a wait. The helpers it waited for count, not the wait.
			if running.erase(item.id): return
			var kind = KINDS.get(item.get("type"))
			if item.get("type") == "Extension": kind = "web" if item.get("kind") == "web.search" else "tool"
			if kind != null:
				exclude(item.get("output"))
				if not seen.has(item.id): tool(item.id, kind, item.get("status") not in ["failed","declined"] and not item.get("exit_code"), out)
				return
			match item.get("type"):
				"ContextCompaction":
					if not seen.has(item.id):
						seen[item.id] = true
						out.append(event("context.compacted"))
				"UserMessage":
					if item.get("role","user") == "user": user("item",item.id,item.get("content"),out)
				"AgentMessage":
					# Desktop mirrors the call as a displayed form with the same id.
					if item.get("delivery") == "async" and item.get("questions") is Array:
						ask(item.id, item.questions.size(), out)
					assistant(item)
					if item.get("phase") not in ["commentary","final_answer"]: chat.partial = true
					chat.touch()
					progress(item.id, item.get("content") if item.get("phase") in ["commentary","final_answer"] and item.get("role","assistant") == "assistant" else null, out, item.get("phase") == "final_answer")
				"CommandExecution", "FileChange":
					exclude_command(item)
					if seen.has(item.id): return
					var edit: bool = item.type == "FileChange"
					if not edit and not (item.get("exit_code") is float or item.get("exit_code") is int): return
					labels[item.id] = brief(edited(item.get("changes")) if edit else typed(item.get("command")))
					tool(item.id, "edit" if edit else "command", item.get("status") == "completed" if edit else item.exit_code == 0, out)
					if edit and item.get("status") == "completed": count_files(item.get("changes"))
					chat.touch()

# The first helper to complete ends the wait, if there is one.
func helped(id: String, out: Array) -> void:
	seen[id] = true
	var wait: String = running.keys()[0] if not running.is_empty() else id
	running.erase(wait)
	tool(wait, "agent", true, out)

# A tool between two equal messages means the second one was typed again.
func tool(id: String, kind: String, ok: bool, out: Array) -> void:
	super(id, kind, ok, out)
	chat.write("tool","","tool",id)

# The file, or the command without the shell around it.
func edited(changes) -> String:
	if not changes is Dictionary or changes.is_empty(): return ""
	return str(changes.keys()[0]).get_file() + (" +%d more" % (changes.size() - 1) if changes.size() > 1 else "")

func typed(line) -> String:
	if line is Array: line = line.back() if line.size() == 3 and str(line[1]).begins_with("-") else " ".join(line.map(func(part): return str(part)))
	return line.strip_edges().get_slice("\n", 0) if line is String else ""

func count_files(changes) -> void:
	if not changes is Dictionary: return
	for path in changes:
		if not changes[path] is Dictionary or str(path).strip_edges().is_empty(): continue
		var field = {"add":"added","update":"updated","delete":"deleted"}.get(changes[path].get("type"))
		if field:
			chat.files[field] += 1
			paths[path] = true
	chat.files.distinct = paths.size()

func exclude_command(item: Dictionary) -> void:
	for key in ["aggregated_output","stdout","stderr","output","command"]: exclude(item.get(key))
	if item.get("command") is Array:
		for part in item.command: exclude(part)
		if item.command.all(func(part): return part is String): exclude(" ".join(item.command))
	if item.get("changes") is Dictionary:
		for path in item.changes:
			exclude(path)
			var change = item.changes[path]
			if change is Dictionary:
				for key in ["move_path","content","unified_diff"]: exclude(change.get(key))

func starts_turn(row: Dictionary) -> bool:
	var p = row.get("payload")
	return row.get("type") == "event_msg" and p is Dictionary and p.get("type") == "task_started" and p.get("turn_id") is String and p.turn_id != ""
