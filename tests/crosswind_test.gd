# Exercise the lead and a wingman without advancing the stunt show's flight.
extends SceneTree
const Solid := preload("res://common/solid_text.gd")
var heard := []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var scene = host.view
	host.settings.write("events", true)
	host.settings.write("muted", false)
	host.settings.write("effects", 100)
	scene.awake_to = 1.0
	scene.act.receive("turn.started", {"turn":"lead", "app":scene.star.app})
	if not gusts(scene): quit(1); return
	if not settings_and_replay(host): quit(2); return
	print("Crosswind passed")
	quit()

func warnings(plane) -> Array:
	return plane.get_children().filter(func(n): return n is Solid and not n.is_queued_for_deletion() and n.text in ["!", "!!", "!!!"])

# Advance only the tweens started by this warning, independently of the test machine's frame rate.
func check_marks(plane, before: Array) -> bool:
	var tweens := get_processed_tweens().filter(func(t): return t not in before)
	for tween in tweens: tween.custom_step(0.05)
	var labels := warnings(plane)
	if labels.size() != 1 or labels[0].text != "!": return false
	var label: Solid = labels[0]
	if not label.visible or not is_equal_approx(label.position.y, label.lift): return false
	var left: float = label.mesh.get_aabb().position.x
	for beat in [[0.14, "!"], [0.04, "!!"], [0.13, "!!"], [0.04, "!!!"]]:
		for tween in tweens:
			if tween.is_valid(): tween.custom_step(beat[0])
		if label.text != beat[1] or absf(label.mesh.get_aabb().position.x - left) > 0.02: return false
	return true

func settings_and_replay(host) -> bool:
	var scene = host.view
	host.settings.write("effects", 0)
	host.settings.write("events", false)
	var existing := get_processed_tweens()
	heard.clear()
	scene.act.receive("tool.finished", {"turn":"lead", "app":scene.star.app, "kind":"tool", "tool":"read", "ok":false})
	# With the same lead in the same slot, the next draw blows the other way.
	if scene.star.gust.side != 1.0: return false
	for i in 12: scene._process(1.0 / 30.0)
	for tween in get_processed_tweens():
		if tween not in existing: tween.custom_step(0.4)
	if not heard.is_empty() or not warnings(scene.star).is_empty(): return false
	for i in 8: scene._process(1.0 / 30.0)
	if scene.star.gust.flow.get_surface_count() == 0 or scene.cues.players.rush.volume_linear > 0.001: return false
	host.settings.write("effects", 100)
	host.settings.write("events", true)
	scene.switch_view(true)
	if scene.star.gust.active or scene.star.gust.flow.get_surface_count() != 0: return false
	var data := {"turn":"past", "app":scene.star.app, "kind":"command", "tool":"retry", "ok":false}
	scene.past.receive("turn.started", data)
	heard.clear()
	var before := get_processed_tweens()
	scene.past.receive("tool.finished", data)
	for i in 8: scene._process(0.05)
	if not check_marks(scene.star, before): return false
	for i in 120: scene._process(0.05)
	return heard.is_empty() and not scene.star.gust.active

func gusts(scene) -> bool:
	var other := {"turn":"wing", "app":"claude" if scene.star.app == "codex" else "codex"}
	scene.act.receive("turn.started", {"turn":"right","app":scene.star.app})
	scene.act.receive("turn.started", other)
	scene.heard.connect(func(kind): heard.append(kind))
	for i in 90: scene._process(0.05)
	for plane in [scene.star, scene.pilot(other.turn)]:
		heard.clear()
		# Exercise both directions, independent of the plane's formation slot.
		plane.gust.rng.seed = 7 if plane == scene.star else 4
		var right := -1.0 if plane == scene.star else 1.0
		var data := {"turn":plane.turn, "app":plane.app, "kind":"command", "tool":"test", "ok":false}
		var before := get_processed_tweens()
		# A cluster of errors gets one warning and one recovery.
		for i in 3: scene.act.receive("tool.finished", data)
		if not heard.is_empty() or not plane.gust.active or plane.gust.side != right: return false
		var checked := false
		var drift := 0.0
		var dip := 0.0
		var lift := 0.0
		var bank := 0.0
		var recovery := 0.0
		var dt := 1.0 / 30.0 if plane == scene.star else 1.0 / 60.0
		for frame in 140:
			if plane == scene.star and frame == 10:
				data.ok = true
				scene.act.receive("tool.finished", data)
			scene._process(dt)
			var at: Vector3 = plane.body.position
			var tilt: float = (plane.body.rotation.z + plane.bank) * right
			if plane.stunt != "" or absf(tilt) > 0.8: return false
			var time := (frame + 1) * dt
			if time < 0.38:
				if not heard.is_empty() or not warnings(plane).is_empty(): return false
			elif time < 0.52:
				if not heard.is_empty() or at != Vector3.ZERO or plane.gust.flow.get_surface_count() != 0: return false
				if not checked:
					if not check_marks(plane, before): return false
					checked = true
			elif heard != ["rush"]: return false
			if absf(at.x) > 1.0 and plane.gust.flow.get_surface_count() == 0: return false
			if at.x * right < -0.001: return false
			drift = maxf(drift, at.x * right)
			dip = minf(dip, at.y)
			lift = maxf(lift, at.y)
			bank = minf(bank, tilt)
			if drift > 1.5: recovery = maxf(recovery, tilt)
			if not plane.gust.active: break
		print("Crosswind ", plane.app, " drift ", drift, " height ", dip, " to ", lift, " bank ", rad_to_deg(bank), " recovery ", rad_to_deg(recovery))
		if heard != ["rush"] or not scene.cues.players.rush.playing: return false
		if not checked or drift < 1.5 or dip > -0.50 or lift < 0.34 or bank > -0.4 or recovery < 0.25: return false
		if plane.gust.active or plane.gust.flow.get_surface_count() != 0: return false
		if plane.body.position != Vector3.ZERO or absf(plane.body.rotation.z + plane.bank) > 0.05: return false
		if plane.body.global_position.distance_to(scene.earth.beside(plane.s, plane.off.x, plane.off.y)) > 0.01: return false
		scene._process(dt)
		if plane == scene.star and plane.stunt != "barrel": return false
		for i in 90: scene._process(1.0 / 30.0)
	return true
