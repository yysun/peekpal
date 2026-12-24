extends SceneTree
class Stub extends "res://common/ollama.gd":
	var calls := []
	var reply := {}
	var delayed := false
	var remote := false
	func fetch(route: String, data: Dictionary, http: HTTPRequest) -> Dictionary:
		if delayed and route == "chat": add_child(http)
		else: http.queue_free()
		calls.append([route,data])
		match route:
			"tags": return {"models":[{"name":"gemma4:e4b"},{"name":"chat:cloud"},{"name":"alias"},{"name":"embed"}]}
			"show": return {"capabilities":["embedding" if data.model == "embed" else "completion"], "model_info":{"size":42}} if data.model != "alias" and not remote else {"capabilities":["completion"],"remote_host":"elsewhere","model_info":{"size":42}}
		if delayed: await get_tree().create_timer(0.35).timeout
		return reply

func _initialize() -> void:
	run.call_deferred()

func append(path: String, data: String) -> void:
	var f := FileAccess.open(path,FileAccess.READ_WRITE)
	f.seek_end()
	f.store_string(data)

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var oracle = JSON.parse_string(FileAccess.get_file_as_string(host.arg("oracle")))
	var stub := Stub.new()
	root.add_child(stub)
	stub.unsafe = host.client.pattern
	host.client.narrator = stub
	host.client.evidence_ready.connect(stub.generate)
	while not host.client.up: await process_frame
	if not stub.calls.is_empty(): return quit(1)
	stub.discover()
	if stub.models != ["gemma4:e4b"]: return quit(2)
	stub.choose("gemma4:e4b")
	for i in 2:
		stub.reply = {"message":{"content":JSON.stringify(oracle.replies[i])}}
		if i == 1:
			append(oracle.file,oracle.later.left(27))
			await create_timer(1.0).timeout
			if stub.calls.size() != 6: return quit(3)
			append(oracle.file,oracle.later.substr(27))
			stub.next_start = 0
		for tick in 60:
			if stub.story.streams.size() == i+1: break
			await create_timer(0.1).timeout
		if stub.story.streams.size() != i+1: return quit(4)
		var req = JSON.parse_string(JSON.stringify(stub.calls[-1][1]))
		if req != oracle.requests[i]:
			# All evidence is synthetic. Emit only mismatched keys.
			for key in req:
				if req[key] != oracle.requests[i].get(key): print("mismatch ",key)
			return quit(5)
	var count := stub.calls.size()
	stub.next_start = 0
	append(oracle.file,oracle.tool)
	await create_timer(1.2).timeout
	if stub.calls.size() != count: return quit(6)
	# Two new eligible files in one scan, with identical item and turn IDs.
	var contents := FileAccess.get_file_as_string(oracle.file)
	var original_id = JSON.parse_string(contents.get_slice("\n",0)).payload.id
	for digit in ["1","2"]:
		var id: String = digit.repeat(8)+"-1234-1234-1234-123456789012"
		var out := FileAccess.open(oracle.file.replace(original_id,id),FileAccess.WRITE)
		out.store_string(contents.replace(original_id,id))
		out.close()
	for tick in 45:
		if stub.calls.size() > count: break
		await create_timer(0.1).timeout
	if stub.calls.size() != count+2: return quit(22)
	var section = stub.calls.back()[1].messages[1].content.split("\n\n")[1]
	if JSON.parse_string(section).sessions.size() != 2: return quit(23)
	var evidence := {"sessions":[{}],"overview":{}}
	for bad in [{},{"message":{"content":"bad json"}},{"message":{"content":JSON.stringify({"meaningful":false})}},{"message":{"content":JSON.stringify({"meaningful":true,"headline":"password=private","workstreams":oracle.replies[0].workstreams})}}]:
		stub.reply = bad
		stub.next_start = 0
		stub.generate(evidence)
		if stub.story.headline != oracle.replies[1].headline: return quit(7)
	stub.remote = true
	var before := stub.calls.size()
	stub.next_start = 0
	stub.generate(evidence)
	if stub.calls.size() != before+1 or stub.calls[-1][0] != "show": return quit(8)
	stub.remote = false
	stub.reset()
	for update in oracle.updates: stub.story.merge(update)
	if stub.story.streams != oracle.expected.streams or stub.story.context != oracle.expected.context or stub.story.headline != oracle.expected.headline: return quit(9)
	stub.delayed = true
	stub.reply = {"message":{"content":JSON.stringify(oracle.replies[0])}}
	stub.generate(evidence)
	stub.generate(evidence)
	if stub.pending == null: return quit(10)
	stub.choose("")
	await create_timer(0.5).timeout
	if not stub.story.streams.is_empty() or stub.pending != null: return quit(11)
	host.client.narrator = host.narrator
	stub.queue_free()
	print("controlled narration passed")
	if not "--real" in OS.get_cmdline_user_args(): return quit(0)
	var menu = host.models
	var n = host.narrator
	if menu.text != "No Ollama" or n.discovering or menu.get_global_rect().intersects(host.picker.get_global_rect()): return quit(12)
	menu.show_popup()
	while n.discovering: await process_frame
	if not "gemma4:e4b" in n.models or "qwen3-embedding:0.6b" in n.models: return quit(13)
	menu.get_popup().hide()
	menu.item_selected.emit(n.models.find("gemma4:e4b")+1)
	var lines = oracle.later.split("\n",false)
	var start := {"type":"event_msg","payload":{"type":"task_started","turn_id":"another"},"timestamp":JSON.parse_string(lines[0]).timestamp}
	append(oracle.file,JSON.stringify(start)+"\n"+oracle.later.replace("test-turn","another"))
	for tick in 1250:
		if n.story.headline != "": break
		if n.next_start > 0 and n.pending == null: return quit(14)
		await create_timer(0.1).timeout
	if n.story.streams.is_empty(): return quit(15)
	var version = n.next_start
	for index in [1,2,3,0]:
		host.picker.item_selected.emit(index)
		await process_frame
		if index == 3:
			var story = host.view.parse(host.view.live_story)
			if story.streams[0].chg != n.story.streams[0].changed or story.streams[0].open != n.story.streams[0].open or story.head != "PeekPal · " + n.story.headline: return quit(16)
		if index == 0 and host.view.pops.heads[-1].parts.get_child_count() == 0: return quit(17)
		if host.live_text() != n.story.headline or n.next_start != version: return quit(18)
	host.replay.playing = true
	host.replay.headline.emit("Original")
	if host.view.pops.heads[-1].name != "Original": return quit(19)
	host.replay.go_live()
	if host.view.pops.heads[-1].name != n.story.headline or n.next_start != version: return quit(20)
	menu.item_selected.emit(0)
	if host.live_text() != host.client.visible_text or menu.text != "No Ollama" or not n.story.streams.is_empty(): return quit(21)
	print("real narration passed")
	quit(0)
