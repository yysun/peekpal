# Compare consecutive frames of the real chase camera through a burst of tools.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var scene = host.view
	seed(42)
	scene.awake_to = 1.0
	var data := {"turn":"test","app":"codex","kind":"command","tool":"test","ok":true}
	scene.act.receive("turn.started", data)
	var first = scene.pilot("test")
	var labels = func(): return first.get_children().filter(func(n): return n is Label3D and n.text == "go!" and not n.is_queued_for_deletion())
	var opening = labels.call()
	scene.act.receive("user.followup",data)
	var followup = labels.call()
	if opening.size() != 1 or followup.size() != 1 or opening[0] == followup[0]:
		quit(2)
		return
	scene.act.receive("user.words", {"turn":"test","app":"codex","text":"Show my words"})
	var cues = first.get_children().filter(func(n): return n is Label3D and n.has_meta("cue") and not n.is_queued_for_deletion())
	if cues.size() != 1 or cues[0].text != "Show my words" or not labels.call().is_empty():
		quit(3)
		return
	var moves := []
	var inside := true
	var zoom := 0.0
	var roll := 0.0
	var travel := 0.0
	for frame in 420:
		var fov: float = scene.eye.fov
		var prev: Quaternion = scene.eye.global_basis.get_rotation_quaternion()
		var pos: Vector2 = scene.eye.unproject_position(scene.star.position)
		if frame in [120,121,180,181,245,250,315,360]:
			data.ok = frame != 245
			scene.act.receive("tool.finished", data)
		scene._process(1.0 / 30.0)
		var plane = scene.star
		if plane.stunt != "":
			if not moves.has(plane.stunt): moves.append(plane.stunt)
			for point in [Vector3.LEFT * 2.35, Vector3.RIGHT * 2.35, Vector3.FORWARD * 1.8, Vector3.BACK * 1.8]:
				inside = inside and scene.eye.is_position_in_frustum(plane.body.to_global(point))
		if frame < 1: continue
		zoom = maxf(zoom, absf(scene.eye.fov - fov))
		roll = maxf(roll, rad_to_deg(prev.angle_to(scene.eye.global_basis.get_rotation_quaternion())))
		travel = maxf(travel, pos.distance_to(scene.eye.unproject_position(scene.star.position)) / root.get_visible_rect().size.y)
	print("Peak per frame: FOV %.2f deg, rotation %.2f deg, movement %.2f%% of height" % [zoom, roll, travel * 100])
	print("Stunts ", moves, " inside camera: ", inside)
	quit(0 if inside and moves == ["waggle", "barrel", "loop"] and scene.star.stunt == "" and zoom < 0.1 and roll < 3 and travel < 0.01 else 1)
