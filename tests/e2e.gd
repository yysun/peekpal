# Observe the packaged host after its normal handlers have run.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.client.activity.connect(func(event: String, data: Dictionary):
		if event == "git.changed" and data.commits == 1 and data.committed.added == 1:
			print("commit observed")
		if event == "turn.finished" and data.outcome == "completed" and data.total.tools.finished == 2 and host.view.act.turns.is_empty():
			print("view completed")
			host.queue_free()
			# Let the mixer release the stopped audio before Godot exits.
			create_timer(0.25).timeout.connect(quit))
