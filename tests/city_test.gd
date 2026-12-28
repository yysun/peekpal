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
	var initial_agent = plane.app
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
		if marks.labels.is_empty() or marks.labels.size() > (5 if zoom else 7): quit(14); return
		var boxes := [marks.home_box]
		for p in marks.labels:
			var box: Rect2 = marks.labels[p].box
			if p.title == "Paris" or boxes.any(func(other): return box.intersects(other)): quit(15); return
			boxes.append(box)
		# A country name takes the room of a city. That city fades out on its spot, and the next ones fade in.
		var gone = marks.labels.keys()[0]
		var name_box: Rect2 = marks.labels[gone].box
		marks.place(scene.eye, scene.city, zoom, false, 0.1, [name_box] as Array[Rect2])
		for p in marks.labels:
			if marks.labels[p].box.intersects(name_box): quit(32); return
		if marks.labels.has(gone) or not marks.shown.has(gone) or marks.shown[gone].show <= 0.0 or marks.shown[gone].show >= 1.0: quit(33); return
		for i in 4: marks.place(scene.eye, scene.city, zoom, false, 0.1, [name_box] as Array[Rect2])
		if marks.shown.size() != marks.labels.size() or marks.shown.values().any(func(item): return item.show < 1.0): quit(34); return
		# A plane in front takes the name away at once.
		var hidden = marks.labels.keys()[0]
		var plane_box: Rect2 = marks.labels[hidden].box
		marks.place(scene.eye, scene.city, zoom, false, 0.1, [] as Array[Rect2], [plane_box] as Array[Rect2])
		if marks.shown.has(hidden) or marks.shown.values().any(func(item): return item.box.intersects(plane_box)): quit(36); return
		marks.place(scene.eye, scene.city, zoom, false)
		# The box of a painted name is around its place on the ground.
		var sign := Decal.new()
		sign.set_meta("dir", paris); sign.set_meta("tall", 5.0); sign.set_meta("size", Vector2(6, 2))
		scene.add_child(sign); earth.names.append(sign)
		earth.turn_names(scene.eye, zoom)
		var written: Array[Rect2] = earth.written(scene.eye)
		if not written.any(func(box): return box.has_point(scene.eye.unproject_position(paris * earth.R))): quit(35); return
		earth.names.erase(sign); sign.free()
		marks.place(scene.eye, scene.city, zoom, true)
		if marks.strength >= 1.0: quit(16); return
	# From space the well-known cities come before small ones that are nearer the middle.
	for key in marks.Cities.MAJOR:
		if not marks.CITIES.has(key): quit(37); return
	scene.eye.look_at_from_position(City.Earth.spot(43.0, 10.0) * 792, Vector3.ZERO, Vector3.UP)
	marks.labels.clear()
	marks.place(scene.eye, scene.city, 1.0, false)
	if marks.labels.is_empty() or marks.labels.keys().any(func(p): return not p.major): quit(38); return
	scene.eye.look_at_from_position(-paris * 792, Vector3.ZERO, Vector3.UP)
	marks.place(scene.eye, scene.city, 1.0, false)
	if marks.home_visible: quit(17); return
	scene.eye.transform = original
	scene.city.given = []
	scene.city.reset()
	scene.city.zone = "UTC" # No time-zone city.
	scene.awake = 1.0
	scene.awake_to = 1.0
	# Left alone, the planes stay in free flight and the camera behind them, without a city and with one.
	for zone in ["UTC", "Tokyo Standard Time"]:
		scene.city.zone = zone
		var start: float = plane.s
		for i in 1000:
			scene._process(0.1)
			if scene.away > 0.02 or earth.city != Vector3.ZERO or scene.homing: quit(2); return
		if scene.idle < 90.0 or plane.s <= start or not scene.eye.transform.is_finite(): quit(4); return
	# Zoomed out to the whole Earth, it stays there. Fly home brings the roll back into view.
	scene.eye.zoom(100.0)
	for i in 80: scene._process(0.1)
	if scene.away < 0.95 or earth.city != Vector3.ZERO: quit(11); return
	scene.fly_home()
	for i in 20: scene._process(0.1)
	if plane.stunt != "victory_roll" or scene.away > 0.1 or earth.city != earth.spot(35.6, 139.7) or scene.cities.home_name != "Tokyo": quit(21); return
	scene.fly_home()
	for i in 25: scene._process(0.1)
	if scene.homing or earth.city != Vector3.ZERO or plane.stunt != "": quit(22); return
	# So does new work, also after looking around out there.
	for source in ["codex", "claude", "codex"]:
		scene.eye.zoom(100.0)
		for i in 80: scene._process(0.1)
		if scene.away < 0.95: quit(18); return
		scene.eye.turn(Vector2(80, 20))
		host.receive("turn.started", {"turn":source, "app":source})
		for i in 30: scene._process(0.1)
		if scene.star.app != source or scene.star.tint != scene.TINT[source]: quit(20); return
		if plane.app != initial_agent or plane.tint != scene.TINT[initial_agent]: quit(23); return
		if scene.away > 0.02 or scene.eye.moved: quit(19); return
		host.receive("turn.finished", {"turn":source, "app":source, "outcome":"completed", "total":{"elapsedMs":3000, "tools":{"finished":0}}})
	# Two quick handoffs. Watch the actual camera, including the first wing waggle.
	for source in ["claude", "codex"]:
		var outgoing = scene.star
		host.receive("turn.started", {"turn":source, "app":source})
		var incoming = scene.pilot(source)
		if incoming == outgoing or incoming.app != source or scene.star != outgoing: return quit(24)
		for i in 65:
			var previous: Transform3D = scene.eye.global_transform
			var at: Vector2 = scene.eye.unproject_position(incoming.position)
			scene._process(1.0 / 30)
			if i > 0 and at.distance_to(scene.eye.unproject_position(incoming.position)) > root.get_visible_rect().size.y * 0.025: return quit(31)
			if i < 40 and scene.star != outgoing: return quit(25)
			if previous.origin.distance_to(scene.eye.position) > 1.0 or previous.basis.z.angle_to(scene.eye.basis.z) > deg_to_rad(3.0): return quit(26)
			if incoming.stunt == "waggle":
				for tip in [Vector3.LEFT, Vector3.RIGHT]:
					if not scene.eye.is_position_in_frustum(incoming.body.to_global(tip * 2.35)): return quit(27)
		if scene.star != incoming or incoming.stunt != "waggle" or outgoing.app == source: return quit(28)
		host.receive("turn.finished", {"turn":source, "app":source, "outcome":"completed", "total":{"elapsedMs":2100, "tools":{"finished":0}}})
	# Concurrent work keeps the current lead until its turn finishes.
	for source in ["codex", "claude"]: host.receive("turn.started", {"turn":source, "app":source})
	for i in 120: scene._process(1.0 / 30)
	if scene.star != scene.pilot("codex") or not scene.pilot("claude").visible: return quit(29)
	host.receive("turn.finished", {"turn":"codex", "app":"codex", "outcome":"completed", "total":{"elapsedMs":4000, "tools":{"finished":0}}})
	for i in 120: scene._process(1.0 / 30)
	if scene.star != scene.pilot("claude"): return quit(30)
	scene.switch_view(true)
	print("idle flight passed")
	quit()
