# Feed local commentary into Living Type's existing animated text renderer.
extends "res://live-type/main.gd"
var controls: HBoxContainer

func connect_stream() -> void:
	pressed = true
	replay = get_parent().replay
	controls = preload("res://common/controls.gd").new()
	controls.font = sans
	controls.replay = replay
	add_child(controls)

func display_headline(text: String) -> void:
	live_story = "" if text.is_empty() else "# PeekPal · " + text
	queue.assign([live_story])
	busy_until = 0.0

func switch_view(back: bool) -> void:
	act.visible = not back
	past.visible = back
