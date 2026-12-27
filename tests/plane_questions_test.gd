# Follow two unanswered prompts through the real Plane scene without a window.
extends SceneTree

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.settings.write("events", true)
	var v = host.view
	var cx := {"app":"codex","turn":"first","session":1}
	var cl := {"app":"claude","turn":"second","session":2}
	for data in [cx,cl]:
		host.receive("turn.started", data)
		host.receive("question.asked", data)
	for beat in [[0.05,"?"],[0.16,"??"],[0.19,"???"],[0.95,"?"]]:
		v.crew(beat[0])
		for data in [cx,cl]:
			var label = v.pilot(data.turn).question
			assert(label.visible and label.text == beat[1] and label.over == v.pilot(data.turn).body)
	var p = v.pilot(cx.turn)
	var size: float = p.question.scale.x
	host.receive("tool.finished", cx.merged({"kind":"edit","ok":true,"tool":"edit"}))
	host.receive("user.followup", cx)
	v.live.warning(p)
	v.crew(0.4)
	assert(p.question.scale.x > size and p.question.lift > 2.75 and not p.question.is_queued_for_deletion())
	host.receive("turn.finished", cx.merged({"outcome":"completed","total":{"elapsedMs":10,"tools":{"finished":1}}}))
	v.act.clock += 901.0
	v.crew(0.8)
	assert(v.act.turns.size() == 1 and v.pilot(cx.turn) == p and p.question.scale.x < size)
	assert(v.pilot(cl.turn).question.visible)
	host.settings.write("events", false)
	v.crew()
	assert(not p.question.visible and v.pilot(cx.turn) == null)
	host.settings.write("events", true)
	v.crew()
	assert(v.pilot(cx.turn).question.visible)
	v.switch_view(true)
	assert(v.planes.all(func(one): return not one.question.visible))
	v.past.receive("question.asked", cx)
	host.receive("question.cleared", cx)
	assert(v.pilot(cx.turn).question.visible)
	v.switch_view(false)
	v.crew()
	assert(v.pilot(cx.turn) == null and v.pilot(cl.turn).question.visible)
	host.select_view("kart")
	host.select_view("plane")
	v = host.view
	v.crew()
	assert(v.pilot(cl.turn).question.visible)
	host.receive("question.cleared", cl)
	assert(v.planes.all(func(one): return not one.question.visible))
	assert(v.act.questions.is_empty() and not v.act.turns.has(cx.turn))
	host.queue_free()
	await create_timer(0.25).timeout
	print("Plane questions passed")
	quit()
