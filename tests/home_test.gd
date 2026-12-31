# H flies the planes to the user's city without a jump, circles it once and flies on. H again lets them go early.
extends SceneTree
const STEP := 1.0 / 15.0
const City := preload("res://plane/city.gd")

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
	var sparkles := []
	scene.star.body.child_entered_tree.connect(func(n):
		if n is CPUParticles3D: sparkles.append(scene.star.stunt))
	assert(earth.cruise_height == 19.0 and scene.chase_pitch == 0.0)
	# A polygon hole, a mainland, an island and open water.
	for point in [[-29.5,28.3,"Lesotho"], [-25,135,"Australia"], [36,139,"Japan"], [0,-145,""]]:
		var found = scene.Countries.at(earth.spot(point[0],point[1]), earth)
		if found != point[2]:
			print("Unexpected country ", point, " got ", found)
			return quit(39)
	scene.awake = 1.0
	scene.awake_to = 1.0
	# No location: the time zone names a city. Without one of those, H says so and the planes fly on.
	for bad in ["", "UTC", "Etc/UTC", "Nowhere/Else"]: if not City.zone_city(bad).is_empty(): quit(9); return
	var windows := City.zone_city("Tokyo Standard Time")
	if windows != ["Tokyo", 35.6, 139.7]: print(windows); quit(10); return
	for known in load("res://plane/zones.gd").CITIES.values():
		if known.size() != 3 or absf(known[1]) > 90 or absf(known[2]) > 180: quit(11); return
	if OS.get_name() != "Windows":
		for one in [["America/Toronto", "Toronto", 43.65, -79.38], ["America/Argentina/Buenos_Aires", "Buenos Aires", -34.6, -58.45], ["Asia/Calcutta", "Kolkata", 22.53, 88.37]]:
			var found := City.zone_city(one[0])
			if found.is_empty() or found[0] != one[1] or absf(found[1] - one[2]) > 0.02 or absf(found[2] - one[3]) > 0.02: print(found); quit(12); return
	scene.city.zone = "UTC"
	press()
	scene._process(0.03)
	if scene.homing or scene.star.stunt != "" or earth.city != Vector3.ZERO or not scene.foot.text.begins_with("Choose a home city"): quit(1); return
	scene.city.zone = "Tokyo Standard Time" if OS.get_name() == "Windows" else "Asia/Tokyo"
	scene._process(0.03)
	if scene.home_warning > 0.0 or scene.foot.text.contains("Choose a home city") or scene.homing: return quit(48)
	scene.city.zone = "UTC"
	press()
	for i in 80: scene._process(STEP)
	if scene.home_warning > 0.0 or scene.foot.text.contains("Choose a home city"): return quit(49)
	if not sparkles.is_empty(): return quit(65) # No destination, no departure.
	scene.city.zone = ""
	var here_zone := City.zone_city(City.system_zone())
	print("system zone city ", here_zone)
	press()
	scene._process(0.03)
	if not here_zone.is_empty():
		if not scene.homing or scene.star.stunt != "victory_roll" or earth.city != Vector3.ZERO or scene.city.target != City.Earth.spot(here_zone[1], here_zone[2]) or scene.cities.home_name != "" + here_zone[0] or not scene.foot.text.ends_with("Flying home to " + here_zone[0]): quit(13); return
		press()
		scene._process(0.03)
		if scene.city.label != here_zone[0] or earth.city != Vector3.ZERO: quit(14); return
	# After checking the system zone, give the later H restart a city even on UTC runners.
	scene.city.zone = "Tokyo Standard Time"
	# Each moment has its sound once. A turn that was already running, and a replay, stay silent.
	var heard := []
	for player in scene.cues.players.values(): if player.stream == null or player.stream.loop or player.stream.get_length() < 0.2: quit(17); return
	scene.heard.connect(func(kind): heard.append(kind))
	for id in ["one", "two", "three"]: scene.act.receive("turn.started", {"turn": id, "app": "codex"})
	if heard != ["message", "message", "message"]: print("heard ", heard); quit(17); return
	heard.clear()
	var none := {"files": 0, "added": 0, "deleted": 0}
	var news := {"commits": 2, "committed": {"files": 1, "added": 4, "deleted": 0}, "uncommitted": none, "untracked": 0}
	scene.act.receive("git.changed", news)
	if heard != ["commit"]: print("heard ", heard); quit(17); return
	scene.act.receive("git.changed", news.merged({"commits": 0, "committed": none}, true))
	scene.act.receive("turn.started", {"turn": "old", "app": "claude", "total": {"elapsedMs": 9000, "tools": {"finished": 0}}})
	scene.act.receive("turn.finished", {"turn": "old", "app": "claude", "outcome": "completed", "total": {"elapsedMs": 9000, "tools": {"finished": 0}}})
	if heard != ["commit"]: print("heard ", heard); quit(17); return
	for i in 200: scene._process(0.03)
	# Whether each arrival had its fireworks in the picture.
	var fired := []
	scene.heard.connect(func(kind):
		if kind == "arrive": fired.append(scene.live.get_children().any(func(n): return n is CPUParticles3D and n.amount == 64 and scene.eye.is_position_in_frustum(n.position))))
	for toward in [0.02, 0.5, 1.5, 3.1]:
		sparkles.clear()
		var plane = scene.star
		var here: Vector3 = earth.at(plane.s).normalized()
		var point: Vector3 = here.rotated(earth.frame(plane.s).y.cross(Vector3(0.3, 0.8, 0.5)).normalized(), toward).normalized()
		scene.city.flying = true
		scene.city.target = point
		press()
		press(true)
		if not scene.homing or heard.count("home") != 1: quit(2); return
		# An existing move finishes first. All visible planes then roll together.
		if toward == 0.02:
			plane.start_manual("barrel")
			scene._process(STEP)
			if not sparkles.is_empty() or plane.stunt != "barrel" or earth.city != Vector3.ZERO: return quit(40)
		var seconds := 0.0
		var roll_frames := 0
		var turning_at := 0.0
		var arrived := false
		var top := 0.0
		var most := 0.0
		var turn := 0.0
		var middle: Vector2 = root.get_visible_rect().size / 2.0
		while seconds < 90.0:
			var before: Array = scene.planes.map(func(p): return p.position)
			var looked: Quaternion = scene.eye.quaternion
			scene._process(STEP)
			seconds += STEP
			turn = maxf(turn, rad_to_deg(looked.angle_to(scene.eye.quaternion)))
			# The camera turns at once, not only on arrival. Home stays in the middle, or the way to it over the horizon.
			if not scene.facing or (seconds > 1.0 and scene.arrival < 0.25): return quit(63)
			if scene.arrival == 1.0 and seconds > 6.0:
				var there: Vector3 = plane.position + (point - plane.position.normalized() * point.dot(plane.position.normalized())).normalized() * 50.0
				var seen: Vector3 = point * (earth.R + 2.0) if point.angle_to(plane.position) < 0.3 else there
				var off: float = absf(scene.eye.unproject_position(seen).x - middle.x)
				if scene.eye.is_position_behind(seen) or off > 130.0 or not scene.eye.is_position_in_frustum(plane.position): print("home off by ", off, " at ", point.angle_to(plane.position)); return quit(64)
			if scene.lap > 0.0 and not arrived:
				arrived = true
				if scene.cities.lit <= 0.0: return quit(58)
			if plane.stunt == "victory_roll":
				roll_frames += 1
				if earth.city == point and turning_at == 0.0:
					turning_at = plane.elapsed - STEP
				if plane.elapsed >= 1.8 and absf(angle_difference(-plane.bank, plane.body.rotation.z)) > 0.041: return quit(47)
				if earth.city == Vector3.ZERO and scene.lap != 0.0: return quit(41)
				for other in scene.planes:
					if other.visible and (other.stunt != plane.stunt or other.elapsed != plane.elapsed): return quit(42)
			elif earth.city != Vector3.ZERO and roll_frames == 0: return quit(43)
			top = maxf(top, plane.speed)
			for i in before.size(): if scene.planes[i].visible: most = maxf(most, scene.planes[i].position.distance_to(before[i]))
			if plane.stunt == "" and earth.city == point and absf(earth.at(plane.s).normalized().angle_to(point) * (earth.R + earth.cruise_height) - earth.ORBIT) < 4.0 and plane.speed < 8.0: break
		print("home from ", toward, " in ", snappedf(seconds, 0.1), " s, top speed ", snappedf(top, 0.1), ", largest step ", snappedf(most, 0.01))
		# Steering starts at the crest, halfway through the roll.
		if not is_equal_approx(turning_at, 1.8): return quit(46)
		# The last frame levels the plane and clears stunt before we count it.
		if not is_equal_approx((roll_frames + 1) * STEP, scene.show_moves.DURATION.victory_roll):
			print("Victory Roll frames including level flight ", roll_frames + 1)
			return quit(44)
		if not arrived: return quit(55)
		if seconds >= 90.0: quit(3); return
		if most > 3.0: quit(4); return
		if heard.count("home") != 1: print("heard ", heard); quit(17); return
		heard.clear()
		# News and work do not call it away.
		scene.display_headline("Work goes on")
		for i in 300:
			var looked: Quaternion = scene.eye.quaternion
			scene._process(STEP)
			turn = maxf(turn, rad_to_deg(looked.angle_to(scene.eye.quaternion)))
			# The camera has come round: the city is in the middle, with the plane and the headline in the picture.
			if i in [100, 200] and scene.lap > 0.0:
				var town: Vector2 = scene.eye.unproject_position(point * (earth.R + 2.0))
				if town.distance_to(middle) > 60.0 or not scene.cities.home_visible or not scene.eye.is_position_in_frustum(plane.body.global_position) or not scene.eye.is_position_in_frustum(scene.pops.heads[-1].root.position):
					print("city at ", town, " middle ", middle)
					return quit(61)
		print("camera turn ", snappedf(turn, 0.1), " degrees a frame at most")
		if turn > 9.0: print("camera turn ", turn); return quit(62)
		if sparkles != ["victory_roll", "victory_roll"]: return quit(66)
		if fired != [true]: print("fireworks ", fired); return quit(59)
		fired.clear()
		var radius: float = earth.at(plane.s).normalized().angle_to(point) * (earth.R + earth.cruise_height)
		if absf(plane.bank) > 0.6: print("bank ", plane.bank); quit(8); return
		if not scene.homing or absf(radius - earth.ORBIT) > 4.0 or not scene.foot.text.contains("Flying home"): print("radius ", radius, " ", scene.foot.text); quit(5); return
		# Without work it still flies and sounds like it.
		if toward == 3.1:
			for id in ["one", "two", "three"]: scene.act.receive("turn.finished", {"turn": id, "app": "codex", "outcome": "completed", "total": {"elapsedMs": 1000, "tools": {"finished": 0}}})
			for i in 120: scene._process(STEP)
			if scene.act.busy > 0.05 or plane.speed < 4.0 or plane.now.engine < 0.9 or scene.music.target != scene.music.WORKING: print("rests at home ", plane.speed, " ", plane.now.engine); quit(9); return
			# Once around, then on again by itself, and to rest.
			var more := 0.0
			var there: Vector3 = plane.position
			while scene.homing and more < 60.0:
				there = plane.position
				scene._process(STEP)
				more += STEP
			print("flies on after ", snappedf(more, 0.1), " s more")
			if more < 5.0 or more >= 60.0 or plane.position.distance_to(there) > 1.0: quit(15); return
			for i in 300:
				there = plane.position
				scene._process(STEP)
				if plane.position.distance_to(there) > 1.0: quit(15); return
			if scene.cities.lit != 0.0: return quit(60)
			if scene.homing or earth.city != Vector3.ZERO or scene.foot.text.contains("home") or scene.foot.text.contains("Cannot") or plane.speed > 1.2 or scene.music.target != scene.music.IDLE: print("no rest ", plane.speed, " ", scene.foot.text); quit(16); return
			press() # Away again, for the end that H brings below.
			scene._process(STEP)
		press()
		var last: Vector3 = plane.position
		scene._process(STEP)
		if scene.homing or earth.city != Vector3.ZERO or scene.foot.text.contains("home") or plane.position.distance_to(last) > 1.0: quit(6); return
		for i in 100: scene._process(STEP)
	# One whoosh for the whole formation on Space, none for the show on Q.
	heard.clear()
	for key in [KEY_SPACE, KEY_Q, KEY_Q]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		root.push_input(event, true)
		for i in 90: scene._process(STEP)
		if heard != ["whoosh"]: print("stunt sounds ", heard); quit(19); return
	# Fly home during a show leaves the show in control of the choreography.
	scene.city.flying = true
	scene.city.target = Vector3.UP
	scene.airshow = true
	scene.queued_stunts = 2
	sparkles.clear()
	press()
	scene._process(STEP)
	if sparkles.size() != 2 or earth.city != Vector3.UP or scene.queued_stunts != 1: return quit(45)
	press()
	# A replay ends the flight, and H does nothing there.
	scene.city.flying = true
	scene.city.target = Vector3.UP
	press()
	scene.switch_view(true)
	heard.clear()
	scene.react("git.changed", news)
	scene.react("turn.started", {"turn": "replayed", "app": "codex"})
	if not heard.is_empty(): print("replay heard ", heard); quit(18); return
	press()
	if scene.homing: quit(7); return
	print("flight home passed")
	quit()
