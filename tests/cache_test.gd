# Exercise the normal startup path, counting even model discovery requests.
extends SceneTree

class Stub extends "res://common/story_server.gd":
	var calls := []
	var prompt := ""
	var burst := false
	var inputs := []
	var busy := false
	var cold := false
	var order := []
	var fault := ""
	signal ready_to_load
	var overlap := false
	var reply := {"meaningful":false,"headline":"Checking playback","workstreams":[]}
	func fetch(route: String, _data: Dictionary, http: HTTPRequest) -> Dictionary:
		http.queue_free()
		calls.append(route)
		if route == "tags": return {"models":[{"name":DEFAULT}]}
		if route == "show":
			if fault == "remote": return {"capabilities":["completion"],"model_info":{"size":42},"cloud":true}
			return {"capabilities":["embedding" if fault == "embed" else "completion"],"model_info":{"size":42}}
		if route == "generate":
			assert(_data == {"model":DEFAULT,"stream":false,"keep_alive":"10m"})
			if cold and order.is_empty(): await get_tree().create_timer(8.25).timeout
			if fault == "pause": await ready_to_load
			if fault == "load": return {}
			return {"done":true}
		if cold:
			if _data.response_format.json_schema.name != "receipt":
				order.append("summary")
				await get_tree().create_timer(0.25).timeout
				return {}
			order.append(JSON.parse_string(_data.messages[-1].content).request)
		prompt = _data.messages[-1].content
		if _data.response_format.json_schema.name == "receipt":
			return {"choices":[{"message":{"content":JSON.stringify({"receipt":"Roger. You want the replay controls checked too."})}}]}
		if burst:
			if busy: overlap = true
			busy = true
			var chat = JSON.parse_string(prompt.split("\n\n")[1]).sessions[0]
			var fresh = chat.messages.filter(func(m): return m.appended and m.kind != "user")
			inputs.append(fresh.map(func(m): return m.text))
			await get_tree().create_timer(0.15).timeout
			busy = false
			return {"choices":[{"message":{"content":JSON.stringify({"meaningful":false,"headline":"Push confirmed" if inputs.size() == 3 else "Checking remote","workstreams":[]})}}]}
		return {"choices":[{"message":{"content":JSON.stringify(reply)}}]}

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
	if n.restore_pending or n.story.headline != host.arg("expected"): return quit(2)
	if n.story.streams.size() != host.arg("points").to_int(): return quit(3)
	if n.calls != ["tags","show","generate"]: return quit(4)
	n.calls.clear()
	if host.live_text() != host.arg("expected"): return quit(8)
	var heads = host.view.pops.heads
	if host.live_text().is_empty():
		if not heads.is_empty(): return quit(18)
	elif heads.is_empty() or heads[-1].name != host.live_text() or heads[-1].parts.get_child_count() != n.story.streams.size() * 2: return quit(19)
	if host.arg("probe") != "":
		host.select_view("voyage")
		if host.live_text() != host.arg("expected"): return quit(9)
		host.select_view("plane")
		if host.view.pops.heads[-1].name != host.arg("expected"): return quit(10)
		var probe = JSON.parse_string(FileAccess.get_file_as_string(host.arg("probe")))
		host.settings.write("messages","echo")
		for fault in ["remote","embed","load"]:
			n.fault = fault
			await host.acknowledge("Check readiness", 1, [])
			assert(host.receipt_job == null and host.headlines.is_empty())
			assert(n.calls == (["tags","show","generate"] if fault == "load" else ["tags","show"]))
			n.calls.clear()
		n.fault = "pause"
		host.acknowledge("Cancel this before loading finishes", 1, [])
		assert(n.loading != null and host.receipt_job != null)
		host.settings.write("messages","off")
		n.ready_to_load.emit()
		assert(n.calls == ["tags","show","generate"] and n.loading == null)
		assert(host.receipt == "" and host.receipt_job == null and host.headlines.is_empty())
		host.settings.write("messages","echo")
		n.calls.clear()
		n.fault = ""
		n.cold = true
		append(probe.file,probe.followup)
		while n.loading == null: await process_frame
		host.acknowledge("Check the second window too.", 1, [])
		n.generate({"sessions":[{"messages":[{"kind":"progress","text":"Checking now","appended":true}]}]})
		assert(n.pending != null and host.receipt_job != null)
		await create_timer(9.0).timeout
		n.cold = false
		assert(n.order == ["Check the replay controls too.","Check the second window too.","summary"])
		var first := ["tags","show","generate","tags","show","chat/completions"]
		var second := ["tags","show","generate","show","chat/completions"]
		if n.calls != first + second + ["show","chat/completions"] or host.live_text() != host.arg("expected"): return quit(15)
		if JSON.parse_string(n.prompt) != {"request":"Check the second window too."}: return quit(20)
		if not host.receipt.ends_with(". You want the replay controls checked too.") or n.story.streams.size() != 2: return quit(21)
		assert(host.headlines.size() == 1 and host.headlines[0].kind == "user")
		host.view.check_headline = false
		host.view.pops.heads[-1].age = 10.0
		host.advance_delivery()
		assert(host.showing.kind == "user" and host.headlines.is_empty())
		n.calls.clear()
		append(probe.file,probe.tool)
		await create_timer(1.6).timeout
		if not n.calls.is_empty(): return quit(5)
		append(probe.file,probe.answer)
		for tick in 50:
			if not n.calls.is_empty(): break
			await create_timer(0.1).timeout
		if n.calls != ["show","chat/completions"]: return quit(6)
		for tick in 60:
			if host.receipt == "": break
			await create_timer(0.1).timeout
		if not n.prompt.contains(host.arg("expected")) or not n.prompt.contains("Check the replay controls too."): return quit(7)
		if host.live_text() != "Checking playback" or host.view.pops.heads[-1].name != "Checking playback": return quit(11)
		if n.story.streams.size() != host.arg("points").to_int(): return quit(14)
		# The first meaningful update must pass the same filter as a model selected from the menu.
		n.reply = {"meaningful":true,"headline":"Playback verified","workstreams":[
			{"name":"Playback","changed":"Playback works","open":""},
			{"name":"Controls","changed":"Controls stay aligned","open":""}]}
		await n.generate({"sessions":[{"messages":[{"kind":"answer","text":"Playback verified","appended":true}]}]})
		if host.view.pops.heads[-1].name != "Checking playback": return quit(18)
		host.view.check_headline = false
		host.view.pops.heads[-1].age = 10.0
		host.advance_delivery()
		if host.live_text() != "Playback verified" or host.view.pops.heads[-1].name != "Playback verified": return quit(12)
		if n.story.streams.size() != 4 or host.view.pops.heads[-1].parts.get_child_count() != 8: return quit(13)
		var headlines := []
		n.changed.connect(func(): headlines.append(n.story.headline))
		var points := n.story.streams.duplicate(true)
		n.burst = true
		append(probe.file,probe.burst)
		for tick in 60:
			if headlines.size() == 3: break
			await create_timer(0.1).timeout
		if n.overlap or n.inputs != [["Checking the remote."],["Checking the remote."],["The push succeeded."]]: return quit(16)
		if headlines != ["Checking remote","Checking remote","Push confirmed"] or n.story.streams != points: return quit(17)
	print("cache restart passed")
	quit()
