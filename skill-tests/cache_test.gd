# Relaunch the packaged viewer. Observe restoration before any new inference.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var n = host.narrator
	host.client.evidence_ready.disconnect(n.generate)
	while not host.client.up: await process_frame
	if n.story.headline != "": return quit(1)
	n.models.assign([n.DEFAULT])
	n.choose(n.DEFAULT)
	for tick in 50:
		if not n.restore_pending: break
		await create_timer(0.1).timeout
	if n.restore_pending or n.story.headline != host.arg("expected"): return quit(2)
	if n.story.streams.size() != host.arg("points").to_int(): return quit(3)
	print("cache restart passed")
	quit()
