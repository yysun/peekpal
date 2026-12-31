# A real viewer with a silent system voice. No user settings or real model.
extends SceneTree

class Voice:
	var lines := []
	func tts_speak(text, _voice, _volume, _pitch, _rate, _id, _interrupt): lines.append(text)
	func tts_stop(): pass

var host
var previews := []
var shared := []
const ECHO := ". You want the build checked without deploying."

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
	# On shows a silent original even when a model is configured.
	for source in ["codex","claude"]:
		append_log(source, "Original " + source + " " + "carefully ".repeat(20) + "do not deploy")
		while not host.receipt.begins_with("Original " + source): await process_frame
		assert(previews[-1].text.ends_with("…") and not str(previews[-1]).contains("deploy"))
		assert(host.receipt == previews[-1].text and host.receipt_job == null and fake.lines.is_empty())
	host.screen.yours.echo.pressed.emit()
	assert(host.receipt == "" and c.echo and not c.words)
	previews.clear()
	var first := ""
	for source in ["codex","claude"]:
		append_log(source, source.capitalize() + " inspect the build " + "carefully ".repeat(20) + "do not deploy")
		while host.receipt == "": await process_frame
		assert(host.receipt.ends_with(ECHO) and n.story.headline == "" and n.story.streams.is_empty())
		assert(previews.is_empty())
		assert(host.receipt.trim_suffix(ECHO) in n.EN_OPENERS)
		if first == "": first = host.receipt
		assert(shared.is_empty() and fake.lines == [first])
		if source == "codex":
			assert(host.view.live.heads[-1].receipt and host.view.live.heads[-1].name == first)
			host.settings.write("messages","off")
			assert(host.receipt == "" and not s.busy() and host.view.live.heads.is_empty())
			host.settings.write("messages","echo")
			host.settings.write("play_voice",false)
			host.select_view("voyage")
		else:
			assert(host.view.road.headline().story.face == host.view.kit.rgb(host.view.act.YOU))
			host.select_view("live-type")
	assert(host.receipt == "")
	await host.acknowledge("Would simpler settings help?", 1, [])
	assert(host.receipt.ends_with(". You want to know whether simpler settings would help."))
	assert(host.view.asked_story.contains(host.receipt))
	c.evidence_ready.emit({"sessions":[{"messages":[{"kind":"progress","text":"Delayed rejected","appended":true}]}]})
	assert(host.receipt == "" and host.view.asked_story.is_empty())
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
	var private_events := []
	reader.cue("Hidden until the model answers", private_events)
	assert(not private_events[0].data.has("text"))
	host.settings.write("messages","on")
	c.dispatch({"state":"watching","count":2,"events":private_events})
	assert(previews.is_empty() and host.receipt == "")
	host.select_view("live-type")
	host.receive("user.words", {"turn":"1-demo","app":"codex","text":"Old original"})
	host.showing = {} # Its reading time expired while the gold message stayed on screen.
	host.settings.write("messages","echo")
	assert(not host.view.live_story.contains("Old original"))
	host.select_view("plane")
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
	# The canceled receipt deadline is independent of the agent's HTTP round trip.
	while n.pending != null: await process_frame
	assert(n.story.headline == "Build checked" and host.showing.get("text") == "Build checked")
	# A fixed seed makes the test repeatable. The viewer uses Godot's random startup seed.
	seed(721)
	for example in [["Roger", ECHO, n.EN_OPENERS], ["收到", "。你想先排查，不改代码。", n.ZH_OPENERS]]:
		var previous := ""
		var doubled := false
		var saw_double := false
		for i in 80:
			var line: String = n.vary_opener(example[0] + example[1])
			assert(line.ends_with(example[1]) and line.trim_suffix(example[1]) in example[2])
			assert(not doubled or line != previous)
			doubled = line == previous
			saw_double = saw_double or doubled
			previous = line
		assert(saw_double)
	assert(n.vary_opener("Already working.") == "")
	print("Readback checks passed")
	quit()
