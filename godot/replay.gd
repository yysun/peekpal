# Plays what happened while nobody watched, then hands the screen back to live. The server only knows a start time.
# Speed, gaps, the last visit and going back are decided here.
extends Node
signal note(text: String)
signal story(markdown: String)
signal lived # The past has left the screen.
const BACK := {KEY_1: ["last hour", 3600.0], KEY_2: ["last day", 86400.0], KEY_3: ["last week", 604800.0]}
const READING := 6.0 # A story needs this long to be written and read.
var longest := 85.0 # Seconds on screen, however much there is.
const READABLE := 900 # More events than this cannot be read in that time.
var client: Node
var live: Node2D
var past: Node2D
var file := "user://visits.cfg"
var clock := 0.0
var queue: Array = [] # [seconds, event, data], all of it, so the viewer can move back and forth
var next := 0
var opening := "" # The story on screen when the replay begins.
var spot := 0.0 # Where playback is, in seconds on screen.
var length := 0.0
var paused := false
var waiting := false
var playing := false
var automatic := false
var asked_from := 0.0
var incomplete := false # Some missed work was never shown, so keep the old visit.
var newest := 0.0
var saved := 0.0
var seen := {}
var finished := 0

func iso(t: float) -> String:
	return "%s.%03dZ" % [Time.get_datetime_string_from_unix_time(int(t)), int(fposmod(t, 1.0) * 1000.0)]

func unix(at: String) -> float:
	return Time.get_unix_time_from_datetime_string(at.substr(0, 19)) + at.substr(20, 3).to_float() / 1000.0

func local(at: String) -> String:
	var d := Time.get_datetime_dict_from_unix_time(int(unix(at)) + int(Time.get_time_zone_from_system().bias) * 60)
	return "%s %d %s %02d:%02d" % [["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][d.weekday], d.day,
		["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][d.month - 1], d.hour, d.minute]

func visit() -> float:
	var c := ConfigFile.new()
	return c.get_value("visits", client.project.sha256_text(), 0.0) if c.load(file) == OK else 0.0

func save_visit() -> void:
	# Live arrives a moment after the fact. Leave that moment open unless something newer was shown.
	var c := ConfigFile.new(); c.load(file)
	c.set_value("visits", client.project.sha256_text(), maxf(Time.get_unix_time_from_system() - 2.0, newest)); c.save(file)
	saved = clock

func show_past(on: bool) -> void:
	var was := playing
	playing = on; paused = false; past.visible = on; live.visible = not on
	if was and not on: lived.emit()

func ask(since: float, auto: bool) -> void:
	# Going back in the middle of a replay leaves missed work unseen.
	if not auto and automatic and (waiting or playing): incomplete = true
	automatic = auto; asked_from = since; waiting = true; queue.clear(); seen.clear(); show_past(false)
	note.emit("looking for earlier activity")
	client.ask(iso(since))

func connected(up: bool) -> void:
	if not up:
		waiting = false; queue.clear(); show_past(false); return
	var now := Time.get_unix_time_from_system()
	var last := visit()
	if last > 0.0 and (incomplete or now - last > 60.0): ask(maxf(last, now - 604800.0), true)
	else: go_live()

func go_live(text := "") -> void:
	waiting = false; queue.clear(); show_past(false)
	if text == "" and incomplete: text = "earlier activity may be incomplete"
	if client.up: note.emit(text)

func signature(event: String, d: Dictionary) -> String:
	return "%s %s %s %s %s" % [event, d.get("app"), d.get("at"), d.get("kind"), d.get("outcome", d.get("ok"))]

func received(event: String, d: Dictionary) -> void:
	if d.has("at"): newest = maxf(newest, unix(d.at))
	if waiting or playing: seen[signature(event, d)] = true

func answered(data: Dictionary) -> void:
	if not waiting: return
	waiting = false
	var bad: bool = data.is_empty() or data.stale
	# Only an answer that reaches back to the last visit can make up for a missing one.
	if bad: incomplete = incomplete or automatic
	elif automatic or asked_from <= visit(): incomplete = false
	var events: Array = data.get("events", [])
	print("HISTORY ", events.size(), " stale" if bad else "")
	if not events.is_empty() and events.size() > READABLE and not events.any(func(e): return e.event == "turn.finished"): events = events.slice(-READABLE)
	if events.is_empty(): go_live("earlier activity unavailable" if bad else ""); return
	past.clear(); past.endings = events.size() > READABLE
	if past.endings: events = events.filter(func(e): return e.event == "turn.finished" or e.event == "story.updated")
	var t := READING
	var before := 0.0
	for e in events:
		var at := unix(e.data.at)
		if before > 0.0: t += clampf((at - before) / 20.0, 0.0, 1.2)
		before = at; queue.append([t, e.event, e.data])
		if e.event == "story.updated": t += READING
	var squeeze := minf(1.0, longest / t)
	for q in queue: q[0] *= squeeze
	# Leave the last line readable before going live.
	next = 0; spot = 0.0; length = t * squeeze + 2.5
	var extra := "  ·  finished turns and stories only" if past.endings else ""
	if data.get("skipped", 0) > 0: extra += "  ·  %d earlier events left out" % data.skipped
	if bad: extra += "  ·  may be incomplete"
	note.emit("replaying earlier activity" + extra)
	show_past(true)
	opening = data.story if data.get("story") is String else "# No story was saved from this time"
	story.emit(opening)

func key(code: int) -> void:
	if not client.up: return
	if BACK.has(code): ask(Time.get_unix_time_from_system() - BACK[code][1], false)
	elif code == KEY_SPACE and playing: paused = not paused
	elif code == KEY_ESCAPE and (waiting or playing):
		# Choosing live means the rest was not wanted.
		incomplete = false; go_live()

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo: key(e.keycode)

func _process(d: float) -> void:
	clock += d
	if not playing:
		if client.up and not waiting and not incomplete and clock - saved > 5.0: save_visit()
		return
	if not paused: spot += d
	while next < queue.size() and queue[next][0] <= spot: show_event(queue[next]); next += 1
	if next >= queue.size() and spot >= length: print("LIVE ", live.turns.size()); finished += 1; go_live()

func show_event(q: Array) -> void:
	if seen.has(signature(q[1], q[2])): return
	past.prefix = local(q[2].at)
	if q[1] == "story.updated":
		if not past.quiet: story.emit(q[2].markdown)
	else: past.receive(q[1], q[2])
	if not past.quiet: print("REPLAY ", snappedf(clock, 0.1), " ", q[1])

# Rebuild the picture at that moment. Only the last few events enter the river.
func seek(to: float) -> void:
	if not playing: return
	spot = clampf(to, 0.0, length); next = 0; past.clear()
	var until := queue.filter(func(q): return q[0] <= spot).size()
	past.quiet = true
	while next < until:
		if next >= until - 6: past.quiet = false
		show_event(queue[next]); next += 1
	past.quiet = false
	var told := queue.slice(0, until).filter(func(q): return q[1] == "story.updated")
	story.emit(told[-1][2].markdown if not told.is_empty() else opening)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and client != null and client.up and not waiting and not playing and not incomplete: save_visit()
