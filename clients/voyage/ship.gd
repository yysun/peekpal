# The ship: dark flat plates, two engines burning in the colour of the app at work, and mint dust for work not committed yet.
extends Node3D
var engine: OmniLight3D
var hot: StandardMaterial3D
var fire: ShaderMaterial

func burn(app: Color, busy: float, awake: float, clock: float, flare: float) -> void:
	engine.light_color = app
	engine.light_energy = (0.5 + 1.7 * awake + busy * 2.0 + sin(clock * 31.0) * 0.3) * (0.3 + 0.7 * awake) * flare
	hot.albedo_color = app.lerp(Color.WHITE, 0.55) * ((0.25 + (1.35 + busy * 2.0) * awake) * flare)
	fire.set_shader_parameter("flare", flare)
	fire.set_shader_parameter("app", Vector3(app.r, app.g, app.b) * (0.25 + 0.75 * maxf(busy, 0.25 * awake)))

func lathe(outline: Array, steps := 48) -> ArrayMesh:
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); t.set_smooth_group(0)
	for i in outline.size() - 1:
		for k in steps:
			var c := []
			for o in [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]:
				var a: float = TAU * o[1] / steps; var p: Vector2 = outline[o[0]]; c.append(Vector3(cos(a) * p.y, sin(a) * p.y, p.x))
			for o in [0, 1, 2, 0, 2, 3]: t.add_vertex(c[o])
	t.index(); t.generate_normals(); return t.commit()

# Flat plates from corner points, mirrored to both sides.
func plates(faces: Array) -> ArrayMesh:
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); t.set_smooth_group(-1)
	for side in [1.0, -1.0]:
		for f in faces:
			for k in range(1, f.size() - 1):
				for p in ([f[0], f[k], f[k + 1]] if side > 0 else [f[0], f[k + 1], f[k]]): t.add_vertex(Vector3(p.x * side, p.y, p.z))
	t.generate_normals(); return t.commit()

# A closed plate between two outlines, used for wings and fins.
func slab(top: Array, low: Array) -> Array:
	var out := [top, low]
	for i in top.size(): out.append([top[i], low[i], low[(i + 1) % low.size()], top[(i + 1) % top.size()]])
	return out

func _init(k: RefCounted) -> void:
	var hull: ShaderMaterial = k.shade("hull"); var f := []
	# The body, nose to tail: z, half width, top, shoulder height, bottom.
	var ribs := [[-3.0, 0.05, 0.00, -0.05, -0.10], [-1.9, 0.34, 0.22, 0.00, -0.22], [-0.7, 0.58, 0.46, 0.04, -0.34], [0.5, 0.66, 0.50, 0.06, -0.36], [1.35, 0.46, 0.34, 0.04, -0.26]]
	for i in ribs.size() - 1:
		var a: Array = ribs[i]; var b: Array = ribs[i + 1]; var ring := func(q): return [Vector3(0, q[2], q[0]), Vector3(q[1] * 0.45, q[2], q[0]), Vector3(q[1], q[3], q[0]), Vector3(q[1] * 0.55, q[4], q[0]), Vector3(0, q[4], q[0])]
		var p: Array = ring.call(a); var q: Array = ring.call(b)
		for n in 4: f.append([p[n], p[n + 1], q[n + 1], q[n]])
		if i == ribs.size() - 2: f.append(q)
	# Wings: broad at the root, swept back, bent down at the elbow.
	f += slab([Vector3(0.5, 0.12, -0.9), Vector3(1.75, 0.10, 0.25), Vector3(1.75, 0.10, 1.35), Vector3(0.5, 0.16, 1.15)], [Vector3(0.5, -0.12, -0.9), Vector3(1.75, 0.00, 0.25), Vector3(1.75, 0.00, 1.35), Vector3(0.5, -0.10, 1.15)])
	f += slab([Vector3(1.75, 0.10, 0.25), Vector3(3.25, -0.52, 1.75), Vector3(3.20, -0.52, 2.15), Vector3(1.75, 0.10, 1.35)], [Vector3(1.75, 0.00, 0.25), Vector3(3.25, -0.56, 1.75), Vector3(3.20, -0.56, 2.15), Vector3(1.75, 0.00, 1.35)])
	# Fins above the engines, leaning out.
	f += slab([Vector3(0.88, 0.34, 0.55), Vector3(1.22, 0.98, 1.45), Vector3(1.22, 0.98, 1.80), Vector3(0.88, 0.34, 1.60)], [Vector3(0.94, 0.32, 0.55), Vector3(1.25, 0.97, 1.45), Vector3(1.25, 0.97, 1.80), Vector3(0.94, 0.32, 1.60)])
	k.put(plates(f), hull, self)
	var glass := StandardMaterial3D.new(); glass.albedo_color = Color(0.03, 0.05, 0.10); glass.roughness = 0.06; glass.metallic = 0.7; glass.cull_mode = BaseMaterial3D.CULL_DISABLED; glass.emission_enabled = true; glass.emission = Color(0.05, 0.12, 0.26)
	k.put(plates([[Vector3(0, 0.30, -1.75), Vector3(0.20, 0.27, -1.55), Vector3(0.30, 0.47, -0.65), Vector3(0, 0.74, -0.75)], [Vector3(0, 0.74, -0.75), Vector3(0.30, 0.47, -0.65), Vector3(0.22, 0.49, 0.25), Vector3(0, 0.56, 0.35)]]), glass, self)
	var metal := StandardMaterial3D.new(); metal.albedo_color = Color(0.11, 0.12, 0.16); metal.metallic = 0.8; metal.roughness = 0.38
	hot = StandardMaterial3D.new(); hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire = k.shade("flame")
	var pod := lathe([Vector2(-0.35, 0.10), Vector2(0.0, 0.33), Vector2(1.25, 0.37), Vector2(1.62, 0.30), Vector2(1.62, 0.25), Vector2(1.40, 0.22), Vector2(1.38, 0.001)], 8)
	var cone := CylinderMesh.new(); cone.top_radius = 0.235; cone.bottom_radius = 0.02; cone.height = 2.6; cone.cap_top = false; cone.cap_bottom = false; cone.radial_segments = 32; cone.rings = 12
	var ball: Mesh = k.ball
	for side in [-1.0, 1.0]:
		var x: float = 0.86 * side; k.put(pod, metal, self).position = Vector3(x, 0.10, 0.1)
		var disc : MeshInstance3D = k.put(ball, hot, self); disc.scale = Vector3(0.42, 0.42, 0.10); disc.position = Vector3(x, 0.10, 1.54)
		var flame : MeshInstance3D = k.put(cone, fire, self); flame.rotation.x = -PI / 2.0; flame.position = Vector3(x, 0.10, 1.6 + 1.3)
		var tip := StandardMaterial3D.new(); tip.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tip.albedo_color = Color(2.6, 0.4, 0.3) if side < 0 else Color(0.4, 2.4, 1.3)
		var bulb : MeshInstance3D = k.put(ball, tip, self); bulb.scale = Vector3.ONE * 0.07; bulb.position = Vector3(3.22 * side, -0.54, 2.12)
	engine = OmniLight3D.new(); engine.omni_range = 9.0; engine.position = Vector3(0, 0.75, 2.6); add_child(engine)
	var none := PackedVector3Array(); none.resize(2600); k.put(k.points(none), k.shade("swarm"), self, true)
