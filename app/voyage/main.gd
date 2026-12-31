extends Node3D
# PeekPal Voyage: a ship flies through space. Every event is a star it meets, every story a headline that waits ahead and then stays behind.
# road.gd holds what is met on the way, ship.gd the ship, chase.gd the camera. The client, replay, controls and activity words are Living Type's own files.
const Pulse := preload("res://common/pulse.gd")
const Road := preload("res://voyage/road.gd")
const AMBER := Color(1.0, 0.74, 0.40)
const QUIET := Color(0.45, 0.52, 0.66)
const READ := 6.5 # A new headline is left alone this long.
const LINGER := 30.0 # Once the chats have stopped, the last headline waits this long before it is passed.
var kit: RefCounted = load("res://voyage/kit.gd").new()
var clock := 0.0
var client: Node
var act: Node2D
var past: Node2D
var replay: Node
var live: Node3D
var then: Node3D # The journey being replayed.
var road: Node3D
var ship: Node3D
var eye: Camera3D
var hud: CanvasLayer
var foot: Label
var flash: ColorRect
var dust: Array[ShaderMaterial] = []
var ribbon := ImmediateMesh.new()
var queue: Array[String] = []
var live_story := ""
var busy_until := 0.0
var idle := 0.0 # Seconds without work or a new story, live only.
var relay := 0.0 # A replay was moved. Lay out its past once the slider rests.
var pressed := false
var speed := 0.0
var burst := 0.0
var think := 0.0
var hit := 0.0
var loose := 0.0
var loose_to := 0.0
var awake := 0.0
var awake_to := 0.0
var app := Color(1.0, 0.47, 0.17)
var drift := Vector3.ZERO

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="): return a.get_slice("=", 1)
	return d

# The desktop package contains the original JPEGs. Exported projects can
# instead provide an imported texture through Godot's resource remapping.
static func nebula(number: int) -> Texture2D:
	var path := "res://voyage/nebula%d.jpg" % number
	if FileAccess.file_exists(path + ".import") or not FileAccess.file_exists(path): return load(path)
	return decode_sky(path)

static func decode_sky(path: String) -> Texture2D:
	var image := Image.new()
	if image.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Could not decode " + path)
		return null
	return ImageTexture.create_from_image(image)

func _ready() -> void:
	randomize(); var env := Environment.new(); var sky := Sky.new(); sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.sky_material = kit.shade("cosmos", {"n1": nebula(1), "n2": nebula(2), "n3": nebula(3)})
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.20, 0.27, 0.55); env.ambient_light_energy = 0.55
	env.glow_enabled = true; env.glow_intensity = 0.75; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.05; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 5.0
	eye = load("res://common/chase.gd").new(); eye.near = 0.2; eye.far = 60000.0; eye.environment = env; add_child(eye)
	var sun := DirectionalLight3D.new(); sun.light_color = Color(1.0, 0.93, 0.84); sun.light_energy = 1.5; sun.rotation = Vector3(-0.75, 0.75, 0); add_child(sun)
	for k in [[24000, 130.0, 0.030, 0.95], [16000, 340.0, 0.075, 0.75]]:
		var m: ShaderMaterial = kit.shade("dust", {"box": k[1], "grain": k[2], "gain": k[3]}); dust.append(m); kit.put(kit.quads(k[0]), m, self, true)
	var cloud: ShaderMaterial = kit.shade("cloud"); dust.append(cloud); kit.put(kit.quads(70), cloud, self, true)
	kit.put(ribbon, kit.trail, self, true); ship = load("res://voyage/ship.gd").new(kit); add_child(ship)
	live = Road.new(); live.kit = kit; add_child(live); live.begin(400.0); road = live
	build_hud(); connect_stream()

func build_hud() -> void:
	hud = CanvasLayer.new(); add_child(hud)
	flash = ColorRect.new(); flash.set_anchors_preset(Control.PRESET_FULL_RECT); flash.color = Color(0.55, 0.70, 1.0, 0.0); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glass := CanvasLayer.new(); glass.layer = 0; add_child(glass); glass.add_child(flash)
	foot = Label.new(); foot.add_theme_font_override("font", kit.thin); foot.add_theme_font_size_override("font_size", 17); foot.add_theme_color_override("font_color", QUIET)
	foot.text = "waiting for activity"; hud.add_child(foot)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); foot.offset_left = 96; foot.offset_top = -44
	act = Pulse.new(); past = Pulse.new(); past.visible = false
	for a in [act, past]: a.font = kit.thin; hud.add_child(a)

func connect_stream() -> void:
	for a in [act, past]:
		a.said.connect(func(kind): if a.visible: road.star(kind); burst = 1.0)
		a.happened.connect(func(event, data): if a.visible: react(event, data))
	past.cleared.connect(func():
		queue.clear(); busy_until = 0.0
		if replay.playing: turn_to(true); relay = 0.25)
	client = load("res://voyage/story_client.gd").new(); client.project = arg("project", OS.get_environment("PWD")); client.port = int(arg("port", "4321"))
	client.connected.connect(func(up):
		awake_to = 1.0 if up else 0.0
		if not up: act.reset(); foot.text = "disconnected  ·  last story shown  ·  reconnecting"
		replay.connected(up)
		print("CONNECTED " if up else "DISCONNECTED ", snappedf(clock, 0.1)))
	client.story.connect(func(m):
		print("STORY ", snappedf(clock, 0.1), " ", m.get_slice("\n", 0))
		live_story = m
		if replay.playing: missed.append(m)
		else: queue.append(m))
	client.active.connect(act.snapshot)
	client.activity.connect(func(event, data): print("ACTIVITY ", snappedf(clock, 0.1), " ", event); act.receive(event, data); replay.received(event, data))
	replay = load("res://voyage/replay.gd").new(); replay.client = client; replay.live = act; replay.past = past
	replay.file = arg("visits", replay.file); replay.longest = float(arg("longest", str(replay.longest))); client.history.connect(replay.answered)
	replay.story.connect(func(m):
		print("PAST ", m.get_slice("\n", 0))
		if road == live: turn_to(true)
		queue.append(m))
	replay.lived.connect(func():
		print("NOW ", live_story.get_slice("\n", 0)); turn_to(false); queue.assign(missed); missed.clear()
		if queue.is_empty() and live_story != "": queue.append(live_story))
	replay.note.connect(func(text):
		var replaying: bool = replay.waiting or text.begins_with("replaying")
		foot.text = text if replaying else "live  ·  127.0.0.1:%d%s%s" % [client.port, arg("note", ""), "  ·  " + text if text != "" else ""]
		foot.add_theme_color_override("font_color", AMBER if replaying else QUIET))
	var controls := load("res://common/controls.gd").new() as HBoxContainer; controls.replay = replay; controls.font = kit.thin
	add_child(client); add_child(replay); hud.add_child(controls)

var missed: Array[String] = [] # Live stories told during a replay.

# A replay is another journey. Live waits where it was.
func turn_to(back: bool) -> void:
	busy_until = 0.0; flash.color.a = 0.55; relay = 0.0
	if then != null: then.queue_free(); then = null
	if back:
		then = Road.new(); then.kit = kit; add_child(then)
		then.begin(400.0 + minf(replay.queue.size() * 9.0 + 180.0 * replay.queue.filter(func(q): return q[1] == "story.updated").size(), 30000.0)); then.clock = clock
	road = then if back else live; live.visible = not back; eye.ready_once = false

# What each event does besides its star.
func react(event: String, d: Dictionary) -> void:
	match event:
		"turn.started": ring(kit.TINT.get(d.app, app), 26.0)
		"model.replied":
			if d.tokens.thinking != null and d.tokens.thinking > 0: think = clampf(log(d.tokens.thinking) / 8.0, 0.4, 1.0)
		"turn.finished":
			ring({"completed": kit.TINT.get(d.app, app), "stopped": Color(1.0, 0.12, 0.08)}.get(d.outcome, Color(0.45, 0.52, 0.65)), 60.0)
			if d.outcome == "stopped": hit = 1.0 # Only a whole turn ending in an error shakes the ship. A failed command is routine.
		"git.changed":
			# Lines not committed yet gather around the ship. A commit turns them into a planet.
			var u: Dictionary = d.uncommitted; var c: Dictionary = d.committed; var new: float = d.untracked if d.untracked != null else 40.0
			loose_to = clampf(log(1.0 + u.added + u.deleted + new * 20.0) / 7.0, 0.0, 1.0)
			for i in clampi(int(d.commits), 0, 3): road.planet(road.s + 105.0 + 45.0 * i, float(c.added + c.deleted) / maxf(d.commits, 1.0))

func ring(c: Color, size: float) -> void: road.wave(ship.position, c, size, ship.basis)

# Nothing new is coming, so the last headline is let go. The ship passes it, then drifts.
func rest(d: float) -> void:
	if road != live or awake < 0.9: return
	idle = idle + d if act.busy < 0.05 and queue.is_empty() else 0.0
	if idle > float(arg("linger", str(LINGER))) and road.release(): print("PASSED ", snappedf(clock, 0.1))

func tell(d: float) -> void:
	if relay > 0.0:
		relay -= d
		if relay <= 0.0 and road == then: then.lay(replay.queue.slice(0, replay.next))
	if clock < busy_until or awake < 0.9 or queue.is_empty(): return
	while queue.size() > 1: # Too many to read one by one. The older ones still get their place on the way.
		var md: String = queue.pop_front(); var head: String = md.get_slice("\n", 0); var now: Dictionary = road.headline()
		if head == queue[0].get_slice("\n", 0) or (not now.is_empty() and head == now.md.get_slice("\n", 0)): continue
		road.aside(md, road.s + 260.0 + 150.0 * queue.size())
	if road.story(queue.pop_front()): busy_until = clock + READ; idle = 0.0

func _process(d: float) -> void:
	clock += d
	if arg("tour", "") == "": eye.cruise(d)
	else: tour()
	if arg("report", "") != "" and int(clock) != int(clock - d): print("FPS ", int(clock), " ", Engine.get_frames_per_second())
	# For checks: press this key once the first replay has gone live.
	if not pressed and replay.finished > 0 and arg("press", "") != "": pressed = true; replay.key(arg("press", "").unicode_at(0))
	if clock > float(arg("quit", "1e9")): get_tree().quit()
	var now := past if past.visible else act; tell(d); rest(d)
	for t in now.visible_turns().values(): app = app.lerp(kit.TINT.get(t.app, app), 1.0 - exp(-d * 2.0))
	burst *= exp(-d * 0.5); think *= exp(-d * 0.42); hit *= exp(-d * 2.4); awake = lerpf(awake, awake_to, 1.0 - exp(-d * 3.0)); flash.color.a *= exp(-d * 4.0)
	loose = lerpf(loose, 0.0 if past.visible else loose_to, 1.0 - exp(-d * 1.5))
	# Work moves the ship. At rest it only drifts, once it has met everything ahead.
	var want: float = maxf(2.5 + 18.0 * now.busy + 9.0 * burst, 17.0 if road.unmet() else 0.0) * awake
	speed = lerpf(speed, want, 1.0 - exp(-d * 1.2)); road.s += speed * d; road.app = app; fly(d, now.busy)
	road.step(d, clock, eye)
	for g in {"clock": clock, "busy": now.busy * awake, "think": think, "hit": hit, "loose": loose}.keys(): RenderingServer.global_shader_parameter_set(g, {"clock": clock, "busy": now.busy * awake, "think": think, "hit": hit, "loose": loose}[g])
	# Only center the activity. The footer already anchors to the viewport.
	var full := get_viewport().get_visible_rect().size
	for a in [act, past]: a.position.x = (full.x - 1920.0) / 2.0

func fly(d: float, busy: float) -> void:
	var s: float = road.s; var b: Basis = kit.along(s); var bend: float = (kit.along(s + 14.0).z - b.z).dot(b.x)
	ship.position = kit.at(s) + b.y * sin(clock * 0.9) * 0.16 + b.x * sin(clock * 0.61) * 0.22
	ship.basis = b * Basis.from_euler(Vector3(sin(clock * 0.8) * 0.03, 0, bend * 5.0 + sin(clock * 0.47) * 0.10 + sin(clock * 47.0) * hit * 0.16))
	# Activity fades by 98% in 2.6 seconds, even if the ship is still catching up to old events.
	var has_story: bool = not road.heads.is_empty()
	var flare := lerpf(0.65 if has_story else 0.28, 1.0, busy)
	var trail := lerpf(0.30 if has_story else 0.15, 1.0, busy)
	ship.burn(app, busy, awake, clock, flare)
	kit.trail.set_shader_parameter("power", trail)
	var from: float = road.start; var middle := Vector3.ZERO
	for i in 4: middle += kit.at(lerpf(from, s, i / 3.0)) / 4.0
	eye.jolt = hit; eye.rush = clampf((speed - 20.0) / 12.0, 0.0, 1.0); eye.step(d, ship.position, b, middle)
	drift += b.z * -speed * 0.55 * d; var near := 1.0 - smoothstep(60.0, 700.0, eye.view.z)
	for m in dust: m.set_shader_parameter("flight", -b.z * speed * 1.55); m.set_shader_parameter("drift", drift); m.set_shader_parameter("near", near)
	ribbon.clear_surfaces()
	if s < from + 4.0: return
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-0.86, 0.86]: # One from each engine. They run together further back, where road.gd takes over.
		var x := s - 1.0; var a := ship.to_global(Vector3(side, 0.1, 2.2)); var gap := 0.5
		while x > road.wake_to:
			x = maxf(x - gap, road.wake_to); var back := s - x; var p: Vector3 = kit.at(x); var c := app; c.a = (0.16 + 0.75 * exp(-back * 0.05)) * (0.4 + 0.6 * awake)
			if back < 160.0: p += kit.along(x).x * side * (1.0 - back / 160.0)
			if back < 12.0: p += (ship.position - kit.at(s)) * (1.0 - back / 12.0)
			kit.strip(ribbon, a, p, c, c); a = p; gap = minf(gap * 1.12, 12.0)
	ribbon.surface_end()

func tour() -> void: # A scripted look around, for making a video: --tour=back:out:home, in seconds.
	var at := arg("tour", "").split(":"); eye.want = eye.HOME; eye.moved = false
	if clock > float(at[2]): return
	if clock > float(at[1]): eye.want = Vector3(2.5, 0.80, 2.2 * (road.s - road.start) + 200.0)
	elif clock > float(at[0]): eye.want = Vector3(2.72, 0.16, 17.0)
