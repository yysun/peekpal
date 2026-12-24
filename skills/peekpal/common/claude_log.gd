# Incremental state for one Claude Code chat, with the rules of server/src/activity.js.
# The same limits apply as for Codex: no tool payloads, thinking or final answers leave it, and of a prompt only the start, for Plane.
extends "res://common/thread_log.gd"

const TOOLS := {"Bash":"command", "Read":"read", "Grep":"search", "Glob":"search", "ToolSearch":"search",
	"WebFetch":"web", "WebSearch":"web", "Agent":"agent", "Task":"agent",
	"Edit":"edit", "Write":"edit", "MultiEdit":"edit", "NotebookEdit":"edit"}
static var injected := RegEx.create_from_string(r"(?s)<(system-reminder|local-command-[a-z]+|ide_[a-z]+)>.*?</\1>|</?pasted_content[^>]*>")
static var injected_only := RegEx.create_from_string(r"(?s)<(system-reminder|local-command-[a-z]+|ide_[a-z]+)>.*?</\1>") # Leaves pasted blocks marked, for cue.
static var command := RegEx.create_from_string(r"^\s*<(?:command-message|command-name|bash-input)>")
var project := ""
var in_project := false
var last_reply = null
var shown := {} # Messages shown when they were sent, until Claude picks them up.
var opening := {} # The row that began this turn, for a story about a turn too long to read again. Memory only.

func _init(label: int, workspace: String, start: int, end: int, pattern: RegEx) -> void:
	super(label, [], start, end, pattern)
	app = "claude"
	project = workspace
	skipping = start > 0 # It starts in the middle of a row.

func story_chat() -> RefCounted: return preload("res://common/story_claude_chat.gd").new(self)

func accept(row: Dictionary, out: Array) -> void:
	if row.get("type") in ["user","assistant"] and not row.get("isSidechain") and row.get("message") is Dictionary: record(row, out)
	elif queued(row) or (turn != "" and waiting(row)): record(row, out)

# A message typed while Claude works is no user row. It joins the running turn as an attachment.
func queued(row: Dictionary) -> bool:
	var a = row.get("attachment")
	return row.get("type") == "attachment" and not row.get("isSidechain") and a is Dictionary and a.get("type") == "queued_command" and a.get("commandMode") == "prompt" and a.get("origin") is Dictionary and a.origin.get("kind") == "human"

# The same message the moment it is sent. Claude can take minutes to pick it up. Only what a person typed has no tag.
func waiting(row: Dictionary) -> bool:
	return row.get("type") == "queue-operation" and row.get("operation") == "enqueue" and row.get("content") is String and not row.content.begins_with("<")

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
	in_project = cwd is String and in_workspace(cwd)

# As inWorkspace in server/src/claude-chats.js: a nested Git checkout has its own conversations.
func in_workspace(cwd: String) -> bool:
	if cwd == project: return true
	if not cwd.begins_with(project + "/") or cwd.simplify_path() != cwd: return false
	while cwd != project:
		var git := cwd.path_join(".git")
		if FileAccess.file_exists(git) or DirAccess.dir_exists_absolute(git): return false
		cwd = cwd.get_base_dir()
	return true

func begin(id, out: Array) -> void:
	turn = id if id is String and id != "" else "at:" + str(at)
	usage.reset_turn()
	commands = 0
	started = at
	out.append(event("turn.started"))

func consume_row(row: Dictionary, out: Array) -> void:
	if row.type == "queue-operation":
		shown[row.content.strip_edges()] = true
		exclude(row.content)
		out.append(event("user.followup"))
		cue(injected_only.sub(row.content, "", true), out)
		return
	if row.type == "attachment":
		var id := "user:" + str(row.get("uuid"))
		if turn == "" or seen.has(id): return
		words_revision += 1
		seen[id] = true
		var words := injected_only.sub(texts(row.attachment.get("prompt")), "", true)
		exclude(words)
		if shown.erase(texts(row.attachment.get("prompt")).strip_edges()): return
		out.append(event("user.followup"))
		cue(words, out)
		return
	var message: Dictionary = row.message
	if row.type == "user": from_user(row, message.get("content"), out)
	elif in_project: from_claude(row, message, out)

func from_user(row: Dictionary, content, out: Array) -> void:
	var prompt := typed(row)
	if prompt.has("text"):
		finish(out, "unknown")
		shown.erase(prompt.text)
		place(row)
		opening = row if in_project else {}
		if in_project:
			words_revision += 1
			begin(row.get("uuid"), out)
			exclude(prompt.text)
			cue(injected_only.sub(texts(content), "", true), out)
	elif prompt.has("interrupted"): finish(out, "interrupted")
	# A command such as /model never gets a reply, so it sets the project without starting a turn.
	elif turn == "":
		if by_person(row) and command.search(texts(content)): place(row)
	elif content is Array:
		for part in content:
			if not part is Dictionary or part.get("type") != "tool_result": continue
			exclude(part.get("content"))
			var id = part.get("tool_use_id")
			if not running.has(id): continue
			var kind: String = running[id]
			running.erase(id)
			tool(id, kind, not part.get("is_error"), out)

func from_claude(row: Dictionary, message: Dictionary, out: Array) -> void:
	var id = message.get("id")
	if turn == "":
		# One reply spans several rows. Only a new reply means Claude woke up again.
		if id == last_reply: return
		begin(id, out)
	last_reply = id
	if id is String and not seen.has("reply:" + id) and message.get("usage") is Dictionary and message.get("model") != "<synthetic>":
		seen["reply:" + id] = true
		usage.model = str(message.get("model", ""))
		out.append(event("model.replied", {"tokens":usage.claude(message.usage), "total":total()}))
	var parts: Array = message.content if message.get("content") is Array else []
	var stop = message.get("stop_reason")
	for i in parts.size():
		var part = parts[i]
		if not part is Dictionary: continue
		if part.get("type") == "text": words_revision += 1
		# Only text followed by more work is commentary. Anything else may be the answer.
		if part.get("type") == "text" and stop == "tool_use":
			progress({"id":"%s:%d" % [row.get("uuid", id), i], "phase":"commentary", "content":part.get("text")}, out)
		elif part.get("type") == "tool_use" and part.get("id") is String and not seen.has(part.id):
			seen[part.id] = true
			if part.get("input") is Dictionary:
				for value in part.input.values(): exclude(value)
			running[part.id] = TOOLS.get(part.get("name"), "tool")
			out.append(event("tool.started", {"tool":part.id, "kind":running[part.id]}))
	if stop is String and stop not in ["tool_use","pause_turn"]: finish(out, "completed" if stop == "end_turn" else "stopped")
