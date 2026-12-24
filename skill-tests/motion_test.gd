# Compare consecutive frames of the real chase camera through a burst of tools.
extends SceneTree
const Solid := preload("res://common/solid_text.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var scene = host.view
	seed(42)
	scene.awake_to = 1.0
	var data := {"turn":"test","app":"codex","kind":"command","tool":"test","ok":true}
	scene.act.receive("turn.started", data)
	var first = scene.pilot("test")
	var labels = func(): return first.get_children().filter(func(n): return n is Solid and n.text == "go!" and not n.is_queued_for_deletion())
	var opening = labels.call()
	scene.act.receive("user.followup",data)
	var followup = labels.call()
	if opening.size() != 1 or followup.size() != 1 or opening[0] == followup[0]:
		quit(2)
		return
	scene.act.receive("user.words", {"turn":"test","app":"codex","text":"Show my words"})
	var cues = first.get_children().filter(func(n): return n is Solid and n.has_meta("cue") and not n.is_queued_for_deletion())
	if cues.size() != 1 or cues[0].text != "Show my words" or not labels.call().is_empty():
		quit(3)
		return
	if not signs(scene, first) or not line(scene): return
	var moves := []
	var inside := true
	var zoom := 0.0
	var roll := 0.0
	var travel := 0.0
	for frame in 420:
		var fov: float = scene.eye.fov
		var prev: Quaternion = scene.eye.global_basis.get_rotation_quaternion()
		var pos: Vector2 = scene.eye.unproject_position(scene.star.position)
		if frame in [120,121,180,181,245,250,315,360]:
			data.ok = frame != 245
			scene.act.receive("tool.finished", data)
		scene._process(1.0 / 30.0)
		var plane = scene.star
		if plane.stunt != "":
			if not moves.has(plane.stunt): moves.append(plane.stunt)
			for point in [Vector3.LEFT * 2.35, Vector3.RIGHT * 2.35, Vector3.FORWARD * 1.8, Vector3.BACK * 1.8]:
				inside = inside and scene.eye.is_position_in_frustum(plane.body.to_global(point))
		if frame < 1: continue
		zoom = maxf(zoom, absf(scene.eye.fov - fov))
		roll = maxf(roll, rad_to_deg(prev.angle_to(scene.eye.global_basis.get_rotation_quaternion())))
		travel = maxf(travel, pos.distance_to(scene.eye.unproject_position(scene.star.position)) / root.get_visible_rect().size.y)
	print("Peak per frame: FOV %.2f deg, rotation %.2f deg, movement %.2f%% of height" % [zoom, roll, travel * 100])
	print("Stunts ", moves, " inside camera: ", inside)
	var code := 0 if inside and moves == ["waggle", "barrel", "loop"] and scene.star.stunt == "" and zoom < 0.1 and roll < 3 and travel < 0.01 else 1
	if code == 0 and not ship(host): return
	quit(code)

# A message sends light across the headline. Below a plane hang tool labels, long enough to read.
func signs(scene, plane) -> bool:
	var step := func(seconds: float): plane.signs(seconds)
	var tool := func(event: String, id: String, label := ""):
		var d := {"turn":"test","app":"codex","kind":"tool","tool":id,"ok":true}
		if label != "": d.label = label
		scene.react(event, d)
		plane.signs(0.0)
	scene.client.headlines["test"] = "Painting the wings"
	scene._process(0.0)
	if plane.heard != "Painting the wings" or plane.tool_text.text != "": quit(4); return false
	scene.display_headline("Painting day")
	var head: Dictionary = scene.pops.heads[-1]
	scene._process(0.1)
	head.age = 5.0
	if head.beam != INF: quit(10); return false # The same message again is no news.
	scene.client.headlines["test"] = "Painting the tail"
	scene._process(0.1)
	if head.beam > 0.2 or scene.pops.heads[-1].root != head.root: quit(11); return false
	scene.display_headline("")
	tool.call("tool.started", "a", "Mix the paint")
	tool.call("tool.started", "b") # Nothing to say, so the last label stays.
	step.call(0.5)
	if plane.tool_text.text != "Mix the paint": quit(5); return false
	tool.call("tool.started", "c", "Dry the paint")
	step.call(5.0)
	if plane.tool_text.text != "Mix the paint": quit(12); return false # Sent together, they run in turn.
	tool.call("tool.finished", "a", "Mix the paint")
	step.call(1.0)
	step.call(9.0)
	if plane.tool_text.text != "Dry the paint" or plane.tool_text.alpha < 1.0: quit(6); return false
	tool.call("tool.finished", "c", "Dry the paint")
	step.call(1.0)
	if plane.tool_text.text == "": quit(7); return false
	step.call(3.0)
	tool.call("tool.finished", "d", "make wings") # Codex names a tool only at the end.
	if plane.tool_text.text != "make wings": quit(8); return false
	tool.call("tool.started", "lost", "Read a large picture") # Its result never comes.
	step.call(5.0)
	scene.react("model.replied", {"turn":"test","app":"claude","tokens":{"thinking":null}})
	tool.call("tool.started", "next", "Dry the paint")
	step.call(2.0)
	if plane.tool_text.text != "Dry the paint": quit(13); return false
	tool.call("tool.finished", "next", "Dry the paint")
	scene.client.headlines.clear()
	plane.signs(4.0)
	if plane.tool_text.text != "": quit(9); return false
	return true

# Voyage and Living Type show the same label at the right, under the numbers and clear of the step.
func line(scene) -> bool:
	var act = load("res://common/activity.gd").new()
	act.font = scene.thin
	root.add_child(act)
	var d := {"turn":"one","app":"claude","kind":"edit","tool":"a","label":"wings.md"}
	act.receive("tool.started", d)
	act._process(0.1)
	if act.tool.text != "": quit(14); return false # Plane and Kart do not ask for it.
	act.tells = true
	act._process(0.1)
	if act.tool.text != "editing wings.md" or act.tool.modulate.a < 1.0: quit(15); return false
	d.tool = "b"; d.kind = "command"; d.label = "Paint ".repeat(10)
	act.receive("model.replied", {"turn":"one","app":"claude","tokens":{"thinking":null},"total":{"elapsedMs":60000,"tokens":{"input":2000000,"cacheRead":0,"cacheWrite":0,"output":1,"thinking":90000},"costUsd":9.5}})
	act.receive("tool.started", d)
	act.receive("plan.changed", {"turn":"one","app":"claude","steps":[{"text":"Dry the wings ".repeat(6),"state":"current"}]})
	for i in 30: act._process(0.1)
	if not act.tool.text.begins_with("Paint") or act.tool.position.x < act.step.position.x + act.step.get_minimum_size().x + 40.0: quit(16); return false
	if act.tool.position.x + act.tool.get_minimum_size().x > act.RIGHT + 1.0: quit(17); return false
	# Your message takes the top line, and gives it back.
	act.receive("user.words", {"turn":"one","app":"claude","text":"Dry the paint"})
	act._process(0.1)
	if not act.yours.visible or act.status.visible or act.meter.visible or not act.tool.visible: quit(18); return false
	act.receive("user.words", {"turn":"one","app":"claude","text":"Dry the paint ".repeat(11)})
	act._process(0.1)
	if act.yours.get_line_count() != 2 or act.tool.visible or act.yours.position.y + act.yours.get_minimum_size().y > 122.0: quit(19); return false
	act._process(8.0)
	act._process(0.1)
	if act.yours.visible or not act.status.visible or not act.meter.visible or not act.step.visible: quit(20); return false
	act.free()
	return true

# In Voyage your message is over the ship and the tool message under it, not at the top.
func ship(host) -> bool:
	host.select_view("voyage")
	var view = host.view
	host.receive("user.words", {"turn":"one","app":"claude","text":"Dry the paint"})
	host.receive("tool.started", {"turn":"one","app":"claude","kind":"edit","tool":"a","label":"wings.md"})
	view._process(0.1)
	view.act._process(0.1)
	view._process(0.1)
	var at = func(where: Vector3) -> float: return view.eye.unproject_position(where).y
	if view.above.text != "Dry the paint" or view.below.text != "editing wings.md" or not view.above.visible or not view.below.visible: quit(21); return false
	if at.call(view.above.position) >= at.call(view.ship.position) or at.call(view.below.position) <= at.call(view.ship.position): quit(22); return false
	if not view.above.mesh is TextMesh or view.above.mesh.depth <= 0.0 or not view.below.mesh is TextMesh: quit(25); return false
	if view.act.yours.visible or view.act.tool.text != "": quit(23); return false
	view._process(6.0)
	if view.above.visible: quit(24); return false
	return true
