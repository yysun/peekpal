# Feed local commentary into Living Type's existing animated text renderer.
extends "res://live-type/main.gd"
var controls: HBoxContainer
var title_size := 132

func connect_stream() -> void:
	pressed = true
	for a in [act, past]: a.tells = true
	replay = get_parent().replay
	controls = preload("res://common/controls.gd").new()
	controls.font = sans
	controls.replay = replay
	# A CanvasLayer gives the footer viewport-relative anchors instead of
	# the zero-sized rectangle of Living Type's Node2D.
	var hud := CanvasLayer.new()
	add_child(hud)
	foot.reparent(hud, false)
	hud.add_child(controls)

func display_headline(text: String, points := [], about := "") -> void:
	title_size = 132
	if not points.is_empty():
		var width := heading.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
		title_size = clampi(floori(title_size * (FULL - 16) / maxf(1.0, width)), 92, 132)
	live_story = preload("res://common/story.gd").markdown(text, points, about)
	queue.assign([live_story])
	busy_until = 0.0

func switch_view(back: bool) -> void:
	act.visible = not back
	past.visible = back

func block(id: String, count: int, size: int, font: Font, ink: Color, tint: Color, lift: float, tight := 0.0) -> Dictionary:
	return super(id, count, title_size if id == "head" else size, font, ink, tint, lift, tight)

func plain(size: int, c: Color) -> Label:
	return super(25 if size == 19 else size, c.lerp(Color.WHITE, 0.35))
