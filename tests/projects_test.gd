extends SceneTree
var home := OS.get_environment("HOME")

func _initialize():
	run.call_deferred()

func click(item):
	var motion := InputEventMouseMotion.new()
	motion.position = item.get_global_rect().get_center()
	motion.global_position = motion.position
	root.push_input(motion,true)
	await process_frame
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.position = item.get_global_rect().get_center()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		root.push_input(e,true)
		await process_frame

func append(key, row):
	var now := Time.get_unix_time_from_system()
	if not row.has("timestamp"): row.timestamp = Time.get_datetime_string_from_unix_time(int(now)) + ".%03dZ" % (int(now * 1000) % 1000)
	var file := FileAccess.open(OS.get_environment(key),FileAccess.READ_WRITE)
	file.seek_end()
	file.store_line(JSON.stringify(row))

func start(key, id):
	append(key,{"type":"event_msg","payload":{"type":"task_started","turn_id":id}})

func turn(id):
	append("CLAUDE",{"type":"user","cwd":home + "/Another project","uuid":id,"message":{"role":"user","content":"Another task"}})

func expect(name):
	for i in 150:
		if current_scene and current_scene.client.project == home + "/" + name and current_scene.client.up and current_scene.view.act.turns.size() > 0:
			print("showing ",name)
			return
		await process_frame
	print("expected ", name," got ",current_scene.client.project)
	quit(12)

func shared_folders():
	var client = current_scene.client
	var of := func(name): return client.SharedFolder.of(home + "/" + name,client.store_home,client.uid).trim_prefix(home + "/")
	assert(of.call("project") == "project")
	assert(of.call("Linked worktree/nested") == "project/nested")
	# Not in the main checkout, a clone, a folder that only points at the repository, no Git at all.
	for name in ["Linked worktree/only here","Another project","Pretender","Shared"]: assert(of.call(name) == name,name)
	# A worktree connected on its own keeps that.
	assert(of.call("Own worktree") == "project")
	var own = preload("res://common/choice.gd").new("relay",home + "/Own worktree",client.store_home,client.uid)
	assert(own.remember("https://own.example.org " + "c".repeat(32)) and of.call("Own worktree") == "Own worktree")
	assert(own.remember("") and of.call("Own worktree") == "project")

func run():
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	current_scene = host
	await expect("project")
	var lock = host.project_lock
	assert(lock.text == "" and lock.project_name == "project" and not lock.button_pressed)
	for key in host.VIEWS:
		host.select_view(key)
		await process_frame
		await process_frame
		var label = host.view.act.status
		assert(label.text.begins_with("project · Codex is ") or label.text.begins_with("project · Claude is "))
		var past = host.view.past
		assert(past.status.text == "project")
		# Use the same letter animation and one continuous sweep for the whole line.
		for agent in ["codex","claude"]:
			var material = past.status.material
			assert(material.shader == preload("res://common/word.gdshader"))
			assert(material.get_shader_parameter("sweep") == 1.0)
			var idle_born = material.get_shader_parameter("born")
			past._process(2.5)
			assert(past.status.text == "project" and material.get_shader_parameter("born") == idle_born)
			past.receive("turn.started",{"turn":"busy","app":agent})
			past._process(0.1)
			assert(past.status.text.begins_with("project · " + agent.capitalize() + " is "))
			var born = material.get_shader_parameter("born")
			assert(is_equal_approx(born,past.clock))
			assert(material.get_shader_parameter("sweep") == 1.0)
			assert(material.get_shader_parameter("width") == past.status.get_minimum_size().x)
			past._process(1.1)
			assert(material.get_shader_parameter("born") == born)
			past.receive("turn.finished",{"turn":"busy","app":agent,"outcome":"completed","total":{"elapsedMs":5000,"tools":{"finished":1}}})
			past._process(0.1)
			assert(past.status.text == "project" and past.step.text.begins_with(agent.capitalize() + " finished"))
			assert(material.get_shader_parameter("sweep") == 1.0)
		past.receive("turn.started",{"turn":"busy","app":"claude"})
		past.project_header("long-project-name-that-needs-shortening",past.header_room)
		past._process(0.1)
		assert(past.status.text.contains("… · Claude is ") and past.status.scale.x * past.status.get_minimum_size().x <= past.header_room + 0.1)
		past.project_header("project",past.header_room)
		past.receive("turn.finished",{"turn":"busy","app":"claude","outcome":"completed","total":{"elapsedMs":5000,"tools":{"finished":1}}})
		past._process(0.1)
		assert(past.status.text == "project" and past.step.text.begins_with("Claude finished"))
		var badge = host.status_bar.live.get_global_rect()
		assert(lock.get_parent() == host.status_bar and lock.get_global_rect().end.x < badge.position.x)
		assert(absf(badge.get_center().y - lock.get_global_rect().get_center().y) < 2)
		var lock_rect = lock.get_global_transform_with_canvas() * Rect2(Vector2.ZERO,lock.size)
		assert(root.get_visible_rect().encloses(lock_rect))
		assert(lock_rect.position.y > root.get_visible_rect().size.y * 0.85)
		for line in [host.view.act,host.view.past]:
			line.show_meter({"tokens":{"input":6000,"output":90,"cacheRead":100,"cacheWrite":50,"thinking":30}})
			line.show_step("step 1 of 3 · " + "a very long step ".repeat(10))
			assert(line.meter.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT)
			assert(line.meter.get_rect().end.x == line.RIGHT)
			assert(line.step.position.x == line.LEFT)
			assert(line.status.position.x + line.status.get_minimum_size().x * line.status.scale.x < host.iphone.position.x)
			line.meter.position.y = 80
			line.show_step("step 1 of 3 · " + "a very long step ".repeat(10))
			assert(line.step.position.x + line.step.get_minimum_size().x < line.RIGHT - line.meter.get_minimum_size().x)
		assert(host.status_bar.get_global_rect().end.x < host.view.controls.title.get_global_rect().position.x)
	host.select_view("kart")
	await process_frame
	await click(lock)
	assert(lock.button_pressed and host.client.tracker.locked_to == host.client.project)
	turn("locked")
	await create_timer(1.3).timeout
	assert(current_scene == host)
	await click(lock)
	await create_timer(1.4).timeout
	assert(current_scene == host)
	start("MIXED","unsafe")
	start("CHILD","child")
	start("MISSING","deleted")
	append("OLD",{"type":"event_msg","timestamp":"2001-01-01T00:00:00Z","payload":{"type":"task_started","turn_id":"copied"}})
	append("WRONG",{"type":"user","cwd":home + "/Mismatch","message":{"content":"no"}})
	append("SIDE",{"type":"user","cwd":home + "/Sidechain","isSidechain":true,"message":{"content":"no"}})
	append("CLAUDE",{"type":"user","isSidechain":true,"cwd":home + "/Another project","message":{"content":"no"}})
	append("OTHER",{"type":"event_msg","payload":{"type":"task_complete","turn_id":"test-turn"}})
	await create_timer(1.5).timeout
	assert(current_scene == host)
	turn("fresh")
	await expect("Another project")
	assert(current_scene.selected == "kart" and current_scene.asked == "")
	assert(current_scene.project_lock.project_name == "Another project")
	await click(current_scene.project_lock)
	start("FIRST","locked again")
	await create_timer(1.2).timeout
	assert(current_scene.client.project.ends_with("/Another project"))
	await click(current_scene.project_lock)
	await process_frame
	start("FOREIGN","wrong-account")
	await create_timer(1.3).timeout
	assert(current_scene.client.project.ends_with("/Another project"))
	start("OTHER","other")
	await expect("Shared")
	current_scene.screen.open()
	start("FIRST","back")
	await create_timer(1.4).timeout
	assert(current_scene.client.project.ends_with("/Shared"))
	current_scene.screen.close()
	await expect("project")
	assert(current_scene.view.act.turns.size() == 2)
	# Linked worktrees use the pairing and relay of the main checkout. Keep both off, so nothing listens or connects.
	var share = current_scene.iphone.share
	share.prepare()
	var verifier := "a".repeat(64)
	assert(share.store.remember(false,share.key,share.pem,verifier))
	share.verifier = verifier
	var relay := "https://relay.example.org " + "b".repeat(32) + " stopped"
	assert(preload("res://common/choice.gd").new("relay",home + "/project",current_scene.client.store_home,current_scene.client.uid).remember(relay))
	# The lock follows a second checkout, even detached, and rejects a clone.
	await click(current_scene.project_lock)
	current_scene.select_view("plane")
	current_scene.view.set_photo(true)
	start("LINKED","linked")
	await create_timer(1.6).timeout
	assert(current_scene.client.project == home + "/project")
	current_scene.view.set_photo(false)
	await expect("Linked worktree")
	assert(current_scene.project_lock.button_pressed)
	assert(current_scene.client.shared == home + "/project")
	assert(current_scene.iphone.share.verifier == verifier and not current_scene.iphone.share.enabled)
	assert(current_scene.sites.note == "Stopped" and current_scene.sites.origin() == "https://relay.example.org")
	assert(current_scene.sites.project == current_scene.client.shared)
	shared_folders()
	turn("clone")
	await create_timer(1.3).timeout
	assert(current_scene.client.project == home + "/Linked worktree")
	current_scene.replay.key(KEY_1)
	while current_scene.replay.waiting: await process_frame
	assert(current_scene.replay.playing)
	current_scene.replay.key(KEY_SPACE)
	append("AT_ROOT",{"type":"user","cwd":home + "/project","uuid":"home","message":{"role":"user","content":"Return"}})
	await create_timer(1.4).timeout
	assert(current_scene.client.project == home + "/Linked worktree")
	current_scene.replay.go_live()
	await expect("project")
	assert(current_scene.project_lock.button_pressed)
	print("project switching passed")
	quit()
