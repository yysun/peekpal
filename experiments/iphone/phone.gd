# Resolve one Bonjour name, confirm the first connection and pin it for the session.
extends Node
const Link := preload("res://link.gd")
var query := -1
var ip := ""
var probe: StreamPeerTCP
var pem := ""
var socket: WebSocketPeer
var retry := 0
var suspended := false
var sent := false
var pairing := Label.new()
var confirm := Button.new()
var forget := Button.new()
var candidate := ""
var until := 0.0
var cache := ""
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
	view.foot.text = "Looking for PeekPal on Wi-Fi…"
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	layer.add_child(pairing)
	pairing.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pairing.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pairing.grow_vertical = Control.GROW_DIRECTION_BOTH
	pairing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pairing.add_theme_font_size_override("font_size",64)
	pairing.add_theme_constant_override("outline_size",14)
	pairing.add_theme_color_override("font_outline_color",Color("#102442"))
	for button in [confirm,forget]:
		layer.add_child(button)
		button.hide()
		button.custom_minimum_size = Vector2(450,126)
		button.add_theme_font_size_override("font_size",48)
		button.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		button.grow_horizontal = Control.GROW_DIRECTION_BOTH
		button.position.y += 160
	confirm.text = "Codes match"
	confirm.pressed.connect(approve)
	forget.text = "Forget Mac"
	forget.pressed.connect(forget_mac)
	if OS.get_name() == "iOS":
		cache = OS.get_user_data_dir().path_join("../tmp/peekpal-flight.json").simplify_path()
		restore()
	RenderingServer.frame_post_draw.connect(drawn)
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	set_process(true)

# iOS can recreate the viewer during a lock. Never put the bearer token in Documents.
func restore() -> void:
	if not FileAccess.file_exists(cache): return
	var saved = JSON.parse_string(FileAccess.get_file_as_string(cache))
	var now := Time.get_unix_time_from_system()
	if saved is Dictionary and saved.get("expires") is float and saved.expires > now and saved.expires <= now + 1800 and saved.get("ip") is String and Link.local_ip(saved.ip) and saved.get("pem") is String and saved.get("key") is String and saved.key.length() == 64 and saved.key.is_valid_hex_number():
		var cert := X509Certificate.new()
		if cert.load_from_string(saved.pem) == OK and cert.save_to_string() == saved.pem:
			token = saved.key
			pem = saved.pem
			ip = saved.ip
			until = saved.expires
			view.foot.text = "Reconnecting to paired Mac…"
			forget.show()
			return
	DirAccess.remove_absolute(cache)

func approve() -> void:
	if candidate == "" or socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	token = candidate
	candidate = ""
	until = Time.get_unix_time_from_system() + 1800
	confirm.hide()
	pairing.text = ""
	socket.send_text("confirmed")
	deadline = Time.get_ticks_msec() + 8000
	if cache != "":
		var file := FileAccess.open(cache,FileAccess.WRITE)
		if file: file.store_string(JSON.stringify({"ip":ip,"pem":pem,"key":token,"expires":until}))
		else: view.foot.text = "Session cache unavailable"

func forget_mac() -> void:
	token = ""
	if cache != "" and FileAccess.file_exists(cache): DirAccess.remove_absolute(cache)
	lost()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		suspended = true
		if is_node_ready(): lost()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		suspended = false
		retry = 0

func lost() -> void:
	if query >= 0: IP.erase_resolve_item(query)
	query = -1
	probe = null
	socket = null
	candidate = ""
	confirm.hide()
	forget.visible = token != ""
	sent = false
	deadline = 0
	started = 0
	frames = 0
	state = ""
	retry = Time.get_ticks_msec() + 1500
	pairing.text = ""
	clear_activity()
	if token.is_empty():
		pem = ""
		ip = ""
		view.foot.text = "Looking for PeekPal on Wi-Fi…"
	else:
		view.foot.text = "Disconnected · Reconnecting to paired Mac…"
	print("Disconnected")

func connect_pinned(now: int) -> void:
	var cert := X509Certificate.new()
	if cert.load_from_string(pem) != OK or cert.save_to_string() != pem:
		lost()
		return
	socket = WebSocketPeer.new()
	deadline = now + 6000
	if socket.connect_to_url("wss://%s:%d" % [ip,Link.PORT],TLSOptions.client(cert,"peekpal.local")) != OK: lost()

func discover(now: int) -> void:
	if not token.is_empty():
		connect_pinned(now)
		return
	if probe == null:
		if query < 0:
			IP.clear_cache(Link.NAME)
			query = IP.resolve_hostname_queue_item(Link.NAME,IP.TYPE_IPV4)
			deadline = now + 7000
			return
		if IP.get_resolve_item_status(query) == IP.RESOLVER_STATUS_WAITING: return
		if IP.get_resolve_item_status(query) == IP.RESOLVER_STATUS_DONE:
			ip = IP.get_resolve_item_address(query)
		IP.erase_resolve_item(query)
		query = -1
		if not Link.local_ip(ip):
			lost()
			return
		probe = StreamPeerTCP.new()
		deadline = now + 4000
		if probe.connect_to_host(ip,Link.CERT_PORT) != OK: lost()
		return
	probe.poll()
	var count := probe.get_available_bytes()
	if count > 0 and count + pem.length() <= 2048:
		pem += probe.get_string(count)
		if pem.ends_with("-----END CERTIFICATE-----\n"):
			probe = null
			connect_pinned(now)
			return
	if probe.get_status() not in [StreamPeerTCP.STATUS_CONNECTING,StreamPeerTCP.STATUS_CONNECTED]: lost()

func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	if suspended or now < retry: return
	if token != "" and Time.get_unix_time_from_system() >= until:
		forget_mac()
		return
	if deadline > 0 and now > deadline:
		lost()
		return
	if socket == null:
		discover(now)
		return
	socket.poll()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		lost()
		return
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	if not sent:
		socket.send_text("pair" if token == "" else token)
		sent = true
		ping = now + 2000
	if state != "" and now >= ping:
		socket.send_text("ping")
		ping = now + 2000
	while socket.get_available_packet_count():
		var packet := socket.get_packet().get_string_from_utf8()
		deadline = now + 8000
		if candidate != "":
			lost()
			return
		if token == "" and pairing.text == "" and packet.begins_with("compare "):
			var code := Link.code(pem,packet.substr(8))
			pairing.text = "Enter this code on your Mac\n%s  %s  %s" % [code.left(4),code.substr(4,4),code.right(4)]
			view.foot.text = "Mac found · Waiting for approval"
			if OS.get_name() == "macOS": print("Compare ",code)
			deadline = now + 120000
			continue
		if token == "" and packet.begins_with("key ") and pairing.text != "":
			candidate = packet.substr(4)
			if candidate.length() != 64 or not candidate.is_valid_hex_number():
				lost()
				return
			pairing.text = "Check the code on your Mac\n" + Link.code(pem,candidate)
			confirm.show()
			deadline = now + 120000
			continue
		if token == "":
			lost()
			return
		if packet == "pong": continue
		if packet == "reset":
			clear_activity()
			continue
		if packet in ["watching","mixed","unavailable","waiting"]:
			forget.hide()
			state = packet
			if state != "watching": clear_activity()
			view.foot.text = {"watching":"Live · Codex","mixed":"Paused · Multiple accounts","unavailable":"Mac source unavailable","waiting":"Connected · Waiting for Codex"}[state]
			print("Source ",state)
			if started == 0: started = now
			continue
		var item = JSON.parse_string(packet)
		if state != "watching" or not item is Array or item.size() != 3:
			lost()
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
	if socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	for id in acks: socket.send_text(id)
	acks.clear()
	if started <= 0: return
	frames += 1
	var duration := Time.get_ticks_msec() - started
	if duration >= 60000:
		var file := FileAccess.open("user://live-fps.json",FileAccess.WRITE)
		if file: file.store_string(JSON.stringify({"frames":frames,"ms":duration,"fps":frames*1000.0/duration}))
		started = -1
