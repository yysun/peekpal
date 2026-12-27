# A local gust moves the model off its formation track. The pilot and camera
# keep following the route, including any turns the user makes during recovery.
extends MeshInstance3D
signal warning
signal arrived

const WIND_START := 0.52
# The third exclamation mark appears as the gust starts lifting the wing.
const WARNING_LEAD := 0.14
const DURATION := 1.46
var active := false
var elapsed := 0.0
var side := 1.0
var rng := RandomNumberGenerator.new() # Leave the route and stunt shuffle alone.
var flow := ImmediateMesh.new()

func _init() -> void:
	mesh = flow
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.vertex_color_use_as_albedo = true
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = ink

func start() -> void:
	side = -1.0 if rng.randf() < 0.5 else 1.0
	active = true
	elapsed = -WIND_START

func clear() -> void:
	active = false
	flow.clear_surfaces()

func step(d: float, body: Node3D) -> void:
	var previous := elapsed
	elapsed += d
	if previous < -WARNING_LEAD and elapsed >= -WARNING_LEAD: warning.emit()
	if elapsed < 0.0: return
	if previous < 0.0: arrived.emit()
	if elapsed >= DURATION:
		clear()
		return
	draw_flow()
	# The leading edge arrives first. A lift, a harder dip, then a smaller rebound.
	var t := 1.30 * clampf((elapsed - 0.22) / (DURATION - 0.22), 0.0, 1.0)
	var hit := smoothstep(0.0, 0.23, t) - smoothstep(0.24, 0.56, t)
	var correct := smoothstep(0.32, 0.63, t) - smoothstep(0.72, 1.23, t)
	var drift := smoothstep(0.02, 0.50, t) - smoothstep(0.50, 1.30, t)
	var bump := sin(t * TAU * 2.45) * smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.20, 1.12, t))
	body.position += Vector3(side * 1.65 * drift, 0.45 * bump - 0.16 * drift, 0)
	body.rotation += Vector3(0.125 * bump, side * (0.26 * correct - 0.09 * hit), side * (0.37 * correct - 0.56 * hit + 0.11 * bump))

# Stagger tapered streamlines at different depths. A curl rolls over the wing.
func draw_flow() -> void:
	flow.clear_surfaces()
	var path := PackedVector3Array()
	path.resize(49)
	for i in 11:
		var age := elapsed - i * 0.047
		var speed := 21.0 + (i * 7 % 9)
		var head := age * speed - 9.0
		var length := 4.0 + (i * 5 % 7) * 0.66
		if head < -9.0 or head > 9.0 + length: continue
		var height := ((i * 7) % 11 - 5) * 0.39 + 0.32
		var depth := -1.0 - (i % 3) * 0.6 if i % 4 != 1 else 1.35
		var width := 0.042 if i % 3 == 0 else 0.026
		for j in path.size():
			var u := float(j) / (path.size() - 1)
			var x := head - length * (1.0 - u)
			var wave := 0.26 * sin(0.85 * x + height - age * 4.0) - 0.06 * x
			var point := Vector3(x, height + wave, depth)
			if i == 3 or i == 7:
				var angle := TAU * smoothstep(-3.6, -0.5, x)
				point += Vector3(1.05 * sin(angle), 0.48 * (1.0 - cos(angle)), 0)
			path[j] = point
		# Keep the strip perpendicular to its path, even on the upright part of a curl.
		flow.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in path.size():
			var u := float(j) / (path.size() - 1)
			var along := path[mini(j + 1, path.size() - 1)] - path[maxi(j - 1, 0)]
			var taper := sin(PI * u)
			var edge := Vector3(-along.y, along.x, 0).normalized() * width * taper
			var alpha := taper * (1.0 - smoothstep(4.5, 8.5, absf(path[j].x)))
			flow.surface_set_color(Color(0.74, 0.96, 1.0, 0.88 * alpha))
			flow.surface_add_vertex((path[j] + edge) * Vector3(side, 1, 1))
			flow.surface_add_vertex((path[j] - edge) * Vector3(side, 1, 1))
		flow.surface_end()
