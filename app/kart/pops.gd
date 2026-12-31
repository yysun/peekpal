# Everything that pops up on the way, as in Voyage: headlines in solid letters, a glass cube for each event, and a cup for each commit.
# The newest headline floats ahead of the car until it has been read and work goes on. Then it stays over the road and the car passes below it.
extends Node3D
const READ := 8.0
const INK := Color(0.05, 0.07, 0.14)
const GOLD := Color(1.0, 0.84, 0.35)
const TINT := {"command": Color(1.0, 0.62, 0.15), "edit": Color(0.15, 0.85, 0.45), "files": Color(0.15, 0.85, 0.45), "read": Color(0.25, 0.55, 1.0), "search": Color(0.30, 0.80, 1.0), "web": Color(0.15, 0.85, 0.85), "agent": Color(1.0, 0.45, 0.80), "tool": Color(0.80, 0.85, 0.95), "thought": Color(0.65, 0.35, 1.0), "failed": Color(1.0, 0.10, 0.08)}
const PALETTE := [Color(1.0, 0.62, 0.30), Color(0.50, 0.72, 1.0), Color(0.35, 0.95, 0.70), Color(0.92, 0.60, 1.0), Color(0.80, 0.95, 0.40), Color(0.45, 0.90, 1.0)]
var track: Node3D
var bold: Font
var thin: Font
var heads: Array[Dictionary] = [] # Oldest first. The last one is current.
var items: Array[Dictionary] = []
var cups: Array[Dictionary] = []

func pop(n: Node3D, late: float, size := 1.0) -> void:
	n.scale = Vector3.ONE * 0.001
	n.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(n, "scale", Vector3.ONE * size, 0.55).set_delay(late)

func vanish(n: Node3D) -> void:
	var t := n.create_tween(); t.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN).tween_property(n, "scale", Vector3.ONE * 0.001, 0.3); t.tween_callback(n.queue_free)

# Paper or sparks flying out once.
func burst(where: Vector3, a: Color, b: Color, count: int, power: float) -> void:
	var p := CPUParticles3D.new(); var bit := BoxMesh.new(); bit.size = Vector3(0.30, 0.06, 0.22); var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bit.material = m
	p.mesh = bit; p.amount = count; p.lifetime = 1.6; p.one_shot = true; p.explosiveness = 0.95; p.direction = Vector3.UP; p.spread = 60; p.initial_velocity_min = power * 0.5; p.initial_velocity_max = power; p.gravity = Vector3(0, -9, 0); p.angular_velocity_max = 400
	var g := Gradient.new(); g.set_color(0, a); g.set_color(1, b); p.color_initial_ramp = g; add_child(p); p.position = where; p.emitting = true
	p.create_tween().tween_callback(p.queue_free).set_delay(2.5)

# Glass splinters fly on in the direction of the car.
func shatter(where: Vector3, c: Color, count: int, push: Vector3) -> void:
	var p := CPUParticles3D.new(); var bit := PrismMesh.new(); bit.size = Vector3(0.55, 0.7, 0.05); var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = Color(c.lerp(Color.WHITE, 0.35), 0.75); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; bit.material = m
	p.mesh = bit; p.amount = count; p.lifetime = 1.1; p.one_shot = true; p.explosiveness = 1.0; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = 0.9; p.direction = (push.normalized() + Vector3.UP * 0.6).normalized(); p.spread = 55; p.initial_velocity_min = push.length() * 0.7; p.initial_velocity_max = push.length() * 1.5; p.gravity = Vector3(0, -16, 0)
	p.angle_max = 360; p.particle_flag_rotate_y = true; p.angular_velocity_min = -500; p.angular_velocity_max = 500; p.scale_amount_min = 0.4; p.scale_amount_max = 1.1; add_child(p); p.position = where; p.emitting = true
	p.create_tween().tween_callback(p.queue_free).set_delay(2.0)

func count(one: Dictionary, text: String) -> void:
	if text != "": one.words[text] = one.words.get(text, 0) + 1

const Activity := preload("res://common/activity.gd")

# What a smashed cube stood for, if that is worth reading.
func say(one: Dictionary) -> void:
	if one.words.is_empty() or not Activity.events: return
	var words: Array = one.words.keys().map(func(w): return w if one.words[w] == 1 else "%s ×%d" % [w, one.words[w]])
	var bad: bool = one.kind == "failed"
	tell(one.car, "  ·  ".join(words), one.color if bad else TINT.edit.lerp(Color.WHITE, 0.55), Color(1.0, 0.95, 0.92) if bad else INK, 6.0 if one.kind == "files" else 1.8)

# A small label that rises from a car and fades.
func tell(car: Node3D, text: String, c: Color, edge := INK, stay := 1.8) -> void:
	var l := Label3D.new(); l.text = text; l.font = bold; l.font_size = 96; l.outline_size = 30; l.pixel_size = 0.0055; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 2; l.outline_render_priority = 1
	l.modulate = c; l.outline_modulate = edge
	# It travels with the car. The last one moves up a row, and older ones go, so they never climb into the headline. One that stays longer keeps the upper row.
	var rows: Array = car.get_children().filter(func(c): return c is Label3D and not c.is_queued_for_deletion())
	var long: Array = rows.filter(func(r): return r.has_meta("long")); var upper = long[-1] if not long.is_empty() else rows[-1] if not rows.is_empty() else null
	for other in rows: if other != upper: other.queue_free()
	if upper != null: upper.position.y = 2.95
	if stay > 2.0: l.set_meta("long", true)
	car.add_child(l); l.position = Vector3(0, 2.4, 0); pop(l, 0.0)
	var t := l.create_tween(); t.tween_interval(stay - 0.5); t.tween_property(l, "modulate:a", 0.0, 0.5); t.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.5); t.tween_callback(l.queue_free)

# A ring of light that runs out from a car and travels with it.
func ring(car: Node3D, c: Color) -> void:
	var q := QuadMesh.new(); q.size = Vector2.ONE * 20.0; var m := ShaderMaterial.new(); m.shader = load("res://kart/ring.gdshader"); m.set_shader_parameter("tint", Vector3(c.r, c.g, c.b))
	var n: MeshInstance3D = track.put(q, m, Vector3(0, 1.2, 0), car); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t := n.create_tween(); t.tween_method(func(age): m.set_shader_parameter("age", age), 0.0, 4.0, 4.0); t.tween_callback(n.queue_free)

func solid(text: String, f: Font, tall: float, face: Color, to: Node3D, where: Vector3, late: float) -> void:
	var m := TextMesh.new(); m.font = f; m.text = text; m.font_size = 64; m.pixel_size = tall / 64.0; m.depth = tall * 0.3; m.curve_step = 2.0; m.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; m.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var s := ShaderMaterial.new(); s.shader = load("res://kart/letters.gdshader"); s.set_shader_parameter("face", Vector3(face.r, face.g, face.b))
	var n: MeshInstance3D = track.put(m, s, where, to); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pop(n, late)

func fold(text: String, tall: float, wide: float) -> PackedStringArray:
	var p := TextParagraph.new(); p.width = wide / tall * 64.0; p.add_string(text, bold, 64); var out := PackedStringArray()
	for i in p.get_line_count(): var r := p.get_line_range(i); out.append(text.substr(r.x, r.y - r.x).strip_edges())
	return out

# Words pop in one after another, then the parts of the story below them.
func headline(p: Dictionary) -> void:
	var root := Node3D.new(); add_child(root); var tall := 3.6; var lines: PackedStringArray
	for size in [3.4, 2.8, 2.2, 1.8]:
		tall = size; lines = fold(p.head, tall, 42.0)
		if lines.size() <= 2 or (lines.size() == 3 and size < 2.5): break
	if lines.size() > 3: lines.resize(3); lines[2] = lines[2].left(-2) + "…"
	var late := 0.2
	for i in lines.size():
		var x: float = -bold.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * tall / 128.0
		for word in lines[i].split(" ", false):
			solid(word, bold, tall, p.get("receipt", Color(1.0, 0.96, 0.86)), root, Vector3(x, (lines.size() - 1 - i) * tall * 1.12, 0), late); late += 0.13
			x += bold.get_string_size(word + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * tall / 64.0
	var h := {"receipt":p.has("receipt"), "name": p.head, "root": root, "s": -1.0, "age": 0.0, "show": 1.0, "wide": 0.0, "over": false, "parts": null}; heads.append(h); names(h, p, late + 0.3)
	while heads.size() > 6: heads.pop_front().root.queue_free()

func names(h: Dictionary, p: Dictionary, late: float) -> void:
	if h.parts != null: h.parts.queue_free()
	h.over = false # The new letters have to be moved in front too.
	var g := Node3D.new(); h.root.add_child(g); h.parts = g; var row: Array = p.streams.slice(0, 4); var tall := 1.35; var wide := 0.0
	var span := func(t: String) -> float: return thin.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * tall / 64.0 + 2.2
	for part in row: wide += span.call(part.name)
	var x := -wide / 2 + 1.1
	for i in row.size(): solid(row[i].name, thin, tall, PALETTE[i], g, Vector3(x, -2.1, 0), late + i * 0.3); x += span.call(row[i].name)

func held() -> bool: return not heads.is_empty() and heads[-1].s < 0.0

# An event is a glass cube on the car's own lane, so the car smashes it. The same kind again makes it bigger.
func cube(kind: String, text: String, car: Node3D) -> void:
	var last := {}
	for one in items: if one.car == car: last = one
	# When a fast replay brings more than fit on the road, the last cube stands for them. A failure always gets its own.
	var far: float = gap(car.s, last.s) if not last.is_empty() else 0.0
	if far > 14.0 and far < 200.0 and (last.kind == kind or (far > 110.0 and kind != "failed")):
		last.n += 1; count(last, text); pop(last.node, 0.0, minf(1.0 + 0.18 * last.n, 1.8)); return
	var ahead := 42.0 if last.is_empty() else maxf(42.0, gap(car.s, last.s) + 8.0) if gap(car.s, last.s) < 200.0 else 42.0
	var x := fposmod(car.s + ahead, track.length); var root := Node3D.new(); add_child(root); root.position = track.beside(x, car.lane) + Vector3.UP * 2.0
	var c: Color = TINT.get(kind, TINT.tool); var glass := StandardMaterial3D.new(); glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.albedo_color = Color(c.lerp(Color.WHITE, 0.25), 0.38); glass.roughness = 0.05; glass.metallic_specular = 0.9; glass.rim_enabled = true; glass.rim = 1.0; glass.rim_tint = 0.2; glass.emission_enabled = true; glass.emission = c; glass.emission_energy_multiplier = 0.25
	var edge := StandardMaterial3D.new(); edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; edge.albedo_color = c.lerp(Color.WHITE, 0.55)
	var core := StandardMaterial3D.new(); core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; core.albedo_color = c
	var tilted := Node3D.new(); tilted.rotation = Vector3(0.5, 0, 0.6); root.add_child(tilted)
	track.put(track.box(Vector3.ONE * 1.9), glass, Vector3.ZERO, tilted); track.put(track.box(Vector3.ONE * 0.75), core, Vector3.ZERO, tilted)
	for a in [-0.95, 0.95]: for b in [-0.95, 0.95]: # Bright edges make the glass readable from far away.
		track.put(track.box(Vector3(1.98, 0.08, 0.08)), edge, Vector3(0, a, b), tilted); track.put(track.box(Vector3(0.08, 1.98, 0.08)), edge, Vector3(a, 0, b), tilted); track.put(track.box(Vector3(0.08, 0.08, 1.98)), edge, Vector3(a, b, 0), tilted)
	pop(root, 0.0); items.append({"kind": kind, "node": root, "car": car, "s": x, "n": 1, "words": {}, "color": c}); count(items[-1], text)

func unmet(car: Node3D) -> bool: return items.any(func(one): return one.car == car) or cups.any(func(one): return one.car == car)

func sweep() -> void:
	for one in items: one.node.queue_free()
	items.clear()

func clear() -> void:
	sweep()
	for h in heads: h.root.queue_free()
	heads.clear()

# Coming back from a replay, the headline is carried along again for a while.
func again() -> void:
	sweep()
	if not heads.is_empty(): heads[-1].s = -1.0; heads[-1].age = 0.01

func gap(from: float, to: float) -> float: return fposmod(to - from, track.length)

# A commit is a gold cup that stays beside the road. More changed lines make it larger.
# The car that got it drives there and is cheered once. Then its `car` is null. Parked cars see it from where they stand.
func cup(lines: float, car: Node3D) -> void:
	var size := 1.5 if lines < 40.0 else 2.1 if lines < 200.0 else 2.9; var x: float = car.s + (62.0 if not car.parked else -14.0)
	# The next free place, kept away from other parts of the road. A full circuit has none, so the search ends after one lap.
	for i in int(track.length / 4.0):
		if not cups.any(func(o): return minf(gap(x, o.s), gap(o.s, x)) < 8.0) and (car.parked or track.other(int(fposmod(x, track.length))) >= 21.0): break
		x += 4.0
	x = fposmod(x, track.length); var root := Node3D.new(); add_child(root); root.position = track.beside(x, -11.0)
	var gold := StandardMaterial3D.new(); gold.albedo_color = Color(1.0, 0.76, 0.22); gold.metallic = 0.55; gold.roughness = 0.3; gold.emission_enabled = true; gold.emission = Color(0.5, 0.32, 0.05)
	track.put(track.box(Vector3(1.6, 3.9, 1.6)), track.paint(Color(0.35, 0.24, 0.20)), Vector3(0, -1.05, 0), root); track.put(track.tube(0.55, 0.18, 0.9), gold, Vector3(0, 1.3, 0), root); track.put(track.tube(0.3, 0.95, 1.5), gold, Vector3(0, 2.4, 0), root)
	var ring := TorusMesh.new(); ring.inner_radius = 0.38; ring.outer_radius = 0.55
	for side in [-0.95, 0.95]: track.put(ring, gold, Vector3(side, 2.5, 0), root).rotation.x = PI / 2
	root.basis = Basis.looking_at(track.ahead(x) * Vector3(1, 0, 1), Vector3.UP); pop(root, 0.0, size); burst(root.position + Vector3.UP * 4.0 * size, Color(0.2, 1.0, 0.55), Color(1.0, 0.8, 0.25), 110, 15.0); cups.append({"s": x, "node": root, "size": size, "car": null if car.parked else car})
	if cups.size() > 40: cups.pop_front().node.queue_free()

func step(d: float, clock: float, star: Node3D, working: bool, eye: Vector3, gaze: Vector3) -> void:
	for one in items:
		one.node.rotation.y += d * 2.4; one.node.position.y += cos(clock * 3.0 + one.s) * d * 0.5
		var to_go := gap(one.car.s, one.s)
		if to_go < 2.5 or to_go > track.length - 40.0: # Smashed.
			one.done = true; shatter(one.node.position, one.color, 26 + 8 * one.n, one.car.basis.z * one.car.speed); one.node.queue_free(); say(one)
			if one.kind == "failed": one.car.wobble = 1.0
			elif one.kind != "thought": one.car.boost = minf(one.car.boost + 0.7, 1.0)
		elif one.car.parked: one.done = true; vanish(one.node)
	items = items.filter(func(one): return not one.has("done"))
	for one in cups:
		if one.car != null and one.car.parked: one.car = null
		if one.car == null or gap(one.s, one.car.s) > 8.0: continue
		burst(one.node.position + Vector3.UP * 3.0 * one.size, GOLD, Color(0.2, 1.0, 0.55), 90, 13.0); burst(one.car.position + Vector3.UP * 2.0 + one.car.basis.z * 7.0, GOLD, Color(1.0, 0.45, 0.80), 60, 9.0)
		if Activity.events: tell(one.car, "commit", GOLD)
		one.car = null
	for i in heads.size():
		var h := heads[i]; var now := i == heads.size() - 1; var root: Node3D = h.root; var fresh: bool = h.age == 0.0; h.age += d
		if now and star.parked: h.s = -1.0; h.age = maxf(h.age, 0.01) # With nothing running, it floats over the lawn by the pits.
		elif h.s < 0.0 and ((h.age > READ and working) or not now): h.s = fposmod(star.s + 34.0, track.length)
		if now and not star.parked and h.get("lawn", false): h.age = 0.01; h.s = -1.0 # Work starts again: carry it along for a while.
		h.lawn = now and star.parked; h.wide = lerpf(h.wide, 1.0 if h.lawn else 0.0, 1.0 - exp(-d * 2.0))
		var where: Vector3; var face: Vector3
		if h.lawn: where = Vector3(0, 11.0, 14); face = eye - where
		elif h.s < 0.0: where = eye + gaze * 30.0; where.y = star.position.y + 7.2; face = eye - where
		else: where = track.at(h.s) + Vector3.UP * 9.0; face = -track.ahead(h.s)
		root.position = where if fresh else root.position.lerp(where, 1.0 - exp(-d * (12.0 if h.s < 0.0 and not h.lawn else 2.5)))
		face.y = 0.0; var turn := Basis.looking_at(-face.normalized(), Vector3.UP); if not fresh: turn = root.basis.orthonormalized().slerp(turn, 1.0 - exp(-d * (12.0 if h.s < 0.0 else 4.0)))
		# Older ones step back while a newer one is being read ahead of them. From behind, letters would read backwards.
		var free: bool = now or not (held() and gap(star.s, h.s) < 110.0)
		if h.s >= 0.0 and (eye - root.position).dot(root.basis.z) < 0.0: free = false
		h.show = lerpf(h.show, 1.0 if free else 0.0, 1.0 - exp(-d * 5.0))
		root.visible = h.show > 0.02; root.basis = turn.orthonormalized().scaled(Vector3.ONE * maxf(h.show, 0.02) * lerpf(1.0, 1.6, h.wide)); h.parts.visible = h.s < 0.0
		if h.over != (h.s < 0.0):
			h.over = h.s < 0.0
			for n in root.find_children("*", "MeshInstance3D", true, false): n.set_instance_shader_parameter("shown", 1.0 if h.over else 0.0)
