# Keep Voyage's star effects and camera. The common replay supplies the frame.
extends "res://voyage/main.gd"
const Solid := preload("res://common/solid_text.gd")
var controls: HBoxContainer
var above: Solid # Your message, over the ship.
var above_left := 0.0
var below: Solid # What the tool does, under it.

func connect_stream() -> void:
	pressed = true
	replay = get_parent().replay
	for a in [act, past]:
		a.said.connect(func(kind):
			if a.visible:
				road.star(kind)
				burst = 1.0)
		a.happened.connect(func(event, data):
			if a.visible: react(event, data)
			if a.visible and event == "user.words":
				above.text = data.text; above_left = 5.0 if data.text.length() < 50 else 8.0)
	above = sign_at(Color(1.0, 0.90, 0.62), VERTICAL_ALIGNMENT_BOTTOM, 0.32)
	below = sign_at(Color.WHITE, VERTICAL_ALIGNMENT_TOP, 0.35)
	controls = preload("res://common/controls.gd").new()
	controls.replay = replay
	controls.font = kit.thin
	hud.add_child(controls)

func sign_at(c: Color, side: VerticalAlignment, tall: float) -> Solid:
	var l := Solid.new(); add_child(l); l.font = kit.font; l.paint(c, Color(0.55, 0.30, 0.20), 1.7); l.fit(tall, 12.5, side); return l

func _process(d: float) -> void:
	super(d)
	if above == null: return
	var now := past if past.visible else act
	above_left = 0.0 if past.visible else maxf(above_left - d, 0.0)
	below.text = now.doing
	for one in [[above, 1.55, clampf(above_left / 0.5, 0.0, 1.0)], [below, -1.3, now.doing_alpha]]:
		var l: Solid = one[0]
		l.alpha = one[2]
		l.position = ship.position + eye.basis.y * one[1]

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
