# Resolve one Bonjour name, confirm the first connection and retain the approved workspace certificate.
extends Node
const Link := preload("res://common/iphone/link.gd")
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
var approved := false
var cache := ""
var token := ""
var ping := 0
var deadline := 0
var replay := preload("res://common/replay.gd").new()
var client = null
var settings := preload("res://common/settings.gd").new("","")
const Activity := preload("res://common/activity.gd")
const ToolLabel := preload("res://common/tool_label.gd")
var view
var acks: Array[String] = []
var started := 0
var frames := 0
var state := ""
var headlines: Array[Dictionary] = []

func _ready() -> void:
	set_process(false)
	add_child(replay)
	replay.set_process_unhandled_key_input(false) # The phone has no local session to replay.
	view = preload("res://plane_view.gd").new()
	add_child(view)
	# iOS system fallback lacks glyph outlines for the 3D letters.
	view.bold.fallbacks = [preload("res://fonts/NotoSansSC.ttf")]
	view.thin.fallbacks = view.bold.fallbacks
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
		cache = OS.get_user_data_dir().path_join("../Library/Application Support/peekpal-pair.json").simplify_path()
		restore()
	RenderingServer.frame_post_draw.connect(drawn)
	if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
	set_process(true)

# Only a confirmed pair can be restored. Never use a previous trial ticket or save the Mac address.
func restore() -> void:
	if not FileAccess.file_exists(cache): return
	var file := FileAccess.open(cache,FileAccess.READ)
	if file == null or file.get_length() > 8192: return
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK: return
	var saved = parser.data
	if saved is Dictionary and saved.get("version") == 1 and saved.get("pem") is String and saved.get("key") is String and saved.key.length() == 64 and saved.key.is_valid_hex_number():
		var cert := X509Certificate.new()
		if cert.load_from_string(saved.pem) == OK and cert.save_to_string() == saved.pem:
			token = saved.key
			pem = saved.pem
			view.foot.text = "Reconnecting to paired Mac…"
			forget.show()

func save_pair() -> bool:
	if cache == "": return OS.get_name() != "iOS"
	if DirAccess.make_dir_recursive_absolute(cache.get_base_dir()) != OK: return false
	var file := FileAccess.open(cache + ".new",FileAccess.WRITE)
	if file == null: return false
	var written := file.store_string(JSON.stringify({"version":1,"pem":pem,"key":token}))
	file.flush()
	var ok := written and file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(cache + ".new",cache) == OK

func approve() -> void:
	if candidate == "" or socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	approved = true
	confirm.hide()
	pairing.text = "Confirm on your Mac"
	socket.send_text("confirmed")

func forget_mac() -> void:
	if cache != "" and FileAccess.file_exists(cache) and DirAccess.remove_absolute(cache) != OK:
		view.foot.text = "Cannot forget Mac. Check storage."
		return
	token = ""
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
	approved = false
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
		if not token.is_empty():
			connect_pinned(now)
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

# Plane also calls this after a home-flight toggle. Connection state owns the phone footer.
func footer() -> void:
	pass

func present(update: Dictionary) -> void:
	view.display_headline(update.text,update.get("points",[]))

func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	if suspended or now < retry: return
	if deadline > 0 and now > deadline:
		lost()
		return
	if not headlines.is_empty() and view.headline_ready(): present(headlines.pop_front())
	if socket == null:
		discover(now)
		return
	socket.poll()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		lost()
		return
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	if not sent:
		socket.send_text("pair3" if token == "" else token)
		sent = true
		ping = now + 2000
	if state != "" and now >= ping:
		socket.send_text("ping")
		ping = now + 2000
	while socket.get_available_packet_count():
		var packet := socket.get_packet().get_string_from_utf8()
		deadline = now + 8000
		if candidate != "":
			if not approved or packet != "accepted":
				lost()
				return
			token = candidate
			candidate = ""
			pairing.text = ""
			if not save_pair():
				view.foot.text = "Could not save pairing"
				pairing.text = "Paired for this session only"
			continue
		if token == "":
			if not packet.begins_with("compare ") or packet.length() != 72 or not packet.substr(8).is_valid_hex_number():
				lost()
				return
			candidate = packet.substr(8)
			var code := Link.code(pem,candidate)
			pairing.text = "Check the code on your Mac\n%s   %s   %s" % [code.left(4),code.substr(4,4),code.right(4)]
			view.foot.text = "Confirm on both devices only if the codes match."
			confirm.show()
			deadline = now + 120000
			continue
		if packet == "pong": continue
		if packet.begins_with("display ") and state != "":
			var flags = JSON.parse_string(packet.substr(8))
			if not flags is Array or flags.size() != 4 or not flags.all(func(flag): return flag is bool):
				lost()
				return
			Activity.signs = flags[0]
			ToolLabel.on = flags[1]
			Activity.events = flags[2]
			view.act.hush()
			view.hush(flags[3])
			continue
		if packet == "reset":
			clear_activity()
			continue
		if packet in ["watching","mixed","unavailable","waiting"]:
			forget.hide()
			if state == "": socket.send_text("mirror1")
			state = packet
			if state != "watching": clear_activity()
			view.foot.text = {"watching":"Live · Workspace","mixed":"Paused · Multiple accounts","unavailable":"Mac source unavailable","waiting":"Connected · Waiting for activity"}[state]
			print("Source ",state)
			if started == 0: started = now
			continue
		var item = JSON.parse_string(packet)
		if state != "watching" or not item is Array or item.size() != 3:
			lost()
			return
		if item[1] == "progress":
			if item[2].text == "":
				headlines.clear()
				view.display_headline("")
			elif view.headline_ready() and headlines.is_empty(): present(item[2])
			else: headlines.append(item[2])
		else:
			view.act.receive(item[1],item[2])
		print("Received ",item[1])
		acks.append(item[0])

func clear_activity() -> void:
	headlines.clear()
	view.display_headline("")
	var previous := [Activity.signs,Activity.events,ToolLabel.on]
	Activity.signs = false
	Activity.events = false
	ToolLabel.on = false
	view.hush(false)
	for plane in view.planes: plane.quiet()
	Activity.signs = previous[0]
	Activity.events = previous[1]
	ToolLabel.on = previous[2]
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
