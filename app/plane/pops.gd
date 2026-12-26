# Everything that comes up on the way: headlines in solid letters, a coloured trail for each event, a storm cloud for a failure, and a balloon for each commit.
# As in Voyage, a headline is a thing in the world: it flies in from far away and floats ahead of the planes. When a newer one comes it is let go and passed.
extends Node3D
const Solid := preload("res://common/solid_text.gd")
const HOLD := 40.0 # How far ahead the newest headline floats.
const HIGH := 11.8 # And how far above the route.
const FAR := 150.0 # Where it comes from.
const NEXT := 18.0 # From a plane to a storm cloud.
const INK := Color(0.05, 0.07, 0.14)
const GOLD := Color(1.0, 0.84, 0.35)
const TINT := {"command": Color(1.0, 0.62, 0.15), "edit": Color(0.15, 0.90, 0.45), "read": Color(0.30, 0.50, 1.0), "search": Color(0.35, 0.90, 1.0), "web": Color(0.10, 0.85, 0.80), "agent": Color(1.0, 0.45, 0.80), "tool": Color(0.88, 0.92, 1.0), "thought": Color(0.70, 0.38, 1.0), "failed": Color(1.0, 0.16, 0.12)}
const PALETTE := [Color(1.0, 0.72, 0.42), Color(0.66, 0.84, 1.0), Color(0.50, 1.0, 0.78), Color(0.95, 0.72, 1.0)]
const CLOTH := [[Color(0.93, 0.24, 0.20), Color(1.0, 0.93, 0.78)], [Color(1.0, 0.76, 0.20), Color(0.93, 0.36, 0.20)], [Color(0.16, 0.62, 0.62), Color(1.0, 0.93, 0.78)], [Color(0.50, 0.32, 0.78), Color(1.0, 0.80, 0.30)]]
var earth: Node3D
var bold: Font
var thin: Font
var heads: Array[Dictionary] = [] # Oldest first. The last one is current, any other is about to be passed.
var course := Quaternion.IDENTITY # The way ahead, followed slowly, so that a headline drifts in a bend.
var leader: Node3D
var leader_s := 0.0
var items: Array[Dictionary] = [] # Storm clouds that a plane still flies to.
var balloons: Array[Dictionary] = []
var gift := {} # The balloon that was asked for.
var aside := 0.0 # How far the camera looks away from the route, at a city. The headline comes along.

func pop(n: Node3D, late: float, size := 1.0) -> void:
	n.scale = Vector3.ONE * 0.001
	n.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(n, "scale", Vector3.ONE * size, 0.55).set_delay(late)

# Paper, sparks or bits of cloud flying out once.
func burst(where: Vector3, a: Color, b: Color, count: int, power: float, mesh: Mesh, push := Vector3.ZERO, spread := 75.0) -> void:
	var p := CPUParticles3D.new(); var m: StandardMaterial3D = earth.glow(Color.WHITE); m.vertex_color_use_as_albedo = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED; mesh.surface_set_material(0, m)
	var up := where.normalized(); p.mesh = mesh; p.amount = count; p.lifetime = 1.5; p.one_shot = true; p.explosiveness = 0.95; p.direction = (up + push).normalized(); p.spread = spread; p.initial_velocity_min = power * 0.4 + push.length(); p.initial_velocity_max = power + push.length(); p.gravity = -up * 5.0
	p.angle_max = 360; p.particle_flag_rotate_y = true; p.angular_velocity_max = 400; var fade := Curve.new(); fade.add_point(Vector2(0, 1)); fade.add_point(Vector2(0.6, 1)); fade.add_point(Vector2(1, 0)); p.scale_amount_curve = fade
	var g := Gradient.new(); g.set_color(0, a); g.set_color(1, b); p.color_initial_ramp = g; add_child(p); p.position = where; p.emitting = true
	p.create_tween().tween_callback(p.queue_free).set_delay(2.5)

# Over the city once the camera faces it. Otherwise it is usually offscreen on the tangent. Then
# keep the bursts on its side of the approach and leave them in world space as the camera moves on.
func homecoming(city: Vector3, eye: Camera3D, facing := false) -> void:
	var center: Vector3 = city * (earth.R + (9.0 if facing else earth.HIGH + 3.0))
	var side := eye.global_basis.x
	if not eye.is_position_in_frustum(center):
		var toward := signf(side.dot(center - eye.global_position))
		center = eye.to_global(Vector3(12.0 * toward, 4.0, -30.0))
	firework(center - side * 3.0, GOLD)
	create_tween().tween_callback(firework.bind(center + side * 3.0 + city * 2.0, Color(1.0, 0.48, 0.26))).set_delay(0.38)

func firework(at: Vector3, tint: Color) -> void:
	var spark: SphereMesh = earth.ball(0.16)
	spark.radial_segments = 6
	spark.rings = 3
	burst(at, tint, Color.WHITE, 64, 7.5, spark, Vector3.ZERO, 180.0)

func paper() -> Mesh: return earth.box(Vector3(0.30, 0.05, 0.20))

# A small label in solid letters that travels above a plane and fades. At most two show at once, and one that stays longer keeps the upper row.
func tell(plane: Node3D, text: String, c: Color, edge := INK, stay := 1.8) -> Solid:
	var rows: Array = plane.get_children().filter(func(n): return n is Solid and not n.is_queued_for_deletion()); var long: Array = rows.filter(func(r): return r.has_meta("long")); var upper = long[-1] if not long.is_empty() else rows[-1] if not rows.is_empty() else null
	for other in rows: if other != upper: other.queue_free()
	if upper != null: upper.lift = 2.75
	var l := Solid.new(); l.layers = Solid.TEXT_LAYER; l.font = bold; l.tall = 0.53; l.text = text; l.paint(c, Color(0.16, 0.20, 0.46) if edge == INK else edge)
	if stay > 2.0: l.set_meta("long", true)
	plane.add_child(l); l.lift = 2.1; pop(l, 0.0)
	var t := l.create_tween(); t.tween_interval(stay - 0.5); t.tween_property(l, "alpha", 0.0, 0.5); t.tween_callback(l.queue_free); return l

func launch(plane: Node3D) -> void:
	plane.color("start", plane.tint)
	if Activity.signs: cue(plane, Activity.GO)

# One cue per plane: "go!", the start of the message, or the name of a stunt, as large as "go!".
const Activity := preload("res://common/activity.gd")
func cue(plane: Node3D, text: String, short := false) -> Solid:
	short = short or text == Activity.GO
	for label in plane.get_children():
		if label is Solid and label.has_meta("cue"): label.queue_free()
	var size := 0.40 if text.length() < 50 else 0.33
	if not short: text = cue_lines(text, size)
	var l := tell(plane, text, Activity.YOU, INK, Activity.stay(Activity.GO if short else text)); l.set_meta("cue", true)
	if short: return l
	# A sentence at full size hides the planes beside it. A long one takes a second line, upwards.
	l.fit(size, 0.0, VERTICAL_ALIGNMENT_BOTTOM); l.lift = 1.8; return l

# Wrap once using the actual font, breaking long words only when needed.
func cue_lines(text: String, size: float) -> String:
	var p := TextParagraph.new()
	p.width = 10.0 / size * Solid.EM
	p.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	p.add_string(text, bold, Solid.EM)
	if p.get_line_count() < 2: return text
	var first := text.left(p.get_line_range(0).y).strip_edges()
	var second := p.get_line_range(1)
	var last := text.substr(second.x, second.y - second.x).strip_edges()
	if p.get_line_count() > 2:
		while bold.get_string_size(last + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, Solid.EM).x > p.width:
			last = last.left(-1).strip_edges()
		last += "…"
	return first + "\n" + last

# The name of a stunt follows the plane through it, clear of the wings.
func trick(plane: Node3D, move: String) -> void:
	var suffix := " ×%d" % plane.combo if plane.combo > 1 else "!"
	var l := cue(plane, move.replace("_", " ") + suffix, true)
	l.over = plane.body; l.lift = 2.8

# --- Stories

func solid(text: String, f: Font, tall: float, face: Color, to: Node3D, where: Vector3, late: float) -> MeshInstance3D:
	var m := TextMesh.new(); m.font = f; m.text = text; m.font_size = 64; m.pixel_size = tall / 64.0; m.depth = tall * 0.3; m.curve_step = 2.0; m.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; m.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var s := ShaderMaterial.new(); s.shader = load("res://plane/letters.gdshader"); s.set_shader_parameter("face", Vector3(face.r, face.g, face.b))
	var n: MeshInstance3D = earth.put(m, s, where, to); pop(n, late); return n

func fold(text: String, tall: float, wide: float) -> PackedStringArray:
	var p := TextParagraph.new(); p.width = wide / tall * 64.0; p.add_string(text, bold, 64); var out := PackedStringArray()
	for i in p.get_line_count(): var r := p.get_line_range(i); out.append(text.substr(r.x, r.y - r.x).strip_edges())
	return out

# Words pop in one after another, then the parts of the story beside them.
func headline(p: Dictionary) -> void:
	if not heads.is_empty() and heads[-1].name == p.head:
		names(heads[-1], p, 0.0)
		heads[-1].read_until = heads[-1].age + SWEEP + 1.5
		flash()
		return
	var root := Node3D.new(); add_child(root); var words := Node3D.new(); root.add_child(words); var tall := 0.0; var lines: PackedStringArray
	for size in [[5.6, 46.0], [4.7, 46.0], [3.8, 50.0], [2.9, 56.0]]: # Long ones get smaller letters before they get cut.
		tall = size[0]; lines = fold(p.head, tall, size[1])
		if lines.size() <= 2 or (lines.size() == 3 and tall < 4.0): break
	if lines.size() > 4: lines.resize(4); lines[3] = lines[3].left(-2) + "…"
	var late := 0.15; var wide := 0.0
	for i in lines.size():
		var x := 0.0; wide = maxf(wide, bold.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * tall / 64.0)
		for word in lines[i].split(" ", false):
			solid(word, bold, tall, Color(1.0, 0.96, 0.86), words, Vector3(x, (lines.size() / 2.0 - 1 - i) * tall * 1.12, 0), late); late += 0.055
			x += bold.get_string_size(word + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * tall / 64.0
	var h := {"name": p.head, "root": root, "words": words, "wide": wide, "half": Vector2(wide / 2, lines.size() * tall * 0.56), "held": true, "read_until": late + 2.5, "hold": FAR, "age": 0.0, "show": 1.0, "parts": null, "beam": INF}; heads.append(h); names(h, p, late + 0.3)

# Light crosses the headline once for each message. A headline that has just come up is let in first.
const SWEEP := 1.3
func flash() -> void: if not heads.is_empty(): heads[-1].beam = minf(heads[-1].age - 1.2, 0.0)

func shine(h: Dictionary, d: float) -> void:
	if h.beam > SWEEP: return
	h.beam += d
	for word in h.words.get_children(): word.material_override.set_shader_parameter("beam", lerpf(-8.0, h.wide + 8.0, h.beam / SWEEP) - word.position.x + word.position.y * 0.5)

# Each part of the story is a small star beside the headline, with its name. Together they are centred.
# After an update the parts it left alone are dim, and light crosses the others. A new part has a larger star.
func names(h: Dictionary, p: Dictionary, late: float) -> void:
	if h.parts != null: h.parts.queue_free()
	var g := Node3D.new(); h.root.add_child(g); h.parts = g; var row: Array = p.streams.slice(0, 5); var tall := 1.9; var side := 0.0
	const DOT_X := 1.2
	const LABEL_X := DOT_X + 1.5
	var told := row.any(func(one): return one.has("news"))
	for i in row.size():
		var text: String = row[i].name; var news: String = row[i].get("news", ""); var y := (row.size() / 2.0 - 0.5 - i) * 3.5; var c: Color = PALETTE[i % PALETTE.size()]
		while text.length() > 4 and thin.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * tall / 64.0 > 24.0: text = text.trim_suffix("…").left(-1).rstrip(" ") + "…"
		if told and news == "": c = c.darkened(0.25)
		var long := thin.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * tall / 64.0
		pop(earth.put(earth.ball(0.9 if news == "new" else 0.5), earth.glow(c.lerp(Color.WHITE, 0.0 if told and news == "" else 0.3)), Vector3(DOT_X, y, 0), g), late + i * 0.3)
		var label := solid(text, thin, tall, c, g, Vector3(LABEL_X, y - tall * 0.42, 0), late + i * 0.3)
		if news != "": label.create_tween().tween_method(func(x): label.material_override.set_shader_parameter("beam", x), -8.0, long + 8.0, SWEEP).set_delay(late + i * 0.3 + 0.5)
		side = maxf(side, LABEL_X + long)
	var all: float = h.wide + (5.0 + side if side > 0.0 else 0.0); h.words.position.x = -all / 2; h.half.x = all / 2; g.position.x = -all / 2 + h.wide + 5.0

# The newest headline floats ahead in the world, so the planes move below it and it does not shake with the camera.
# An older one stays where it was let go. The next waits far away until that has been passed.
func float_heads(d: float, clock: float, star: Node3D, eye: Camera3D, home: Transform3D, r: float) -> void:
	var way: Quaternion = earth.frame(star.s).get_rotation_quaternion()
	if leader == null: course = way
	elif leader != star and not heads.is_empty(): heads[-1].hold -= star.s - leader_s # Another plane is followed now. The headline stays where it is.
	leader = star; leader_s = star.s; course = course.slerp(way, 1.0 - exp(-d * 3.0))
	for i in heads.size():
		var h := heads[i]; var fresh: bool = h.age == 0.0; h.age += d; shine(h, d)
		if h.held and i < heads.size() - 1: h.held = false; h.age = 0.01
		if h.held:
			if heads.size() == 1: h.hold = lerpf(h.hold, HOLD, 1.0 - exp(-d * 1.0))
			var spot: Vector3 = earth.at(star.s) + course * Vector3(sin(clock * 0.37) * 0.8, HIGH + star.rise * 0.9 + sin(clock * 0.6) * 0.7, -h.hold)
			spot = spot.lerp(home * Vector3(sin(clock * 0.37) * 0.8, HIGH, -h.hold - 9.0), aside)
			# It drifts, but never out of the picture or under the lines at the top. Looking around does not move it.
			var seen: Vector3 = home.affine_inverse() * spot; var high: float = -seen.z * tan(deg_to_rad(eye.fov) / 2.0); var view := eye.get_viewport().get_visible_rect().size
			var room := maxf(high * view.x / view.y * 0.93 - h.half.x, 0.0); seen.x = clampf(seen.x, -room, room); seen.y = minf(seen.y, high * 0.77 - h.half.y); spot = home * seen
			h.root.position = spot.lerp(eye.basis.y * earth.R * 1.5, r * r) # Resting, it floats above the Earth and grows with the distance.
		else:
			h.root.position += star.basis.z * 55.0 * d # It comes towards the planes, as they are too slow to reach it soon.
			h.past = (h.root.position - star.position).dot(-star.basis.z) < -12.0 or h.age > 1.0
		var gone: bool = h.get("past", false); h.show = move_toward(h.show, 0.0 if gone or (h.held and heads.size() > 1) else 1.0, d * 3.0)
		var to: Vector3 = eye.position - h.root.position; var face := Basis.looking_at(-to, eye.basis.y.lerp(h.root.position.normalized(), 1.0 - r)).rotated(to.normalized(), sin(clock * 0.45) * 0.025).orthonormalized()
		if h.held or to.length() > 24.0: h.turn = face.get_rotation_quaternion() if fresh else h.turn.slerp(face.get_rotation_quaternion(), 1.0 - exp(-d * lerpf(6.0, 8.0, r)))
		h.root.basis = Basis(h.turn).scaled(Vector3.ONE * maxf(h.show, 0.01) * lerpf(1.0, to.length() / 56.0, minf(r * 4.0, 1.0))); h.root.visible = h.show > 0.02
	while heads.size() > 1 and heads[0].show <= 0.0: heads.pop_front().root.queue_free()

# --- Events

func mine(plane: Node3D) -> Array: return items.filter(func(one): return one.plane == plane)

# Activity changes the trail and labels while the flight path stays continuous.
func work(kind: String, text: String, plane: Node3D) -> void:
	if kind == "failed": cloud(text, plane); return
	var c: Color = TINT.get(kind, TINT.tool); plane.color(kind, c)
	if text == "" or not Activity.events: return
	var n := 1 # The same word again counts up instead of repeating.
	for l in plane.get_children(): if l is Solid and l.get_meta("word", "") == text: n = l.get_meta("n") + 1; l.free()
	var l := tell(plane, text if n == 1 else "%s ×%d" % [text, n], c.lerp(Color.WHITE, 0.55)); l.set_meta("word", text); l.set_meta("n", n)

# How much changed in the project is only text, at once. A newer total replaces the older one.
func changes(text: String, plane: Node3D) -> void:
	for l in plane.get_children(): if l is Solid and l.has_meta("long") and not l.has_meta("cue"): l.free()
	if Activity.events: tell(plane, text, TINT.edit.lerp(Color.WHITE, 0.55), INK, 6.0)

# A failure is a storm cloud ahead, and the plane flies through it. Another one before it gets there makes it bigger.
func cloud(text: String, plane: Node3D) -> void:
	var before := mine(plane)
	if not before.is_empty() and before[-1].s - plane.s > 8.0:
		var last: Dictionary = before[-1]; last.n += 1; last.words[text] = last.words.get(text, 0) + 1; pop(last.node, 0.0, minf(1.0 + 0.15 * last.n, 1.7)); return
	var s: float = plane.s + NEXT; var off: Vector2 = plane.offset_at(s)
	var root := Node3D.new(); add_child(root); root.position = earth.beside(s, off.x, off.y); root.basis = earth.frame(s); storm(root)
	pop(root, 0.0); items.append({"node": root, "plane": plane, "s": s, "off": off, "n": 1, "words": {text: 1}})

# Dark balls with a red bolt below them.
func storm(root: Node3D) -> void:
	var dark: StandardMaterial3D = earth.paint(Color(0.17, 0.17, 0.23)); var puff: SphereMesh = earth.ball(1.0); puff.radial_segments = 10; puff.rings = 5
	for p in [[0.0, 0.5, 1.7], [-1.7, 0.1, 1.25], [1.7, 0.2, 1.3], [-0.8, 1.2, 1.1], [0.9, 1.3, 1.0], [-2.8, -0.1, 0.8], [2.8, 0.0, 0.8]]: earth.put(puff, dark, Vector3(p[0], p[1], randf_range(-0.4, 0.4)), root, Vector3.ONE * p[2])
	for p in [[0.25, -1.5, -0.45], [-0.1, -2.3, 0.75], [0.1, -3.1, -0.45]]: earth.put(earth.box(Vector3(0.32, 1.15, 0.2)), earth.glow(TINT.failed), Vector3(p[0], p[1], 0.7), root).rotation.z = p[2]

func unmet(plane: Node3D) -> bool: return items.any(func(one): return one.plane == plane) or balloons.any(func(one): return one.plane == plane) or heads.size() > 1

func met(one: Dictionary) -> void:
	var plane: Node3D = one.plane
	burst(one.node.position, Color(0.16, 0.16, 0.22), Color(0.34, 0.34, 0.42), 34, 7.0, puffs(), -plane.basis.z * plane.speed * 0.055)
	var t: Tween = one.node.create_tween(); t.tween_property(one.node, "scale", one.node.scale * 0.01, 0.22).set_ease(Tween.EASE_OUT); t.tween_callback(one.node.queue_free)
	var words: Array = one.words.keys().filter(func(w): return w != "").map(func(w): return w if one.words[w] == 1 else "%s ×%d" % [w, one.words[w]])
	if Activity.events and not words.is_empty(): tell(plane, "  ·  ".join(words), TINT.failed, Color(1.0, 0.95, 0.92))

func puffs() -> Mesh: var m: SphereMesh = earth.ball(0.45); m.radial_segments = 8; m.rings = 4; return m

# --- Commits

# A hot-air balloon beside the route that stays. More changed lines make it larger. The plane that got it flies there and is cheered once, then its `plane` is null.
func balloon(lines: float, plane: Node3D) -> void:
	var size := 1.0 if lines < 40.0 else 1.45 if lines < 200.0 else 2.0; var s: float = plane.s + 32.0; var side := -1.0 if balloons.size() % 2 == 0 else 1.0
	for i in 40: # The next free place.
		var there: Vector3 = earth.beside(s, side * 15.0, -6.0)
		if not balloons.any(func(o): return o.node.position.distance_to(there) < 16.0): break
		s += 6.0
	var root := Node3D.new(); add_child(root); var where: Vector3 = earth.beside(s, side * (12.0 + size * 2.5), -3.0 - size * 3.0); var dir := where.normalized(); root.basis = earth.frame(s)
	root.position = dir * maxf(where.length(), earth.R + earth.height(dir) + 3.0 + size * 2.2) # Below the planes, but clear of the mountains.
	var cloth: Array = CLOTH[balloons.size() % CLOTH.size()]; var m := ShaderMaterial.new(); m.shader = load("res://plane/paint.gdshader"); for k in [["main", cloth[0]], ["other", cloth[1]], ["split", 2], ["at", 6.0]]: m.set_shader_parameter(k[0], k[1])
	var bag := basket(root, m)
	pop(root, 0.0, size); balloons.append({"s": s, "node": root, "bag": bag, "size": size, "plane": plane})
	earth.stops.append(root.position)
	if balloons.size() > 40: remove_balloon(0)

func remove_balloon(index: int) -> void:
	balloons.pop_at(index).node.queue_free()
	earth.stops.remove_at(index)

# Pick the visible envelope or basket, including the extra scale at world zoom.
func balloon_hit(origin: Vector3, ray: Vector3, nearest: float) -> Node3D:
	if balloons.is_empty(): return null
	var end := origin + ray * 2500.0
	var globe := Geometry3D.segment_intersects_sphere(origin, end, Vector3.ZERO, earth.R)
	if not globe.is_empty(): nearest = minf(nearest, origin.distance_to(globe[0]))
	var picked: Node3D
	for one in balloons:
		var bag: Node3D = one.bag
		var scale_factor := bag.global_basis.x.length()
		for part in [Vector2(3.0, 2.8), Vector2(-0.8, 1.4)]:
			var hit := Geometry3D.segment_intersects_sphere(origin, end, bag.to_global(Vector3.UP * part.x), scale_factor * part.y)
			if not hit.is_empty() and origin.distance_to(hit[0]) < nearest:
				nearest = origin.distance_to(hit[0])
				picked = one.node
	return picked

func pop_balloon(target: Node3D) -> bool:
	for i in balloons.size():
		var one := balloons[i]
		if one.node != target: continue
		var center: Vector3 = one.bag.to_global(Vector3.UP * 3.0)
		burst(to_local(center), GOLD, Color(1.0, 0.35, 0.65), 90, 13.0, paper())
		remove_balloon(i)
		return true
	return false

func basket(root: Node3D, m: Material) -> Node3D:
	var bag := Node3D.new(); root.add_child(bag); earth.put(earth.ball(2.6), m, Vector3(0, 3.0, 0), bag, Vector3(1, 1.08, 1)); earth.put(earth.cone(0.75, 1.7, 24, 2.05), m, Vector3(0, 0.55, 0), bag); earth.put(earth.box(Vector3(1.0, 0.75, 1.0)), earth.paint(Color(0.55, 0.36, 0.20)), Vector3(0, -1.75, 0), bag)
	for x in [-0.42, 0.42]: for z in [-0.42, 0.42]: earth.put(earth.box(Vector3(0.05, 1.4, 0.05)), earth.paint(Color(0.35, 0.25, 0.18)), Vector3(x, -0.8, z), bag)
	return bag

# --- A balloon that was asked for. It flies along beside the plane, and a tap opens it to what it carries.

# The place is that of its middle, seen from the plane.
func offer(place := Vector3.ZERO) -> void:
	take_back()
	if place == Vector3.ZERO: place = Vector3(randf_range(4.8, 8.5) * [-1.0, 1.0].pick_random(), randf_range(1.2, 3.4), -randf_range(1.0, 6.0))
	var cloth: Array = CLOTH.pick_random(); var m := ShaderMaterial.new(); m.shader = load("res://plane/paint.gdshader"); for k in [["main", cloth[0]], ["other", cloth[1]], ["split", 2], ["at", 6.0]]: m.set_shader_parameter(k[0], k[1])
	var root := Node3D.new(); add_child(root); var bag := basket(root, m); pop(bag, 0.0, 0.4)
	gift = {"node": root, "bag": bag, "size": 0.4, "left": 12.0, "text": "counting…", "words": null, "at": place}

func take_back() -> void:
	if not gift.is_empty(): gift.node.queue_free()
	gift = {}

# What it carries can come after it was opened. More changed lines make it larger, as with a commit.
func fill(text: String, lines := 0.0) -> void:
	if gift.is_empty(): return
	gift.text = text
	if gift.words != null: gift.words.text = text; return
	gift.size = 0.4 if lines < 40.0 else 0.52 if lines < 200.0 else 0.66
	gift.bag.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(gift.bag, "scale", Vector3.ONE * gift.size, 0.5).set_delay(0.55)

func holds(origin: Vector3, ray: Vector3) -> bool:
	if gift.is_empty() or gift.words != null: return false
	var size: float = gift.node.scale.x; var middle: Vector3 = gift.node.position + gift.node.basis.y.normalized() * 1.8 * gift.size * size
	return Geometry3D.segment_intersects_sphere(origin, origin + ray * 2000.0, middle, maxf(4.6 * gift.size, 2.2) * size).size() > 0

func open() -> void:
	burst(gift.node.position + gift.node.basis.y * 1.8 * gift.size, GOLD, Color(1.0, 0.45, 0.80), 50, 6.0, paper())
	gift.bag.queue_free(); gift.left = 7.0
	var l := Solid.new(); l.layers = Solid.TEXT_LAYER; l.font = bold; l.text = gift.text; l.paint(Color.WHITE, Color(0.16, 0.20, 0.46)); l.fit(0.46)
	gift.node.add_child(l); gift.words = l; pop(l, 0.0)

func carry(d: float, clock: float, star: Node3D) -> void:
	if gift.is_empty(): return
	gift.left -= d
	if gift.left <= 0.0: take_back(); return
	var way: Basis = earth.frame(star.s); var size: float = star.scale.x
	gift.node.basis = way.scaled(Vector3.ONE * size)
	gift.node.position = star.position + way * (gift.at + Vector3.UP * (sin(clock * 1.4) * 0.15 - (1.8 * gift.size if gift.words == null else 0.0))) * size
	if gift.words != null: gift.words.alpha = clampf(gift.left / 0.5, 0.0, 1.0)

# The planes flew on during a replay, so what was ahead of them is behind them now.
func sweep() -> void:
	for one in items: one.node.queue_free()
	items.clear()
	for one in balloons: one.plane = null

func step(d: float, clock: float, star: Node3D, eye: Camera3D, home: Transform3D, r: float) -> void:
	for one in items:
		if not one.plane.visible: one.done = true; one.node.queue_free()
		elif one.s - one.plane.s < 0.8: one.done = true; met(one)
	items = items.filter(func(one): return not one.has("done"))
	for one in balloons:
		one.bag.position.y = sin(clock * 0.7 + one.s) * 0.5; one.bag.scale = Vector3.ONE * (1.0 + 2.2 * r) # Larger from far away, or they could not be seen.
		if one.plane == null or one.plane.s < one.s: continue
		burst(one.node.position + one.node.basis.y.normalized() * 3.0, GOLD, Color(0.2, 1.0, 0.55), 90, 13.0, paper()); burst(one.plane.position - one.plane.basis.z * 8.0, GOLD, Color(1.0, 0.45, 0.80), 60, 8.0, paper(), -one.plane.basis.z * 1.0)
		if Activity.events: tell(one.plane, "commit", GOLD)
		one.plane = null
	carry(d, clock, star)
	float_heads(d, clock, star, eye, home, r)
