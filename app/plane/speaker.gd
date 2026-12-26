# Puffs from a plane up to the headline, as under a thought in a comic. They tell who said it when several planes fly.
extends Node3D
const COUNT := 9 # At most. Near the headline there is room for fewer.
const GAP := 0.03 # Between two, as an angle.
var puffs: Array[MeshInstance3D] = []
var plane: Node3D
var shown := 0.0
var clock := 0.0

func _init() -> void:
	var ball := SphereMesh.new(); ball.radius = 1.0; ball.height = 2.0; ball.radial_segments = 16; ball.rings = 8
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.96, 0.86); m.disable_fog = true
	ball.material = m
	for i in COUNT:
		var one := MeshInstance3D.new(); one.mesh = ball; one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; one.visible = false
		add_child(one); puffs.append(one)

# `from` is null when there is nothing to tell. Another plane takes over once the old puffs are gone.
func step(d: float, from: Node3D, head: Dictionary, eye: Camera3D) -> void:
	clock += d
	if shown <= 0.0: plane = from
	shown = move_toward(shown, 1.0 if from != null and from == plane else 0.0, d * 2.5)
	var on := shown > 0.0 and is_instance_valid(plane) and plane.visible and not head.is_empty()
	for one in puffs: one.visible = on
	if not on: return
	var start: Vector3 = plane.body.global_position + eye.global_basis.y * 0.9 - eye.global_position
	# The nearest place under its words, as seen from here. The topics beside them belong to all planes.
	var board: Transform3D = Transform3D(head.root.global_basis.orthonormalized(), head.root.global_position)
	var local := board.affine_inverse() * eye.global_position; var ray: Vector3 = board.basis.inverse() * start
	var x: float = local.x - ray.x * local.z / ray.z if absf(ray.z) > 0.001 else 0.0
	var left: float = head.words.position.x
	var finish: Vector3 = board * Vector3(clampf(x, left + 2.0, maxf(left + head.wide - 2.0, left + 2.0)), -head.half.y - 1.5, 0.0) - eye.global_position
	var a := start.normalized(); var b := finish.normalized(); var span := a.angle_to(b)
	var gone := minf(0.03, span * 0.3) # Clear of the plane itself.
	var count := clampi(int((span - gone) / GAP) + 1, 1, COUNT)
	for i in COUNT:
		puffs[i].visible = i < count
		if i >= count: continue
		var t := (i + 1.0) / count
		var far := lerpf(start.length(), finish.length(), t)
		# They grow towards the headline on the screen, though it is further away.
		var size := lerpf(0.0045, 0.0105, t) * far * smoothstep(t * 0.6, t * 0.6 + 0.4, shown) * (1.0 + 0.1 * sin(clock * 2.2 - i * 0.9))
		puffs[i].global_transform = Transform3D(Basis().scaled(Vector3.ONE * maxf(size, 0.001)), eye.global_position + a.slerp(b, lerpf(gone / maxf(span, 0.001), 1.0, i / maxf(count - 1.0, 1.0)) if count > 1 else 1.0) * far)
