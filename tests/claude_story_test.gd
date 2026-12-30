# Stories from Claude Code chats alone, through the real reader, with a stand-in for Ollama.
extends SceneTree
class Stub extends "res://common/story_server.gd":
	var calls := []
	var reply := {}
	func fetch(route: String, data: Dictionary, http: HTTPRequest) -> Dictionary:
		http.queue_free()
		if route == "show": return {"capabilities":["completion"],"model_info":{"size":42}}
		calls.append(JSON.parse_string(JSON.stringify(data)))
		return reply

func _initialize() -> void:
	run.call_deferred()

func append(path: String, text: String) -> void:
	var file := FileAccess.open(path,FileAccess.READ_WRITE)
	file.seek_end(); file.store_string(text); file.close()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	var n := Stub.new()
	host.narrator.free()
	host.narrator = n
	root.add_child(host)
	var oracle = JSON.parse_string(FileAccess.get_file_as_string(host.arg("oracle")))
	while not host.client.up: await process_frame
	n.models.assign(["gemma4:e4b"])
	n.reply = {"choices":[{"message":{"content":JSON.stringify(oracle.replies[0])}}]}
	n.choose("gemma4:e4b")
	var count: int = oracle.replies.size()
	for i in count:
		if i > 0:
			n.reply = {"choices":[{"message":{"content":JSON.stringify(oracle.replies[i])}}]}
			for part in oracle.later[i-1]: # Each part is read in a scan of its own.
				append(oracle.file,part)
				await create_timer(1.6 if oracle.later[i-1].size() > 1 else 0.0).timeout
		for tick in 60:
			if n.calls.size() == i+1: break
			await create_timer(0.1).timeout
		if n.calls.size() != i+1: return quit(10+i)
		await process_frame
		print("request ", JSON.stringify(n.calls[i]))
		if n.story.headline != oracle.replies[i].headline: return quit(20+i)
		if n.by.get("original") != oracle.originals[i]: return quit(85)
		if n.by.app != "claude" or n.by.session != 1 or (not host.client.active.is_empty() and not host.client.active.has(n.by.turn)): return quit(30+i) # The chat and plane it is about.
	append(oracle.file,oracle.tool)
	await create_timer(1.6).timeout
	if n.calls.size() != count: return quit(9)
	print("claude stories passed")
	quit()
