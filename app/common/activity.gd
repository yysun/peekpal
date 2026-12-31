# What Claude and Codex are doing right now, in words only. The top line is the present. The river below is the recent past.
extends Node2D
const ToolLabel := preload("res://common/tool_label.gd")
const LEFT := 96.0
const RIGHT := 1824.0
const RIVER := 132.0 # From the lower edge.
const APP := {"claude": Color(1.0, 0.62, 0.42), "codex": Color(0.45, 0.72, 1.0)}
const NOW := {"command": "running a command", "edit": "editing", "read": "reading", "search": "searching", "web": "on the web", "agent": "working with a helper", "tool": "using a tool"}
const PAST := {"command": "command", "edit": "edit", "read": "read", "search": "search", "web": "web", "agent": "helper", "tool": "tool"}
const WAITING := "waiting for you" # Also in the web relay's schema.
const HOLD := 2.0 # Quick tools take turns in milliseconds. Each word on the top line stays long enough to read.
const PLAIN := Color(0.62, 0.70, 0.82)
const FAILED := Color(1.0, 0.36, 0.38)
const THOUGHT := Color(0.76, 0.52, 1.0)
const GIT := Color(0.36, 0.95, 0.62)
var clock := 0.0
var busy := 0.0
var font: Font
var turns := {}
# Only the desktop blends these into the selected project's activity.
var nearby := {}
var working_elsewhere := {}
var asking_elsewhere := {}
var repository_label := ""
var questions := {} # A question can stay on screen after work ends.
var words: Array = []
var status: Label
var meter: Label
var idle_project := ""
var active_project := ""
var header_room := RIGHT - LEFT
var step: Label # Where the plan stands, under the line it belongs to.
var tool: Label # What its tool does, or the file it edits or reads, below the headline.
var doing := "" # The same words, for a view that puts them elsewhere.
var doing_alpha := 0.0
var tells := false # Set by a view that shows them here.
var under := 150.0 # Where that view has room for the tool: below its headline.
const NEXT := 0.6 # What is higher on the screen starts this much sooner.
var wait := 0.0 # How long the headline above the tool still needs before that starts.
const GO := "go!" # Stands for a message, unless its words are to show. They come right after it.
static var signs := true # Whether "go!" shows.
static var events := true # Whether what happened is told in words.
const YOU := Color(1.0, 0.94, 0.42) # Your messages look the same in every view.
# Only the desktop live view carries the latest exceptional ending across scene changes.
var desktop_live := false
var stop_note := ""
var stop_until := 0.0
var rest := "" # The line that stays after a turn ends.
var rest_until := 0.0
var shown := "" # Whose line it is, or the resting line itself.
var held = null # The turn on the top line, and what it was doing when the line last changed.
var held_doing := ""
var held_until := 0.0
var prefix := "" # The time being replayed. Empty for live.
var quiet := false # Keep count of what happened without adding words, while moving through a replay.
var endings := false # Show finished turns in the river, when there is too much to show it all.

func word(text: String, size: int, c: Color) -> Label:
	var l := Label.new(); l.text = text; l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	var m := ShaderMaterial.new(); m.shader = load("res://common/word.gdshader"); m.set_shader_parameter("born", clock); l.material = m
	add_child(l); return l

func _ready() -> void:
	z_index = 4
	status = word("", 36, PLAIN); status.position = Vector2(LEFT, 30)
	step = word("", 27, Color(0.80, 0.86, 0.95)); step.position = Vector2(LEFT, 78)
	tool = word("", 27, Color.WHITE); tool.position = Vector2(LEFT, under)
	meter = word("", 27, Color(0.56, 0.63, 0.74)); meter.position = Vector2(LEFT, 37)
	meter.size = Vector2(RIGHT - LEFT, 38); meter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func short(n: float) -> String:
	if n >= 999500.0: return "%.1fM" % (n / 1e6)
	return "%.1fk" % (n / 1e3) if n >= 1000.0 else str(int(n))

func span(seconds: float) -> String:
	var s := int(maxf(seconds, 0.0))
	if s >= 3600: return "%dh %02dm" % [s / 3600, s / 60 % 60]
	return "%dm %02ds" % [s / 60, s % 60] if s >= 60 else "%ds" % s

# Repeats of the newest word become a count, so a burst of quick tools stays readable.
func flow_in(text: String, c: Color, countable := true) -> void:
	if quiet or not events: return
	if countable and not words.is_empty():
		var last: Dictionary = words[-1]
		if last.text == text and last.label.position.x > RIGHT - 480.0:
			last.n += 1; last.label.text = "%s ×%d" % [text, last.n]
			last.label.material.set_shader_parameter("born", clock); return
	var l := word(text, 31, c); l.material.set_shader_parameter("fade_left", 1.0)
	var x := RIGHT - l.get_minimum_size().x
	if not words.is_empty(): x = maxf(x, words[-1].label.position.x + words[-1].label.get_minimum_size().x + 42.0)
	l.position = Vector2(x, river())
	words.append({"label": l, "text": text, "n": 1})

func river() -> float: return get_viewport().get_visible_rect().size.y - RIVER

static func stay(text: String) -> float: return 2.8 if text == GO else 5.0 if text.length() < 50 else 8.0

func begin(d: Dictionary, elapsed: float) -> Dictionary:
	turns[d.turn] = {"id": d.turn, "app": d.app, "since": clock - elapsed, "running": {}, "total": d.get("total", {}), "touched": clock, "tool": ToolLabel.new()}
	return turns[d.turn]

# A setting changed. Take away what should no longer show.
func hush() -> void:
	if events: return
	for w in words: w.label.queue_free()
	words.clear()

func reset() -> void:
	turns.clear(); questions.clear(); rest = ""; stop_note = ""; stop_until = 0.0

func clear() -> void:
	reset(); prefix = ""; shown = ""
	for w in words: w.label.queue_free()
	words.clear()

func snapshot(active: Array) -> void:
	reset()
	for d in active:
		var t := begin(d, d.total.elapsedMs / 1000.0)
		for r in d.running: t.running[r.tool] = r.kind

func cost(total: Dictionary) -> String:
	if total.get("costUsd") == null: return ""
	return "< $0.01" if total.costUsd > 0.0 and total.costUsd < 0.01 else "≈ $%.2f" % total.costUsd

func hold(t: Dictionary, action: String) -> void:
	held = t
	held_doing = action
	held_until = clock + HOLD

func receive(event: String, d: Dictionary) -> void:
	if event == "git.changed":
		var parts: Array[String] = []
		if d.commits > 0: parts.append("%d commit%s" % [d.commits, "" if d.commits == 1 else "s"])
		var u: Dictionary = d.uncommitted
		if u.files > 0: parts.append("%d file%s changed  +%d −%d" % [u.files, "" if u.files == 1 else "s", u.added, u.deleted])
		if d.untracked != null and d.untracked > 0: parts.append("%d new" % d.untracked)
		if parts.is_empty(): parts.append("working copy clean" if d.untracked == 0 else "many new files")
		flow_in("  ·  ".join(parts), GIT, false); return
	if not d.has("turn"): return
	if event == "question.asked":
		questions[d.turn] = d
		return
	if event == "question.cleared":
		questions.erase(d.turn)
		return
	var t: Dictionary = turns[d.turn] if turns.has(d.turn) else begin(d, 0.0)
	t.touched = clock
	if quiet: t.tool.age = INF # No time passes, so none waits for the last to be read.
	t.tool.receive(event, d)
	if d.has("total"):
		t.total = d.total; t.since = clock - d.total.elapsedMs / 1000.0
	match event:
		"context.compacted":
			if not questions.get(d.turn, {}).get("blocks", false): hold(t, "compacting context")
		"tool.started": t.running[d.tool] = d.kind
		"tool.finished":
			t.running.erase(d.tool)
			flow_in(PAST.get(d.kind, "tool") + ("" if d.ok else " failed"), PLAIN if d.ok else FAILED)
		"plan.changed": t.steps = d.steps
		"model.replied":
			t.running.clear() # A reply comes after all tools of the last one. A result can be missing.
			if d.tokens.thinking != null and d.tokens.thinking > 0: flow_in("thought  " + short(d.tokens.thinking), THOUGHT, false)
		"turn.finished":
			turns.erase(d.turn)
			var n := int(d.total.tools.finished)
			var ending: String = {"completed": "finished", "interrupted": "was interrupted", "stopped": "stopped early"}.get(d.outcome, "moved on")
			if d.get("reason") == "limit": ending = "hit its usage limit"
			rest = "%s %s  ·  %s  ·  %d tool%s" % [d.app.capitalize(), ending, span(d.total.elapsedMs / 1000.0), n, "" if n == 1 else "s"]
			rest_until = clock + 90.0
			if desktop_live and d.outcome in ["interrupted", "stopped"]:
				stop_note = d.app.capitalize() + " " + ending
				stop_until = rest_until
			if endings: flow_in("%s %s  %s" % [d.app.capitalize(), ending, span(d.total.elapsedMs / 1000.0)], APP.get(d.app, PLAIN), false)
			show_meter(d.total)

# "4 of 7", and the step being worked on. Once all are done it says so.
func progress(steps: Array) -> String:
	if steps.is_empty(): return ""
	var at := steps.find_custom(func(s): return s.state == "current")
	var done := steps.filter(func(s): return s.state == "done").size()
	if at < 0: return "%d of %d steps done" % [done, steps.size()]
	return "step %d of %d" % [at + 1, steps.size()] + ("  ·  " + steps[at].text if steps[at].text != "" else "")

# Keep the project and activity in a single animated label. Fit the project
# once so a changing tool name or timer never shifts the start of the activity.
func project_header(project: String, room := RIGHT - LEFT) -> void:
	header_room = room
	status.scale = Vector2.ONE
	idle_project = fit(project,room,36)
	active_project = fit(project,room * 0.4,36,1)
	status.pivot_offset.y = status.get_minimum_size().y / 2.0

# A line under the activity. The numbers can need part of it.
func show_step(text: String) -> void:
	text = fit(text, meter.size.x - (meter.get_minimum_size().x + 48.0 if meter.visible and meter.position.y > 60.0 else 0.0))
	if step.text != text: step.text = text

# The tool follows the headline up and down, and starts after the headline.
func below(d: float, text: String) -> void:
	text = fit(text, meter.size.x)
	tool.position.y = lerpf(tool.position.y, under, 1.0 - exp(-d * 9.0)) if tool.text != "" else under
	if tool.text != text:
		tool.text = text
		tool.material.set_shader_parameter("born", clock + wait)
	tool.modulate.a = doing_alpha

func fit(text: String, room: float, pixels := 27, minimum := 12) -> String:
	while text.length() > minimum and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > room: text = text.trim_suffix("…").left(-1).rstrip(" ,.;:·") + "…"
	return text

func usage(total: Dictionary) -> Dictionary:
	if not total.has("tokens"): return {}
	var k: Dictionary = total.tokens
	return {"tokens":int(k.input + k.cacheRead + k.cacheWrite + k.output),
		"thinking":int(k.thinking) if k.thinking != null else 0,"costUsd":total.get("costUsd")}

func show_meter(total: Dictionary) -> void:
	var values := usage(total)
	if values.is_empty(): meter.text = ""; return
	var parts: Array[String] = [short(values.tokens) + " tokens"]
	if values.thinking > 0: parts.append(short(values.thinking) + " thinking")
	parts.append(cost(total) if cost(total) != "" else "cost unavailable")
	meter.text = "    ".join(parts)

# A closed app never reports its end. Keep quiet turns for late results,
# but leave them out of both the activity display and music after 15 minutes.
func live_turns() -> Array:
	return turns.values().filter(func(t): return clock - t.touched < 900.0)

func show_nearby(rows: Dictionary) -> void:
	nearby = rows
	working_elsewhere.clear()
	asking_elsewhere.clear()
	var now := Time.get_unix_time_from_system()
	for id in rows:
		var row: Dictionary = rows[id]
		if row.working:
			working_elsewhere[id] = {"id":id,"app":row.app,"project":row.project,"since":clock - (now - row.started),
				"touched":clock - (now - row.last),"running":{},"total":{},"tool":ToolLabel.new()}
		if row.asking: asking_elsewhere[id] = row

func repository_for(id) -> String:
	return nearby.get(id,{}).get("project",repository_label)

func repository_key(label: String) -> String:
	return label.to_lower() if OS.get_name() == "Windows" else label

# A queued headline still represents its repository after the last turn leaves.
func show_repository_names(active: Dictionary, asking: Dictionary, delivering := false) -> bool:
	if not desktop_live or nearby.is_empty(): return false
	var projects := {}
	if delivering: projects[repository_key(repository_label)] = true
	for id in asking: projects[repository_key(repository_for(id))] = true
	for id in active:
		if clock - active[id].touched < 900.0:
			projects[repository_key(repository_for(id))] = true
	return projects.size() > 1

func visible_turns() -> Dictionary:
	return turns if working_elsewhere.is_empty() else turns.merged(working_elsewhere)

func visible_questions() -> Dictionary:
	return questions if asking_elsewhere.is_empty() else questions.merged(asking_elsewhere)

func _process(d: float) -> void:
	clock += d
	var current = null
	var live := live_turns()
	var asking := visible_questions()
	for t in working_elsewhere.values():
		if clock - t.touched < 900.0: live.append(t)
	# A form can take the most recent turn out of the running, even mid-hold.
	var candidates := live
	if desktop_live and not asking.is_empty():
		var working := live.filter(func(t): return not asking.get(t.id, {}).get("blocks", false))
		if not working.is_empty(): candidates = working
	for t in candidates:
		if current == null or t.touched >= current.touched: current = t
	var holding: bool = clock < held_until and candidates.any(func(t): return is_same(t, held))
	if holding: current = held
	var line := rest if clock < rest_until else ""
	# Work is over, but not for you. An open question outlasts the result.
	if current == null and not asking.is_empty(): line = "%s is %s" % [asking.values()[-1].app.capitalize(), WAITING]
	var subject := line
	if current != null:
		# Tools sent together are logged as started at once, but mostly run in turn. The oldest is at work.
		var word_now: String = NOW.get(current.running.values()[0], "using a tool") if not current.running.is_empty() else ("thinking" if current.app == "claude" else "working")
		if asking.get(current.id, {}).get("blocks", false): word_now = WAITING
		if desktop_live and (word_now == WAITING) != (held_doing == WAITING): holding = false
		if holding: word_now = held_doing
		elif not is_same(current, held) or word_now != held_doing: hold(current, word_now)
		subject = current.app
		line = "%s is %s  ·  %s" % [current.app.capitalize(), word_now, span(clock - current.since)]
		if live.size() > 1: line += "   +%d more" % (live.size() - 1)
		show_meter(current.total)
	elif line == "" or clock >= rest_until: meter.text = "" # An open question keeps the line, but not the numbers.
	var detail := progress(current.get("steps", [])) if current != null else ""
	if idle_project != "" and prefix == "":
		if current != null:
			var label := fit(current.project,header_room * 0.4,36,1) if current.has("project") else active_project
			line = label + " · " + line
		else:
			detail = line # Keep the last turn's result below the project.
			line = idle_project
			subject = "idle"
	if desktop_live:
		var notices := PackedStringArray()
		if asking.size() > 1:
			notices.append("%d chats need answers" % asking.size())
		elif asking.size() == 1 and current != null and held_doing != WAITING:
			var question: Dictionary = asking.values()[0]
			notices.append(question.get("project",question.app.capitalize()) + " needs an answer")
		var showing_result := current == null and asking.is_empty() and clock < rest_until
		if clock < stop_until and not (showing_result and rest.begins_with(stop_note)):
			notices.append(stop_note)
		if not notices.is_empty():
			if detail != "": notices.append(detail)
			detail = "  ·  ".join(notices)
	if prefix != "": line = prefix + ("  ·  " + line if line != "" else "")
	if subject != shown:
		# Letters arrive for a new line, not for each new word in it. A replay changes too fast even for that, so they arrive once.
		if prefix == "" or shown == "": status.material.set_shader_parameter("born", clock)
		shown = subject
		status.add_theme_color_override("font_color", APP.get(current.app, PLAIN) if current != null else PLAIN)
	if status.text != line: status.text = line
	var width := status.get_minimum_size().x
	if idle_project != "" or header_room < RIGHT - LEFT:
		status.scale = Vector2.ONE * minf(1.0,header_room / maxf(1.0,width))
	var space := minf(header_room, meter.size.x - width * status.scale.x - 24)
	meter.position.y = 80 if meter.get_minimum_size().x > space else 37
	status.material.set_shader_parameter("width", status.get_minimum_size().x)
	for t in turns.values(): t.tool.step(d)
	doing = current.tool.text if current != null else ""
	doing_alpha = current.tool.alpha if current != null else 0.0
	show_step(detail)
	below(d, doing if tells else "")
	status.material.set_shader_parameter("sweep", 1.0 if current != null or subject == "idle" else 0.0)
	busy = lerpf(busy, 1.0 if current != null else 0.0, 1.0 - exp(-d * 1.5))
	# Words drift into the past, faster while newer ones are still waiting off screen.
	if not words.is_empty():
		var end: float = words[-1].label.position.x + words[-1].label.get_minimum_size().x
		var speed := (16.0 if current == null else 30.0) + maxf(0.0, end - RIGHT) * 1.6
		for w in words: w.label.position = Vector2(w.label.position.x - speed * d, river())
		if words[0].label.position.x < -500.0: words.pop_front().label.queue_free()
	for c in get_children(): c.material.set_shader_parameter("clock", clock)
