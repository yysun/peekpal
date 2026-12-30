# Desktop and phone show each player’s current track. The scene's own label keeps flight
# instructions, connection errors and replay notes, with room to wrap.
extends HBoxContainer

const INK := Color("#112b39")
const MINT := Color("#85efce")
const QUIET := Color("#bbcce0")

var live := HBoxContainer.new()
var track := Button.new()
const Music := preload("res://plane/music.gd")
var music: Music

func _init(note: Label, player: Music, project_lock: Button = null) -> void:
	music = player
	note.get_parent().add_child(self)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	preload("res://common/controls.gd").bottom_row(self, Control.PRESET_BOTTOM_LEFT, 48, 690)
	var pixels := note.get_theme_font_size("font_size")
	var ratio := pixels / 17.0
	var gap := roundi(14 * ratio)
	add_theme_constant_override("separation", gap)
	var face := note.get_theme_font("font")
	if project_lock:
		offset_left = 16
		add_child(project_lock)
	add_child(live)
	live.add_theme_constant_override("separation", gap)
	var badge := Label.new()
	badge.text = "LIVE"
	style(badge, face, roundi(14 * ratio), INK)
	badge.add_theme_stylebox_override("normal", badge_box(ratio))
	live.add_child(badge)
	style(track, face, pixels, Color.WHITE)
	track.focus_mode = Control.FOCUS_NONE
	track.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	track.tooltip_text = "Next genre in shuffle"
	track.size_flags_vertical = Control.SIZE_FILL
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		track.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	track.add_theme_color_override("font_hover_color", MINT)
	track.pressed.connect(music.next_genre)
	live.add_child(track)
	note.reparent(self, false)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_color", QUIET)

func style(label: Control, face: Font, pixels: int, tint: Color) -> void:
	label.add_theme_font_override("font", face)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func badge_box(ratio: float) -> StyleBoxFlat:
	var panel := StyleBoxFlat.new()
	panel.bg_color = MINT
	panel.set_corner_radius_all(roundi(13 * ratio))
	panel.content_margin_left = roundi(10 * ratio)
	panel.content_margin_right = roundi(10 * ratio)
	panel.content_margin_top = roundi(3 * ratio)
	panel.content_margin_bottom = roundi(3 * ratio)
	return panel

# Plane selects its track during its own frame, including Airshow and rotations.
func _process(_delta: float) -> void:
	track.visible = music.current >= 0 and music.has_output() and music.volume_linear > 0.0
	if track.visible:
		track.text = music.track_caption(music.current)
