extends SceneTree

var host

func _initialize() -> void: run.call_deferred()

func displayed() -> String:
	var heads = host.view.pops.heads
	return "" if heads.is_empty() else heads[-1].name

func shows(title: String) -> bool:
	var deadline := Time.get_ticks_msec() + 5000
	while displayed() != title and Time.get_ticks_msec() < deadline: await process_frame
	return displayed() == title

func run() -> void:
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	while not host.client.up: await process_frame
	var n = host.narrator
	var replay = host.replay
	if not n.configure(host.arg("base"), "fixture-key"): return quit(1)
	await n.discover()
	host.models.item_selected.emit(1)
	host.settings.write("headline_language", "zh")
	while n.restore_pending: await process_frame
	n.restore("# PeekPal · Private live story\n\n### Private topic\n**Changed** — Still live.", [])
	if displayed() != "Private live story": return quit(2)

	host.view.controls.back[0].pressed.emit()
	while replay.waiting: await process_frame
	if not await shows("两个视图已检查"): return quit(3)
	if host.view.original != "Checked both views.": return quit(15)
	var lines = replay.queue.filter(func(pair): return pair[1].event == "progress")
	if lines.size() != 4: return quit(4)
	# A long frame still stops at the next update. An unsafe reply clears the old
	# headline and playback can continue without switching to the original text.
	replay._process(10.0)
	if not await shows("") or not host.message.contains("Headline unavailable"): return quit(13)
	replay._process(10.0)
	if not await shows("机翼已修复"): return quit(5)
	if host.view.original != "Fixed the wings for [identity].": return quit(16)
	host.view.controls.play.pressed.emit()
	if not replay.paused: return quit(14)
	host.picker.item_selected.emit(2) # Kart, at the same point.
	await process_frame # The new view attaches its replay controls after switching.
	if not await shows("机翼已修复"): return quit(6)
	host.view.controls.line.value = lines[0][0]
	if not await shows("两个视图已检查"): return quit(7)

	# Leave replay with a request in flight. The fixture releases the reply on discovery.
	host.view.controls.line.value = lines[3][0]
	var deadline := Time.get_ticks_msec() + 5000
	while not FileAccess.file_exists(host.arg("held")):
		if Time.get_ticks_msec() > deadline: return quit(12)
		await process_frame
	host.view.controls.live.pressed.emit()
	await n.discover()
	if replay.playing or displayed() != "Private live story" or n.asked_at != 0: return quit(8)
	if n.story.headline != "Private live story" or n.story.streams[0].name != "Private topic": return quit(9)
	if not host.headlines.is_empty(): return quit(10)

	host.models.item_selected.emit(0)
	await process_frame
	host.view.controls.back[0].pressed.emit()
	while replay.waiting: await process_frame
	if not await shows("Checked both views."): return quit(11)
	host.view.controls.live.pressed.emit()
	print("replay headlines passed")
	quit()
