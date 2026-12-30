# Keep Voyage's star effects and camera. The common replay supplies the frame.
extends "res://voyage/main.gd"
const Solid := preload("res://common/solid_text.gd")
var controls: HBoxContainer
var mast := Node3D.new() # Where the ship is, banked like its wings.
var above: Solid # "go!" or your message, over the ship.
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
			if a.visible and event in ["turn.started","user.followup","user.words"] and (a.signs or event == "user.words"):
				above.text = data.get("text", a.GO); above_left = a.stay(above.text)
				above.fit(0.52 if above.text == a.GO else 0.32, 12.5, VERTICAL_ALIGNMENT_BOTTOM))
	add_child(mast)
	above = sign_at(act.YOU, VERTICAL_ALIGNMENT_BOTTOM, 0.32, 1.55)
	below = sign_at(Color.WHITE, VERTICAL_ALIGNMENT_TOP, 0.35, -1.3)
	controls = preload("res://common/controls.gd").new()
	controls.replay = replay
	controls.font = kit.thin
	hud.add_child(controls)

# A setting changed. Take away what should no longer show.
func hush(words: bool) -> void:
	if not act.signs or not words and above.text != act.GO: above_left = 0.0

func sign_at(c: Color, side: VerticalAlignment, tall: float, lift: float) -> Solid:
	var l := Solid.new(); mast.add_child(l); l.font = kit.font; l.lift = lift; l.paint(c, Color(0.55, 0.30, 0.20), 1.7); l.fit(tall, 12.5, side); return l

func _process(d: float) -> void:
	super(d)
	if above == null: return
	var now := past if past.visible else act
	above_left = maxf(above_left - d, 0.0)
	below.text = now.doing
	above.alpha = clampf(above_left / 0.5, 0.0, 1.0)
	below.alpha = now.doing_alpha
	mast.transform = Transform3D(ship.basis.orthonormalized(), ship.position)

func headline_ready() -> bool:
	return queue.is_empty() and clock >= busy_until

func display_headline(text: String, points := []) -> void:
	queue.clear()
	busy_until = 0.0
	if text.is_empty():
		if not road.heads.is_empty(): road.begin(road.s)
	else: queue.append(preload("res://common/story.gd").markdown(text, points))

func show_receipt(text: String, points: Array) -> void:
	road.release()
	road.milestone({"head":text,"streams":points,"face":kit.rgb(act.YOU)}, "", road.s + 250.0, true)
	idle = 0.0

func clear_receipt() -> void:
	# Remove it from the trail immediately. Let queued mesh work finish before freeing its root.
	for h in live.heads.duplicate():
		if h.story.has("face"):
			h.root.hide()
			live.heads.erase(h)
			live.jobs.append(h.root.queue_free)

func switch_view(back: bool) -> void:
	above_left = 0.0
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
