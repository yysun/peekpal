# The coloured smoke the planes leave behind, one stretch for each event. It stays in the air for some minutes, so from far away it shows the work done.
extends MultiMeshInstance3D
const MOST := 4000
const LIFE := 240.0
const APART := 0.4
const LONG := 7.0 # One event, in scene units.
var clock := 0.0
var jobs := {} # For each plane the stretches it still has to leave, the current one first.
var last := {} # Where each plane left its last ball.
var where := PackedVector3Array()
var born := PackedFloat32Array()
var size := PackedFloat32Array()
var first := 0 # The oldest ball, counted without end.
var next := 0

func _init() -> void:
	var ball := SphereMesh.new(); ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 10; ball.rings = 5
	multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_colors = true; multimesh.mesh = ball; multimesh.instance_count = MOST
	var m := ShaderMaterial.new(); m.shader = load("res://smoke.gdshader"); material_override = m; cast_shadow = SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	where.resize(MOST); born.resize(MOST); size.resize(MOST)
	for i in MOST: show_ball(i, 0.0)

func show_ball(i: int, part: float) -> void: multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size[i] * part, 0.0001)), where[i]))

# The same kind again makes the current stretch longer.
func add(plane: Node3D, kind: String, c: Color) -> void:
	var todo: Array = jobs.get_or_add(plane, [])
	if not todo.is_empty() and todo[-1].kind == kind: todo[-1].left = minf(todo[-1].left + LONG * 0.5, LONG * 2.0); return
	todo.append({"kind": kind, "color": c.lerp(Color.WHITE, 0.15), "left": LONG})
	if todo.size() > 6: todo.pop_front() # More than it can show, as in a fast replay.

func step(d: float, far: float) -> void:
	clock += d; material_override.set_shader_parameter("far", far)
	for plane in jobs:
		var todo: Array = jobs[plane]
		if todo.is_empty() or not plane.visible: todo.clear(); last.erase(plane); continue
		var at: Vector3 = plane.position + plane.basis.z * 2.1 - plane.basis.y * 0.3
		if last.has(plane) and last[plane].distance_to(at) < APART: continue
		last[plane] = at; var i := next % MOST; if next - first >= MOST: first += 1
		where[i] = at + Vector3(randf_range(-0.08, 0.08), randf_range(-0.08, 0.08), randf_range(-0.08, 0.08)); born[i] = clock; size[i] = randf_range(0.42, 0.6); multimesh.set_instance_color(i, todo[0].color); next += 1
		todo[0].left -= APART * (1.0 + 0.5 * (todo.size() - 1)) # Shorter when others wait.
		if todo[0].left <= 0.0: todo.pop_front()
	for n in range(next - 1, first - 1, -1): # Only the new ones grow and only the oldest fade, so the others cost nothing.
		var age := clock - born[n % MOST]; show_ball(n % MOST, 0.6 + 0.4 * smoothstep(0.0, 2.5, age))
		if age > 2.6: break
	for n in range(first, next):
		var left := LIFE - clock + born[n % MOST]
		if left > 8.0: break
		show_ball(n % MOST, clampf(left / 8.0, 0.0, 1.0)); if left <= 0.0: first = n + 1
