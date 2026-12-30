# Drive the installed scene and its real reader with a simulated five-minute wait.
extends SceneTree
var client
var view
var voice
var forwarded := []

class LocalVoice extends RefCounted:
	var lines := []
	func tts_get_voices():
		return [{"name":"Pat","language":"en-US","id":"pat"},{"name":"Lin","language":"zh-CN","id":"lin"}]
	func tts_speak(text, who, volume, _pitch, _rate, _id, _interrupt):
		lines.append([text, who, volume])
	func tts_stop(): pass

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
	voice = scene.speech
	voice.system = true
	voice.tts = LocalVoice.new()
	voice.voices.clear()
	scene.settings.write("speaker", "system")
	scene.settings.write("voice", 65)
	scene.settings.write("play_voice", true)
	voice.live_requested.connect(func(text, _id): forwarded.append(text))
	scan(0)
	if not client.commits.pending.is_empty(): return quit(1)
	await fixture("live", 1)
	if client.commits.pending.size() != 2: return quit(2)
	await fixture("again", 300)
	if not client.reminders.is_empty() or not view.live.gift.is_empty(): return quit(3)
	scene.clear_delivery()
	voice.cancel()
	voice.tts.lines.clear()
	forwarded.clear()
	voice.speak("Finishing the headline.", true, 1)
	scan(301)
	await process_frame
	if client.reminders.size() != 2: return quit(4)
	await process_frame
	var lines = voice.tts.lines
	if lines.size() != 1 or not voice.reading(): return quit(18)
	voice.done(voice.saying)
	await process_frame
	var one := ["You have 1 uncommitted file.", "pat", 65]
	if lines.size() != 2 or lines[-1] != one or voice.live: return quit(19)
	voice.done(voice.saying)
	await process_frame
	if lines.size() != 3 or lines[-1] != one or not forwarded.is_empty(): return quit(20)
	voice.done(voice.saying)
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
	if lines.size() != 3: return quit(21)
	await fixture("removed",321)
	if not client.reminders.is_empty() or not view.live.gift.is_empty(): return quit(13)
	await fixture("restart",322)
	if client.commits.pending.size() != 2: return quit(14)
	await fixture("conflict",621)
	view = scene.view
	lines.clear()
	scan(622)
	if client.reminders.size() != 1 or not client.reminders.values()[0].label.begins_with("detached "): return quit(15)
	await process_frame
	if lines.size() != 1 or lines[-1] != one: return quit(22)
	voice.done(voice.saying)
	await fixture("clear",632)
	if not client.reminders.is_empty(): return quit(16)
	# Additional delivery races with the same scene and an isolated feed.
	lines.clear()
	var due := {100:{"files":1, "label":"main", "minutes":5}}
	client.reminders = due
	view.set_photo(true)
	await process_frame
	view.set_photo(false)
	view.switch_view(true)
	await process_frame
	if not lines.is_empty(): return quit(23)
	view.switch_view(false)
	scene.headlines.append({"text":"Queued.", "yours":false, "asks":false})
	view.remind()
	scene.headlines.clear()
	if not lines.is_empty(): return quit(24)
	due[100].files = 3
	await process_frame
	if lines != [["You have 3 uncommitted files on main.", "pat", 65]]: return quit(25)
	scene.enqueue_headline("Ready to commit?")
	if voice.last != "Ready to commit?" or not voice.reading(): return quit(26)
	due[101] = due[100]
	await process_frame
	due.erase(101)
	scene.clear_delivery()
	voice.done(voice.saying)
	scene.select_view("kart")
	scene.select_view("plane")
	view = scene.view
	await process_frame
	if lines.size() != 2: return quit(27)
	for setting in ["play_voice","voice"]:
		scene.settings.write(setting, false if setting == "play_voice" else 0)
		due[102 if setting == "play_voice" else 103] = due[100]
		await process_frame
		scene.settings.write(setting, true if setting == "play_voice" else 65)
		await process_frame
		if lines.size() != 2 or not view.live.gift.has("reminder"): return quit(28)
	due[104] = {"files":1, "label":"secret-branch", "minutes":5}
	await process_frame
	if lines.size() != 3 or lines[-1] != one: return quit(29)
	voice.done(voice.saying)
	scene.settings.write("headline_language","zh")
	due[105] = due[100]
	await process_frame
	if lines.size() != 4 or lines[-1] != ["在 main 上，有 3 个文件尚未提交。", "lin", 65]: return quit(30)
	print("reminder passed")
	quit()
