# A short text in solid letters, like a small headline. It belongs to its parent, a plane or a ship, and is drawn in front of the scene.
# It lies along the wings. Only when you look from further aside does it turn after you, so you see its sides and can still read it.
extends MeshInstance3D
const EM := 64
const TEXT_LAYER := 1 << 2 # Plane can hide labels through the camera mask.
var text := "":
	set(value):
		if value == text: return
		text = value; build()
var alpha := 1.0:
	set(value):
		alpha = value; material_override.set_shader_parameter("alpha", value); visible = value > 0.0 and text != ""
var font: Font
var tall := 0.5
var wide := 0.0 # 0 keeps it on one line.
var side := VERTICAL_ALIGNMENT_CENTER
var lean := 0.0 # How far its parent is banked, so that the lines stay level with the wings.
var lift := 0.0 # How far above its parent it is.
var over: Node3D # Floats above this part of its parent instead, as a plane leaves its path in a stunt.

func _init() -> void:
	material_override = ShaderMaterial.new(); material_override.shader = preload("res://common/solid_text.gdshader")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; extra_cull_margin = 16.0; visible = false

func _process(_d: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if not visible or eye == null: return
	var to := get_parent_node_3d().global_transform
	if over != null: to.origin = over.global_position
	var size := to.basis.get_scale().x; var home := to.basis.orthonormalized() * Basis(Vector3.BACK, lean)
	var seen := (eye.global_position - to.origin).normalized() * home # Where the viewer is, from the parent.
	var yaw := atan2(seen.x, seen.z); var pitch := asin(clampf(seen.y, -1.0, 1.0))
	var turned := home * Basis(Vector3.UP, yaw - held(yaw, 0.7)) * Basis(Vector3.RIGHT, -(pitch - clampf(pitch, -0.5, 0.5)))
	global_transform = Transform3D(turned.scaled(Vector3.ONE * size * scale.x), to.origin + turned.y * lift * size)

# How much of the viewer's angle it does not follow: all of it up to the limit, then less, and none from the front, where left and right meet.
func held(angle: float, limit: float) -> float:
	return angle if absf(angle) < limit else signf(angle) * limit * cos((absf(angle) - limit) / (PI - limit) * PI / 2.0)

func paint(face: Color, edge: Color, light := 1.0) -> void: # More light for a view that tones its picture down.
	for one in [["face", face], ["side", edge]]:
		var c: Color = one[1].srgb_to_linear(); material_override.set_shader_parameter(one[0], Vector3(c.r, c.g, c.b) * light)

func fit(size: float, width := 0.0, align := VERTICAL_ALIGNMENT_CENTER) -> void: tall = size; wide = width; side = align; build()

func build() -> void:
	visible = text != "" and alpha > 0.0
	if text == "": mesh = null; return
	var m := TextMesh.new(); m.font = font; m.text = text; m.font_size = EM; m.pixel_size = tall / EM; m.depth = tall * 0.3; m.curve_step = 3.0
	m.vertical_alignment = side; m.line_spacing = -8.0
	if wide > 0.0: m.width = wide / tall * EM; m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	material_override.set_shader_parameter("depth", m.depth); mesh = m
