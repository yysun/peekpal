# Thin streaks of wind rush past the followed plane once the phone goes faster than 1×. The faster, the clearer.
extends CPUParticles3D
var view: Node3D
var ink := StandardMaterial3D.new()

func _init() -> void:
	process_priority = 1 # After the plane has moved.
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.disable_fog = true
	var line := BoxMesh.new(); line.size = Vector3(0.035, 0.035, 1.9); line.material = ink
	mesh = line; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	amount = 16; lifetime = 0.5; local_coords = true; emitting = false
	emission_shape = EMISSION_SHAPE_BOX; emission_box_extents = Vector3(4.2, 2.4, 1.5)
	direction = Vector3.BACK; spread = 0.0; gravity = Vector3.ZERO
	initial_velocity_min = 16.0; initial_velocity_max = 24.0
	# They come and go softly instead of popping up ahead.
	var grow := Curve.new(); grow.add_point(Vector2(0, 0)); grow.add_point(Vector2(0.3, 1)); grow.add_point(Vector2(1, 0)); scale_amount_curve = grow

func _process(_d: float) -> void:
	var wind: float = clampf(view.flight_speed - 1.0, 0.0, 1.0) * (1.0 - smoothstep(0.0, 0.3, view.away))
	emitting = wind > 0.05
	visible = wind > 0.0
	ink.albedo_color = Color(1, 1, 1, 0.55 * wind)
	global_transform = view.star.global_transform.orthonormalized().translated_local(Vector3(0, 0.2, -4.5))
