extends Node3D
# PeekPal Plane: running turns are small planes on a trip around a small Earth, and stories, events and commits come up on the way. Nobody steers.
# earth.gd draws the world, plane.gd flies, pops.gd shows what comes up. The client, replay, controls and activity line are the other viewers' own files.
const TINT := {"claude": Color(1.0, 0.45, 0.13), "codex": Color(0.18, 0.47, 0.98)}
const AMBER := Color(1.0, 0.74, 0.40)
const QUIET := Color(0.80, 0.85, 0.93)
const HAZE := Color(0.45, 0.74, 0.96)
const LINGER := 90.0 # Without work or a new story for this long, the camera draws back to show the whole Earth.
const MOST := 8
# Places beside, above and ahead of the followed plane, so that the camera behind it sees everyone.
const PLACES := [Vector3(9, 1.5, 9), Vector3(-9, 2, 11), Vector3(17, 3, 21), Vector3(-17, 3.5, 23), Vector3(25, 4, 34), Vector3(-25, 4.5, 36), Vector3(33, 5, 48)]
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
var awake_to := 0.0
var pressed := false
var earth: Node3D
var planes: Array[Node3D] = []
var star: Node3D # The plane the camera follows.
var pops: Node3D # What is in the air now: the live one, or that of a replay.
var live: Node3D
var then: Node3D
var title := Label.new()
var parts := Label.new()
var foot := Label.new()
var bold := SystemFont.new()
var thin := SystemFont.new()
var eye := Camera3D.new()
var from := Vector3.ZERO # The camera near the plane, before resting moves it away.
var look := Vector3.ZERO
var tilt := 0.0
var glide := 10.0
var rest := 0.0
var sun := DirectionalLight3D.new()
var env := Environment.new()
var sky := ShaderMaterial.new()
var dome := MeshInstance3D.new()

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--" + k + "="): return a.get_slice("=", 1)
	return d

func _ready() -> void:
	bold.font_names = ["Avenir Next", "Helvetica Neue"]; bold.font_weight = 800; thin.font_names = bold.font_names; thin.font_weight = 600; randomize()
	earth = load("res://earth.gd").new(); add_child(earth); light(); live = air(); pops = live
	star = hire("claude"); star.s = randf() * earth.length; star.join(null, star, true); star.speed = star.GLIDE
	film(0.0); hud(); connect_stream()

func air() -> Node3D:
	var p: Node3D = load("res://pops.gd").new(); p.earth = earth; p.bold = bold; p.thin = thin; add_child(p); return p

func light() -> void:
	env.background_mode = Environment.BG_COLOR; env.background_color = HAZE; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.70, 0.82, 1.0); env.ambient_light_energy = 0.42
	env.fog_enabled = true; env.fog_sky_affect = 0.0; env.fog_light_color = HAZE; env.fog_density = 0.0025; eye.environment = env; eye.far = 2500; add_child(eye)
	sun.light_color = Color(1.0, 0.93, 0.80); sun.light_energy = 0.95; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 130; add_child(sun)
	sky.shader = load("res://sky.gdshader"); dome.mesh = earth.ball(1500.0); dome.material_override = sky; dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(dome)

func hud() -> void:
	var layer := CanvasLayer.new(); add_child(layer)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT); flash.color = Color(1.0, 0.98, 0.92, 0.0); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(flash)
	for low in [false, true]: # The words are light, so the sky and the sea darken behind them.
		var g := Gradient.new(); g.set_color(0, Color(0.03, 0.05, 0.12, 0.85)); g.set_color(1, Color(0.03, 0.05, 0.12, 0.0)); var t := GradientTexture2D.new(); t.gradient = g
		t.fill_from = Vector2(0, 1.0 if low else 0.0); t.fill_to = Vector2(0, 0.0 if low else 1.0); var r := TextureRect.new(); r.texture = t; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(r); r.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if low else Control.PRESET_TOP_WIDE)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.offset_top = -90 if low else 0; r.offset_bottom = 0 if low else 150
	foot.add_theme_font_override("font", thin); foot.add_theme_font_size_override("font_size", 17); foot.add_theme_color_override("font_color", QUIET); foot.text = "waiting for peekpal serve"; layer.add_child(foot)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); foot.offset_left = 96; foot.offset_top = -44
	for l in [title, parts]:
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.14)); l.add_theme_constant_override("outline_size", 14); l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; layer.add_child(l)
	title.add_theme_font_override("font", bold); title.add_theme_font_size_override("font_size", 62); title.add_theme_color_override("font_color", Color(1.0, 0.95, 0.84)); title.position = Vector2(96, 82); title.size = Vector2(1728, 84)
	parts.add_theme_font_override("font", thin); parts.add_theme_font_size_override("font_size", 28); parts.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0)); parts.position = Vector2(96, 164); parts.size = Vector2(1728, 40)
	act = load("res://pulse.gd").new(); past = load("res://pulse.gd").new(); past.visible = false
	for a in [act, past]: a.font = thin; layer.add_child(a); a.happened.connect(func(event, d): if a.visible: react(event, d) elif a == act and event == "git.changed": commits(d)) # A commit during a replay still gets its balloon.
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

# A replay has an air of its own. The live headlines and balloons wait, and the planes are shared.
func turn_to(back: bool) -> void:
	var replaying := then != null # Moving through a replay should not flash at every step.
	if replaying: then.queue_free(); then = null
	if back: then = air()
	else: live.sweep(); live.again()
	if back != replaying: flash.color.a = 0.55
	pops = then if back else live; live.visible = not back; idle = 0.0
	for p in planes: p.turn = null

func now() -> Node2D: return past if past.visible else act

# The same reading of a story as the other viewers: headline, what the project is about, and the names of its parts.
func parse(md: String) -> Dictionary:
	var p := {"head": "", "ctx": "", "streams": []}
	for raw in RegEx.create_from_string("\\[([^\\]]*)\\]\\([^)]*\\)").sub(md, "$1", true).split("\n"):
		var l := raw.strip_edges().replace("`", "")
		if l.begins_with("### "): p.streams.append({"name": l.substr(4)})
		elif l.begins_with("# "): p.head = l.substr(2)
		elif l != "" and p.streams.is_empty(): p.ctx = (p.ctx + " " + l).strip_edges()
	if " · " in p.head: p.head = p.head.split(" · ", true, 1)[1]
	return p

func story(md: String) -> void:
	var p := parse(md); var px := 62
	while px > 40 and bold.get_string_size(p.head, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > title.size.x: px -= 2
	title.text = p.head; title.add_theme_font_size_override("font_size", px); parts.text = "   ·   ".join(p.streams.map(func(x): return x.name))
	if pops.heads.is_empty() or pops.heads[-1].name != p.head: now().introduce(p.ctx); title.modulate.a = 0.0 # The solid letters come first.
	pops.headline(p); idle = 0.0

# --- Who flies

func hire(app: String) -> Node3D:
	var p: Node3D = load("res://plane.gd").new(); add_child(p); p.start(earth, app, TINT.get(app, Color(0.85, 0.88, 0.95))); planes.append(p); return p

func pilot(id) -> Node3D:
	for p in planes: if p.turn == id: return p
	return null

# Every running turn has a plane.
func crew() -> void:
	var a := now()
	for id in a.turns:
		var t: Dictionary = a.turns[id]
		if a.clock - t.touched > 900.0 or pilot(id) != null: continue
		var spare := planes.filter(func(p): return p.turn == null and p.app == t.app and p.spin <= 0.0)
		if spare.is_empty() and planes.size() >= MOST: continue
		var p: Node3D = hire(t.app) if spare.is_empty() else spare[0]
		if p != star and not (p.visible and PLACES.has(p.place)): p.place = free_place(p)
		p.join(id, star, false)
	for p in planes: if p.turn != null and (not a.turns.has(p.turn) or a.clock - a.turns[p.turn].touched > 900.0): p.turn = null

func free_place(p: Node3D) -> Vector3:
	for spot in PLACES: if not planes.any(func(o): return o != p and o != star and o.visible and o.place == spot): return spot
	return PLACES[-1]

# The plane to follow: one that is working, and the same one for as long as it works. A tumble is seen to its end.
func pick() -> void:
	if star.turn != null or star.spin > 0.0: return
	var working := planes.filter(func(p): return p.turn != null)
	if working.is_empty(): return
	var old := star; star = working[0]; old.place = Vector3(-16.0 if star.place.x > 0.0 else 16.0, 5.0, -10.0); star.place = Vector3.ZERO; glide = 0.0

func commits(d: Dictionary) -> void:
	for i in clampi(int(d.commits), 0, 3): live.balloon(float(d.committed.added + d.committed.deleted) / maxf(d.commits, 1.0), star)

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
	var p: Node3D = pilot(d.turn) if d.has("turn") else null
	if event == "turn.finished" and d.outcome == "stopped" and p != null: p.spin = 1.6
	crew()
	if event == "git.changed":
		commits(d); var text := files(d)
		if text != "": pops.ring("files", text, star)
		return
	p = pilot(d.turn) if d.has("turn") else null
	if p == null: return
	if event == "turn.started":
		if p.boost < 0.9: pops.launch(p) # Moving through a replay can start the same turn many times at once.
		p.boost = 1.0
	elif event == "tool.finished": pops.ring(d.kind if d.ok else "failed", label(d), p)
	elif event == "model.replied" and d.tokens.thinking != null and d.tokens.thinking > 0: pops.ring("thought", "", p)

# --- The camera

# Close behind the plane, turning a little later than it does. Resting, it draws back until the whole Earth is in view.
func film(d: float) -> void:
	pick(); glide += d; rest = move_toward(rest, 1.0 if idle > float(arg("linger", str(LINGER))) else 0.0, d * (0.16 if idle > 0.0 else 0.45))
	var way: Basis = earth.frame(star.s); var up: Vector3 = way.y; var ahead: Vector3 = -way.z; var base: Vector3 = earth.beside(star.s, star.off.x * 0.72, star.off.y * 0.72)
	var want: Vector3 = up * 3.3 - ahead * (9.2 + star.boost * 2.0) + way.x * star.off.x * -0.05; var gaze: Vector3 = up * 0.9 + ahead * 14.0 + way.x * star.pull.x * 0.25
	# Both are kept relative to the plane, so speed does not leave the camera behind.
	var e := 1.0 if glide > 2.5 or d == 0.0 else 1.0 - exp(-d * (1.2 + glide * glide * 5.0)); from = from.lerp(base, e) if d > 0.0 else base; look = look.lerp(gaze, 1.0 - exp(-d * 5.0)) if d > 0.0 else gaze
	tilt = lerpf(tilt, -star.bank * 0.16, 1.0 - exp(-d * 2.5)); var r := smoothstep(0.0, 1.0, rest)
	var near := Transform3D(Basis.looking_at(look - want, up).rotated((look - want).normalized(), -tilt), from + want)
	var side: Vector3 = (up * 0.72 - ahead * 0.62 + way.x * 0.30).normalized(); var there: Vector3 = side * earth.R * 3.6; var above: Vector3 = (up - side * up.dot(side)).normalized()
	var distant := Transform3D(Basis.looking_at(above * earth.R * 0.5 - there, above), there)
	eye.transform = Transform3D(Basis(near.basis.get_rotation_quaternion().slerp(distant.basis.get_rotation_quaternion(), r)), near.origin.lerp(distant.origin, r * r)); eye.fov = lerpf(64.0 + 10.0 * star.boost, 52.0, r)
	env.fog_density = 0.0025 * (1.0 - r) * (1.0 - r); sky.set_shader_parameter("up", eye.position.normalized().lerp(up, 1.0 - r).normalized()); sky.set_shader_parameter("space", smoothstep(0.25, 0.8, r)); dome.position = eye.position
	star.scale = Vector3.ONE * (1.0 + 7.0 * r) # A toy plane that can be seen from space.
	var beam: Vector3 = (-up * 0.85 + ahead * 0.35 + way.x * 0.45).normalized().lerp((eye.basis * Vector3(0.5, -0.55, -0.75)).normalized(), r).normalized(); sun.basis = Basis.looking_at(beam, ahead)

func _process(d: float) -> void:
	clock += d; crew(); awake = lerpf(awake, awake_to, 1.0 - exp(-d * 3.0)); flash.color.a *= exp(-d * 4.0)
	var quiet: bool = pops == live and act.busy < 0.05 and awake > 0.9 and not pops.unmet(star)
	idle = idle + d if quiet else 0.0
	star.step(d, awake, pops.unmet(star), pops.goal(star), null)
	for p in planes: if p != star: p.scale = Vector3.ONE; p.step(d, awake, pops.unmet(p), pops.goal(p), star)
	var working: bool = star.turn != null
	if rest > 0.0 and not pops.heads.is_empty() and pops.heads[-1].s >= 0.0: pops.again()
	film(d); pops.step(d, clock, star, working, eye, rest)
	# Once the headline has been passed, the top of the screen keeps it.
	title.modulate.a = lerpf(title.modulate.a, 0.0 if pops.held() else 1.0, 1.0 - exp(-d * 4.0)); parts.modulate.a = title.modulate.a
	var full := get_viewport().get_visible_rect().size; controls.position = Vector2((full.x - 1000.0) / 2.0, full.y - 54.0)
	for a in [act, past]: a.position = Vector2((full.x - 1920.0) / 2.0, 0)
	# For checks: press this key once the first replay has gone live.
	if not pressed and replay.finished > 0 and arg("press", "") != "": pressed = true; replay.key(arg("press", "").unicode_at(0))
	if arg("report", "") != "" and int(clock) != int(clock - d): print("AT ", int(clock), " FPS ", Engine.get_frames_per_second(), " SPEED ", snappedf(star.speed, 0.1), " REST ", snappedf(rest, 0.01))
	if clock > float(arg("quit", "1e9")): get_tree().quit()
