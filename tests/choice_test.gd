# One launch of the packaged viewer with a stand-in for Ollama. Optionally pick a model, as the menu does.
extends SceneTree
class Stub extends "res://common/story_server.gd":
	var calls := []
	var names := []
	var remote := false
	var embed := false
	func fetch(route: String, _data: Dictionary, http: HTTPRequest) -> Dictionary:
		calls.append(route)
		http.queue_free()
		await get_tree().create_timer(0.1).timeout
		if route == "tags": return {"models":names.map(func(n): return {"name":n})}
		if route == "generate": return {"done":true}
		if embed: return {"capabilities":["embedding"],"model_info":{"size":42}}
		return {"capabilities":["completion"],"remote_host":"elsewhere","model_info":{"size":42}} if remote else {"capabilities":["completion"],"model_info":{"size":42}}

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	var n := Stub.new()
	n.names = Array(host.arg("has").split(",", false))
	n.remote = host.arg("remote") == "on"
	n.embed = host.arg("matrix") == "on"
	host.narrator.free()
	host.narrator = n
	root.add_child(host)
	host.client.evidence_ready.disconnect(n.generate)
	if host.arg("show") != "": host.picker.item_selected.emit(host.VIEWS.keys().find(host.arg("show")))
	if host.arg("early") == "off": host.models.item_selected.emit(0)
	if host.selected == "plane": print("first ", host.view.star.app)
	if host.arg("works") != "": host.receive("turn.started", {"turn":"1-b","session":1,"app":host.arg("works")})
	# A headline alone never changes the lead or its color.
	if host.arg("says") != "":
		host.client.speaker = host.arg("says")
		host.enqueue_headline("A headline")
		print("lead ", host.view.star.app)
	while n.discovering or n.loading != null: await process_frame
	await process_frame
	if host.arg("early") == "off":
		if n.calls != ["tags"]: return quit(8)
	elif n.model == "":
		if not n.calls.is_empty(): return quit(8)
	else:
		if host.models.text != n.model: return quit(8)
		var expected := ["tags"]
		if n.model in n.names:
			expected.append("show")
			if not n.remote and not n.embed: expected.append("generate")
		if n.calls != expected: return quit(8)
	n.calls.clear()
	var source = host.screen.headline_source
	if source.text != ("Agent messages" if n.model == "" else n.model): return quit(9)
	print("started ", n.model if n.model != "" else "none")
	if n.embed:
		# Each model is eligible when the menu opens, then changes before the click.
		var saved := n.model
		for fault in ["missing", "embed", "remote"]:
			host.models.item_selected.emit(0)
			n.names = [saved]
			n.embed = false
			n.remote = false
			await n.discover()
			assert(n.models == [saved])
			n.calls.clear()
			if fault == "missing": n.names.clear()
			n.embed = fault == "embed"
			n.remote = fault == "remote"
			host.models.item_selected.emit(1)
			while n.loading != null: await process_frame
			assert(n.calls == (["tags"] if fault == "missing" else ["tags","show"]))
		print("matrix passed")
	if host.arg("later") != "":
		n.names = Array(host.arg("later").split(",", false))
		host.receive("turn.started", {"turn":"1-a","session":1,"app":"claude"})
		if not n.calls.is_empty(): return quit(1)
		await n.generate({"sessions":[{}]})
		print("message ", "sent" if "chat/completions" in n.calls else "skipped")
	if host.arg("pick") != "":
		var menu = host.models
		if host.arg("settings") == "on":
			host.screen.open()
			host.screen.show_page(host.screen.PAGES.find("Headlines"))
			if not n.calls.is_empty(): return quit(10)
			menu = source
		menu.show_popup()
		if not n.discovering or menu.get_item_text(menu.item_count - 1) != "Checking models…": return quit(11)
		while n.discovering: await process_frame
		await process_frame
		menu.get_popup().hide()
		if n.calls.count("tags") != 1 or "chat/completions" in n.calls: return quit(12)
		for i in menu.item_count:
			if menu.get_item_text(i) == host.arg("pick") and not menu.is_item_disabled(i): menu.item_selected.emit(i)
		while n.loading != null: await process_frame
		if n.calls.count("generate") != int(n.model != ""): return quit(13)
		print("picked ", n.model if n.model != "" else "none", " menu ", host.models.text)
	quit()
