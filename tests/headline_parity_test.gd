# Follow real log appends. Observe the Plane headline when PCM enters the player.
extends SceneTree
var finished := 0

func _initialize(): run.call_deferred()

func run():
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	current_scene = host
	while not host.client.up: await process_frame
	var kind = host.arg("kind")
	host.settings.write("play_voice", true)
	host.settings.write("speaker", "qwen")
	if host.arg("base") != "":
		assert(host.narrator.configure(host.arg("base"), ""))
		host.narrator.resume_model("fixture")
	print("start fixture")
	while current_scene == host: await process_frame
	host = current_scene
	assert(host.client.label == "other")
	host.client.activity.connect(func(event, data):
		if event == "turn.finished" and data.app == kind: finished += 1)
	var voice = host.speech.qwen
	for i in 4:
		if i == 3:
			assert(finished == 1)
			print("next fixture")
			while host.client.active.is_empty(): await process_frame
			assert(finished == 1)
			print("finish fixture")
		while not voice.started or voice.played == 0: await process_frame
		var headline = host.view.pops.heads.back().name
		assert(host.showing.app == kind and voice.job.text == headline)
		print("played ", headline)
		while voice.saying != 0: await process_frame
	while host.delivering(): await process_frame
	assert(finished == 2 and voice.line == 4)
	quit()
