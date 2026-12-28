# The trail tells how a turn stands and labels tell what happened, for both agents. No window.
extends SceneTree
var host
var v

func _initialize() -> void: run.call_deferred()

func words(p) -> Array:
	return p.get_children().filter(func(l): return l.has_meta("word") and not l.is_queued_for_deletion()).map(func(l): return l.text)

func looks(p, status: String, color: Color) -> void:
	v.crew()
	var c: Color = p.trail_color()
	assert(p.status == status and Color(c, 1.0).is_equal_approx(Color(color, 1.0)), str(p.app, " ", status, " ", p.status, " ", c))

func run() -> void:
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.settings.write("events", true)
	v = host.view
	for app in ["codex", "claude"]: check(app)
	host.queue_free()
	await create_timer(0.25).timeout
	print("Plane status passed")
	quit()

func check(app: String) -> void:
	var t := {"app":app, "turn":app + "-1", "session":1}
	var total := {"elapsedMs":10,"tools":{"finished":1}}
	host.receive("turn.started", t)
	var p = v.pilot(t.turn)
	v.take_lead(p)
	assert(v.star == p)
	looks(p, "working", p.tint)
	assert(p.trail_color().a >= 0.8)
	# A plane beside the main one names only commands and helpers.
	var w := {"app":app, "turn":app + "-wing", "session":2}
	host.receive("turn.started", w)
	var wing = v.pilot(w.turn)
	assert(wing != null and wing != v.star)
	for kind in ["read", "edit", "search", "web", "tool"]: host.receive("tool.finished", w.merged({"tool":kind,"kind":kind,"ok":true}))
	assert(words(wing).is_empty(), str(words(wing)))
	host.receive("tool.finished", w.merged({"tool":"h","kind":"agent","ok":true}))
	assert(words(wing) == ["helper"])
	host.receive("tool.finished", w.merged({"tool":"c","kind":"command","ok":true}))
	assert(words(wing).has("command"))
	host.receive("turn.finished", w.merged({"outcome":"completed","total":total}))
	# Events leave the trail alone and show as words.
	for kind in ["command", "edit", "read", "search", "web", "agent", "tool"]:
		host.receive("tool.started", t.merged({"tool":kind,"kind":kind}))
		looks(p, "helper" if kind == "agent" else "working", p.tint)
		host.receive("tool.finished", t.merged({"tool":kind,"kind":kind,"ok":true}))
		looks(p, "working", p.tint)
		assert(words(p).has("helper" if kind == "agent" else kind), kind)
	for n in 3: host.receive("tool.finished", t.merged({"tool":str(n),"kind":"command","ok":true}))
	assert(words(p).has("command ×3"), str(words(p)))
	var before := words(p)
	host.receive("tool.finished", t.merged({"tool":"bad","kind":"read","ok":false}))
	assert(words(p) == before and p.gust.active)
	looks(p, "working", p.tint)
	p.gust.clear()
	# Dashes: the plane's color comes and goes at the wing.
	host.receive("tool.started", t.merged({"tool":"h","kind":"agent"}))
	v.crew()
	var alphas := []
	for i in 30: p.clock = i * p.DASH / 30.0; alphas.append(p.trail_color().a)
	assert(alphas.min() == 0.0 and alphas.max() == 1.0)
	host.receive("model.replied", t.merged({"tokens":{"input":0,"cacheRead":0,"cacheWrite":0,"output":1,"thinking":5},"total":total}))
	looks(p, "working", p.tint)
	# Neither a stunt nor a combo has a color of its own.
	for combo in [1, 2, 3]:
		p.stunt = "barrel"; p.combo = combo
		looks(p, "working", p.tint)
	p.stunt = ""; p.combo = 0
	# A question outlasts the turn and does not need the words.
	host.receive("question.asked", t)
	looks(p, "asking", p.ASKING)
	host.settings.write("events", false)
	host.receive("tool.finished", t.merged({"tool":"quiet","kind":"web","ok":true}))
	assert(not words(p).has("web") or words(p) == before)
	host.receive("turn.finished", t.merged({"outcome":"completed","total":total}))
	looks(p, "asking", p.ASKING)
	assert(v.pilot(t.turn) == p and not p.question.visible)
	host.settings.write("events", true)
	host.receive("question.cleared", t)
	v.crew()
	assert(p.status == "" and p.trail_color().a == 0.0)
	p.stunt = "barrel"
	looks(p, "", p.tint)
	assert(p.trail_color().a > 0.0)
	p.stunt = ""
	# A long turn that is done ends in a loop, also beside the main plane. A short, interrupted or asking one does not.
	var long := {"elapsedMs":60000,"tools":{"finished":1}}
	for how in [["completed", long, false, "loop"], ["completed", total, false, ""], ["interrupted", long, false, ""], ["completed", long, true, ""]]:
		for beside in [false, true]:
			var id := "%s-%s-%s" % [app, how, beside]
			var main := {"app":app, "turn":id + "-main", "session":3}
			if beside:
				host.receive("turn.started", main)
				v.take_lead(v.pilot(main.turn))
			var e := {"app":app, "turn":id, "session":4}
			host.receive("turn.started", e)
			var one = v.pilot(id)
			if not beside: v.take_lead(one)
			one.here = 1.0; one.pending = ""; one.stunt = ""; one.cooldown = 0.0
			if how[2]: host.receive("question.asked", e)
			host.receive("turn.finished", e.merged({"outcome":how[0],"total":how[1]}))
			assert(one.pending == how[3] and one.finishing() == (how[3] != ""), str(how, beside, one.pending))
			if how[3] != "":
				# It stays, and keeps the lead, until the loop is over.
				for i in 60:
					one.step(0.05, 1.0, false, v.star if beside else null, one.Modes.IDLE)
					if one.stunt == "loop": assert(one.visible and one.here == 1.0)
				var lead = v.star
				v.pick()
				assert(v.star == lead and one.stunt == "loop")
				for i in 30: one.step(0.05, 1.0, false, v.star if beside else null, one.Modes.IDLE)
				assert(not one.finishing() and (one.here < 1.0) == beside)
			if how[2]: host.receive("question.cleared", e)
			if beside: host.receive("turn.finished", main.merged({"outcome":"interrupted","total":total}))
			v.crew()
	# A stop stays red for a while. An interruption does not, and new work has its own color.
	t.turn = app + "-2"
	host.receive("turn.started", t)
	p = v.pilot(t.turn)
	host.receive("turn.finished", t.merged({"outcome":"interrupted","total":total}))
	v.crew()
	assert(p.trail_color().a == 0.0)
	t.turn = app + "-3"
	host.receive("turn.started", t)
	p = v.pilot(t.turn)
	host.receive("turn.finished", t.merged({"outcome":"stopped","reason":"limit","total":total}))
	looks(p, "", p.STOPPED)
	p.trail(p.HALT - 0.5)
	looks(p, "", p.STOPPED)
	p.trail(0.6)
	assert(p.trail_color().a == 0.0)
	p.halted = p.HALT
	p.spin = 0.0
	p.join(app + "-4", v.star, false)
	assert(p.halted == 0.0)
	p.turn = null
