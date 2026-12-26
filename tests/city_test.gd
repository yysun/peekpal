# No device permission or real coordinates are needed for the flight test.
extends SceneTree
const City := preload("res://plane/city.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var scene = host.view
	var earth = scene.earth
	var plane = scene.star
	# A dense region on the globe, then a close pass with the same camera axis.
	var marks = scene.cities
	var paris := City.Earth.spot(48.9, 2.4)
	var original: Transform3D = scene.eye.transform
	scene.city.given = ["Paris", 48.9, 2.4]
	scene.city.reset()
	scene.city.update(false)
	for zoom in [1.0, 0.0]:
		scene.eye.look_at_from_position(paris * (792 if zoom else 245), Vector3.ZERO, Vector3.UP)
		marks.place(scene.eye, scene.city, zoom, false)
		if not marks.home_visible or marks.home_name != "Paris" or earth.city != Vector3.ZERO: quit(13); return
		if marks.labels.is_empty() or marks.labels.size() > (5 if zoom else 7) or marks.dots.size() < marks.labels.size(): quit(14); return
		var boxes := [marks.home_box]
		for p in marks.labels:
			var box: Rect2 = marks.labels[p].box
			if p.title == "Paris" or boxes.any(func(other): return box.intersects(other)): quit(15); return
			boxes.append(box)
		marks.place(scene.eye, scene.city, zoom, true)
		if marks.strength >= 1.0: quit(16); return
	scene.eye.look_at_from_position(-paris * 792, Vector3.ZERO, Vector3.UP)
	marks.place(scene.eye, scene.city, 1.0, false)
	if marks.home_visible: quit(17); return
	scene.eye.transform = original
	scene.city.given = []
	scene.city.reset()
	scene.city.zone = "UTC" # No time-zone city.
	scene.awake = 1.0
	scene.awake_to = 1.0
	scene.idle = 29.85
	scene._process(0.1)
	if scene.city.idle or scene.rest > 0.0: return quit(30)
	scene._process(0.1)
	if not scene.city.idle or earth.city != Vector3.ZERO: quit(2); return
	var city := City.Earth.spot(43.7, -79.4)
	for point in [city, -earth.at(plane.s).normalized(), Vector3.UP, Vector3.DOWN]:
		scene.city.idle = true
		scene.city.target = point
		for i in 75:
			scene._process(0.1)
			if earth.city == point: break
		if scene.away < 0.9 or earth.city != point: quit(7); return
		if plane.position.normalized().angle_to(point) > 0.025: quit(8); return
		if plane.tips[0].size() > 1: quit(9); return
		for i in 900: scene._process(0.1)
		var radius: float = earth.at(plane.s).normalized().angle_to(point) * (earth.R + earth.HIGH)
		print("idle orbit ",radius," speed ",plane.speed)
		if absf(radius - earth.ORBIT) > 3.0 or not scene.eye.transform.is_finite(): quit(4); return
		if not scene.cities.home_visible: quit(10); return
	scene.display_headline("Work resumed")
	scene._process(0.1)
	if earth.city != Vector3.ZERO or scene.city.idle: quit(5); return
	# A new idle period without a city still shows the globe and keeps flying.
	scene.idle = 31
	var start: float = plane.s
	for i in 80: scene._process(0.1)
	if scene.away < 0.95 or plane.s <= start or scene.cities.home_visible or earth.city != Vector3.ZERO: quit(11); return
	# The time zone gives idle flight its city.
	scene.display_headline("Work resumed")
	scene._process(0.1)
	scene.city.zone = "Tokyo Standard Time"
	scene.idle = 31
	for i in 80: scene._process(0.1)
	if earth.city != earth.spot(35.6, 139.7) or scene.cities.home_name != "Tokyo" or not scene.cities.home_visible: quit(12); return
	# Fly home brings the roll back into view even from an idle orbit.
	scene.fly_home()
	for i in 20: scene._process(0.1)
	if plane.stunt != "victory_roll" or scene.away > 0.1 or earth.city != scene.city.target: quit(21); return
	scene.fly_home()
	for i in 25: scene._process(0.1)
	if scene.homing or earth.city != Vector3.ZERO or plane.stunt != "": quit(22); return
	# Looking around the idle globe must not pin the camera there when work starts.
	for source in ["codex", "claude"]:
		scene.idle = 31
		for i in 80: scene._process(0.1)
		if scene.away < 0.95: quit(18); return
		scene.eye.turn(Vector2(80, 20))
		host.receive("turn.started", {"turn":source, "app":source})
		for i in 30: scene._process(0.1)
		if scene.star != plane or plane.app != source or plane.tint != scene.TINT[source]: quit(20); return
		if scene.away > 0.02 or scene.eye.moved or scene.city.idle: quit(19); return
		host.receive("turn.finished", {"turn":source, "app":source, "outcome":"completed", "total":{"elapsedMs":3000, "tools":{"finished":0}}})
	scene.switch_view(true)
	scene.idle = 100
	scene._process(0.1)
	if scene.city.idle: quit(6); return
	print("idle flight passed")
	quit()
