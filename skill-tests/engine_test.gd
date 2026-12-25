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

func peak() -> float:
	await create_timer(0.18).timeout
	capture.clear_buffer()
	await create_timer(0.12).timeout
	var samples := capture.get_frames_available()
	if not samples: return -1
	var result := 0.0
	for pair in capture.get_buffer(samples): result = maxf(result, absf(pair.x))
	return result

func run() -> void:
	AudioServer.add_bus_effect(0, capture)
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var view = host.view
	var sound = view.engine
	var plane = view.star
	view.set_process(false)
	var music = view.music
	# Listen to the score alone first, including a loop boundary.
	for i in 3:
		var loop = music.tracks.get_sync_stream(i)
		if not loop.loop or absf(loop.get_length() - 30.0) > 0.01: quit(10); return
	music.follow(false, false, sound.master_gain(), music.BAR)
	var score: float = await peak()
	print("Idle music peak ", score)
	if score < 0.0005: quit(11); return
	music.seek(29.9)
	if await peak() < 0.0005: quit(15); return
	music.follow(true, false, sound.master_gain(), music.BAR * 0.5)
	if not music.weights.is_equal_approx(Vector3(0.5,0.5,0)): quit(12); return
	music.follow(true, true, sound.master_gain(), music.BAR * 0.5)
	if not music.weights.is_equal_approx(Vector3(0.25,0.25,0.5)): quit(13); return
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
	press(KEY_EQUAL)
	if sound.level != 5 or sound.muted: quit(3); return
	press(KEY_MINUS)
	if sound.level != 4: quit(4); return
	for i in 12: press(KEY_KP_ADD)
	if sound.level != 10: quit(5); return
	for i in 12: press(KEY_KP_SUBTRACT)
	if sound.level != 0 or not sound.muted: quit(6); return
	press(KEY_M)
	if sound.level != 1 or sound.muted: quit(9); return
	press(KEY_MINUS)
	press(KEY_PLUS)
	sound.fly(plane, 1.0, 0.1)
	if sound.volume_linear > 0.0001 or sound.wind.volume_linear > 0.0001: quit(7); return
	press(KEY_Q)
	view._process(0.1)
	if music.target != music.AIRSHOW: quit(16); return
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
	if not host.view.engine.muted or host.view.engine.level != 1: quit(8); return
	host.queue_free()
	# Give the audio thread time to release the stopped playbacks.
	await create_timer(0.25).timeout
	print("Engine controls passed")
	quit()
