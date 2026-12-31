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
	# The lower light must not reach land, sea or clouds, or change the world's shadow map.
	assert(not v.plane_light.shadow_enabled)
	var surfaces = v.earth.get_children().filter(func(n): return n is MeshInstance3D)
	for layer in [v.earth.clouds, v.earth.low_clouds, v.clouds.bank]:
		surfaces.append(layer.get_child(0))
	for surface in surfaces:
		assert(surface.layers & v.sun.light_cull_mask)
		assert(not (surface.layers & v.plane_light.light_cull_mask))
	for app in ["codex", "claude"]: check(app)
	host.queue_free()
	await create_timer(0.25).timeout
	print("Plane status passed")
	quit()

func check_trail(p) -> void:
	# A single glance should show several dashes, even at a different frame rate.
	var start: Vector3 = p.position
	var here: float = p.here
	p.here = 1.0
	for fps in [30, 60]:
		p.tips = [[], []]
		for frame in 2 * fps:
			p.position = start + Vector3.FORWARD * (6.2 * frame / fps)
			p.trail(1.0 / fps)
		for side in 2:
			var mesh: Array = p.ribbon.surface_get_arrays(side)
			var colors: PackedColorArray = mesh[Mesh.ARRAY_COLOR]
			var points: PackedVector3Array = mesh[Mesh.ARRAY_VERTEX]
			var gaps := 0
			for i in range(2, colors.size(), 2):
				if colors[i - 2].a < 0.05 and colors[i].a >= 0.05: gaps += 1
			assert(gaps >= 2 and colors[0].a > 0.9 and colors[-1].a < 0.01)
			assert(points[0].distance_to(points[1]) > 2.0 * points[-2].distance_to(points[-1]))
			assert(points[0].distance_to(points[-2]) < 7.2)
	p.position = start
	p.here = here
	p.tips = [[], []]

func check_roll(p) -> void:
	var start: Vector3 = p.position
	var pose: Transform3D = p.body.transform
	var here: float = p.here
	p.here = 1.0
	p.start_stunt("barrel")
	p.tips = [[], []]
	var frames := roundi(p.Stunts.DURATION.barrel * 30)
	for frame in frames:
		p.position = start + Vector3.FORWARD * (6.2 * frame / 30.0)
		p.Stunts.pose(p.body, p.stunt, float(frame) / frames, 0.0)
		p.trail(1.0 / 30)
	# Even the far end of each arc is still visible at the end of a solo roll.
	for side in 2:
		var colors: PackedColorArray = p.ribbon.surface_get_arrays(side)[Mesh.ARRAY_COLOR]
		assert(p.tips[side][0][0].distance_to(p.tips[side][-1][0]) > 14.0 and colors[-1].a > 0.1)
	p.stunt = ""
	p.trail(1.0 / 30)
	assert(p.trail_length > 25.6)
	p.trail(1.0)
	assert(p.trail_length == p.TRAIL)
	# Returning to idle after the show leaves both arcs behind, even as the plane moves.
	var previous_mode: int = p.profile.current
	p.status = ""
	p.profile.current = p.Modes.SHOW
	p.trail(0.03)
	var last_color: Color = p.tips[0][-1][1]
	var before: PackedVector3Array = p.ribbon.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	p.profile.current = p.Modes.IDLE
	p.position.z -= 4.0
	p.trail(1.0)
	for side in 2:
		var arrays: Array = p.ribbon.surface_get_arrays(side)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		assert(points[2].distance_to(points[3]) > 2.0 * before[0].distance_to(before[1]))
		assert(absf(arrays[Mesh.ARRAY_COLOR][0].a - 0.25) < 0.01)
	assert(p.tips[0][-1][1] == last_color)
	p.trail(1.01)
	assert(p.ribbon.get_surface_count() == 0 and p.tips[0].is_empty() and p.tips[1].is_empty())
	p.profile.current = previous_mode
	p.status = "working"
	p.position = start
	p.body.transform = pose
	p.here = here
	p.tips = [[], []]

func check(app: String) -> void:
	var t := {"app":app, "turn":app + "-1", "session":1}
	var total := {"elapsedMs":10,"tools":{"finished":1}}
	host.receive("turn.started", t)
	var p = v.pilot(t.turn)
	v.take_lead(p)
	assert(v.star == p)
	for part in p.body.find_children("*", "MeshInstance3D", true, false):
		assert(part.layers & v.plane_light.light_cull_mask)
		assert(not (part.layers & v.sun.light_cull_mask))
		assert(part.layers & v.sun.shadow_caster_mask)
	looks(p, "working", p.tint)
	var old_bank: float = p.bank
	for angle in [0.0, -0.6, 0.6]:
		p.bank = angle
		assert(p.trail_color().a == 1.0)
	p.bank = old_bank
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
	# The helper pattern begins at the wing in the plane's colour.
	host.receive("tool.started", t.merged({"tool":"h","kind":"agent"}))
	v.crew()
	check_trail(p)
	p.start_stunt("loop")
	looks(p, "helper", p.tint)
	p.stunt = ""
	host.receive("model.replied", t.merged({"tokens":{"input":0,"cacheRead":0,"cacheWrite":0,"output":1,"thinking":5},"total":total}))
	looks(p, "working", p.tint)
	# A waggle between moves must not use up a color. Check the shuffle boundaries too.
	p.remaining_colors.clear()
	assert(p.STUNT_COLORS.size() == 12)
	for cycle in 3:
		var seen := []
		for i in 12:
			var previous: Color = p.stunt_tint
			p.start_stunt("waggle")
			looks(p, "working", p.tint)
			p.start_stunt("barrel")
			p.combo = 1 + i % 3
			var chosen: Color = p.stunt_tint
			assert(chosen in p.STUNT_COLORS and chosen != previous and chosen not in seen)
			seen.append(chosen)
			looks(p, "working", chosen)
			p.trail(1.0 / 30)
			looks(p, "working", chosen)
			assert(p.trail_color().a == 1.0)
	p.stunt = ""; p.combo = 0
	looks(p, "working", p.tint)
	check_roll(p)
	# A question outlasts the turn and does not need the words.
	host.receive("question.asked", t)
	p.start_stunt("loop")
	looks(p, "asking", p.ASKING)
	p.stunt = ""
	host.settings.write("events", false)
	host.receive("tool.finished", t.merged({"tool":"quiet","kind":"web","ok":true}))
	assert(not words(p).has("web") or words(p) == before)
	host.receive("turn.finished", t.merged({"outcome":"completed","total":total}))
	looks(p, "asking", p.ASKING)
	assert(v.pilot(t.turn) == p and not p.question.visible)
	for i in 5:
		p.position.z += 0.6
		p.trail(1.0 / 30)
	assert(p.ribbon.get_surface_count() == 2)
	host.settings.write("events", true)
	host.receive("question.cleared", t)
	v.crew()
	assert(p.status == "" and p.trail_color().a == 0.0)
	p.trail(1.0 / 30)
	assert(p.ribbon.get_surface_count() == 0 and p.tips[0].is_empty() and p.tips[1].is_empty())
	p.position.z -= 3.0
	p.start_stunt("barrel")
	looks(p, "", p.stunt_tint)
	assert(p.trail_color().a > 0.0)
	p.stunt = ""
	# A long turn that is done ends in a loop, also beside the main plane. A short, interrupted or asking one does not.
	var minute := {"elapsedMs":60000,"tools":{"finished":1}}
	var long := {"elapsedMs":60001,"tools":{"finished":1}}
	for how in [["completed", minute, false, "loop"], ["completed", long, false, "loop"], ["completed", total, false, ""], ["interrupted", long, false, ""], ["completed", long, true, ""]]:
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
			var bursts := []
			var record := func(n):
				if n is CPUParticles3D: bursts.append(n.amount)
			one.body.child_entered_tree.connect(record)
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
				assert(v.star == lead and one.stunt == "loop" and bursts.is_empty())
				for i in 30: one.step(0.05, 1.0, false, v.star if beside else null, one.Modes.IDLE)
				assert(not one.finishing() and (one.here < 1.0) == beside)
			var expected := [6, 6] if how[3] == "loop" and how[1] == long else []
			assert(bursts == expected, str(how, beside, bursts))
			one.start_manual("loop")
			one.aerobatics(4.0, 0.0, false)
			assert(bursts == expected)
			one.body.child_entered_tree.disconnect(record)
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
	p.start_stunt("barrel")
	looks(p, "", p.STOPPED)
	p.stunt = ""
	p.trail(p.HALT - 0.5)
	looks(p, "", p.STOPPED)
	p.trail(0.6)
	assert(p.trail_color().a == 0.0)
	p.halted = p.HALT
	p.spin = 0.0
	p.join(app + "-4", v.star, false)
	assert(p.halted == 0.0)
	p.turn = null
