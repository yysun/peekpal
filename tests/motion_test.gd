# Compare consecutive frames of the real chase camera through a burst of tools.
extends SceneTree
const Solid := preload("res://common/solid_text.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var scene = host.view
	seed(42)
	scene.awake_to = 1.0
	# Measure a single aircraft through the burst. city_test covers changes of lead.
	var source: String = scene.star.app
	var data := {"turn":"test","app":source,"kind":"command","tool":"test","ok":true}
	scene.act.receive("turn.started", data)
	var first = scene.pilot("test")
	var labels = func(): return first.get_children().filter(func(n): return n is Solid and n.text == "go!" and not n.is_queued_for_deletion())
	var opening = labels.call()
	scene.act.receive("user.followup",data)
	var followup = labels.call()
	if not opening.is_empty() or not followup.is_empty():
		quit(2)
		return
	host.settings.write("labels", true)
	host.settings.write("messages", "echo")
	host.receive("user.words", {"turn":"test","app":source,"text":"Hidden words"})
	if not labels.call().is_empty(): quit(3); return
	host.settings.write("messages", "on")
	host.receive("user.words", {"turn":"test","app":source,"text":"Show my words"})
	var cues = first.get_children().filter(func(n): return n is Solid and n.has_meta("cue") and not n.is_queued_for_deletion())
	if not cues.is_empty():
		quit(3)
		return
	for long_text in ["Paint the wings and check the tail. ".repeat(5), "W".repeat(160), "飞机".repeat(80)]:
		var lines = scene.pops.cue_lines(long_text, 0.33).split("\n")
		if lines.size() != 2 or not lines[1].ends_with("…"): print(lines); quit(43); return
		for row in lines:
			if scene.pops.bold.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, Solid.EM).x * 0.33 / Solid.EM > 10.01: quit(44); return
	if not signs(scene, first) or not line(scene): return
	var moves := []
	var inside := true
	var zoom := 0.0
	var roll := 0.0
	var travel := 0.0
	for frame in 420:
		var fov: float = scene.eye.fov
		var prev: Quaternion = scene.eye.global_basis.get_rotation_quaternion()
		var pos: Vector2 = scene.eye.unproject_position(scene.star.position)
		if frame in [120,121,180,181,245,250,280]:
			data.ok = frame != 245
			scene.act.receive("tool.finished", data)
		# Commands roll once. A long turn ends in a loop.
		if frame == 299:
			if moves != ["waggle", "barrel"]: print("Before the end ", moves); quit(57); return
			scene.act.receive("turn.finished", data.merged({"outcome":"completed","total":{"elapsedMs":61000,"tools":{"finished":7}}}))
		if scene.star.turn == null and scene.star.stunt == "loop": # The next turn does not cut it short.
			scene.act.receive("turn.started", data)
			scene.star.pending = ""
		scene._process(1.0 / 30.0)
		var plane = scene.star
		if frame == 9 and (not scene.wind.visible or scene.wind.multimesh.visible_instance_count != 4):
			print("Missing work start burst")
			quit(55)
			return
		if frame >= 24 and frame < 120 and scene.wind.visible:
			print("Work streaks persisted after acceleration")
			quit(56)
			return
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
	var code := 0 if inside and moves == ["waggle", "barrel", "loop"] and scene.star.stunt == "" and zoom < 0.1 and roll < 3 and travel < 0.01 else 1
	if code == 0:
		# The phone still uses the shared solid lettering above the aircraft.
		cues = [scene.pops.cue(first, "Show my words again")]
		if not looks(scene, cues[-1]): quit(27); return
		first.bank = 0.8
		scene._process(0.02)
		for l in [cues[-1], first.tool_text]:
			l.scale = Vector3.ONE; l.text = "Bank"; l._process(0.0)
			first.stunt = ""
			for i in 12: first.bank = 0.8; first.step(0.02, 1.0, true, null, first.Modes.IDLE)
			l._process(0.0)
			if absf(l.lean) < 0.4 or absf(angle_difference(l.lean, first.body.rotation.z)) > 0.15: quit(28); return
		if not balloon_click(scene): quit(46); return
		if not manual_moves(host): quit(45); return
		if not headlines(host) or not ship(host) or not fades(host): return
	quit(code)

# A message sends light across the headline. Below a plane hang tool labels, long enough to read.
func signs(scene, plane) -> bool:
	var step := func(seconds: float): plane.signs(seconds)
	var tool := func(event: String, id: String, label := ""):
		var d := {"turn":"test","app":plane.app,"kind":"tool","tool":id,"ok":true}
		if label != "": d.label = label
		scene.react(event, d)
		plane.signs(0.0)
	scene.client.headlines["test"] = "Painting the wings"
	scene._process(0.0)
	if plane.heard != "Painting the wings" or plane.tool_text.text != "": quit(4); return false
	scene.display_headline("Painting day")
	var head: Dictionary = scene.pops.heads[-1]
	scene._process(0.1)
	head.age = 5.0
	if head.beam != INF: quit(10); return false # The same message again is no news.
	scene.client.headlines["test"] = "Painting the tail"
	scene._process(0.1)
	if head.beam > 0.2 or scene.pops.heads[-1].root != head.root: quit(11); return false
	scene.display_headline("")
	tool.call("tool.started", "a", "Mix the paint")
	tool.call("tool.started", "b") # Nothing to say, so the last label stays.
	step.call(0.5)
	if plane.tool_text.text != "Mix the paint": quit(5); return false
	tool.call("tool.started", "c", "Dry the paint")
	step.call(5.0)
	if plane.tool_text.text != "Mix the paint": quit(12); return false # Sent together, they run in turn.
	tool.call("tool.finished", "a", "Mix the paint")
	step.call(1.0)
	step.call(9.0)
	if plane.tool_text.text != "Dry the paint" or plane.tool_text.alpha < 1.0: quit(6); return false
	tool.call("tool.finished", "c", "Dry the paint")
	step.call(1.0)
	if plane.tool_text.text == "": quit(7); return false
	step.call(3.0)
	tool.call("tool.finished", "d", "make wings") # Codex names a tool only at the end.
	if plane.tool_text.text != "make wings": quit(8); return false
	tool.call("tool.started", "lost", "Read a large picture") # Its result never comes.
	step.call(5.0)
	scene.react("model.replied", {"turn":"test","app":"claude","tokens":{"thinking":null}})
	tool.call("tool.started", "next", "Dry the paint")
	step.call(2.0)
	if plane.tool_text.text != "Dry the paint": quit(13); return false
	tool.call("tool.finished", "next", "Dry the paint")
	scene.client.headlines.clear()
	plane.signs(4.0)
	if plane.tool_text.text != "": quit(9); return false
	return true

# Living Type shows the tool or file below the headline, and the top line stays.
func line(scene) -> bool:
	var act = load("res://common/activity.gd").new()
	act.font = scene.thin
	root.add_child(act)
	var d := {"turn":"one","app":"claude","kind":"edit","tool":"a","label":"wings.md"}
	act.receive("tool.started", d)
	act._process(0.1)
	if act.tool.text != "": quit(14); return false # Plane and Kart do not ask for it.
	act.tells = true
	act._process(0.1)
	if act.tool.text != "editing wings.md" or act.tool.modulate.a < 1.0: quit(15); return false
	d.ok = true
	act.receive("tool.finished", d)
	d.tool = "b"; d.kind = "command"; d.label = "Paint ".repeat(10)
	act.receive("plan.changed", {"turn":"one","app":"claude","steps":[{"text":"Dry the wings ".repeat(6),"state":"current"}]})
	act.receive("tool.started", d)
	act.under = 438.0
	for i in 45: act._process(0.1)
	if not act.tool.text.begins_with("Paint") or act.step.text == "": quit(16); return false # One row, for the newest.
	if absf(act.tool.position.y - act.under) > 1.0: quit(17); return false
	if not act.status.visible or not act.meter.visible or not act.step.visible: quit(19); return false
	# They start from the top: the headline, then the tool.
	act.receive("model.replied", {"turn":"one","app":"claude","tokens":{"thinking":null}})
	act.wait = 0.9
	act.receive("tool.started", {"turn":"one","app":"claude","kind":"edit","tool":"c","label":"tail.md"})
	act._process(0.0)
	if act.tool.text != "editing tail.md" or act.tool.material.get_shader_parameter("born") < act.clock + 0.5: quit(31); return false
	act.wait = 0.0
	act._process(8.0)
	for i in 20: act._process(0.1)
	if absf(act.tool.position.y - act.under) > 1.0: quit(20); return false
	act.free()
	return true

func headlines(host) -> bool:
	host.clear_delivery()
	host.speech.cancel()
	var send := func(event: String, turn: String, more := {}):
		var data := {"turn":turn,"session":1,"app":"codex"}
		data.merge(more)
		host.client.dispatch({"state":"watching","count":1,"events":[{"event":event,"data":data}]})
	var heads = host.view.pops.heads
	var finish := func():
		host.view.check_headline = false
		heads[-1].age = 12.0
		host.advance_delivery()
	var done := {"outcome":"completed","total":{"elapsedMs":1000,"tools":{"finished":0}}}
	send.call("turn.started", "old")
	send.call("progress", "old", {"text":"Old progress"})
	send.call("turn.started", "new")
	send.call("user.words", "new", {"text":"Change the wings"})
	if heads.is_empty() or not heads[-1].name.ends_with("Old progress"): quit(45); return false
	send.call("turn.finished", "old", done)
	send.call("progress", "new", {"text":"Fresh progress"})
	if heads[-1].name != "Old progress": quit(52); return false
	finish.call()
	if heads[-1].name != "Change the wings": quit(53); return false
	finish.call()
	if heads.is_empty() or heads[-1].name != "Fresh progress": quit(46); return false
	send.call("user.followup", "new")
	if heads.is_empty() or heads[-1].name != "Fresh progress": quit(47); return false
	send.call("progress", "new", {"text":"Wings updated"})
	send.call("turn.finished", "new", done)
	finish.call()
	if heads.is_empty() or heads[-1].name != "Wings updated": quit(48); return false
	finish.call()
	host.narrator.model = "test"
	host.narrator.asked_at = Time.get_ticks_msec()
	host.narrator.story.headline = "Old story"
	host.narrator.story.streams.assign([{"name":"Wings","changed":"Painted","open":""}])
	host.display_live()
	if heads[-1].parts.get_child_count() == 0: quit(51); return false
	send.call("turn.started", "story")
	send.call("user.words", "story", {"text":"Check the tail"})
	if heads.is_empty() or heads[-1].name != "Check the tail" or heads[-1].parts.get_child_count() == 0: quit(49); return false
	host.narrator.asked_at = Time.get_ticks_msec() + 1
	host.narrator.story.headline = "Fresh story"
	host.narrator.summary_queued.emit()
	host.narrator.changed.emit()
	finish.call()
	if heads.is_empty() or heads[-1].name != "Fresh story" or heads[-1].parts.get_child_count() == 0: quit(50); return false
	finish.call()
	host.narrator.model = ""
	host.narrator.reset()
	send.call("turn.finished", "story", done)
	return true

# In Voyage the message uses the headline. Only the tool follows the ship.
func ship(host) -> bool:
	host.select_view("voyage")
	var view = host.view
	host.receive("user.followup", {"turn":"one","app":"claude"})
	view._process(0.1)
	host.settings.write("messages", "echo")
	host.receive("user.words", {"turn":"one","app":"claude","text":"Dry the paint"})
	if host.receipt != "" or view.below.text != "": quit(40); return false
	host.settings.write("messages", "on")
	host.receive("user.words", {"turn":"one","app":"claude","text":"Dry the paint"})
	host.receive("tool.started", {"turn":"one","app":"claude","kind":"edit","tool":"a","label":"wings.md"})
	view._process(0.1)
	view.act._process(0.1)
	view._process(0.1)
	view.below._process(0.0)
	var at = func(where: Vector3) -> float: return view.eye.unproject_position(where).y
	if view.road.headline().get("story",{}).get("head") != "Dry the paint" or view.below.text != "editing wings.md" or not view.below.visible: quit(21); return false
	if at.call(view.below.global_position) <= at.call(view.ship.position): quit(22); return false
	if view.below.mesh.depth <= 0.0 or not view.below.mesh is TextMesh: quit(25); return false
	if view.act.tool.text != "": quit(23); return false
	if view.mast.basis.x.angle_to(view.ship.basis.x) > 0.01 or view.below.global_basis.x.angle_to(view.ship.global_basis.x) > 0.02: quit(29); return false
	host.settings.write("messages","off")
	if not view.road.headline().is_empty(): quit(24); return false
	host.settings.write("messages","on")
	return true

# The letters are things in the scene: dragging shows their side while they stay readable, and scrolling makes them grow and shrink.
func looks(view, sign) -> bool:
	var see := func() -> Array:
		for i in 20:
			view._process(0.05)
		sign.scale = Vector3.ONE
		sign._process(0.0)
		var at: Vector3 = sign.global_position; var to: Vector3 = (view.eye.global_position - at).normalized()
		return [rad_to_deg(sign.global_basis.z.normalized().angle_to(to)), view.eye.unproject_position(at).distance_to(view.eye.unproject_position(at + view.eye.global_basis.x * sign.global_basis.get_scale().x))]
	var start: Array = see.call()
	var drag := InputEventMouseMotion.new(); drag.button_mask = MOUSE_BUTTON_MASK_LEFT; drag.relative = Vector2(-240, 0)
	view.eye._unhandled_input(drag)
	var turned: Array = see.call()
	var wheel := InputEventMouseButton.new(); wheel.pressed = true; wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	for i in 6: view.eye._unhandled_input(wheel)
	var far: Array = see.call()
	view.eye.home()
	for i in 40: view._process(0.05)
	sign._process(0.0)
	print("Letters: %.0f deg off, dragged %.0f, size %.0f then %.0f zoomed out" % [start[0], turned[0], turned[1], far[1]])
	return start[0] < 25.0 and turned[0] > start[0] + 15.0 and turned[0] < 65.0 and far[1] < turned[1] * 0.75

# In Living Type your message is the headline, until something newer is said.
func fades(host) -> bool:
	host.select_view("live-type")
	var tell := func(event: String, session: int, turn: String, more := {}):
		var d := {"turn":turn,"session":session,"app":"claude"}; d.merge(more)
		host.client.dispatch({"state":"watching","count":2,"events":[{"event":event,"data":d}]})
	var over := {"outcome":"completed","total":{"elapsedMs":1000,"tools":{"finished":0}}}
	var finish := func():
		host.view.queue.clear()
		host.view.asked_story = ""
		host.advance_delivery()
	var shown := func(text: String) -> bool: return text in host.view.live_story
	tell.call("turn.started", 3, "z") # Someone else works all the time.
	tell.call("turn.started", 1, "a")
	if shown.call("go!"): quit(39); return false # Only words take this place.
	tell.call("user.words", 1, "a", {"text":"Dry the old paint"})
	if not shown.call("Dry the old paint") or host.view.asked_story == "": quit(41); return false
	tell.call("progress", 1, "a", {"text":"The old paint is dry"})
	# The answer waits until your message has been drawn.
	if host.headlines.size() != 1 or not "The old paint is dry" in host.headlines[0].text or not "Dry the" in host.view.queue[0]: quit(32); return false
	finish.call()
	tell.call("turn.finished", 1, "a", over)
	tell.call("turn.started", 2, "b") # Another session does not make it old.
	if not shown.call("The old paint is dry"): quit(33); return false
	tell.call("progress", 2, "b", {"text":"Folding the paper"})
	tell.call("turn.started", 1, "c")
	tell.call("user.words", 1, "c", {"text":"Now the tail"})
	tell.call("turn.finished", 3, "z", over) # Old words, shown again without a new one, wait behind yours.
	finish.call()
	if not shown.call("Folding the paper"): quit(53); return false
	finish.call()
	if not shown.call("Now the tail"): quit(34); return false
	tell.call("progress", 1, "c", {"text":"Mixing the new paint"})
	finish.call()
	if not shown.call("Mixing the new paint"): quit(35); return false
	tell.call("turn.finished", 1, "c", over)
	finish.call()
	# With a model on, a story asked for before the message is still old. The topics stay.
	host.narrator.model = "test"; host.narrator.story.headline = "Story"; host.narrator.story.streams.assign([{"name":"Wings","changed":"Painted","open":""}]); host.narrator.asked_at = 1
	tell.call("turn.started", 1, "d")
	host.display_live()
	if not shown.call("Story"): quit(36); return false
	tell.call("turn.started", 2, "e")
	if not shown.call("Story"): quit(42); return false
	tell.call("user.words", 2, "e", {"text":"Now the clouds"})
	host.display_live()
	if shown.call("Story") or not shown.call("Now the clouds") or not shown.call("Painted"): quit(37); return false
	host.narrator.asked_at = Time.get_ticks_msec() + 1
	finish.call()
	host.display_live()
	if not shown.call("Story"): quit(38); return false
	host.narrator.model = ""; host.narrator.reset()
	return true

func click_at(point: Vector2, drag := Vector2.ZERO, device := 0, twice := false) -> void:
	for down in [true, false]:
		var button := InputEventMouseButton.new()
		button.device = device
		button.position = point if down else point + drag
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = down
		button.double_click = down and twice
		root.push_input(button, true)

func balloon_click(scene) -> bool:
	var live = scene.live
	for lines in [10, 250]: live.balloon(lines, scene.star)
	var first = live.balloons[0]
	var second = live.balloons[1]
	first.node.scale = Vector3.ONE
	second.node.scale = Vector3.ONE * second.size
	var point: Vector2 = scene.eye.unproject_position(first.bag.to_global(Vector3.UP * 3.0))
	click_at(point, Vector2(30, 0))
	if live.balloons.size() != 2 or scene.cues.players.pop.playing: return false
	click_at(point)
	if not first.node.is_queued_for_deletion() or not scene.cues.players.pop.playing: return false
	# The second half of a double click does nothing more.
	click_at(point, Vector2.ZERO, 0, true)
	if scene.star.requested or not live.gift.is_empty(): return false
	if live.balloons != [second] or scene.earth.stops != [second.node.position]: return false
	if second.plane != scene.star or scene.star.requested: return false
	# A marker can also be popped after the plane has passed.
	second.plane = null
	click_at(scene.eye.unproject_position(second.bag.to_global(Vector3.UP * 3.0)))
	return live.balloons.is_empty() and scene.earth.stops.is_empty()

func manual_moves(host) -> bool:
	var scene = host.view
	var plane = scene.star
	var sparkles := []
	plane.body.child_entered_tree.connect(func(n):
		if n is CPUParticles3D: sparkles.append(signf(n.position.x)))
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	var wing: Vector2 = scene.eye.unproject_position(plane.body.to_global(Vector3(1.8, -0.12, -0.35)))
	click_at(wing, Vector2(30, 0))
	click_at(Vector2(10, 10))
	click_at(wing, Vector2(40, 0), InputEvent.DEVICE_ID_EMULATION)
	if plane.requested: return false
	click_at(wing, Vector2(20, 0), InputEvent.DEVICE_ID_EMULATION)
	if not plane.requested: return false
	plane.requested = false
	scene.act.receive("turn.started", {"turn":"wingman", "app":"codex"})
	var other = scene.pilot("wingman")
	other.cooldown = 10.0
	click_at(wing)
	var seen := []
	# All but the two that tell what happened in a turn.
	var total: int = scene.show_moves.DURATION.size() - scene.show_moves.SIGNALS.size()
	for i in total:
		scene._process(0.01)
		var move: String = plane.stunt
		# Two active turns raise the music without starting the show.
		if scene.airshow or scene.music.target != scene.music.AIRSHOW: return false
		print("Manual ", i, " ", move)
		if not scene.show_moves.DURATION.has(move) or move in scene.show_moves.SIGNALS or seen.has(move): return false
		seen.append(move)
		if i == 0:
			var labels = plane.get_children().filter(func(n): return n is Solid and n.has_meta("cue") and not n.is_queued_for_deletion())
			if labels.size() != 1 or labels[0].text != move.replace("_", " ") + "!" or labels[0].over != plane.body: return false
			if other.stunt != "": return false
		elif other.stunt != move or other.elapsed != plane.elapsed: return false
		if i + 1 < total: root.push_input(space, true)
		for frame in 160:
			scene._process(1.0 / 30.0)
			if i == 0:
				if other.stunt != "": return false
			elif other.stunt != plane.stunt or other.elapsed != plane.elapsed: return false
			for point in [Vector3.LEFT * 2.35, Vector3.RIGHT * 2.35, Vector3.FORWARD * 1.8, Vector3.BACK * 1.8]:
				if not scene.eye.is_position_in_frustum(plane.body.to_global(point)):
					print("Clipped ", move, " frame ", frame, " point ", point)
					return false
			if plane.stunt == "": break
		if plane.stunt != "" or not plane.body.position.is_zero_approx(): return false
	var last_move = seen.back()
	# Continue a solo through two queued clicks. Never spend the same move twice.
	seen.clear()
	other.pending = "" # Its waggle from the start of the turn.
	for i in 3:
		if i == 0: click_at(scene.eye.unproject_position(plane.body.global_position))
		scene._process(0.01)
		if plane.combo != i + 1 or plane.stunt in seen or (i == 0 and plane.stunt == last_move): return false
		if i == 1 and not plane.stunt in scene.show_moves.TWISTS: return false
		if i == 2 and not plane.stunt in scene.show_moves.FINISHES: return false
		# The wingman copies the big finish, and only that. Each whistle is higher.
		if other.stunt != (plane.stunt if i == 2 else "") or (i == 2 and absf(other.elapsed - plane.elapsed) > 0.011): return false
		if not is_equal_approx(scene.whistle, pow(2.0, i / 6.0)): return false
		seen.append(plane.stunt)
		if i < 2: click_at(scene.eye.unproject_position(plane.body.global_position))
		for frame in 60:
			scene._process(0.1)
			if plane.stunt == "": break
	if plane.combo != 0 or scene.show_moves.remaining.size() != scene.show_moves.DURATION.size() - 3: return false
	# A command milestone goes between two moves without ending the chain.
	plane.requested = true
	scene._process(0.01)
	plane.requested = true
	plane.perform("loop")
	var chain := []
	for frame in 300:
		var before: String = plane.stunt
		scene._process(0.1)
		if plane.stunt != "" and plane.stunt != before: chain.append([plane.stunt == "loop", plane.combo])
		if chain.size() == 2 and plane.stunt == "": break
	if chain != [[true, 1], [false, 2]] or plane.stunt != "" or plane.combo != 0:
		print("Chain around a milestone ", chain)
		return false
	# Two active turns can select Airshow music, but only Q boosts the flight.
	if not is_equal_approx(plane.speed, 6.2) or absf(scene.eye.fov - 66.0) > 0.01: return false
	if scene.wind.visible: return false # Steady work.
	total = scene.show_moves.DURATION.size() # The airshow has them all.
	var queue := InputEventKey.new()
	queue.keycode = KEY_Q
	queue.pressed = true
	root.push_input(queue, true)
	var airflow_time := 0.0
	seen.clear()
	for i in total:
		if i > 0:
			for frame in 15:
				scene._process(0.1)
				if scene.wind.visible or plane.stunt != "" or other.stunt != "" or scene.queued_stunts != total - i: return false
				if scene.music.target != scene.music.AIRSHOW: return false
		scene._process(0.01)
		if scene.music.target != scene.music.AIRSHOW: return false
		if scene.queued_stunts != total - i - 1 or plane.stunt in seen: return false
		if plane.stunt != other.stunt or not scene.show_moves.DURATION.has(plane.stunt): return false
		var names = plane.get_children().filter(func(n): return n is Solid and n.has_meta("cue") and not n.is_queued_for_deletion())
		if names.size() != 1 or names[0].text != plane.stunt.replace("_", " ") + "!" or names[0].over != plane.body: return false
		if other.get_children().any(func(n): return n is Solid and n.over == other.body and not n.is_queued_for_deletion()): return false
		seen.append(plane.stunt)
		var seconds: float = scene.show_moves.DURATION[plane.stunt]
		for frame in 60:
			scene._process(0.1)
			if plane.stunt != other.stunt: return false
			if scene.wind.visible:
				airflow_time += 0.1
				if i > 0 and not scene.wind.BURSTS.descents.has(plane.stunt): return false
				if scene.wind.multimesh.visible_instance_count != 8 or scene.wind.ink.albedo_color.a > 0.301: return false
				# Streaks follow the body independently of the chase camera.
				var relative: Transform3D = plane.body.global_transform.affine_inverse() * scene.wind.global_transform
				if relative.origin.distance_to(Vector3(0, 0, -4.5)) > 0.001 or not relative.basis.is_equal_approx(Basis.IDENTITY): return false
			if i == 0 and frame == 4:
				if scene.streaks.visible: return false # Show launch alone is not a dive.
				if not scene.wind.visible or not is_equal_approx(scene.wind.ink.albedo_color.a, 0.30): return false
			if i == 1 and frame == 0:
				if not is_equal_approx(plane.speed, 9.3) or absf(scene.eye.fov - 69.0) > 0.01: return false
				if scene.wind.visible: return false
				if plane.now.propeller <= 31.0 or plane.now.engine <= 1.0 or plane.profile != other.profile: return false
			if plane.stunt == "":
				var actual := 0.01 + (frame + 1) * 0.1
				if actual < seconds - 0.001 or actual > seconds + 0.101: return false
				break
		if plane.stunt != "": return false
		if sparkles.size() != (2 if i == total - 1 else 0): return false
	if sparkles != [-1.0, 1.0]: return false
	print("Seconds of airflow in the full show: ", airflow_time)
	if airflow_time <= 1.2 or airflow_time >= 8.0: return false
	if scene.airshow or scene.music.target != scene.music.AIRSHOW: return false
	# Cancel during level flight. Restarting must not inherit the old pause.
	root.push_input(queue, true)
	scene._process(0.01)
	for frame in 60:
		scene._process(0.1)
		if plane.stunt == "": break
	scene._process(0.2)
	if plane.stunt != "" or scene.queued_stunts != total - 1: return false
	root.push_input(queue, true)
	scene._process(0.01)
	if scene.airshow or scene.queued_stunts != 0 or scene.music.target != scene.music.AIRSHOW: return false
	if sparkles.size() != 2: return false # Canceling the show skips the finale.
	root.push_input(queue, true)
	scene._process(0.01)
	var active: String = plane.stunt
	root.push_input(queue, true)
	scene._process(0.01)
	if scene.airshow or scene.music.target != scene.music.AIRSHOW: return false
	if scene.queued_stunts != 0 or active == "" or plane.stunt != active: return false
	root.push_input(queue, true)
	var was_up: bool = host.client.up
	host.client.up = true
	host.replay.playing = true
	host.replay.switch_view.emit(true)
	root.push_input(space, true)
	root.push_input(queue, true)
	if not host.replay.paused or scene.queued_stunts != 0: return false
	host.replay.go_live()
	host.client.up = was_up
	root.push_input(space, true)
	return scene.queued_stunts == 1
