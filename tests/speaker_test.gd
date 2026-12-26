extends SceneTree
# Which plane said the headline, from the reader's events to the view, also when two agents speak in turn.
class Share extends "res://common/iphone/mac.gd":
	var sent := []
	func current() -> bool: return true
	func send_event(event: String, clean: Dictionary) -> void: sent.append([event, clean])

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
	check(v.dashes.visible and v.dashes.plane == v.pilot("a"), "the dashes left before the headline")
	var sizes := {}
	for i in 12: await fly(v, 0.05); sizes[snappedf(v.dashes.dashes[0].scale.x, 0.1)] = true
	check(sizes.size() > 3, "the dashes stopped flashing")
	v.pops.cue(v.pilot("a"), "Hello"); await fly(v, 0.5)
	check(not v.dashes.visible, "the dashes cover the words above the plane")
	tell(host, [["progress", {"turn":"a","app":"claude","session":1,"text":"A last word"}]])
	host.advance_delivery(); await fly(v, 2.0)
	for l in v.pilot("a").get_children(): if l.has_meta("cue"): l.free()
	await fly(v, 1.0)
	check(v.dashes.visible, "the dashes did not come back")
	v.set_photo(true); await fly(v, 1.0)
	check(not v.dashes.visible, "dashes in a photo")
	v.set_photo(false); await fly(v, 1.0)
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
