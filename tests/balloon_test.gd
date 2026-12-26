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
	click(sky, true)
	if view.live.gift.is_empty() or not view.eye.homed: return false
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
	click(plane_at, true)
	if view.star.requested or not view.eye.moved or not view.live.gift.is_empty(): return quit(7)
	for step in ["start", "advance", "amend", "other", "linked", "sync", "detach", "detached", "switch", "sibling", "rewrite", "replay", "idle"]:
		if step in ["start", "advance", "amend"]:
			var expected = {"start":"no Git here", "advance":"1 file +1 −1  ·  1 new", "amend":"all committed"}
			if not await check_changes(scene.view, expected[step]): return quit(4)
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
		await create_timer(3.4).timeout
	scene.replay.go_live()
	print("final balloons ", scene.view.live.balloons.size())
	quit()
