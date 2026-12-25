# H flies the planes to the user's city without a jump, circles it while work goes on, and H again lets them go.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func press(repeat := false) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_H
	e.pressed = true
	e.echo = repeat
	root.push_input(e, true)

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var scene = host.view
	var earth = scene.earth
	scene.awake = 1.0
	scene.awake_to = 1.0
	# No location: say so and keep flying.
	press()
	scene._process(0.03)
	if scene.homing or earth.city != Vector3.ZERO or not scene.foot.text.begins_with("Cannot find your city"): quit(1); return
	for id in ["one", "two", "three"]: scene.act.receive("turn.started", {"turn": id, "app": "codex"})
	for i in 200: scene._process(0.03)
	for toward in [0.02, 0.5, 1.5, 3.1]:
		var plane = scene.star
		var here: Vector3 = earth.at(plane.s).normalized()
		var point: Vector3 = here.rotated(earth.frame(plane.s).y.cross(Vector3(0.3, 0.8, 0.5)).normalized(), toward).normalized()
		scene.city.idle = true
		scene.city.target = point
		press()
		press(true)
		if not scene.homing: quit(2); return
		var seconds := 0.0
		var top := 0.0
		var most := 0.0
		while seconds < 90.0:
			var before: Array = scene.planes.map(func(p): return p.position)
			scene._process(1.0 / 30.0)
			seconds += 1.0 / 30.0
			top = maxf(top, plane.speed)
			for i in before.size(): if scene.planes[i].visible: most = maxf(most, scene.planes[i].position.distance_to(before[i]))
			if absf(earth.at(plane.s).normalized().angle_to(point) * (earth.R + earth.HIGH) - earth.ORBIT) < 4.0 and plane.speed < 8.0: break
		print("home from ", toward, " in ", snappedf(seconds, 0.1), " s, top speed ", snappedf(top, 0.1), ", largest step ", snappedf(most, 0.01))
		if seconds >= 90.0: quit(3); return
		if most > 2.0: quit(4); return
		# News and work do not call it away.
		scene.display_headline("Work goes on")
		for i in 900: scene._process(1.0 / 30.0)
		var radius: float = earth.at(plane.s).normalized().angle_to(point) * (earth.R + earth.HIGH)
		if absf(plane.bank) > 0.6: print("bank ", plane.bank); quit(8); return
		if not scene.homing or absf(radius - earth.ORBIT) > 4.0 or not scene.foot.text.contains("flying home"): print("radius ", radius, " ", scene.foot.text); quit(5); return
		press()
		var last: Vector3 = plane.position
		scene._process(1.0 / 30.0)
		if scene.homing or earth.city != Vector3.ZERO or scene.marker.visible or scene.foot.text.contains("home") or plane.position.distance_to(last) > 1.0: quit(6); return
		for i in 300: scene._process(1.0 / 30.0)
	# A replay ends the flight, and H does nothing there.
	scene.city.idle = true
	scene.city.target = Vector3.UP
	press()
	scene.switch_view(true)
	press()
	if scene.homing: quit(7); return
	print("flight home passed")
	quit()
