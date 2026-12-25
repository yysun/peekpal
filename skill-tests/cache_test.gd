# Exercise the normal startup path, counting even model discovery requests.
extends SceneTree

class Stub extends "res://common/ollama.gd":
	var calls := []
	func fetch(route: String, _data: Dictionary, http: HTTPRequest) -> Dictionary:
		http.queue_free()
		calls.append(route)
		if route == "tags": return {"models":[{"name":DEFAULT}]}
		if route == "show": return {"capabilities":["completion"],"model_info":{"size":42}}
		return {"message":{"content":JSON.stringify({"meaningful":false})}}

func _initialize() -> void:
	run.call_deferred()

func append(path: String, data: String) -> void:
	var file := FileAccess.open(path,FileAccess.READ_WRITE)
	file.seek_end()
	file.store_string(data)
	file.close()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	var n := Stub.new()
	host.narrator.free()
	host.narrator = n
	root.add_child(host)
	while not host.client.up: await process_frame
	if n.restore_pending or host.live_text() != host.arg("expected"): return quit(2)
	if n.story.streams.size() != host.arg("points").to_int(): return quit(3)
	if not n.calls.is_empty(): return quit(4)
	if host.arg("probe") != "":
		var probe = JSON.parse_string(FileAccess.get_file_as_string(host.arg("probe")))
		append(probe.file,probe.tool)
		await create_timer(1.6).timeout
		if not n.calls.is_empty(): return quit(5)
		append(probe.file,probe.answer)
		for tick in 50:
			if not n.calls.is_empty(): break
			await create_timer(0.1).timeout
		if n.calls != ["tags","show","chat"]: return quit(6)
		if host.live_text() != host.arg("expected"): return quit(7)
	print("cache restart passed")
	quit()
