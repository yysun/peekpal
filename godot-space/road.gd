# One journey: the stars met, the headlines passed and the planets left behind. Live has one, and each replay gets its own.
# The newest headline keeps its distance ahead of the ship. When the next one comes it is let go, passed, and stays behind.
extends Node3D
const HOLD := 64.0
const SIDE := Vector2(-17.0, 11.5)
const LOW := Vector2(-40.0, -9.0) # Stories there was no time to read pass here, clear of the headline and the ship.
const AHEAD := 175.0 # Where an event appears.
const CHUNK := 160.0
const KEPT := 1500 # Older stars become part of the trail.
var kit: RefCounted
var bin: Node3D
var start := 0.0
var s := 0.0
var wake_to := 0.0
var heads: Array = []
var stars: Array = [] # Still ahead or just passed, oldest first.
var behind: Array = []
var litter: Array = []
var since: Array = [] # Colours of the events since the last story.
var jobs: Array[Callable] = [] # Building text takes a moment, so it is spread over frames.
var app := Color(1.0, 0.47, 0.17)
var clock := 0.0
var struck := false # A failure was just passed.

func begin(from: float) -> void:
	if bin != null: bin.queue_free()
	bin = Node3D.new(); add_child(bin); start = from; s = from; wake_to = from
	for list in [heads, stars, behind, litter, since, jobs]: list.clear()

func unmet() -> bool: return not stars.is_empty() and stars[-1].s > s

func gleam(to: Node, c: Color, born: float, size: float) -> MeshInstance3D:
	var n: MeshInstance3D = kit.put(kit.flat, kit.star, to); n.extra_cull_margin = 60.0
	n.set_instance_shader_parameter("tint", kit.rgb(c)); n.set_instance_shader_parameter("born", born); n.set_instance_shader_parameter("size", size); return n

func star(text: String, kind: String, x := -1.0) -> void:
	var past := x >= 0.0; var c: Color = kit.TINT.get(kind, kit.TINT.tool)
	# Only a failure gets a large star and its name. The rest are small, wordless and further from the way, as the top line names what is running.
	var small := kind != "failed"
	if not past and small and not stars.is_empty():
		var last: Dictionary = stars[-1] # The same kind again only makes its star a little bigger.
		if last.kind == kind and last.s > s + 20.0:
			last.n += 1; last.node.set_instance_shader_parameter("size", minf(0.45 + 0.07 * last.n, 0.9)); return
	if not past: x = maxf(s + AHEAD, stars[-1].s + 9.0 if not stars.is_empty() else 0.0)
	var by := Vector2((randf_range(13.0, 27.0) if small else randf_range(5.5, 15.0)) * (-1.0 if randf() < 0.5 else 1.0), randf_range(-6.0, 3.0))
	var n := gleam(bin, c, -50.0 if past else clock, 0.45 if small else randf_range(0.75, 1.15) * (1.5 if kind == "failed" else 1.0)); n.position = kit.beside(x, by)
	since.append(c); var k := {"s": x, "node": n, "word": null, "n": 1, "color": c, "kind": kind, "show": 1.0}
	if past: behind.append(k); return
	stars.append(k)
	if not small: label(k, text, clock)

func label(k: Dictionary, text: String, born: float) -> void:
	var mesh: TextMesh = kit.solid(text, 1.25, 0.22, kit.thin, true); var box := mesh.get_aabb(); var c: Color = k.color
	var m: ShaderMaterial = kit.shade("letters", {"span": Vector2(box.position.x, box.end.x), "depth": 0.22, "write": born + 0.2, "dur": 0.4, "face": kit.rgb(c.lerp(Color.WHITE, 0.72)), "tint": kit.rgb(c)})
	k.word = Node3D.new(); bin.add_child(k.word); k.word.position = k.node.position; k.half = Vector2(box.size.x * 0.5 + 1.0, box.size.y * 0.7); k.middle = 1.5 + box.size.x * 0.5
	kit.put(mesh, m, k.word).position = Vector3(1.5, 0, 0) - Vector3(box.position.x, box.get_center().y, 0)

func headline() -> Dictionary: return heads[-1] if not heads.is_empty() else {}

# A story. The same headline again is the same milestone with newer details.
func story(md: String) -> bool:
	var now := headline()
	if not now.is_empty() and now.held and now.md == md: return false
	var p: Dictionary = kit.parse(md)
	if not now.is_empty() and now.held and now.story.head == p.head:
		now.md = md; now.story = p; details(now, clock + 0.6); return true
	for h in heads: if h.held: h.held = false
	milestone(p, md, s + 250.0, true); return true

# A story there was no time to read is still put beside the way.
func aside(md: String, x: float) -> void: milestone(kit.parse(md), md, x, false)

func milestone(p: Dictionary, md: String, x: float, held: bool) -> void:
	var tint: Color = kit.PALETTE[absi(hash(p.head)) % 4]; var tall := 8.6; var lines: PackedStringArray
	for size in [8.6, 7.2, 6.0]: # Long headlines get smaller letters before they get cut.
		tall = size; lines = kit.wrap(p.head, kit.font, tall, 62.0, 4)
		if lines.size() <= 2 or (tall < 7.5 and lines.size() <= 3): break
	var root := Node3D.new(); bin.add_child(root); root.position = kit.beside(x, SIDE if held or x < s else LOW); root.basis = kit.along(x)
	var write := clock + 2.6 if held else -100.0
	var h := {"root": root, "s": x, "hold": 250.0, "held": held, "spot": root.position, "md": md, "story": p, "tint": tint, "write": write, "half": Vector2(30, 9), "size": Vector2(60, 18), "details": null, "place": 0.0, "show": 1.0, "colors": since.slice(-9)}
	since.clear(); heads.append(h)
	jobs.append(func():
		var mesh: TextMesh = kit.solid("\n".join(lines), tall, tall * 0.3, kit.font); var box := mesh.get_aabb(); var mid := box.get_center(); var span := Vector2(box.position.x, box.end.x)
		h.size = Vector2(box.size.x, box.size.y); h.half = h.size * 0.5 + Vector2(1.5, 1.5); h.mid = mid
		kit.put(mesh, kit.shade("letters", {"span": span, "depth": tall * 0.3, "write": write, "tint": kit.rgb(tint), "sweep": 1.0 if held else 0.0}), root).position = -mid
		if held: for half in 2: jobs.push_front(func():
			var g: ShaderMaterial = kit.shade("gather", {"born": clock, "write": write, "span": span, "tint": kit.rgb(tint), "wide": box.size.x * 0.62}); var spots: PackedVector3Array = kit.scatter(mesh, 13000)
			if spots.is_empty(): return
			var cloud: MeshInstance3D = kit.put(kit.points(spots), g, root, true); cloud.position = -mid
			cloud.create_tween().tween_callback(cloud.queue_free).set_delay(9.0)))
	jobs.append(func(): constellation(h, write + 1.2))
	details(h, write + 1.5)

# The context goes under the headline. Each part of the story is a small star beside it, with its name.
func details(h: Dictionary, write: float) -> void:
	jobs.append(func():
		if h.details != null: h.details.queue_free()
		var g := Node3D.new(); h.root.add_child(g); h.details = g; g.visible = h.held)
	var say := func(text: String, corner: Callable, tall: float, wide: float, most: int, c: Color, late: float):
		if text == "": return
		jobs.append(func():
			var lines: PackedStringArray = kit.wrap(text, kit.thin, tall, wide, most); var m: TextMesh = kit.solid("\n".join(lines), tall, tall * 0.08, kit.thin); var b := m.get_aabb(); var at: Vector2 = corner.call(b.size.y)
			# Kept just below the brightness that glows, as a glow blurs small letters.
			kit.put(m, kit.shade("letters", {"span": Vector2(b.position.x, b.end.x), "depth": tall * 0.08, "write": write + late, "dur": 0.8, "face": kit.rgb(c) * 0.76, "tint": kit.rgb(h.tint * 0.6)}), h.details).position = Vector3(at.x - b.position.x, at.y - b.end.y, 0))
	say.call(h.story.ctx, func(_t): return Vector2(-h.size.x * 0.5, -h.size.y * 0.5 - 1.8), 2.3, 58.0, 2, Color(0.80, 0.86, 1.0), 0.0)
	var count := mini(h.story.streams.size(), 6)
	for i in count:
		var c: Color = kit.PALETTE[i % kit.PALETTE.size()]; var late := 0.3 + i * 0.35
		var spot := func() -> Vector2: return Vector2(h.size.x * 0.5 + 15.0 + 3.0 * sin(i * 2.4), (count * 0.5 - 0.5 - i) * 6.0)
		jobs.append(func(): var p: Vector2 = spot.call(); gleam(h.details, c, write + late, 0.6).position = Vector3(p.x, p.y, 0))
		say.call(h.story.streams[i].name, func(t): return spot.call() + Vector2(2.2, t * 0.5), 2.1, 30.0, 1, c.lerp(Color.WHITE, 0.45), late)

# The stars met on the way to a story, joined up around it.
func constellation(h: Dictionary, born: float) -> void:
	var c: Array = h.colors.duplicate(); var p: Array[Vector3] = []
	while c.size() < 5: c.append(h.tint)
	for i in c.size():
		var a := PI * 1.08 - TAU * 0.94 * i / c.size(); var r: Vector2 = h.size * 0.5 + Vector2(6.0, 5.5)
		p.append(Vector3(cos(a) * r.x * randf_range(0.94, 1.12), sin(a) * r.y * randf_range(1.0, 1.3) - 1.0, randf_range(-7.0, -1.0)))
		gleam(h.root, c[i], born + 0.16 * i, randf_range(0.9, 1.6)).position = p[i]
	var im := ImmediateMesh.new(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in p.size() - 1: kit.strip(im, p[i], p[i + 1], c[i], c[i + 1], float(i) / p.size(), float(i + 1) / p.size())
	im.surface_end(); var n: MeshInstance3D = kit.put(im, kit.thread, h.root); n.set_instance_shader_parameter("from", born)

# A commit. Bigger ones make bigger planets.
func planet(x: float, lines: float, past := false) -> void:
	var born := -50.0 if past else clock; var r := clampf(3.4 + log(1.0 + lines) * 0.45, 3.4, 7.5); var root := Node3D.new(); bin.add_child(root); root.position = kit.beside(x, Vector2(randf_range(17.0, 23.0), randf_range(-19.0, -15.0)))
	var ball := SphereMesh.new(); ball.radius = r; ball.height = r * 2.0; ball.radial_segments = 96; ball.rings = 48
	var globe: MeshInstance3D = kit.put(ball, kit.shade("planet", {"born": born + 1.0, "seed": randf() * 50.0}), root)
	var flat := QuadMesh.new(); flat.size = Vector2.ONE * r * 4.6; kit.put(flat, kit.shade("ring", {"born": born, "kind": 1.0}), root).rotation = Vector3(-1.25, 0.25, 0)
	if past: return
	wave(root.position, Color(0.3, 1.0, 0.6), r * 20.0, Basis.from_euler(Vector3(-1.35, 0.2, 0)), 1.0)
	var v := PackedVector3Array()
	for i in 7000: v.append(Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized() * r)
	var cloud: MeshInstance3D = kit.put(kit.points(v), kit.shade("gather", {"born": clock - 1.0, "write": clock + 1.0, "dur": 0.4, "span": Vector2(-r, r), "tint": Vector3(0.15, 1.0, 0.6), "wide": r * 4.0}), root, true)
	cloud.create_tween().tween_callback(cloud.queue_free).set_delay(6.0); globe.scale = Vector3.ONE * 0.01
	globe.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(globe, "scale", Vector3.ONE, 1.3).set_delay(0.7)

func wave(where: Vector3, c: Color, size: float, facing: Basis, late := 0.0) -> void:
	var q := QuadMesh.new(); q.size = Vector2.ONE * size
	var w: MeshInstance3D = kit.put(q, kit.shade("ring", {"born": clock + late, "tint": kit.rgb(c)}), bin); w.position = where; w.basis = facing
	w.create_tween().tween_callback(w.queue_free).set_delay(5.0 + late)

# What happened before the point a replay was moved to, laid out behind the ship.
func lay(events: Array) -> void:
	var x := s - 60.0; var told := false; start = 20.0; wake_to = 20.0
	for i in range(events.size() - 1, -1, -1):
		var e: Array = events[i]
		if x < 120.0: break
		if e[1] == "story.updated":
			if told: x -= 90.0; aside(e[2].markdown, x); x -= 90.0
			told = true # The newest one is being shown already.
		elif e[1] in ["tool.finished", "turn.finished"]:
			star("", "failed" if e[2].get("ok") == false else e[2].get("kind", e[2].app), x); x -= 9.0
	heads.sort_custom(func(a, b): return a.s < b.s); since.clear()

# Glitter and the engines' light, baked into the scene once the ship is well past.
func wake() -> void:
	for n in 5: # A few at a time, as a replay can bring a long past with it.
		if wake_to + CHUNK >= s - 200.0: break
		var v := PackedVector3Array(); var c := PackedColorArray(); var im := ImmediateMesh.new(); im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 560:
			var r := absf(randfn(0, 1)) * 3.2 + 0.3; var a := randf() * TAU; v.append(kit.beside(wake_to + randf() * CHUNK, Vector2(cos(a), sin(a)) * r))
			var k: Color = app if randf() < 0.6 else kit.PALETTE.pick_random(); k.a = randf_range(0.15, 0.9); c.append(k)
		while behind.size() > KEPT:
			var old: Dictionary = behind.pop_front(); v.append(old.node.position); c.append(Color(old.color, 1.0)); old.node.queue_free()
		var glow := Color(app, 0.32); var step := CHUNK / 16.0
		for i in 16: kit.strip(im, kit.at(wake_to + i * step), kit.at(wake_to + (i + 1) * step), glow, glow)
		im.surface_end(); kit.put(kit.points(v, c), kit.glitter, bin); kit.put(im, kit.trail, bin); wake_to += CHUNK
		if wake_to < s - 600.0: continue
		for i in randi_range(4, 8):
			var m: MeshInstance3D = kit.put(kit.rocks.pick_random(), kit.rock, bin); var a := randf() * TAU; var r := randf_range(16.0, 75.0); var x := s + 330.0 + randf() * CHUNK
			m.position = kit.beside(x, Vector2(cos(a) * r, (sin(a) if r > 55.0 else -absf(sin(a))) * r * 0.7 - 6.0)); m.scale = Vector3.ONE * randf_range(0.5, 1.0) * r * 0.055; m.rotation = Vector3(randf(), randf(), randf()) * TAU
			litter.append({"s": x, "node": m, "spin": Vector3(randf() - 0.5, randf() - 0.5, 0) * 0.4})
	while not litter.is_empty() and litter[0].s < s - 700.0: litter.pop_front().node.queue_free()

func step(d: float, now: float, eye: Camera3D) -> void:
	clock = now; struck = false
	if not jobs.is_empty(): jobs.pop_front().call()
	for h in heads:
		if h.held: h.hold = lerpf(h.hold, HOLD, 1.0 - exp(-d * 0.55)); h.s = s + h.hold; h.spot = kit.at(s) + eye.heading * Vector3(SIDE.x, SIDE.y, -h.hold); h.root.position = h.spot # Straight ahead, so a bend in the way does not carry it out of sight.
		var far: float = h.root.position.distance_to(eye.position); face(h.root, eye, d, 1.0 if h.held else 1.7, maxf(1.0, far / 230.0))
		if h.details != null: h.details.visible = far < 400.0 if h.held else far < 210.0 and h.s < s - 60.0
	for r in litter: r.node.rotation += r.spin * d
	for k in stars:
		var far: float = k.node.position.distance_to(eye.position); if k.word != null: k.word.visible = far < 150.0 and far > 7.0
		if k.word != null and k.word.visible: face(k.word, eye, d, 9.0, clampf(far / 60.0, 1.0, 1.7))
		if s > k.s and not k.has("met"):
			k.met = true; k.node.set_instance_shader_parameter("met", clock); struck = struck or k.kind == "failed"
	while not stars.is_empty() and stars[0].s < s - 170.0:
		var k: Dictionary = stars.pop_front(); if k.word != null: k.word.queue_free(); k.word = null
		behind.append(k)
	untangle(eye, d); wake()

# Turn text towards the viewer, and from far out keep it large enough to read.
func face(n: Node3D, eye: Camera3D, d: float, quick: float, size: float) -> void:
	var to := eye.position - n.position; var up := eye.basis.y if to.length() > 700.0 or absf(to.normalized().y) > 0.95 else Vector3.UP
	n.basis = n.basis.orthonormalized().slerp(Basis.looking_at(-to, up), 1.0 - exp(-d * quick)).orthonormalized().scaled(Vector3.ONE * size)

# Text further away makes room for text in front of it: a headline moves up or down, then steps back. A star's word just steps back.
func untangle(eye: Camera3D, d: float) -> void:
	var taken: Array[Rect2] = []; var order: Array = []; var k := eye.get_viewport().get_visible_rect().size.y * 0.5 / tan(deg_to_rad(eye.fov) * 0.5)
	for i in range(heads.size() - 1, -1, -1): order.append([heads[i], true]) # The newest come first.
	var near := stars.filter(func(w): return w.word != null and w.word.visible); near.sort_custom(func(a, b): return absf(a.s - s) < absf(b.s - s))
	for w in near: order.append([w, false])
	var now := headline() # Words also step back from the story's parts and context.
	if not now.is_empty() and now.held and now.hold < 120.0 and now.details != null:
		for part in now.details.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = part.mesh.get_aabb(); var mid: Vector3 = part.to_global(b.get_center()); if eye.is_position_behind(mid): continue
			var half := Vector2(b.size.x, b.size.y) * 0.5 * k / maxf(mid.distance_to(eye.position), 1.0); taken.append(Rect2(eye.unproject_position(mid) - half, half * 2.0))
	var reach := maxf(1100.0, eye.view.z * 6.0) # Close to the ship, older turns of the spiral keep quiet.
	for o in order:
		var t: Dictionary = o[0]; var big: bool = o[1]; var n: Node3D = t.root if big else t.word
		var centre: Vector3 = t.spot if big else n.position
		if big: n.visible = s - t.s < reach
		if not n.visible or eye.is_position_behind(centre): continue
		var size := n.basis.get_scale().x; var px: float = k * size / maxf(centre.distance_to(eye.position), 1.0); var half: Vector2 = t.half * px
		var spot := eye.unproject_position(centre + (Vector3.ZERO if big else n.basis.x * t.middle)); var free := false; var place := 0.0
		if big and not t.held:
			for y in [0.0] if t.s > s else ([t.place, 0.0, 1.0, -1.0, 2.0, -2.0] if not is_zero_approx(t.place) else [0.0, 1.0, -1.0, 2.0, -2.0]):
				if clear_of(taken, Rect2(spot - half - Vector2(0, y * half.y * 2.1), half * 2.0)): place = y; free = true; break
		else: free = t.get("held", false) or clear_of(taken, Rect2(spot - half, half * 2.0))
		if free: taken.append(Rect2(spot - half - Vector2(0, place * half.y * 2.1), half * 2.0))
		t.show = lerpf(t.show, 1.0 if free else 0.0, 1.0 - exp(-d * 6.0)); n.visible = n.visible and t.show > 0.03
		if big: t.place = place; t.shift = lerpf(t.get("shift", 0.0), place, 1.0 - exp(-d * 5.0))
		if big and not t.held: n.position = t.spot + eye.basis.y * t.shift * t.half.y * size * 2.1
		n.basis = n.basis.scaled(Vector3.ONE * maxf(t.show, 0.03))

func clear_of(taken: Array[Rect2], r: Rect2) -> bool:
	for t in taken: if t.intersects(r): return false
	return true
