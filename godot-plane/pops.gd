# Everything that comes up on the way: headlines in solid letters, a ring for each event, a storm cloud for a failure, and a balloon for each commit.
# As in Voyage, a headline is a thing in the world: it flies in from far away and floats ahead of the planes. When a newer one comes it is let go and passed.
extends Node3D
const HOLD := 40.0 # How far ahead the newest headline floats.
const HIGH := 11.8 # And how far above the route.
const FAR := 150.0 # Where it comes from.
const NEXT := 18.0 # From a plane to its next ring.
const APART := 7.0 # Between two rings of one plane.
const INK := Color(0.05, 0.07, 0.14)
const GOLD := Color(1.0, 0.84, 0.35)
const TINT := {"command": Color(1.0, 0.62, 0.15), "edit": Color(0.15, 0.90, 0.45), "files": Color(0.15, 0.90, 0.45), "read": Color(0.30, 0.50, 1.0), "search": Color(0.35, 0.90, 1.0), "web": Color(0.10, 0.85, 0.80), "agent": Color(1.0, 0.45, 0.80), "tool": Color(0.88, 0.92, 1.0), "thought": Color(0.70, 0.38, 1.0), "failed": Color(1.0, 0.16, 0.12)}
const PALETTE := [Color(1.0, 0.72, 0.42), Color(0.66, 0.84, 1.0), Color(0.50, 1.0, 0.78), Color(0.95, 0.72, 1.0)]
const CLOTH := [[Color(0.93, 0.24, 0.20), Color(1.0, 0.93, 0.78)], [Color(1.0, 0.76, 0.20), Color(0.93, 0.36, 0.20)], [Color(0.16, 0.62, 0.62), Color(1.0, 0.93, 0.78)], [Color(0.50, 0.32, 0.78), Color(1.0, 0.80, 0.30)]]
var earth: Node3D
var bold: Font
var thin: Font
var heads: Array[Dictionary] = [] # Oldest first. The last one is current, any other is about to be passed.
var course := Quaternion.IDENTITY # The way ahead, followed slowly, so that a headline drifts in a bend.
var leader: Node3D
var leader_s := 0.0
var items: Array[Dictionary] = []
var balloons: Array[Dictionary] = []

func pop(n: Node3D, late: float, size := 1.0) -> void:
	n.scale = Vector3.ONE * 0.001
	n.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(n, "scale", Vector3.ONE * size, 0.55).set_delay(late)

# Paper, sparks or bits of cloud flying out once.
func burst(where: Vector3, a: Color, b: Color, count: int, power: float, mesh: Mesh, push := Vector3.ZERO) -> void:
	var p := CPUParticles3D.new(); var m: StandardMaterial3D = earth.glow(Color.WHITE); m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; mesh.surface_set_material(0, m)
	var up := where.normalized(); p.mesh = mesh; p.amount = count; p.lifetime = 1.5; p.one_shot = true; p.explosiveness = 0.95; p.direction = (up + push).normalized(); p.spread = 75; p.initial_velocity_min = power * 0.4 + push.length(); p.initial_velocity_max = power + push.length(); p.gravity = -up * 5.0
	p.angle_max = 360; p.particle_flag_rotate_y = true; p.angular_velocity_max = 400; var fade := Curve.new(); fade.add_point(Vector2(0, 1)); fade.add_point(Vector2(0.6, 1)); fade.add_point(Vector2(1, 0)); p.scale_amount_curve = fade
	var g := Gradient.new(); g.set_color(0, a); g.set_color(1, b); p.color_initial_ramp = g; add_child(p); p.position = where; p.emitting = true
	p.create_tween().tween_callback(p.queue_free).set_delay(2.5)

func paper() -> Mesh: return earth.box(Vector3(0.30, 0.05, 0.20))

# A small label that travels above a plane and fades. At most two show at once, and one that stays longer keeps the upper row.
func tell(plane: Node3D, text: String, c: Color, edge := INK, stay := 1.8) -> void:
	var rows: Array = plane.get_children().filter(func(n): return n is Label3D and not n.is_queued_for_deletion()); var long: Array = rows.filter(func(r): return r.has_meta("long")); var upper = long[-1] if not long.is_empty() else rows[-1] if not rows.is_empty() else null
	for other in rows: if other != upper: other.queue_free()
	if upper != null: upper.position.y = 2.75
	var l := Label3D.new(); l.text = text; l.font = bold; l.font_size = 96; l.outline_size = 30; l.pixel_size = 0.0055; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 2; l.outline_render_priority = 1; l.modulate = c; l.outline_modulate = edge
	if stay > 2.0: l.set_meta("long", true)
	plane.add_child(l); l.position = Vector3(0, 2.1, 0); pop(l, 0.0)
	var t := l.create_tween(); t.tween_interval(stay - 0.5); t.tween_property(l, "modulate:a", 0.0, 0.5); t.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.5); t.tween_callback(l.queue_free)

# A ring of light that runs out from a plane and travels with it.
func launch(plane: Node3D) -> void:
	var q := QuadMesh.new(); q.size = Vector2.ONE * 20.0; var m := ShaderMaterial.new(); m.shader = load("res://ring.gdshader"); m.set_shader_parameter("tint", Vector3(plane.tint.r, plane.tint.g, plane.tint.b))
	var n: MeshInstance3D = earth.put(q, m, Vector3.ZERO, plane); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; tell(plane, "go!", Color(1.0, 0.95, 0.84))
	var t := n.create_tween(); t.tween_method(func(age): m.set_shader_parameter("age", age), 0.0, 4.0, 4.0); t.tween_callback(n.queue_free)

# --- Stories

func solid(text: String, f: Font, tall: float, face: Color, to: Node3D, where: Vector3, late: float) -> void:
	var m := TextMesh.new(); m.font = f; m.text = text; m.font_size = 64; m.pixel_size = tall / 64.0; m.depth = tall * 0.3; m.curve_step = 2.0; m.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; m.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var s := ShaderMaterial.new(); s.shader = load("res://letters.gdshader"); s.set_shader_parameter("face", Vector3(face.r, face.g, face.b))
	pop(earth.put(m, s, where, to), late)

func fold(text: String, tall: float, wide: float) -> PackedStringArray:
	var p := TextParagraph.new(); p.width = wide / tall * 64.0; p.add_string(text, bold, 64); var out := PackedStringArray()
	for i in p.get_line_count(): var r := p.get_line_range(i); out.append(text.substr(r.x, r.y - r.x).strip_edges())
	return out

# Words pop in one after another, then the parts of the story beside them.
func headline(p: Dictionary) -> void:
	if not heads.is_empty() and heads[-1].name == p.head: names(heads[-1], p, 0.0); return
	var root := Node3D.new(); add_child(root); var words := Node3D.new(); root.add_child(words); var tall := 0.0; var lines: PackedStringArray
	for size in [[5.6, 46.0], [4.7, 46.0], [3.8, 50.0], [2.9, 56.0]]: # Long ones get smaller letters before they get cut.
		tall = size[0]; lines = fold(p.head, tall, size[1])
		if lines.size() <= 2 or (lines.size() == 3 and tall < 4.0): break
	if lines.size() > 4: lines.resize(4); lines[3] = lines[3].left(-2) + "…"
	var late := 0.5; var wide := 0.0
	for i in lines.size():
		var x := 0.0; wide = maxf(wide, bold.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * tall / 64.0)
		for word in lines[i].split(" ", false):
			solid(word, bold, tall, Color(1.0, 0.96, 0.86), words, Vector3(x, (lines.size() / 2.0 - 1 - i) * tall * 1.12, 0), late); late += 0.13
			x += bold.get_string_size(word + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * tall / 64.0
	var h := {"name": p.head, "root": root, "words": words, "wide": wide, "half": Vector2(wide / 2, lines.size() * tall * 0.56), "held": true, "hold": FAR, "age": 0.0, "show": 1.0, "parts": null}; heads.append(h); names(h, p, late + 0.3)

# Each part of the story is a small star beside the headline, with its name. Together they are centred.
func names(h: Dictionary, p: Dictionary, late: float) -> void:
	if h.parts != null: h.parts.queue_free()
	var g := Node3D.new(); h.root.add_child(g); h.parts = g; var row: Array = p.streams.slice(0, 5); var tall := 1.9; var side := 0.0
	for i in row.size():
		var text: String = row[i].name; var x := 1.2 * sin(i * 2.4) + 1.2; var y := (row.size() / 2.0 - 0.5 - i) * 3.5; var c: Color = PALETTE[i % PALETTE.size()]
		while text.length() > 4 and thin.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * tall / 64.0 > 24.0: text = text.trim_suffix("…").left(-1).rstrip(" ") + "…"
		pop(earth.put(earth.ball(0.5), earth.glow(c.lerp(Color.WHITE, 0.3)), Vector3(x, y, 0), g), late + i * 0.3); solid(text, thin, tall, c, g, Vector3(x + 1.5, y - tall * 0.42, 0), late + i * 0.3)
		side = maxf(side, x + 1.5 + thin.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * tall / 64.0)
	var all: float = h.wide + (5.0 + side if side > 0.0 else 0.0); h.words.position.x = -all / 2; h.half.x = all / 2; g.position.x = -all / 2 + h.wide + 5.0

# The newest headline floats ahead in the world, so the planes move below it and it does not shake with the camera.
# An older one stays where it was let go. The next waits far away until that has been passed.
func float_heads(d: float, clock: float, star: Node3D, eye: Camera3D, home: Transform3D, r: float) -> void:
	var way: Quaternion = earth.frame(star.s).get_rotation_quaternion()
	if leader == null: course = way
	elif leader != star and not heads.is_empty(): heads[-1].hold -= wrapf(star.s - leader_s, -earth.length / 2, earth.length / 2) # Another plane is followed now. The headline stays where it is.
	leader = star; leader_s = star.s; course = course.slerp(way, 1.0 - exp(-d * 3.0))
	for i in heads.size():
		var h := heads[i]; var fresh: bool = h.age == 0.0; h.age += d
		if h.held and i < heads.size() - 1: h.held = false; h.age = 0.01
		if h.held:
			if heads.size() == 1: h.hold = lerpf(h.hold, HOLD, 1.0 - exp(-d * 1.0))
			var spot: Vector3 = earth.at(star.s) + course * Vector3(sin(clock * 0.37) * 0.8, HIGH + sin(clock * 0.6) * 0.7, -h.hold)
			# It drifts, but never out of the picture or under the line at the top. Looking around does not move it.
			var seen: Vector3 = home.affine_inverse() * spot; var high: float = -seen.z * tan(deg_to_rad(eye.fov) / 2.0); var view := eye.get_viewport().get_visible_rect().size
			var room := maxf(high * view.x / view.y * 0.93 - h.half.x, 0.0); seen.x = clampf(seen.x, -room, room); seen.y = minf(seen.y, high * 0.86 - h.half.y); spot = home * seen
			h.root.position = spot.lerp(eye.basis.y * earth.R * 1.5, r * r) # Resting, it floats above the Earth and grows with the distance.
		else:
			h.root.position += star.basis.z * 16.0 * d # It comes towards the planes, as they are too slow to reach it soon.
			h.past = (h.root.position - star.position).dot(-star.basis.z) < -12.0 or h.age > 5.0
		var gone: bool = h.get("past", false); h.show = move_toward(h.show, 0.0 if gone or (h.held and heads.size() > 1) else 1.0, d * 3.0)
		var to: Vector3 = eye.position - h.root.position; var face := Basis.looking_at(-to, eye.basis.y.lerp(h.root.position.normalized(), 1.0 - r)).rotated(to.normalized(), sin(clock * 0.45) * 0.025).orthonormalized()
		if h.held or to.length() > 24.0: h.turn = face.get_rotation_quaternion() if fresh else h.turn.slerp(face.get_rotation_quaternion(), 1.0 - exp(-d * lerpf(6.0, 8.0, r)))
		h.root.basis = Basis(h.turn).scaled(Vector3.ONE * maxf(h.show, 0.01) * lerpf(1.0, to.length() / 56.0, minf(r * 4.0, 1.0))); h.root.visible = h.show > 0.02
	while heads.size() > 1 and heads[0].show <= 0.0: heads.pop_front().root.queue_free()

# --- Events

func mine(plane: Node3D) -> Array: return items.filter(func(one): return one.plane == plane)

func count(one: Dictionary, text: String) -> void:
	if one.kind == "files": one.words = {text: 1} # A newer total replaces the older one.
	elif text != "": one.words[text] = one.words.get(text, 0) + 1

# A ring that a plane flies through. The same kind again makes it bigger, and a fast replay lets one ring stand for several kinds.
func ring(kind: String, text: String, plane: Node3D) -> void:
	var before := mine(plane); var last: Dictionary = before[-1] if not before.is_empty() else {}; var far: float = earth.gap(plane.s, last.s) if not last.is_empty() else 0.0
	if far > 8.0 and far < 300.0 and (last.kind == kind or (far > 40.0 and kind != "failed" and last.kind != "failed")):
		last.n += 1; count(last, text); pop(last.node, 0.0, minf(1.0 + 0.15 * last.n, 1.7)); return
	var s := fposmod(plane.s + (maxf(NEXT, far + APART) if far < 300.0 else NEXT), earth.length)
	# Each one is a little to the side of the last, so the plane has to steer. It must not wander off its place in the formation.
	var was: Vector2 = last.off if not last.is_empty() else plane.off; var home := Vector2(plane.place.x, plane.place.y); var off := home + ((was - home) * 0.55 + Vector2(randf_range(1.8, 3.4) * (-1.0 if was.x > home.x else 1.0), randf_range(-1.6, 1.6))).limit_length(4.5)
	var root := Node3D.new(); add_child(root); root.position = earth.beside(s, off.x, off.y); root.basis = earth.frame(s); var c: Color = TINT.get(kind, TINT.tool)
	if kind == "failed": storm(root)
	else:
		var hoop := TorusMesh.new(); hoop.inner_radius = 2.7; hoop.outer_radius = 3.12; hoop.rings = 40; hoop.ring_segments = 10; earth.put(hoop, earth.glow(c.lerp(Color.WHITE, 0.12)), Vector3.ZERO, root).rotation.x = PI / 2
		var edge := TorusMesh.new(); edge.inner_radius = 2.62; edge.outer_radius = 2.76; edge.rings = 40; edge.ring_segments = 6; earth.put(edge, earth.glow(c.lerp(Color.WHITE, 0.75)), Vector3.ZERO, root).rotation.x = PI / 2
		earth.put(earth.cone(2.7, 0.01, 32, 2.7), earth.glow(Color(c, 0.13)), Vector3.ZERO, root).rotation.x = PI / 2
		for n in root.get_children(): n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pop(root, 0.0); items.append({"kind": kind, "node": root, "plane": plane, "s": s, "off": off, "n": 1, "words": {}, "color": c}); count(items[-1], text)

# Dark balls with a red bolt below them.
func storm(root: Node3D) -> void:
	var dark: StandardMaterial3D = earth.paint(Color(0.17, 0.17, 0.23)); var puff: SphereMesh = earth.ball(1.0); puff.radial_segments = 10; puff.rings = 5
	for p in [[0.0, 0.5, 1.7], [-1.7, 0.1, 1.25], [1.7, 0.2, 1.3], [-0.8, 1.2, 1.1], [0.9, 1.3, 1.0], [-2.8, -0.1, 0.8], [2.8, 0.0, 0.8]]: earth.put(puff, dark, Vector3(p[0], p[1], randf_range(-0.4, 0.4)), root, Vector3.ONE * p[2])
	for p in [[0.25, -1.5, -0.45], [-0.1, -2.3, 0.75], [0.1, -3.1, -0.45]]: earth.put(earth.box(Vector3(0.32, 1.15, 0.2)), earth.glow(TINT.failed), Vector3(p[0], p[1], 0.7), root).rotation.z = p[2]

func goal(plane: Node3D): # What this plane steers to next: how far, right and up.
	var next = null
	for one in items: if one.plane == plane:
		var far: float = earth.gap(plane.s, one.s); if next == null or far < next.x: next = Vector3(far, one.off.x, one.off.y)
	return next

func unmet(plane: Node3D) -> bool: return items.any(func(one): return one.plane == plane) or balloons.any(func(one): return one.plane == plane) or heads.size() > 1

func met(one: Dictionary) -> void:
	var plane: Node3D = one.plane; var push: Vector3 = -plane.basis.z * plane.speed * 0.055
	plane.boost = 1.0
	if one.kind == "failed": plane.wobble = 1.0; burst(one.node.position, Color(0.16, 0.16, 0.22), Color(0.34, 0.34, 0.42), 34, 7.0, puffs(), push)
	else:
		burst(one.node.position, one.color, one.color.lerp(Color.WHITE, 0.7), 22 + 6 * mini(one.n, 6), 9.0, paper(), push)
	var t: Tween = one.node.create_tween(); t.set_parallel(); t.tween_property(one.node, "scale", one.node.scale * (0.01 if one.kind == "failed" else 1.25), 0.22).set_ease(Tween.EASE_OUT)
	for n in one.node.get_children(): if n.material_override.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA and one.kind != "failed": n.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for n in one.node.get_children(): if one.kind != "failed": t.tween_property(n.material_override, "albedo_color:a", 0.0, 0.22)
	t.chain().tween_callback(one.node.queue_free)
	if one.words.is_empty(): return
	var words: Array = one.words.keys().map(func(w): return w if one.words[w] == 1 else "%s ×%d" % [w, one.words[w]]); var bad: bool = one.kind == "failed"
	tell(plane, "  ·  ".join(words), one.color if bad else TINT.edit.lerp(Color.WHITE, 0.55), Color(1.0, 0.95, 0.92) if bad else INK, 6.0 if one.kind == "files" else 1.8)

func puffs() -> Mesh: var m: SphereMesh = earth.ball(0.45); m.radial_segments = 8; m.rings = 4; return m

# --- Commits

# A hot-air balloon beside the route that stays. More changed lines make it larger. The plane that got it flies there and is cheered once, then its `plane` is null.
func balloon(lines: float, plane: Node3D) -> void:
	var size := 1.0 if lines < 40.0 else 1.45 if lines < 200.0 else 2.0; var s: float = plane.s + 32.0; var side := -1.0 if balloons.size() % 2 == 0 else 1.0
	for i in int(earth.length / 6.0): # The next free place. The search ends after one trip.
		if not balloons.any(func(o): return minf(earth.gap(s, o.s), earth.gap(o.s, s)) < 13.0): break
		s += 6.0
	s = fposmod(s, earth.length); var root := Node3D.new(); add_child(root); var where: Vector3 = earth.beside(s, side * (12.0 + size * 2.5), -3.0 - size * 3.0); var dir := where.normalized(); root.basis = earth.frame(s)
	root.position = dir * maxf(where.length(), earth.R + earth.height(dir) + 3.0 + size * 2.2) # Below the planes, but clear of the mountains.
	var cloth: Array = CLOTH[balloons.size() % CLOTH.size()]; var m := ShaderMaterial.new(); m.shader = load("res://paint.gdshader"); for k in [["main", cloth[0]], ["other", cloth[1]], ["split", 2], ["at", 6.0]]: m.set_shader_parameter(k[0], k[1])
	var bag := Node3D.new(); root.add_child(bag); earth.put(earth.ball(2.6), m, Vector3(0, 3.0, 0), bag, Vector3(1, 1.08, 1)); earth.put(earth.cone(0.75, 1.7, 24, 2.05), m, Vector3(0, 0.55, 0), bag); earth.put(earth.box(Vector3(1.0, 0.75, 1.0)), earth.paint(Color(0.55, 0.36, 0.20)), Vector3(0, -1.75, 0), bag)
	for x in [-0.42, 0.42]: for z in [-0.42, 0.42]: earth.put(earth.box(Vector3(0.05, 1.4, 0.05)), earth.paint(Color(0.35, 0.25, 0.18)), Vector3(x, -0.8, z), bag)
	pop(root, 0.0, size); balloons.append({"s": s, "node": root, "bag": bag, "size": size, "plane": plane}); if balloons.size() > 40: balloons.pop_front().node.queue_free()

# The planes flew on during a replay, so what was ahead of them is behind them now.
func sweep() -> void:
	for one in items: one.node.queue_free()
	items.clear()
	for one in balloons: one.plane = null

func step(d: float, clock: float, star: Node3D, eye: Camera3D, home: Transform3D, r: float) -> void:
	for one in items:
		if not one.plane.visible: one.done = true; one.node.queue_free()
		elif earth.gap(one.plane.s, one.s) < 0.8 or earth.gap(one.plane.s, one.s) > earth.length - 60.0: one.done = true; met(one)
	items = items.filter(func(one): return not one.has("done"))
	for one in balloons:
		one.bag.position.y = sin(clock * 0.7 + one.s) * 0.5; one.bag.scale = Vector3.ONE * (1.0 + 2.2 * r) # Larger from far away, or they could not be seen.
		if one.plane == null or earth.gap(one.s, one.plane.s) > 60.0: continue
		burst(one.node.position + one.node.basis.y.normalized() * 3.0, GOLD, Color(0.2, 1.0, 0.55), 90, 13.0, paper()); burst(one.plane.position - one.plane.basis.z * 8.0, GOLD, Color(1.0, 0.45, 0.80), 60, 8.0, paper(), -one.plane.basis.z * 1.0)
		tell(one.plane, "commit", GOLD); one.plane = null
	float_heads(d, clock, star, eye, home, r)
