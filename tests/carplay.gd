# Observe the same snapshot the viewer sends to a connected phone.
# Keep the normal reader, display queue and pairing controls intact.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	if host.iphone == null:
		push_error("iPhone sharing unavailable")
		quit(1)
		return
	var last := ""
	while is_instance_valid(host):
		var text: String = host.iphone.share.snapshot.get("text", "")
		if text != last:
			last = text
			if text in ["Working", "Passed"]: print("Mac snapshot ", text)
		await process_frame
