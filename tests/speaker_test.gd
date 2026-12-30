extends SceneTree
# Which plane said the headline, from the reader's events to the view, also when two agents speak in turn.
class Share extends "res://common/iphone/mac.gd":
	var sent := []
	func current() -> bool: return true
	func send_event(event: String, clean: Dictionary) -> void: sent.append([event, clean])

# A summary takes as long as the test wants.
class Slow extends "res://common/story_server.gd":
	signal written
	var title := ""
	func fetch(route: String, _data: Dictionary, http: HTTPRequest) -> Dictionary:
		http.queue_free()
		if route == "show": return {"capabilities":["completion"],"model_info":{"size":42}}
		await written
		return {"choices":[{"message":{"content":JSON.stringify({"meaningful":false,"headline":title,"workstreams":[]})}}]}

func _initialize() -> void: run.call_deferred()

func tell(host, events: Array) -> void:
	host.client.dispatch({"state":"watching","count":2,"events":events.map(func(e): return {"event":e[0],"data":e[1]})})

func fly(v, seconds: float) -> void:
	for i in int(seconds * 20):
		v._process(0.05)
		if i % 4 == 0: await process_frame # The words pop in with the engine's own clock.

func check(ok: bool, what: String) -> void:
	if ok: return
	push_error(what); quit(1)

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	host.narrator.free(); host.narrator = Slow.new()
	root.add_child(host)
	for i in 5: await process_frame
	Engine.time_scale = 30.0
	host.set_process(false); host.client.set_process(false); host.narrator.model = ""
	var v = host.view; v.set_process(false); v.awake = 1.0; v.awake_to = 1.0
	var total := {"elapsedMs":1000}
	tell(host, [["turn.started", {"turn":"a","app":"claude","session":1,"total":total}]])
	await fly(v, 8.0)
	tell(host, [["progress", {"turn":"a","app":"claude","session":1,"text":"First from Claude"}]])
	host.advance_delivery(); await fly(v, 1.0)
	check(v.speaker == "a", "the speaker of a lone plane is unknown")
	check(v.speaking() == null, "one plane needs no dashes")
	tell(host, [["turn.started", {"turn":"b","app":"codex","session":2,"total":total}]])
	await fly(v, 8.0)
	tell(host, [["progress", {"turn":"a","app":"claude","session":1,"text":"First with two"}]])
	host.advance_delivery(); await fly(v, 1.0)
	check(v.speaking() != null and v.speaking() == v.pilot("a"), "the first headline is not Claude's")
	# Both speak at once. The second waits, and the dashes wait with it.
	tell(host, [["progress", {"turn":"b","app":"codex","session":2,"text":"Then from Codex"}], ["progress", {"turn":"a","app":"claude","session":1,"text":"Claude again"}]])
	var order := []
	for i in 100:
		await fly(v, 0.2); host.advance_delivery()
		var h: String = v.pops.heads[-1].name
		if order.is_empty() or order[-1][0] != h: order.append([h, v.speaker])
	order = order.filter(func(one): return not one[0].contains("First"))
	check(order.size() == 2 and order[0][0].ends_with("Then from Codex") and order[0][1] == "b" and order[1][0].ends_with("Claude again") and order[1][1] == "a", "wrong speakers " + str(order))
	check(not v.dashes.visible and v.pops.heads[-1].held, "the dashes stay too long")
	tell(host, [["progress", {"turn":"a","app":"claude","session":1,"text":"A last word"}]])
	host.advance_delivery(); await fly(v, 1.0)
	check(v.dashes.visible and v.dashes.plane == v.pilot("a"), "no dashes above the speaker")
	var sizes := []
	for i in 12: await fly(v, 0.05); sizes.append(v.dashes.dashes[0].scale.x)
	check(sizes.max() - sizes.min() > 0.5, "the dashes do not flash") # A whole beat, between 0.45 and 1.15.
	v.set_photo(true); await fly(v, 0.5)
	check(not v.dashes.visible, "dashes in a photo")
	v.set_photo(false); await fly(v, 0.5)
	check(v.dashes.visible, "no dashes after the photo")
	var cue = v.pops.cue(v.pilot("a"), "Hello")
	# Give the dashes half a second without letting the accelerated clock expire the words.
	for i in 10: v._process(0.05)
	check(cue.visible and not v.dashes.visible, "the dashes cover the words above the plane")
	cue.free()
	await fly(v, 0.7)
	check(v.dashes.visible, "the dashes did not come back")
	# Ollama writes about Claude's message while Codex speaks. Then about Codex's while Claude does.
	var n = host.narrator; n.models.assign(["m"]); n.model = "m"
	for one in [["a","claude","b","codex"],["b","codex","a","claude"]]:
		n.title = "Summary of " + one[0]
		n.generate({"sessions":[{"messages":[]}], "by":{"turn":one[0],"app":one[1]}})
		tell(host, [["progress", {"turn":one[2],"app":one[3],"session":1,"text":"Meanwhile"}]])
		await process_frame
		n.written.emit()
		for i in 60:
			await fly(v, 0.2); host.advance_delivery()
			if v.pops.heads[-1].name == n.title: break
		await fly(v, 2.0)
		check(v.pops.heads[-1].name == n.title and v.speaker == one[0] and v.dashes.plane == v.pilot(one[0]), "the summary of %s is marked on %s" % [one[0], v.speaker])
		host.display_live() # As after a change of view.
		check(v.speaker == one[0], "showing it again marks " + v.speaker)
	n.model = ""
	tell(host, [["turn.finished", {"turn":"b","app":"codex","session":2,"outcome":"completed","total":{"elapsedMs":2000,"tools":{"finished":0}}}]])
	await fly(v, 2.0)
	check(v.speaking() == null and not v.dashes.visible, "the dashes stay with one plane")
	# The phone gets the handle its planes go by, and none for a turn it never saw.
	var share := Share.new(); share.paired = true; share.mirror = true; share.state = "watching"; share.source = host.client
	share.forward("turn.started", {"turn":"long-real-name","app":"codex","session":1})
	share.headline("From Codex", [], "codex", "long-real-name")
	check(share.sent.size() == 2 and share.sent[1][1].turn == share.sent[0][1].turn and share.sent[1][1].turn != "long-real-name", "wrong handle " + str(share.sent))
	share.headline("From nobody", [], "codex", "unseen")
	check(not share.sent[2][1].has("turn"), "handle for an unseen turn")
	share.free()
	print("headline speaker passed"); quit()
