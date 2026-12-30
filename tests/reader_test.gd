# Run the real session reader without a scene and print what it reports, one JSON object per line.
extends SceneTree

func arg(key: String, fallback := "") -> String:
	for value in OS.get_cmdline_user_args():
		if value.begins_with("--" + key + "="): return value.trim_prefix("--" + key + "=")
	return fallback

func show(name: String, data) -> void: print("@", JSON.stringify([name, data]))

func _initialize() -> void:
	var client = load("res://common/session.gd").new()
	client.status.connect(func(state, count):
		show("status", [state, count])
		if state == "watching" and arg("replay") != "": client.since = 1.0)
	client.activity.connect(show)
	if arg("flip") != "": client.activity.connect(func(event, _d): if event == "turn.finished": client.words = false; client.labels = false)
	client.changes.connect(func(now): show("changes", now))
	if arg("count") != "": client.status.connect(func(_state, _count): client.count_changes())
	client.narration.connect(func(text):
		show("headline", text)
		if client.saying: show("spoken", [client.speaker, text]))
	client.snapshot.connect(func(rows, _limited): show("replay", rows))
	root.add_child(client)
	client.follow_project(arg)
