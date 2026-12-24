# One plane, as in KidsCanCode's "Simplified Airplane Controller": no physics, it banks into turns and lifts its nose to climb.
# It follows the route at a distance `s`, and a spring moves it sideways and up or down to its place in the formation, or to a storm cloud.
extends Node3D
# Slow, so that a country takes a while to cross. They ease from one to the next as in Voyage.
const WORK := 5.4 # More than gliding while a turn runs.
const BOOST := 2.7 # On top, after an event.
const CATCH := 5.0 # Nothing is running, but a storm cloud or a new balloon is still ahead.
const GLIDE := 0.8 # Nothing is running.
const AIM := 14.0 # How far ahead it starts to steer to a storm cloud.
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
var lean := Vector2.ZERO # A swing to one side after an event.
var bank := 0.0
var boost := 0.0
var busy := 0.0 # Eases to 1 while its turn runs.
var wobble := 0.0
var spin := 0.0 # Counts down while it tumbles after an error.
var flip := 0.0 # Counts down during the full roll at the start of a turn.
var here := 0.0 # 0 is gone, 1 has joined.
var clock := randf() * 10.0
var body := Node3D.new()
var prop := Node3D.new()
var smoke: CPUParticles3D
var ribbon := ImmediateMesh.new()
var tips: Array = [[], []] # Where the wing tips were, in which color and how wide.
var colors: Array[Dictionary] = [] # The events the trail still has to show, the current one first.

func start(on: Node3D, whose: String, c: Color) -> void:
	earth = on; app = whose; tint = c; add_child(body); build(); visible = false
	smoke = CPUParticles3D.new(); var puff := earth.ball(0.3) as SphereMesh; puff.radial_segments = 8; puff.rings = 4; puff.material = earth.glow(Color(0.23, 0.23, 0.27, 0.6)); smoke.mesh = puff; smoke.amount = 40; smoke.lifetime = 0.45; smoke.spread = 25; smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.5; smoke.initial_velocity_max = 2.0; smoke.emitting = false; var grow := Curve.new(); grow.max_value = 2.0; grow.add_point(Vector2(0, 0.5)); grow.add_point(Vector2(0.5, 1.7)); grow.add_point(Vector2(1, 0)); smoke.scale_amount_curve = grow; add_child(smoke)
	var line := MeshInstance3D.new(); line.mesh = ribbon; line.top_level = true; line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m: StandardMaterial3D = earth.glow(Color(1, 1, 1, 0.99)); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; line.material_override = m; add_child(line)

func two(a: Color, b: Color, split: int, at: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://paint.gdshader"); m.set_shader_parameter("main", a); m.set_shader_parameter("other", b); m.set_shader_parameter("split", split); m.set_shader_parameter("at", at); return m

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

# It comes in from the side, a little behind its place.
func join(id, near: Node3D, first: bool) -> void:
	turn = id; if visible: return
	visible = true; here = 1.0 if first else 0.0; tips = [[], []]; colors.clear()
	if not first: s = near.s + place.z - 12.0; speed = near.speed; off = Vector2(place.x + (30.0 if place.x >= 0.0 else -30.0), place.y + 14.0); pull = Vector2.ZERO

# To the other side than last time. Many events at once are one swing.
func swing() -> void:
	if lean.length() < 1.6: lean = Vector2(randf_range(2.8, 4.2) * (-1.0 if lean.x > 0.0 else 1.0), randf_range(-1.8, 1.8))

# `goal` is the next storm cloud as distance, right and up, or null. `lead` is the followed plane, or null for that plane itself.
func step(d: float, awake: float, unmet: bool, goal, lead: Node3D) -> void:
	if not visible: return
	clock += d; lean *= exp(-d * 0.7); boost *= exp(-d * 0.5); busy = lerpf(busy, 1.0 if turn != null else 0.0, 1.0 - exp(-d * 1.5)); wobble *= exp(-d * 1.5); spin = move_toward(spin, 0.0, d * 0.5); flip = move_toward(flip, 0.0, d * 0.8)
	var leaving := lead != null and turn == null and not unmet and spin <= 0.0
	here = move_toward(here, 0.0 if leaving else 1.0, d * 0.6); if leaving and here <= 0.0: visible = false; return
	var want := maxf(GLIDE + WORK * busy + BOOST * boost, CATCH if unmet else 0.0) * (1.0 - 0.4 * minf(spin, 1.0)) * awake
	if lead != null: want = maxf(lead.speed + clampf((wrapf(lead.s + place.z - s, -earth.length / 2, earth.length / 2)) * 0.7, -8.0, 14.0) + BOOST * 0.5 * boost, 0.0)
	speed = lerpf(speed, want, 1.0 - exp(-d * (1.2 if lead == null else 1.8))); s = fposmod(s + speed * d, earth.length)
	# It wanders gently, so that it never flies like on a rail.
	var to := Vector2(place.x + sin(s * 0.045) * 4.0, place.y + sin(s * 0.031 + 1.0) * 1.8) + lean
	if goal != null and goal.x < AIM: to = Vector2(goal.y, goal.z)
	if leaving: to += Vector2(26.0 if place.x >= 0.0 else -26.0, 16.0)
	to.y -= 3.0 * sin(minf(spin, 1.0) * PI)
	var push := (to - off) * SPRING * SPRING - pull * 2.0 * SPRING; push = push.limit_length(26.0) * minf(awake + 0.05, 1.0)
	pull += push * d; off += pull * d
	var way: Basis = earth.frame(s); position = earth.beside(s, off.x, off.y)
	var bend: float = way.x.dot(earth.ahead(s + 5.0)) / 5.0 # How much the route itself turns right.
	bank = lerpf(bank, clampf((push.x + bend * speed * speed * 8.0) * 0.075, -1.15, 1.15), 1.0 - exp(-d * 4.0))
	var near: Camera3D = get_viewport().get_camera_3d(); body.visible = near == null or lead == null or near.position.distance_to(position) > 5.0 # Never fill the picture when the camera moves past.
	var fast := maxf(speed, 9.0); var climb: float = (earth.at(s + 2.0).length() - earth.at(s - 2.0).length()) / 4.0
	basis = way * Basis(Vector3.UP, -atan(pull.x / fast)) * Basis(Vector3.RIGHT, atan(pull.y / fast + climb) + 0.10 * boost)
	var tumble := smoothstep(0.0, 1.0, clampf(spin, 0.0, 1.0)) * TAU * 2.0
	body.rotation = Vector3(sin(clock * 17.0) * 0.10 * wobble, sin(clock * 11.0) * 0.12 * wobble, -bank + sin(clock * 14.0) * 0.45 * wobble + sin(clock * 1.3) * 0.04 + tumble - smoothstep(0.0, 1.0, 1.0 - flip) * TAU)
	body.scale = Vector3.ONE * maxf(smoothstep(0.0, 0.7, here), 0.01)
	prop.rotation.z -= d * (9.0 + speed * 3.6); smoke.emitting = spin > 0.0 or wobble > 0.4; trail(d)

# An event colours the lines from the wing tips for a while. The same kind again makes that longer.
func color(kind: String, c: Color) -> void:
	if not colors.is_empty() and colors[-1].kind == kind: colors[-1].left = minf(colors[-1].left + LONG * 0.5, LONG * 2.0); return
	colors.append({"kind": kind, "color": c, "left": LONG})
	if colors.size() > 6: colors.pop_front() # More than it can show, as in a fast replay.

# Without an event the lines are white and thin, stronger in a hard turn or a boost.
func trail(d: float) -> void:
	var c := Color(1, 1, 1, clampf(absf(bank) * 0.9 + boost * 0.7 - 0.15, 0.0, 0.6)); var wide := 0.05
	if not colors.is_empty():
		c = Color(colors[0].color, 1.0); wide = 0.09; colors[0].left -= speed * d * (1.0 + 0.5 * (colors.size() - 1)) # Shorter when others wait.
		if colors[0].left <= 0.0: colors.pop_front()
	c.a *= here; ribbon.clear_surfaces(); var eye: Camera3D = get_viewport().get_camera_3d(); var big := basis.get_scale().x
	for side in 2:
		var line: Array = tips[side]; var tip: Vector3 = to_global(body.basis * Vector3(-2.25 if side == 0 else 2.25, -0.12, -0.2))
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
