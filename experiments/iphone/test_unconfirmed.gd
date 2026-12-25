# Exercise the viewer's message gate on a private loopback socket after transport setup.
# The local peer tries to declare itself live before the user has confirmed anything.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var viewer = load("res://main.tscn").instantiate()
	root.add_child(viewer)
	viewer.set_process(false)
	var oversized := PackedByteArray()
	oversized.resize(viewer.Link.MAX_CLIP + 2)
	oversized.encode_u32(0,24000)
	assert(not viewer.Link.valid_voice(oversized))
	assert(not viewer.Link.valid_voice(PackedByteArray([0,0,0,0,0,1])))
	assert(not viewer.Link.valid_voice(PackedByteArray([192,93,0,0,1])))
	assert(not viewer.apply_audio({"enabled":true,"main":999}))
	var listener := TCPServer.new()
	assert(listener.listen(0,"127.0.0.1") == OK)
	var peer := WebSocketPeer.new()
	viewer.socket = WebSocketPeer.new()
	viewer.deadline = Time.get_ticks_msec() + 5000
	assert(viewer.socket.connect_to_url("ws://127.0.0.1:%d" % listener.get_local_port()) == OK)
	var accepted := false
	var injected := false
	for i in 120:
		await process_frame
		if not accepted and listener.is_connection_available():
			assert(peer.accept_stream(listener.take_connection()) == OK)
			accepted = true
		if accepted:
			peer.poll()
			if peer.get_available_packet_count():
				assert(peer.get_packet().get_string_from_utf8() == "pair3")
				peer.send_text("compare " + "a".repeat(64))
			if viewer.confirm.visible and not injected:
				assert(viewer.token == "" and viewer.state == "")
				peer.send_text("watching")
				injected = true
		viewer._process(0.033)
		if viewer.socket == null: break
	assert(injected and viewer.token == "" and viewer.state == "" and not viewer.confirm.visible)
	viewer.cache = OS.get_user_data_dir().path_join("trial-%d.json" % OS.get_process_id())
	var crypto := Crypto.new()
	var pem := crypto.generate_self_signed_certificate(crypto.generate_rsa(2048)).save_to_string()
	var valid := {"version":1,"pem":pem,"key":"b".repeat(64)}
	for bad in [{"expires":Time.get_unix_time_from_system()+500,"ip":"127.0.0.1","pem":pem,"key":valid.key},
			{"version":1,"pem":pem,"key":"bad"},{"version":2,"pem":pem,"key":valid.key}]:
		save(viewer.cache,bad)
		viewer.restore()
		assert(viewer.token == "")
	save(viewer.cache,valid)
	viewer.restore()
	assert(viewer.token == valid.key and viewer.pem == pem and viewer.forget.visible)
	viewer.reconnect.pressed.emit()
	assert(viewer.token == valid.key and viewer.retry == 0 and viewer.query == -1)
	viewer.forget.pressed.emit()
	assert(viewer.warning.visible and FileAccess.file_exists(viewer.cache))
	viewer.warning.confirmed.emit()
	assert(viewer.token == "" and not FileAccess.file_exists(viewer.cache))
	print("Unconfirmed host refused")
	quit()

func save(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify(value))
