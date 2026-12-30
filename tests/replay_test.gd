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
	var titles := ["Reverie", "Momentum", "Crescendo", "Side Street", "Night Express", "Fly By",
		"Moonrise", "Orbit", "Supernova", "Open Sky", "Sunward", "Updraft",
		"Café Brasileiro", "Copacabana", "Voo Livre",
		"Reflected Light", "Waterlines", "Swifts", "Night Shift", "Open Tabs", "Overpass"]
	for index in titles.size():
		var genre: String = ["Orchestral", "Jazz", "Synth", "Ambient", "Bossa Nova", "Impressionist", "Lo-Fi Hip-Hop"][index / 3]
		if scene.music.track_caption(index) != "♪ %s  ·  %s" % [genre, titles[index]]: return quit(37)
	scene.footer()
	await process_frame
	await process_frame
	var initial = scene.status_bar
	if not shows_track(scene) or scene.view.foot.text != scene.view.flight_note() or initial.find_children("*", "Label", true, false).size() != 2:
		return quit(33)
	if initial.track.autowrap_mode != TextServer.AUTOWRAP_OFF or initial.track.get_global_rect().end.x > panel.title.get_global_rect().position.x:
		return quit(34)
	# Click through the shuffle faster than the fades finish. Each click skips exactly one set.
	var music = scene.music
	var order = music.get_script().queue.duplicate()
	order.reverse()
	order.append(music.get_script().score)
	for genre in order:
		var at: Vector2 = initial.track.get_global_rect().position + Vector2(30, 20)
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.position = at
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			root.push_input(e, true)
		await process_frame
		await process_frame
		if not shows_track(scene) or music.current != music.SETS[genre][music.IDLE]: return quit(40)
	# Cross the 49th parallel, briefly double back, then fly over the Pacific.
	var plane = scene.view
	var saved = plane.star.position
	# Fiji is in the boundary data but absent from the hand-drawn globe.
	if plane.Countries.at(plane.earth.spot(-17.8,178), plane.earth) != "": return quit(39)
	plane.star.position = plane.earth.spot(0,-145) * 239
	plane.sample_country()
	plane.sample_country()
	for point in [[51,-110,""], [51,-110,"Over Canada"], [47,-110,"Over Canada"],
			[51,-110,"Over Canada"], [47,-110,"Over Canada"], [47,-110,"Over United States"],
			[0,-145,"Over United States"], [0,-145,""]]:
		plane.star.position = plane.earth.spot(point[0],point[1]) * 239
		plane.sample_country()
		if plane.foot.text != point[2]:
			print("Country ", point, " got ", plane.foot.text)
			return quit(38)
	plane.star.position = saved
	scene.settings.set_muted(true)
	await process_frame
	await process_frame
	if initial.track.visible: return quit(35)
	scene.settings.set_muted(false)
	scene.music.remaining[scene.music.target] = 0.1
	var previous = initial.track.text
	await process_frame
	await process_frame
	if not shows_track(scene) or initial.track.text == previous: return quit(36)
	scene.footer()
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
				if scene.status_bar.live.visible: return quit(30)
				for item in [scene.status_bar, scene.view.controls, scene.models]:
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
	if expected not in ["First visible note", "Another visible note"]:
		quit(7)
		return
	for index in [1,2,3,0]:
		scene.picker.item_selected.emit(index)
		await process_frame
		var v = scene.view
		await process_frame
		var bar = scene.status_bar
		if not shows_track(scene) or v.foot.text != (v.flight_note() if index == 0 else ""):
			return quit(31)
		if bar.get_global_rect().end.x > v.controls.title.get_global_rect().position.x: return quit(32)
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

func shows_track(scene) -> bool:
	var track = scene.status_bar.track
	return track.is_visible_in_tree() and track.text == scene.music.track_caption(scene.music.current)
