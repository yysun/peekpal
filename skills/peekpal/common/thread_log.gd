# Incremental state for one eligible Desktop log. Only public progress and
# usage counts, estimated cost and categorical tool outcomes leave this reader. Never log raw input.
extends RefCounted

var usage := preload("res://common/usage.gd").new()
var app := "codex"
var words_revision := 0
var number: int
var owners: Array
var offset: int
var initial_end: int
var turn := ""
var latest := ""
var latest_id := ""
var seen := {}
var echoes := {}
var running := {} # Tools at work. Codex only records them once they finish.
var last_user := {}
var commands := 0
var started := 0.0 # Unix seconds from the log, so a turn read late keeps its real length.
var at := 0.0 # The time of the row being read.
var dormant := false # Quiet for too long at launch. Not shown until its next row arrives.
var pending := PackedByteArray()
var skipping := false
var unsafe: RegEx
var last_event := 0.0
var history := []
var skipped_until := 0.0
const LIMIT := 4194304
const QUIET := 900.0
# The same kinds as server/src/activity.js. Commands and edits have their own rules in consume.
const KINDS := {"ImageView":"read", "WebSearch":"web", "McpToolCall":"tool", "DynamicToolCall":"tool", "CollabAgentToolCall":"agent"}

func _init(label: int, identity: Array, start: int, end: int, pattern: RegEx) -> void:
	number = label
	owners = identity
	offset = start
	initial_end = end
	unsafe = pattern

static func decode(line: String):
	var parser := JSON.new()
	return parser.data if parser.parse(line) == OK else null

func event(name: String, fields := {}) -> Dictionary:
	var data := {"turn":str(number) + "-" + turn, "session":number, "app":app}
	data.merge(fields)
	return {"event":name, "data":data}

func total() -> Dictionary:
	var result := usage.snapshot()
	result.elapsedMs = int(maxf(0.0, at - started) * 1000.0)
	result.tools = {"finished":commands}
	return result

func finish(out: Array, outcome: String) -> void:
	if turn != "":
		out.append(event("turn.finished", {"outcome":outcome, "total":total()}))
	turn = ""
	dormant = false
	latest = ""
	latest_id = ""
	seen.clear()
	echoes.clear()
	last_user.clear()
	running.clear()

# The file went away. A turn that was never shown needs no ending.
func withdraw(out: Array) -> void:
	at = Time.get_unix_time_from_system()
	if not dormant: finish(out, "interrupted")

func announce(out: Array) -> void:
	out.append(event("turn.started", {"total":total()}))
	if latest != "": out.append(event("progress", {"text":latest}))
	for id in running: out.append(event("tool.started", {"tool":id, "kind":running[id]}))

func read_chunk(file: FileAccess, out: Array) -> void:
	file.seek(offset)
	var end := initial_end if initial_end else file.get_length()
	if end > offset:
		var bytes := file.get_buffer(mini(end-offset, 1048576))
		offset += bytes.size()
		var start := 0
		while start < bytes.size():
			var newline := bytes.find(10, start)
			var stop := bytes.size() if newline < 0 else newline
			if stop - start + pending.size() > LIMIT:
				skipping = true
				pending.clear()
			if not skipping: pending.append_array(bytes.slice(start, stop))
			if newline < 0: break
			if not skipping:
				var row = decode(pending.get_string_from_utf8())
				if row is Dictionary: accept(row, out)
			skipping = false
			pending.clear()
			start = newline + 1
	if initial_end and offset >= initial_end:
		initial_end = 0
		if turn != "":
			at = Time.get_unix_time_from_system()
			dormant = last_event > 0 and at - last_event >= QUIET
			if not dormant: announce(out)

func accept(row: Dictionary, out: Array) -> void:
	if not row.get("payload") is Dictionary: return
	var payload: Dictionary = row.payload
	if row.get("type") == "response_item" and payload.get("type") == "message": words_revision += 1
	if row.get("type") == "event_msg":
		if payload.get("type") == "user_message" or (payload.get("type") == "item_completed" and payload.get("item") is Dictionary and payload.item.get("type") in ["UserMessage","AgentMessage"]):
			words_revision += 1
		record(row, out)
	elif row.get("type") == "turn_context": usage.model = str(row.payload.get("model",""))

func continues(row: Dictionary) -> bool:
	return row.payload.get("turn_id", turn) == turn

func consume_row(row: Dictionary, out: Array) -> void:
	consume(row.payload, out)

# Initial reads populate replay without animating historical turns as live.
func record(row: Dictionary, out: Array) -> void:
	var fresh := []
	var stamp = row.get("timestamp")
	var stamped: bool = stamp is String and stamp.length() >= 19
	at = Time.get_unix_time_from_system()
	if stamped:
		at = Time.get_unix_time_from_datetime_string(stamp.left(19))
		if stamp.substr(19,1) == ".": at += stamp.substr(20,3).rpad(3,"0").to_float() / 1000.0
	var unseen := dormant
	if dormant and continues(row):
		dormant = false
		unseen = false
		announce(out)
	consume_row(row, fresh)
	# Another turn replaced one that was never shown. Its ending belongs to replay only.
	if not initial_end: out.append_array(fresh.slice(1) if unseen and not dormant else fresh)
	if not stamped: return
	last_event = at
	if last_event < Time.get_unix_time_from_system() - 604800: return
	for entry in fresh:
		entry.at = last_event
		history.append(entry)
	if history.size() > 5000:
		skipped_until = history[999].at
		history = history.slice(1000)

static func plain(value) -> String:
	if value is Array:
		var parts := PackedStringArray()
		for part in value:
			if not part is Dictionary or part.get("type") not in ["Text","text","input_text","output_text"] or not part.get("text") is String: return ""
			parts.append(part.text)
		value = " ".join(parts)
	if not value is String: return ""
	return value.strip_edges().replace("\n"," ").replace("\t"," ")

func exclude(value) -> void:
	var text := plain(value)
	if text != "" and text.length() <= 1800 and echoes.size() < 4096: echoes[text.sha256_text()] = true

# The turn start covers its opening message. Pair mirrored event/item
# records without putting the message itself into the activity stream.
func user(source: String, id, content, out: Array) -> void:
	exclude(content)
	if id is String and not id.is_empty():
		var key: String = "user:" + source + ":" + id
		if seen.has(key): return
		seen[key] = true
	var digest := RegEx.create_from_string(r"\s+").sub(plain(content)," ",true).sha256_text()
	if not last_user.is_empty() and last_user.source != source and last_user.digest == digest:
		last_user.digest = ""
		return
	if not last_user.is_empty(): out.append(event("user.followup"))
	last_user = {"source":source,"digest":digest}

func consume(p: Dictionary, out: Array) -> void:
	if p.get("type") == "token_count":
		var tokens := usage.read(p.get("info"), turn != "" and p.get("turn_id", turn) == turn)
		if not tokens.is_empty(): out.append(event("model.replied", {"tokens":tokens, "total":total()}))
		return
	var id = p.get("turn_id", turn)
	if id == null and p.get("type") == "user_message": id = turn
	if not id is String or id.is_empty(): return
	if p.get("type") == "task_started" and id != turn:
		finish(out, "interrupted")
		turn = id
		usage.reset_turn()
		commands = 0
		started = at
		out.append(event("turn.started"))
	if id != turn: return
	match p.get("type"):
		"task_complete", "turn_aborted":
			finish(out, "completed" if p.type == "task_complete" else "interrupted")
		"user_message": user("event",p.get("id"),p.get("message"),out)
		"exec_command_begin", "exec_command_end": exclude_command(p)
		"item_completed":
			var item = p.get("item")
			if not item is Dictionary or not item.get("id") is String or item.id.is_empty(): return
			var kind = KINDS.get(item.get("type"))
			if item.get("type") == "Extension": kind = "web" if item.get("kind") == "web.search" else "tool"
			if kind != null:
				exclude(item.get("output"))
				if not seen.has(item.id): tool(item.id, kind, item.get("status") not in ["failed","declined"] and not item.get("exit_code"), out)
				return
			match item.get("type"):
				"UserMessage":
					if item.get("role","user") == "user": user("item",item.id,item.get("content"),out)
				"AgentMessage": progress(item, out)
				"CommandExecution", "FileChange":
					exclude_command(item)
					if seen.has(item.id): return
					var edit: bool = item.type == "FileChange"
					if not edit and not (item.get("exit_code") is float or item.get("exit_code") is int): return
					tool(item.id, "edit" if edit else "command", item.get("status") == "completed" if edit else item.exit_code == 0, out)

func tool(id: String, kind: String, ok: bool, out: Array) -> void:
	seen[id] = true
	commands += 1
	out.append(event("tool.finished", {"tool":id, "kind":kind, "ok":ok}))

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

func progress(item: Dictionary, out: Array) -> void:
	var text := plain(item.get("content"))
	if item.get("phase") != "commentary" or item.get("role","assistant") != "assistant" or text.length() > 1800 or unsafe.search(text) or echoes.size() >= 4096 or echoes.has(text.sha256_text()) or owners.any(func(v): return text.contains(v)):
		text = ""
	if seen.get(item.id) == text.sha256_text(): return
	if seen.has(item.id) and latest_id != item.id and not latest_id.is_empty(): return
	seen[item.id] = text.sha256_text()
	if text == "" and latest_id != item.id: return
	latest_id = item.id
	latest = text if text.length() <= 300 else text.left(299) + "…"
	out.append(event("progress", {"text":latest}))
