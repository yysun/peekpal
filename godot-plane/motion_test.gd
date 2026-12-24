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
	var zoom := 0.0
	var roll := 0.0
	var travel := 0.0
	for frame in 420:
		var fov: float = scene.eye.fov
		var prev: Quaternion = scene.star.body.global_basis.get_rotation_quaternion()
		var pos: Vector2 = scene.eye.unproject_position(scene.star.position)
		if frame in [150,151,152,180,245,250,315,360]:
			data.ok = frame != 245
			scene.act.receive("tool.finished", data)
		scene._process(1.0 / 30.0)
		if frame < 140: continue
		zoom = maxf(zoom, absf(scene.eye.fov - fov))
		roll = maxf(roll, rad_to_deg(prev.angle_to(scene.star.body.global_basis.get_rotation_quaternion())))
		travel = maxf(travel, pos.distance_to(scene.eye.unproject_position(scene.star.position)) / root.get_visible_rect().size.y)
	print("Peak per frame: FOV %.2f deg, rotation %.2f deg, movement %.2f%% of height" % [zoom, roll, travel * 100])
	quit(0 if zoom < 0.1 and roll < 3 and travel < 0.01 else 1)
