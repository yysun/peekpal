extends SceneTree
const LINE := "I am checking the layout of the replay controls to make sure the new view picker stays clear of the buttons."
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
			"tags": return {"models":[{"name":"chat"},{"name":"chat:cloud"},{"name":"alias"},{"name":"embed"}]}
			"show": return {"capabilities":["embedding" if data.model == "embed" else "completion"], "model_info":{"size":42}} if data.model != "alias" and not remote else {"capabilities":["completion"],"remote_host":"elsewhere","model_info":{"size":42}}
		if delayed: await get_tree().create_timer(0.35).timeout
		return reply

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var stub := Stub.new()
	root.add_child(stub)
	stub.unsafe = host.client.pattern
	stub.update(LINE)
	await create_timer(0.55).timeout
	if not stub.calls.is_empty(): return quit(1)
	stub.discover()
	if stub.models != ["chat"]: return quit(2)
	stub.choose("chat")
	stub.update("Session 2 — " + LINE)
	stub.reply = {"message":{"content":JSON.stringify({"headline":"Checking controls"})}}
	await create_timer(0.6).timeout
	if stub.headline != "Session 2 — Ollama · Checking controls": return quit(3)
	var body = stub.calls[-1][1]
	if body.messages.size() != 2 or body.messages[1].content != LINE or body.model != "chat": return quit(4)
	for bad in [{},{"message":{"content":"bad json"}},{"message":{"content":JSON.stringify({"headline":"password=private"})}}]:
		stub.reply = bad
		stub.update(LINE,true)
		await create_timer(0.55).timeout
		if stub.headline != "": return quit(5)
	stub.remote = true
	var before := stub.calls.size()
	stub.update(LINE,true)
	await create_timer(0.55).timeout
	if stub.calls.size() != before+1 or stub.calls[-1][0] != "show" or not stub.headline.is_empty(): return quit(16)
	stub.remote = false
	stub.delayed = true
	stub.reply = {"message":{"content":JSON.stringify({"headline":"Obsolete headline"})}}
	stub.update(LINE,true)
	await create_timer(0.55).timeout
	stub.update("Replacement message")
	stub.update(LINE)
	await create_timer(0.35).timeout
	if stub.headline != "": return quit(14)
	await create_timer(0.2).timeout
	stub.update("")
	await create_timer(0.4).timeout
	if stub.headline != "": return quit(15)
	stub.queue_free()
	print("controlled narration passed")
	if not "--real" in OS.get_cmdline_user_args(): return quit(0)
	while not host.client.up: await process_frame
	var menu = host.models
	var n = host.narrator
	if menu.text != "No Ollama" or n.discovering or menu.get_global_rect().intersects(host.picker.get_global_rect()): return quit(6)
	menu.show_popup()
	while n.discovering: await process_frame
	await process_frame
	print("local chat models ", n.models, " popup ", menu.get_popup().size)
	if not "gemma4:e4b" in n.models or "qwen3-embedding:0.6b" in n.models: return quit(7)
	menu.get_popup().hide()
	host.client.show(LINE)
	menu.item_selected.emit(n.models.find("gemma4:e4b")+1)
	if host.live_text() != LINE: return quit(8)
	while n.pending == null and n.headline.is_empty(): await process_frame
	menu.item_selected.emit(0)
	if n.pending != null or host.live_text() != LINE: return quit(9)
	if "llama3.2:3b" in n.models: menu.item_selected.emit(n.models.find("llama3.2:3b")+1)
	menu.item_selected.emit(n.models.find("gemma4:e4b")+1)
	while n.headline.is_empty(): await process_frame
	print("synthetic result ",n.headline)
	var version = n.revision
	for index in [1,2,3,0]:
		host.picker.item_selected.emit(index)
		await process_frame
		if host.live_text() != n.headline or n.revision != version: return quit(10)
	host.replay.playing = true
	host.replay.headline.emit(LINE)
	if host.view.pops.heads[-1].name != LINE: return quit(11)
	host.replay.go_live()
	if host.view.pops.heads[-1].name != n.headline or n.revision != version: return quit(12)
	menu.item_selected.emit(0)
	if host.live_text() != LINE or menu.text != "No Ollama": return quit(13)
	print("real narration passed")
	quit(0)
