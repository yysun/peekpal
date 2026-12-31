# What the status line says while an agent works, waits for a helper or needs an answer. No window.
extends SceneTree

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var act = host.view.act
	var total := {"elapsedMs":65000,"tools":{"finished":3}}
	# The line keeps a word for two seconds, so step past that.
	var says := func(part: String) -> void:
		act._process(0.01)
		act._process(act.HOLD + 0.1)
		act._process(0.01)
		assert(act.status.text.contains(part) or act.step.text.contains(part), "%s, not %s / %s" % [part, act.status.text, act.step.text])
	var cl := {"app":"claude","turn":"1-a","session":1}
	host.receive("turn.started", cl)
	says.call("Claude is thinking")
	host.receive("tool.started", cl.merged({"tool":"h","kind":"agent"}))
	says.call("Claude is working with a helper")
	host.receive("tool.finished", cl.merged({"tool":"h","kind":"agent","ok":true}))
	host.receive("tool.started", cl.merged({"tool":"q","kind":"tool"}))
	host.receive("question.asked", cl.merged({"blocks":true}))
	says.call("Claude is waiting for you")
	host.receive("question.cleared", cl)
	host.receive("tool.finished", cl.merged({"tool":"q","kind":"tool","ok":true}))
	says.call("Claude is thinking")
	host.receive("turn.finished", cl.merged({"outcome":"stopped","reason":"limit","total":total}))
	says.call("Claude hit its usage limit")
	host.receive("turn.started", cl)
	host.receive("turn.finished", cl.merged({"outcome":"stopped","total":total}))
	says.call("Claude stopped early")
	# Codex works on beside its question. Only then does it wait.
	var cx := {"app":"codex","turn":"2-b","session":2}
	host.receive("turn.started", cx)
	host.receive("question.asked", cx)
	says.call("Codex is working")
	host.receive("turn.finished", cx.merged({"outcome":"completed","total":total}))
	says.call("Codex is waiting for you")
	act.show_meter(total.merged({"tokens":{"input":1,"cacheRead":0,"cacheWrite":0,"output":1,"thinking":0}}))
	act.clock += 1000.0
	says.call("Codex is waiting for you")
	assert(act.meter.text == "")
	host.receive("question.cleared", cx)
	act._process(0.01)
	assert(not (act.status.text + act.step.text).contains("waiting"))
	# The feed goes away right after a result. Its numbers go with it.
	host.receive("turn.started", cl)
	host.receive("turn.finished", cl.merged({"outcome":"completed","total":total.merged({"tokens":{"input":1,"cacheRead":0,"cacheWrite":0,"output":1,"thinking":0}})}))
	assert(act.meter.text != "")
	act.reset()
	act._process(0.01)
	assert(act.meter.text == "")
	host.client.set_process(false)
	for agent in [cx, cl]:
		host.receive("turn.started", agent)
		act._process(0.01)
		host.receive("context.compacted", agent)
		host.receive("tool.started", agent.merged({"tool":"e","kind":"edit"}))
		act._process(0.1)
		assert(agent.app.capitalize() + " is compacting context" in act.status.text)
		act._process(act.HOLD)
		assert("is editing" in act.status.text)
		act.reset()
	await attention(host, cx, cl, total)
	phone(host)
	host.queue_free()
	await create_timer(0.25).timeout
	print("Status line passed")
	quit()

# A phone that reconnects hears about a helper and a form again.
func phone(host) -> void:
	var share = load("res://common/iphone/mac.gd").new()
	var cl := {"app":"claude","turn":"1-a","session":1}
	share.forward("turn.started", cl)
	share.forward("tool.started", cl.merged({"tool":"private","kind":"agent"}))
	assert(share.running[cl.turn].helpers.keys() == ["private"])
	share.forward("tool.finished", cl.merged({"tool":"private","kind":"agent","ok":true}))
	assert(share.running[cl.turn].helpers.is_empty())
	# A Codex wait ends with a helper, or only with the next reply.
	var cx := {"app":"codex","turn":"2-b","session":2}
	share.forward("turn.started", cx)
	share.forward("tool.started", cx.merged({"tool":"wait","kind":"agent"}))
	assert(share.running[cx.turn].helpers.keys() == ["wait"])
	share.forward("model.replied", cx.merged({"tokens":{"thinking":0},"total":{"elapsedMs":1,"tools":{"finished":0}}}))
	assert(share.running[cx.turn].helpers.is_empty())
	share.forward("question.asked", cl.merged({"blocks":true}))
	assert(share.questions[cl.turn] == {"app":"claude","blocks":true})
	var asked: Dictionary = share.filter.project("question.asked", cl.merged({"blocks":true,"text":"private"}), true)
	assert(asked.blocks and not JSON.stringify(asked).contains("private"))
	var limit: Dictionary = share.filter.project("turn.finished", cl.merged({"outcome":"stopped","reason":"limit"}), true)
	assert(limit.outcome == "stopped" and limit.reason == "limit")
	assert(not share.filter.project("turn.finished", cl.merged({"outcome":"stopped","reason":"private"}), true).has("reason"))
	share.free()

# The chat doing work, the one asking and the one that stopped can all differ.
func attention(host, cx: Dictionary, cl: Dictionary, total: Dictionary) -> void:
	var act = host.view.act
	var done := {"outcome":"completed","total":total}
	host.receive("turn.started", cx)
	host.receive("question.asked", cx)
	act._process(0.1)
	assert("Codex is working" in act.status.text and "Codex needs an answer" in act.step.text)
	host.receive("turn.started", cl)
	host.receive("tool.started", cl.merged({"kind":"edit","tool":"e"}))
	host.receive("turn.finished", cx.merged(done))
	for key in host.VIEWS:
		host.select_view(key)
		await process_frame # Kart attaches its controls on the next frame.
		act = host.view.act
		act._process(0.1)
		assert("Claude is editing" in act.status.text and "Codex needs an answer" in act.step.text)
	host.receive("question.asked", cl.merged({"blocks":true}))
	act._process(0.1)
	host.receive("context.compacted", cl)
	act._process(0.1)
	assert("waiting for you" in act.status.text and "2 chats need answers" in act.step.text)
	host.receive("question.cleared", cx)
	act._process(0.1)
	assert("waiting for you" in act.status.text and act.step.text == "")
	host.receive("question.cleared", cl)
	act._process(0.1)
	assert("Claude is editing" in act.status.text and act.step.text == "")

	act.reset()
	host.receive("turn.started", cx)
	host.receive("tool.started", cx.merged({"kind":"edit","tool":"e"}))
	host.receive("plan.changed", cx.merged({"steps":[{"state":"current","text":"Check totals"}]}))
	act._process(0.1)
	host.receive("turn.started", cl)
	act._process(3.0)
	assert("Claude is thinking" in act.status.text)
	host.receive("question.asked", cl.merged({"blocks":true}))
	for delta in [0.1, 3.0]:
		act._process(delta)
		assert("Codex is editing" in act.status.text and "Claude needs an answer" in act.step.text)
	host.receive("question.cleared", cl)
	host.receive("question.asked", cx)
	host.receive("turn.finished", cl.merged({"outcome":"stopped","reason":"limit","total":total}))
	act._process(1.0)
	assert("Codex needs an answer" in act.step.text and "Claude hit its usage limit" in act.step.text and "Check totals" in act.step.text)
	host.replay.waiting = true
	host.replay.load_rows([{"event":"turn.started","data":cx,"at":1.0}], false)
	host.view.past._process(0.1)
	assert(host.view.past.visible and not act.visible and host.view.past.step.text == "")
	host.replay.go_live()
	assert(act.visible and "Claude hit its usage limit" in act.step.text)
	host.receive("question.cleared", cx)
	host.receive("turn.finished", cx.merged(done))
	act._process(60.0)
	assert("Codex finished" in act.step.text and "Claude hit its usage limit" in act.step.text)
	host.select_view("plane")
	act = host.view.act
	act._process(28.0)
	assert(act.step.text == "Claude hit its usage limit")
	act._process(2.0)
	assert(act.step.text == "")
	for ending in ["interrupted","stopped","unknown","completed"]:
		host.receive("turn.started", cx)
		host.receive("turn.finished", cx.merged({"outcome":ending,"total":total}))
		act._process(0.1)
		assert(act.step.text.count("Codex was interrupted" if ending == "interrupted" else "Codex stopped early") == 1)
	act.clear()
	act._process(0.1)
	assert(act.step.text == "")
