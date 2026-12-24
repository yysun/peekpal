extends Node3D
# PeekPal Kart: running turns are karts on a circuit, and stories, events and commits pop up on the way. Nobody steers, and nobody wins.
# track.gd draws the park, kart.gd drives, pops.gd shows what comes up. The client, replay, controls and activity line are the other viewers' own files.
const TINT := {"claude": Color(1.0, 0.47, 0.17), "codex": Color(0.25, 0.55, 1.0)}
const AMBER := Color(1.0, 0.74, 0.40)
const QUIET := Color(0.80, 0.85, 0.93)
const FAR := 60.0
const LINGER := 90.0 # Without work or a new story for this long, the karts go to the pits.
var clock := 0.0
var client: Node
var act: Node2D
var past: Node2D
var replay: Node
var controls: HBoxContainer
var live_story := ""
var flash := ColorRect.new()
var idle := 0.0 # Seconds without work or a new story, live only.
var awake := 0.0
var pressed := false
var awake_to := 0.0
var track: Node3D
var karts: Array[Node3D] = []
var pops: Node3D # What is on the road now: the live one, or that of a replay.
var live: Node3D
var then: Node3D
var title := Label.new()
var parts := Label.new()
var eye := Camera3D.new()
var look := Vector3(0, 11, 0)
var heading := Vector3.RIGHT
var rest := 1.0
var glide := 10.0
var far := false
var star: Node3D # The kart the camera rides behind.
var foot := Label.new()
var chart := Control.new()
var bold := SystemFont.new()
var thin := SystemFont.new()

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--" + k + "="): return a.get_slice("=", 1)
	return d

func _ready() -> void:
	bold.font_names = ["Avenir Next", "Helvetica Neue"]; bold.font_weight = 800; thin.font_names = bold.font_names; thin.font_weight = 600
	light(); track = load("res://track.gd").new(); add_child(track); randomize()
	live = road(); pops = live
	for app in ["claude", "codex"]: hire(app)
	star = karts[0]; eye.far = 900; add_child(eye)
	hud(); connect_stream()

func road() -> Node3D:
	var p: Node3D = load("res://pops.gd").new(); p.track = track; p.bold = bold; p.thin = thin; add_child(p); return p

func light() -> void:
	var env := Environment.new(); var sky := Sky.new(); var air := ProceduralSkyMaterial.new()
	air.sky_top_color = Color(0.06, 0.26, 0.68); air.sky_horizon_color = Color(0.36, 0.64, 0.92); air.ground_horizon_color = air.sky_horizon_color; air.ground_bottom_color = Color(0.36, 0.62, 0.30); sky.sky_material = air
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.55; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true; env.fog_light_color = Color(0.45, 0.68, 0.90); env.fog_density = 0.0008; eye.environment = env
	var sun := DirectionalLight3D.new(); sun.light_color = Color(1.0, 0.90, 0.76); sun.light_energy = 1.25; sun.rotation = Vector3(-0.75, 0.7, 0); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 220; add_child(sun)

func hud() -> void:
	var layer := CanvasLayer.new(); add_child(layer)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT); flash.color = Color(1.0, 0.98, 0.92, 0.0); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(flash)
	for low in [false, true]: # The words are light, so the sky and the lawn darken behind them.
		var g := Gradient.new(); g.set_color(0, Color(0.03, 0.05, 0.12, 0.85)); g.set_color(1, Color(0.03, 0.05, 0.12, 0.0)); var t := GradientTexture2D.new(); t.gradient = g
		t.fill_from = Vector2(0, 1.0 if low else 0.0); t.fill_to = Vector2(0, 0.0 if low else 1.0); var r := TextureRect.new(); r.texture = t; layer.add_child(r); r.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if low else Control.PRESET_TOP_WIDE)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.offset_top = -90 if low else 0; r.offset_bottom = 0 if low else 150
	foot.add_theme_font_override("font", thin); foot.add_theme_font_size_override("font_size", 17); foot.add_theme_color_override("font_color", QUIET); foot.text = "waiting for peekpal serve"; layer.add_child(foot)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); foot.offset_left = 96; foot.offset_top = -44
	for l in [title, parts]:
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.14)); l.add_theme_constant_override("outline_size", 14); l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; layer.add_child(l)
	title.add_theme_font_override("font", bold); title.add_theme_font_size_override("font_size", 62); title.add_theme_color_override("font_color", Color(1.0, 0.95, 0.84)); title.position = Vector2(96, 82); title.size = Vector2(1728, 84)
	parts.add_theme_font_override("font", thin); parts.add_theme_font_size_override("font_size", 28); parts.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0)); parts.position = Vector2(96, 164); parts.size = Vector2(1728, 40)
	layer.add_child(chart); chart.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); chart.offset_left = -235; chart.offset_top = -115; chart.draw.connect(draw_chart)
	act = load("res://pulse.gd").new(); past = load("res://pulse.gd").new(); past.visible = false
	for a in [act, past]: a.font = thin; layer.add_child(a); a.happened.connect(func(event, d): if a.visible: react(event, d) elif a == act and event == "git.changed": trophies(d)) # A commit during a replay still gets its cup.
	past.cleared.connect(func(): if replay.playing and pops == then: turn_to(true))
	controls = load("res://controls.gd").new(); controls.font = thin; layer.add_child.call_deferred(controls)

func connect_stream() -> void:
	client = load("res://story_client.gd").new(); client.project = arg("project", OS.get_environment("PWD")); client.port = int(arg("port", "4321"))
	client.connected.connect(func(up):
		awake_to = 1.0 if up else 0.0
		if not up: act.reset(); foot.text = "disconnected  ·  last story shown  ·  reconnecting"
		replay.connected(up)
		print("CONNECTED " if up else "DISCONNECTED ", snappedf(clock, 0.1)))
	client.story.connect(func(md):
		print("STORY ", snappedf(clock, 0.1), " ", md.get_slice("\n", 0)); live_story = md
		if not replay.playing: story(md))
	client.active.connect(act.snapshot)
	client.activity.connect(func(event, data): print("ACTIVITY ", snappedf(clock, 0.1), " ", event); act.receive(event, data); replay.received(event, data))
	replay = load("res://replay.gd").new(); replay.client = client; replay.live = act; replay.past = past; controls.replay = replay
	replay.file = arg("visits", replay.file); replay.longest = float(arg("longest", str(replay.longest))); client.history.connect(replay.answered)
	replay.story.connect(func(md):
		print("PAST ", md.get_slice("\n", 0))
		if pops == live: turn_to(true)
		story(md))
	replay.lived.connect(func():
		print("NOW ", live_story.get_slice("\n", 0)); turn_to(false)
		if live_story != "": story(live_story)
		else: title.text = ""; parts.text = "")
	replay.note.connect(func(text):
		var replaying: bool = replay.waiting or text.begins_with("replaying")
		foot.text = text if replaying else "live  ·  127.0.0.1:%d%s%s" % [client.port, arg("note", ""), "  ·  " + text if text != "" else ""]
		foot.add_theme_color_override("font_color", AMBER if replaying else QUIET))
	add_child(client); add_child(replay)

# A replay has a road of its own. The live headlines and cups wait, and the cars are shared.
func turn_to(back: bool) -> void:
	var replaying := then != null # Moving through a replay should not flash at every step.
	if replaying: then.queue_free(); then = null
	if back: then = road()
	else: live.again()
	if back != replaying: flash.color.a = 0.55
	pops = then if back else live; live.visible = not back; idle = 0.0
	for k in karts: k.turn = null

func now() -> Node2D: return past if past.visible else act

# The same reading of a story as Voyage's kit.gd: headline, what the project is about, and the names of its parts.
func parse(md: String) -> Dictionary:
	var p := {"head": "", "ctx": "", "streams": []}
	for raw in RegEx.create_from_string("\\[([^\\]]*)\\]\\([^)]*\\)").sub(md, "$1", true).split("\n"):
		var l := raw.strip_edges().replace("`", "")
		if l.begins_with("### "): p.streams.append({"name": l.substr(4)})
		elif l.begins_with("# "): p.head = l.substr(2)
		elif l != "" and p.streams.is_empty(): p.ctx = (p.ctx + " " + l).strip_edges()
	if " · " in p.head: p.head = p.head.split(" · ", true, 1)[1]
	return p

# Long headlines get smaller letters before they get cut.
func fit(text: String) -> void:
	var px := 62
	while px > 40 and bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > title.size.x: px -= 2
	title.text = text; title.add_theme_font_size_override("font_size", px)

func story(md: String) -> void:
	var p := parse(md); fit(p.head); parts.text = "   ·   ".join(p.streams.map(func(x): return x.name))
	if pops.heads.is_empty() or pops.heads[-1].name != p.head: now().introduce(p.ctx)
	pops.headline(p); idle = 0.0

func hire(app: String) -> Node3D:
	var k: Node3D = load("res://kart.gd").new(); add_child(k); k.start(track, app, TINT.get(app, Color.WHITE), karts.size()); karts.append(k); return k

func driver(id) -> Node3D:
	for k in karts: if k.turn == id: return k
	return null

# Every running turn has a kart.
func crew() -> void:
	var a := now()
	for id in a.turns:
		var t: Dictionary = a.turns[id]
		if a.clock - t.touched > 900.0 or driver(id) != null: continue
		var spare := karts.filter(func(k): return k.turn == null and k.app == t.app)
		if spare.is_empty() and karts.size() >= 8: continue
		(spare[0] if not spare.is_empty() else hire(t.app)).go(id)
	for k in karts: if k.turn != null and (not a.turns.has(k.turn) or a.clock - a.turns[k.turn].touched > 900.0): k.turn = null

func trophies(d: Dictionary) -> void:
	for i in clampi(int(d.commits), 0, 3): live.cup(float(d.committed.added + d.committed.deleted) / maxf(d.commits, 1.0), star)

# Only file changes and failed commands say what they were. The stream has no file names or commands.
func label(d: Dictionary) -> String:
	return "edit" if d.kind == "edit" and d.ok else "command failed" if d.kind == "command" and not d.ok else ""

# The work not committed yet, or that of the new commits once nothing is left. Git counts every change, also those made by shell commands.
func files(d: Dictionary) -> String:
	var g: Dictionary = d.uncommitted if d.uncommitted.files > 0 else d.committed; var out: Array[String] = []
	if g.files > 0: out.append("%d file%s +%d −%d" % [g.files, "" if g.files == 1 else "s", g.added, g.deleted])
	if d.untracked != null and d.untracked > 0: out.append("%d new" % d.untracked)
	return "  ·  ".join(out)

func react(event: String, d: Dictionary) -> void:
	var k: Node3D = driver(d.turn) if d.has("turn") else null
	if event == "turn.finished" and d.outcome == "stopped" and k != null: k.spin = 1.0
	crew()
	if event == "git.changed":
		trophies(d); var text := files(d)
		if text != "": pops.cube("files", text, star)
		return
	k = driver(d.turn) if d.has("turn") else null
	if k == null: return
	if event == "turn.started": k.boost = 1.0; pops.ring(k, TINT.get(k.app, Color.WHITE)); pops.tell(k, "go!", Color(1.0, 0.95, 0.84))
	elif event == "tool.finished": pops.cube(d.kind if d.ok else "failed", label(d), k)
	elif event == "model.replied" and d.tokens.thinking != null and d.tokens.thinking > 0: pops.cube("thought", "", k)

# A small map of the circuit, with a dot for each kart.
func draw_chart() -> void:
	var spot := func(p: Vector3) -> Vector2: return Vector2(p.x, p.z) * 1.35
	var line := PackedVector2Array(); for i in range(0, track.way.size() + 4, 4): line.append(spot.call(track.at(i)))
	chart.draw_polyline(line, Color(0.05, 0.07, 0.14, 0.75), 13.0, true); chart.draw_polyline(line, Color(0.96, 0.96, 0.98, 0.92), 7.0, true)
	for k in karts: chart.draw_circle(spot.call(k.position), 11.0 if k == star else 8.0, Color(0.05, 0.07, 0.14)); chart.draw_circle(spot.call(k.position), 8.5 if k == star else 6.0, TINT.get(k.app, Color.WHITE))

# The kart to ride with: one that is working, and the same one for as long as it works. A spin-out is seen to its end.
func pick() -> void:
	if star.turn != null or star.spin > 0.0: return
	var working := karts.filter(func(k): return k.turn != null)
	if not working.is_empty(): star = working[0]; glide = 0.0; far = eye.position.distance_to(star.position) > FAR

# Low and close behind the kart, turning a little later than it does. In the pits it stands beside the kart and looks over to the headline.
func film(d: float) -> void:
	pick(); glide += d; var ahead: Vector3 = track.ahead(star.s); heading = heading.slerp(ahead, 1.0 - exp(-d * 3.2)).normalized()
	rest = lerpf(rest, 1.0 if star.parked else 0.0, 1.0 - exp(-d * 1.2))
	var from: Vector3 = star.position - heading * (9.0 + star.boost * 1.6) + Vector3.UP * 4.0; var to: Vector3 = star.position + heading * 12.0 + Vector3.UP * 1.3
	var beside: Vector3 = star.position + ahead.cross(Vector3.UP) * 15.0 - ahead * (9.0 + 4.0 * sin(clock * 0.1)) + Vector3.UP * 5.0
	from = from.lerp(beside, smoothstep(0.0, 1.0, rest)); to = to.lerp(Vector3(0, 9.5, 10), smoothstep(0.0, 1.0, rest))
	# A change to a kart nearby is a glide. Further away it is a cut behind a flash.
	if far: far = false; glide = 10.0; heading = ahead; rest = 0.0; flash.color.a = 0.55; film(0.0); return
	var e := 1.0 if glide > 2.5 else 1.0 - exp(-d * (1.0 + glide * glide * 5.0))
	eye.position = eye.position.lerp(from, e); look = look.lerp(to, e); eye.look_at(look); eye.fov = lerpf(68.0 + 9.0 * star.boost, 56.0, rest)

func _process(d: float) -> void:
	clock += d; crew(); awake = lerpf(awake, awake_to, 1.0 - exp(-d * 3.0)); flash.color.a *= exp(-d * 4.0)
	idle = idle + d if pops == live and act.busy < 0.05 and awake > 0.9 else 0.0
	for k in karts:
		var gap := fposmod(star.s - k.s, track.length); k.patience = 0.6 if k != star and not k.parked and gap < 22.0 else 1.0
		k.step(d, awake, k != star or idle > float(arg("linger", str(LINGER))), pops.unmet(k)) # A kart nobody watches goes home at once.
	chart.queue_redraw()
	film(d); pops.step(d, clock, star, star.turn != null, eye.position, (-eye.basis.z * Vector3(1, 0, 1)).normalized())
	# Once the headline has been passed, the top of the screen keeps it.
	title.modulate.a = lerpf(title.modulate.a, 0.0 if pops.held() else 1.0, 1.0 - exp(-d * 4.0)); parts.modulate.a = title.modulate.a; chart.modulate.a = 1.0 - rest
	var full := get_viewport().get_visible_rect().size; controls.position = Vector2((full.x - 1000.0) / 2.0, full.y - 54.0)
	for a in [act, past]: a.position = Vector2((full.x - 1920.0) / 2.0, 0)
	# For checks: press this key once the first replay has gone live.
	if not pressed and replay.finished > 0 and arg("press", "") != "": pressed = true; replay.key(arg("press", "").unicode_at(0))
	if arg("report", "") != "" and int(clock) != int(clock - d): print("FPS ", int(clock), " ", Engine.get_frames_per_second())
	if clock > float(arg("quit", "1e9")): get_tree().quit()
