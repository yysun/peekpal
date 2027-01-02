# Check the actual desktop player across live view changes using a controlled clock.
extends SceneTree
var host

func _initialize() -> void: run.call_deferred()

func level(now: int, expected: float) -> void:
	host.update_music(now, 0.0)
	if host.selected == "plane": host.view._process(0.0)
	var actual: float = host.music.volume_linear
	assert(is_equal_approx(actual, expected), "%s at %d ms got %f, expected %f" % [host.selected, now, actual, expected])

func finish(task: Dictionary) -> void:
	host.receive("turn.finished", task.merged({"outcome":"completed","total":{"elapsedMs":1000,"tools":{"finished":0}}}))

func run() -> void:
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.client.up = true
	var first := {"app":"codex","turn":"one","session":1}
	var second := {"app":"claude","turn":"two","session":2}
	host.receive("turn.started", first)
	host.receive("turn.started", second)
	finish(first)
	level(400000, 0.4)
	finish(second)
	level(400000, 0.4)
	host.receive("question.asked", first)
	level(520000, 0.4)
	level(522500, 0.3)
	level(525000, 0.2)
	level(699999, 0.2)
	for key in ["voyage", "kart", "live-type", "plane"]:
		host.select_view(key)
		level(700000, 0.2)
		level(702500, 0.11)
		level(705000, 0.02)
	# The selected level and manual show take precedence without changing idle time.
	host.music.next_genre()
	level(706000, 0.02)
	host.view.toggle_airshow()
	level(706000, 0.4)
	host.settings.set_muted(true)
	level(706000, 0.0)
	host.view.toggle_airshow()
	host.settings.set_muted(false)
	host.settings.write("play_voice", true)
	host.settings.write("music", 0)
	for key in ["voyage", "kart", "live-type", "plane"]:
		host.select_view(key)
		level(706000, 0.0)
		assert(host.speech.listening())
	host.settings.write("music", 50)
	level(706000, 0.01)
	assert(is_equal_approx(host.settings.gain("effects"), 0.4) and host.settings.read("voice") == 100)
	host.settings.write("music", 100)
	host.view.switch_view(true)
	level(706000, 0.0)
	host.view.switch_view(false)
	level(706000, 0.02)
	# A short turn can both start and finish between frames.
	host.music_fade.idle_since = Time.get_ticks_msec() - 305000
	host.receive("turn.started", first)
	finish(first)
	var rise: int = host.music_fade.rising_since
	level(rise, 0.02)
	level(rise + 2500, 0.21)
	level(rise + 5000, 0.4)
	# Work interrupts the second fade. A reader gap cannot invent a finish.
	host.view.act.begin(second, 0.0)
	rise += 302500
	level(rise, 0.11)
	host.client.up = false
	host.view.act.clear()
	level(rise + 2500, 0.255)
	level(rise + 5000, 0.4)
	level(rise + 400000, 0.4)
	host.client.up = true
	host.view.act.begin(first, 0.0)
	host.view.act.clock += 901.0
	level(rise + 400000, 0.4)
	level(rise + 705000, 0.02)
	print("Desktop idle music passed in all views")
	quit()
