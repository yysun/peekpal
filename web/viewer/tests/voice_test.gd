# Exercise speech from snapshots, without starting an HTTP publisher.
extends SceneTree

func _initialize(): run.call_deferred()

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
	host.settings.write("voice_muted",true)
	host.speech.enabled = true
	host.speech.prepare()
	assert(sites.snapshot().voice == {"state":"ready"})
	assert(not host.speech.elsewhere.call())
	for source in ["codex","claude"]:
		sites.completed(HTTPRequest.RESULT_SUCCESS,200,[], "12000".to_utf8_buffer())
		assert(host.speech.elsewhere.call())
		var title = "First line." if source == "codex" else "第二条消息。"
		host.present_headline(title,[],source)
		host.speech.speak(title,true)
		var deadline = Time.get_ticks_msec()+4500
		while sites.voice.total < 96000 and Time.get_ticks_msec()<deadline:
			await process_frame
		assert(sites.voice.total == 96000, str(sites.voice.total))
		var snap = sites.snapshot()
		assert(not snap.voice.has("volume") and snap.voice.line.chunks.size() == 2)
		assert(Marshalls.base64_to_raw(snap.voice.line.chunks[0]).size()==24000)
		assert(not snap.voice.line.end)
		sites.voice.next = 0
		snap = sites.snapshot()
		assert(snap.voice.line.end and snap.voice.line.chunks.size() == 4)
		host.present_headline("Replacement.",[],source)
		assert(not sites.snapshot().voice.has("line"))
		host.speech.cancel()
		host.speech.speak("Private.",true)
		sites.voice.begin(24000)
		assert(sites.voice.line.is_empty())
		host.speech.cancel()
		sites.voice.until = 0
		assert(not host.speech.elsewhere.call())
	host.settings.write("phone_voice_muted", true)
	assert(sites.snapshot().voice.state == "muted")
	host.client.up = false
	assert(not sites.snapshot().has("voice"))
	sites.free()
	host.queue_free()
	await process_frame
	print("VOICE OK")
	quit()
