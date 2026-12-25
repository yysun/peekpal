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
	scene.city.zone = "UTC" # No city, so only a location counts.
	scene.awake = 1.0
	scene.awake_to = 1.0
	for bad in ["", "denied", "91 0", "0 -181", "bad 1"]:
		if City.destination(bad) != Vector3.ZERO: quit(1); return
	scene.idle = 91
	scene._process(0.1)
	if not scene.city.idle or earth.city != Vector3.ZERO: quit(2); return
	var city := City.destination("43.7 -79.4")
	if not city.is_equal_approx(earth.spot(43.7, -79.4)): quit(3); return
	for point in [city, -earth.at(plane.s).normalized(), Vector3.UP, Vector3.DOWN]:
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
		if not scene.marker.visible: quit(10); return
	scene.display_headline("Work resumed")
	scene._process(0.1)
	if earth.city != Vector3.ZERO or scene.marker.visible or scene.city.idle: quit(5); return
	# A new idle period with no fix still shows the globe and keeps flying.
	scene.idle = 91
	var start: float = plane.s
	for i in 80: scene._process(0.1)
	if scene.away < 0.95 or plane.s <= start or scene.marker.visible or earth.city != Vector3.ZERO: quit(11); return
	# Without a fix, the time zone gives idle flight its city.
	scene.display_headline("Work resumed")
	scene._process(0.1)
	scene.city.zone = "Tokyo Standard Time"
	scene.idle = 91
	for i in 80: scene._process(0.1)
	if earth.city != earth.spot(35.6, 139.7) or scene.marker.text != "●  Tokyo" or not scene.marker.visible: quit(12); return
	scene.switch_view(true)
	scene.idle = 100
	scene._process(0.1)
	if scene.city.idle: quit(6); return
	print("idle flight passed")
	quit()
