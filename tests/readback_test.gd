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

# Equal timestamps, distinct log entries. Each model reply deliberately repeats.
func burst(source: String, mode: String, fake: Voice) -> void:
	host.settings.write("messages", mode)
	var file := FileAccess.open(host.arg(source), FileAccess.READ_WRITE)
	file.seek_end()
	var stamp := Time.get_datetime_string_from_system(true) + "Z"
	for i in 2:
		var text := "Burst first check" if i == 0 else "Burst second check"
		var id := source + mode + str(file.get_position())
		if source == "codex":
			file.store_line(JSON.stringify({"timestamp":stamp,"type":"event_msg","payload":{"type":"user_message","turn_id":"test-turn","message":text}}))
			file.store_line(JSON.stringify({"timestamp":stamp,"type":"event_msg","payload":{"type":"item_completed","turn_id":"test-turn","item":{"type":"AgentMessage","phase":"commentary","id":id,"content":"Build checked"}}}))
		else:
			file.store_line(JSON.stringify({"timestamp":stamp,"type":"queue-operation","operation":"enqueue","content":text}))
			file.store_line(JSON.stringify({"timestamp":stamp,"type":"assistant","cwd":host.client.project,"uuid":id,"message":{"role":"assistant","id":id,"content":[{"type":"text","text":"Build checked"}]}}))
	file.close()
	host.client.wait = 0.0
	var expected := ["Burst first check","Build checked","Burst second check","Build checked"]
	if mode == "echo":
		expected[0] = ". You want the first check."
		expected[2] = ". You want the second check."
	await drain(fake, expected)

func drain(fake: Voice, expected: Array) -> void:
	var until := Time.get_ticks_msec() + 7000
	while fake.lines.is_empty() or host.headlines.size() < expected.size()-1 or host.receipt_job != null or host.narrator.pending != null:
		assert(Time.get_ticks_msec() < until, str([fake.lines, host.headlines.size(),expected]))
		await process_frame
	var s = host.speech
	for i in expected.size():
		assert(fake.lines.size() == i+1 and fake.lines[i].ends_with(expected[i]), str([fake.lines,expected]))
		assert(host.showing.text == fake.lines[i])
		host.view.check_headline = false
		host.view.live.heads[-1].read_until = 0.0
		host.advance_delivery()
		assert(host.showing.text == fake.lines[i])
		s.done(s.saying)
		host.advance_delivery()
		host.showing.resume_at = 0
		host.advance_delivery()
	assert(host.headlines.is_empty() and host.showing.is_empty())
	fake.lines.clear()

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
	s.voices = [{"id":"en","name":"Sam","language":"en-US"}, {"id":"zh","name":"Lin","language":"zh-CN"}]
	host.settings.write("play_voice", true)
	# On reads the filtered original even when a model is configured.
	for source in ["codex","claude"]:
		append_log(source, "Original " + source + " " + "carefully ".repeat(20) + "do not deploy")
		while not host.receipt.begins_with("Original " + source): await process_frame
		assert(previews[-1].text.ends_with("…") and not str(previews[-1]).contains("deploy"))
		assert(host.receipt == previews[-1].text and host.receipt_job == null and fake.lines[-1] == host.receipt)
		s.done(s.saying)
		host.view.check_headline = false
		host.view.live.heads[-1].read_until = 0.0
		host.advance_delivery()
	host.screen.yours.echo.pressed.emit()
	assert(host.receipt == "" and c.echo and not c.words)
	previews.clear()
	fake.lines.clear()
	var first := ""
	for source in ["codex","claude"]:
		append_log(source, source.capitalize() + " inspect the build " + "carefully ".repeat(20) + "do not deploy")
		while host.receipt == "": await process_frame
		assert(host.receipt.ends_with(ECHO) and n.story.headline == "" and n.story.streams.is_empty())
		assert(previews.is_empty())
		assert(host.iphone == null or host.iphone.share.snapshot == {"text":host.receipt,"points":[],"kind":"user"})
		assert(host.receipt.trim_suffix(ECHO) in n.EN_OPENERS)
		if first == "": first = host.receipt
		assert(fake.lines == [first])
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
			assert(host.showing.kind == "user" and host.view.asked_story.contains(host.receipt))
			host.settings.write("messages","off")
			host.settings.write("messages","echo")
	assert(host.receipt == "")
	host.screen.languages.zh.pressed.emit()
	host.settings.write("play_voice", true)
	for source in ["codex","claude"]:
		append_log(source, "Preload at startup " + source)
		while host.receipt == "": await process_frame
		assert(host.receipt.ends_with("。你指出 PeekPal 启动时应该已经预加载了模型。"))
		assert(fake.lines[-1] == host.receipt and previews.is_empty())
		host.settings.write("messages","off")
		host.settings.write("messages","echo")
	host.settings.write("play_voice", false)
	host.screen.languages.auto.pressed.emit()
	await host.acknowledge("Would simpler settings help?", 1, [])
	assert(host.receipt.ends_with(". You want to know whether simpler settings would help."))
	assert(host.view.asked_story.contains(host.receipt))
	c.evidence_ready.emit({"sessions":[{"messages":[{"kind":"progress","text":"Delayed rejected","appended":true}]}]})
	assert(host.showing.kind == "user" and host.receipt != "")
	while n.pending != null: await process_frame
	assert(n.story.headline == "")
	host.select_view("kart")
	assert(host.can_acknowledge())
	await host.acknowledge("Check the build.", 1, [])
	assert(host.showing.kind == "user" and host.view.pops.heads[-1].receipt)
	host.settings.write("messages","off")
	host.settings.write("messages","echo")
	host.select_view("plane")
	await host.acknowledge("Invalid reply", 1, [])
	assert(host.receipt == "")
	host.view.act.questions["other"] = {"app":"codex"}
	await host.acknowledge("Hidden by a question", 2, [])
	assert(host.receipt == "")
	host.view.act.questions.clear()
	var reader = c.CodexLog.new(77, ["owner-id"], 0, 0)
	reader.messages = true
	for echo in [false, true]:
		reader.readbacks = echo
		for text in ["", "  ", "1234", "123 456", "PIN: 1234", "验证码1234", "secret", "#meta", "<tag>"]:
			var blocked := []
			reader.cue(text, blocked)
			assert(blocked.is_empty())
		for text in ["stop", "/STOP", "停止"]:
			var events := [{"event":"user.followup"}]
			reader.cue(text, events)
			assert(events.size() == 1 and events[0].get("stop_echo", false) == echo)
		for text in ["?", "1", "ok", "why?", "继续", "/rpd SA"]:
			var allowed := []
			reader.cue(text, allowed)
			assert(allowed.size() == 1)
			assert((allowed[0].readback if echo else allowed[0].data.text) == text)
	for text in ["Hidden password", "Hidden owner-id", "Hidden " + "x".repeat(2048), "Hidden <pasted_content>code</pasted_content> text"]:
		var hidden := []
		reader.cue(text, hidden)
		assert(c.ordered_messages(hidden, []).is_empty())
	var private_events := []
	reader.cue("Hidden until the model answers", private_events)
	assert(not private_events[0].data.has("text"))
	previews.clear()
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
	assert(c.ordered_messages(events, []).is_empty())
	for source in ["codex","claude"]:
		append_log(source, "Delayed request " + source)
		while host.receipt_job == null: await process_frame
		append_log(source, "stop")
		while c.worker.is_started() or c.wait <= 0: await process_frame
		await create_timer(0.45).timeout
		assert(host.receipt == "" and host.receipt_job == null)
	host.settings.write("play_voice", true)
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
		while host.receipt_job != null or n.pending != null: await process_frame
		assert(host.receipt_job == null)
		if action == "progress":
			assert(host.showing.kind == "user" and host.receipt.ends_with(ECHO))
			host.view.check_headline = false
			host.view.live.heads[-1].read_until = 0.0
			host.advance_delivery()
			assert(host.showing.kind == "user" and fake.lines[-1] == host.receipt)
			s.done(s.saying)
			host.advance_delivery()
			assert(host.receipt.ends_with(ECHO))
			while host.receipt != "": await process_frame
		else: assert(host.receipt == "")
	# The receipt deadline is independent of the agent's HTTP round trip.
	while n.pending != null: await process_frame
	assert(n.story.headline == "Build checked" and host.showing.get("text") == "Build checked")
	host.screen.languages.zh.pressed.emit()
	assert(n.language == "zh" and n.story.language == "zh")
	assert(n.story.request("fixture", {"sessions":[]}).messages[1].content.ends_with(n.story.PICKED.zh[1]))
	var zh: String = await n.acknowledge(n.Update.new(), "Inspect logs", [])
	assert(zh.ends_with("。你想检查日志。"))
	assert(await n.acknowledge(n.Update.new(), "Progress report", []) == "")
	for separator in [".", "!", "。", "！", ",", "，", " "]:
		for clause in ["你想知道模型是否已经加载。", "你发现正在加载模型。", "你发现，模型已经加载。"]:
			var accepted: String = await n.acknowledge(n.Update.new(), "Chinese example 收到" + separator + clause, [])
			assert(accepted.ends_with(clause))
	for claim in ["你的请求已经处理好了。", "你的问题正在处理中。", "你的请求我已经处理好了。", "你问过了，我正在处理。", "你想查日志。我会检查。", "已经处理。"]:
		assert(await n.acknowledge(n.Update.new(), "Chinese example 收到，" + claim, []) == "")
	assert(await n.acknowledge(n.Update.new(), "Wrong language", []) == "")
	assert(await n.acknowledge(n.Update.new(), "Mixed language", []) == "")
	host.screen.languages.en.pressed.emit()
	assert(n.language == "en" and n.story.language == "en")
	assert(n.story.request("fixture", {"sessions":[]}).messages[1].content.ends_with(n.story.PICKED.en[1]))
	var en: String = await n.acknowledge(n.Update.new(), "检查构建", [])
	assert(en.ends_with(ECHO))
	assert(await n.acknowledge(n.Update.new(), "Inspect logs", []) == "")
	host.screen.languages.auto.pressed.emit()
	assert(n.language == "auto" and n.story.language == "auto")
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
	host.clear_delivery()
	s.cancel()
	fake.lines.clear()
	host.select_view("plane")
	for source in ["codex","claude"]:
		for mode in ["on","echo"]:
			await burst(source, mode, fake)
			var short := ["commit", "提交", "yes", "好"]
			for text in short: append_log(source, text)
			var replies := [". You want to commit.", "。你想提交。", ". You agree.", "。你同意了。"]
			await drain(fake, short if mode == "on" else replies)
		append_log(source, "Burst first check")
		while host.receipt_job == null: await process_frame
		append_log(source, "Invalid acknowledgment")
		append_log(source, "Burst second check")
		await drain(fake, [". You want the first check.", ". You want the second check."])
	# A repeated notification does not speak twice. A second request with
	# identical text and timestamp still owns its own place in the queue.
	n.asked_at = 1
	n.story.headline = "Build checked"
	n.summary_queued.emit()
	n.changed.emit()
	n.changed.emit()
	assert(host.headlines.is_empty())
	n.summary_queued.emit()
	n.changed.emit()
	await drain(fake, ["Build checked", "Build checked"])
	n.choose("")
	for source in ["codex","claude"]:
		await burst(source, "on", fake)
	print("Readback checks passed")
	quit()
