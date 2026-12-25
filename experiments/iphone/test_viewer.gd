# Drive the real viewer buttons from a disposable directory. Only test codes enter this log.
extends SceneTree
var viewer
var folder := OS.get_environment("TRIAL_HOME")
var previous := ""
var flags := ""
var checked_audio := false
var mix_seen := false
var before_retry := Callable()
var desktop := OS.get_environment("TRIAL_ROLE").begins_with("mac")

func _initialize() -> void:
	viewer = load("res://main.tscn").instantiate()
	root.add_child(viewer)
	await process_frame
	if desktop:
		viewer.client.evidence_ready.disconnect(viewer.narrator.generate)
		print("Initial ",viewer.iphone.text)
	else:
		viewer.cache = folder.path_join(OS.get_environment("TRIAL_ROLE")+".json")
		viewer.restore()
		viewer.view.act.happened.connect(func(kind,d):
			if kind == "user.words" and d.text == "Please check the aircraft": print("Preview verified")
			if d.get("label") == "aircraft.gd": print("Label verified"))

func _process(_delta: float) -> bool:
	var action := folder.path_join(OS.get_environment("TRIAL_ROLE")+".cmd")
	var command := ""
	if FileAccess.file_exists(action):
		command = FileAccess.get_file_as_string(action)
		DirAccess.remove_absolute(action)
	if command == "quit": return true
	var code := ""
	if desktop:
		var button = viewer.iphone
		if button.share.stale and flags != "stale":
			flags = "stale"
			print("Stale window stopped")
		match command:
			"legacy":
				assert(button.share.mirror and not button.share.audio and not button.share.voice_sink().is_valid())
				print("Legacy display only")
			"interrupt":
				for replacement in ["private/path", ""]:
					viewer.speech.speak("A pending line",button.share.voice_sink())
					assert(not viewer.speech.worker.is_empty())
					viewer.present_headline(replacement)
					assert(viewer.speech.worker.is_empty() and not viewer.speech.deliver.is_valid())
				print("Filtered and clear cancellation verified")
			"capture": before_retry = button.share.voice_sink()
			"late":
				assert(before_retry.is_valid())
				viewer.set_voice(true)
				var bytes := PackedByteArray()
				bytes.resize(240004)
				bytes.encode_u32(0,24000)
				before_retry.call(bytes)
			"audio":
				assert(button.share.audio)
				viewer.speech.python = folder.path_join("fake_voice")
				viewer.speech.kokoro = true
				viewer.settings.set_main(62)
				viewer.settings.set_muted(true)
				viewer.settings.write("effects",25)
				viewer.settings.write("music",50)
				viewer.settings.write("voice",38)
				viewer.set_voice(true)
			"unmute": viewer.settings.set_muted(false)
			"silent": viewer.set_voice(false)
			"story":
				viewer.narrator.model = "fixture"
				viewer.narrator.story.headline = "PeekPal is connected"
				viewer.narrator.story.streams = []
				for title in ["Pairing","Live updates","中文显示","Reconnect"]:
					viewer.narrator.story.streams.append({"name":title,"changed":"private","open":"private"})
				viewer.narrator.changed.emit()
			"direct":
				viewer.narrator.model = ""
				viewer.narrator.reset()
				viewer.narrator.changed.emit()
			"on": viewer.settings.write("messages","on")
			"off": viewer.settings.write("messages","off")
			"cue": viewer.settings.write("messages","cue")
			"labels": viewer.settings.write("labels",true)
			"quiet": viewer.settings.write("events",false)
			"open": button.pressed.emit()
			"cancel": button.dialog.canceled.emit(); button.dialog.hide()
			"ok": button.dialog.confirmed.emit()
			"retry":
				assert(button.reconnect.visible)
				button.dialog.custom_action.emit("reconnect")
				assert(button.share.address == "" and button.share.next_check == 0)
			"forget": button.dialog.custom_action.emit("forget")
		if button.share.candidate != "": code = button.dialog.dialog_text.get_slice("\n",2)
		if command != "": print("After ",command," ",button.text)
	elif command == "nospeech":
		assert(viewer.voice_enabled and not viewer.voice.playing)
		print("Late speech rejected")
	elif command == "mix":
		assert(viewer.settings.read("muted") and viewer.settings.read("main") == 62)
		assert(viewer.settings.read("music") == 50 and viewer.settings.read("effects") == 25)
		assert(viewer.voice_enabled and is_equal_approx(viewer.voice.volume_linear,0.38))
		print("Mix verified")
	elif command == "silence":
		assert(not viewer.voice_enabled and not viewer.voice.playing and viewer.voice.stream == null)
		assert(is_equal_approx(viewer.settings.gain("music"),0.31))
		assert(is_equal_approx(viewer.settings.gain("effects"),0.155))
		print("Silence verified")
	elif command == "retry":
		mix_seen = false
		assert(viewer.reconnect.visible)
		viewer.reconnect.pressed.emit()
		assert(viewer.retry == 0 and viewer.socket == null and viewer.query == -1)
		print("Discovery reset")
	elif command == "forget":
		viewer.forget.pressed.emit()
		assert(viewer.warning.visible and FileAccess.file_exists(viewer.cache))
		viewer.warning.confirmed.emit()
	elif viewer.confirm.visible:
		code = viewer.pairing.text.get_slice("\n",1)
		if command == "ok": viewer.confirm.pressed.emit()
	if not desktop and viewer.state == "": mix_seen = false
	if desktop or viewer.state != "":
		for h in viewer.view.live.heads:
			if h.name == "PeekPal is connected" and not h.has("verified"):
				assert(h.parts.get_child_count() == 8)
				h.verified = true
				print("Verified four points")
			if h.name in ["Already on screen","正在检查机翼","Queued update","Checking the engine"] and not h.has("verified"):
				h.verified = true
				print("Headline verified ",h.name)
	if not desktop and viewer.state != "":
		if is_equal_approx(viewer.settings.gain("music"),0.31) and not mix_seen:
			mix_seen = true
			print("Restored mix")
		if viewer.voice.playing and not checked_audio:
			assert(viewer.voice.stream.mix_rate == 24000)
			var expected := PackedByteArray()
			expected.resize(240000)
			assert(viewer.voice.stream.data == expected)
			checked_audio = true
			print("PCM verified")
		var current := str([viewer.Activity.signs,viewer.ToolLabel.on,viewer.Activity.events])
		if current != flags:
			print("Flags ",current)
			flags = current
	if code != previous:
		previous = code
		if code != "": print("Compare ",code.replace(" ",""))
	return false
