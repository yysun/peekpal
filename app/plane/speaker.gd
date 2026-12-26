# Short dashes above the cockpit of the plane that said the headline, when several planes fly. They flash as if it talks, as long as the headline is up.
extends Node3D
const Solid := preload("res://common/solid_text.gd")
const COUNT := 4
const SIZE := 0.75 # How far they reach beside the camera.
const LEAST := 0.044 # The same as an angle, so that they can be seen above a distant plane.
var plane: Node3D
var shown := 0.0
var clock := 0.0
var dashes: Array[Node3D] = []

func _init() -> void:
	visible = false
	var stroke := CapsuleMesh.new(); stroke.radius = 0.09; stroke.height = 0.62; stroke.radial_segments = 12; stroke.rings = 4
	var edge := CapsuleMesh.new(); edge.radius = 0.14; edge.height = 0.72; edge.radial_segments = 12; edge.rings = 4
	for i in COUNT:
		# A fan, open to the top. Each one grows from its lower end.
		var one := Node3D.new(); one.rotation.z = lerpf(0.85, -0.85, i / (COUNT - 1.0)); add_child(one); dashes.append(one)
		put(edge, Color(0.10, 0.12, 0.30), -0.2, one); put(stroke, Color(1.0, 0.96, 0.86), 0.0, one)

func put(mesh: Mesh, c: Color, back: float, to: Node3D) -> void:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; m.disable_fog = true
	var one := MeshInstance3D.new(); one.mesh = mesh; one.material_override = m; one.position = Vector3(0, 0.72, back); one.scale.z = 0.3
	one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; to.add_child(one)

# `from` is null when there is nothing to tell. Another plane gets them once they have left the last one. Words above the plane go first.
func step(d: float, from: Node3D, eye: Camera3D) -> void:
	clock += d
	if shown <= 0.0: plane = from
	var free := from != null and from == plane and not from.get_children().any(func(l): return l is Solid and l.visible and not l.is_queued_for_deletion())
	shown = move_toward(shown, 1.0 if free else 0.0, d * 4.0)
	visible = shown > 0.0 and is_instance_valid(plane) and plane.visible
	if not visible: return
	var top: Vector3 = plane.body.global_position + eye.global_basis.y * 1.0
	var size := maxf(SIZE, top.distance_to(eye.global_position) * LEAST) * maxf(shown, 0.01)
	global_transform = Transform3D(eye.global_basis.orthonormalized().scaled(Vector3.ONE * size), top)
	for i in COUNT:
		# One after the other, about twice a second, and never all gone.
		var beat := smoothstep(-0.2, 0.5, sin(clock * 11.0 - i * TAU / COUNT))
		dashes[i].scale = Vector3.ONE * lerpf(0.45, 1.15, beat)
