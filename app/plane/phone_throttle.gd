# The phone's speed lever at the left edge. It stays where the thumb leaves it, and works while another finger steers.
extends Control
const SLOWEST := 0.5
const FASTEST := 2.0
const SNAP := 0.05 # Easy to put back at 1×, in the middle.
const PAD := 60.0
signal moved(speed: float)
var finger := -1
var speed := 1.0
var font: Font

# A press here never reaches the scene. phone.gd passes on the rest, also once the finger has left the lever.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed and finger < 0:
		finger = e.index
		put(e.position.y)

func drag(e: InputEventScreenDrag) -> void:
	if e.index == finger: put(e.position.y - global_position.y)

func release(index: int) -> void:
	if index == finger: cancel()

func cancel() -> void:
	finger = -1
	queue_redraw()

# Equal steps multiply the speed, so 1× is halfway between 0.5× and 2×.
func put(y: float) -> void:
	var up := 1.0 - clampf((y - PAD) / (size.y - PAD * 2.0), 0.0, 1.0)
	if absf(up - 0.5) < SNAP: up = 0.5
	speed = SLOWEST * pow(FASTEST / SLOWEST, up)
	moved.emit(speed)
	queue_redraw()

func knob() -> Vector2:
	var up := log(speed / SLOWEST) / log(FASTEST / SLOWEST)
	return Vector2(size.x / 2.0, lerpf(size.y - PAD, PAD, up))

func _draw() -> void:
	var held := finger >= 0
	var ink := Color(1, 1, 1, 0.95 if held else 0.6)
	var at := knob()
	var middle := Vector2(at.x, size.y / 2.0)
	draw_line(Vector2(at.x, PAD), Vector2(at.x, size.y - PAD), Color(0.03, 0.05, 0.12, 0.45), 22.0, true)
	draw_line(middle, at, Color(1.0, 0.74, 0.40, ink.a), 12.0, true)
	draw_line(middle - Vector2(24, 0), middle + Vector2(24, 0), ink, 4.0, true)
	draw_circle(at, 40.0 if held else 32.0, ink, true, -1.0, true)
	var words := String.num(snappedf(speed, 0.1), 1).trim_suffix(".0") + "×"
	draw_string_outline(font, at + Vector2(58, 14), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 10, Color(0.06, 0.14, 0.26, ink.a))
	draw_string(font, at + Vector2(58, 14), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, ink)
