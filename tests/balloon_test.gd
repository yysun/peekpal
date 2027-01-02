# Observe the packaged scene, including commits arriving during a replay.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func click(at: Vector2, twice := false, drag := Vector2.ZERO) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at if down else at + drag
		e.global_position = e.position
		e.pressed = down
		e.double_click = down and twice
		root.push_input(e, true)
		if down and drag != Vector2.ZERO:
			var motion := InputEventMouseMotion.new()
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			motion.position = at + drag
			motion.relative = drag
			root.push_input(motion, true)

func check_changes(view, expected: String) -> bool:
	var sky := Vector2(420, 260)
	click(sky)
	if not view.live.gift.is_empty(): return false
	view.eye.turn(Vector2(5, 0))
	var turned: Vector3 = view.eye.want
	click(sky, true)
	if view.live.gift.is_empty() or not view.eye.moved or view.eye.want != turned: return false
	var gift = view.live.gift
	while gift.text == "counting…" and gift.left > 0.0: await process_frame
	if gift.text != expected:
		print("Expected ", expected, " got ", gift.text)
		return false
	var center = gift.node.global_position + gift.node.global_basis.y * 1.8 * gift.size
	var point: Vector2 = view.eye.unproject_position(center)
	click(point, false, Vector2(40, 0))
	if gift.words != null or not view.eye.moved: return false
	click(point)
	if gift.words == null or gift.words.text != expected: return false
	if expected.begins_with("main"):
		var colors := {}
		for word in gift.words.get_children(): colors[word.text] = word.material_override.get_shader_parameter("face")
		if not colors.has("main") or colors.main == colors.get("·"): return false
		if "+1" in expected and (not colors.has("+1") or colors["+1"] == colors.get("−1")): return false
	view.live.take_back()
	return true

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	while not scene.client.up: await process_frame
	var view = scene.view
	view.eye.turn(Vector2(30, 0))
	var plane_at = view.eye.unproject_position(view.star.body.global_position)
	click(plane_at)
	if not view.star.requested: return quit(6)
	view.star.requested = false
	# The quick second click asks the same plane again and leaves the camera alone.
	click(plane_at, true)
	if not view.star.requested or not view.eye.moved or not view.live.gift.is_empty(): return quit(7)
	view.star.requested = false
	# A double click out of Photo mode keeps the framing.
	view.set_photo(true)
	click(Vector2(420, 260))
	click(Vector2(420, 260), true)
	if view.photo or not view.eye.moved or not view.live.gift.is_empty(): return quit(8)
	# From the side too, the balloon comes up where the click was.
	view.eye.turn(Vector2(300, 60))
	for i in 60: view._process(1.0 / 30.0)
	var sky := Vector2(520, 300)
	view.live.offer(view.from_star(sky))
	view._process(0.001)
	var gift = view.live.gift
	if view.eye.unproject_position(gift.node.global_position + gift.node.global_basis.y * 1.8 * gift.size).distance_to(sky) > 40.0: return quit(9)
	view.live.take_back()
	view.eye.home()
	view.eye.turn(Vector2(30, 0))
	for i in 60: view._process(1.0 / 30.0)
	for step in ["start", "advance", "amend", "other", "linked", "sync", "detach", "detached", "switch", "sibling", "rewrite", "replay", "idle"]:
		if step in ["start", "advance", "amend"]:
			var expected = {"start":"no Git here", "advance":"main · 1 worktree\n1 file +1 −1  ·  1 new", "amend":"main · 1 worktree\nall committed"}
			if not await check_changes(scene.view, expected[step]): return quit(4)
		if step in ["linked", "detached"]:
			if not await check_changes(view, "main · 2 worktrees\nall committed"): return quit(10)
		if step == "replay":
			scene.view.controls.back[0].pressed.emit()
			while scene.replay.waiting: await process_frame
			if not scene.replay.playing:
				quit(2)
				return
			scene.replay.paused = true
			click(Vector2(420,260), true)
			if not scene.view.live.gift.is_empty(): return quit(5)
		if scene.session_count != 1 or scene.client.visible_text != "Checking the flight path.":
			quit(3)
			return
		print("step ", step, " ", scene.view.live.balloons.size())
		# Wait for Git on slow runners. Keep a full observation window for
		# operations that must not generate a balloon.
		if step in ["start", "advance", "linked", "detached", "sibling", "replay"]:
			var before: int = scene.view.live.balloons.size()
			var deadline := Time.get_ticks_msec() + 12000
			while scene.view.live.balloons.size() == before and Time.get_ticks_msec() < deadline:
				await process_frame
		else:
			await create_timer(3.4).timeout
	scene.replay.go_live()
	print("final balloons ", scene.view.live.balloons.size())
	quit()
