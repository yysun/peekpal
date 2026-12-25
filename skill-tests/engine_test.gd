# Exercise the live view and measure the mixed output without using speakers.
extends SceneTree

var capture := AudioEffectCapture.new()

func _initialize() -> void:
	run.call_deferred()

func press(code: Key, echo := false) -> void:
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = code
	key.echo = echo
	root.push_input(key, true)

func peak(seconds := 0.12) -> float:
	await create_timer(0.18).timeout
	capture.clear_buffer()
	await create_timer(seconds).timeout
	var samples := capture.get_frames_available()
	if not samples: return -1
	var result := 0.0
	for pair in capture.get_buffer(samples): result = maxf(result, absf(pair.x))
	return result

func level_matched(music, index: int) -> bool:
	var db: float = music.tracks.get_sync_stream_volume(index)
	return is_equal_approx(db + music.LOUDNESS[music.names[index]], -26.0) and db <= 0.0

func check_rotation(music, working: bool, gain: float) -> bool:
	var mood: int = music.WORKING if working else music.IDLE
	var choices := [mood]
	if music.names == music.JAZZ: choices.append(mood + 3)
	var last := -1
	for cycle in 2:
		var seen := []
		for slot in choices.size():
			music.follow(working, false, gain, music.BAR)
			var index: int = music.current
			if index not in choices or index in seen or (choices.size() > 1 and index == last): return false
			seen.append(index)
			last = index
			var loop = music.tracks.get_sync_stream(index)
			if not loop.loop or loop.get_length() < 29.99: return false
			if choices.size() > 1 and not is_equal_approx(music.remaining[mood], loop.get_length() - music.BAR): return false
			if not level_matched(music, index): return false
			if index == 0: music.seek(29.9)
			if await peak(0.6) < 0.0005: return false
			print("Rotation ", mood, " ", music.names[index])
			music.follow(working, false, gain, music.remaining[mood])
	return true

func run() -> void:
	var score_script = load("res://plane/music.gd")
	var jazz := "--test-jazz" in OS.get_cmdline_user_args()
	if jazz: score_script.session_score = score_script.JAZZ
	elif "--test-orchestra" in OS.get_cmdline_user_args(): score_script.session_score = score_script.ORCHESTRAL
	var expected: Array = score_script.session_score.duplicate()
	if expected != ["Idle", "Working", "Airshow"] and expected != ["WindowSeat", "GreenLights", "JazzAirshow", "SideStreet", "NightExpress"]: quit(24); return
	print("Session ", expected)
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0, capture)
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var view = host.view
	var sound = view.engine
	var plane = view.star
	view.set_process(false)
	var music = view.music
	# Listen to the score alone first, including a loop boundary.
	if music.names != expected or music.tracks.stream_count != expected.size(): quit(22); return
	for i in expected.size():
		var loop = music.tracks.get_sync_stream(i)
		if not loop.loop: quit(10); return
		if (expected == music.ORCHESTRAL or i == music.AIRSHOW) and absf(loop.get_length() - 30.0) > 0.01: quit(10); return
	music.follow(false, false, host.settings.gain("music"), music.BAR)
	var score: float = await peak(0.6)
	print("Idle music peak ", score)
	if score < 0.0005: quit(11); return
	music.seek(29.9)
	if await peak(0.6) < 0.0005: quit(15); return
	var idle_track: int = music.current
	music.follow(true, false, host.settings.gain("music"), music.BAR * 0.5)
	var busy_track: int = music.current
	if music.weights[idle_track] != 0.5 or music.weights[busy_track] != 0.5 or music.weights[2] != 0.0: quit(12); return
	music.follow(true, true, host.settings.gain("music"), music.BAR * 0.5)
	if music.weights[idle_track] != 0.25 or music.weights[busy_track] != 0.25 or music.weights[2] != 0.5: quit(13); return
	music.follow(false, true, host.settings.gain("music"), music.BAR)
	if music.current != 2 or not level_matched(music, 2) or await peak(0.6) < 0.0005: quit(26); return
	music.follow(false, false, 0.0, music.BAR)
	if music.current != idle_track or music.volume_linear != 0.0: quit(21); return
	# The initial picks are still active. Restart only their countdowns.
	for mood in [music.IDLE, music.WORKING]:
		music.remaining[mood] = music.tracks.get_sync_stream(music.selected[mood]).get_length()
		if not await check_rotation(music, mood == music.WORKING, host.settings.gain("music")): quit(23); return
	plane.speed = plane.GLIDE
	sound.fly(plane, 0.0, 1.0)
	var idle: float = sound.pitch_scale
	plane.speed += plane.WORK
	sound.fly(plane, 0.0, 1.0)
	var fast: float = sound.pitch_scale
	plane.start_manual("loop")
	plane.elapsed = 0.8
	sound.fly(plane, 0.0, 1.0)
	if not (idle < fast and fast < sound.pitch_scale and sound.wind.volume_linear > 0): quit(1); return
	var loud: float = await peak()
	press(KEY_M)
	press(KEY_M, true)
	view._process(0.1)
	var silent: float = await peak()
	print("Stunt peak ", loud, " muted ", silent)
	if loud <= 0.01 or silent != 0.0: quit(2); return
	press(KEY_M)
	view._process(0.1)
	if music.volume_linear < 0.39: quit(14); return
	# Music and effects have their own volume. One at zero leaves the other as it was.
	var engine_was: float = sound.volume_linear
	host.settings.write("music", 0)
	view._process(0.0)
	if music.volume_linear != 0.0 or absf(sound.volume_linear - engine_was) > 0.01 or engine_was < 0.01: quit(19); return
	host.settings.write("music", 100)
	host.settings.write("effects", 0)
	view._process(0.0)
	if music.volume_linear < 0.39 or sound.volume_linear != 0.0 or sound.wind.volume_linear != 0.0: quit(20); return
	host.settings.write("effects", 100)
	press(KEY_EQUAL)
	if host.settings.read("main") != 50 or host.settings.read("muted"): quit(3); return
	press(KEY_MINUS)
	if host.settings.read("main") != 40: quit(4); return
	for i in 12: press(KEY_KP_ADD)
	if host.settings.read("main") != 100: quit(5); return
	for i in 12: press(KEY_KP_SUBTRACT)
	if host.settings.read("main") != 0 or not host.settings.read("muted"): quit(6); return
	press(KEY_M)
	if host.settings.read("main") != 10 or host.settings.read("muted"): quit(9); return
	press(KEY_MINUS)
	press(KEY_PLUS)
	sound.fly(plane, 1.0, 0.1)
	if sound.volume_linear > 0.0001 or sound.wind.volume_linear > 0.0001: quit(7); return
	press(KEY_Q)
	view._process(0.1)
	if music.target != music.AIRSHOW or music.current != 2: quit(16); return
	press(KEY_Q)
	view._process(0.1)
	if music.target != music.IDLE: quit(17); return
	view.switch_view(true)
	view._process(0.1)
	if await peak() != 0.0: quit(18); return
	view.switch_view(false)
	press(KEY_M)
	host.select_view("voyage")
	host.select_view("plane")
	if host.view.music.names != expected: quit(25); return
	if not host.settings.read("muted") or host.settings.read("main") != 10: quit(8); return
	host.queue_free()
	# Give the audio thread time to release the stopped playbacks.
	await create_timer(0.25).timeout
	print("Engine controls passed")
	quit()
