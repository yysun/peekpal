# Drive the installed scene and its real reader with a simulated five-minute wait.
extends SceneTree
var client
var view

func _initialize() -> void:
	run.call_deferred()

func scan(seconds: int) -> void:
	client.dispatch(client.scan(-1, false, null, seconds * 1000))

func fixture(step: String, seconds: int) -> void:
	print("fixture ", step)
	while not FileAccess.file_exists(client.project.get_base_dir().path_join(step + ".ready")): await process_frame
	scan(seconds)
	await process_frame

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	client = scene.client
	client.set_process(false)
	view = scene.view
	scan(0)
	if not client.commits.pending.is_empty(): return quit(1)
	await fixture("live", 1)
	if client.commits.pending.size() != 2: return quit(2)
	await fixture("again", 300)
	if not client.reminders.is_empty() or not view.live.gift.is_empty(): return quit(3)
	scan(301)
	await process_frame
	if client.reminders.size() != 2: return quit(4)
	var labels := []
	for i in 2:
		await process_frame
		var gift = view.live.gift
		if not gift.has("reminder") or not is_inf(gift.left): return quit(5)
		view.show_changes({}) # A late reply to the manual balloon.
		var at = view.eye.unproject_position(gift.node.global_position + gift.node.global_basis.y * 1.8 * gift.size)
		for down in [true,false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.position = at
			e.pressed = down
			root.push_input(e, true)
		if gift.words == null or not gift.words.text.contains("1 uncommitted file · 5 min"): return quit(6)
		labels.append(gift.words.text.get_slice(" · ",0))
		await process_frame
		gift.left = 0
		await process_frame
	if labels[0] == labels[1] or labels[0].get_slice(" #",0) != labels[1].get_slice(" #",0): return quit(7)
	if not labels[0].begins_with("detached ") or not labels[0].contains(" #"): return quit(17)
	await process_frame
	view.set_photo(true)
	if view.live.gift.node.visible: return quit(8)
	view.set_photo(false)
	view.switch_view(true)
	await process_frame
	if not view.live.gift.is_empty(): return quit(9)
	view.switch_view(false)
	await process_frame
	if not view.live.gift.has("reminder"): return quit(10)
	view.sky_tapped.emit(Vector2(420,260))
	await process_frame
	if view.live.gift.has("reminder"): return quit(11)
	view.live.take_back()
	await fixture("partial",311)
	if client.reminders.size() != 1 or client.reminders.values()[0].label not in labels: return quit(12)
	await fixture("removed",321)
	if not client.reminders.is_empty() or not view.live.gift.is_empty(): return quit(13)
	await fixture("restart",322)
	if client.commits.pending.size() != 2: return quit(14)
	await fixture("conflict",621)
	scan(622)
	if client.reminders.size() != 1 or not client.reminders.values()[0].label.begins_with("detached "): return quit(15)
	await fixture("clear",632)
	if not client.reminders.is_empty(): return quit(16)
	print("reminder passed")
	quit()
