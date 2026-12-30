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
	# Scene timers can advance a whole frame after a blocking settings save.
	# Let the mixer drain the old sound, then measure a full window of samples.
	var rate := AudioServer.get_mix_rate()
	var deadline := Time.get_ticks_msec() + 3000
	capture.clear_buffer()
	while capture.get_frames_available() < 0.18 * rate:
		if Time.get_ticks_msec() >= deadline: return -1
		await process_frame
	capture.clear_buffer()
	while capture.get_frames_available() < seconds * rate:
		if Time.get_ticks_msec() >= deadline: return -1
		await process_frame
	var samples := capture.get_frames_available()
	var result := 0.0
	for pair in capture.get_buffer(samples): result = maxf(result, absf(pair.x))
	return result

func level_matched(music, index: int, power := 1.0) -> bool:
	var db: float = music.tracks.get_sync_stream_volume(index)
	var target := -24.0 if music.NAMES[index] in ["OpenSky", "Sunward"] else -26.0
	return is_equal_approx(db + music.LOUDNESS[music.NAMES[index]], target + linear_to_db(sqrt(power)))

func check_synth(music) -> bool:
	var script = music.get_script()
	script.score = 2
	script.start_shuffle()
	music.select_score()
	music.follow(music.WORKING, 0.4, music.BAR)
	if not level_matched(music, 7): return false
	music.follow(music.AIRSHOW, 0.4, music.BAR * 0.5)
	for index in [7, 8]:
		if not level_matched(music, index, 0.5 / 1.84): return false
	# An interruption must start at the audible level, with no second dip.
	music.follow(music.IDLE, 0.4, 0.0)
	if not level_matched(music, 7, 0.5 / 1.84): return false
	music.follow(music.IDLE, 0.4, music.BAR)
	if not level_matched(music, 6): return false
	for mood in [music.WORKING, music.AIRSHOW]:
		music.follow(mood, 0.4, music.BAR * 0.5)
		var power := 0.5 / (1.55 if mood == music.WORKING else 1.44)
		if not level_matched(music, 6, power) or not level_matched(music, 6 + mood, power): return false
		music.follow(music.IDLE, 0.4, music.BAR)
	return true

func check_rotation(music, working: bool, gain: float) -> bool:
	var mood: int = music.WORKING if working else music.IDLE
	var choices := [1, 4, 7, 10, 13, 16, 19] if working else [0, 3, 6, 9, 12, 15, 18]
	var recent := []
	# Start a fresh shuffle with the current set and exercise its wrap.
	var script = music.get_script()
	script.start_shuffle()
	music.select_score()
	music.follow(mood, gain, music.BAR)
	for cycle in 2:
		var seen := []
		for slot in choices.size():
			var index: int = music.current
			if index not in choices or index in seen or index in recent: return false
			seen.append(index)
			recent.append(index)
			if recent.size() >= choices.size(): recent.pop_front()
			if not level_matched(music, index): return false
			# Capture each loop seam once. The second cycle checks the shuffle wrap.
			if cycle == 0:
				music.seek(music.tracks.get_sync_stream(index).get_length() - 0.4)
				var level := await peak(0.6)
				if level < 0.0005:
					print("Loop peak ", music.NAMES[index], " ", level)
					return false
			print("Rotation ", mood, " ", music.NAMES[index])
			# Sample just before the join, halfway through it, and at the
			# old loop boundary. An unrelated track must never fade to silence.
			music.follow(mood, gain, music.remaining[mood] - music.BAR - 0.1)
			if music.current != index: return false
			var incoming: int = music.SETS[script.queue.back()][mood]
			var fade: float = music.BAR / 4.0 if 3 in [index, incoming] and 0 not in [index, incoming] else music.BAR
			music.follow(mood, gain, music.remaining[mood] - fade * 0.5)
			if music.current != incoming or not is_equal_approx(music.weights[index], 0.5): return false
			for track in [index, incoming]:
				if not level_matched(music, track, 0.5): return false
			music.follow(mood, gain, fade * 0.5)
			if not level_matched(music, incoming) or music.weights[index] > 0.0001: return false
			if not is_equal_approx(music.remaining[mood], music.tracks.get_sync_stream(incoming).get_length()): return false
	return true

func check_shuffle(music) -> bool:
	var script = music.get_script()
	var shows := [2, 5, 8, 11, 14, 17, 20]
	# With a fixed first set, the other six can play in any of 720 orders.
	script.rng.seed = 42
	for start in shows.size():
		script.score = start
		var orders := {}
		for draw in 15000:
			script.start_shuffle()
			orders[script.queue] = true
			if orders.size() == 720: break
		if orders.size() != 720: return false
		music.select_score()
		music.follow(music.AIRSHOW, 0.0, music.BAR)
		if music.current != shows[start] or not level_matched(music, music.current): return false
		var recent := []
		for cycle in 100:
			var seen := []
			for slot in shows.size():
				var index: int = script.score
				if index in recent or index in seen: return false
				seen.append(index)
				recent.append(index)
				if recent.size() >= shows.size(): recent.pop_front()
				var mood := (cycle + slot) % 3
				music.follow(mood, 0.0, music.remaining[mood])
	return true

func run() -> void:
	var score_script = load("res://plane/music.gd")
	if "--test-jazz" in OS.get_cmdline_user_args(): score_script.score = 1
	elif "--test-orchestra" in OS.get_cmdline_user_args(): score_script.score = 0
	score_script.start_shuffle()
	var expected := ["Idle", "Working", "Airshow", "SideStreet", "NightExpress", "FlyBy",
		"Moonrise", "Orbit", "Supernova", "OpenSky", "Sunward", "Updraft",
		"CafeBrasileiro", "Copacabana", "VooLivre",
		"ReflectedLight", "Waterlines", "Swifts", "NightShift", "OpenTabs", "Overpass"]
	var lengths := [30.0, 30.0, 30.0, 84.706, 60.0, 30.0, 30.0, 30.0, 30.0, 96.0, 96.0, 96.0,
		120.0, 120.0, 120.0, 96.0, 96.0, 96.0, 96.0, 96.0, 96.0]
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0, capture)
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var view = host.view
	var sound = view.engine
	var plane = view.star
	view.set_process(false)
	var music = view.music
	var initial: int = score_script.score
	if not check_shuffle(music): quit(34); return
	if not check_synth(music): quit(51); return
	var reading = view.cues.reading
	view.cues.reading = func(): return true
	view.cues.step(1.0)
	if not is_equal_approx(view.cues.players.message.volume_linear, 0.4 * 0.22 * 0.7): quit(52); return
	if not is_equal_approx(view.cues.players.commit.volume_linear, 0.4 * 0.5 * 0.35): quit(53); return
	view.cues.reading = reading
	view.cues.step(1.0)
	if not is_equal_approx(view.cues.players.message.volume_linear, 0.4 * 0.22): quit(54); return
	# Check the Ambient gain on both sides of the Working to Airshow fade.
	score_script.score = 3
	score_script.start_shuffle()
	music.select_score()
	music.follow(music.WORKING, host.settings.gain("music"), music.BAR)
	music.follow(music.AIRSHOW, host.settings.gain("music"), music.BAR * 0.5)
	if not level_matched(music, 10, 0.5) or not level_matched(music, 11, 0.5): quit(37); return
	music.follow(music.AIRSHOW, host.settings.gain("music"), music.BAR * 0.5)
	if music.tracks.get_sync_stream_volume(10) > -80.0: quit(38); return
	music.seek(95.6)
	if music.current != 11 or await peak(0.6) < 0.0005: quit(36); return
	# Check all six activity transitions for each set with full-length fades.
	for group in [4, 5, 6]:
		score_script.score = group
		score_script.start_shuffle()
		music.select_score()
		music.follow(music.IDLE, 0.4, music.BAR)
		for mood in [music.WORKING, music.AIRSHOW, music.IDLE, music.AIRSHOW, music.WORKING, music.IDLE]:
			var outgoing: int = music.current
			music.follow(mood, 0.4, music.BAR * 0.5)
			if music.current != group * 3 + mood: quit(55); return
			if not level_matched(music, outgoing, 0.5) or not level_matched(music, music.current, 0.5): quit(56); return
			music.follow(mood, 0.4, music.BAR * 0.5)
			if not level_matched(music, music.current): quit(57); return
	score_script.score = initial
	score_script.start_shuffle()
	music.select_score()
	# Listen to the score alone first, including a loop boundary.
	if music.NAMES != expected or music.tracks.stream_count != expected.size(): quit(22); return
	for i in expected.size():
		var loop = music.tracks.get_sync_stream(i)
		if not loop.loop or absf(loop.get_length() - lengths[i]) > 0.01: quit(10); return
	music.follow(music.IDLE, host.settings.gain("music"), music.BAR)
	var score: float = await peak(0.6)
	print("Idle music peak ", score)
	if score < 0.0005: quit(11); return
	music.seek(29.9)
	if await peak(0.6) < 0.0005: quit(15); return
	var idle_track: int = music.current
	var show_track := idle_track + 2
	var busy_fade: float = music.BAR / 4.0 if idle_track == 3 else music.BAR
	music.follow(music.WORKING, host.settings.gain("music"), busy_fade * 0.5)
	var busy_track: int = music.current
	if music.weights[idle_track] != 0.5 or music.weights[busy_track] != 0.5 or music.weights[show_track] != 0.0: quit(12); return
	music.follow(music.AIRSHOW, host.settings.gain("music"), music.BAR * 0.5)
	if music.weights[idle_track] != 0.25 or music.weights[busy_track] != 0.25 or music.weights[show_track] != 0.5: quit(13); return
	music.follow(music.AIRSHOW, host.settings.gain("music"), music.BAR)
	if music.current != show_track or not level_matched(music, show_track) or await peak(0.6) < 0.0005: quit(26); return
	var frozen = music.remaining.duplicate()
	music.follow(music.IDLE, host.settings.gain("music"), 125.0, true)
	if music.current != show_track or music.remaining != frozen: quit(27); return
	music.follow(music.IDLE, 0.0, music.BAR)
	if music.current != idle_track or music.volume_linear != 0.0: quit(21); return
	for mood in [music.IDLE, music.WORKING]:
		if not await check_rotation(music, mood == music.WORKING, host.settings.gain("music")): quit(23); return
	plane.speed = plane.Modes.ALL[plane.Modes.IDLE].speed
	sound.fly(plane, 0.0, 1.0)
	var idle: float = sound.pitch_scale
	plane.speed = plane.Modes.ALL[plane.Modes.WORK].speed
	sound.fly(plane, 0.0, 1.0)
	var fast: float = sound.pitch_scale
	# Fresh settings, working speed, close camera. Keep the motor and wind trims independent.
	if not is_equal_approx(sound.volume_linear, 0.0224) or not is_equal_approx(sound.wind.volume_linear, 0.00392):
		print("Unexpected work mix ", sound.volume_linear, " wind ", sound.wind.volume_linear)
		quit(34); return
	# A full dive on the phone is clearly heard, and level flight sounds as before.
	plane.throttle = 2.0
	sound.fly(plane, 0.0, 1.0)
	print("Engine at 2x ", sound.volume_linear, " wind ", sound.wind.volume_linear, " pitch ", sound.pitch_scale, " from ", fast)
	if sound.volume_linear < 0.05 or sound.wind.volume_linear < 0.02 or sound.pitch_scale <= fast: quit(35); return
	plane.throttle = 1.0
	sound.fly(plane, 0.0, 1.0)
	if not is_equal_approx(sound.volume_linear, 0.0224): quit(35); return
	plane.start_manual("loop")
	plane.elapsed = 0.8
	sound.fly(plane, 0.0, 1.0)
	if not (idle < fast and fast < sound.pitch_scale and sound.wind.volume_linear > 0): quit(1); return
	var loud: float = await peak()
	press(KEY_M)
	if host.settings.read("muted"): quit(47); return
	host.screen.sound_playback[false].pressed.emit()
	view._process(0.1)
	var silent: float = await peak()
	print("Stunt peak ", loud, " muted ", silent)
	if loud <= 0.01 or silent != 0.0: quit(2); return
	host.screen.sound_playback[true].pressed.emit()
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
	host.screen.sound_playback[true].pressed.emit()
	if host.settings.read("main") != 10 or host.settings.read("muted"): quit(9); return
	press(KEY_MINUS)
	press(KEY_PLUS)
	sound.fly(plane, 1.0, 0.1)
	if sound.volume_linear > 0.0001 or sound.wind.volume_linear > 0.0001: quit(7); return
	press(KEY_Q)
	view._process(0.1)
	if music.target != music.AIRSHOW or music.current != music.selected[music.AIRSHOW]: quit(16); return
	var next_show: int = music.SETS[score_script.queue.back()][music.AIRSHOW]
	host.status_bar.track.pressed.emit()
	view._process(music.BAR * 0.5)
	if not view.airshow or music.current != next_show or not level_matched(music, next_show, 0.5): quit(58); return
	press(KEY_Q)
	view._process(0.1)
	if music.target != music.IDLE: quit(17); return
	view.switch_view(true)
	view._process(0.1)
	if await peak() != 0.0: quit(18); return
	view.switch_view(false)
	host.screen.sound_playback[false].pressed.emit()
	# Concurrent turns use the rotating Airshow tracks without queuing any stunts.
	for id in ["one", "two", "three"]:
		host.receive("turn.started", {"turn":id, "app":"codex"})
		view._process(0.1)
		if music.target != (music.WORKING if id == "one" else music.AIRSHOW): quit(39); return
		if view.airshow or view.queued_stunts != 0 or view.mode() != view.Modes.WORK: quit(40); return
	var track: int = music.current
	music.remaining[music.AIRSHOW] = 0.1
	press(KEY_Q)
	view._process(0.2)
	if not view.airshow or music.current != track: quit(41); return
	press(KEY_Q)
	view._process(0.2)
	if view.airshow or music.target != music.AIRSHOW or music.current == track: quit(42); return
	view.act.turns.three.touched = view.act.clock - 901.0
	view._process(0.1)
	if music.target != music.AIRSHOW: quit(43); return
	press(KEY_Q)
	host.receive("turn.finished", {"turn":"two","app":"codex","outcome":"completed","total":{"elapsedMs":1000,"tools":{"finished":0}}})
	view._process(0.1)
	if music.target != music.AIRSHOW: quit(44); return
	press(KEY_Q)
	view._process(0.1)
	if music.target != music.WORKING: quit(45); return
	host.receive("turn.finished", {"turn":"one","app":"codex","outcome":"completed","total":{"elapsedMs":1000,"tools":{"finished":0}}})
	view._process(0.1)
	if music.target != music.IDLE: quit(46); return
	host.receive("turn.finished", {"turn":"three","app":"codex","outcome":"completed","total":{"elapsedMs":1000,"tools":{"finished":0}}})
	var before_switch = music.selected.duplicate()
	host.select_view("voyage")
	host.select_view("plane")
	if host.view.music != music or host.view.music.selected != before_switch: quit(25); return
	if not host.settings.read("muted") or host.settings.read("main") != 10: quit(8); return
	# A saved Kart view must be audible even without a plane or engine.
	host.select_view("kart")
	host.screen.sound_playback[true].pressed.emit()
	press(KEY_PLUS)
	if host.settings.read("muted") or host.settings.read("main") != 20: quit(28); return
	for key in ["kart", "voyage", "live-type"]:
		host.select_view(key)
		host._process(music.BAR)
		if not music.playing or await peak(0.6) < 0.0005: quit(29); return
		for app in ["codex", "claude"]:
			host.receive("turn.started", {"turn":app,"app":app})
			host._process(0.1)
			if music.target != (music.WORKING if app == "codex" else music.AIRSHOW): quit(30); return
		for app in ["codex", "claude"]:
			host.receive("turn.finished", {"turn":app,"app":app,"outcome":"completed","total":{"elapsedMs":1000,"tools":{"finished":0}}})
			host._process(0.1)
			if music.target != (music.WORKING if app == "codex" else music.IDLE): quit(31); return
		host.view.switch_view(true)
		host._process(0.1)
		if music.volume_linear != 0.0: quit(32); return
		host.view.switch_view(false)
	host.screen.sound_playback[false].pressed.emit()
	host._process(0.1)
	var muted_peak := await peak()
	if music.volume_linear != 0.0 or muted_peak != 0.0:
		print("Muted volume ", music.volume_linear, " peak ", muted_peak)
		quit(33)
		return
	host.queue_free()
	# Give the audio thread time to release the stopped playbacks.
	await create_timer(0.25).timeout
	print("Engine controls passed")
	quit()
