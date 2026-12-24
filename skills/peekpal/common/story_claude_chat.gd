# A bounded snapshot of one Claude Code chat, with the rules of server/src/claude-chats.js.
# Tool payloads, thinking and subagents are skipped. Only turns that began in this workspace count.
extends "res://common/story_chat.gd"
var log: RefCounted # The live reader of the same file. It knows what was typed and where.
var inside := false

func _init(reader: RefCounted) -> void: log = reader

func gap() -> void: pass # Screenshots make rows too long to read. They are no loss to a story.

func begin(row: Dictionary, date: float, fresh: bool) -> void:
	inside = row.get("cwd") is String and log.in_workspace(row.cwd)
	if not inside: return
	open(str(serial) + ":" + str(row.get("uuid")))
	write("user",log.typed(row).text,"event",row.get("uuid"),date,fresh)

func consume(row: Dictionary, fresh: bool) -> void:
	var stamp = row.get("timestamp")
	if not stamp is String or stamp.length() < 19 or row.get("isSidechain"): return
	var date: float = Time.get_unix_time_from_datetime_string(stamp.left(19)) + stamp.substr(20,3).to_float()/1000.0
	if date <= 0: return
	if log.queued(row):
		if not inside: return
		write("user",row.attachment.get("prompt"),"event",row.get("uuid"),date,fresh)
	elif row.get("type") in ["user","assistant"] and row.get("message") is Dictionary:
		var prompt: Dictionary = log.typed(row) if row.type == "user" else {}
		if prompt.has("text"): begin(row,date,fresh)
		if not inside: return
		if prompt.has("interrupted"): state = "interrupted"
		if row.message.get("content") is Array:
			for part in row.message.content:
				if part is Dictionary: work(row,part,date,fresh)
	else: return
	if date < changed: return
	changed = date
	updated = stamp.left(19)+"."+stamp.substr(20,3).trim_suffix("Z").rpad(3,"0")+"Z"

func work(row: Dictionary, part: Dictionary, date: float, fresh: bool) -> void:
	match part.get("type"):
		"text":
			if row.type != "assistant": return
			var last: bool = row.message.get("stop_reason") == "end_turn"
			write("answer" if last else "progress",part.get("text"),"assistant",row.get("uuid"),date,fresh)
			if last: state = "ended"
		"tool_use":
			var kind: String = log.TOOLS.get(part.get("name"),"")
			calls[part.get("id")] = commands if kind == "command" else edits if kind == "edit" else null
		"tool_result":
			var counter = calls.get(part.get("tool_use_id"))
			if counter != null: counter["failed" if part.get("is_error") else "passed"] += 1
			calls.erase(part.get("tool_use_id"))

# A long turn can push its prompt out of the part that is read. The live reader still has it.
func read(file: FileAccess, start: int, end: int, cursor: int, budget: int) -> int:
	var used := super(file,start,end,cursor,budget)
	if turn != "" or not earlier or log.opening.is_empty() or not log.in_project: return used
	begin(log.opening,Time.get_unix_time_from_datetime_string(str(log.opening.timestamp).left(19)),false)
	return used + super(file,start,end,cursor,budget)
