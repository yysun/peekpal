# Translates one Claude Code chat.
extends "res://common/agent_log.gd"

const TOOLS := {"Bash":"command", "Read":"read", "Grep":"search", "Glob":"search", "ToolSearch":"search",
	"WebFetch":"web", "WebSearch":"web", "Agent":"agent", "Task":"agent",
	"Edit":"edit", "Write":"edit", "MultiEdit":"edit", "NotebookEdit":"edit"}
static var injected := RegEx.create_from_string(r"(?s)<(system-reminder|local-command-[a-z]+|ide_[a-z]+)>.*?</\1>|</?pasted_content[^>]*>")
static var injected_only := RegEx.create_from_string(r"(?s)<(system-reminder|local-command-[a-z]+|ide_[a-z]+)>.*?</\1>") # Leaves pasted blocks marked, for cue.
static var command := RegEx.create_from_string(r"^\s*<(?:command-message|command-name|bash-input)>")
var folders: Dictionary # The checkouts whose turns count. The owner adds to it while this runs.
var in_project := false
var last_reply = null
# Helpers work on after Claude ends its reply, and they outlive a turn. The turn stays open until all have reported
# and Claude has answered. Then it ends once.
var helpers := {} # Agent id -> {"tool", "label"}.
var unread := {} # Those that reported, until Claude picks the report up.
var resting := false # Claude ended its reply, and the turn waits for a helper.
var shown := {} # Messages shown when they were sent, until Claude picks them up.

func _init(label: int, places: Dictionary, start: int, end: int) -> void:
	super(label, [], start, end)
	app = "claude"
	blocks = true
	folders = places
	skipping = start > 0 # It starts in the middle of a row.
	chat.earlier = skipping

func accept(row: Dictionary, out: Array) -> void:
	if row.get("type") == "system" and row.get("subtype") == "compact_boundary":
		if in_project and turn != "" and not row.get("isSidechain"): record(row, out)
	elif row.get("type") in ["user","assistant"] and not row.get("isSidechain") and row.get("message") is Dictionary: record(row, out)
	elif queued(row) or reported(row) != "" or picked_up(row) or (turn != "" and (waiting(row) or side_reply(row) != "")): record(row, out)

func unreadable() -> void: pass # Screenshots make rows too long to hold. They are no loss to a story.

# A message typed while Claude works is no user row. It joins the running turn as an attachment.
func queued(row: Dictionary) -> bool:
	var a = row.get("attachment")
	return row.get("type") == "attachment" and not row.get("isSidechain") and a is Dictionary and a.get("type") == "queued_command" and a.get("commandMode") == "prompt" and a.get("origin") is Dictionary and a.origin.get("kind") == "human"

# The same message the moment it is sent. Claude can take minutes to pick it up. Only what a person typed has no tag.
func waiting(row: Dictionary) -> bool:
	return not resting and row.get("type") == "queue-operation" and not row.get("isSidechain") and by_person(row) and row.get("operation") == "enqueue" and row.get("content") is String and not row.content.begins_with("<")

# A helper reports at the head of a note to Claude. The note is not documented. It is logged when it is sent, and once
# more when Claude picks it up. Its words stay out.
static var note := RegEx.create_from_string(r"^\s*<task-notification>\s*<task-id>([^<]+)</task-id>")
static var note_status := RegEx.create_from_string(r"<status>([a-z]+)</status>")
func reported(row: Dictionary) -> String:
	if helpers.is_empty() or row.get("type") != "queue-operation" or row.get("operation") != "enqueue" or not row.get("content") is String: return ""
	var found := note.search(row.content)
	return found.get_string(1) if found != null and helpers.has(found.get_string(1)) else ""

func picked_up(row: Dictionary) -> bool:
	var a = row.get("attachment")
	return not unread.is_empty() and row.get("type") == "attachment" and not row.get("isSidechain") and a is Dictionary and a.get("type") == "queued_command" and a.get("commandMode") == "task-notification"

func read_report(content) -> void:
	var found := note.search(texts(content))
	if found != null: unread.erase(found.get_string(1))

# The tool that started a helper stays at work until the helper reports.
func launched(result, id: String) -> bool:
	if not result is Dictionary: return false
	if result.get("status") == "async_launched" and result.get("agentId") is String:
		helpers[result.agentId] = {"tool":id, "label":labels.get(id, "")}
		return true
	if result.get("resumedAgentId") is String: helpers[result.resumedAgentId] = {"tool":"again:" + id, "label":""}
	return false

func report(id: String, content: String, out: Array) -> void:
	var helper: Dictionary = helpers[id]
	var found := note_status.search(content)
	var status := found.get_string(1) if found != null else ""
	helpers.erase(id)
	if status != "stopped": unread[id] = true # Claude does not answer a stopped one.
	if turn == "": return
	running.erase(helper.tool)
	labels[helper.tool] = helper.label
	tool(helper.tool, "agent", status != "failed", out)
	if resting and helpers.is_empty() and unread.is_empty(): finish(out, "interrupted")

# Claude ended its reply. A reply takes running tools off the screen, so the helpers are told again.
func rest(out: Array) -> void:
	resting = true
	for helper in helpers.values():
		if not running.has(helper.tool): work(helper.tool, "agent", helper.label, out)

func finish(out: Array, outcome: String, reason := "") -> void:
	super(out, outcome, reason)
	resting = false

# Claude can answer such a message at once, beside its work. The log has that reply only as a quote in a note to Claude,
# from its next step on. The note is not documented. Any other wording stays out.
const SIDE_REPLY := "The user has read this reply of yours: "
func side_reply(row: Dictionary) -> String:
	var a = row.get("attachment")
	if row.get("type") != "attachment" or row.get("isSidechain") or not a is Dictionary: return ""
	if a.get("type") != "hook_additional_context" or a.get("hookName") != "prompt.submit" or not a.get("isOwnText") or not a.get("content") is Array: return ""
	for part in a.content:
		if not part is String or not part.begins_with(SIDE_REPLY): continue
		var text = decode(part.trim_prefix(SIDE_REPLY))
		if text is String: return text
	return ""

# Any row but a new prompt continues the turn.
func continues(row: Dictionary) -> bool:
	return row.type != "user" or not typed(row).has("text")

func texts(content) -> String:
	if content is String: return content
	var parts := PackedStringArray()
	if content is Array:
		for part in content:
			if part is Dictionary and part.get("type") == "text" and part.get("text") is String: parts.append(part.text)
	return "\n".join(parts)

func by_person(row: Dictionary) -> bool:
	if row.get("isMeta") or row.get("isCompactSummary"): return false
	return not row.get("origin") is Dictionary or row.origin.get("kind") == "human"

func typed(row: Dictionary) -> Dictionary:
	var content = row.message.get("content")
	if content is Array and content.any(func(part): return part is Dictionary and part.get("type") == "tool_result"): return {}
	var text := injected.sub(texts(content), "", true).strip_edges()
	if text.begins_with("[Request interrupted"): return {"interrupted":true}
	# Older records have no origin, so anything that opens with a tag is not treated as typed.
	return {} if not by_person(row) or text == "" or text.begins_with("<") else {"text":text}

# Claude's folder moves with every cd, so a turn belongs to the folder it started in.
func place(row: Dictionary) -> void:
	var cwd = row.get("cwd")
	checkout = workspace(cwd) if cwd is String else ""
	in_project = checkout != ""

# A chat can move between the checkouts. Any other nested Git checkout has its own conversations.
func workspace(cwd: String) -> String:
	for folder in folders.values():
		if is_inside(cwd, folder): return folder
	return ""

func in_workspace(cwd: String) -> bool:
	return workspace(cwd) != ""

func is_inside(cwd: String, project: String) -> bool:
	if OS.get_name() == "Windows":
		cwd = cwd.replace("\\","/").trim_prefix("//?/")
		if cwd.left(project.length()).nocasecmp_to(project) != 0: return false
		cwd = project + cwd.substr(project.length())
	if cwd == project: return true
	if not cwd.begins_with(project + "/") or cwd.simplify_path() != cwd: return false
	while cwd != project:
		var git := cwd.path_join(".git")
		if FileAccess.file_exists(git) or DirAccess.dir_exists_absolute(git): return false
		cwd = cwd.get_base_dir()
	return true

func sent(row: Dictionary, out: Array) -> void:
	if shown.size() >= 100: shown.clear()
	shown[row.content.strip_edges().sha256_text()] = true
	exclude(row.content)
	clear_questions(out)
	out.append(event("user.followup"))
	cue(injected_only.sub(row.content, "", true), out)

func reply_turn(id) -> String: return id if id is String and id != "" else "at:" + str(at)

func consume(row: Dictionary, out: Array) -> void:
	if row.type == "system" and row.get("subtype") == "compact_boundary":
		out.append(event("context.compacted"))
		return
	if row.type == "queue-operation":
		var id := reported(row)
		if id != "": return report(id, row.content, out)
		return sent(row, out) # A story waits until Claude has it.
	if picked_up(row): return read_report(row.attachment.get("prompt"))
	translate(row, out)
	if in_project: chat.touch()

func translate(row: Dictionary, out: Array) -> void:
	var aside := side_reply(row)
	if aside != "":
		if not in_project: return
		story_message("progress", aside, row.get("uuid"))
		progress("side:" + str(row.get("uuid")), aside, out)
		return
	if row.type == "attachment":
		if in_project: chat.write("user",row.attachment.get("prompt"),"event",row.get("uuid"))
		var id := "user:" + str(row.get("uuid"))
		if turn == "" or seen.has(id): return
		seen[id] = true
		var words := injected_only.sub(texts(row.attachment.get("prompt")), "", true)
		exclude(words)
		if shown.erase(texts(row.attachment.get("prompt")).strip_edges().sha256_text()): return
		clear_questions(out)
		out.append(event("user.followup"))
		cue(words, out)
		return
	var message: Dictionary = row.message
	if row.type == "user": from_user(row, message.get("content"), out)
	elif in_project: from_claude(row, message, out)

func from_user(row: Dictionary, content, out: Array) -> void:
	var prompt := typed(row)
	if row.get("origin") is Dictionary and row.origin.get("kind") == "task-notification": read_report(content)
	if prompt.has("text"):
		if last_event > 0 and at - last_event >= QUIET: # A helper that never reported must not hold every later turn.
			helpers.clear()
			unread.clear()
		finish(out, "unknown")
		shown.erase(prompt.text.sha256_text())
		place(row)
		if in_project:
			clear_questions(out)
			begin(reply_turn(row.get("uuid")), out)
			chat.write("user",prompt.text,"event",row.get("uuid"))
			exclude(prompt.text)
			cue(injected_only.sub(texts(content), "", true), out)
	elif prompt.has("interrupted"): finish(out, "interrupted")
	# Some commands never get a reply. Establish the workspace and wait for Claude.
	elif turn == "":
		if by_person(row) and command.search(texts(content)): place(row)
	elif content is Array:
		for part in content:
			if not part is Dictionary or part.get("type") != "tool_result": continue
			exclude(part.get("content"))
			var id = part.get("tool_use_id")
			if id is String: answer(id, out)
			if id is String and launched(row.get("toolUseResult"), id): continue
			if not running.has(id): continue
			var kind: String = running[id]
			running.erase(id)
			tool(id, kind, not part.get("is_error"), out)

# Only the built-in tools: the input of a connector can be somebody's mail.
func describe(name, input) -> String:
	if not TOOLS.has(name) or not input is Dictionary: return ""
	if input.get("description") is String: return input.description
	if input.get("file_path") is String: return input.file_path.get_file()
	for key in ["pattern","query"]: if input.get(key) is String: return input[key]
	return ""

# The step list of Claude's app: sent whole at first, then as moves. Steps count from 1.
const STATES := {"completed":"done", "in_progress":"current"}
func planned(name: String, input: Dictionary, out: Array) -> void:
	var list := steps.duplicate(true)
	if name.ends_with("__wrap_up"):
		for s in list: s.state = "done"
	elif not name.ends_with("__update_plan"): return
	elif input.get("items") is Array:
		list = input.items.filter(func(s): return s is Dictionary and s.get("content") is String).map(func(s): return {"text":s.content, "state":STATES.get(s.get("status"),"waiting")})
	else:
		var next := -1
		if input.get("done") is Array:
			for n in input.done: if n is float and n >= 1 and n <= list.size(): list[int(n) - 1].state = "done"
		if input.get("start") is float: next = int(input.start) - 1
		if input.get("advance") == true:
			for s in list: if s.state == "current": s.state = "done"
			next = list.find_custom(func(s): return s.state == "waiting")
		if next >= 0 and next < list.size():
			for s in list: if s.state == "current": s.state = "waiting"
			list[next].state = "current"
	if list != steps: plan(list, out)

# The app shows this sentence above the step list, so it is a message too. Text in the same reply comes first.
var worded := "" # The last reply with text of its own.
func introduced(call: Dictionary, reply: String, out: Array) -> void:
	var intro = call.input.get("intro")
	if not str(call.get("name")).ends_with("__update_plan") or not intro is String or intro.strip_edges() == "" or worded == reply: return
	story_message("progress", intro, "intro:" + call.id)
	progress("intro:" + call.id, intro, out)

# Claude Code files many of its longer updates between steps as thinking. Only the label inside the signature tells
# them from private reasoning: "narration", after a tag and a length. It is not documented. Without it the text stays out.
static var signed := RegEx.create_from_string("^[A-Za-z0-9+/]{64}")
func spoken(part):
	if not part is Dictionary or part.get("type") != "thinking" or not part.get("signature") is String: return part
	var start := signed.search(part.signature)
	if start == null or not Marshalls.base64_to_raw(start.get_string()).hex_encode().contains("4209" + "narration".to_utf8_buffer().hex_encode()): return part
	return {"type":"text", "text":part.get("thinking")}

func from_claude(row: Dictionary, message: Dictionary, out: Array) -> void:
	var id = message.get("id")
	var parts: Array = message.content if message.get("content") is Array else []
	var stop = message.get("stop_reason")
	if stop == "tool_use": parts = parts.map(spoken)
	# A slash command can start a session without a typed prompt. Keep its first reply.
	if chat.turn == "": chat.open(reply_turn(id))
	# Before the turn is looked at: an answer can follow a row that already ended it.
	# A row can carry several updates. Give stories the same per-block identity
	# as direct headlines so a sibling cannot replace or erase a message.
	var has_words := false
	var row_id = row.get("uuid")
	for i in parts.size():
		var part = parts[i]
		if not part is Dictionary or part.get("type") != "text": continue
		if str(part.get("text", "")).strip_edges() != "": has_words = true
		var key = "%s:%d" % [row_id, i] if row_id is String and row_id != "" else null
		story_message("answer" if stop == "end_turn" else "progress", part.get("text"), key)
	if turn == "":
		# One reply spans several rows. Only a new reply means Claude woke up again.
		if id == last_reply: return
		begin(reply_turn(id), out, false)
	resting = false
	last_reply = id
	if id is String and not seen.has("reply:" + id) and message.get("usage") is Dictionary and message.get("model") != "<synthetic>":
		seen["reply:" + id] = true
		running.clear() # Its tools are over, also one whose result could not be read. The views do the same.
		labels.clear()
		usage.model = str(message.get("model", ""))
		out.append(event("model.replied", {"tokens":usage.claude(message.usage), "total":total()}))
	for i in parts.size():
		var part = parts[i]
		if not part is Dictionary: continue
		# Commentary and answers alike. Claude Code writes its own notices, such as an API error, as a synthetic model.
		if part.get("type") == "text" and (stop == "tool_use" or message.get("model") != "<synthetic>"):
			if str(part.get("text")).strip_edges() != "": worded = str(id)
			progress("%s:%d" % [row.get("uuid", id), i], part.get("text"), out)
		elif part.get("type") == "tool_use" and part.get("id") is String and not seen.has(part.id):
			seen[part.id] = true
			if part.get("input") is Dictionary:
				introduced(part, str(id), out) # First, as an input is never shown.
				for value in part.input.values(): exclude(value)
				planned(str(part.get("name")), part.input, out)
			work(part.id, TOOLS.get(part.get("name"), "tool"), describe(part.get("name"), part.get("input")), out)
			# One result closes the whole AskUserQuestion form, including a dismissal.
			if part.get("name") == "AskUserQuestion": ask(part.id, 1, out)
	# A thinking or blank prelude can already say end_turn before the answer arrives.
	if stop == "end_turn" and not has_words: return
	if stop == "end_turn" and not (helpers.is_empty() and unread.is_empty()): return rest(out)
	var limit: bool = row.get("isApiErrorMessage") == true and row.get("error") == "rate_limit"
	if stop is String and stop not in ["tool_use","pause_turn"]: finish(out, "completed" if stop == "end_turn" else "stopped", "limit" if limit and stop != "end_turn" else "")

func starts_turn(row: Dictionary) -> bool:
	return row.get("type") == "user" and not row.get("isSidechain") and row.get("message") is Dictionary and row.get("cwd") is String and in_workspace(row.cwd) and typed(row).has("text")
