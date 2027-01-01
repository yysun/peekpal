# One foreground connection and the locked listening session that follows it.
# The worker takes exclusive ownership before the foreground clears its mirror.
extends RefCounted
const NO_NETWORK := "No network"
const NETWORK_HINT := "Check Airplane Mode"
const NETWORK_LINE := NO_NETWORK + " · " + NETWORK_HINT

var output: Callable
var background := false
var confirmed := false
var project := ""
var headline := ""
var last_line := "" # Retain through a quiet Relay to recognize the returning story.
var status := "Waiting"
var questions := {}
var hidden := false
var quiet := false
var turns := {}
var cursor := -1
var previous := []
var refresh := 0

func start(send: Callable) -> void:
	output = send
	publish("start")

func end() -> void:
	if output.is_valid(): output.call("end", "", "", "")
	output = Callable()

func publish(command := "update") -> void:
	if not output.is_valid(): return
	var now := Time.get_ticks_msec()
	var card := ["Question" if not quiet and (hidden or not questions.is_empty()) else status, project, headline]
	# A connection hint belongs only on the card. Never send it as a story or alert.
	if card[0] == NO_NETWORK: card[2] = NETWORK_HINT
	if command == "update" and card == previous and now < refresh: return
	previous = card
	refresh = now + 60000
	output.call(command, card[0], card[1], card[2])

func reset(message := "Waiting") -> void:
	confirmed = false
	clear_project(message)

# Only mirror1 replays questions. An established socket can change projects
# and send fresh events immediately, before the next heartbeat.
func clear_project(message := "Waiting") -> void:
	quiet = false
	cursor = -1
	last_line = ""
	turns.clear()
	questions.clear()
	hidden = false
	project = ""
	headline = ""
	status = message
	publish()

# A quiet Relay can still send the next contiguous event. Hide its old text
# without discarding the cursor or forgetting who was waiting for an answer.
func waiting() -> void:
	quiet = true
	project = ""
	headline = ""
	status = "Waiting"
	publish()

func display(name) -> void:
	project = ""
	if name is String and name.length() <= 255 and not "/" in name and not "\\" in name:
		project = name.strip_escapes().left(60)
	publish()

# Use the same bounded, filtered text for media displays and notifications.
static func media_line(text) -> String:
	if not text is String or text.length() > 8192: return ""
	var line: String = text.replace("\n", " ").replace("\t", " ").strip_escapes().strip_edges()
	return line.left(255) + "…" if line.length() > 256 else line

func story(text) -> void:
	var line := media_line(text)
	if line != "" and line != last_line: notify("message", line)
	last_line = line
	headline = line.left(160)
	publish()

func notify(kind: String, line := "") -> void:
	if background and confirmed and output.is_valid(): output.call(kind, "", "", line)

func event(kind: String, id: String, outcome = "") -> void:
	match kind:
		"question.asked":
			if not questions.has(id): notify("question")
			questions[id] = true
		"question.cleared": questions.erase(id)
		"turn.started", "user.followup", "model.replied", "tool.started", "tool.finished":
			turns[id] = true
			status = "Working"
		"turn.finished":
			turns.erase(id)
			var done: bool = outcome == "completed" and not questions.has(id) and not hidden
			if done: notify("done")
			if turns.is_empty(): status = "Finished" if done else "Waiting"

func direct(kind, data: Dictionary) -> void:
	if kind == "progress":
		story(data.get("text"))
		return
	if data.get("app") not in ["codex", "claude"] or not data.get("turn") is String: return
	if not kind is String or not data.turn.is_valid_int(): return
	event(kind, data.turn, data.get("outcome"))
	publish()

static func count(value) -> bool:
	return typeof(value) in [TYPE_FLOAT, TYPE_INT] and value >= 0 and value < 1e9 and value == floor(value)

# A new cursor or a truncated window is a baseline, never a burst of news.
# Process edges before the roster: ask, finish and clear can share one frame.
func relay(sample: Dictionary, baseline := false) -> void:
	var flight = sample.get("flight")
	if not flight is Dictionary or not count(flight.get("cursor")): return reset()
	var rows = flight.get("recent")
	var crew = flight.get("crew")
	if not rows is Array or rows.size() > mini(32, int(flight.cursor)) or not crew is Array or crew.size() > 8: return reset()
	var asked := {}
	for row in crew:
		if not pilot(row, 3) or not row[2] is bool: return reset()
		if row[2]: asked[str(int(row[0]))] = true
	var total := 0
	var active := 0
	for app in ["codex", "claude"]:
		var stats = sample.get(app)
		if not stats is Dictionary or not count(stats.get("questions")) or not count(stats.get("active")): return reset()
		total += int(stats.questions)
		active += int(stats.active)
	for row in rows:
		if not pilot(row, 5) or not row[2] is String or not row[3] is String or not row[4] is String: return reset()
	var delta := int(flight.cursor) - cursor
	# A generated headline can arrive after the turn ends, with no new flight events.
	confirmed = not baseline and cursor >= 0 and delta >= 0 and delta <= rows.size()
	if confirmed and delta > 0:
		for row in rows.slice(rows.size() - delta):
			event(row[2], str(int(row[0])), row[3])
	elif delta != 0: status = "Waiting"
	cursor = int(flight.cursor)
	turns.clear()
	questions = asked
	hidden = total > asked.size()
	if active > 0: status = "Working"
	elif status != "Finished": status = "Waiting"
	var line = sample.get("story")
	var text = line.get("text") if line is Dictionary else ""
	if baseline:
		last_line = media_line(text)
		waiting()
		return
	quiet = false
	project = "Relay"
	story(text)

static func pilot(row, size: int) -> bool:
	return row is Array and row.size() == size and count(row[0]) and row[0] > 0 and row[1] in ["codex", "claude"]
