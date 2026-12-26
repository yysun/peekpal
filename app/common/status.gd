# Desktop views share the current track. The scene's own label keeps flight
# instructions, connection errors and replay notes, with room to wrap.
extends HBoxContainer

const INK := Color("#112b39")
const MINT := Color("#85efce")
const QUIET := Color("#bbcce0")

var live := HBoxContainer.new()
var track := Label.new()
const Music := preload("res://plane/music.gd")
var music: Music

func _init(note: Label, player: Music) -> void:
	music = player
	note.get_parent().add_child(self)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	preload("res://common/controls.gd").bottom_row(self, Control.PRESET_BOTTOM_LEFT, 48, 690)
	add_theme_constant_override("separation", 14)
	var face := note.get_theme_font("font")
	add_child(live)
	live.add_theme_constant_override("separation", 14)
	var badge := Label.new()
	badge.text = "LIVE"
	style(badge, face, 14, INK)
	badge.add_theme_stylebox_override("normal", box(MINT, 13, 10))
	live.add_child(badge)
	style(track, face, 17, Color.WHITE)
	live.add_child(track)
	note.reparent(self, false)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_color", QUIET)

func style(label: Label, face: Font, pixels: int, tint: Color) -> void:
	label.add_theme_font_override("font", face)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func box(fill: Color, radius: int, padding: int) -> StyleBoxFlat:
	var panel := StyleBoxFlat.new()
	panel.bg_color = fill
	panel.set_corner_radius_all(radius)
	panel.content_margin_left = padding
	panel.content_margin_right = padding
	panel.content_margin_top = 3
	panel.content_margin_bottom = 3
	return panel

# Plane selects its track during its own frame, including Airshow and rotations.
func _process(_delta: float) -> void:
	track.visible = music.current >= 0 and music.playing and music.volume_linear > 0.0
	if track.visible:
		track.text = "♪ " + music.track_title(music.current)
