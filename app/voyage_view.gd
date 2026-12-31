# Keep Voyage's star effects and camera. The common replay supplies the frame.
extends "res://voyage/main.gd"
const Solid := preload("res://common/solid_text.gd")
var controls: HBoxContainer
var mast := Node3D.new() # Where the ship is, banked like its wings.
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
			if a.visible: react(event, data))
	add_child(mast)
	below = Solid.new()
	mast.add_child(below)
	below.font = kit.font
	below.lift = -1.3
	below.paint(Color.WHITE, Color(0.55, 0.30, 0.20), 1.7)
	below.fit(0.35, 12.5, VERTICAL_ALIGNMENT_TOP)
	controls = preload("res://common/controls.gd").new()
	controls.replay = replay
	controls.font = kit.thin
	hud.add_child(controls)

func _process(d: float) -> void:
	super(d)
	if below == null: return
	var now := past if past.visible else act
	below.text = now.doing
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
