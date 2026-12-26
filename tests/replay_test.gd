# Drive the packaged scene through the actual buttons and seek slider.
extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	var panel = scene.view.controls
	var replay = scene.replay
	while not panel.visible or not scene.client.up: await process_frame
	for i in 3:
		panel.back[i].pressed.emit()
		while replay.waiting: await process_frame
		if not replay.playing or replay.queue.size() != (i+1)*4:
			print("unexpected replay size ", replay.queue.size())
			quit(1)
			return
		panel.play.pressed.emit()
		await process_frame
		panel.line.value = replay.length * 0.95
		if not replay.paused or replay.next != replay.queue.size() or scene.view.pops.heads.is_empty():
			quit(2)
			return
		if not valid_meter(scene.view.past):
			quit(11)
			return
		if i == 0:
			var spot = replay.spot
			var watcher = scene.client
			for index in [1,2,3,0]:
				scene.picker.item_selected.emit(index)
				await process_frame
				var picker = scene.picker.get_global_rect()
				var models = scene.models.get_global_rect()
				for item in [scene.view.foot, scene.view.controls, scene.models]:
					if absf(item.get_global_rect().get_center().y - picker.get_center().y) > 1.0 or item.anchor_bottom != 1.0:
						print("misaligned bottom row ", item, item.get_global_rect(), picker)
						quit(15)
						return
				if models.position.y != picker.position.y or models.intersects(picker) or models.intersects(scene.view.controls.get_global_rect()) or scene.models.get_theme_stylebox("normal").draw_center or scene.picker.get_theme_stylebox("normal").draw_center:
					quit(14)
					return
				if picker.position.y < root.get_visible_rect().size.y * 0.85 or picker.intersects(scene.view.controls.get_global_rect()):
					quit(13)
					return
				if scene.selected != scene.VIEWS.keys()[index] or scene.client != watcher or not replay.paused or replay.spot != spot or not scene.view.past.visible:
					quit(5)
					return
			panel = scene.view.controls
		panel.live.pressed.emit()
		if replay.playing or not scene.view.act.visible or scene.view.pops != scene.view.live:
			quit(3)
			return
	panel.back[0].pressed.emit()
	while replay.waiting: await process_frame
	panel.play.pressed.emit()
	replay.seek(replay.length)
	print("add simultaneous sessions")
	while scene.client.active.size() != 2: await process_frame
	if not replay.paused or scene.view.act.turns.size() != 2:
		quit(6)
		return
	var restored := []
	replay.headline.connect(func(text): restored.append(text))
	panel.live.pressed.emit()
	if restored != [scene.client.visible_text] or scene.view.pops.heads.size() != 1:
		quit(10)
		return
	var expected = scene.client.visible_text
	if scene.headlines.size() != 1 or scene.view.pops.heads[-1].name == expected:
		return quit(16)
	scene.view.check_headline = false
	scene.view.pops.heads[-1].age = 10.0
	scene.advance_delivery()
	if scene.view.pops.heads[-1].name != expected: return quit(17)
	if not expected.begins_with("Session "):
		quit(7)
		return
	for index in [1,2,3,0]:
		scene.picker.item_selected.emit(index)
		await process_frame
		var v = scene.view
		await process_frame
		if not valid_meter(v.act):
			quit(12)
			return
		if v.act.turns.size() != 2:
			quit(8)
			return
		var actual = ""
		match index:
			0,2: actual = v.pops.heads[-1].name
			1: actual = v.kit.parse(v.queue[-1]).head
			3: actual = v.parse(v.live_story).head.split(" · ",true,1)[1]
		if actual != expected:
			quit(9)
			return
	panel = scene.view.controls
	panel.back[0].pressed.emit()
	while replay.waiting: await process_frame
	panel.play.pressed.emit()
	replay.seek(replay.length)
	print("paused for replacement")
	while replay.playing: await process_frame
	if not replay.queue.is_empty() or not scene.view.pops.heads.is_empty() or not scene.view.act.visible:
		quit(4)
		return
	print("replay controls passed")
	quit(0)

func valid_meter(activity) -> bool:
	var text = activity.meter.text
	if text.contains("15.0k tokens") and text.contains("200 thinking") and text.contains("$0.24"): return true
	print("unexpected meter ", text)
	return false
