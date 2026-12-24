# A short text in solid letters, like a small headline. It faces the viewer and stays in front of the scene.
extends MeshInstance3D
const EM := 64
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

func _init() -> void:
	material_override = ShaderMaterial.new(); material_override.shader = preload("res://common/solid_text.gdshader")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; extra_cull_margin = 16.0; visible = false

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
