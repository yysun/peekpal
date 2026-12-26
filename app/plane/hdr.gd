# While the instruments show, their green goes above white on a screen that can do it. The window then stops cutting off
# bright light, so this holds everything behind them at white, as it looks without HDR.
extends ColorRect
const MOST := 1.75 # Chosen by eye on a MacBook's XDR screen.
var able := false

func _init() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	var s := ShaderMaterial.new(); s.shader = preload("res://plane/hdr.gdshader"); material = s

# Only tried on a Mac. A recording has no use for it.
func _ready() -> void:
	able = OS.get_name() == "macOS" and not OS.has_feature("movie") and DisplayServer.window_is_hdr_output_supported()

# How much brighter than usual the green may be now. The room above white depends on the screen and its brightness.
func step(on: bool) -> float:
	if not able: return 1.0
	var window := get_window()
	if window.hdr_output_requested != on: window.hdr_output_requested = on
	var room := window.get_output_max_linear_value()
	visible = room > 1.0
	size = get_viewport_rect().size
	return clampf(room, 1.0, MOST)

# The other views never go above white.
func _exit_tree() -> void:
	if able: get_window().hdr_output_requested = false
