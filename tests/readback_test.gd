# A real viewer with a silent system voice. No user settings or real model.
extends SceneTree

class Voice:
	var lines := []
	func tts_speak(text, _voice, _volume, _pitch, _rate, _id, _interrupt): lines.append(text)
	func tts_stop(): pass

var host
var previews := []
var shared := []
const RECEIPT := "Roger. Inspect the build without deploying."

func _initialize(): run.call_deferred()

func append_log(source: String, text: String) -> void:
	var row := {"type":"event_msg","payload":{"type":"user_message","turn_id":"test-turn","message":text}}
	if source == "claude":
		row = {"type":"queue-operation","operation":"enqueue","content":text}
	row.timestamp = Time.get_datetime_string_from_system(true) + "Z"
	var file := FileAccess.open(host.arg(source), FileAccess.READ_WRITE)
	file.seek_end()
	file.store_line(JSON.stringify(row))
	file.close()
	host.client.wait = 0.0

func run():
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var n = host.narrator
	var s = host.speech
	var c = host.client
	n.configure(host.arg("base"), "")
	n.resume_model("fixture")
	c.activity.connect(func(event, data):
		if event == "user.words": previews.append(data.duplicate()))
	s.live_requested.connect(func(line, _session): shared.append(line))
	while not c.up or c.readers.size() != 2 or c.active.size() != 2: await process_frame
	assert(host.receipt_job == null and previews.is_empty())
	var fake := Voice.new()
	s.tts = fake
	s.system = true
	s.voices = [{"id":"en","name":"Sam","language":"en-US"}]
	host.settings.write("play_voice", true)
	for source in ["codex","claude"]:
		append_log(source, source.capitalize() + " inspect the build " + "carefully ".repeat(20) + "do not deploy")
		while host.receipt == "": await process_frame
		assert(host.receipt == RECEIPT and n.story.headline == "" and n.story.streams.is_empty())
		assert(previews[-1].text.ends_with("…") and not str(previews[-1]).contains("deploy"))
		assert(shared.is_empty() and fake.lines == [RECEIPT])
		if source == "codex":
			assert(host.view.live.heads[-1].receipt and host.view.live.heads[-1].name == RECEIPT)
			host.settings.write("messages","cue")
			assert(host.receipt == "" and not s.busy() and host.view.live.heads.is_empty())
			host.settings.write("messages","on")
			host.settings.write("play_voice",false)
			host.select_view("voyage")
		else:
			assert(host.view.road.headline().story.face == host.view.kit.rgb(host.view.act.YOU))
			host.select_view("live-type")
	assert(host.receipt == "")
	await host.acknowledge("Inspect the build", 1, [])
	assert(host.view.asked_story.contains(RECEIPT))
	c.evidence_ready.emit({"sessions":[{"messages":[{"kind":"progress","text":"Delayed rejected","appended":true}]}]})
	assert(host.receipt == "" and not host.view.asked_story.contains(RECEIPT))
	while n.pending != null: await process_frame
	assert(n.story.headline == "")
	host.select_view("kart")
	assert(not host.can_acknowledge())
	host.select_view("plane")
	await host.acknowledge("Invalid reply", 1, [])
	assert(host.receipt == "")
	host.view.act.questions["other"] = {"app":"codex"}
	await host.acknowledge("Hidden by a question", 2, [])
	assert(host.receipt == "")
	host.view.act.questions.clear()
	var reader = c.CodexLog.new(77, ["owner-id"], 0, 0)
	reader.messages = true
	reader.readbacks = true
	for text in ["Hidden password", "Hidden owner-id", "Hidden " + "x".repeat(2048), "Hidden <pasted_content>code</pasted_content> text"]:
		var hidden := []
		reader.cue(text, hidden)
		assert(c.readback_candidate(hidden, []).is_empty())
	var events := [{"event":"user.followup"},{"event":"turn.started"},{"event":"user.words","readback":"Old request","data":{"session":2,"turn":"2-b"}}]
	assert(c.readback_candidate(events, []).is_empty())
	for source in ["codex","claude"]:
		append_log(source, "Delayed request " + source)
		while host.receipt_job == null: await process_frame
		append_log(source, "stop")
		while c.worker.is_started() or c.wait <= 0: await process_frame
		await create_timer(0.45).timeout
		assert(host.receipt == "" and host.receipt_job == null)
	for action in ["replay","withdraw","progress"]:
		host.acknowledge("Delayed reply", 1, [])
		await create_timer(0.1).timeout
		assert(host.receipt_job != null)
		match action:
			"replay":
				host.replay.waiting = true
				host.replay.note.emit("Loading")
				host.replay.go_live()
			"withdraw": c.invalidate.emit()
			"progress": c.evidence_ready.emit({"sessions":[{"messages":[{"kind":"progress","text":"Checked","appended":true}]}]})
		await create_timer(0.45).timeout
		assert(host.receipt_job == null and host.receipt == "")
	assert(n.story.headline == "Build checked" and host.showing.text == "Build checked")
	print("Readback checks passed")
	quit()
