# Bind Kart's existing track and activity widgets to the project timeline.
extends "res://kart/main.gd"

func connect_stream() -> void:
	pressed = true
	replay = get_parent().replay
	controls.replay = replay

# A setting changed. Take away what should no longer show.
func hush(_words: bool) -> void:
	for k in karts:
		for l in k.get_children():
			if l is Label3D and not (act.signs if l.text == act.GO else act.events): l.queue_free()

func headline_ready() -> bool:
	return pops.heads.is_empty() or pops.heads[-1].age >= pops.READ

func display_headline(text: String, points := [], _excerpt = "", kind := "") -> void:
	if text.is_empty():
		title.text = ""
		for h in pops.heads: h.root.queue_free()
		pops.heads.clear()
	else:
		fit(text)
		var line := {"head":text,"streams":points}
		if kind == "user": line.receipt = act.YOU
		pops.headline(line)
		idle = 0.0

func clear_receipt() -> void:
	for h in pops.heads.duplicate():
		if h.receipt:
			h.root.hide()
			h.root.queue_free()
			pops.heads.erase(h)

func switch_view(back: bool) -> void:
	act.visible = not back
	past.visible = back
	turn_to(back)
