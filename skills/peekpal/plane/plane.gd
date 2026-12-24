# One plane, as in KidsCanCode's "Simplified Airplane Controller": no physics, it banks into turns and lifts its nose to climb.
# It follows the route at a distance `s`, and a spring moves it sideways and up or down to its place in the formation.
extends Node3D
# Slow, so that a country takes a while to cross. They ease from one to the next as in Voyage.
const WORK := 5.4 # More than gliding while a turn runs.
const CATCH := 5.0 # Nothing is running, but a storm cloud or a new balloon is still ahead.
const GLIDE := 0.8 # Nothing is running.
const SPRING := 3.4
const TRAIL := 60
const LONG := 14.0 # How far one event colours the trail, in scene units.
var earth: Node3D
var app := "claude"
var tint := Color.WHITE
var turn = null # The turn it flies for. Null once that has ended.
var place := Vector3.ZERO # Its place in the formation: right, up and ahead of the followed plane.
var s := 0.0
var speed := 0.0
var off := Vector2.ZERO # Right of the route and above it.
var pull := Vector2.ZERO # How fast that changes.
var bank := 0.0
var busy := 0.0 # Eases to 1 while its turn runs.
var spin := 0.0 # Counts down while it tumbles after an error.
var here := 0.0 # 0 is gone, 1 has joined.
var clock := randf() * 10.0
var body := Node3D.new()
# Only the model leaves the flight path. The camera follows the parent.
const DURATION := {"waggle":1.65, "barrel":2.5, "loop":3.4}
var stunt := ""
var pending := ""
var elapsed := 0.0
var cooldown := 0.0
var successes := 0
var prop := Node3D.new()
var smoke: CPUParticles3D
var ribbon := ImmediateMesh.new()
var tips: Array = [[], []] # Where the wing tips were, in which color and how wide.
var colors: Array[Dictionary] = [] # The events the trail still has to show, the current one first.

func start(on: Node3D, whose: String, c: Color) -> void:
	earth = on; app = whose; tint = c; add_child(body); build(); visible = false
	add_child(under); under.position = Vector3(0, -1.3, 0); words = line(0.0036, Color.WHITE); tool_text = line(0.0032, tint.lerp(Color.WHITE, 0.55))
	smoke = CPUParticles3D.new(); var puff := earth.ball(0.3) as SphereMesh; puff.radial_segments = 8; puff.rings = 4; puff.material = earth.glow(Color(0.23, 0.23, 0.27, 0.6)); smoke.mesh = puff; smoke.amount = 40; smoke.lifetime = 0.45; smoke.spread = 25; smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.5; smoke.initial_velocity_max = 2.0; smoke.emitting = false; var grow := Curve.new(); grow.max_value = 2.0; grow.add_point(Vector2(0, 0.5)); grow.add_point(Vector2(0.5, 1.7)); grow.add_point(Vector2(1, 0)); smoke.scale_amount_curve = grow; add_child(smoke)
	var line := MeshInstance3D.new(); line.mesh = ribbon; line.top_level = true; line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m: StandardMaterial3D = earth.glow(Color(1, 1, 1, 0.99)); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; line.material_override = m; add_child(line)

func two(a: Color, b: Color, split: int, at: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://plane/paint.gdshader"); m.set_shader_parameter("main", a); m.set_shader_parameter("other", b); m.set_shader_parameter("split", split); m.set_shader_parameter("at", at); return m

# A short round body, broad round wings with bright tips, and a big propeller. The nose points to -Z.
func build() -> void:
	var cream := Color(1.0, 0.94, 0.80); var dark := Color(0.13, 0.15, 0.22); var ball: SphereMesh = earth.ball(1.0); var wing := two(tint, cream, 0, 0.74)
	earth.put(ball, two(tint, cream, 1, -0.30), Vector3(0, 0, 0.15), body, Vector3(0.52, 0.56, 1.75)) # Body.
	earth.put(ball, wing, Vector3(0, -0.12, -0.35), body, Vector3(2.35, 0.09, 0.62)) # Wings.
	earth.put(ball, wing, Vector3(0, 0.12, 1.62), body, Vector3(0.95, 0.06, 0.32)) # Tail wings.
	earth.put(ball, earth.paint(cream), Vector3(0, 0.55, 1.62), body, Vector3(0.06, 0.62, 0.36)).rotation.x = 0.35 # Fin.
	var glass: StandardMaterial3D = earth.paint(Color(0.10, 0.20, 0.36)); glass.roughness = 0.12; glass.metallic_specular = 0.9; earth.put(ball, glass, Vector3(0, 0.46, -0.18), body, Vector3(0.29, 0.30, 0.55)) # Cockpit.
	earth.put(earth.cone(0.47, 0.42, 18, 0.40), earth.paint(cream), Vector3(0, 0, -1.42), body).rotation.x = -PI / 2 # Cowling.
	prop.position = Vector3(0, 0, -1.72); body.add_child(prop); earth.put(ball, earth.paint(Color(0.95, 0.25, 0.18)), Vector3.ZERO, prop, Vector3(0.17, 0.17, 0.26))
	for a in [0.0, PI / 2]: earth.put(earth.box(Vector3(1.75, 0.15, 0.04)), earth.paint(dark), Vector3.ZERO, prop).rotation.z = a
	earth.put(earth.cone(0.92, 0.01, 24, 0.92), earth.glow(Color(0.9, 0.95, 1.0, 0.16)), Vector3(0, 0, -1.74), body).rotation.x = PI / 2

# Below it: what its agent last said, and under that what its tool does. Quick tools take turns, so each stays long
# enough to read, and the last one stays a little.
const READ := 1.4
const STAY := 3.0
const WIDE := 13.0
var font: Font
var under := Node3D.new() # Their own node, apart from the labels above.
var words: Label3D
var words_left := 0.0
var tall := 0.0 # Of the message, in scene units.
var tool_text: Label3D
var tool_age := 0.0
var tool_left := 0.0
var tool_next := ""
var tool_id := ""
var started := {}

func line(size: float, c: Color) -> Label3D:
	var l := Label3D.new(); under.add_child(l); l.font = font; l.font_size = 80; l.outline_size = 24; l.pixel_size = size; l.modulate = c; l.outline_modulate = Color(0.05, 0.07, 0.14)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 2; l.outline_render_priority = 1
	l.width = WIDE / size; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.vertical_alignment = VERTICAL_ALIGNMENT_TOP; return l

func fade(l: Label3D, a: float) -> void: l.modulate.a = a; l.outline_modulate.a = a

# The message stays until the next one, and a little longer than its turn.
func say(text: String) -> void:
	if turn != null: words_left = STAY if text != "" else 0.0
	if text == "" or words.text == text: return
	words.text = text; words.pixel_size = 0.0036 if text.length() < 160 else 0.0030; words.width = WIDE / words.pixel_size # A long one stays above the buttons.
	tall = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, words.width, words.font_size).y * words.pixel_size

# A tool without a label leaves the last one to be read.
func carry(id: String, text: String) -> void:
	if text == "": return
	tool_id = id; tool_left = INF
	if tool_text.text != "" and tool_age < READ: tool_next = text
	else: hang(text)

func hang(text: String) -> void: tool_text.text = text; tool_next = ""; tool_age = 0.0

func drop(id: String) -> void:
	if id == tool_id: tool_left = maxf(STAY, READ - tool_age + READ if tool_next != "" else 0.0)

func quiet() -> void: words.text = ""; words_left = 0.0; hang(""); tool_left = 0.0; tool_id = ""; started.clear()

func signs(d: float) -> void:
	tool_age += d
	if tool_next != "" and tool_age >= READ: hang(tool_next)
	if turn == null: words_left -= d; tool_left = minf(tool_left, STAY)
	tool_left -= d
	if tool_left <= 0.0 and tool_text.text != "": hang("")
	if words_left <= 0.0: words.text = ""
	fade(words, clampf(words_left / 0.5, 0.0, 1.0)); fade(tool_text, clampf(tool_left / 0.5, 0.0, 1.0))
	tool_text.position.y = -tall - 0.08 if words.text != "" else 0.0

# It comes in from the side, a little behind its place.
func join(id, near: Node3D, first: bool) -> void:
	turn = id; quiet(); if visible: return
	visible = true; here = 1.0 if first else 0.0; tips = [[], []]; colors.clear()
	if not first: s = near.s + place.z - 12.0; speed = near.speed; off = Vector2(place.x + (30.0 if place.x >= 0.0 else -30.0), place.y + 14.0); pull = Vector2.ZERO

# Place storm clouds on the route so a failure never forces an abrupt course change.
func offset_at(distance: float) -> Vector2:
	return Vector2(place.x + sin(distance * 0.045) * 4.0, place.y + sin(distance * 0.031 + 1.0) * 1.8)

# A burst can reserve one follow-up. Always give the milestone priority.
func perform(move: String) -> void:
	if move == stunt or pending == "loop": return
	if move == "loop" or pending == "": pending = move

func aerobatics(d: float, cruise: float) -> void:
	body.position = Vector3.ZERO
	body.rotation = Vector3(0, 0, cruise)
	cooldown = maxf(0.0, cooldown - d)
	if stunt == "":
		if pending == "" or cooldown > 0.0 or here < 0.95: return
		stunt = pending
		pending = ""
		elapsed = 0.0
		print("stunt ", stunt)
	elapsed += d
	var t: float = minf(elapsed / DURATION[stunt], 1.0)
	var angle := TAU * smoothstep(0.0, 1.0, t)
	var lift := 1.0 - cos(angle)
	match stunt:
		"waggle":
			body.rotation.z += 0.48 * sin(2.0 * TAU * t) * pow(sin(PI * t), 2)
		"barrel":
			body.position = Vector3(0.85 * sin(angle), 0.65 * lift, -0.4 * lift)
			body.rotation.z -= angle
		"loop":
			body.position = Vector3(0, 1.95 * lift, -1.95 * sin(angle) - 0.8 * lift)
			body.rotation = Vector3(angle, 0, cruise * (1.0 - 0.5 * lift))
	if t >= 1.0:
		print("completed ", stunt)
		stunt = ""
		cooldown = 1.4

func step(d: float, awake: float, unmet: bool, lead: Node3D) -> void:
	signs(d)
	if not visible: return
	clock += d; busy = lerpf(busy, 1.0 if turn != null else 0.0, 1.0 - exp(-d * 1.5)); spin = move_toward(spin, 0.0, d * 0.5)
	var leaving := lead != null and turn == null and not unmet and spin <= 0.0
	here = move_toward(here, 0.0 if leaving else 1.0, d * 0.6); if leaving and here <= 0.0: visible = false; return
	var want := maxf(GLIDE + WORK * busy, CATCH if unmet else 0.0) * (1.0 - 0.4 * minf(spin, 1.0)) * awake
	if lead != null: want = maxf(lead.speed + clampf((lead.s + place.z - s) * 0.7, -8.0, 14.0), 0.0)
	speed = lerpf(speed, want, 1.0 - exp(-d * (1.2 if lead == null else 1.8))); s += speed * d
	# It wanders gently, so that it never flies like on a rail.
	var to := offset_at(s)
	if leaving: to += Vector2(26.0 if place.x >= 0.0 else -26.0, 16.0)
	to.y -= 3.0 * sin(minf(spin, 1.0) * PI)
	var push := (to - off) * SPRING * SPRING - pull * 2.0 * SPRING; push = push.limit_length(26.0) * minf(awake + 0.05, 1.0)
	pull += push * d; off += pull * d
	var way: Basis = earth.frame(s); position = earth.beside(s, off.x, off.y)
	var bend: float = way.x.dot(earth.ahead(s + 5.0)) / 5.0 # How much the route itself turns right.
	bank = lerpf(bank, clampf((push.x + bend * speed * speed * 8.0) * 0.075, -1.15, 1.15), 1.0 - exp(-d * 4.0))
	var near: Camera3D = get_viewport().get_camera_3d(); body.visible = near == null or lead == null or near.position.distance_to(position) > 5.0 # Never fill the picture when the camera moves past.
	var fast := maxf(speed, 9.0); var climb: float = (earth.at(s + 2.0).length() - earth.at(s - 2.0).length()) / 4.0
	basis = way * Basis(Vector3.UP, -atan(pull.x / fast)) * Basis(Vector3.RIGHT, atan(pull.y / fast + climb))
	var tumble := smoothstep(0.0, 1.0, clampf(spin, 0.0, 1.0)) * TAU * 2.0
	aerobatics(d, -bank + sin(clock * 1.3) * 0.04 + tumble)
	body.scale = Vector3.ONE * maxf(smoothstep(0.0, 0.7, here), 0.01)
	prop.rotation.z -= d * (9.0 + speed * 3.6); smoke.emitting = spin > 0.0; trail(d)

# An event colours the lines from the wing tips for a while. The same kind again makes that longer.
func color(kind: String, c: Color) -> void:
	if not colors.is_empty() and colors[-1].kind == kind: colors[-1].left = minf(colors[-1].left + LONG * 0.5, LONG * 2.0); return
	colors.append({"kind": kind, "color": c, "left": LONG})
	if colors.size() > 6: colors.pop_front() # More than it can show, as in a fast replay.

# Without an event the lines are white and thin, stronger in a hard turn.
func trail(d: float) -> void:
	var c := Color(1, 1, 1, clampf(absf(bank) * 0.9 - 0.15, 0.0, 0.6)); var wide := 0.05
	if not colors.is_empty():
		c = Color(colors[0].color, 1.0); wide = 0.09; colors[0].left -= speed * d * (1.0 + 0.5 * (colors.size() - 1)) # Shorter when others wait.
		if colors[0].left <= 0.0: colors.pop_front()
	if stunt != "":
		c = Color(1.0, 0.88, 0.42) if stunt == "loop" else Color(0.34, 0.92, 1.0)
		wide = 0.085
	c.a *= here; ribbon.clear_surfaces(); var eye: Camera3D = get_viewport().get_camera_3d(); var big := basis.get_scale().x
	for side in 2:
		var line: Array = tips[side]; var tip: Vector3 = body.to_global(Vector3(-2.25 if side == 0 else 2.25, -0.12, -0.2))
		if line.size() < 2 or line[-2][0].distance_to(tip) > 0.45: line.append([tip, c, wide])
		else: line[-1] = [tip, c, wide] # The newest point stays at the wing.
		if line.size() > TRAIL: line.pop_front()
		if line.size() < 3 or eye == null: continue
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in line.size():
			var at: Vector3 = line[i][0]; var along: Vector3 = line[mini(i + 1, line.size() - 1)][0] - line[maxi(i - 1, 0)][0]; var out: Vector3 = along.cross(eye.position - at).normalized() * line[i][2] * big # Always turned to the camera.
			var shade := Color(line[i][1], line[i][1].a * minf(2.0 * i / line.size(), 1.0))
			ribbon.surface_set_color(shade); ribbon.surface_add_vertex(at + out); ribbon.surface_set_color(shade); ribbon.surface_add_vertex(at - out)
		ribbon.surface_end()
