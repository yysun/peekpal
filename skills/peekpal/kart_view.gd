# Bind Kart's existing track and activity widgets to the project timeline.
extends "res://kart/main.gd"

func connect_stream() -> void:
	pressed = true
	replay = get_parent().replay
	controls.replay = replay

func headline_ready() -> bool:
	return pops.heads.is_empty() or pops.heads[-1].age >= pops.READ

func display_headline(text: String, points := [], _about := "") -> void:
	if text.is_empty():
		title.text = ""
		for h in pops.heads: h.root.queue_free()
		pops.heads.clear()
	else:
		fit(text)
		pops.headline({"head":text,"streams":points})
		idle = 0.0

func switch_view(back: bool) -> void:
	act.visible = not back
	past.visible = back
	turn_to(back)
