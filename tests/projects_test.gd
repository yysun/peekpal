# Project switching, workspace boundaries and window state in a disposable home.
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
	var deadline := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < deadline:
		if current_scene and current_scene.client.project == home + "/" + name and current_scene.client.up and current_scene.view.act.turns.size() > 0:
			print("showing ",name)
			return
		await process_frame
	print("expected ", name," got ",current_scene.client.project)
	quit(12)

# The turn of a chat, once a plane or kart has it.
func flying(id):
	for turn in current_scene.view.act.turns: if turn.ends_with("-" + id): return turn
	return ""

func joins(id):
	var deadline := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < deadline:
		if flying(id) != "": return
		await process_frame
	print("missing ",id," in ",current_scene.view.act.turns.keys())
	quit(13)

func leaves(id):
	var deadline := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < deadline:
		if flying(id) == "": return
		await process_frame
	print("still there: ",id)
	quit(14)

func message(key, folder, id):
	append(key,{"type":"user","cwd":home + "/" + folder,"uuid":id,"message":{"role":"user","content":"Task " + id}})

func answer(key, folder, id):
	append(key,{"type":"assistant","cwd":home + "/" + folder,"uuid":id,"message":{"id":id,"role":"assistant","stop_reason":"end_turn","content":[{"type":"text","text":"Done."}]}})

const Choice := preload("res://common/choice.gd")
const SavedFile := preload("res://common/saved_file.gd")
const Access := preload("res://common/relay_access.gd")

# Records that different folders saved in 5.0.0, in a home of their own.
func saved_files():
	var uid = current_scene.client.uid
	var store := home.path_join("older")
	var write := func(kind, folder, text, day):
		var choice = Choice.new(kind,home + "/" + folder,store,uid)
		assert(choice.remember(text))
		assert(OS.execute("/usr/bin/touch",["-t","2026120%d1200" % day,choice.path]) == 0)
		return choice.path
	var used := func(kind): return SavedFile.path(kind,store)
	assert(not FileAccess.file_exists(used.call("relay")))
	var live = write.call("relay","one","https://one.example.org " + "b".repeat(32),1)
	var older = write.call("relay","two","https://two.example.org " + "c".repeat(32),2)
	assert(used.call("relay") == older)
	live = write.call("relay","one","https://one.example.org " + "b".repeat(32),3)
	# Forgetting a folder's relay in 5.0.0 said nothing about the others.
	var blank = write.call("relay","three","",4)
	assert(used.call("relay") == live)
	# A crashed save and other kinds do not count.
	for name in [live + ".12345678",store + "/skills/relay-short.json"]:
		FileAccess.open(name,FileAccess.WRITE).store_string("{}")
	assert(SavedFile.all("relay",store) == [blank,live,older])
	var reader := {"store_home":store,"uid":uid}
	# Anyone else could have written it. Use no relay, not an older one.
	assert(OS.execute("/bin/chmod",["644",live]) == 0)
	var access = Access.new(reader)
	assert(access.path == live and access.record == "" and access.unreadable())
	assert(OS.execute("/bin/chmod",["600",live]) == 0)
	access = Access.new(reader)
	assert(access.origin == "https://one.example.org" and not access.unreadable())
	# Forget reaches Keychain. See auto-sites.test.mjs.
	# No Ollama is a pick too.
	write.call("model","one","gemma4:e4b",1)
	var none = write.call("model","two","",2)
	assert(used.call("model") == none)
	var Pairing = current_scene.iphone.share.Pairing
	var share = current_scene.iphone.share
	for folder in ["one","two"]:
		var pair = Pairing.new(store,uid)
		pair.path = store.path_join("skills/iphone-" + folder.sha256_text() + ".json")
		assert(pair.remember(false,share.key,share.pem,"d".repeat(64)))
	assert(SavedFile.all("iphone",store).size() == 2)
	# One that fails the checks is reported, but does not protect the others.
	var odd := store.path_join("skills/iphone-" + "three".sha256_text() + ".json")
	FileAccess.open(odd,FileAccess.WRITE).store_string("{}")
	assert(OS.execute("/bin/chmod",["644",odd]) == 0 and OS.execute("/usr/bin/touch",["-t","202612011200",odd]) == 0)
	assert(not Pairing.new(store,uid).forget() and SavedFile.all("iphone",store) == [odd])
	DirAccess.remove_absolute(odd)
	for folder in ["one","two"]:
		var again = Pairing.new(store,uid)
		again.path = store.path_join("skills/iphone-" + folder.sha256_text() + ".json")
		assert(again.remember(false,share.key,share.pem,"d".repeat(64)))
	var pair = Pairing.new(store,uid)
	assert(pair.load_pair().verifier == "d".repeat(64) and pair.forget())
	assert(SavedFile.all("iphone",store).is_empty() and Pairing.new(store,uid).load_pair().is_empty())

func git(args):
	var exe := OS.get_environment("PEEKPAL_GIT") if OS.get_name() == "Windows" else "/usr/bin/git"
	assert(preload("res://common/shell.gd").run(exe, ["-C",home + "/project"] + args) == 0)

func names():
	var reader = load("res://common/session.gd").new()
	for pair in [["project","project"],["Linked worktree/part","part"],["Another project","Another project"],["Shared","Shared"],["odd-name","tools"],["hidden/odd-too","hidden"]]:
		reader.project = home + "/" + pair[0]
		reader.name_project()
		assert(reader.label == pair[1],pair[0] + " shows " + reader.label)
	reader.free()

# What has to be the same in every project.
func same(verifier):
	assert(current_scene.iphone.share.verifier == verifier and not current_scene.iphone.share.enabled)
	assert(current_scene.sites.note == "Stopped" and current_scene.sites.origin() == "https://relay.example.org")
	assert(current_scene.narrator.model == "carried:1b")

# A big opening image can arrive over several polls. A later cwd cannot
# substitute for an oversized first record or a mismatched origin.
func opening_image():
	var reader = preload("res://common/session.gd").new()
	reader.follow("", home + "/project", OS.get_environment("CODEX_HOME"), OS.get_environment("CLAUDE_CONFIG_DIR"))
	var watch = preload("res://common/project_turns.gd").new()
	watch.latest = Time.get_unix_time_from_system() - 2
	var path := home + "/Another project"
	var folder := home.path_join(reader.Checkouts.slug(path))
	DirAccess.make_dir_recursive_absolute(folder)
	var log := {"path":folder.path_join("image.jsonl"), "inode":"1"}
	var row := JSON.stringify({"type":"user", "cwd":path, "uuid":"first", "timestamp":Time.get_datetime_string_from_system(true)+"Z",
		"message":{"content":[{"type":"text","text":"Check"}, {"type":"image","data":"IMAGE"}]}})
	var next := {log.path:{"offset":0}}
	var file := FileAccess.open(log.path, FileAccess.WRITE)
	file.store_line("{}")
	file.store_string(row.replace("IMAGE", "A".repeat(391000)))
	file.flush()
	log.size = file.get_position()
	next[log.path].offset = log.size
	watch.inspect(reader,log,0,next)
	assert(watch.newest.is_empty() and next[log.path].offset == 0)
	file.store_string("\n")
	file.flush()
	log.size = file.get_position()
	watch.inspect(reader,log,next[log.path].offset,next)
	assert(watch.newest.path == path and watch.newest.offset == 3)
	# A final reply and a new turn in one append must both reach the new scene.
	var boundary = log.size
	watch.previous[log.path] = {"inode":log.inode,"offset":boundary}
	file.store_line(JSON.stringify({"type":"assistant","cwd":path,"message":{"role":"assistant","stop_reason":"end_turn","content":"Finished"}}))
	file.store_line(row)
	log.size = file.get_position()
	file.close()
	watch.latest = Time.get_unix_time_from_system() - 2
	watch.inspect(reader,log,boundary,next)
	assert(watch.newest.offset == boundary)
	for first in [row.left(-1), row.replace("IMAGE","A".repeat(reader.ClaudeLog.LIMIT)), row.replace(path,home + "/project")]:
		file = FileAccess.open(log.path, FileAccess.WRITE)
		file.store_line(first)
		file.store_line(row)
		file.close()
		assert(watch.claude_folder(FileAccess.open(log.path,FileAccess.READ),reader) == "")
	reader.free()

func run():
	opening_image()
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	current_scene = host
	# --ollama is for this window, until another pick. It must not come back with the folder it was given in.
	assert(host.narrator.model == host.narrator.DEFAULT)
	host.narrator.choose("")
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
	assert(current_scene.selected == "kart" and current_scene.receipt == "")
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
	# Both agents, in the main folder and in a worktree.
	assert(current_scene.view.act.turns.size() == 3)
	assert(current_scene.narrator.model == "")
	current_scene.narrator.model = "carried:1b" # Not installed, so nothing is generated.
	# One pairing and relay for every project, saved here by 5.0.0. Keep both off, so nothing listens or connects.
	var share = current_scene.iphone.share
	share.prepare()
	share.store.path = current_scene.client.store_home.path_join("skills/iphone-" + (home + "/project").sha256_text() + ".json")
	var verifier := "a".repeat(64)
	assert(share.store.remember(false,share.key,share.pem,verifier))
	share.verifier = verifier
	var relay := "https://relay.example.org " + "b".repeat(32) + " stopped"
	assert(Choice.new("relay",home + "/project",current_scene.client.store_home,current_scene.client.uid).remember(relay))
	names()
	# Legacy file ordering and POSIX mode checks use touch and chmod. Windows uses ACLs.
	if OS.get_name() != "Windows": saved_files()
	# Photo mode waits before it moves to another project.
	current_scene.select_view("plane")
	current_scene.view.set_photo(true)
	turn("photo")
	await create_timer(1.6).timeout
	assert(current_scene.client.project == home + "/project")
	current_scene.view.set_photo(false)
	await expect("Another project")
	same(verifier)
	start("FIRST","home again")
	await expect("project")
	same(verifier)
	# Turns in a second checkout, even detached, join this window. A lock changes nothing about that, and rejects a clone.
	host = current_scene
	for locked in [false,true]:
		if locked: await click(host.project_lock)
		assert(host.project_lock.button_pressed == locked)
		var id := "linked %s" % locked
		start("LINKED",id)
		await joins(id)
		assert(current_scene == host and flying("home again") != "" and host.view.act.turns.size() == 3)
	turn("clone")
	await create_timer(1.3).timeout
	assert(current_scene == host and flying("clone") == "")
	# Every one of them has a plane, and headlines name the turn that said them.
	await create_timer(0.2).timeout
	for id in host.view.act.turns: assert(host.view.pilot(id) != null)
	host.replay.key(KEY_1)
	while host.replay.waiting: await process_frame
	assert(host.replay.playing)
	for id in ["linked true","home again"]:
		assert(host.replay.queue.any(func(one): return str(one[1].data.get("turn","")).ends_with("-" + id)))
	host.replay.go_live()
	# A chat that moves to a worktree is copied there. It stays one chat, with one plane.
	message("AT_ROOT","project","before")
	await joins("before")
	var number = flying("before").get_slice("-",0)
	var root_file := OS.get_environment("AT_ROOT")
	var moved := root_file.get_base_dir().get_base_dir().path_join(host.client.Checkouts.slug(home + "/Linked worktree")).path_join(root_file.get_file())
	DirAccess.make_dir_recursive_absolute(moved.get_base_dir())
	assert(DirAccess.copy_absolute(root_file,moved) == OK)
	await create_timer(1.3).timeout
	OS.set_environment("AT_ROOT",moved)
	message("AT_ROOT","Linked worktree","after")
	await joins("after")
	assert(current_scene == host and flying("after").get_slice("-",0) == number and flying("before") == "")
	assert(host.view.act.turns.size() == 3)
	# A worktree made while the window is open. Agents remove theirs, and the turn still ends as usual.
	git(["worktree","add","--detach",home + "/Later worktree"])
	message("LATER","Later worktree","later")
	await joins("later")
	assert(host.view.act.turns.size() == 4)
	git(["worktree","remove","--force",home + "/Later worktree"])
	await create_timer(2.8).timeout
	assert(flying("later") != "")
	answer("LATER","Later worktree","reply")
	await leaves("later")
	assert(current_scene == host and flying("after") != "" and flying("home again") != "")
	# A clone in its place is another project.
	git(["clone","-q",home + "/project",home + "/Later worktree"])
	await create_timer(2.8).timeout
	message("LATER","Later worktree","replaced")
	await create_timer(1.3).timeout
	assert(current_scene == host and flying("replaced") == "")
	# The window can start from a worktree. When that one is removed, the next turn moves it, and the lock goes on.
	await click(host.project_lock)
	turn("away")
	await expect("Another project")
	start("LINKED","in the worktree")
	await expect("Linked worktree")
	# It shows the name of the repository, not of the folder.
	assert(current_scene.project_lock.project_name == "project" and current_scene.client.label == "project")
	await joins("home again")
	# A second Codex account in any worktree pauses Codex for all of them, and Claude goes on.
	var chat := OS.get_environment("LINKED")
	var intruder := chat.get_base_dir().path_join("rollout-test-00000000-0000-4000-8000-000000000000.jsonl")
	var header: Dictionary = JSON.parse_string(FileAccess.open(chat,FileAccess.READ).get_line())
	header.payload.merge({"id":"00000000-0000-4000-8000-000000000000","cwd":home + "/project","creator_account_id":"other"},true)
	FileAccess.open(intruder,FileAccess.WRITE).store_line(JSON.stringify(header))
	await leaves("home again")
	assert(current_scene.codex_paused and current_scene.client.up and flying("after") != "")
	DirAccess.remove_absolute(intruder)
	await joins("home again")
	assert(not current_scene.codex_paused and flying("after") != "")
	await click(current_scene.project_lock)
	git(["worktree","remove","--force",home + "/Linked worktree"])
	turn("clone again")
	await create_timer(1.5).timeout
	assert(current_scene.client.project == home + "/Linked worktree")
	# Reusing the opening path for a clone must not inherit the lock.
	git(["clone","-q",home + "/project",home + "/Linked worktree"])
	await create_timer(3.0).timeout
	start("LINKED","outside")
	message("AT_ROOT","Linked worktree","outside-too")
	await create_timer(1.4).timeout
	assert(flying("outside") == "" and flying("outside-too") == "")
	start("FIRST","merged")
	await expect("project")
	assert(current_scene.project_lock.button_pressed)
	same(verifier)
	# There is nothing left to lock in a folder that is gone.
	await click(current_scene.project_lock)
	turn("away again")
	await expect("Another project")
	assert(DirAccess.rename_absolute(home + "/Linked worktree",home + "/Replacement") == OK)
	git(["worktree","add","--detach",home + "/Linked worktree"])
	start("LINKED","last")
	await expect("Linked worktree")
	git(["worktree","remove","--force",home + "/Linked worktree"])
	await click(current_scene.project_lock)
	assert(not current_scene.project_lock.button_pressed and current_scene.client.tracker.locked_to == "")
	turn("unrelated")
	await expect("Another project")
	same(verifier)
	print("project switching passed")
	quit()
