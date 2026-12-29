# A small round Earth and the way around it. The land comes from the rough outlines in land.gd, so nothing has to be downloaded or imported.
# Everything that flies is placed on the way by how far along it is. The way is made up while flying, and events turn it.
extends Node3D
const R := 220.0
const WIDE := 360 # The height map has one point per degree.
const COLORS := {"green": Color(0.42, 0.70, 0.30), "jungle": Color(0.16, 0.52, 0.27), "sand": Color(0.93, 0.78, 0.48), "dry": Color(0.70, 0.72, 0.34), "cold": Color(0.45, 0.58, 0.42), "snow": Color(0.95, 0.97, 1.0), "rock": Color(0.56, 0.49, 0.44), "beach": Color(0.95, 0.86, 0.62)}
var cruise_height := 19.0 # Above sea level, before the route follows terrain.
var map := PackedFloat32Array() # 0 is sea and 1 is land, softened at the coast.
var way: Array[Dictionary] = [] # One point per unit, with all that is needed to go on from there.
var first := -60 # The position of the first one. What is far behind is forgotten.
var goals: Array = load("res://plane/land.gd").NAMES.map(func(n): return spot(n[2], n[1]))
var aim := Vector3.ZERO
var city := Vector3.ZERO
const NEAR := 4.6 # The most around a city, for a good lean into the circle.
const ORBIT := 28.0
var seen: Array[Vector3] = []
var veer := 0.0 # How far events still turn the way.
var stops: Array[Vector3] = [] # Where balloons are.
var rough := FastNoiseLite.new()
var clouds := Node3D.new()
var low_clouds := Node3D.new()
var cloud_opacity := 1.0
var puff_mesh := SphereMesh.new()
var names: Array[Decal] = []

static func spot(lat: float, lon: float) -> Vector3:
	var a := deg_to_rad(lat); var b := deg_to_rad(lon); return Vector3(cos(a) * sin(b), sin(a), cos(a) * cos(b))

func _ready() -> void:
	rough.seed = 7; rough.frequency = 0.045; rough.fractal_octaves = 3
	var pic := draw_map(); build_land(); build_sea(pic); begin(); plant(); build_clouds()

# --- The way. It has no end: it grows ahead of the planes, from one country to the next one picked at random. Positions along it are in scene units.

func begin() -> void:
	var dir: Vector3 = goals.pick_random(); var side := dir.cross(Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1))).normalized()
	way = [{"dir": dir, "head": side, "curve": 0.0, "far": R + cruise_height + 4.0, "climb": 0.0}]; aim = dir

# `clear` is how far along the way stays as it is, for the planes and clouds ahead.
func set_city(point: Vector3, distance: float, clear: float) -> void:
	if point == city: return
	city = point
	bend(0.0, clear)

# The speed on the way to a city: gentle while turning, fast once it is ahead. Around it a slower one, or the circle would keep the planes on their side.
func pace(want: float, s: float) -> float:
	if city == Vector3.ZERO: return want
	var dir := at(s).normalized()
	var distance := dir.angle_to(city) * (R + cruise_height)
	if distance < ORBIT + 25.0: return minf(want, NEAR)
	var facing := ahead(s).dot((city - dir * city.dot(dir)).normalized())
	return maxf(want, minf((distance - ORBIT - 10.0) * 0.2, lerpf(8.0, 28.0, smoothstep(0.75, 0.98, facing))))

func circling(s: float) -> bool: return city != Vector3.ZERO and absf(at(s).normalized().angle_to(city) * (R + cruise_height) - ORBIT) < 4.0

# Far away, steer towards the city. Near it, turn onto a clockwise tangent.
func home_curve(dir: Vector3, head: Vector3, right: Vector3) -> float:
	var distance := dir.angle_to(city) * (R + cruise_height)
	var bearing := atan2(city.dot(right), city.dot(head))
	var tangent := atan2(16.0, distance - ORBIT)
	var circle := smoothstep(ORBIT + 30.0, ORBIT + 5.0, distance) / ORBIT
	var most := lerpf(0.07, 0.03, smoothstep(50.0, 120.0, distance)) # A wide turn at speed.
	return clampf(angle_difference(tangent, bearing) * 0.12 + circle, -minf(most, 0.05), most)

# One unit further. The bend and the climb change slowly, as a sharp bend would throw the headline out of the picture.
func grow() -> void:
	var p: Dictionary = way[-1]; var dir: Vector3 = p.dir; var head: Vector3 = p.head; var right := head.cross(dir)
	var curve: float
	if city != Vector3.ZERO:
		curve = lerpf(p.curve, home_curve(dir, head, right), 0.25)
	else:
		if aim.dot(head) < 0.0 or aim.dot(dir) > 0.995: aim = pick(dir, head)
		var turn := clampf(veer * 0.15, -0.014, 0.014); veer -= turn
		curve = lerpf(p.curve, clampf(atan2(aim.dot(right), aim.dot(head)) * 0.03, -0.012, 0.012) + turn, 0.12)
	var low := 0.0
	for k in [[0, 0], [10, 0], [20, 0], [30, 0], [10, 10], [10, -10], [20, 10], [20, -10]]: low = maxf(low, height((dir * R + head * k[0] + right * k[1]).normalized()))
	var want := maxf(cruise_height + 3.0 * sin((first + way.size()) * 0.026), low + 13.0)
	for b in stops: want += 9.0 * smoothstep(50.0, 14.0, (dir * R + head * 12.0).distance_to(b.normalized() * R)) # Over a balloon from an earlier visit.
	var climb := lerpf(p.climb, clampf((R + want - p.far) * 0.08, -0.25, 0.3), 0.12); var a: float = 1.0 / p.far
	head = head * cos(curve) + right * sin(curve)
	way.append({"dir": (dir * cos(a) + head * sin(a)).normalized(), "head": (head * cos(a) - dir * sin(a)).normalized(), "curve": curve, "far": p.far + climb, "climb": climb})
	if way.size() > 700: way = way.slice(200); first += 200

# Another country, not too near and roughly ahead.
func pick(dir: Vector3, head: Vector3) -> Vector3:
	var good := goals.filter(func(g): return g.dot(dir) < 0.94 and g.dot(dir) > -0.2 and (g - dir * g.dot(dir)).normalized().dot(head) > 0.5 and not g in seen)
	if good.is_empty(): good = goals.filter(func(g): return g.dot(dir) < 0.94 and g.dot(head) > 0.0)
	var one: Vector3 = good.pick_random(); seen.append(one); if seen.size() > 12: seen.pop_front()
	return one

# Turns the way a little to the right, or to the left below zero. All before `from` stays, as planes and clouds are there. From the new heading it looks for another country.
func bend(by: float, from: float) -> void:
	veer = clampf(veer + by, -0.45, 0.45); aim = -way[-1].dir
	var keep := maxi(ceili(from) - first + 2, 2); if keep < way.size(): way.resize(keep); aim = -way[-1].head

func at(s: float) -> Vector3:
	var x := maxf(s - first, 0.0); var i := int(x)
	while i + 1 >= way.size(): grow(); x = maxf(s - first, 0.0); i = int(x)
	return (way[i].dir * way[i].far).lerp(way[i + 1].dir * way[i + 1].far, x - i)

func ahead(s: float) -> Vector3: return (at(s + 1.5) - at(s - 1.5)).normalized()

# Right of the route, away from the ground, and back.
func frame(s: float) -> Basis:
	var f := ahead(s); var up := at(s).normalized(); var right := f.cross(up).normalized(); return Basis(right, right.cross(f), -f)

func beside(s: float, x: float, y: float) -> Vector3: var b := frame(s); return at(s) + b.x * x + b.y * y

# --- The ground.

# Fills each outline row by row, then softens the picture, so that its coast becomes a slope.
func draw_map() -> Image:
	var pic := Image.create(WIDE * 4, WIDE * 2, false, Image.FORMAT_RF)
	for set in [[load("res://plane/land.gd").LAND, 1.0], [load("res://plane/land.gd").LAKES, 0.0]]:
		for shape in set[0]:
			for turn in ([0, -360] if shape.max() > 180 else [0]): fill(pic, shape, turn, set[1])
	pic.shrink_x2(); pic.shrink_x2(); map.resize(WIDE * WIDE / 2)
	for y in WIDE / 2: for x in WIDE: map[y * WIDE + x] = pic.get_pixel(x, y).r
	return pic

func fill(pic: Image, shape: Array, turn: int, value: float) -> void:
	var n := shape.size() / 2; var top := 90.0; var low := -90.0
	for i in n: top = minf(top, shape[i * 2 + 1]); low = maxf(low, shape[i * 2 + 1])
	for y in range(maxi(int((90.0 - low) * 4), 0), mini(int((90.0 - top) * 4) + 1, WIDE * 2)):
		var lat := 90.0 - (y + 0.5) / 4.0; var cuts := []
		for i in n:
			var j := (i + 1) % n; var a: float = shape[i * 2 + 1]; var b: float = shape[j * 2 + 1]
			if (a > lat) != (b > lat): cuts.append(lerpf(shape[i * 2], shape[j * 2], (lat - a) / (b - a)))
		cuts.sort()
		for i in range(0, cuts.size() - 1, 2):
			var from := int((cuts[i] + turn + 180.0) * 4); var to := int((cuts[i + 1] + turn + 180.0) * 4); from = maxi(from, 0); to = mini(to, WIDE * 4)
			if to > from: pic.fill_rect(Rect2i(from, y, to - from, 1), Color(value, 0, 0))

func shore(lat: float, lon: float) -> float:
	var x := fposmod(lon + 179.5, 360.0); var y := clampf(89.5 - lat, 0.0, 178.99); var i := int(x); var j := int(y); var k := (i + 1) % WIDE
	return lerpf(lerpf(map[j * WIDE + i], map[j * WIDE + k], x - i), lerpf(map[(j + 1) * WIDE + i], map[(j + 1) * WIDE + k], x - i), y - j)

func height(dir: Vector3) -> float:
	return terrain(dir).x

# X is the surface. Y keeps the full relief for snow, rock and tree placement.
func terrain(dir: Vector3) -> Vector2:
	var lat := rad_to_deg(asin(clampf(dir.y, -1.0, 1.0))); var lon := rad_to_deg(atan2(dir.x, dir.z)); var m := shore(lat, lon)
	if m < 0.02: return Vector2(-3.0, -3.0)
	var h := minf((m - 0.42) * 5.0, 1.0); if h <= 0.0: return Vector2(h, h)
	var bump := rough.get_noise_3dv(dir * R); h += maxf(bump + 0.2, 0.0) * 1.5 * h
	var peak := 0.0; var coast := minf(h, 1.0)
	for p in peaks: # The highest one counts, so neighbours form a range instead of a tower.
		var near: float = dir.dot(p[0]); if near > p[2]: peak = maxf(peak, p[1] * smoothstep(p[2], 1.0, near))
	var relief := peak * maxf(0.8 + bump * 1.4, 0.3) * coast
	return Vector2(h + relief * 0.75, h + relief)
var peaks: Array = load("res://plane/land.gd").PEAKS.map(func(p): return [spot(p[1], p[0]), p[2], cos(deg_to_rad(p[3] * 1.3))])

func ground(dir: Vector3, h: float) -> String:
	var lat := rad_to_deg(asin(clampf(dir.y, -1.0, 1.0))); var lon := rad_to_deg(atan2(dir.x, dir.z)); var ragged := rough.get_noise_3dv(dir * R + Vector3.ONE * 500.0) * 6.0
	if lat < -60.0 or lat > 76.0 + ragged or (lat > 60.0 and lon > -57.0 and lon < -15.0) or h > 5.6 + ragged * 0.12: return "snow"
	if h > 3.0 + ragged * 0.1: return "rock"
	if h < 0.45 and absf(lat) < 50.0: return "beach"
	for g in load("res://plane/land.gd").GROUND: if Vector2((lon - g[0]) / g[2], (lat - g[1]) / g[3]).length() < 1.0 + ragged * 0.06: return g[4]
	return "cold" if absf(lat) > 60.0 + ragged else "green"

# Each side of a twenty-sided die becomes many flat triangles. Those deep under water are left out.
func build_land() -> void:
	var g := (1.0 + sqrt(5.0)) / 2.0; var c := [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	var sides := [0,11,5, 0,5,1, 0,1,7, 0,7,10, 0,10,11, 1,5,9, 5,11,4, 11,10,2, 10,7,6, 7,1,8, 3,9,4, 3,4,2, 3,2,6, 3,6,8, 3,8,9, 4,9,5, 2,4,11, 6,2,10, 8,6,7, 9,8,1]
	var verts := PackedVector3Array(); var normals := PackedVector3Array(); var colors := PackedColorArray(); const N := 82
	for side in range(0, 60, 3):
		var a: Vector3 = c[sides[side]]; var b: Vector3 = c[sides[side + 1]]; var e: Vector3 = c[sides[side + 2]]; var dirs := []; var tall := []
		for i in N + 1:
			var row := []; var up := []
			for j in N + 1 - i: var dir := (a + (b - a) * i / N + (e - a) * j / N).normalized(); row.append(dir); up.append(terrain(dir))
			dirs.append(row); tall.append(up)
		for i in N: for j in N - i:
			for half in ([[i, j, i + 1, j, i, j + 1], [i + 1, j, i + 1, j + 1, i, j + 1]] if j < N - i - 1 else [[i, j, i + 1, j, i, j + 1]]):
				var h := [tall[half[0]][half[1]], tall[half[2]][half[3]], tall[half[4]][half[5]]]; if maxf(h[0].x, maxf(h[1].x, h[2].x)) <= -0.3: continue
				var d := [dirs[half[0]][half[1]], dirs[half[2]][half[3]], dirs[half[4]][half[5]]]; var p := [d[0] * (R + h[0].x), d[1] * (R + h[1].x), d[2] * (R + h[2].x)]
				var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized(); var mid: Vector3 = (d[0] + d[1] + d[2]).normalized(); if n.dot(mid) < 0.0: n = -n; p = [p[0], p[2], p[1]]
				var tone: Color = COLORS[ground(mid, (h[0].y + h[1].y + h[2].y) / 3.0)]; tone = tone.lightened(randf() * 0.07)
				for v in [p[0], p[2], p[1]]: verts.append(v); normals.append(n); colors.append(tone) # Godot's front faces run clockwise.
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = verts; arrays[Mesh.ARRAY_NORMAL] = normals; arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays); var m := paint(Color.WHITE); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; put(mesh, m, Vector3.ZERO, self).layers = 3 # The second layer is for the names.

func build_sea(pic: Image) -> void:
	var ball := SphereMesh.new(); ball.radius = R; ball.height = R * 2; ball.radial_segments = 256; ball.rings = 128
	var soft := pic.duplicate(); soft.shrink_x2(); soft.shrink_x2(); var m := ShaderMaterial.new(); m.shader = load("res://plane/sea.gdshader"); m.set_shader_parameter("land", ImageTexture.create_from_image(soft)); put(ball, m, Vector3.ZERO, self).layers = 3

# Trees, larger than life, where the ground is green.
func plant() -> void:
	var tree := cone(0.75, 2.4, 6); tree.material = paint(Color(0.15, 0.44, 0.24)); var spots: Array[Transform3D] = []; var dice := RandomNumberGenerator.new(); dice.seed = 3
	for i in 9000:
		var dir := Vector3(dice.randfn(), dice.randfn(), dice.randfn()).normalized(); var h := terrain(dir); if h.y < 0.8 or h.y > 2.6: continue
		var kind := ground(dir, h.y); if kind in ["sand", "snow", "rock", "beach"] or (kind != "jungle" and dice.randf() < 0.35): continue
		var size := dice.randf_range(0.6, 1.25); spots.append(Transform3D(Basis(Quaternion(Vector3.UP, dir)).scaled(Vector3.ONE * size), dir * (R + h.x + 0.9 * size)))
	scatter(tree, spots, self)

# Sample low banks three times as often over water as inland. The map blends the odds at the shore.
func low_bank(dir: Vector3, wind: RandomNumberGenerator) -> Vector3:
	while wind.randf() < shore(rad_to_deg(asin(dir.y)), rad_to_deg(atan2(dir.x, dir.z))) * (2.0 / 3.0):
		dir = Vector3(wind.randfn(), wind.randfn() * 0.8, wind.randfn()).normalized()
	return dir

const PUFFS := 7 # Five across the base and two on top. The same shapes drive contact and rendering.
var low_puffs: Array[Transform3D] = [] # Keep the source poses. Headless MultiMesh reads return identity.

func build_clouds() -> void:
	add_child(clouds)
	puff_mesh.radius = 1.0; puff_mesh.height = 1.5; puff_mesh.radial_segments = 10; puff_mesh.rings = 5
	add_child(low_clouds)
	var upper: Array[Transform3D] = []
	var dice := RandomNumberGenerator.new(); dice.seed = 11
	var wind := RandomNumberGenerator.new(); wind.seed = 12
	for i in 270:
		var high := i < 240 and i % 4 == 0 # 60 high, 210 low
		var spots := upper if high else low_puffs
		var dir := Vector3(dice.randfn(), dice.randfn() * 0.8, dice.randfn()).normalized()
		if not high: dir = low_bank(dir, wind)
		# One height draw per bank preserves its location, shape and the rest of the sky.
		var height_range := Vector2(58, 70) if high else Vector2(5.5, 8.5)
		# One in four low banks drifts from 600 ft below cruise to 200 ft above it.
		if not high and low_puffs.size() % (4 * PUFFS) == 0:
			height_range = Vector2(cruise_height - 6.0, cruise_height + 2.0)
		var far := R + dice.randf_range(height_range.x, height_range.y)
		var b := Basis(Quaternion(Vector3.UP, dir)) * Basis(Vector3.UP, dice.randf() * TAU)
		var size := dice.randf_range(2.2, 5.4 if high else 4.5)
		var cloud := Transform3D(b.scaled(Vector3.ONE * size), dir * far)
		add_cloud(spots, cloud, dice)
	scatter_clouds(upper, clouds)
	scatter_clouds(low_puffs, low_clouds)

func add_cloud(spots: Array[Transform3D], cloud: Transform3D, dice: RandomNumberGenerator) -> void:
	# Overlapping puffs form a wide base with a raised, off-centre crown.
	for x in range(-2, 3):
		var radius := 1.0 - absf(x) * 0.19
		var at := Vector3(x * 0.86, 0, dice.randf_range(-0.48, 0.48))
		spots.append(cloud.translated_local(at).scaled_local(Vector3.ONE * radius))
	spots.append(cloud.translated_local(Vector3(-0.42, 0.65, 0.12)))
	spots.append(cloud.translated_local(Vector3(0.68, 0.42, -0.25)).scaled_local(Vector3.ONE * 0.78))

func scatter_clouds(spots: Array[Transform3D], layer: Node3D) -> void:
	var many := scatter(puff_mesh, spots, layer, true)
	# Measure each puff's height and scale relative to the central puff, even on a tilted bank.
	for first in range(0, spots.size(), PUFFS):
		var center := spots[first + 2]
		var up := center.basis.y / center.basis.y.length_squared()
		for i in range(first, first + PUFFS):
			var lift := (spots[i].origin - center.origin).dot(up)
			many.set_instance_custom_data(i, Color(lift, spots[i].basis.y.dot(up), 0.0))

# They thin out as the camera leaves, so nothing covers the globe from space.
func thin_clouds(away: float) -> void:
	cloud_opacity = 1.0 - smoothstep(0.3, 0.55, away)
	for layer in [clouds, low_clouds]: layer.visible = cloud_opacity > 0.0

# Country names, painted on the ground: each is projected down onto the land and the sea, so it follows every slope. They are drawn into one picture first.
func write_names(font: Font) -> void:
	const LINE := 112; const HALF := 1024; var all: Array = load("res://plane/land.gd").NAMES; var rows := ceili(all.size() / 2.0)
	var page := SubViewport.new(); page.size = Vector2i(HALF * 2, rows * LINE); page.transparent_bg = true; page.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(page)
	# Wide capitals, as on an atlas. Long names keep their letters together, or they would leave their land.
	var close := FontVariation.new(); close.base_font = font; close.spacing_glyph = -1
	var wide_set := FontVariation.new(); wide_set.base_font = font; wide_set.spacing_glyph = 12
	var faces := all.map(func(n): return wide_set if n[0].length() < 9 else close)
	for i in all.size():
		var l := Label.new(); l.text = all[i][0].to_upper(); l.add_theme_font_override("font", faces[i]); l.add_theme_font_size_override("font_size", 72); l.add_theme_constant_override("outline_size", 22); l.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86)); l.add_theme_color_override("font_outline_color", Color(0.05, 0.09, 0.16))
		l.position = Vector2(i % 2 * HALF + 8, i / 2 * LINE); page.add_child(l)
	if DisplayServer.get_name() == "headless": return # Nothing is drawn there.
	await RenderingServer.frame_post_draw
	var pic := page.get_texture().get_image(); page.queue_free()
	for i in all.size():
		var n: Array = all[i]; var wide := mini(ceili(faces[i].get_string_size(n[0].to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x) + 16, HALF); var cut := pic.get_region(Rect2i(i % 2 * HALF, i / 2 * LINE, wide, LINE)); cut.generate_mipmaps()
		var l := Decal.new(); l.texture_albedo = ImageTexture.create_from_image(cut); l.cull_mask = 2; l.upper_fade = 0.0; l.lower_fade = 0.0; l.visible = false
		l.set_meta("dir", spot(n[2], n[1])); l.set_meta("tall", n[3]); l.set_meta("size", Vector2(wide, LINE) / 54.0); add_child(l); names.append(l)

# They turn with the view. Near the plane they are stretched away from it, as letters on a road are, or they would look flat. They stay smaller than a headline. From far away only the large ones are left.
func turn_names(eye: Camera3D, rest: float) -> void:
	for l in names:
		var dir: Vector3 = l.get_meta("dir"); var tall: float = l.get_meta("tall"); l.visible = dir.dot(eye.position.normalized()) > lerpf(0.75, 0.2, rest) and (tall > 2.9 or rest < 0.4)
		if not l.visible: continue
		var up: Vector3 = ((dir * R - eye.position).normalized() + eye.basis.y * 0.3).lerp(eye.basis.y, rest) # Straight away from the viewer, or the ones at the side would slant.
		var top := (up - dir * up.dot(dir)).normalized(); var size: Vector2 = l.get_meta("size") * lerpf(clampf(tall * 0.8, 1.3, 2.4), clampf(tall * 2.0, 7.5, 10.5), rest)
		l.transform = Transform3D(Basis(top.cross(dir), dir, -top), dir * (R + 5.0)); l.size = Vector3(size.x, 40.0, size.y * lerpf(3.2, 1.0, rest))

# Where the names in view are on the screen.
func written(eye: Camera3D) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	for l in names:
		var dir: Vector3 = l.get_meta("dir")
		if not l.visible or dir.dot(eye.position) <= R: continue # Beyond the horizon.
		var middle := dir * (R + maxf(height(dir), 0.0))
		var side: Vector3 = l.basis.x * l.size.x * 0.5
		var top: Vector3 = l.basis.z * l.size.z * 0.35 # The picture has room above and below the letters.
		var corners := [middle + side + top, middle + side - top, middle - side + top, middle - side - top]
		if corners.any(func(c): return eye.is_position_behind(c)): continue
		var box := Rect2(eye.unproject_position(corners[0]), Vector2.ZERO)
		for c in corners: box = box.expand(eye.unproject_position(c))
		boxes.append(box)
	return boxes

func _process(d: float) -> void:
	clouds.rotate_y(d * 0.004)
	# Let low banks drift a couple of degrees without carrying the ocean pattern inland.
	low_clouds.rotation.y = sin(clouds.rotation.y * 24.0) / 24.0

# --- Small helpers, also used by the planes and by what comes up.

func scatter(mesh: Mesh, spots: Array[Transform3D], to: Node3D, custom := false) -> MultiMesh:
	var many := MultiMesh.new(); many.transform_format = MultiMesh.TRANSFORM_3D; many.mesh = mesh
	many.use_custom_data = custom
	many.instance_count = spots.size()
	for i in spots.size(): many.set_instance_transform(i, spots[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = many; to.add_child(n)
	return many

func paint(c: Color) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.9; return m

func glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; if c.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func cone(wide: float, tall: float, edges := 12, top := 0.0) -> CylinderMesh: var m := CylinderMesh.new(); m.bottom_radius = wide; m.top_radius = top; m.height = tall; m.radial_segments = edges; m.rings = 0; return m

func ball(radius: float) -> SphereMesh: var m := SphereMesh.new(); m.radius = radius; m.height = radius * 2; m.radial_segments = 24; m.rings = 12; return m

func box(size: Vector3) -> BoxMesh: var m := BoxMesh.new(); m.size = size; return m

func put(mesh: Mesh, m: Material, where: Vector3, to: Node3D, size := Vector3.ONE) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; n.position = where; n.scale = size; to.add_child(n); return n
