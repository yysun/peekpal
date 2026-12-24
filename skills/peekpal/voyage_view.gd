# Keep Voyage's star effects and camera. The common replay supplies the frame.
extends "res://voyage/main.gd"
var controls: HBoxContainer

func connect_stream() -> void:
	pressed = true
	replay = get_parent().replay
	for a in [act, past]:
		a.tells = true
		a.said.connect(func(kind):
			if a.visible:
				road.star(kind)
				burst = 1.0)
		a.happened.connect(func(event, data):
			if a.visible: react(event, data))
	controls = preload("res://common/controls.gd").new()
	controls.replay = replay
	controls.font = kit.thin
	hud.add_child(controls)

func display_headline(text: String, points := [], about := "") -> void:
	queue.clear()
	busy_until = 0.0
	if text.is_empty():
		if not road.heads.is_empty(): road.begin(road.s)
	else: queue.append(preload("res://common/story.gd").markdown(text, points, about))

func switch_view(back: bool) -> void:
	act.visible = not back
	past.visible = back
	if then != null: then.queue_free()
	then = null
	if back:
		then = Road.new()
		then.kit = kit
		add_child(then)
		then.begin(400.0)
	road = then if back else live
	live.visible = not back
	eye.ready_once = false
	queue.clear()
