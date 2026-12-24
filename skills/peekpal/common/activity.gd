# What Claude and Codex are doing right now, in words only. The top line is the present. The river below is the recent past.
extends Node2D
const ToolLabel := preload("res://common/tool_label.gd")
const LEFT := 96.0
const RIGHT := 1824.0
const RIVER := 132.0 # From the lower edge.
const APP := {"claude": Color(1.0, 0.62, 0.42), "codex": Color(0.45, 0.72, 1.0)}
const NOW := {"command": "running a command", "edit": "editing", "read": "reading", "search": "searching", "web": "on the web", "agent": "working with a helper", "tool": "using a tool"}
const PAST := {"command": "command", "edit": "edit", "read": "read", "search": "search", "web": "web", "agent": "helper", "tool": "tool"}
const HOLD := 2.0 # Quick tools take turns in milliseconds. Each word on the top line stays long enough to read.
const PLAIN := Color(0.62, 0.70, 0.82)
const FAILED := Color(1.0, 0.36, 0.38)
const THOUGHT := Color(0.76, 0.52, 1.0)
const GIT := Color(0.36, 0.95, 0.62)
var clock := 0.0
var busy := 0.0
var font: Font
var turns := {}
var words: Array = []
var status: Label
var meter: Label
var step: Label # Where the plan stands, under the line it belongs to.
var yours: Label # Your message, for a moment, between the step and the headline.
var tool: Label # What its tool does.
var file: Label # The file it edits or reads.
var yours_left := 0.0
var doing := "" # The same words, for a view that puts them elsewhere.
var doing_alpha := 0.0
var tells := false # Set by a view that shows these three here.
var under := 150.0 # Where that view has room for the last two: below its headline.
const APART := 14.0 # Between them.
const NEXT := 0.6 # What is higher on the screen starts this much sooner.
var wait := 0.0 # How long the headline above them still needs before they start.
var yours_born := -INF
var tool_born := -INF
const FILES := ["edit", "read"]
const YOU := Color(1.0, 0.94, 0.42) # Your messages look the same in every view.
const ABOVE := 122.0 # Your message has the two lines from here to the headline.
var rest := "" # The line that stays after a turn ends.
var rest_until := 0.0
var about := "" # What the project is about. It takes the top line for a moment with each new headline.
var about_left := 0.0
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
	file = word("", 27, Color(0.62, 0.86, 1.0)); file.position = tool.position
	yours = word("", 36, YOU); yours.position = Vector2(LEFT, ABOVE); yours.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	if quiet: return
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

func introduce(text: String) -> void:
	about = text; about_left = 8.0 if text != "" else 0.0
	while font.get_string_size(about, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x > RIGHT - LEFT:
		about = about.trim_suffix("…").rstrip(" ,.;:").left(-1).rstrip(" ,.;:") + "…"

func hear(text: String) -> void:
	var long := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x > RIGHT - LEFT
	yours.add_theme_font_size_override("font_size", 28 if long else 36)
	yours.text = text; yours.size = Vector2(RIGHT - LEFT, 0); yours.position.y = ABOVE if long else ABOVE + 16.0
	yours.material.set_shader_parameter("born", clock)
	yours_born = clock; yours_left = 5.0 if text.length() < 50 else 8.0

func begin(d: Dictionary, elapsed: float) -> Dictionary:
	turns[d.turn] = {"app": d.app, "since": clock - elapsed, "running": {}, "total": d.get("total", {}), "touched": clock, "tool": ToolLabel.new(), "deed": ToolLabel.new(), "file": ToolLabel.new()}
	return turns[d.turn]

func reset() -> void:
	turns.clear(); rest = ""

func clear() -> void:
	reset(); prefix = ""; shown = ""; yours_left = 0.0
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
	var t: Dictionary = turns[d.turn] if turns.has(d.turn) else begin(d, 0.0)
	t.touched = clock
	if quiet: for l in [t.tool, t.deed, t.file]: l.age = INF # No time passes, so none waits for the last to be read.
	t.tool.receive(event, d)
	if not d.get("kind") in FILES: t.deed.receive(event, d)
	if d.get("kind") in FILES or event == "model.replied": t.file.receive(event, d)
	if d.has("total"):
		t.total = d.total; t.since = clock - d.total.elapsedMs / 1000.0
	match event:
		"tool.started": t.running[d.tool] = d.kind
		"tool.finished":
			t.running.erase(d.tool)
			flow_in(PAST.get(d.kind, "tool") + ("" if d.ok else " failed"), PLAIN if d.ok else FAILED)
		"plan.changed": t.steps = d.steps
		"user.words": if tells: hear(d.text)
		"model.replied":
			t.running.clear() # A reply comes after all tools of the last one. A result can be missing.
			if d.tokens.thinking != null and d.tokens.thinking > 0: flow_in("thought  " + short(d.tokens.thinking), THOUGHT, false)
		"turn.finished":
			turns.erase(d.turn)
			var n := int(d.total.tools.finished)
			var ending: String = {"completed": "finished", "interrupted": "was interrupted", "stopped": "stopped early"}.get(d.outcome, "moved on")
			rest = "%s %s  ·  %s  ·  %d tool%s" % [d.app.capitalize(), ending, span(d.total.elapsedMs / 1000.0), n, "" if n == 1 else "s"]
			rest_until = clock + 90.0
			if endings: flow_in("%s %s  %s" % [d.app.capitalize(), ending, span(d.total.elapsedMs / 1000.0)], APP.get(d.app, PLAIN), false)
			show_meter(d.total)

# "4 of 7", and the step being worked on. Once all are done it says so.
func progress(steps: Array) -> String:
	if steps.is_empty(): return ""
	var at := steps.find_custom(func(s): return s.state == "current")
	var done := steps.filter(func(s): return s.state == "done").size()
	if at < 0: return "%d of %d steps done" % [done, steps.size()]
	return "step %d of %d" % [at + 1, steps.size()] + ("  ·  " + steps[at].text if steps[at].text != "" else "")

# A line under the activity. The numbers can need part of it.
func show_step(text: String) -> void:
	text = fit(text, RIGHT - LEFT - (meter.get_minimum_size().x + 48.0 if meter.visible and meter.position.y > 60.0 else 0.0))
	if step.text != text: step.text = text

# The tool, then the file. The file closes up when no tool has anything to say.
func below(d: float, turn) -> void:
	yours.visible = yours_left > 0.0; yours.modulate.a = clampf(yours_left / 0.5, 0.0, 1.0)
	for one in [[tool, "deed"], [file, "file"]]:
		var text := fit(turn[one[1]].text, RIGHT - LEFT) if turn != null else ""
		if one[0].text != text:
			one[0].text = text
			var at := maxf(clock + wait, yours_born + NEXT)
			if one[0] == tool: tool_born = at
			else: at = maxf(at, tool_born + NEXT / 2.0)
			one[0].material.set_shader_parameter("born", at)
		one[0].modulate.a = turn[one[1]].alpha if turn != null else 0.0
	var y := under
	for row in [tool, file]:
		var on: bool = row.text != ""
		row.position.y = lerpf(row.position.y, y, 1.0 - exp(-d * 9.0)) if on and row.visible else y
		row.visible = on
		if on: y += row.get_minimum_size().y + APART

func fit(text: String, room: float) -> String:
	while text.length() > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x > room: text = text.trim_suffix("…").left(-1).rstrip(" ,.;:·") + "…"
	return text

func show_meter(total: Dictionary) -> void:
	if not total.has("tokens"): meter.text = ""; return
	var k: Dictionary = total.tokens
	var parts: Array[String] = [short(k.input + k.cacheRead + k.cacheWrite + k.output) + " tokens"]
	if k.thinking != null and k.thinking > 0: parts.append(short(k.thinking) + " thinking")
	parts.append(cost(total) if cost(total) != "" else "cost unavailable")
	meter.text = "    ".join(parts)

func _process(d: float) -> void:
	clock += d
	var current = null
	# A closed app never reports its end, so hide a turn after 15 quiet minutes, as the server does.
	# Keep its start time, because a long command can still finish.
	var live := turns.values().filter(func(t): return clock - t.touched < 900.0)
	for t in live:
		if current == null or t.touched >= current.touched: current = t
	var holding: bool = clock < held_until and live.any(func(t): return is_same(t, held))
	if holding: current = held
	var line := rest if clock < rest_until else ""
	# It waits for running work, and lets the line about a finished turn be read first. The numbers make room for it.
	var introducing := about_left > 0.0 and current == null and (rest == "" or clock > rest_until - 84.0)
	if introducing: about_left -= d; line = about
	meter.visible = not introducing
	var subject := line
	if current != null:
		# Tools sent together are logged as started at once, but mostly run in turn. The oldest is at work.
		var word_now: String = NOW.get(current.running.values()[0], "using a tool") if not current.running.is_empty() else ("thinking" if current.app == "claude" else "working")
		if holding: word_now = held_doing
		elif not is_same(current, held) or word_now != held_doing: held = current; held_doing = word_now; held_until = clock + HOLD
		subject = current.app
		line = "%s is %s  ·  %s" % [current.app.capitalize(), word_now, span(clock - current.since)]
		if live.size() > 1: line += "   +%d more" % (live.size() - 1)
		show_meter(current.total)
	elif line == "": meter.text = ""
	if prefix != "": line = prefix + ("  ·  " + line if line != "" else "")
	if subject != shown:
		# Letters arrive for a new line, not for each new word in it. A replay changes too fast even for that, so they arrive once.
		if prefix == "" or shown == "": status.material.set_shader_parameter("born", clock)
		shown = subject
		status.add_theme_color_override("font_color", APP.get(current.app, PLAIN) if current != null else PLAIN)
	if status.text != line: status.text = line
	meter.position.y = 80 if status.position.x + status.get_minimum_size().x + 24 > RIGHT - meter.get_minimum_size().x else 37
	status.material.set_shader_parameter("width", status.get_minimum_size().x)
	for t in turns.values(): for l in [t.tool, t.deed, t.file]: l.step(d)
	doing = current.tool.text if current != null else ""
	doing_alpha = current.tool.alpha if current != null else 0.0
	show_step(progress(current.get("steps", [])) if current != null else "")
	yours_left = maxf(yours_left - d, 0.0)
	below(d, current if tells else null)
	status.material.set_shader_parameter("sweep", 1.0 if current != null else 0.0)
	busy = lerpf(busy, 1.0 if current != null else 0.0, 1.0 - exp(-d * 1.5))
	# Words drift into the past, faster while newer ones are still waiting off screen.
	if not words.is_empty():
		var end: float = words[-1].label.position.x + words[-1].label.get_minimum_size().x
		var speed := (16.0 if current == null else 30.0) + maxf(0.0, end - RIGHT) * 1.6
		for w in words: w.label.position = Vector2(w.label.position.x - speed * d, river())
		if words[0].label.position.x < -500.0: words.pop_front().label.queue_free()
	for c in get_children(): c.material.set_shader_parameter("clock", clock)
