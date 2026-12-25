# Development Mac only. Exercise the real in-memory system renderer, independent of any workspace.
extends SceneTree
var received := PackedByteArray()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var speech = load("res://common/speech.gd").new()
	root.add_child(speech)
	speech.enabled = true
	speech.system = true
	speech.set_level(0.0)
	var send := func(bytes): received = bytes.duplicate()
	speech.speak("Skip this first line.",send)
	speech.speak("Testing the paired phone.",send)
	for i in 500:
		await process_frame
		if not received.is_empty(): break
	assert(speech.playing and speech.last == "Testing the paired phone.")
	assert(received.size() > 1000 and received.slice(4) == speech.stream.data)
	assert(received.decode_u32(0) == speech.stream.mix_rate)
	assert(received.slice(4).count(0) < received.size()-4)
	print("System PCM and replacement verified ",received.size())
	received.clear()
	speech.speak("取消这句话。",send)
	speech.cancel()
	assert(not speech.deliver.is_valid() and speech.worker.is_empty() and received.is_empty())
	await create_timer(0.2).timeout
	speech.queue_free()
	await process_frame
	quit()
