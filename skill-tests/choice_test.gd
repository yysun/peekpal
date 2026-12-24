# One launch of the packaged viewer with a stand-in for Ollama. Optionally pick a model, as the menu does.
extends SceneTree
class Stub extends "res://common/ollama.gd":
	var names := []
	var remote := false
	func fetch(route: String, _data: Dictionary, http: HTTPRequest) -> Dictionary:
		http.queue_free()
		await get_tree().create_timer(0.1).timeout
		if route == "tags": return {"models":names.map(func(n): return {"name":n})}
		return {"capabilities":["completion"],"remote_host":"elsewhere","model_info":{"size":42}} if remote else {"capabilities":["completion"],"model_info":{"size":42}}

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	var n := Stub.new()
	n.names = Array(host.arg("has").split(",", false))
	n.remote = host.arg("remote") == "on"
	host.narrator.free()
	host.narrator = n
	root.add_child(host)
	host.client.evidence_ready.disconnect(n.generate)
	if host.arg("show") != "": host.picker.item_selected.emit(host.VIEWS.keys().find(host.arg("show")))
	if host.arg("early") == "off": host.models.item_selected.emit(0) # Before the check at launch is done.
	while n.discovering: await process_frame
	await process_frame
	print("started ", n.model if n.model != "" else "none")
	if host.arg("later") != "": # Ollama comes up, and then a message is sent.
		n.names = Array(host.arg("later").split(",", false))
		host.receive("tool.started", {"turn":"1-a","session":1,"app":"claude","tool":"t","kind":"read"})
		if n.discovering: return quit(1)
		host.receive("turn.started", {"turn":"1-a","session":1,"app":"claude"})
		while n.discovering: await process_frame
		await process_frame
		print("message ", n.model if n.model != "" else "none")
	if host.arg("pick") != "":
		n.discover()
		while n.discovering: await process_frame
		await process_frame
		for i in host.models.item_count:
			if host.models.get_item_text(i) == host.arg("pick"): host.models.item_selected.emit(i)
		print("picked ", n.model if n.model != "" else "none", " menu ", host.models.text)
	quit()
