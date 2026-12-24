# The replay controls at the bottom center: how far back to go, play or pause, where in the replay, and back to live.
extends HBoxContainer
const QUIET := Color(0.62, 0.70, 0.82)
const AMBER := Color(1.0, 0.74, 0.40)
var replay: Node
var font: Font
var title: Label
var back: Array[Button] = []
var play: Button
var line: HSlider
var live: Button

func button(text: String, tip: String, pressed: Callable) -> Button:
	var b := Button.new(); b.text = text; b.tooltip_text = tip; b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", font); b.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new(); box.set_corner_radius_all(18); box.set_border_width_all(1)
		box.content_margin_left = 18; box.content_margin_right = 18; box.content_margin_top = 4; box.content_margin_bottom = 4
		box.bg_color = Color(0.30, 0.38, 0.52, {"normal": 0.16, "hover": 0.42, "pressed": 0.62}[state])
		box.border_color = Color(0.62, 0.70, 0.82, 0.35); b.add_theme_stylebox_override(state, box)
	b.pressed.connect(pressed); add_child(b); return b

# Follow the viewport edge even when stretch mode expands the canvas.
static func bottom_row(item: Control, anchor: Control.LayoutPreset, left: float, right: float) -> void:
	item.set_anchors_and_offsets_preset(anchor)
	item.offset_left = left
	item.offset_right = right
	item.offset_top = -54
	item.offset_bottom = -12

func _ready() -> void:
	z_index = 5; alignment = BoxContainer.ALIGNMENT_CENTER; add_theme_constant_override("separation", 12)
	bottom_row(self, Control.PRESET_CENTER_BOTTOM, -500, 500)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	title = Label.new(); title.text = "Replay"; title.add_theme_font_override("font", font); title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", QUIET); add_child(title)
	for code in replay.BACK: back.append(button(replay.BACK[code][0], "Replay the %s (%s)" % [replay.BACK[code][0], OS.get_keycode_string(code)], replay.key.bind(code)))
	play = button("Pause", "Pause or play (Space)", replay.key.bind(KEY_SPACE)); play.custom_minimum_size.x = 96
	line = HSlider.new(); line.custom_minimum_size = Vector2(300, 0); line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.step = 0.0; line.focus_mode = Control.FOCUS_NONE; line.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for part in [["slider", QUIET, 0.3], ["grabber_area", AMBER, 0.9], ["grabber_area_highlight", AMBER, 1.0]]:
		var bar := StyleBoxFlat.new(); bar.bg_color = Color(part[1], part[2]); bar.set_corner_radius_all(3)
		bar.content_margin_top = 3; bar.content_margin_bottom = 3; line.add_theme_stylebox_override(part[0], bar)
	line.value_changed.connect(replay.seek); add_child(line)
	live = button("Live", "Skip to live (Escape)", replay.key.bind(KEY_ESCAPE)); live.add_theme_color_override("font_color", AMBER)

func _process(_d: float) -> void:
	visible = replay.client.up
	var busy: bool = replay.playing or replay.waiting
	play.visible = replay.playing; line.visible = replay.playing; live.visible = busy
	play.text = "Play" if replay.paused else "Pause"
	if replay.playing:
		# A smaller maximum would push the old value back through seek, so clear it first.
		line.set_value_no_signal(0.0)
		line.max_value = maxf(replay.length, 0.1); line.set_value_no_signal(replay.spot)
