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
	sites.project = host.client.project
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
	for source in ["codex","claude"]:
		sites.completed(HTTPRequest.RESULT_SUCCESS,200,[], "12000".to_utf8_buffer())
		assert(sites.voice.listening())
		var title = "First line." if source == "codex" else "第二条消息。"
		# No Ollama. Actual progress from either reader should reach the listening viewer.
		host.clear_delivery()
		host.client.dispatch({"state":"watching", "count":1, "events":[
			{"event":"progress", "data":{"app":source, "turn":"one", "text":title}}
		]})
		var deadline = Time.get_ticks_msec()+4500
		while sites.voice.total < 96000 and Time.get_ticks_msec()<deadline:
			await process_frame
		assert(sites.voice.total == 96000, str(sites.voice.total))
		var snap = sites.snapshot()
		assert(snap.story.text == title and snap.story.app == source)
		assert(not snap.voice.has("volume") and snap.voice.line.chunks.size() == 2)
		assert(Marshalls.base64_to_raw(snap.voice.line.chunks[0]).size()==24000)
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
