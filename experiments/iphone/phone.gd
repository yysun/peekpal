# Trust the certificate transferred over the paired device channel.
extends Node
var socket := WebSocketPeer.new()
var token := ""
var ping := 0
var deadline := 0
var replay := preload("res://common/replay.gd").new()
var client = null
var view
var acks: Array[String] = []
var started := 0
var frames := 0
var state := ""

func _ready() -> void:
	set_process(false)
	add_child(replay)
	view = preload("res://plane_view.gd").new()
	add_child(view)
	view.controls.hide()
	view.controls.set_process(false)
	view.awake_to = 1.0
	view.foot.add_theme_font_size_override("font_size",32)
	view.foot.offset_left = 160
	view.foot.offset_top = -90
	view.foot.text = "Connecting to Mac…"
	RenderingServer.frame_post_draw.connect(drawn)
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	var args := OS.get_cmdline_user_args()
	var path := args[0] if args.size() else "user://ticket.json"
	if not FileAccess.file_exists(path):
		stop()
		return
	var ticket = JSON.parse_string(FileAccess.get_file_as_string(path))
	var cert := X509Certificate.new()
	if not ticket is Dictionary or not ticket.get("token") is String or not ticket.get("url") is String or not ticket.url.begins_with("wss://") or not ticket.get("cert") is String or cert.load_from_string(ticket.cert) != OK:
		stop()
		return
	token = ticket.token
	deadline = Time.get_ticks_msec() + 30000
	set_process(true)
	if socket.connect_to_url(ticket.url,TLSOptions.client(cert,"peekpal.local")) != OK: stop()

func stop() -> void:
	clear_activity()
	view.foot.text = "Disconnected · Pair again on Mac"
	print("Disconnected")
	socket.close()
	set_process(false)

func _process(_dt: float) -> void:
	socket.poll()
	var now := Time.get_ticks_msec()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED or now > deadline:
		stop()
		return
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	if token != "":
		socket.send_text(token)
		token = ""
		ping = now + 2000
	if now >= ping:
		socket.send_text("ping")
		ping = now + 2000
	while socket.get_available_packet_count():
		var packet := socket.get_packet().get_string_from_utf8()
		deadline = now + 8000
		if packet == "pong": continue
		if packet == "reset":
			clear_activity()
			continue
		if packet in ["watching","mixed","unavailable","waiting"]:
			state = packet
			if state != "watching": clear_activity()
			view.foot.text = {"watching":"Live · Codex","mixed":"Paused · Multiple accounts","unavailable":"Mac source unavailable","waiting":"Connected · Waiting for Codex"}[state]
			print("Source ",state)
			if started == 0: started = now
			continue
		var item = JSON.parse_string(packet)
		if state != "watching" or not item is Array or item.size() != 3:
			stop()
			return
		view.act.receive(item[1],item[2])
		print("Received ",item[1])
		acks.append(item[0])

func clear_activity() -> void:
	view.act.clear()
	view.live.sweep()
	for balloon in view.live.balloons: balloon.node.queue_free()
	view.live.balloons.clear()
	view.earth.stops.clear()
	acks.clear()

func drawn() -> void:
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	for id in acks: socket.send_text(id)
	acks.clear()
	if started <= 0: return
	frames += 1
	var duration := Time.get_ticks_msec() - started
	if duration >= 60000:
		var file := FileAccess.open("user://live-fps.json",FileAccess.WRITE)
		if file: file.store_string(JSON.stringify({"frames":frames,"ms":duration,"fps":frames*1000.0/duration}))
		started = -1
