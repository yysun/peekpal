# Drive the real worker and observe PCM entering the desktop player. No real homes or devices.
extends SceneTree
var home := OS.get_environment("HOME")
var played := []
var speakers := []
var shared := []
var observed
var last := 0
var summary := false
var serial := 0

func _initialize(): run.call_deferred()

func _process(_delta):
	var h = current_scene
	if not h: return false
	if h != observed:
		observed = h
		last = 0
		h.speech.live_requested.connect(func(text,_id): shared.append(text))
		h.speech.line_sound.connect(func(_bytes): assert(h.showing.kind != "local"))
	var v = h.speech.qwen
	if v.started and v.played and last != v.line:
		last = v.line
		played.append(v.job.text)
		speakers.append(v.job.voice)
		print("play ", h.client.label, " ", h.showing.kind, " ", v.job.text)
		if h.showing.kind == "local":
			assert(not h.speech.live)
			assert(not JSON.stringify(h.iphone.share.snapshot).contains("Away"))
			assert(not h.narrator.story.headline.contains("Away"))
	return false

func append(key, row):
	var f = FileAccess.open(OS.get_environment(key),FileAccess.READ_WRITE)
	f.seek_end()
	var now = Time.get_unix_time_from_system()
	row.timestamp = Time.get_datetime_string_from_unix_time(int(now)) + ".%03dZ" % (int(now * 1000) % 1000)
	f.store_line(JSON.stringify(row))
	f.close()

func say(text, key := "HOME_CHAT", phase := "commentary"):
	serial += 1
	append(key,{"type":"event_msg","payload":{"type":"item_completed","item":{"type":"AgentMessage","id":str(serial),"phase":phase,"content":text}}})

func away(text, stop := "tool_use", key := "AWAY"):
	serial += 1
	var row = {"type":"assistant","cwd":home+"/other","uuid":str(serial),"message":{"role":"assistant","id":str(serial),"stop_reason":stop,"content":[{"type":"text","text":text}]}}
	append(key,row)
	if stop == "end_turn": append(key,row)

func start_away(key):
	serial += 1
	append(key,{"type":"user","cwd":home+"/other","uuid":key+str(serial),"message":{"role":"user","content":"Other task"}})

func scan():
	var c = current_scene.client
	if c.worker.is_started(): await c.local_updates
	c.wait = 0
	await c.local_updates
	await process_frame

func idle():
	while current_scene.delivering(): await process_frame

func expected(line):
	return "Brief " + line if summary and not line.ends_with("?") else line

func run():
	create_timer(80).timeout.connect(func(): print("timeout ",played); quit(5))
	var h = load("res://main.tscn").instantiate()
	root.add_child(h)
	current_scene = h
	h.settings.write("play_voice",true)
	h.settings.write("speaker","qwen")
	summary = h.arg("base") != ""
	if summary:
		assert(h.narrator.configure(h.arg("base"),""))
		h.narrator.resume_model("fixture")
	await scan()
	# Project discovery can span several 200 ms batches on a busy runner.
	# Read the worker's loading flag only while it is handing off a batch.
	while h.client.worker.is_started() or h.client.tracker.loading:
		await h.client.local_updates
	assert(h.view.act.nearby.size() == 1)
	# An idle chat announces its old progress when it wakes. Only its new row speaks.
	away("Away ready?")
	away("Away done","end_turn")
	OS.delay_msec(3)
	say("First")
	OS.delay_msec(3)
	away("Away done","end_turn","DORMANT")
	say("Foreign","FOREIGN")
	await scan()
	await idle()
	assert(played == ["Away ready?",expected("Away done"),expected("First"),expected("Away done")],str(played))
	assert(speakers[0] == speakers[1] and speakers[1] != speakers[2])
	assert(shared == [expected("First")])
	# Cancel a pending model request or active audio, and the line behind it.
	start_away("AWAY")
	h.screen.open()
	away("Away hold")
	away("Away discarded")
	await scan()
	if summary:
		while not FileAccess.file_exists(home+"/held"): await process_frame
	else:
		while played.size() < 5: await process_frame
	# Finish an old worker batch only after the lock has replaced its tracker.
	away("Away stale scan")
	h.client.wait = 0
	while not h.client.worker.is_started(): await process_frame
	h.project_lock.button_pressed = true
	assert(not h.speech.busy() and h.headlines.is_empty() and h.local_job == null)
	away("Away locked")
	say("Inside")
	await create_timer(1.3).timeout
	h.project_lock.button_pressed = false
	h.screen.close()
	await scan()
	await idle()
	assert(played.back() == expected("Inside"))
	h.settings.write("play_voice",false)
	away("Away muted")
	await scan()
	h.settings.write("play_voice",true)
	away("Away password")
	away("Away passphrase")
	if summary: away("Away check account")
	await scan()
	await idle()
	assert(played.size() == (5 if summary else 6),str(played))
	# Supersede a blocked destination. Keep its fast reply ahead of a later
	# selected update, even across the deadline and an in-flight generation.
	h.screen.open()
	say("Before")
	await scan()
	while played.back() != expected("Before"): await process_frame
	h.speech.hold(true)
	away("Away withdrawn","tool_use","DORMANT")
	await scan()
	assert(not h.headlines.is_empty())
	assert(DirAccess.rename_absolute(OS.get_environment("DORMANT"),home+"/removed") == OK)
	await scan()
	assert(h.headlines.is_empty())
	start_away("AWAY")
	away("Away fast","end_turn")
	await scan()
	assert(h.pending_project.path.ends_with("/other"))
	say("Later")
	say("Waiting")
	await scan()
	append("THIRD",{"type":"event_msg","payload":{"type":"task_started","turn_id":"next"}})
	await scan()
	assert(h.pending_project.path.ends_with("/third"))
	if summary:
		while not FileAccess.file_exists(home+"/waiting"): await process_frame
	h.switch_by = 1
	h.screen.close()
	h.follow_turn()
	assert(current_scene == h)
	h.speech.hold(false)
	FileAccess.open(home+"/release",FileAccess.WRITE).close()
	while current_scene == h: await process_frame
	h = current_scene
	assert(h.client.label == "third")
	await scan()
	say("Returned","HOME_CHAT","final_answer")
	append("HOME_CHAT",{"type":"event_msg","payload":{"type":"task_complete","turn_id":"test-turn"}})
	await scan()
	await idle()
	assert(played.slice(-5) == ["Before","Away fast","Later","Waiting","Returned"].map(expected),str(played))
	assert(speakers[2] == speakers[-1] and speakers[1] == speakers[-4])
	assert(shared == ["First","Inside","Before"].map(expected),str(shared))
	assert(h.iphone.share.snapshot.get("text","") == "" and h.narrator.story.headline == "")
	# An unrelated Codex account conflict must not revoke Claude's queued final.
	assert(DirAccess.copy_absolute(OS.get_environment("AWAY"),OS.get_environment("MOVED")) == OK)
	OS.set_environment("AWAY",OS.get_environment("MOVED"))
	away("Away safe","tool_use")
	away("Away survives","end_turn")
	await scan()
	assert(DirAccess.rename_absolute(OS.get_environment("INTRUDER"),OS.get_environment("INTRUDER")+".jsonl") == OK)
	await scan()
	assert(h.codex_paused)
	await idle()
	assert(played.slice(-2) == [expected("Away safe"),expected("Away survives")])
	assert(speakers[-1] == speakers[0])
	# A turn seen on mute must stay silent if we unmute before following it.
	var count = played.size()
	h.screen.open()
	h.settings.write("play_voice",false)
	start_away("MUTE")
	away("Away muted turn","tool_use","MUTE")
	await scan()
	assert(h.pending_project.has("muted_until"))
	h.settings.write("play_voice",true)
	h.screen.close()
	while current_scene == h: await process_frame
	assert(current_scene.client.label == "other")
	await scan()
	await scan()
	await idle()
	assert(played.size() == count,str(played))
	print("shared speech passed")
	quit()
