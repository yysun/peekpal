# The circuit and the park around it, all drawn in code. Distance runs clockwise from the start of the near straight; right is always the outside.
extends Node3D
# x, height, z. A straight past the pits, a hairpin, a climb to a bridge, a curl down and under that bridge, then the long way home.
const POINTS := [Vector3(-60, 0, 44), Vector3(0, 0, 46), Vector3(60, 0, 44), Vector3(92, 0, 26), Vector3(90, 1, -8), Vector3(62, 2, -16), Vector3(47, 3, -31), Vector3(64, 4, -46), Vector3(94, 5, -52), Vector3(106, 6, -74), Vector3(82, 7.5, -92), Vector3(44, 9, -84),
	Vector3(14, 9.5, -62), Vector3(-14, 9, -37), Vector3(-44, 6, -28), Vector3(-72, 3.5, -40), Vector3(-78, 1.5, -64), Vector3(-56, 0, -82), Vector3(-26, 0, -72), Vector3(2, 0, -50), Vector3(23, 0, -34), Vector3(20, 0, -15), Vector3(-2, 0, -10), Vector3(-42, 0, -5), Vector3(-84, 0, -12), Vector3(-104, 0, 12), Vector3(-90, 0, 37)]
const HALF := 5.5
var way := PackedVector3Array() # One point per unit.
var length := 0.0

func at(s: float) -> Vector3:
	s = fposmod(s, length); var i := int(s); return way[i % way.size()].lerp(way[(i + 1) % way.size()], s - i)

func ahead(s: float) -> Vector3: return (at(s + 1.5) - at(s - 1.5)).normalized()

func beside(s: float, out: float) -> Vector3: return at(s) + ahead(s).cross(Vector3.UP).normalized() * out

func paint(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; return m

func put(mesh: Mesh, m: Material, where: Vector3, to: Node = self) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.position = where; to.add_child(n); return n

func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new(); b.size = size; return b

func tube(low: float, top: float, tall: float, sides := 16) -> CylinderMesh:
	var c := CylinderMesh.new(); c.bottom_radius = low; c.top_radius = top; c.height = tall; c.radial_segments = sides; c.rings = 1; return c

# A flat band beside the way, from one offset to another. `picks` says which units of the way it covers.
func band(a: float, b: float, high: float, m: Material, picks := func(_i): return true) -> void:
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); t.set_normal(Vector3.UP); var up := Vector3.UP * high
	for i in way.size():
		if not picks.call(i): continue
		var p := [beside(i, a) + up, beside(i, b) + up, beside(i + 1, b) + up, beside(i + 1, a) + up]
		for k in [0, 2, 1, 0, 3, 2]: t.set_normal(Vector3.UP); t.add_vertex(p[k])
	m.cull_mode = BaseMaterial3D.CULL_DISABLED; put(t.commit(), m, Vector3.ZERO)

func _init() -> void:
	var fine := PackedVector3Array(); var n := POINTS.size()
	for i in n:
		for k in 60:
			var p: Vector3 = POINTS[i].cubic_interpolate(POINTS[(i + 1) % n], POINTS[(i - 1 + n) % n], POINTS[(i + 2) % n], k / 60.0); p.y = maxf(p.y, 0.0); fine.append(p)
	var total := 0.0
	for i in fine.size(): total += fine[i].distance_to(fine[(i + 1) % fine.size()])
	var count := int(total); var gap := total / count; var due := 0.0; var gone := 0.0
	for i in fine.size():
		var a := fine[i]; var b := fine[(i + 1) % fine.size()]; var d := a.distance_to(b)
		while due < gone + d and way.size() < count: way.append(a.lerp(b, (due - gone) / d)); due += gap
		gone += d
	length = float(way.size())
	seed(7); ground(); hills(); park()

func ground() -> void:
	put(tube(400, 400, 1.0, 64), paint(Color(0.36, 0.62, 0.30)), Vector3(0, -0.55, 0))
	band(-HALF, HALF, 0.02, paint(Color(0.25, 0.26, 0.31)))
	for side in [-1.0, 1.0]:
		band(side * HALF, side * (HALF + 0.9), 0.05, paint(Color(0.92, 0.90, 0.86)), func(i): return i / 3 % 2 == 0)
		band(side * HALF, side * (HALF + 0.9), 0.05, paint(Color(0.86, 0.24, 0.20)), func(i): return i / 3 % 2 == 1)
	band(-0.13, 0.13, 0.05, paint(Color(0.80, 0.80, 0.78)), func(i): return i % 8 < 4)
	band(HALF + 0.9, HALF + 7.0, 0.03, paint(Color(0.42, 0.43, 0.49)), func(i): return i > 18 and i < 72) # The pits.
	for i in 14: for k in 2: # The chequered line.
		put(box(Vector3(0.8, 0.04, 0.8)), paint(Color.WHITE if (i + k) % 2 == 0 else Color(0.08, 0.08, 0.1)), beside(80.0 + k * 0.8, -HALF + 0.4 + i * 0.82) + Vector3.UP * 0.05)

func flat_gap(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()

# How near another stretch of the way comes to this one.
func other(i: int) -> float:
	var least := 1e9; var n := way.size()
	for j in n:
		var along := absi(i - j)
		if mini(along, n - along) > 45: least = minf(least, flat_gap(way[i], way[j]))
	return least

# The next place from here with room beside it, without standing on another stretch.
func roomy(s: float) -> float:
	while other(int(fposmod(s, length))) < 21.0: s += 4.0
	return fposmod(s, length)

func wall(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for p in [a, b, c, a, c, d]: t.add_vertex(p)

# Raised road lies on a grassy bank. Where the way passes under itself, it is a bridge.
func hills() -> void:
	var n := way.size(); var open := PackedByteArray(); open.resize(n); var bank := SurfaceTool.new(); var stone := SurfaceTool.new(); var edge := HALF + 0.9
	for t in [bank, stone]: t.begin(Mesh.PRIMITIVE_TRIANGLES); t.set_smooth_group(-1)
	for i in n: open[i] = 1 if way[i].y > 5.0 and other(i) < 17.0 else 0
	for i in n:
		var j := (i + 1) % n; var ya := way[i].y; var yb := way[j].y
		if ya < 0.05 and yb < 0.05: continue
		for side in [-1.0, 1.0]:
			var a := beside(i, side * edge); var b := beside(j, side * edge); var up := Vector3.UP
			if open[i]: wall(stone, a + up * 0.05, b + up * 0.05, b - up * 0.9, a - up * 0.9)
			else:
				var la := beside(i, side * (edge + ya * 1.1)); var lb := beside(j, side * (edge + yb * 1.1)); la.y = -0.1; lb.y = -0.1; wall(bank, a, b, lb, la)
			if ya > 1.0: # A low wall keeps the karts on the road.
				var ia := beside(i, side * (edge - 0.35)); var ib := beside(j, side * (edge - 0.35))
				wall(stone, a, b, b + up * 0.8, a + up * 0.8); wall(stone, ia, ib, ib + up * 0.8, ia + up * 0.8); wall(stone, a + up * 0.8, b + up * 0.8, ib + up * 0.8, ia + up * 0.8)
		if open[i]: wall(stone, beside(i, -edge) - Vector3.UP * 0.9, beside(i, edge) - Vector3.UP * 0.9, beside(j, edge) - Vector3.UP * 0.9, beside(j, -edge) - Vector3.UP * 0.9)
		if open[i] != open[j]: # The end of the bank, below the bridge.
			var l := beside(j, -edge); var r := beside(j, edge); var ll := beside(j, -edge - yb * 1.1); var rr := beside(j, edge + yb * 1.1); ll.y = -0.1; rr.y = -0.1; wall(stone, l, r, rr, ll)
	for k in [[bank, Color(0.33, 0.57, 0.27)], [stone, Color(0.78, 0.72, 0.64)]]:
		k[0].generate_normals(); var m := paint(k[1]); m.cull_mode = BaseMaterial3D.CULL_DISABLED; put(k[0].commit(), m, Vector3.ZERO)

func tree(where: Vector3, size: float) -> void:
	put(tube(0.35, 0.28, 2.0, 8), paint(Color(0.45, 0.30, 0.20)), where + Vector3.UP * size).scale = Vector3.ONE * size
	var c := Color.from_hsv(randf_range(0.27, 0.40), 0.55, randf_range(0.42, 0.62))
	if randf() < 0.5:
		for i in 3: put(tube(1.9 - i * 0.45, 0.15, 2.2, 10), paint(c), where + Vector3.UP * size * (2.7 + i * 1.25)).scale = Vector3.ONE * size
	else:
		var ball := SphereMesh.new(); ball.radius = 1.9; ball.height = 3.4; ball.radial_segments = 14; ball.rings = 7; put(ball, paint(c), where + Vector3.UP * size * 3.4).scale = Vector3.ONE * size

func house(where: Vector3) -> void:
	var root := Node3D.new(); add_child(root); root.position = where; root.rotation.y = atan2(-where.x, -25.0 - where.z) # Its door looks at the track.
	var wide := randf_range(6, 9); var tall := randf_range(5, 13); var wall := Color.from_hsv([0.02, 0.08, 0.13, 0.50, 0.58, 0.93].pick_random(), 0.35, 0.88)
	put(box(Vector3(wide, tall, 6)), paint(wall), Vector3(0, tall / 2, 0), root)
	var roof := PrismMesh.new(); roof.size = Vector3(wide + 1, 2.6, 7); put(roof, paint(wall.darkened(0.45)), Vector3(0, tall + 1.3, 0), root)
	put(box(Vector3(1.5, 2.4, 0.2)), paint(wall.darkened(0.6)), Vector3(0, 1.2, 3.05), root)
	var glass := paint(Color(1.0, 0.88, 0.55), 0.3); glass.emission_enabled = true; glass.emission = Color(1.0, 0.72, 0.32); glass.emission_energy_multiplier = 0.5
	for row in int((tall - 2.5) / 2.6): for k in 3: put(box(Vector3(1.1, 1.3, 0.2)), glass, Vector3((k - 1) * wide * 0.3, 4.0 + row * 2.6, 3.05), root)

func park() -> void:
	put(tube(9, 9, 0.1, 40), paint(Color(0.28, 0.60, 0.78), 0.1), Vector3(60, 0.0, 14)).scale = Vector3(1.0, 1, 0.75)
	var taken: Array = [Vector3(60, 0, 14)]
	var free := func(p: Vector3, room: float) -> bool:
		for q in way: if flat_gap(q, p) < HALF + room + q.y * 1.1: return false
		return taken.all(func(q): return q.distance_to(p) > room + 3.0)
	for i in 1500:
		var a := randf() * TAU; var r := sqrt(randf()) * 185.0; var p := Vector3(cos(a) * r, 0, sin(a) * r * 0.85 - 25.0)
		# The pits stay open, and so does the lawn where the headline floats.
		if (p.z > 46 and p.z < 80 and absf(p.x) < 60) or (absf(p.x) < 34 and p.z > -2 and p.z < 42): continue
		var home := i < 260
		if free.call(p, 7.0 if home else 3.5):
			taken.append(p)
			if home: house(p)
			else: tree(p, randf_range(0.8, 1.5))
