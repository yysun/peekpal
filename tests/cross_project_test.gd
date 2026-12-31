# Exercise the desktop and the outgoing Relay snapshot against private fixture projects.
extends SceneTree

func _initialize():
	run.call_deferred()

func append(row, key := "CHAT"):
	var now := Time.get_unix_time_from_system()
	row.timestamp = Time.get_datetime_string_from_unix_time(int(now)) + ".%03dZ" % (int(now * 1000) % 1000)
	row.cwd = OS.get_environment("SECOND")
	var file := FileAccess.open(OS.get_environment(key), FileAccess.READ_WRITE)
	file.seek_end()
	file.store_line(JSON.stringify(row))

func expect(project, count, asking = 0):
	for i in 160:
		await create_timer(0.08).timeout
		var host = current_scene
		var a = host.view.act
		if host.client.label != project or not host.client.up: continue
		var planes = host.view.planes.filter(func(p): return p.turn != null and p.visible)
		if planes.size() != count or a.visible_questions().size() != asking: continue
		if planes.filter(func(p): return p.question.visible).size() != asking: continue
		var labels = planes.map(func(p): return p.project_tag.text)
		labels.sort()
		if count == 4 and labels != ["other","project","project","third"]: continue
		if count == 3 and labels != ["other","project","project"]: continue
		if not planes.all(func(p): return p.project_tag.visible == (count >= 3)): continue
		var relay = preload("res://common/sites.gd").new()
		relay.host = host
		relay.reset()
		var sample = relay.snapshot()
		relay.free()
		var shared = 2 if project == "project" else 1
		assert(sample.flight.crew.size() == shared and sample.codex.active + sample.claude.active == shared)
		assert(sample.codex.questions + sample.claude.questions == 0)
		assert(not JSON.stringify(sample).contains("private"))
		print("verified ",project," planes ",count," asking ",asking," shared ",shared)
		return
	print("timeout ",project," ",count," ",asking," got ",current_scene.client.label," ",current_scene.view.act.visible_turns().keys()," ",current_scene.view.act.visible_questions().keys())
	quit(12)

func run():
	# An account conflict in the selected repository must not silence other Claude chats.
	var reader = preload("res://common/session.gd").new()
	reader.follow("",OS.get_environment("MIXED"),OS.get_environment("CODEX_HOME").replace("\\","/"),OS.get_environment("CLAUDE_CONFIG_DIR").replace("\\","/"))
	var watch = preload("res://common/project_turns.gd").new()
	var batch = reader.scan(-1,false,watch)
	while batch.more: batch = reader.scan(-1,false,watch)
	assert(batch.state == "mixed" and batch.nearby.size() == (2 if OS.get_environment("KIND") == "claude" else 1))
	assert(batch.nearby.values().all(func(row): return row.app == "claude"))
	reader.project = OS.get_environment("NESTED")
	reader.name_project()
	assert(reader.label == "lib" and reader.repository_label == "project")
	reader.free()
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	current_scene = host
	var claude := OS.get_environment("KIND") == "claude"
	var initial := 4 if claude else 3
	await expect("project",initial)
	# A different workspace with the same repository name adds no label.
	var act = host.view.act
	var rows = act.nearby
	var same = rows.duplicate(true)
	for row in same.values(): row.project = "project"
	act.show_nearby(same)
	host.view.crew()
	assert(host.view.planes.all(func(p): return not p.project_tag.visible))
	act.show_nearby(rows)
	host.view.crew()
	if claude:
		var plane = host.view.planes.filter(func(p): return p.turn != null)[0]
		var event = host.view.live.tell(plane,"reading",Color.WHITE)
		host.view.crew()
		assert(not plane.project_tag.visible)
		event.queue_free()
		host.view.crew()
		assert(plane.project_tag.visible)
	if claude:
		append({"type":"assistant","message":{"role":"assistant","stop_reason":"tool_use","content":[{"type":"tool_use","name":"AskUserQuestion","id":"q","input":{}}]}})
	else:
		append({"type":"response_item","payload":{"type":"function_call","name":"request_user_input_async","call_id":"q","arguments":JSON.stringify({"questions":[{}]})}})
	await expect("project",initial,1)
	host.view.display_headline("Checking the build")
	await process_frame
	host.view.crew()
	for p in host.view.planes:
		if p.turn == null: continue
		var face = p.project_tag.material_override.get_shader_parameter("face")
		assert((face.z < 0.1) == (p.project_tag.text == "project"))
	if OS.has_environment("PEEKPAL_FLIGHT_CAPTURE"):
		await create_timer(4.0).timeout
		await RenderingServer.frame_post_draw
		var picture = root.get_texture().get_image()
		if root.use_hdr_2d:
			for y in picture.get_height():
				for x in picture.get_width():
					picture.set_pixel(x,y,picture.get_pixel(x,y).linear_to_srgb())
		picture.convert(Image.FORMAT_RGBA8)
		picture.save_png(OS.get_environment("PEEKPAL_FLIGHT_CAPTURE"))
	# The outgoing headline remains visible while the next one waits behind it.
	host.view.display_headline("Running the checks")
	host.view.live.heads[-1].root.visible = false
	host.view.crew()
	for p in host.view.planes:
		if p.turn != null: assert(p.highlighted == (p.project_tag.text == "project"))
	host.view.display_headline("")
	host.view.crew()
	for p in host.view.planes:
		assert(p.project_tag.material_override.get_shader_parameter("face").z > 0.9)
	if claude:
		append({"type":"event_msg","payload":{"type":"task_complete","turn_id":"test-turn"}},"THIRD")
		await expect("project",3,1)
	current_scene.project_lock.button_pressed = true
	await expect("project",2)
	await create_timer(1.0).timeout
	await expect("project",2)
	current_scene.project_lock.button_pressed = false
	await expect("project",3,1)
	if claude:
		append({"type":"user","message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"q","content":"ok"}]}})
		append({"type":"assistant","message":{"role":"assistant","stop_reason":"end_turn","content":[{"type":"text","text":"done"}]}})
	else:
		append({"type":"response_item","payload":{"type":"function_call_output","call_id":"q","output":"{\"accepted\":false}"}})
		append({"type":"event_msg","payload":{"type":"task_complete","turn_id":"test-turn"}})
	await expect("project",2)
	if claude: append({"type":"user","uuid":"new","message":{"role":"user","content":"go"}},"FRESH")
	else: append({"type":"event_msg","payload":{"type":"task_started","turn_id":"new"}})
	await expect("other",3)
	current_scene.project_lock.button_pressed = true
	await expect("other",1)
	print("cross-project flights passed")
	quit()
