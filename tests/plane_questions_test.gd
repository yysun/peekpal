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
	assert(not p.question.visible and v.pilot(cx.turn) == p and p.status == "asking") # Only the sign goes.
	v._process(0.01)
	assert(not p.question.visible and v.idle == 0.0)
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
	same_color(host)
	toggle_headline(host)
	host.queue_free()
	await create_timer(0.25).timeout
	print("Plane questions passed")
	quit()

# The camera, the current speaker and the chat asking for input can change independently.
func same_color(host) -> void:
	var v = host.view
	v.act.clear()
	host.settings.write("messages", "off")
	var lead := {"app":v.star.app, "turn":"3-t", "session":3}
	var wing := {"app":v.star.app, "turn":"4-t", "session":4}
	host.receive("turn.started", lead)
	host.receive("turn.started", wing)
	var first = v.star
	var second = v.pilot(wing.turn)
	assert(first == v.pilot(lead.turn) and second != first)
	host.present_headline("Choose a route", [], wing.app, wing.turn)
	assert(v.speaking() == second)
	host.receive("question.asked", wing)
	assert(second.question.visible and second.question.over == v.speaking().body and not first.question.visible)
	host.present_headline("Checking the weather", [], lead.app, lead.turn)
	v.dashes.step(0.5, v.speaking(), v.eye)
	assert(v.dashes.visible and v.dashes.plane == first)
	v.take_lead(second)
	v.crew(2.0)
	assert(v.speaking() == first and not first.question.visible and second.question.text == "?")
	host.receive("question.cleared", wing)
	assert(not second.question.visible)

func toggle_headline(host) -> void:
	var v = host.view
	host.present_headline("Ready", [{"name":"Build"},{"name":"Test"},{"name":"Fix"},{"name":"Ship"}], "codex", "3-t", "The build passed.")
	for frame in 40: v._process(0.05)
	var h: Dictionary = v.pops.heads[-1]
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	for i in 4:
		var target: Vector3 = h.root.global_position
		if i == 0: target = h.words.to_global(Vector3.RIGHT * h.wide / 2)
		if i == 2: target = h.parts.get_child(-1).global_position
		click.position = v.eye.unproject_position(target)
		click.pressed = true
		v._unhandled_input(click)
		click.pressed = false
		v._unhandled_input(click)
		assert(h.words.visible == bool(i % 2) and h.parts.visible == bool(i % 2))
		if i % 2 == 0: assert(h.copy.get_child(0).mesh.text == "The build passed.")
	click.position = v.eye.unproject_position(h.words.to_global(Vector3.RIGHT * h.wide / 2))
	click.pressed = true
	v._unhandled_input(click)
	var drag := InputEventMouseMotion.new()
	drag.position = click.position + Vector2(25, 0)
	v._unhandled_input(drag)
	click.pressed = false
	v._unhandled_input(click)
	assert(h.words.visible)
	click.pressed = true
	v._unhandled_input(click)
	host.present_headline("Ready", [], "claude", "4-t", "The tests passed.")
	click.pressed = false
	v._unhandled_input(click)
	assert(h.words.visible and v.original == "The tests passed.")
	host.present_headline("Ready", [], "claude", "4-t", "")
	assert(v.original.is_empty())
