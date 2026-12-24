# Keep Voyage's star effects and camera. The common replay supplies the frame.
extends "res://voyage/main.gd"
var controls: HBoxContainer
var above: Label3D # Your message, over the ship.
var above_left := 0.0
var below: Label3D # What the tool does, under it.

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
	above = sign_at(Color(1.0, 0.90, 0.62), VERTICAL_ALIGNMENT_BOTTOM)
	below = sign_at(Color.WHITE, VERTICAL_ALIGNMENT_TOP)
	below.pixel_size = 0.0041
	controls = preload("res://common/controls.gd").new()
	controls.replay = replay
	controls.font = kit.thin
	hud.add_child(controls)

func sign_at(c: Color, side: VerticalAlignment) -> Label3D:
	var l := Label3D.new(); add_child(l); l.font = kit.thin; l.font_size = 80; l.outline_size = 24; l.pixel_size = 0.0036; l.modulate = c; l.outline_modulate = Color(0.01, 0.02, 0.05)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 2; l.outline_render_priority = 1
	l.width = 3400; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.vertical_alignment = side; return l

func _process(d: float) -> void:
	super(d)
	if above == null: return
	var now := past if past.visible else act
	above_left = 0.0 if past.visible else maxf(above_left - d, 0.0)
	below.text = now.doing
	for one in [[above, 1.55, clampf(above_left / 0.5, 0.0, 1.0)], [below, -1.3, now.doing_alpha]]:
		var l: Label3D = one[0]
		l.visible = one[2] > 0.0; l.modulate.a = one[2]; l.outline_modulate.a = one[2]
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
