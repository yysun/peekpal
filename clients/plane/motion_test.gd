# Compare consecutive frames of the real chase camera through a burst of tools.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	seed(42)
	scene.awake_to = 1.0
	var data := {"turn":"test","app":"claude","kind":"command","tool":"test","ok":true}
	scene.act.receive("turn.started", data)
	var first = scene.pilot("test")
	var labels = func(): return first.get_children().filter(func(n): return n is Label3D and n.text == "go!" and not n.is_queued_for_deletion())
	var opening = labels.call()
	scene.act.receive("user.followup",data)
	var followup = labels.call()
	if opening.size() != 1 or followup.size() != 1 or opening[0] == followup[0]:
		quit(2)
		return
	var moves := []
	var previous := ""
	var inside := true
	var poses := {}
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
			if previous != plane.stunt: moves.append(plane.stunt)
			match plane.stunt:
				"waggle":
					if absf(plane.body.rotation.z + plane.bank) > 0.3: poses.waggle = true
				"barrel":
					if plane.body.basis.y.y < -0.8 and plane.body.position.y > 1.2: poses.barrel = true
				"loop":
					if plane.body.basis.y.y < -0.8 and plane.body.position.y > 3.8: poses.loop = true
			for point in [Vector3.LEFT * 2.35, Vector3.RIGHT * 2.35, Vector3.FORWARD * 1.8, Vector3.BACK * 1.8]:
				inside = inside and scene.eye.is_position_in_frustum(plane.body.to_global(point))
		previous = plane.stunt
		if frame < 1: continue
		zoom = maxf(zoom, absf(scene.eye.fov - fov))
		roll = maxf(roll, rad_to_deg(prev.angle_to(scene.eye.global_basis.get_rotation_quaternion())))
		travel = maxf(travel, pos.distance_to(scene.eye.unproject_position(scene.star.position)) / root.get_visible_rect().size.y)
	print("Peak per frame: FOV %.2f deg, rotation %.2f deg, movement %.2f%% of height" % [zoom, roll, travel * 100])
	print("Stunts ", moves, " inside camera: ", inside)
	var passed: bool = inside and moves == ["waggle", "barrel", "loop"] and poses.size() == 3
	passed = passed and scene.star.stunt == "" and zoom < 0.1 and roll < 3 and travel < 0.01
	data.kind = "edit"
	scene.act.receive("tool.finished", data)
	scene._process(1.0 / 30.0)
	passed = passed and scene.star.stunt == "waggle"
	scene.turn_to(true)
	quit(0 if passed and scene.star.stunt == "" and scene.star.pending == "" else 1)
