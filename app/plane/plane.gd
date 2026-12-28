# One plane, as in KidsCanCode's "Simplified Airplane Controller": no physics, it banks into turns and lifts its nose to climb.
# It follows the route at a distance `s`, and a spring moves it sideways and up or down to its place in the formation.
extends Node3D
const Modes := preload("res://plane/modes.gd")
const CATCH := 5.0 # Nothing is running, but a new balloon is still ahead.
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
var stick := Vector2.ZERO # How far a phone steers right and up, from -1 to 1. The wings and the nose go first.
var lift := 0.0 # How far above the usual height a phone wants it.
var rise := 0.0 # The same, eased for the camera and the headline.
var nose := 0.0
var soar := 0.0 # How much a phone makes it climb, from 0 to 1. Seen from above it always looks nose-up, so it tilts less then.
var throttle := 1.0
var profile := Modes.new()
var now: Dictionary:
	get: return profile.now
var spin := 0.0 # Counts down while it tumbles after an error.
var here := 0.0 # 0 is gone, 1 has joined.
var called := false # It comes to take the lead without a turn.
var clock := randf() * 10.0
var body := Node3D.new()
var gust := preload("res://plane/crosswind.gd").new()
# Only the model leaves the flight path. The camera follows the parent.
const Stunts := preload("res://plane/stunts.gd")
var show_moves: Stunts
var requested := false
var combo := 0
var golden := 0.0
signal answered(move: String) # A click or tap gets its stunt now.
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
	earth = on; app = whose; tint = c; add_child(body); add_child(gust); build(); visible = false
	write()
	smoke = CPUParticles3D.new(); var puff := earth.ball(0.3) as SphereMesh; puff.radial_segments = 8; puff.rings = 4; puff.material = earth.glow(Color(0.23, 0.23, 0.27, 0.6)); smoke.mesh = puff; smoke.amount = 40; smoke.lifetime = 0.45; smoke.spread = 25; smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.5; smoke.initial_velocity_max = 2.0; smoke.emitting = false; var grow := Curve.new(); grow.max_value = 2.0; grow.add_point(Vector2(0, 0.5)); grow.add_point(Vector2(0.5, 1.7)); grow.add_point(Vector2(1, 0)); smoke.scale_amount_curve = grow; add_child(smoke)
	var line := MeshInstance3D.new(); line.mesh = ribbon; line.top_level = true; line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m: StandardMaterial3D = earth.glow(Color(1, 1, 1, 0.99)); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; line.material_override = m; add_child(line)

func two(a: Color, b: Color, split: int, at: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://plane/paint.gdshader"); m.set_shader_parameter("main", a); m.set_shader_parameter("other", b); m.set_shader_parameter("split", split); m.set_shader_parameter("at", at)
	var sun := ShaderMaterial.new(); sun.shader = load("res://plane/glint.gdshader"); sun.set_shader_parameter("wing", split == 0); m.next_pass = sun; return m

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

# What its tool does, below it.
var tool := preload("res://common/tool_label.gd").new()
var font: Font
const Solid := preload("res://common/solid_text.gd")
var tool_text := Solid.new()
var question := Solid.new()
var question_age := 0.0
var heard := "" # The last message of its agent.

func write() -> void:
	question.layers = Solid.TEXT_LAYER
	question.tall = 0.70 # At the peak of the pulse, about as tall as the crosswind warning.
	question.paint(Color(1.0, 0.82, 0.20), Color(0.34, 0.17, 0.05))
	add_child(question)
	var under := Node3D.new(); add_child(under); tool_text.lift = -1.3; under.add_child(tool_text) # Its own node, apart from the labels above.
	tool_text.layers = Solid.TEXT_LAYER
	tool_text.font = font; tool_text.paint(Color.WHITE, Color(0.16, 0.20, 0.46)); tool_text.fit(0.35, 10.0, VERTICAL_ALIGNMENT_TOP)

# True for a message that has not been heard yet.
func hear(text: String) -> bool:
	if text == "" or text == heard: return false
	heard = text; return true

func quiet() -> void: heard = ""; tool.clear(); signs(0.0); asking(false, 0.0)

# Keep the question outside the two temporary label slots. Pulse in size, never to invisible.
func asking(open: bool, d: float) -> void:
	if not open:
		question_age = 0.0
		question.text = ""
		question.over = null
		return
	question.over = body
	question_age += d
	var age := question_age
	question.text = "?" if age < 0.175 or age >= 1.25 else "??" if age < 0.35 else "???"
	var pulse := sin(maxf(0.0, age - 1.25) * TAU / 1.6)
	question.scale = Vector3.ONE * (1.0 + 0.12 * pulse)
	question.lift = 2.1
	for label in get_children():
		if label is Solid and label != question and label.visible and not label.is_queued_for_deletion():
			question.lift = maxf(question.lift, label.lift + (1.4 if label.side == VERTICAL_ALIGNMENT_BOTTOM else 0.9))

func signs(d: float) -> void:
	tool.step(d, turn == null)
	tool_text.text = tool.text; tool_text.alpha = tool.alpha

# It comes in from the side, a little behind its place.
func join(id, near: Node3D, first: bool, taking_lead := false) -> void:
	turn = id; quiet(); if visible: return
	visible = true; here = 1.0 if first else 0.0; tips = [[], []]; colors.clear()
	if first: return
	profile = near.profile
	if taking_lead:
		# The next lead comes in alongside at matching speed, within sight of the camera.
		s = near.s + place.z
		speed = near.speed
		off = near.off + Vector2(signf(place.x) * 12.0, 2.0)
		pull = near.pull
		return
	s = near.s + place.z - 12.0; speed = near.speed; off = Vector2(place.x + (30.0 if place.x >= 0.0 else -30.0), place.y + 14.0); pull = Vector2.ZERO

# The usual path through the formation, before steering.
func offset_at(distance: float) -> Vector2:
	return Vector2(place.x + sin(distance * 0.045) * 4.0, place.y + sin(distance * 0.031 + 1.0) * 1.8)

# Pick in model space so the clickable wings follow rolls and camera zoom.
func hit_distance(origin: Vector3, ray: Vector3) -> float:
	if not body.is_visible_in_tree(): return INF
	var start := body.to_local(origin)
	var direction := body.global_basis.inverse() * ray
	var nearest := INF
	for box in [AABB(Vector3(-0.6, -0.6, -2), Vector3(1.2, 1.4, 4)),
			AABB(Vector3(-2.35, -0.3, -1), Vector3(4.7, 0.36, 1.3)),
			AABB(Vector3(-1, -0.1, 1.3), Vector3(2, 0.5, 0.7)),
			AABB(Vector3(-0.15, 0, 1.2), Vector3(0.3, 1.2, 0.9))]:
		var hit = box.intersects_ray(start, direction)
		if hit != null: nearest = minf(nearest, origin.distance_to(body.to_global(hit)))
	return nearest

# A burst can reserve one follow-up. Always give the milestone priority.
func perform(move: String) -> void:
	if move == stunt or pending == "loop": return
	if move == "loop" or pending == "": pending = move

var home_roll := false

func start_stunt(move: String, for_home := false) -> void:
	combo = 0
	home_roll = for_home
	stunt = move
	elapsed = 0.0

func start_manual(move: String) -> void:
	requested = false
	start_stunt(move)

func aerobatics(d: float, cruise: float, wait_for_group: bool) -> void:
	body.position = Vector3.ZERO
	body.rotation = Vector3(0, 0, cruise)
	cooldown = maxf(0.0, cooldown - d)
	if stunt == "":
		if wait_for_group or here < 0.95: return
		# Keep one tap during a stunt without displacing a command milestone.
		if requested and pending != "loop":
			var chain := combo + 1
			start_manual(show_moves.draw(chain))
			combo = chain
			answered.emit(stunt)
		else:
			if pending == "" or (cooldown > 0.0 and not requested): return
			var chain := combo if requested else 0 # A milestone goes first, then the chain continues.
			start_stunt(pending)
			combo = chain
			pending = ""
		print("stunt ", stunt)
	elapsed += d
	var duration: float = Stunts.WAGGLE if stunt == "waggle" else Stunts.DURATION[stunt]
	var t := minf(elapsed / duration, 1.0)
	Stunts.pose(body, stunt, t, cruise, home_roll)
	if t >= 1.0:
		print("completed ", stunt)
		stunt = ""
		if not requested: combo = 0
		cooldown = Stunts.COOLDOWN

func step(d: float, awake: float, unmet: bool, lead: Node3D, mode: int, wait_for_group := false, flight_speed := 1.0, compact := false) -> void:
	signs(d)
	if not visible: return
	var brisk := 4.0 if mode == Modes.FLY else 1.0 # Someone waits for it.
	var previous: float = now.speed
	if lead == null:
		profile.step(mode, d)
		# Cruise already eases in the profile. Smooth only deviations from it
		# (catch-up, turns toward home and spin) in the speed filter below.
		speed = maxf(0.0, speed + (now.speed - previous) * awake * throttle)
	else:
		profile = lead.profile
	clock += d; spin = move_toward(spin, 0.0, d * 0.5)
	var leaving := lead != null and turn == null and not called and not unmet and spin <= 0.0
	here = move_toward(here, 0.0 if leaving else 1.0, d * 0.6); if leaving and here <= 0.0: visible = false; requested = false; stunt = ""; combo = 0; golden = 0.0; return
	var want := maxf(now.speed, CATCH if unmet else 0.0) * (1.0 - 0.4 * minf(spin, 1.0))
	if lead == null: want = earth.pace(want, s) * awake * flight_speed
	else: want = maxf(lead.speed + clampf((lead.s + place.z - s) * 0.7, -8.0, 14.0), 0.0)
	speed *= flight_speed / throttle; throttle = flight_speed # The whole formation answers the throttle at once.
	speed = lerpf(speed, want, 1.0 - exp(-d * (1.2 if lead == null else 1.8) * brisk)); s += speed * d
	# It wanders gently, so that it never flies like on a rail.
	var to := offset_at(s)
	to.y += lift
	if compact and not leaving:
		# Keep the rows together through bends, relative to the lead's heading.
		var target: Vector3 = lead.position + earth.frame(lead.s) * Vector3(place.x, place.y, -place.z)
		var local: Vector3 = earth.frame(s).inverse() * (target - earth.at(s))
		to = Vector2(local.x, maxf(local.y, lift + place.y))
	rise = lerpf(rise, lift, 1.0 - exp(-d * 3.0)); nose = lerpf(nose, stick.y * 0.15, 1.0 - exp(-d * 10.0)); soar = lerpf(soar, maxf(stick.y, 0.0), 1.0 - exp(-d * 10.0))
	if leaving: to += Vector2(26.0 if place.x >= 0.0 else -26.0, 16.0)
	to.y -= 3.0 * sin(minf(spin, 1.0) * PI)
	var push := (to - off) * SPRING * SPRING - pull * 2.0 * SPRING; push = push.limit_length(26.0) * minf(awake + 0.05, 1.0)
	pull += push * d; off += pull * d
	var way: Basis = earth.frame(s); position = earth.beside(s, off.x, off.y)
	var bend: float = way.x.dot(earth.ahead(s + 5.0)) / 5.0 # How much the route itself turns right.
	bank = lerpf(bank, clampf((push.x + bend * speed * speed * 8.0) * 0.075 + stick.x * 0.8, -1.15, 1.15), 1.0 - exp(-d * (4.0 if stick.x == 0.0 else 8.0)))
	var near: Camera3D = get_viewport().get_camera_3d(); body.visible = near == null or lead == null or near.position.distance_to(position) > 5.0 # Never fill the picture when the camera moves past.
	var fast := maxf(speed, 9.0); var climb: float = (earth.at(s + 2.0).length() - earth.at(s - 2.0).length()) / 4.0
	basis = way * Basis(Vector3.UP, -atan(pull.x / fast)) * Basis(Vector3.RIGHT, atan(pull.y / fast * (1.0 - 0.85 * soar) + climb) + nose)
	var tumble := smoothstep(0.0, 1.0, clampf(spin, 0.0, 1.0)) * TAU * 2.0
	aerobatics(d, -bank + sin(clock * 1.3) * 0.04 + tumble, wait_for_group or gust.active)
	if gust.active: gust.step(d, body)
	# The words bank with the wings, but not through a full roll or loop, where nobody could read them.
	var lean: float = body.rotation.z if stunt in ["", "waggle"] and tumble == 0.0 else -bank
	tool_text.lean = lerp_angle(tool_text.lean, lean, 1.0 - exp(-d * 14.0))
	# The name of a stunt goes along with the wings, up to where it can still be read. Past a quarter roll it swings back.
	var wings := clampf(asin(clampf(body.basis.orthonormalized().x.y, -1.0, 1.0)), -1.1, 1.1)
	for l in get_children(): if l is Solid: l.lean = tool_text.lean if l.over == null else lerp_angle(l.lean, wings, 1.0 - exp(-d * 14.0))
	body.scale = Vector3.ONE * maxf(smoothstep(0.0, 0.7, here), 0.01) * (0.76 if compact else 1.0)
	prop.rotation.z -= d * now.propeller; smoke.emitting = spin > 0.0; trail(d)

# An event colours the lines from the wing tips for a while. The same kind again makes that longer.
func color(kind: String, c: Color) -> void:
	if not colors.is_empty() and colors[-1].kind == kind: colors[-1].left = minf(colors[-1].left + LONG * 0.5, LONG * 2.0); return
	colors.append({"kind": kind, "color": c, "left": LONG})
	if colors.size() > 6: colors.pop_front() # More than it can show, as in a fast replay.

# Cruise uses the plane tint. Turns and dives can also leave a trail at idle.
func trail(d: float) -> void:
	var wind := clampf(throttle - 1.0, 0.0, 1.0)
	var bank_ink := clampf(absf(bank) * 0.9 - 0.15, 0.0, 0.6)
	var c := Color(1, 1, 1, maxf(bank_ink, 0.75 * wind))
	if now.wind > 0.0: c = Color(tint, maxf(c.a, now.wind))
	var wide := 0.05 + 0.02 * wind
	if not colors.is_empty():
		c = Color(colors[0].color, 1.0); wide = 0.09; colors[0].left -= speed * d * (1.0 + 0.5 * (colors.size() - 1)) # Shorter when others wait.
		if colors[0].left <= 0.0: colors.pop_front()
	if stunt != "":
		c = Color(0.34, 0.92, 1.0)
		if combo == 2: c = Color(1.0, 0.53, 0.81)
		if combo >= 3: c = Color(0.74, 0.50, 1.0)
		wide = 0.085
	wide += now.show * 0.035
	var length := TRAIL + roundi(30.0 * now.show)
	if golden > 0.0:
		golden = maxf(0.0, golden - d)
		var glow := smoothstep(0.0, 0.8, golden)
		c = c.lerp(Color(1.0, 0.78, 0.22), glow)
		wide = lerpf(wide, 0.12, glow)
	c.a *= here; ribbon.clear_surfaces(); var eye: Camera3D = get_viewport().get_camera_3d(); var big := basis.get_scale().x
	for side in 2:
		var line: Array = tips[side]; var tip: Vector3 = body.to_global(Vector3(-2.25 if side == 0 else 2.25, -0.12, -0.2))
		if line.size() < 2 or line[-2][0].distance_to(tip) > 0.45: line.append([tip, c, wide])
		else: line[-1] = [tip, c, wide] # The newest point stays at the wing.
		while line.size() > length: line.pop_front()
		if line.size() < 3 or eye == null: continue
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in line.size():
			var at: Vector3 = line[i][0]; var along: Vector3 = line[mini(i + 1, line.size() - 1)][0] - line[maxi(i - 1, 0)][0]; var out: Vector3 = along.cross(eye.position - at).normalized() * line[i][2] * big # Always turned to the camera.
			var shade := Color(line[i][1], line[i][1].a * minf(2.0 * i / line.size(), 1.0))
			ribbon.surface_set_color(shade); ribbon.surface_add_vertex(at + out); ribbon.surface_set_color(shade); ribbon.surface_add_vertex(at - out)
		ribbon.surface_end()
