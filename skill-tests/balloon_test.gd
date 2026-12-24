# Observe the packaged scene, including commits arriving during a replay.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	while not scene.client.up: await process_frame
	for step in ["start", "advance", "amend", "other", "linked", "sync", "detach", "detached", "switch", "sibling", "rewrite", "replay", "idle"]:
		if step == "replay":
			scene.view.controls.back[0].pressed.emit()
			while scene.replay.waiting: await process_frame
			if not scene.replay.playing:
				quit(2)
				return
			scene.replay.paused = true
		if scene.session_count != 1 or scene.client.visible_text != "Checking the flight path.":
			quit(3)
			return
		print("step ", step, " ", scene.view.live.balloons.size())
		await create_timer(3.4).timeout
	scene.replay.go_live()
	print("final balloons ", scene.view.live.balloons.size())
	quit()
