# One plane, as in KidsCanCode's "Simplified Airplane Controller": no physics, it banks into turns and lifts its nose to climb.
# It follows the route at a distance `s`, and a spring moves it sideways and up or down to its place in the formation.
extends Node3D
const Modes := preload("res://plane/modes.gd")
const BODY_LAYER := 1 << 3
const CATCH := 5.0 # Nothing is running, but a new balloon is still ahead.
const SPRING := 3.4
const TRAIL := 6.6 # Route units from the wing to the end of the fade in cruise.
const STUNT_TRAIL := 33.0 # Keep the arc of a whole roll, including the longer path of the outer wing.
const DISPERSAL := 2.0
const SPACING := 0.45
# The trail shows how the turn stands, not what just happened. The web viewer has the same colours in models.js.
const ASKING := Color(1.0, 0.90, 0.22) # Like the question mark.
const STOPPED := Color(1.0, 0.04, 0.16)
const HALT := 5.0 # Seconds a stop stays red.
const DASH := 2.05 # Distance between helper dashes, independent of speed and frame rate.
const STUNT_COLORS := [
	Color("ff2638"), Color("ff7300"), Color("ffb800"), Color("fff600"),
	Color("b0ff12"), Color("00ed83"), Color("00edff"), Color("2876ff"),
	Color("8f43ff"), Color("f524ff"), Color("ff69ae"), Color("ffffff"),
]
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
var status := "" # "working", "helper" or "asking". Empty without a turn.
var halted := 0.0 # Counts down after an error or a limit.
signal completion_burst
var completion_ms := 0 # Follows the task's loop through the queue and the maneuver.
signal answered(move: String) # A click or tap gets its stunt now.
var stunt := ""
var stunt_tint := Color.TRANSPARENT
var remaining_colors := []
var pending := ""
var elapsed := 0.0
var cooldown := 0.0
var successes := 0
var prop := Node3D.new()
var smoke: CPUParticles3D
var ribbon := ImmediateMesh.new()
var trail_length := TRAIL
var vapor_left := 0.0
var tips: Array = [[], []] # Wing position, linear colour, half width and whether it was dashed.

func start(on: Node3D, whose: String, c: Color) -> void:
	earth = on; app = whose; tint = c; add_child(body); add_child(gust); build(); visible = false
	write()
	smoke = CPUParticles3D.new(); var puff := earth.ball(0.3) as SphereMesh; puff.radial_segments = 8; puff.rings = 4; puff.material = earth.glow(Color(0.23, 0.23, 0.27, 0.6)); smoke.mesh = puff; smoke.amount = 40; smoke.lifetime = 0.45; smoke.spread = 25; smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.5; smoke.initial_velocity_max = 2.0; smoke.emitting = false; var grow := Curve.new(); grow.max_value = 2.0; grow.add_point(Vector2(0, 0.5)); grow.add_point(Vector2(0.5, 1.7)); grow.add_point(Vector2(1, 0)); smoke.scale_amount_curve = grow; add_child(smoke)
	var line := MeshInstance3D.new(); line.mesh = ribbon; line.top_level = true; line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vapor := ShaderMaterial.new(); vapor.shader = preload("res://plane/trail.gdshader")
	line.material_override = vapor; add_child(line)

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
	var glass: StandardMaterial3D = earth.paint(Color(0.10, 0.20, 0.36))
	glass.roughness = 0.18
	glass.metallic_specular = 0.9
	earth.put(ball, glass, Vector3(0, 0.46, -0.18), body, Vector3(0.29, 0.30, 0.55))
	earth.put(earth.cone(0.47, 0.42, 18, 0.40), earth.paint(cream), Vector3(0, 0, -1.42), body).rotation.x = -PI / 2 # Cowling.
	prop.position = Vector3(0, 0, -1.72); body.add_child(prop); earth.put(ball, earth.paint(Color(0.95, 0.25, 0.18)), Vector3.ZERO, prop, Vector3(0.17, 0.17, 0.26))
	for a in [0.0, PI / 2]: earth.put(earth.box(Vector3(1.75, 0.15, 0.04)), earth.paint(dark), Vector3.ZERO, prop).rotation.z = a
	earth.put(earth.cone(0.92, 0.01, 24, 0.92), earth.glow(Color(0.9, 0.95, 1.0, 0.16)), Vector3(0, 0, -1.74), body).rotation.x = PI / 2
	for part in body.find_children("*", "MeshInstance3D", true, false):
		part.layers = BODY_LAYER

# What its tool does, below it.
var tool := preload("res://common/tool_label.gd").new()
var font: Font
const Solid := preload("res://common/solid_text.gd")
var tool_text := Solid.new()
var project_tag := Solid.new()
var highlighted := false
var question := Solid.new()
var question_age := 0.0
var heard := "" # The last message of its agent.

func identify(label: String, gold: bool) -> void:
	if gold != highlighted:
		highlighted = gold
		project_tag.paint(Color(1.0,0.82,0.20) if gold else Color.WHITE, Color(0.08,0.15,0.35))
	project_tag.text = label.left(15) + "…" if label.length() > 16 else label
	if label == "": return
	project_tag.visible = not tool_text.visible
	for child in get_children():
		if child is Solid and child != question and child.visible and not child.is_queued_for_deletion():
			project_tag.visible = false
			break

func write() -> void:
	project_tag.layers = Solid.TEXT_LAYER
	project_tag.font = font
	project_tag.tall = 0.48
	project_tag.lift = -1.35
	project_tag.paint(Color.WHITE, Color(0.08,0.15,0.35))
	question.layers = Solid.TEXT_LAYER
	question.tall = 0.70 # At the peak of the pulse, about as tall as the crosswind warning.
	question.paint(Color(1.0, 0.82, 0.20), Color(0.34, 0.17, 0.05))
	add_child(question)
	var under := Node3D.new(); add_child(under); tool_text.lift = -1.3; under.add_child(project_tag); under.add_child(tool_text) # Its own node, apart from the labels above.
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
	turn = id; halted = 0.0; quiet(); if visible: return
	visible = true; here = 1.0 if first else 0.0; tips = [[], []]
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

# A pilot can fly the same move as a work milestone without consuming it.
var drag_stunt := Vector2.ZERO

func finishing() -> bool: return pending == "loop" or (stunt == "loop" and drag_stunt == Vector2.ZERO)

# A burst can reserve one follow-up. Always give the loop priority.
func perform(move: String) -> void:
	if (move == stunt and drag_stunt == Vector2.ZERO) or pending == "loop": return
	if move == "loop" or pending == "": pending = move

var home_roll := false

func start_stunt(move: String, for_home := false, direction := Vector2.ZERO) -> void:
	combo = 0
	home_roll = for_home
	drag_stunt = direction
	stunt = move
	if move in Stunts.DURATION:
		# Draw without replacement. The last color stays in the next shuffle but can't go first.
		if remaining_colors.is_empty(): remaining_colors = STUNT_COLORS.duplicate()
		stunt_tint = remaining_colors.filter(func(c): return c != stunt_tint).pick_random()
		remaining_colors.erase(stunt_tint)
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
	if drag_stunt == Vector2.LEFT:
		# Mirror the barrel around the current bank, keeping the turn underneath it.
		body.position.x *= -1.0
		body.rotation.z = 2.0 * cruise - body.rotation.z
	if t >= 1.0:
		print("completed ", stunt)
		# A phone loop can be in flight while the task's loop is still queued.
		if stunt == "loop" and drag_stunt == Vector2.ZERO and pending != "loop":
			if completion_ms > Stunts.LONG_TURN: completion_burst.emit()
			completion_ms = 0
		stunt = ""
		drag_stunt = Vector2.ZERO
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
	var leaving := lead != null and turn == null and not called and not unmet and spin <= 0.0 and not finishing()
	here = move_toward(here, 0.0 if leaving else 1.0, d * 0.6); if leaving and here <= 0.0: visible = false; requested = false; stunt = ""; combo = 0; return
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
	# Separate distant rows in the camera projection when they carry names.
	if project_tag.text != "" and place.z >= 20.0:
		if place.z < 30.0: to.y += 3.8
		else: to.x *= 0.54 if place.z < 45.0 else 0.22
	if leaving: to += Vector2(26.0 if place.x >= 0.0 else -26.0, 16.0)
	to.y -= 3.0 * sin(minf(spin, 1.0) * PI)
	var push := (to - off) * SPRING * SPRING - pull * 2.0 * SPRING; push = push.limit_length(26.0) * minf(awake + 0.05, 1.0)
	pull += push * d; off += pull * d
	var way: Basis = earth.frame(s); position = earth.beside(s, off.x, off.y)
	var bend: float = way.x.dot(earth.ahead(s + 5.0)) / 5.0 # How much the route itself turns right.
	bank = lerpf(bank, clampf((push.x + bend * speed * speed * 8.0) * 0.075 + stick.x * 0.8, -1.15, 1.15), 1.0 - exp(-d * (4.0 if stick.x == 0.0 else 8.0)))
	var near: Camera3D = get_viewport().get_camera_3d(); body.visible = near == null or lead == null or near.position.distance_to(position) > 5.0 # Never fill the picture when the camera moves past.
	var fast := maxf(speed, 9.0); var climb: float = (earth.at(s + 2.0).length() - earth.at(s - 2.0).length()) / 4.0
	basis = way * Basis(Vector3.UP, -atan(pull.x / fast)) * Basis(Vector3.RIGHT, atan(pull.y / fast * (1.0 - 0.7 * soar) + climb) + nose)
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
	prop.rotation.z -= d * now.propeller; smoke.emitting = spin > 0.0
	trail(d)

# Plain while it works, dashed while a helper does, yellow when it needs you, red after a stop. Without work there is none,
# except for a stunt, the airshow and a dive on the phone.
func trail_color() -> Color:
	if status == "asking": return ASKING
	if halted > 0.0: return Color(STOPPED, minf(1.0, halted))
	if status == "helper": return tint
	if stunt in Stunts.DURATION: return stunt_tint
	if status == "working" or stunt != "" or profile.current == Modes.SHOW: return tint
	return Color(1, 1, 1, 0.75 * clampf(throttle - 1.0, 0.0, 1.0))

func trail(d: float) -> void:
	halted = maxf(0.0, halted - d)
	var c := trail_color().srgb_to_linear()
	ribbon.clear_surfaces()
	var emitting := c.a > 0.0
	var performing := stunt != "" or profile.current == Modes.SHOW
	# Keep feeding the fading arc as the chase camera flies through it.
	if emitting:
		if vapor_left > 0.0 and vapor_left < DISPERSAL:
			for line in tips: line.clear()
		vapor_left = DISPERSAL if performing and status in ["", "working"] and halted <= 0.0 else 0.0
		trail_length = STUNT_TRAIL if performing else move_toward(trail_length, TRAIL, (STUNT_TRAIL - TRAIL) * d)
	else:
		vapor_left = maxf(0.0, vapor_left - d)
		if vapor_left <= 0.0 or tips[0].is_empty():
			for line in tips: line.clear()
			trail_length = TRAIL
			return
	var spread := 0.0 if emitting else 1.0 - vapor_left / DISPERSAL
	var dashed := status == "helper" and halted <= 0.0
	var wide: float = (0.11 if status == "asking" or halted > 0.0 else 0.075) + now.show * 0.035
	if emitting: c.a *= here
	else: c = tips[0][-1][1]
	var eye: Camera3D = get_viewport().get_camera_3d(); var big := basis.get_scale().x
	if eye == null: return
	for side in 2:
		var line: Array = tips[side]
		var tip: Vector3 = body.to_global(Vector3(-2.25 if side == 0 else 2.25, -0.12, -0.2))
		if line.size() < 2 or line[-2][0].distance_to(tip) > SPACING: line.append([tip, c, wide, dashed])
		else: line[-1] = [tip, c, wide, dashed] # The newest point stays at the wing.
		if line.size() < 3: continue
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		# Measure back from the wing so the fade and gaps stay in view even during a slow turn.
		var distance := 0.0
		for i in range(line.size() - 1, -1, -1):
			var at: Vector3 = line[i][0]
			var next: Vector3 = line[mini(i + 1, line.size() - 1)][0]
			distance += at.distance_to(next)
			var age := distance / trail_length
			var along: Vector3 = next - line[maxi(i - 1, 0)][0]
			var width: float = line[i][2] * big * 1.37 * (1.0 - 0.58 * smoothstep(0.0, 1.0, age))
			width *= 1.0 + 2.5 * spread * smoothstep(0.0, 3.0, distance)
			var out := along.cross(eye.position - at).normalized() * width
			var shade: Color = line[i][1]
			shade.a *= 1.0 - smoothstep(0.5, 1.0, age)
			shade.a *= (1.0 - spread) * (1.0 - spread)
			if line[i][3]:
				var gap := absf(fposmod(distance / DASH, 1.0) - 0.7)
				shade.a *= smoothstep(0.12, 0.28, gap)
			ribbon.surface_set_color(shade)
			ribbon.surface_set_uv(Vector2.ZERO); ribbon.surface_add_vertex(at + out)
			ribbon.surface_set_uv(Vector2.RIGHT); ribbon.surface_add_vertex(at - out)
			if age >= 1.0:
				for j in i: line.pop_front()
				break
		ribbon.surface_end()
