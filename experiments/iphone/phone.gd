# Resolve one Bonjour name, confirm the first connection and retain the approved workspace certificate.
extends Node
const Link := preload("res://common/iphone/link.gd")
const STATUS := {"mixed":"Paused · Multiple accounts","unavailable":"Mac source unavailable","waiting":"Connected · Waiting for activity"}
const AGENT := "user://last-agent.txt" # Only "claude" or "codex".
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
var reconnect := Button.new()
var flight_controls := preload("res://plane/phone_controls.gd").new()
var go_home := Button.new()
const SPEEDS := [0.5, 1.0, 2.0]
var speed_row := HBoxContainer.new()
var slower := Button.new()
var faster := Button.new()
var rate := Label.new()
var photo := Button.new()
var warning := ConfirmationDialog.new()
var candidate := ""
var approved := false
var can_count := false # The Mac answers "changes".
var peek := 0 # Until then the buttons show while live, after a tap.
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
const StatusBar := preload("res://common/status.gd")
var status_bar: StatusBar
var acks: Array[String] = []
var started := 0
var frames := 0
var state := ""
var voice := preload("res://common/streamed_sound.gd").new()
var check_mix_at := 0

func _ready() -> void:
	set_process(false)
	add_child(voice)
	add_child(replay)
	replay.set_process_unhandled_key_input(false) # The phone has no local session to replay.
	view = preload("res://plane_view.gd").new()
	view.can_pop_balloons = true
	view.first = FileAccess.get_file_as_string(AGENT) if FileAccess.file_exists(AGENT) else ""
	view.sky_tapped.connect(func(at):
		if state != "watching" or not can_count: return
		view.live.offer(view.from_star(at))
		socket.send_text("changes"))
	add_child(view)
	view.eye.set_process_unhandled_input(false) # Native phone touches own orbit and pinch.
	view.cues.reading = func(): return voice.started
	# iOS system fallback lacks glyph outlines for the 3D letters.
	view.bold.fallbacks = [preload("res://fonts/NotoSansSC.ttf")]
	view.thin.fallbacks = view.bold.fallbacks
	# At phone viewing distance the city names need the same scale as the footer.
	view.cities.scale = Vector2(2, 2)
	view.controls.hide()
	view.controls.set_process(false)
	view.awake_to = 1.0
	view.foot.add_theme_font_size_override("font_size",32)
	status_bar = StatusBar.new(view.foot, view.music)
	status_bar.live.hide()
	status_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	status_bar.offset_left = 160
	status_bar.offset_right = -900 # Leave room for Fly home and Reconnect.
	status_bar.offset_top = -110
	status_bar.offset_bottom = -30
	view.foot.text = "Looking for PeekPal · Click Pair iPhone on the Mac"
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	view.photo_changed.connect(func(active): layer.visible = not active)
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
	forget.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	forget.offset_left = -610
	forget.offset_right = -160
	forget.offset_top = 48
	forget.offset_bottom = 174
	layer.add_child(warning)
	warning.title = "Forget Mac?"
	warning.dialog_text = "This removes the saved pairing. To reconnect without a new code, cancel and tap Reconnect."
	warning.dialog_autowrap = true
	warning.min_size = Vector2i(980,350)
	warning.get_label().add_theme_font_size_override("font_size",38)
	warning.ok_button_text = "Forget Mac"
	for button in [warning.get_ok_button(),warning.get_cancel_button()]:
		button.add_theme_font_size_override("font_size",38)
		button.custom_minimum_size = Vector2(320,112)
	forget.pressed.connect(func(): warning.popup_centered())
	warning.confirmed.connect(forget_mac)
	layer.add_child(reconnect)
	reconnect.text = "Connect"
	reconnect.add_theme_font_size_override("font_size",38)
	layer.add_child(go_home)
	go_home.add_theme_font_size_override("font_size",38)
	go_home.hide()
	for one in [[reconnect,-500],[go_home,-880]]:
		one[0].set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		one[0].offset_left = one[1]
		one[0].offset_right = one[1] + 340
		one[0].offset_top = -170
		one[0].offset_bottom = -48
	layer.add_child(speed_row)
	speed_row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	speed_row.offset_left = -880
	speed_row.offset_right = -540
	speed_row.offset_top = -316
	speed_row.offset_bottom = -194
	for control in [slower, rate, faster]:
		speed_row.add_child(control)
		control.add_theme_font_size_override("font_size", 38)
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slower.text = "−"
	faster.text = "+"
	slower.pressed.connect(change_speed.bind(-1))
	faster.pressed.connect(change_speed.bind(1))
	set_speed(1.0)
	speed_row.hide()
	layer.add_child(photo)
	photo.text = "Photo"
	photo.add_theme_font_size_override("font_size",38)
	photo.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	photo.offset_left = -500
	photo.offset_right = -160
	photo.offset_top = -316
	photo.offset_bottom = -194
	photo.hide()
	photo.pressed.connect(func(): view.set_photo(true))
	go_home.pressed.connect(view.fly_home)
	reconnect.pressed.connect(retry_now)
	if OS.get_name() == "iOS":
		cache = OS.get_user_data_dir().path_join("../Library/Application Support/peekpal-pair.json").simplify_path()
		restore()
	RenderingServer.frame_post_draw.connect(drawn)
	if DisplayServer.get_name() != "headless":
		# Compile the 3D text shader during startup, before a restored headline arrives.
		view.display_headline("PeekPal")
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		view.display_headline("")
	set_process(true)

func change_speed(delta: int) -> void:
	# Step from the displayed speed, including between presets after a drag.
	var current := snappedf(view.flight_speed, 0.01)
	if delta > 0: set_speed(1.0 if current < 1.0 else SPEEDS.back())
	else: set_speed(1.0 if current > 1.0 else SPEEDS.front())

func set_speed(value: float) -> void:
	view.flight_speed = clampf(value, SPEEDS.front(), SPEEDS.back())
	var current := snappedf(view.flight_speed, 0.01)
	rate.text = String.num(current, 2).trim_suffix(".0") + "×"
	slower.disabled = current <= SPEEDS.front()
	faster.disabled = current >= SPEEDS.back()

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
			restore_flight()
			view.foot.text = "Reconnecting to paired Mac…"
			forget.show()
			reconnect.text = "Reconnect"

# Disposable local preferences. Never rewrite the credential on slider changes.
const MIX := ["main", "music", "effects", "muted"]

func restore_flight() -> void:
	if not FileAccess.file_exists(cache + ".flight"): return
	var file := FileAccess.open(cache + ".flight", FileAccess.READ)
	if file == null or file.get_length() > 2048: return
	var saved = JSON.parse_string(file.get_as_text())
	if not saved is Dictionary or saved.get("pair") != token.sha256_text(): return
	if saved.get("home") != [] and not view.city.valid(saved.get("home")): return
	for key in MIX:
		if not settings.valid_value(key, saved.get(key)): return
	view.city.given = saved.home
	view.city.reset()
	for key in MIX: settings.chosen[key] = saved[key]

func save_flight() -> void:
	if cache == "" or token == "" or not FileAccess.file_exists(cache): return
	var saved := {"pair":token.sha256_text(), "home":view.city.given}
	for key in MIX: saved[key] = settings.read(key)
	var file := FileAccess.open(cache + ".flight", FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(saved))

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
	pairing.text = "Connecting…"
	socket.send_text("confirmed")

func retry_now() -> void:
	if candidate != "": return
	lost()
	ip = ""
	retry = 0
	view.foot.text = "Searching Wi-Fi… Open Pair iPhone on the Mac." if token == "" else "Reconnecting… Check sharing on the Mac."

func forget_mac() -> void:
	if state != "" or token == "": return
	# Keep the pairing available for another attempt if the city cannot be removed.
	if cache != "":
		for path in [cache + ".flight", cache]:
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
				view.foot.text = "Cannot forget Mac. Check storage."
				return
	if view.homing: view.fly_home()
	view.city.given = []
	view.city.reset()
	settings.chosen.clear()
	token = ""
	lost()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		suspended = true
		flight_controls.cancel()
		if is_node_ready(): lost()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		suspended = false
		retry = 0

func lost() -> void:
	if state != "": clear_activity()
	view.set_photo(false)
	if query >= 0: IP.erase_resolve_item(query)
	query = -1
	probe = null
	socket = null
	candidate = ""
	approved = false
	confirm.hide()
	forget.visible = token != ""
	reconnect.text = "Connect" if token == "" else "Reconnect"
	reconnect.show()
	sent = false
	deadline = 0
	started = 0
	frames = 0
	state = ""
	status_bar.live.hide()
	retry = Time.get_ticks_msec() + 1500
	pairing.text = ""
	if token.is_empty():
		pem = ""
		ip = ""
		view.foot.text = "Looking for PeekPal · Click Pair iPhone on the Mac"
	else:
		view.foot.text = "Disconnected · Reconnecting to paired Mac…"
	print("Disconnected")

func connect_pinned(now: int) -> void:
	var cert := X509Certificate.new()
	if cert.load_from_string(pem) != OK or cert.save_to_string() != pem:
		lost()
		return
	socket = WebSocketPeer.new()
	socket.inbound_buffer_size = Link.BUFFER
	deadline = now + 6000
	if socket.connect_to_url("wss://%s:%d%s" % [ip,Link.PORT,Link.VOICE_PATH],TLSOptions.client(cert,"peekpal.local")) != OK: lost()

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

# The buttons appear in the next frame, so this tap cannot press them.
func _input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
		peek = Time.get_ticks_msec() + 5000

	if e is InputEventScreenDrag:
		flight_controls.drag(e, view)
	elif e is InputEventScreenTouch and not e.pressed:
		flight_controls.release(e, view)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed and candidate == "":
		flight_controls.press(e, view)

# The phone picks its own tracks, so the Mac cannot tell which one plays here.
func show_status() -> void:
	status_bar.live.visible = state == "watching"
	var flight: String = view.flight_note(state == "watching")
	if view.home_warning > 0.0: flight = "cannot find your city"
	var message: String = STATUS.get(state, "")
	view.foot.text = message + ("  ·  " if message != "" and flight != "" else "") + flight

func _process(dt: float) -> void:
	flight_controls.step(self, dt)
	voice.play_on()
	var now := Time.get_ticks_msec()
	if state == "watching": reconnect.visible = now < peek
	speed_row.visible = candidate == "" and now < peek
	go_home.visible = speed_row.visible
	go_home.disabled = view.city.given.is_empty() and not view.homing
	photo.visible = state == "watching" and now < peek
	# With no replay strip, the footer can use the space left by the hidden buttons.
	status_bar.offset_right = -900 if go_home.visible else (-520 if reconnect.visible else -160)
	go_home.text = "Fly freely" if view.homing else ("Set on Mac" if go_home.disabled else "Fly home")
	if state != "": show_status()
	elif candidate == "" and (view.homing or view.foot.text.begins_with("Offline")):
		view.foot.text = "Offline · " + (view.flight_note() if view.homing else "Reconnecting…")
	if suspended or now < retry: return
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
		socket.send_text("pair3" if token == "" else token)
		sent = true
		ping = now + 2000
	if state != "" and now >= ping:
		socket.send_text("ping")
		ping = now + 2000
	while socket.get_available_packet_count():
		var bytes := socket.get_packet()
		if not socket.was_string_packet():
			if state == "" or bytes.size() % 2 != 0 or voice.sound.size() + bytes.size() > Link.MAX_VOICE:
				lost()
				return
			deadline = now + 8000
			if voice.opened: voice.sound.append_array(bytes) # Otherwise it was stopped on the way.
			continue
		var packet := bytes.get_string_from_utf8()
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
			view.foot.text = "Tap Codes match only if your Mac shows this same code."
			reconnect.hide()
			confirm.show()
			deadline = now + 120000
			continue
		if packet == "pong": continue
		if state != "" and packet.begins_with("changes "):
			if not tell_changes(JSON.parse_string(packet.substr(8))):
				lost()
				return
			continue
		if state != "" and packet.begins_with("audio "):
			if not apply_audio(JSON.parse_string(packet.substr(6))):
				lost()
				return
			continue
		if state != "" and packet.begins_with("voice."):
			if packet == "voice.stop": voice.silence()
			elif packet == "voice.end": voice.complete = true
			elif int(packet.substr(12)) not in range(8000,48001):
				lost()
				return
			elif state == "watching": voice.begin(int(packet.substr(12)))
			continue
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
			warning.hide()
			forget.hide()
			reconnect.text = "Reconnect"
			reconnect.show()
			if state == "":
				socket.send_text("mirror1")
				view.idle = 0.0 # Back behind the plane, also when the Mac has nothing new.
			state = packet
			if state != "watching":
				view.set_photo(false)
				clear_activity()
			print("Source ",state)
			if started == 0: started = now
			continue
		var item = JSON.parse_string(packet)
		if state != "watching" or not item is Array or item.size() != 3:
			lost()
			return
		if item[1] == "progress":
			var turn = item[2].get("turn","")
			view.speaker = turn if turn is String else ""
			view.display_headline(item[2].text,item[2].get("points",[]))
		else:
			view.act.receive(item[1],item[2])
			if item[1] == "turn.started": worked(item[2].app)
		print("Received ",item[1])
		acks.append(item[0])

func tell_changes(now) -> bool:
	if not now is Dictionary: return false
	if not now.is_empty():
		var u = now.get("uncommitted")
		if not u is Dictionary or not [u.get("files"),u.get("added"),u.get("deleted"),now.get("untracked")].all(func(n): return n is float and n >= 0): return false
	view.show_changes(now)
	return true

# The first plane has this agent's color next time.
func worked(app: String) -> void:
	if app == view.first: return
	view.first = app
	var file := FileAccess.open(AGENT,FileAccess.WRITE)
	if file: file.store_string(app)

func apply_audio(levels) -> bool:
	if not levels is Dictionary or not levels.get("enabled") is bool: return false
	var mix := {}
	for key in ["main","music","effects","muted","voice"]:
		if not settings.valid_value(key,levels.get(key)): return false
		mix[key] = levels[key]
	# iOS does not tell the time zone, so home comes from the Mac. An older one sends none.
	var home: Array = levels.home if view.city.valid(levels.get("home")) else []
	var moved: bool = home != view.city.given
	var changed := moved or not settings.chosen.has("main")
	for key in MIX:
		if settings.read(key) != mix[key]: changed = true
	view.city.given = home
	settings.chosen = mix
	if changed: save_flight()
	can_count = levels.get("changes") == true
	if moved: view.city.reset()
	check_mix_at = Time.get_ticks_msec() + 2200
	voice.set_level(settings.read("voice") / 100.0)
	return true

func clear_activity() -> void:
	voice.silence()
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
	view.live.take_back()
	view.earth.stops.clear()
	acks.clear()

func drawn() -> void:
	if socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	# Record mixer state only, never samples or message text. Debounce slider changes.
	if check_mix_at > 0 and Time.get_ticks_msec() >= check_mix_at and state != "":
		check_mix_at = 0
		var report := FileAccess.open("user://live-mix.json",FileAccess.WRITE)
		if report:
			report.store_string(JSON.stringify({
				"music":view.music.playing,"engine":view.engine.playing,
				"music_gain":view.music.volume_linear,"engine_gain":view.engine.volume_linear,
				"peak_db":AudioServer.get_bus_peak_volume_left_db(0,0),
				"driver":AudioServer.get_driver_name(),"muted":settings.read("muted")}))
	for id in acks: socket.send_text(id)
	acks.clear()
	if started <= 0: return
	frames += 1
	var duration := Time.get_ticks_msec() - started
	if duration >= 60000:
		var file := FileAccess.open("user://live-fps.json",FileAccess.WRITE)
		if file: file.store_string(JSON.stringify({"frames":frames,"ms":duration,"fps":frames*1000.0/duration}))
		started = -1
