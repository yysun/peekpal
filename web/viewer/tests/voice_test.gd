# Exercise speech from snapshots, without starting an HTTP publisher.
extends SceneTree

func _initialize(): run.call_deferred()

func relay_upgrade(sites, host):
	var headers = ["X-PeekPal-Activity: 1"]
	var lease = "12000".to_utf8_buffer()
	sites.sent_voice = true
	sites.completed(HTTPRequest.RESULT_SUCCESS,200,headers,lease)
	host.present_headline("Before upgrade.", [], "codex")
	# First retry without activity, then fall back to text on an old Worker.
	sites.completed(HTTPRequest.RESULT_SUCCESS,400,[],PackedByteArray())
	assert(not sites.supports_activity and sites.snapshot().has("voice"))
	sites.completed(HTTPRequest.RESULT_SUCCESS,400,[],PackedByteArray())
	assert(not sites.voice.listening())
	for attempt in range(2):
		var retry = sites.voice_retry_at
		assert(retry > Time.get_ticks_msec())
		sites.sent_voice = false
		# A text-only write can still see the previous viewer's unexpired lease.
		sites.completed(HTTPRequest.RESULT_SUCCESS,200,headers,lease)
		var text = sites.snapshot(retry - 1)
		assert(text.story.text == "Before upgrade." and not text.has("voice"))
		assert(not sites.voice.listening() and sites.note == "Relay live")
		assert(sites.snapshot(retry).voice == {"state":"ready"})
		sites.sent_voice = true
		if attempt == 0:
			sites.completed(HTTPRequest.RESULT_SUCCESS,400,[],PackedByteArray())
			assert(sites.supports_activity and not sites.snapshot().has("voice"))
	# An upgraded relay accepts the retry. Only a fresh listener can start speech.
	sites.completed(HTTPRequest.RESULT_SUCCESS,200,headers,"null".to_utf8_buffer())
	assert(sites.snapshot().voice == {"state":"ready"} and not sites.voice.listening())

func run():
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.client.process_mode = Node.PROCESS_MODE_DISABLED
	host.client.up = true
	host.iphone.share.status("watching",1)
	var sites := preload("res://common/sites.gd").new()
	sites.destination = "Relay"
	sites.token = "fixture"
	sites.attach(host)
	host.settings.chosen["phone_voice_muted"] = true # Saved by an older Mac.
	host.settings.write("play_voice",false)
	host.settings.write("voice",0)
	assert(host.narrator.model == "")
	host.speech.speak("No viewer.", true)
	assert(not host.speech.kokoro.on)
	assert(sites.snapshot().voice == {"state":"ready"})
	assert(not sites.voice.listening())
	relay_upgrade(sites, host)
	var events = []
	sites.completed(HTTPRequest.RESULT_SUCCESS,200,events,"null".to_utf8_buffer())
	for source in ["codex","claude"]:
		host.settings.write("events",false)
		sites.receive("turn.started",{"turn":source,"app":source})
		sites.receive("tool.started",{"turn":source,"app":source,"kind":"command","tool":"private","label":"secret"})
		assert(sites.counts[source].events.launches == 1 and host.view.act.words.is_empty())
		assert(not JSON.stringify(sites.snapshot()).contains("secret"))
		host.settings.write("events",true)
		assert(not sites.voice.listening())
		var title = "第一条消息。" if source == "codex" else "第二条消息。"
		var session := 1 if source == "codex" else 2
		# No Ollama. Actual progress from either reader should reach the listening viewer.
		host.clear_delivery()
		host.client.dispatch({"state":"watching", "count":session, "events":[
			{"event":"turn.started", "data":{"app":source, "turn":source, "session":session}},
			{"event":"progress", "data":{"app":source, "turn":source, "session":session, "text":title}}
		]})
		sites.sent_offer = sites.voice.pending_id(sites.snapshot().story)
		assert(sites.sent_offer > 0 and not sites.voice.listening() and host.speech.last == "")
		sites.posted_at = Time.get_ticks_msec()
		sites.completed(HTTPRequest.RESULT_SUCCESS,200,events,"12000".to_utf8_buffer())
		assert(sites.voice.listening())
		var job = host.speech.kokoro.job
		assert(job.text == title and job.voice == ("zf_001" if session == 1 else "zf_002"))
		var deadline = Time.get_ticks_msec()+4500
		while not sites.voice.complete and Time.get_ticks_msec()<deadline:
			await process_frame
		assert(sites.voice.total == 96000, str(sites.voice.total))
		var snap = sites.snapshot()
		assert(snap.story.text == title and snap.story.app == source)
		assert(not snap.voice.has("volume") and snap.voice.line.chunks.size() == 3)
		for chunk in snap.voice.line.chunks:
			assert(Marshalls.base64_to_raw(chunk).size() == 24000)
		assert(not snap.voice.line.end)
		# Local settings must leave the browser's current stream intact.
		var id = snap.voice.line.id
		host.settings.write("voice", 60)
		host.settings.write("play_voice", true)
		host.settings.write("play_voice", false)
		host.settings.write("voice", 0)
		assert(sites.voice.listening() and sites.voice.line.id == id)
		sites.voice.next = 0
		snap = sites.snapshot()
		assert(snap.voice.line.end and snap.voice.line.chunks.size() == 4)
		host.present_headline("Replacement.",[],source)
		assert(not sites.snapshot().voice.has("line"))
		host.speech.cancel()
		host.speech.speak("Private.",true)
		sites.voice.begin(24000)
		assert(sites.voice.line.is_empty() and host.speech.kokoro.saying == 0)
		host.speech.cancel()
		sites.voice.until = 0
		assert(not sites.voice.listening())
	# No desktop sound. A quick answer must wait through demand detection and the last PCM chunk.
	host.clear_delivery()
	host.sites = sites
	host.settings.write("messages","on")
	var prompt := "Please check the logs."
	host.receive("user.words", {"text":prompt,"session":2})
	host.enqueue_headline("Already checked.")
	host.view.check_headline = false
	host.view.live.heads[-1].read_until = 0.0
	host.advance_delivery()
	assert(sites.snapshot().story == {"text":prompt, "points":[]} and host.headlines.size() == 1)
	sites.supports_kind = true
	assert(sites.snapshot().story.kind == "user")
	sites.sent_offer = sites.voice.pending_id(sites.snapshot().story)
	sites.posted_at = Time.get_ticks_msec()
	sites.completed(HTTPRequest.RESULT_SUCCESS,200,events,"12000".to_utf8_buffer())
	var limit := Time.get_ticks_msec() + 6500
	while not sites.voice.complete and Time.get_ticks_msec() < limit: await process_frame
	assert(sites.voice.total == 96000 and sites.snapshot().voice.line.chunks.size() == 3)
	host.advance_delivery()
	assert(host.receipt == prompt and host.speech.last == prompt)
	sites.voice.next = 0
	assert(sites.snapshot().voice.line.end)
	while host.speech.kokoro.saying > 0 and Time.get_ticks_msec() < limit: await process_frame
	sites.voice.next = 0
	while host.receipt != "" and Time.get_ticks_msec() < limit: await process_frame
	assert(sites.snapshot().story.text == "Already checked.")
	# Drain the answer before tearing down the listener for the cold-start case.
	while not sites.voice.complete and Time.get_ticks_msec() < limit: await process_frame
	assert(sites.voice.title == "Already checked." and sites.voice.total == 96000)
	host.sites = null
	host.clear_delivery()
	# The stand-in leaves Codex lines pending to simulate a cold engine.
	for renewed in [true, false]:
		var text = "Codex warmup " + str(renewed)
		host.speech.cancel()
		sites.voice.until = 0
		host.present_headline(text, [], "codex")
		host.speech.speak(text, true)
		sites.sent_offer = sites.voice.pending_id(sites.snapshot().story)
		sites.posted_at = Time.get_ticks_msec()
		sites.completed(HTTPRequest.RESULT_SUCCESS,200,events,"6000".to_utf8_buffer())
		var check = sites.posted_at + 4100
		assert(sites.voice.needs_check(check, sites.snapshot().story))
		assert(not sites.voice.needs_check(check + 250, sites.snapshot().story))
		sites.sent_offer = 0
		sites.posted_at = check
		sites.completed(HTTPRequest.RESULT_SUCCESS,200,events,("11000" if renewed else "null").to_utf8_buffer())
		assert((sites.voice.until > check + 5000) == renewed)
		host.speech.line_started.emit(24000)
		host.speech.line_sound.emit(PackedByteArray([1,2]))
		host.speech.line_ended.emit()
		assert(sites.snapshot().voice.has("line") == renewed)
		host.speech.cancel()
		sites.voice.checked_until = 0
	# Without an affirmative reply even a matching displayed line stays silent.
	host.present_headline("Unheard", [], "codex")
	host.speech.speak("Unheard", true)
	sites.sent_offer = sites.voice.pending_id(sites.snapshot().story)
	assert(sites.sent_offer > 0)
	sites.completed(HTTPRequest.RESULT_SUCCESS,200,events,"null".to_utf8_buffer())
	assert(host.speech.last == "" and sites.voice.offer == "")
	host.settings.write("voice",60)
	host.settings.write("play_voice",true)
	host.present_headline("Local", [], "codex")
	host.speech.speak("Local",true)
	sites.sent_offer = sites.voice.pending_id(sites.snapshot().story)
	assert(sites.sent_offer > 0)
	var deadline = Time.get_ticks_msec()+3500
	while not sites.voice.complete and Time.get_ticks_msec()<deadline: await process_frame
	assert(sites.voice.total == 96000 and not sites.snapshot().voice.has("line"))
	sites.posted_at = Time.get_ticks_msec()
	sites.completed(HTTPRequest.RESULT_SUCCESS,200,events,"12000".to_utf8_buffer())
	assert(sites.snapshot().voice.line.first == 0)
	host.speech.cancel()
	host.settings.write("play_voice",false)
	host.settings.write("voice",0)
	sites.completed(HTTPRequest.RESULT_SUCCESS,200,[], "12000".to_utf8_buffer())
	host.present_headline("Long until expiry.", [], "codex")
	host.speech.speak("Long until expiry.", true)
	assert(host.speech.kokoro.saying > 0)
	sites.voice.until = Time.get_ticks_msec()
	await process_frame
	await process_frame
	assert(not host.speech.kokoro.on and host.speech.last == "")
	assert(sites.snapshot().voice.state == "ready" and not sites.snapshot().voice.has("line"))
	host.client.up = false
	assert(not sites.snapshot().has("voice"))
	sites.free()
	host.queue_free()
	await process_frame
	print("VOICE OK")
	quit()
