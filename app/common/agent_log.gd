# What PeekPal knows about one chat, the same for every agent. It reads the log in steps and turns
# facts into events for the views and messages for stories. An agent extends this with a translator:
# accept() takes a row and calls begin, finish, work, tool, plan, progress, cue and chat.write. Runs on the scan worker.
# Only what the agent says, usage counts, estimated cost, tool outcomes and the start of a typed message
# leave as events, with short labels of tools and plan steps. The chat stays in memory. Never log raw input.
extends RefCounted

var usage := preload("res://common/usage.gd").new()
var app := ""
var chat := preload("res://common/story_chat.gd").new()
var readbacks := false # Private scan metadata only, never in event data or history.
var messages := false # Let the start of typed messages leave this reader.
var names := false # The same for tool labels.
var number: int
var owners: Array
var offset: int
var initial_end: int
# Worker-only. Never include checkout paths in replay or shared activity.
var checkout := ""
var completed_in: Array[String] = []
var turn := ""
var flown := "" # The last turn that began. A story can go on in a new one, so its own name may be older.
var latest := ""
var latest_id := ""
var seen := {}
var echoes := {}
var running := {} # Tools at work. Codex only records them once they finish, except a wait for its helpers.
var questions := {} # Request id -> unanswered item indices. Neither ids nor words leave the reader.
var asked_at := 0.0
var blocks := false # Whether this agent waits for its form, or works on beside it.
var labels := {} # What each of them does, in a few words.
var steps := [] # The plan: {"text", "state"} with waiting, current or done.
var commands := 0
var started := 0.0 # Unix seconds from the log, so a turn read late keeps its real length.
var at := 0.0 # The time of the row being read.
var dormant := false # Quiet for too long at launch. Not shown until its next row arrives.
var pending := PackedByteArray()
var skipping := false
var last_event := 0.0
var history := []
var skipped_until := 0.0
const LIMIT := 4194304
const QUIET := 900.0

func _init(label: int, identity: Array, start: int, end: int) -> void:
	number = label
	owners = identity
	offset = start
	initial_end = end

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

# A request can outlive the turn that made it. Keep one signal on the chat's latest plane.
func question_event(open: bool) -> Dictionary:
	var row := event("question.asked" if open else "question.cleared")
	row.data.turn = str(number) + "-" + flown
	if open and blocks: row.data.blocks = true
	return row

func ask(id: String, count: int, out: Array) -> void:
	if turn == "" or id == "" or count < 1 or questions.has(id): return
	questions[id] = range(count)
	asked_at = at
	out.append(question_event(true))

func answer(id: String, out: Array, index := -1) -> void:
	if not questions.has(id): return
	if index >= 0:
		questions[id].erase(index)
		if not questions[id].is_empty(): return
	questions.erase(id)
	if questions.is_empty(): out.append(question_event(false))

# A new user message dismisses all open prompts in this chat, regardless of its words.
func clear_questions(out: Array) -> void:
	if questions.is_empty(): return
	questions.clear()
	out.append(question_event(false))

# A turn. Work that goes on without a new message is part of the same story.
func begin(id: String, out: Array, new_story := true) -> void:
	if not questions.is_empty(): out.append(question_event(false))
	turn = id
	flown = id
	usage.reset_turn()
	commands = 0
	started = at
	if new_story:
		chat.open(id)
		steps = []
	out.append(event("turn.started"))
	if not questions.is_empty(): out.append(question_event(true))
	if not steps.is_empty(): plan(steps, out)

# The reason names a known cause of a stop, never the words of the log.
func finish(out: Array, outcome: String, reason := "") -> void:
	if turn != "":
		if outcome == "completed" and not initial_end and not dormant and checkout != "":
			completed_in.append(checkout)
		chat.state = {"completed":"ended","interrupted":"interrupted"}.get(outcome,chat.state)
		var ending := event("turn.finished", {"outcome":outcome, "total":total()})
		if reason != "": ending.data.reason = reason
		out.append(ending)
		if outcome != "completed": clear_questions(out)
	turn = ""
	dormant = false
	latest = ""
	latest_id = ""
	seen.clear()
	echoes.clear()
	running.clear()
	labels.clear()

# The file went away. A turn that was never shown needs no ending.
func withdraw(out: Array) -> void:
	at = Time.get_unix_time_from_system()
	if not dormant: finish(out, "interrupted")
	clear_questions(out)

func announce(out: Array) -> void:
	out.append(event("turn.started", {"total":total()}))
	if not questions.is_empty(): out.append(question_event(true))
	if latest != "":
		var snapshot := event("progress", {"text":latest})
		snapshot.restored = true
		out.append(snapshot)
	if not steps.is_empty(): plan(steps, out)
	for id in running: work(id, running[id], labels.get(id, ""), out)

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
				if not skipping: unreadable()
				skipping = true
				pending.clear()
			if not skipping: pending.append_array(bytes.slice(start, stop))
			if newline < 0: break
			if not skipping:
				var row = decode(pending.get_string_from_utf8())
				if row is Dictionary: accept(row, out)
				else: unreadable()
			skipping = false
			pending.clear()
			start = newline + 1
	if initial_end and offset >= initial_end:
		initial_end = 0
		# Do not bring back abandoned prompts from old, completed chats at launch.
		if not questions.is_empty() and (turn == "" or started > asked_at):
			if Time.get_unix_time_from_system() - asked_at >= QUIET: questions.clear()
			elif turn == "": out.append(question_event(true))
		if turn != "":
			at = Time.get_unix_time_from_system()
			dormant = last_event > 0 and at - last_event >= QUIET
			if not dormant: announce(out)

func accept(_row: Dictionary, _out: Array) -> void: pass
func consume(_row: Dictionary, _out: Array) -> void: pass
func continues(_row: Dictionary) -> bool: return true
func unreadable() -> void: chat.gap() # Broken, or too long to hold.

func clock(row: Dictionary) -> bool:
	var stamp = row.get("timestamp")
	var stamped: bool = stamp is String and stamp.length() >= 19
	at = Time.get_unix_time_from_system()
	if stamped:
		at = Time.get_unix_time_from_datetime_string(stamp.left(19))
		if stamp.substr(19,1) == ".": at += stamp.substr(20,3).rpad(3,"0").to_float() / 1000.0
	chat.clock(at if stamped else 0.0, stamp if stamped else "")
	return stamped

# Initial reads populate replay without animating historical turns as live.
func record(row: Dictionary, out: Array) -> void:
	var fresh := []
	var stamped := clock(row)
	var unseen := dormant
	if dormant and continues(row):
		dormant = false
		unseen = false
		announce(out)
	consume(row, fresh)
	# Another turn replaced one that was never shown. Its ending belongs to replay only.
	if not initial_end: out.append_array(fresh.slice(1) if unseen and not dormant else fresh)
	if not stamped: return
	last_event = at
	if last_event < Time.get_unix_time_from_system() - 604800: return
	for entry in fresh:
		if entry.event == "user.words": continue # Live only. Replay keeps "go!".
		entry.at = last_event
		history.append(entry)
	if history.size() > 5000:
		skipped_until = history[999].at
		history = history.slice(1000)

func plain(value, multiline := false) -> String:
	if value is Array:
		var parts := PackedStringArray()
		for part in value:
			if not part is Dictionary or not chat.is_text(part): return ""
			parts.append(part.text)
		value = " ".join(parts)
	if not value is String: return ""
	var lines: String = value.strip_edges().replace("\r\n","\n").replace("\r","\n").replace("\t"," ")
	return lines if multiline else lines.replace("\n"," ")

# Prompts, tool inputs and tool outputs of this turn, as hashes. Progress never repeats one of them.
func exclude(value) -> void:
	var text := plain(value)
	if text != "": echoes[text.sha256_text()] = true

# The one rule for text on screen, for every agent: a credential or an account id is held back. Quotes,
# paths, commands and joined emoji show. Text comes here as one line, and before it is cut.
static var credential := RegEx.create_from_string(r"(?i)(?![\x{200c}\x{200d}])[\p{Cc}\p{Cf}]|-----BEGIN|bearer\b|sk-[\w-]{8}|passw|passphrase|api[ _-]?key|secret|credential|token\s*[:=]|authorization|cookie|://[^/\s]*@|[\w.+-]+@[\w.-]+|\b(?=[\w+/=-]*\d)(?=[\w+/=-]*[a-z])[\w+=-]{20,}")
func held(text: String) -> bool:
	return credential.search(text) != null or owners.any(func(v): return text.contains(v))

static var pasted := RegEx.create_from_string(r"(?s)<pasted_content[^>]*>.*?(?:</pasted_content[^>]*>|$)")
static var spaces := RegEx.create_from_string(r"\s+")

# Keep likely PINs and verification codes private without suppressing short replies.
static var private_code := RegEx.create_from_string(r"(?i)^(?:\p{Nd}[ -]?){4,}$|(?:\bpin\b|\botp\b|验证码|密码)\s*[:=：]?\s*\p{Nd}")

# Normalize the message before checking it and clipping the preview.
func cue(value, out: Array) -> void:
	if not messages: return
	if value is Array: value = "\n".join(value.filter(func(part): return part is Dictionary and part.get("text") is String).map(func(part): return part.text))
	if not value is String: return
	var line := spaces.sub(pasted.sub(value, "", true), " ", true).strip_edges()
	if line.to_lower() in ["stop", "/stop", "停止"]:
		if readbacks and not out.is_empty(): out.back().stop_echo = true
		return
	if line.is_empty() or line[0] in ["<","#"] or held(line) or private_code.search(line): return
	# Never put an Echo request in preview data, even if the mode changes mid-scan.
	if readbacks:
		if not initial_end and line.length() <= 2048 and not pasted.search(value):
			var item := event("user.words")
			item.readback = line
			item.after = chat.serial
			out.append(item)
	else:
		var item := event("user.words", {"text":clip(line, 160)})
		item.after = chat.serial
		out.append(item)

static func clip(line: String, room: int) -> String:
	for i in line.length():
		room -= 2 if line.unicode_at(i) >= 0x2E80 else 1
		if room >= 0: continue
		var cut := line.left(i)
		var gap := cut.rfind(" ")
		return (cut.left(gap) if gap > i / 2 else cut).rstrip(" ,.;:") + "…"
	return line

# A tool label or a plan step: one line, cut, and empty when held back.
func brief(value, room := 60) -> String:
	var line := spaces.sub(plain(value), " ", true)
	return "" if held(line) else clip(line, room)

func work(id: String, kind: String, label, out: Array) -> void:
	running[id] = kind
	labels[id] = brief(label)
	out.append(event("tool.started", named({"tool":id, "kind":kind})))

func named(fields: Dictionary) -> Dictionary:
	if names and labels.get(fields.tool, "") != "": fields.label = labels[fields.tool]
	return fields

# The whole plan, each time it changes. The views get a copy.
func plan(list: Array, out: Array) -> void:
	steps = list.map(func(s): return {"text":brief(s.text, 90), "state":s.state})
	out.append(event("plan.changed", {"steps":steps.duplicate(true)}))

func tool(id: String, kind: String, ok: bool, out: Array) -> void:
	seen[id] = true
	commands += 1
	chat.count(kind, ok)
	out.append(event("tool.finished", named({"tool":id, "kind":kind, "ok":ok})))
	labels.erase(id)

# What the agent says, while it works and as its answer. An empty text takes back what the same message said before.
# Keep the model input intact. Check both the full source (including hidden link
# targets) and the visible wording before shortening the display copy.
static var md_blocks := RegEx.create_from_string(r"(?m)^ *(?:```[^\n]*|~~~[^\n]*|(?:> *)+|#{1,6} +|(?:[-+*]|\d+[.)]) +(?:\[[ xX]\] +)?)")
static var links := RegEx.create_from_string(r"!?\[([^\]\n]*)\]\((?:[^()\n]|\([^()\n]*\))*\)")
static var underscores := RegEx.create_from_string(r"(?<!\w)(_{1,3})(?!\s)([^\n]+?)(?<!\s)\1(?!\w)")
static var emphasis := RegEx.create_from_string(r"(\*{2,3}|~~|`+|\*(?!\s))([^\n]+?)(?<!\s)\1(?!_)")

func filtered(content) -> String:
	var lines := plain(content, true)
	var text := lines.replace("\n", " ")
	if held(text) or echoes.has(text.sha256_text()): return ""
	var copy := md_blocks.sub(lines, "", true)
	copy = links.sub(copy, "$1", true)
	copy = emphasis.sub(copy, "$2", true)
	copy = underscores.sub(copy, "$2", true)
	if copy == lines: return text
	copy = spaces.sub(copy, " ", true).strip_edges()
	return "" if held(copy) or echoes.has(copy.sha256_text()) else copy

func excerpt(text: String) -> String:
	return text if text.length() <= 300 else text.left(299) + "…"

# Capture the display copy before the turn ends and its prompt and tool hashes are cleared.
func story_message(kind: String, content, id) -> void:
	chat.write(kind, content, "assistant", id, excerpt(filtered(content)))

func progress(id: String, content, out: Array) -> void:
	var text := filtered(content)
	if seen.get(id) == text.sha256_text(): return
	if seen.has(id) and latest_id != id and not latest_id.is_empty(): return
	seen[id] = text.sha256_text()
	if text == "" and latest_id != id: return
	latest_id = id
	latest = excerpt(text)
	var update := event("progress", {"text":latest})
	# Preserve a short closing question even when the preceding answer is clipped.
	if text.length() > 300: update.question = chat.question(text)
	out.append(update)
