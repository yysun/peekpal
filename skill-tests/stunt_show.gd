# Run in a clean copy of the skill via record-stunts.mjs.
extends "res://plane/main.gd"

const Activity := preload("res://common/activity.gd")
const Stunts := preload("res://plane/stunts.gd")
const TITLES := {
	"barrel":"Barrel Roll", "loop":"Vertical Loop", "four_point":"Four-Point Roll",
	"inverted":"Inverted Flight", "snap":"Snap Roll", "figure_eight":"Figure Eight",
	"clover":"Cloverleaf", "side_loop":"Side Loop"
}
var moves := Stunts.DURATION.keys()
var index := 0
var frame := 0
var next_frame := 15
var caption := Node3D.new()
var engine := preload("res://plane/engine.gd").new()
var music := preload("res://plane/music.gd").new()

# No connection to local sessions or replay.
func connect_stream() -> void:
	engine.settings = preload("res://common/settings.gd").new("", "") # The defaults. Nothing saved is read.
	add_child(engine)
	add_child(engine.notice)
	add_child(music)
	foot.hide()
	controls.hide()
	controls.set_process(false)
	replay.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(replay)
	awake_to = 1.0
	awake = 1.0
	act.receive("turn.started", {"turn":"show", "app":"codex"})
	act.hide()
	star.pending = ""
	for child in star.get_children():
		if child.has_meta("cue"): child.queue_free()
	# Use the same letters and pop animation as user messages. Keep the line
	# above the highest loop, independent of the plane's bank.
	eye.add_child(caption)
	caption.position = Vector3(0, 0, -10)
	for i in 90: star.step(1.0 / 30.0, 1.0, false, null)
	film(0.0)

func _process(delta: float) -> void:
	if frame >= next_frame and star.stunt == "":
		if index == moves.size():
			print("SHOW_END ", frame)
			get_tree().quit()
			return
		var move: String = moves[index]
		var title: String = TITLES.get(move, move.capitalize())
		var seconds: float = Stunts.DURATION[move]
		print("CHAPTER ", frame, " ", title)
		var label = pops.tell(caption, title, Activity.YOU, pops.INK, seconds + 0.55)
		label.fit(0.66)
		label.lift = 4.65
		star.start_manual(move)
		index += 1
		next_frame = frame + roundi(seconds * 30) + (36 if index == moves.size() else 21)
	super(delta)
	engine.fly(star, away, delta)
	music.follow(true, true, engine.settings.gain("music"), delta)
	frame += 1
