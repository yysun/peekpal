# Count draw calls of the packaged viewer as its window is minimized and restored.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func minimize(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED if on else DisplayServer.WINDOW_MODE_WINDOWED)
	await create_timer(1.2).timeout # The Dock animation.

# The busiest of ten frames.
func draws(label: String) -> int:
	var most := 0
	for i in 10:
		await process_frame
		most = maxi(most, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("draws ", label, " ", most)
	return most

func run() -> void:
	AudioServer.set_bus_mute(0, true)
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	await create_timer(1.0).timeout
	for key in host.VIEWS:
		host.select_view(key)
		await create_timer(0.3).timeout
		if await draws(key) == 0: return quit(2)
		await minimize(true)
		if await draws(key + " minimized") != 0: return quit(3)
		# The host still delivers headlines.
		host.clear_delivery()
		host.enqueue_headline("News for " + key)
		await process_frame
		if host.showing.get("text") != "News for " + key: return quit(4)
		await minimize(false)
		if await draws(key + " restored") == 0: return quit(5)
	# A turn elsewhere replaces the host. The new one takes over a window that rests.
	await minimize(true)
	host.free()
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	await create_timer(0.5).timeout
	if await draws("replaced") != 0: return quit(6)
	await minimize(false)
	if await draws("replaced restored") == 0: return quit(7)
	host.queue_free()
	create_timer(0.25).timeout.connect(quit)
