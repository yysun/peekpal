# Exercise both log translators and the live queue. Inspect jobs before either voice server can start.
extends SceneTree

var host
var speech

class SystemVoices extends RefCounted:
	var said := []
	var ready := false
	func tts_get_voices():
		if not ready: return []
		return [{"language":"en-US","name":"Jen","id":"jen"}, {"language":"en-US","name":"Jen","id":"jen.premium.us"},
			{"language":"en-GB","name":"Zed","id":"zed"}, {"language":"zh_HK","name":"Sinji","id":"sinji.premium.hk"},
			{"language":"zh-CN","name":"Mei","id":"mei"}]
	func tts_speak(text, voice, _level, _pitch, _rate, _line, _interrupt): said.append([text, voice])
	func tts_stop(): pass

func _initialize(): run.call_deferred()

var nearby := {}

func read(reader, row: Dictionary):
	var events := []
	reader.accept(row, events)
	host.client.dispatch({"state":"watching", "count":3, "events":events,"nearby":nearby})

func start(reader, id: String):
	if reader.app == "codex":
		read(reader, {"type":"event_msg","payload":{"type":"task_started","turn_id":id}})
	else:
		read(reader, {"type":"user","uuid":id,"cwd":host.client.project,"origin":{"kind":"human"},"message":{"role":"user","content":"Check the wings."}})

func say(reader, text: String, final := false):
	var id := str(reader.seen.size())
	if reader.app == "codex":
		var item := {"type":"AgentMessage","phase":"final_answer" if final else "commentary","id":id,"content":text}
		read(reader, {"type":"event_msg","payload":{"type":"item_completed","item":item}})
	else:
		read(reader, {"type":"assistant","uuid":id,"message":{"role":"assistant","stop_reason":"end_turn" if final else "tool_use","content":[{"type":"text","text":text}]}})

# Finish the animation and playback without waiting for a frame. Keep duplicate detection intact.
func next():
	host.showing = {}
	speech.qwen.saying = 0
	speech.kokoro.saying = 0
	speech.cosyvoice.saying = 0
	speech.saying = 0
	host.advance_delivery()

func run():
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.client.set_process(false)
	speech = host.speech
	speech.qwen.available = true
	speech.kokoro.available = true
	host.settings.write("play_voice", true)
	host.settings.write("speaker", "qwen")
	host.settings.write("qwen_en", "aiden")
	# Reminders use the same headline and audio as the shared feed, without the branch label.
	var sent := []
	speech.live_requested.connect(func(text, _id): sent.append(text))
	speech.line_started.connect(func(rate): sent.append(rate))
	speech.line_sound.connect(func(bytes): sent.append(bytes))
	speech.line_ended.connect(func(): sent.append("end"))
	speech.line_stopped.connect(func(): sent.append("stopped"))
	if host.iphone != null:
		host.iphone.share.waiting.append("voice.end")
		host.iphone.share.state = "watching"
		host.client.up = true
		var relay = preload("res://common/sites.gd").new()
		host.sites = relay
		relay.voice.host = host
		relay.voice.until = Time.get_ticks_msec() + 5000
		relay.voice.line = {"end":false}
		host.queue_changes({"files":2, "label":"main", "id":100, "tree":"sample", "tip":"first"})
		host.remind()
		assert(host.client.reminders.size() == 1 and speech.qwen.saying == 0)
		relay.voice.line.clear()
		host.sites = null
		relay.free()
	else: host.queue_changes({"files":2, "label":"main", "id":100, "tree":"sample", "tip":"first"})
	host.remind()
	if host.iphone != null:
		assert(host.iphone.share.snapshot == {"text":"You have 2 uncommitted files.", "points":[],"kind":"notice"})
		host.iphone.share.waiting.clear()
	assert(speech.qwen.job.text == "You have 2 uncommitted files." and speech.qwen.job.voice == "aiden")
	speech.qwen.line_started.emit(24000)
	speech.qwen.line_sound.emit(PackedByteArray([1, 2]))
	speech.qwen.line_ended.emit()
	assert(sent.slice(-4) == [speech.qwen.job.text, 24000, PackedByteArray([1, 2]), "end"] and speech.live and speech.rotations.is_empty())
	next()
	var a = host.client.CodexLog.new(12, [], 0, 0)
	var b = host.client.ClaudeLog.new(4, {"here":host.client.project}, 0, 0)
	start(a, "first")
	start(b, "second")
	# B speaks first. A waits behind B and keeps its own turn in the rotation.
	say(b, "Testing.")
	assert(speech.last == "Testing." and speech.qwen.job.voice == "aiden")
	say(a, "测试通过了。")
	next()
	assert(speech.qwen.job.text == "测试通过了。" and speech.qwen.job.voice == "ryan")
	next()
	say(b, "继续。")
	assert(speech.qwen.job.voice == "aiden")
	next()
	say(a, "Ready?")
	assert(speech.qwen.job.voice == "ryan")
	var count: int = speech.qwen.line
	host.resume_delivery()
	assert(speech.qwen.line == count)
	next()
	say(a, "Ready?")
	assert(speech.qwen.line == count + 1)
	host.narrator.model = "fixture"
	host.narrator.asked_at = 1
	host.narrator.story.headline = "Ready."
	for reader in [b, a]:
		next()
		host.narrator.by = reader.event("progress").data
		host.narrator.summary_queued.emit()
		host.narrator.changed.emit()
		assert(speech.qwen.job.voice == ("aiden" if reader == b else "ryan"))
	host.narrator.model = ""
	# Samples, replay and a muted delivery don't consume slots.
	speech.sample("en")
	speech.speak("Replay.")
	assert(speech.qwen.job.voice == "aiden")
	speech.set_muted(true)
	speech.speak("Muted.", true, 75)
	speech.set_muted(false)
	var seen := ["aiden", "ryan"]
	for n in range(2, 9):
		if n == 3:
			# The last speaker is idle. Picking it must not skip six unheard voices.
			host.settings.write("qwen_en", seen[-1])
			speech.sample("en")
			assert(speech.qwen.job.voice == seen[-1])
		speech.speak("Next." if n % 2 else "下一个。", true, 100+n)
		assert(speech.qwen.job.voice not in seen)
		seen.append(speech.qwen.job.voice)
	# Both original chats are still live when the list wraps.
	speech.speak("Back to the start.", true, 110)
	assert(speech.qwen.job.voice == seen[2])
	host.settings.write("qwen_zh", "serena")
	speech.sample("zh")
	assert(speech.qwen.job.voice == "serena")
	speech.speak("Next chat.", true, 111)
	assert(speech.qwen.job.voice == "serena")
	speech.speak("继续。", true, 4)
	assert(speech.qwen.job.voice == "aiden")
	host.settings.write("speaker", "kokoro")
	# Give an unused preference priority without restarting the other language.
	speech.speak("开始。", true, 190)
	assert(speech.kokoro.job.voice == "zf_001")
	host.settings.write("kokoro_zh", "zm_010")
	speech.speak("下一个。", true, 191)
	assert(speech.kokoro.job.voice == "zm_010")
	host.settings.write("kokoro_zh", "zf_001")
	var mandarin := ["zf_001", "zm_010"]
	for n in range(98):
		speech.speak("继续。", true, 200+n)
		assert(speech.kokoro.job.voice not in mandarin)
		mandarin.append(speech.kokoro.job.voice)
	var pool = speech.choices("kokoro_en").values()
	for n in range(pool.size() + 1):
		speech.speak("Next.", true, 200+n)
		assert(speech.kokoro.job.voice == pool[n % pool.size()])
	speech.speak("继续。", true, 400)
	assert(speech.kokoro.job.voice == "zf_001")
	host.settings.write("kokoro_en", "am_michael")
	speech.speak("Next.", true, 401)
	assert(speech.kokoro.job.voice == "am_michael")
	speech.speak("下一个。", true, 401)
	assert(speech.kokoro.job.voice == "zm_010") # Mandarin kept its place.
	speech.system = true
	speech.tts = SystemVoices.new()
	host.settings.write("speaker", "system")
	speech.speak("Waiting.", true, 1)
	assert(speech.tts.said.is_empty())
	speech.tts.ready = true
	assert(speech.choices("voice_zh").values() == ["mei"])
	speech.picked.voice_zh = "sinji.premium.hk"
	assert(speech.choices("voice_zh").values() == ["sinji.premium.hk", "mei"])
	speech.picked.voice_zh = ""
	for id in [1, 2, 3]:
		speech.speak("Ready?", true, id)
		speech.speak("继续吗？", true, id)
	assert(speech.tts.said == [["Ready?", "jen.premium.us"], ["继续吗？", "mei"],
		["Ready?", "zed"], ["继续吗？", "mei"], ["Ready?", "jen.premium.us"], ["继续吗？", "mei"]])
	host.settings.write("voice_zh", "sinji.premium.hk")
	speech.speak("开始。", true, 99)
	assert(speech.tts.said[-1] == ["开始。", "sinji.premium.hk"])
	# A second utterance on an existing chat moves Jen behind Zed again.
	speech.speak("Next.", true, 20)
	assert(speech.tts.said[-1][1] == "zed")
	speech.speak("Again.", true, 3)
	speech.speak("Next.", true, 21)
	assert(speech.tts.said[-2][1] == "jen.premium.us" and speech.tts.said[-1][1] == "zed")
	# A and B get Jen and Zed. B finishes, so C must take Zed, not wrap to Jen.
	host.settings.write("voice_en", "jen.premium.us")
	next()
	say(a, "Starting.")
	next()
	say(b, "Finishing.")
	assert(speech.tts.said[-2][1] == "jen.premium.us" and speech.tts.said[-1][1] == "zed")
	next()
	read(b, {"type":"assistant","uuid":"last","message":{"role":"assistant","stop_reason":"end_turn","content":[{"type":"text","text":"Finished."}]}})
	next()
	say(a, "Still working.")
	next()
	var c = host.client.CodexLog.new(3, [], 0, 0)
	start(c, "third")
	say(c, "Other task.")
	assert(speech.tts.said[-2] == ["Still working.", "jen.premium.us"])
	assert(speech.tts.said[-1] == ["Other task.", "zed"])
	# A lower-quality recording of Jen is still the same busy speaker.
	read(c, {"type":"event_msg","payload":{"type":"task_complete"}})
	host.settings.write("voice_en", "jen")
	next()
	start(b, "return")
	say(b, "Back.")
	assert(speech.tts.said[-1] == ["Back.", "zed"])
	# Simulate a closed app with no finish event. Only B expires.
	host.view.act.clock += 901.0
	read(a, {"type":"event_msg","payload":{"type":"task_started","turn_id":"fresh"}})
	next()
	say(a, "Working.")
	next()
	# Leave Jen first in line, with B last to have spoken.
	speech.speak("Late audio.", true, 4)
	next()
	var d = host.client.CodexLog.new(5, [], 0, 0)
	start(d, "fourth")
	say(d, "Fresh task.")
	assert(speech.tts.said[-1] == ["Fresh task.", "zed"])
	host.free()
	cosy_dialect()
	project_cues()
	delayed_summaries()
	preference_order()
	print("Chat voices passed")
	quit()

func cosy_dialect():
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.client.set_process(false)
	speech = host.speech
	speech.cosyvoice.available = true
	speech.kokoro.available = true
	var screen = host.screen
	screen.open()
	screen.show_page(screen.PAGES.find("Voice"))
	assert(not screen.speakers.cosyvoice.disabled)
	screen.speakers.cosyvoice.pressed.emit()
	assert(speech.engine() == "cosyvoice" and screen.chinese_label.text == "Chinese dialect")
	host.settings.write("play_voice", true)
	var menu = screen.installed.zh
	assert(menu.item_count == 2 and menu.get_item_metadata(0) == "shanghai" and menu.get_item_metadata(1) == "mandarin")
	menu.item_selected.emit(0)
	var voice = speech.cosyvoice
	assert(host.narrator.shanghainese.call())
	assert(voice.job.voice == "shanghai" and voice.job.text.contains("侬") and not speech.live)
	screen.close()
	speech.cancel()
	for reader in [host.client.CodexLog.new(12, [], 0, 0), host.client.ClaudeLog.new(4, {"here":host.client.project}, 0, 0)]:
		start(reader, "dialect")
		for line in ["检查中。", "Tests passed.", "完成了。"]:
			next()
			say(reader, line)
			assert(voice.job.text == line and speech.live)
			assert(voice.job.voice == ("english" if line == "Tests passed." else "shanghai"))
	host.settings.write("speaker", "kokoro")
	assert(not host.narrator.shanghainese.call())
	assert(not voice.on and voice.saying == 0)
	host.settings.write("speaker", "cosyvoice")
	assert(speech.speaker(4, "zh") == "shanghai")
	host.settings.write("cosyvoice_zh", "mandarin")
	assert(not host.narrator.shanghainese.call())
	assert(speech.speaker(4, "zh") == "mandarin")
	host.free()

func delayed_summaries():
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.client.set_process(false)
	speech = host.speech
	speech.qwen.available = true
	host.settings.write("speaker", "qwen")
	host.settings.write("play_voice", true)
	host.narrator.model = "fixture"
	host.narrator.asked_at = 1
	var heard := []
	for session in [10, 11, 10]:
		next()
		host.narrator.queue.clear()
		if session == 11: host.narrator.queue.append({"by":{"session":10}})
		host.narrator.by = {"turn":str(session)+"-test", "session":session, "app":"codex"}
		host.narrator.story.headline = "Summary " + str(heard.size())
		host.narrator.summary_queued.emit()
		host.narrator.changed.emit()
		heard.append(speech.qwen.job.voice)
	assert(heard[0] != heard[1] and heard[0] == heard[2])
	# At capacity, a queued summary still needs its voice even after the turn ends.
	speech.system = true
	speech.tts = SystemVoices.new()
	speech.tts.ready = true
	host.settings.write("speaker", "system")
	host.settings.write("voice_en", "")
	speech.speak("First.", true, 10)
	speech.speak("Second.", true, 11)
	host.narrator.queue.append({"by":{"session":10}})
	speech.speak("Third.", true, 12)
	host.narrator.queue.clear()
	speech.speak("First again.", true, 10)
	assert(speech.tts.said == [["First.", "jen.premium.us"], ["Second.", "zed"],
		["Third.", "zed"], ["First again.", "jen.premium.us"]])
	host.narrator.model = ""
	host.free()

func preference_order():
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.client.set_process(false)
	speech = host.speech
	speech.qwen.available = true
	host.settings.write("speaker", "qwen")
	host.settings.write("play_voice", true)
	host.settings.write("qwen_en", "ryan")
	var busy = host.client.CodexLog.new(3, [], 0, 0)
	start(busy, "active")
	for i in range(1, 11): speech.speak("Checking.", true, i)
	assert(speech.qwen.job.voice == "ryan")
	host.settings.write("qwen_en", "vivian") # Busy, and Ryan just spoke.
	speech.speak("Next.", true, 11)
	assert(speech.qwen.job.voice == "aiden")
	host.free()

func project_cues():
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var client = host.client
	client.set_process(false)
	client.tracker = host.ProjectTurns.new("")
	client.words = false
	host.narrator.model = ""
	speech = host.speech
	speech.system = true
	speech.tts = SystemVoices.new()
	speech.tts.ready = true
	host.settings.write("speaker", "system")
	host.settings.write("play_voice", true)
	var now := Time.get_unix_time_from_system()
	var other := {"app":"codex","project":"Other","started":now,"last":now,"working":true,"asking":false}
	for reader in [client.CodexLog.new(12, [], 0, 0), client.ClaudeLog.new(4, {"here":client.project}, 0, 0)]:
		var repo: String = reader.app + "-project"
		client.repository_label = repo
		host.view.act.repository_label = repo
		client.label = repo
		start(reader, "test")
		nearby = {"local-1":other}
		for line in ["Checking.", "Building.", "Proceed?", "Finished."]:
			next()
			say(reader, line, line == "Finished.")
			var h = host.view.pops.heads[-1]
			assert(h.project == repo and h.name == line and speech.last == line)
			assert(h.words.get_child(-1).mesh.text == repo)
			assert(speech.tts.said[-1][0] == line)
		other.working = false
		other.asking = true
	next()
	speech.set_muted(true)
	host.enqueue_headline("Muted.")
	next()
	speech.set_muted(false)
	host.enqueue_headline("Resumed.")
	assert(speech.tts.said[-1][0] == "Resumed.")
	next()
	host.narrator.model = "fixture"
	host.narrator.asked_at = 1
	host.narrator.by = {"turn":"old", "session":4, "app":"claude"}
	host.narrator.story.headline = "Progress."
	host.narrator.summary_queued.emit()
	host.narrator.changed.emit()
	assert(speech.tts.said[-1][0] == "Progress.")
	next()
	host.narrator.story.headline = "Summary"
	host.narrator.summary_queued.emit()
	host.narrator.changed.emit()
	assert(speech.tts.said[-1][0] == "Summary")
	if host.iphone != null: assert(host.iphone.share.snapshot.text == "Summary")
	host.select_view("kart")
	assert(host.view.title.text.begins_with("claude-project · "))
	host.select_view("plane")
	host.narrator.model = ""
	next()
	speech.qwen.available = true
	host.settings.write("speaker", "qwen")
	for text in ["正在检查播放设置。", "正在检查音量。", "继续吗？"]:
		host.enqueue_headline(text)
		assert(speech.qwen.job.text == text and speech.last == text)
		if host.iphone != null: assert(host.iphone.share.snapshot.text == text)
		next()
	host.settings.write("speaker", "system")
	other.last = now - 901
	other.working = true
	other.asking = false
	client.nearby_changed.emit(nearby)
	assert(host.headline_project() == "")
	other.asking = true
	client.nearby_changed.emit(nearby)
	assert(host.headline_project() == client.repository_label)
	other.project = client.repository_label
	for rows in [nearby, {}]:
		next()
		client.nearby_changed.emit(rows)
		host.enqueue_headline("Only one.")
		assert(host.view.pops.heads[-1].project == "" and speech.tts.said[-1][0] == "Only one.")
	nearby = {}
	host.free()
