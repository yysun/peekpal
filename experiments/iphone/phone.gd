# Automatic keeps one detailed mirror and listens for stories from a second paired desktop.
extends Node
const Link := preload("res://common/iphone/link.gd")
const STATUS := {"mixed":"Paused · Multiple accounts","unavailable":"Source unavailable","waiting":"Connected · Waiting for activity"}
const QUIET := 30.0 # Seconds without touch, steering or news until it draws fewer frames.
const STAY := 30.0 # Seconds at home.
const AGENT := "user://last-agent.txt" # Only "claude" or "codex".
var remote := preload("res://common/iphone/remote.gd").new()
var wifi_status: Callable
var no_wifi := false
var no_network := false
var hosts := preload("res://common/iphone/hosts.gd").new()
const Second := preload("res://common/iphone/second.gd")
const Speech := preload("res://common/iphone/direct_speech.gd")
var extra := Second.new()
var lines := Speech.new()
var extra_story := false
var trying := "" # Another saved computer, pending its authenticated greeting.
var platform := "Mac"
var selected_prefix := ""
var editing := ""
var picker_error := ""
var cancel_pair := Button.new()
var query := -1
var query_until := 0
var ip := ""
var last_ip := "" # In memory only, after the paired Mac accepts us.
var probe: StreamPeerTCP
var pem := ""
var socket: WebSocketPeer
var retry := 0
var suspended := false
const Listening := preload("res://common/iphone/listening.gd")
var listener: Listening
var music := preload("res://common/iphone/phone_music.gd").new()
const Watch := preload("res://common/iphone/watch.gd")
var watch := Watch.new()
var idle_music := preload("res://common/iphone/idle_music.gd").new()
var audio_output: Callable
var audio_check := 0
var offline := false # The user disconnected. Until Reconnect or the next launch.
var sent := false
var pairing := Label.new()
var confirm := Button.new()
var panel := preload("res://plane/phone_settings.gd").new()
var forget: Button = panel.forget
var reconnect: Button = panel.reconnect
var pair := Button.new() # Until a Mac is paired.
var listen: Button = panel.listen
var alerts: Button = panel.alerts
var gear := Button.new()
var row := HBoxContainer.new()
var flight_controls := preload("res://plane/phone_controls.gd").new()
var tilt := Control.new()
const AMBER := Color(1.0, 0.74, 0.40)
var wing_color := StatusBar.MINT
var portrait := false
var edge := 0.0
# Three pairs rise into the sky. The last plane goes between them, as in the web viewer.
const NARROW := [Vector3(4, 2, 7), Vector3(-4, 2, 7), Vector3(7.7, 5.6, 14),
	Vector3(-7.7, 5.6, 14), Vector3(4.5, 8.2, 19), Vector3(-4.5, 8.2, 19), Vector3(0, 5, 22)]
var header_room := 0.0
var show_button := Button.new()
var go_home := Button.new()
var gauges := Button.new() # The flight instruments.
var warning := ConfirmationDialog.new()
var candidate := ""
var approved := false
var can_request_voice := false
var requested_voice := false
var last_summary := ""
var can_count := false # The Mac answers "changes".
var peek := 0 # Until then the buttons show, after a tap.
var cache := ""
var token := ""
var ping := 0
var deadline := 0
var replay := preload("res://common/replay.gd").new()
var client = null
var settings := preload("res://plane/phone_sound.gd").new("","")
const Activity := preload("res://common/activity.gd")
const ToolLabel := preload("res://common/tool_label.gd")
var view
const StatusBar := preload("res://common/status.gd")
var status_bar: StatusBar
var route: Label
var acks: Array[String] = []
var started := 0
var frames := 0
var quiet_time := 0.0
var state := ""
var project_name := "" # Only for the current authenticated connection.
var voice := preload("res://common/streamed_sound.gd").new()
var check_mix_at := 0

func _ready() -> void:
	Engine.max_fps = 60
	set_process(false)
	add_child(voice)
	add_child(replay)
	replay.set_process_unhandled_key_input(false) # The phone has no local session to replay.
	view = preload("res://plane_view.gd").new()
	view.music = music
	view.add_child(music)
	view.earth.cruise_height = 30.0
	view.chase_pitch = deg_to_rad(-8.0)
	view.can_pop_balloons = true
	view.home_stay = STAY
	view.first = FileAccess.get_file_as_string(AGENT) if FileAccess.file_exists(AGENT) else ""
	view.sky_tapped.connect(func(at):
		if (remote.active or state == "watching") and last_summary != "" and view.live.heads.is_empty():
			view.display_headline(last_summary)
		if remote.active:
			view.live.offer(view.from_star(at))
			remote.changes()
			return
		if state != "watching" or not can_count: return
		view.live.offer(view.from_star(at))
		socket.send_text("changes"))
	view.clouds.lead_entered.connect(vibrate.bind("cloud"))
	add_child(view)
	# A commit or short turn can arrive and finish between two frames.
	view.act.happened.connect(func(event, data):
		quiet_time = 0.0
		if not remote.active: feel(event, data))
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
	# Keep the connection visible even when the track and controls hide.
	route = status_bar.badge
	route.reparent(status_bar, false)
	status_bar.move_child(route, 0)
	route.hide()
	status_bar.live.hide()
	status_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	view.foot.text = "Looking for PeekPal · Click Pair iPhone on the computer"
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	layer.add_child(tilt)
	tilt.hide()
	tilt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tilt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	tilt.draw.connect(draw_wings)
	layer.add_child(pairing)
	pairing.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pairing.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pairing.grow_vertical = Control.GROW_DIRECTION_BOTH
	pairing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pairing.add_theme_font_size_override("font_size",64)
	pairing.add_theme_constant_override("outline_size",14)
	pairing.add_theme_color_override("font_outline_color",Color("#102442"))
	layer.add_child(confirm)
	confirm.hide()
	confirm.custom_minimum_size = Vector2(450,126)
	confirm.add_theme_font_size_override("font_size",48)
	confirm.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	confirm.grow_horizontal = Control.GROW_DIRECTION_BOTH
	confirm.position.y += 160
	confirm.text = "Codes match"
	confirm.pressed.connect(approve)
	layer.add_child(warning)
	warning.theme = panel.theme
	warning.borderless = true
	warning.transparent = true
	warning.transparent_bg = true # Round corners.
	panel.computers.item_selected.connect(func(index): choose(panel.computers.get_item_metadata(index)))
	panel.another.pressed.connect(add_computer)
	panel.picked.connect(pick_nearby)
	panel.cancelled.connect(cancel_add)
	panel.rename_button.pressed.connect(edit_name)
	panel.editor.confirmed.connect(save_name)
	panel.editor.canceled.connect(func(): editing = "")
	layer.add_child(cancel_pair)
	cancel_pair.theme = panel.theme
	cancel_pair.text = "Cancel"
	cancel_pair.custom_minimum_size = Vector2(380,112)
	cancel_pair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	cancel_pair.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cancel_pair.position.y += 320
	cancel_pair.hide()
	cancel_pair.pressed.connect(cancel_add)
	warning.min_size = Vector2i(1000,440)
	warning.dialog_autowrap = true
	warning.get_label().add_theme_font_size_override("font_size",38)
	warning.ok_button_text = "Forget"
	forget.pressed.connect(func():
		if trying != "" and trying != hosts.active: lost()
		warning.dialog_text = "Forget " + hosts.label(hosts.active) + "?\n\nTo pair again, also choose Forget iPhone on that computer."
		warning.popup_centered())
	warning.confirmed.connect(forget_mac)
	layer.add_child(row)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",20)
	row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for button in [gauges,show_button,go_home,pair,gear]:
		row.add_child(button)
		button.custom_minimum_size = Vector2(122,122)
		button.hide()
	gauges.tooltip_text = "Flight instruments"
	gauges.draw.connect(draw_gauges)
	show_button.draw.connect(draw_airshow)
	go_home.draw.connect(draw_home)
	pair.tooltip_text = "Connect"
	pair.draw.connect(draw_links)
	for button in [listen, alerts]:
		button.toggled.connect(func(_on): save_sound())
	gear.draw.connect(draw_gear)
	gear.pressed.connect(open_settings)
	pair.pressed.connect(start_connect)
	gauges.pressed.connect(func():
		view.instruments.tap()
		show_buttons())
	show_button.pressed.connect(func():
		view.toggle_airshow()
		show_buttons())
	go_home.pressed.connect(func():
		view.fly_home()
		show_buttons())
	view.on_sky = tap_sky
	reconnect.pressed.connect(start_connect)
	panel.relay_only.toggled.connect(change_route)
	if Engine.has_meta("peekpal_wifi"): wifi_status = Engine.get_meta("peekpal_wifi")
	if Engine.has_meta("peekpal_listen"): audio_output = Engine.get_meta("peekpal_listen")
	check_audio()
	panel.settings = settings
	set_voice_level()
	panel.changed.connect(set_voice_level)
	panel.closed.connect(save_sound)
	layer.add_child(panel)
	add_child(remote)
	remote.attach(self)
	get_viewport().size_changed.connect(arrange)
	DisplayServer.orientation_changed.connect(func(_orientation): arrange())
	arrange()
	if OS.get_name() == "iOS":
		cache = OS.get_user_data_dir().path_join("../Library/Application Support/peekpal-pair.json").simplify_path()
		restore_sound()
		restore()
	RenderingServer.frame_post_draw.connect(drawn)
	if DisplayServer.get_name() != "headless":
		# Compile the 3D text shader during startup, before a restored headline arrives.
		view.display_headline("PeekPal")
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		view.display_headline("")
	set_process(true)

# A half turn can swap the landscape edges without changing the viewport size.
func arrange() -> void:
	flight_controls.cancel()
	flight_controls.cancel_tap(view)
	if Engine.has_meta("peekpal_gravity_frame"):
		flight_controls.gravity_frame = Engine.get_meta("peekpal_gravity_frame").call()
	var screen := get_viewport().get_visible_rect().size
	portrait = screen.y > screen.x
	var safe := Rect2(Vector2.ZERO, screen)
	if OS.get_name() == "iOS":
		var pixels := Vector2(DisplayServer.screen_get_size())
		var area := Rect2(DisplayServer.get_display_safe_area())
		safe = Rect2(area.position * screen / pixels, area.size * screen / pixels)
	edge = maxf(44.0 if portrait else 160.0, maxf(safe.position.x, screen.x - safe.end.x) + 24.0)
	view.spread = screen.aspect() / 1.45 if portrait else 1.0
	var places: Array = NARROW if portrait else view.PLACES
	for plane in view.planes:
		var slot: int = view.places.find(plane.place)
		if slot >= 0: plane.place = places[slot]
	view.places = places
	var bottom := screen.y - safe.end.y + 24.0
	view.top_shade.offset_bottom = safe.position.y + 210.0
	view.bottom_shade.offset_top = -bottom - (230.0 if portrait else 150.0)
	panel.arrange(portrait)
	if warning.visible: warning.move_to_center()
	# Keep tilt beside the project in portrait and between the columns in landscape.
	var width := minf(Activity.RIGHT - Activity.LEFT, screen.x - 2 * edge)
	view.act.meter.size.x = width
	view.act.meter.visible = not portrait # Too narrow for tokens and cost beside the activity.
	view.act.position.y = safe.position.y
	header_room = width - 132 if portrait else width / 2 - 72
	update_project()
	tilt.position = Vector2((screen.x + width) / 2 - 54 if portrait else screen.x / 2, safe.position.y + 54)
	status_bar.offset_left = edge
	status_bar.offset_bottom = -bottom
	status_bar.offset_top = -bottom - (112 if portrait else 80)
	var inset := bottom + (136 if portrait else 0)
	row.offset_right = -edge
	row.offset_left = -edge
	row.offset_bottom = -inset
	row.offset_top = -inset
	var instruments = view.instruments
	var margin := inset + (148 if portrait else 112)
	# Shorter phones have less room between the lead's tail and the buttons.
	var zoom := clampf((screen.y * 0.34 - margin) / instruments.BOX.y, 1.2, 1.6) if portrait else 1.6
	instruments.scale = Vector2.ONE * zoom
	instruments.margin = Vector2((screen.x - instruments.BOX.x * zoom) / 2 if portrait else edge, margin)

func restore() -> void:
	hosts.restore(cache)
	if hosts.active != "":
		load_computer(hosts.active)
		view.foot.text = "Reconnecting to " + hosts.label(hosts.active) + "…"

func pair_path() -> String:
	return hosts.saved[hosts.active].path if hosts.active in hosts.saved else cache

func refresh_computers() -> void:
	var menu: OptionButton = panel.computers
	menu.clear()
	menu.add_item("Automatic")
	menu.set_item_metadata(0,"")
	for id in hosts.saved:
		menu.add_item(hosts.label(id))
		menu.set_item_metadata(menu.item_count-1,id)
		if hosts.manual == id: menu.select(menu.item_count-1)
	menu.visible = not hosts.saved.is_empty()
	panel.rename_button.visible = hosts.active in hosts.saved
	panel.another.visible = menu.visible
	panel.another.text = "Cancel pairing" if token == "" else "Pair another"

func edit_name() -> void:
	editing = hosts.active
	if editing not in hosts.saved: return
	panel.editor.title = "Rename " + hosts.identity(editing)
	panel.name_hint.text = hosts.identity(editing) + " · Clear to use the original name."
	panel.nickname.text = hosts.saved[editing].get("nickname","")
	panel.editor.popup_centered()
	panel.nickname.grab_focus()
	panel.nickname.select_all()

func save_name() -> void:
	if hosts.rename(editing,panel.nickname.text):
		refresh_computers()
		panel.note = ""
	else: panel.note = "Could not save nickname. Check storage."
	editing = ""

func load_computer(id: String) -> void:
	remote.stop()
	remote.saved_site = ""
	remote.origin = ""
	remote.read_key = ""
	alert = ""
	if view.homing: view.fly_home()
	view.city.given = []
	view.city.reset()
	last_ip = ""
	hosts.active = id
	panel.relay_only.set_pressed_no_signal(hosts.saved.get(id, {}).get("relay_only", false))
	panel.relay_only.text = "On" if panel.relay_only.button_pressed else "Off"
	token = ""
	pem = ""
	if id != "":
		var host: Dictionary = hosts.saved[id]
		token = host.key
		pem = host.pem
		restore_flight()
		remote.restore()
	refresh_computers()

func switch_to(id: String) -> void:
	stop_second()
	end_listening()
	hosts.stop()
	cancel_lookup()
	reset_music()
	lost()
	hosts.failed.clear()
	load_computer(id)
	offline = false
	retry = 0
	panel.note = ""

func choose(id: String) -> void:
	before_add = ""
	hosts.manual = id
	switch_to(hosts.preferred())
	if not hosts.preference(cache): panel.note = "Could not save computer choice."

var before_add := ""
var was_offline := false

func skip_direct() -> bool:
	return no_wifi or panel.relay_only.button_pressed

func change_route(forced: bool) -> void:
	if hosts.active not in hosts.saved: return
	hosts.saved[hosts.active].relay_only = forced
	panel.note = "" if hosts.preference(cache) else "Could not save connection preference."
	if forced:
		stop_second()
		hosts.stop()
		cancel_lookup()
		if socket != null or probe != null or state != "": lost()
	else:
		# Keep a working stream until the direct greeting is authenticated.
		hosts.failed.clear()
		retry = 0

func start_connect() -> void:
	if token != "" and not offline:
		go_offline()
		return
	retry_now()
	if token == "" and hosts.browser.is_valid():
		picker_error = ""
		panel.browse()

func pick_nearby(prefix: String, address: String) -> void:
	if not panel.nearby.visible or token != "" or suspended or offline or no_wifi or selected_prefix != "": return
	var now := Time.get_ticks_msec()
	var found := hosts.choices(now)
	if not found.has(prefix) or found[prefix].ip != address:
		picker_error = "Computer unavailable. Choose again."
		return
	selected_prefix = prefix
	platform = found[prefix].platform
	picker_error = ""
	panel.show_choices({},"Connecting to " + found[prefix].label + "…")
	begin_probe(address,now)

func begin_probe(address: String, now: int) -> void:
	ip = address
	probe = StreamPeerTCP.new()
	deadline = now + 4000
	if probe.connect_to_host(ip,Link.CERT_PORT) != OK: lost()

func add_computer() -> void:
	if token == "":
		cancel_add()
		return
	before_add = hosts.active
	was_offline = offline
	switch_to("")
	panel.close()
	start_connect()

func cancel_add() -> void:
	if panel.nearby.visible: panel.close()
	if before_add in hosts.saved:
		switch_to(before_add)
		offline = was_offline
	else: go_offline()
	before_add = ""

# Only the home city follows the pairing. Ignore old Mac levels in this cache.

func restore_flight() -> void:
	if pair_path() == "" or not FileAccess.file_exists(pair_path() + ".flight"): return
	var file := FileAccess.open(pair_path() + ".flight", FileAccess.READ)
	if file == null or file.get_length() > 2048: return
	var saved = JSON.parse_string(file.get_as_text())
	if not saved is Dictionary or saved.get("pair") != token.sha256_text(): return
	if saved.get("home") != [] and not view.city.valid(saved.get("home")): return
	view.city.given = saved.home
	view.city.reset()

func save_flight() -> void:
	if pair_path() == "" or token == "" or not FileAccess.file_exists(pair_path()): return
	var saved := {"pair":token.sha256_text(), "home":view.city.given}
	var file := FileAccess.open(pair_path() + ".flight", FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(saved))

# The levels set on this phone. Unlike the above, they need no Mac.
func restore_sound() -> void:
	if not FileAccess.file_exists(cache + ".sound"): return
	var file := FileAccess.open(cache + ".sound", FileAccess.READ)
	if file == null or file.get_length() > 2048: return
	var saved = JSON.parse_string(file.get_as_text())
	if saved is Dictionary:
		for part in settings.LEVELS: if saved.has(part): settings.keep(part, saved[part])
		listen.set_pressed_no_signal(saved.get("background", true) == true)
		alerts.set_pressed_no_signal(saved.get("watch", true) == true)
	set_voice_level()

func save_sound() -> void:
	if cache == "": return
	var saved: Dictionary = settings.own.duplicate()
	if not listen.button_pressed: saved.background = false
	if not alerts.button_pressed: saved.watch = false
	if not write_sound(saved):
		if not panel.visible and not suspended: open_settings()
		panel.note = "Sound settings not saved. Check storage."

# Replace the complete file so an interrupted volume change cannot lose an opt-out.
func write_sound(saved: Dictionary) -> bool:
	var path := cache + ".sound"
	if saved.is_empty(): return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path) == OK
	if DirAccess.make_dir_recursive_absolute(cache.get_base_dir()) != OK: return false
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if not file: return false
	var ok := file.store_string(JSON.stringify(saved))
	file.close()
	return ok and DirAccess.rename_absolute(path + ".new", path) == OK

func check_audio() -> void:
	if audio_output.is_valid():
		settings.other_audio = audio_output.call("other.audio") == "yes"
		audio_check = Time.get_ticks_msec() + 250

func eligible() -> bool:
	return audio_output.is_valid() and (settings.gain("music") > 0 or settings.gain("voice") > 0) and (remote.active or extra.state != "" or (can_request_voice and socket != null and state != ""))

func end_listening(resuming := false) -> void:
	if listener:
		listener.stop(resuming)
	if resuming: music.resume_from(listener.track_offset if listener else -1)
	listener = null

func set_voice_level() -> void:
	var muted := voice.level == 0.0
	voice.set_level(settings.gain("voice"))
	if muted != (voice.level == 0.0): remote.voice_changed()
	if voice.level == 0.0:
		lines = Speech.new()
		if voice.opened: voice.silence()
	check_mix_at = Time.get_ticks_msec() + 2200

func open_settings() -> void:
	flight_controls.cancel()
	flight_controls.cancel_tap(view)
	peek = 0
	listen.get_parent().visible = audio_output.is_valid()
	alerts.get_parent().visible = Engine.has_meta("peekpal_watch")
	refresh_computers()
	panel.open()

func show_buttons() -> void: peek = Time.get_ticks_msec() + 5000

# A tap on the empty sky shows the buttons. When they or the instruments show, it hides them all.
var before := [0, false] # What the last tap changed, as a double tap changes nothing.
func tap_sky(undo: bool) -> void:
	if undo:
		peek = before[0]
		view.instruments.on = before[1]
		return
	before = [peek, view.instruments.on]
	if Time.get_ticks_msec() < peek or view.instruments.on:
		peek = 0
		view.instruments.on = false
	else: show_buttons()

# Vibrations for what the Mac sends, the least important first. Those that come together make one.
const ALERTS := ["message", "done", "question", "stopped"]
const ALERT_WAIT := 150 # Long enough for a headline and the end of its turn to meet.
const ALERT_GAP := 800
const CATCH_UP := 1500 # The Mac first repeats what already runs. None of that is news.
var alert := ""
var alert_at := 0
var alerted := -ALERT_GAP
var caught_up := 0

func vibrate(kind: String) -> void:
	if not suspended and Engine.has_meta("peekpal_vibrate"): Engine.get_meta("peekpal_vibrate").call(kind)

func feel(event: String, data: Dictionary) -> void:
	if event == "question.asked": nudge("question")
	elif event == "turn.finished":
		if data.outcome == "stopped": nudge("stopped")
		# With a question left open it is not done, and the question was already felt.
		elif data.outcome == "completed" and not view.act.questions.has(data.turn): nudge("done")

func nudge(kind: String) -> void:
	var now := Time.get_ticks_msec()
	if now < caught_up: return
	if alert == "": alert_at = maxi(now + ALERT_WAIT, alerted + ALERT_GAP)
	if ALERTS.find(kind) > ALERTS.find(alert): alert = kind

func catch_up() -> void:
	alert = ""
	caught_up = Time.get_ticks_msec() + CATCH_UP

# Amber until tilt has a neutral angle, then mint. They fade once it is set, unless tilt already steers.
func show_tilt() -> void:
	var c = flight_controls
	var steering: bool = c.stick != Vector2.ZERO
	tilt.visible = c.fingers.is_empty() and (steering or c.settling or c.ready > 0.0)
	if not tilt.visible: return
	tilt.rotation = c.stick.x * c.TILT_FULL
	tilt.modulate.a = 1.0 if steering or c.settling else c.ready / c.READY
	var color: Color = AMBER if c.settling else StatusBar.MINT
	if color != wing_color:
		wing_color = color
		tilt.queue_redraw()

# Seen from behind. Outline the wings so they also read against a cloud.
func draw_wings() -> void:
	var wings := PackedVector2Array([Vector2(-47,-7), Vector2(-42,0), Vector2(42,0), Vector2(47,-7)])
	for ink in [StatusBar.INK, wing_color]:
		var width := 11.0 if ink == StatusBar.INK else 6.0
		tilt.draw_polyline(wings, ink, width, true)
		tilt.draw_line(Vector2.ZERO, Vector2(0,-17), ink, width, true)
		tilt.draw_circle(Vector2.ZERO, width + 1.0, ink, true, -1, true)

# Drawn, as not every system font has a gear.
func draw_gear() -> void:
	var c := gear.size / 2.0
	for i in 8:
		var out := Vector2.from_angle(TAU * i / 8.0)
		gear.draw_line(c + out * 20.0, c + out * 31.0, Color.WHITE, 11.0, true)
	gear.draw_arc(c, 17.0, 0, TAU, 40, Color.WHITE, 10.0, true)

# An artificial horizon, green while the instruments show.
func draw_gauges() -> void:
	var c := gauges.size / 2.0
	var ink: Color = view.instruments.GREEN if view.instruments.on else Color.WHITE
	gauges.draw_arc(c, 31.0, 0, TAU, 48, ink, 6.0, true)
	for side in [-1.0, 1.0]: gauges.draw_line(c + Vector2(side * 21.0, 0), c + Vector2(side * 9.0, 0), ink, 6.0, true)
	gauges.draw_circle(c, 4.5, ink, true, -1, true)
	for y in [-13.0, 13.0]: gauges.draw_line(c + Vector2(-8, y), c + Vector2(8, y), ink, 4.0, true)

# Three planes in formation become a stop button while the show runs.
func draw_airshow() -> void:
	var c := show_button.size / 2.0
	if view.airshow:
		show_button.draw_rect(Rect2(c - Vector2(22, 22), Vector2(44, 44)), Activity.YOU)
		return
	for side in [-1, 0, 1]:
		var nose := c + Vector2(side * 24, -34 if side == 0 else -9)
		var jet := PackedVector2Array([nose, nose + Vector2(12, 26), nose + Vector2(0, 20), nose + Vector2(-12, 26)])
		show_button.draw_colored_polygon(jet, Color.WHITE)
		show_button.draw_line(nose + Vector2(0, 24), nose + Vector2(0, 39), Color.WHITE, 4.0, true)

# A house to fly home, and a plane to fly freely again. Faint until the Mac gives a city.
func draw_home() -> void:
	var c := go_home.size / 2.0
	var ink := Color(1, 1, 1, 0.35 if go_home.disabled else 1.0)
	var shape: PackedVector2Array
	if view.homing:
		shape = [Vector2(0, -33), Vector2(5, -24), Vector2(5, -10), Vector2(33, 8), Vector2(33, 15), Vector2(5, 7), Vector2(4, 22), Vector2(13, 29), Vector2(13, 34), Vector2(0, 30)]
		for i in range(8, 0, -1): shape.append(shape[i] * Vector2(-1, 1))
		shape = Transform2D(PI / 4.0, c) * shape
	else:
		shape = Transform2D(0.0, c) * PackedVector2Array([Vector2(0, -31), Vector2(34, 0), Vector2(24, 0), Vector2(24, 28), Vector2(8, 28), Vector2(8, 9), Vector2(-8, 9), Vector2(-8, 28), Vector2(-24, 28), Vector2(-24, 0), Vector2(-34, 0)])
	go_home.draw_colored_polygon(shape, ink)
	shape.append(shape[0])
	go_home.draw_polyline(shape, ink, 2.0, true)

# Two links of a chain, for Connect.
func draw_links() -> void:
	pair.draw_set_transform(pair.size / 2.0, -PI / 4.0)
	for side in [-1.0, 1.0]:
		var link := PackedVector2Array()
		for i in 33: # Half a circle at each end.
			var turn := PI * (i % 32) / 15.5 - PI / 2.0
			link.append(Vector2(side * 15.0 + (9.0 if i % 32 < 16 else -9.0), 0) + Vector2.from_angle(turn) * 11.0)
		pair.draw_polyline(link, Color.WHITE, 7.0, true)

func save_pair() -> bool:
	var ok := hosts.remember(cache,pem,token,platform)
	refresh_computers()
	return ok

func approve() -> void:
	if candidate == "" or socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return
	approved = true
	confirm.hide()
	pairing.text = "Connecting…"
	socket.send_text("confirmed")

func reset_music() -> void:
	idle_music = preload("res://common/iphone/idle_music.gd").new()
	settings.music_scale = 1.0

func go_offline() -> void:
	stop_second()
	hosts.stop()
	cancel_lookup()
	reset_music()
	remote.stop()
	lost()
	offline = true

func retry_now() -> void:
	if candidate != "": return
	hosts.stop()
	offline = false
	cancel_lookup()
	last_ip = ""
	lost()
	hosts.failed.clear()
	retry = 0
	view.foot.text = "Searching Wi-Fi… Open Pair iPhone on the computer." if token == "" else "Reconnecting… Check desktop sharing."

func forget_mac() -> void:
	var id := hosts.active
	if id == "" or token == "": return
	if not remote.forget_key():
		panel.note = "Unlock the phone and retry."
		return
	var path := pair_path()
	if path != "":
		for suffix in [".relay", ".relay.new", ".flight", ".new", ""]:
			if FileAccess.file_exists(path + suffix) and DirAccess.remove_absolute(path + suffix) != OK:
				panel.note = "Cannot forget computer. Check storage."
				return
	hosts.saved.erase(id)
	hosts.manual = ""
	if hosts.last == id: hosts.last = ""
	var paused := offline
	if hosts.saved.is_empty():
		settings.own.clear()
		save_sound()
		set_voice_level()
	switch_to(hosts.preferred())
	offline = paused
	if not hosts.preference(cache): panel.note = "Could not save computer choice."

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and not suspended:
		hosts.stop()
		suspended = true
		alert = ""
		flight_controls.cancel()
		if is_node_ready():
			save_sound()
			check_audio()
			if listen.button_pressed and eligible():
				var session := Listening.new()
				var current := ""
				if (remote.active or state == "watching") and not view.live.heads.is_empty():
					current = view.live.heads[-1].name
				if remote.quiet: current = remote.message
				if session.arm(audio_output, current, music if settings.level("music") > 0 else null): listener = session
			if listener:
				voice.finish()
				if remote.active:
					listener.watch = remote.watch
					remote.watch = Watch.new()
				else:
					listener.watch = watch
					watch = Watch.new()
				listener.watch.background = true
				listener.start(self)
				if not remote.active: socket = null
			stop_second()
			lines = Speech.new()
			music.suspend(listener != null and not listener.voice_only and listener.thread.is_started())
			remote.stop()
			lost()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		end_listening(true)
		check_audio()
		settings.music_scale = idle_music.factor(Time.get_ticks_msec())
		suspended = false
		quiet_time = 0.0
		if is_node_ready(): arrange()
		retry = 0

func _exit_tree() -> void:
	stop_second()
	hosts.stop()
	cancel_lookup()
	end_listening()
	watch.end()
	remote.watch.end()

func cancel_lookup() -> void:
	if query >= 0: IP.erase_resolve_item(query)
	query = -1

func lost() -> void:
	var now := Time.get_ticks_msec()
	retry = now + 1500
	if selected_prefix != "":
		selected_prefix = ""
		picker_error = "Could not connect. Choose a computer to retry."
	if state == "" and ip != "" and (socket != null or probe != null):
		# Give other saved computers a turn. A lone verified address can retry
		# as soon as the normal reconnect interval expires.
		var retry_at := retry if hosts.saved.size() == 1 and ip == last_ip else now + 9000
		hosts.failed[(trying if trying != "" else hosts.active) + ip] = retry_at
	trying = ""
	watch.end()
	watch.reset()
	can_count = false
	can_request_voice = false
	requested_voice = false
	if state != "": clear_activity()
	if extra.state == "": stop_second()
	# A failed socket must not restart a pending lookup for a changed address.
	if suspended or token == "": cancel_lookup()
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
	project_name = ""
	view.act.project_header("", header_room)
	if not remote.active: status_bar.live.hide()
	pairing.text = ""
	if token.is_empty():
		pem = ""
		ip = ""
		view.foot.text = "Looking for PeekPal · Click Pair iPhone on the computer"
	else:
		view.foot.text = ""
	print("Disconnected")

func connect_pinned(now: int) -> void:
	deadline = now + 6000
	socket = Link.pinned(ip, pem if trying == "" else hosts.saved[trying].pem, Link.LOCAL_PATH)
	if not socket: lost()

func update_wifi() -> void:
	var path: String = wifi_status.call() if wifi_status.is_valid() else "unknown"
	no_network = path == "no_network"
	var absent := no_network or path == "absent"
	if absent == no_wifi: return
	no_wifi = absent
	hosts.stop()
	cancel_lookup()
	if absent:
		stop_second()
		if panel.nearby.visible: panel.show_choices({},"Join Wi-Fi to find computers.")
		if socket != null or probe != null or state != "": lost()
		last_ip = ""
	else:
		hosts.failed.clear()
		retry = 0
		if not offline and view.foot.text in ["Waiting for Wi-Fi", Watch.NETWORK_HINT]: view.foot.text = "Searching Wi-Fi…"

# Native Bonjour does not share the DNS queue with Relay. Keep looking while
# Relay connects or waits. Only a verified greeting can replace its feed.
func local_pending(now: int) -> bool:
	if skip_direct() or not hosts.browser.is_valid(): return false
	return socket != null or not hosts.target(now,warning.visible).is_empty()

func discover(now: int) -> void:
	if probe == null:
		if not hosts.browser.is_valid() and remote.stream != null and not remote.active: return
		if hosts.browser.is_valid() and token == "":
			if panel.nearby.visible:
				var found := hosts.choices(now)
				var prompt := "Open Pair iPhone on the computer." if found.is_empty() else "Choose the ID shown in the pairing window."
				panel.show_choices(found,picker_error if picker_error != "" else prompt)
				retry = now + 250
			return
		var hint := hosts.target(now,warning.visible or extra.state != "")
		if not hint.is_empty():
			cancel_lookup()
			ip = hint.ip
			trying = hint.get("id","")
			platform = hint.get("platform","Mac")
		elif hosts.browser.is_valid():
			if last_ip == "" or hosts.failed.get(hosts.active + last_ip,0) > now:
				retry = now + 250
				return
			ip = last_ip
		else:
			if query < 0:
				IP.clear_cache(Link.NAME)
				query = IP.resolve_hostname_queue_item(Link.NAME,IP.TYPE_IPV4)
				query_until = now + 7000
			var result := IP.get_resolve_item_status(query) if query >= 0 else IP.RESOLVER_STATUS_ERROR
			# Keep trying the authenticated address while looking for a new one.
			if result == IP.RESOLVER_STATUS_WAITING and now < query_until:
				if last_ip == "" or hosts.failed.get(hosts.active + last_ip,0) > now: return
				ip = last_ip
			else:
				ip = IP.get_resolve_item_address(query) if result == IP.RESOLVER_STATUS_DONE else last_ip
				cancel_lookup()
				platform = "Mac"
				if hosts.failed.get(hosts.active + ip,0) > now:
					retry = now + 500
					return
		if not Link.local_ip(ip):
			lost()
			return
		if not token.is_empty():
			connect_pinned(now)
			return
		begin_probe(ip,now)
		return
	probe.poll()
	var count := probe.get_available_bytes()
	if count > 0 and count + pem.length() <= 2048:
		pem += probe.get_string(count)
		if pem.ends_with("-----END CERTIFICATE-----\n"):
			var id := pem.sha256_text()
			if hosts.saved.has(id) or (selected_prefix not in ["","legacy"] and selected_prefix != id.left(16)):
				lost()
				return
			probe = null
			connect_pinned(now)
			return
	if probe.get_status() not in [StreamPeerTCP.STATUS_CONNECTING,StreamPeerTCP.STATUS_CONNECTED]: lost()

# Plane also calls this after a home-flight toggle. Connection state owns the phone footer.
func footer() -> void:
	pass

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch or e is InputEventScreenDrag: quiet_time = 0.0
	if panel.visible: return
	if e is InputEventScreenDrag: flight_controls.drag(e, view)
	elif e is InputEventScreenTouch and not e.pressed:
		flight_controls.release(e, view)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed and candidate == "":
		flight_controls.press(e, view)

func play_direct(kind: String, bytes: PackedByteArray) -> bool:
	match kind:
		"pcm":
			if voice.sound.size() + bytes.size() > Link.MAX_VOICE: return false
			if voice.opened: voice.sound.append_array(bytes)
		"voice.stop": voice.silence()
		"voice.end": voice.complete = true
		_: voice.begin(int(kind.substr(12)))
	return true

func shared_sound(kind: String, bytes: PackedByteArray, source: int) -> bool:
	return lines.receive(source,kind,bytes,play_direct)

func second_speech(kind: String, bytes: PackedByteArray) -> bool:
	return lines.receive(Speech.SECOND, kind, bytes, play_direct)

func second_story(story: Dictionary) -> bool:
	var text = story.get("text","")
	if not text is String or text.length() > 8192: return false
	if text == "":
		if extra_story:
			view.display_headline("")
			watch.story("")
			extra_story = false
		return true
	var points = story.get("points",[])
	if not points is Array or points.size() > 4: return false
	for point in points:
		if not point is Dictionary or not point.get("name") is String: return false
	view.speaker = ""
	last_summary = ""
	extra_story = true
	view.display_headline(text,points,story.get("original",""),story.get("kind",""),extra.label)
	watch.story(extra.label + " · " + text)
	if extra.confirmed: nudge("message")
	return true

func stop_second() -> void:
	if extra.id == "": return
	extra.close()
	second_speech("voice.stop", PackedByteArray())
	second_story({})
	extra = Second.new()

func check_second(now: int) -> void:
	if hosts.manual != "" or skip_direct() or offline or not hosts.browser.is_valid(): return
	if state == "" and extra.state == "": return
	if extra.socket == null and now >= extra.retry and hosts.saved.size() > 1:
		hosts.poll(now)
		extra.retry = now + 1000
		for id in hosts.saved:
			if id == hosts.active or hosts.saved[id].get("relay_only",false): continue
			if extra.id == "": extra.id = id
			var hint: Dictionary = hosts.nearby.get(id.left(16),{})
			if hint.is_empty() or hint.ip == last_ip or hosts.failed.get(id + hint.ip,0) > now: continue
			extra.id = id
			extra.label = hosts.identity(id)
			extra.ip = hint.ip
			extra.pem = hosts.saved[id].pem
			extra.token = hosts.saved[id].key
			extra.connect_saved(now)
			hosts.stop()
			break
	if extra.socket and not extra.step(now,voice.level > 0,second_story,second_speech):
		hosts.failed[extra.id + extra.ip] = now + 3000
		stop_second()

func wifi_line(id: String, status: String) -> String:
	var words := "Wi-Fi connected"
	match status:
		"": words = "Searching…"
		"mixed": words = "Multiple accounts"
		"unavailable": words = "Source unavailable"
	return hosts.identity(id) + " · " + words

func link_text() -> String:
	if no_network and not offline and state == "" and not remote.active: return Watch.NETWORK_LINE
	if remote.active: return remote.connection_text()
	if remote.message != "": return remote.message
	if extra.id in hosts.saved and (state != "" or extra.state != ""):
		return wifi_line(hosts.active,state) + "\n" + wifi_line(extra.id,extra.state)
	var computer := "Mac"
	if hosts.active in hosts.saved: computer = hosts.saved[hosts.active].platform
	if state != "":
		var source: String = hosts.identity(hosts.active) if hosts.active in hosts.saved else computer
		return "Wi-Fi · Direct to " + source + ("" if state == "watching" else "\n" + STATUS[state])
	if offline: return "Disconnected"
	if panel.relay_only.button_pressed:
		if remote.read_key == "": return "Turn off Relay only to refresh access over Wi-Fi."
		return "Connecting to Relay…"
	if no_wifi: return "Waiting for Wi-Fi"
	return "Not paired yet" if token == "" else "Looking for your " + computer + "…"

# The phone picks its own tracks, so the Mac cannot tell which one plays here.
func show_status(live: bool) -> void:
	var flight: String = view.flight_note(live)
	if view.home_warning > 0.0: flight = "cannot find your city"
	elif go_home.visible and go_home.disabled: flight = "Pick a home city on the computer"
	var message: String = STATUS.get(state, "")
	view.foot.text = message + ("  ·  " if message != "" and flight != "" else "") + flight

func _process(dt: float) -> void:
	if suspended: return
	flight_controls.step(self, dt)
	if flight_controls.felt: vibrate("flight")
	view.clouds.enabled = not suspended and not panel.visible and candidate == ""
	# Plane already tracks quiet flight, including tilt, new headlines and work.
	# A pinch or a settings tap should wake rendering without resetting the camera.
	quiet_time += dt
	var resting: bool = view.idle >= QUIET and quiet_time >= QUIET and not view.airshow
	var fps := 30 if resting else 60
	if Engine.max_fps != fps: Engine.max_fps = fps
	show_tilt()
	voice.play_on()
	if lines.owner and not voice.opened: lines.advance(play_direct)
	var now := Time.get_ticks_msec()
	if now >= audio_check: check_audio()
	if alert != "" and now >= alert_at:
		vibrate(alert)
		alert = ""
		alerted = now
	update_wifi()
	check_second(now)
	if extra.state == "": remote.tick(now)
	if remote.active or extra.state != "" or offline or token == "": music.awaiting_activity = false
	settings.music_scale = idle_music.factor(now)
	music.set_primary(listen.button_pressed and settings.gain("music") > 0 and (eligible() or music.awaiting_activity))
	var live: bool = state == "watching" or extra.state == "watching" or remote.active
	status_bar.live.visible = live
	route.visible = live or (token != "" and candidate == "")
	if remote.active: route.text = "Relay · 2" if remote.stream and remote.stream.both_live() else "Relay"
	elif state != "" and extra.state != "": route.text = "Wi-Fi · 2"
	elif state != "" or extra.state != "": route.text = "Wi-Fi"
	elif offline: route.text = "Disconnected"
	elif no_network: route.text = Watch.NO_NETWORK
	else: route.text = "Reconnecting…"
	route.get_theme_stylebox("normal").bg_color = StatusBar.MINT if remote.active or state != "" or extra.state != "" else StatusBar.QUIET
	var card = remote.watch if remote.active else watch
	# Start ActivityKit in the foreground, once for each eligible connection.
	if alerts.button_pressed and listen.button_pressed and eligible() and Engine.has_meta("peekpal_watch"):
		if not card.output.is_valid(): card.start(Engine.get_meta("peekpal_watch"))
		elif now >= card.refresh: card.publish()
	elif card.output.is_valid(): card.end()
	if panel.nearby.visible and no_wifi: panel.show_choices({},"Join Wi-Fi to find computers.")
	if panel.visible and not panel.nearby.visible:
		panel.relay_only.get_parent().visible = token != "" and (remote.read_key != "" or panel.relay_only.button_pressed)
		if hosts.active in hosts.saved and not panel.computers.get_popup().visible:
			var prefix := "Auto · " if hosts.manual == "" else ""
			if remote.active: prefix = "Access · " + prefix
			panel.computers.text = prefix + hosts.label(hosts.active)
		panel.show_link(link_text(), token != "", token != "" and not offline)
	cancel_pair.visible = not panel.nearby.visible and not approved and (candidate != "" or before_add != "")
	pair.visible = candidate == "" and token == ""
	gear.visible = candidate == "" and (not live or now < peek)
	go_home.visible = candidate == "" and now < peek
	go_home.disabled = view.city.given.is_empty() and not view.homing
	gauges.visible = candidate == "" and now < peek
	show_button.visible = gauges.visible
	if gauges.visible:
		gauges.queue_redraw()
		show_button.tooltip_text = "Stop airshow" if view.airshow else "Start airshow"
		show_button.queue_redraw()
		go_home.queue_redraw()
	# Reserve the controls and instruments before placing map labels.
	view.cities.reserved.clear()
	if view.instruments.on:
		view.cities.reserved.append(Rect2(view.instruments.position, view.instruments.BOX * view.instruments.scale))
	if row.size.x > 0: view.cities.reserved.append(row.get_global_rect())
	view.cities.reserved.append(status_bar.get_global_rect())
	var used := row.get_combined_minimum_size().x
	status_bar.offset_right = -edge - (used + 40 if used > 0 and not portrait else 0.0)
	go_home.tooltip_text = "Fly freely" if view.homing else "Fly home"
	if live or state != "": show_status(live)
	elif no_network and not offline and not view.homing:
		view.foot.text = Watch.NETWORK_HINT if route.visible else "Waiting for Wi-Fi"
	elif go_home.visible and go_home.disabled and token != "":
		view.foot.text = "Pick a home city on the computer, then connect"
	elif remote.message != "" and not view.homing:
		view.foot.text = "" if remote.message == "Reconnecting to relay" else remote.message
	elif offline:
		view.foot.text = view.flight_note() if view.homing else "Tap the gear to reconnect"
	elif no_wifi and not view.homing:
		view.foot.text = "Waiting for Wi-Fi"
	elif candidate == "" and token != "":
		view.foot.text = view.flight_note() if view.homing else ""
	if suspended or offline or skip_direct() or now < retry: return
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
		var secret: String = hosts.saved[trying].key if trying != "" else token
		socket.send_text("pair3" if secret == "" else secret)
		sent = true
		ping = now + 2000
	# Older Macs close the connection on unknown commands. Wait for their capability flag.
	if can_request_voice and requested_voice != (voice.level > 0.0):
		requested_voice = voice.level > 0.0
		if socket.send_text("voice.on" if requested_voice else "voice.off") != OK:
			lost()
			return
	if state != "" and now >= ping:
		socket.send_text("ping")
		ping = now + 2000
	while socket.get_available_packet_count():
		var bytes := socket.get_packet()
		if not socket.was_string_packet():
			if state == "" or not lines.receive(Speech.MAIN, "pcm", bytes, play_direct):
				lost()
				return
			deadline = now + 8000
			continue
		var packet := bytes.get_string_from_utf8()
		deadline = now + 8000
		if candidate != "":
			if not approved or packet != "accepted":
				lost()
				return
			before_add = ""
			selected_prefix = ""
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
			pairing.text = "Check the desktop code\n%s   %s   %s" % [code.left(4),code.substr(4,4),code.right(4)]
			view.foot.text = "Tap Codes match only if the viewer shows this same code."
			panel.close()
			confirm.show()
			deadline = now + 120000
			continue
		if packet == "pong":
			watch.confirmed = true
			music.awaiting_activity = false
			idle_music.confirm_mirror(now)
			continue
		if state != "" and packet.begins_with("relay "):
			if not remote.configure(JSON.parse_string(packet.substr(6))):
				panel.note = "Could not save relay. Reconnect to retry."
			continue
		if state != "" and packet.begins_with("changes "):
			if not tell_changes(JSON.parse_string(packet.substr(8))):
				lost()
				return
			continue
		if state != "" and packet.begins_with("home "):
			apply_home(JSON.parse_string(packet.substr(5)))
			continue
		if state != "" and packet.begins_with("audio "):
			# Older Macs bundled the city and Git support with their audio settings.
			var legacy = JSON.parse_string(packet.substr(6))
			if legacy is Dictionary:
				apply_home(legacy.get("home"))
				can_count = legacy.get("changes") == true
			continue
		if state != "" and packet.begins_with("voice."):
			if packet != "voice.stop" and (state != "watching" or voice.level <= 0): continue
			if not lines.receive(Speech.MAIN,packet,PackedByteArray(),play_direct):
				lost()
				return
			continue
		if packet.begins_with("display ") and state != "":
			var flags = JSON.parse_string(packet.substr(8))
			if flags is Array and flags.size() == 5:
				var name_only = flags.pop_back()
				if not name_only is String or name_only.length() > 255 or name_only.get_file() != name_only or name_only.contains("\n") or name_only.contains("\r"):
					lost()
					return
				project_name = name_only
				watch.display(name_only)
				update_project()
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
			watch.clear_project()
			idle_music.clear_turns(now)
			catch_up()
			clear_activity()
			continue
		# Older Macs disconnect on unfamiliar commands. Only send requests after the new greeting.
		if state == "" and packet.begins_with("ready "):
			can_count = true
			can_request_voice = true
			packet = packet.substr(6)
		if packet in ["watching","mixed","unavailable","waiting"]:
			if state == "":
				catch_up()
				cancel_lookup()
				remote.stop()
				hosts.stop()
				hosts.failed.clear()
				if trying != "" and trying != hosts.active:
					reset_music()
					load_computer(trying)
				trying = ""
				if hosts.last != hosts.active:
					hosts.last = hosts.active
					if not hosts.preference(cache): panel.note = "Could not save computer choice."
				last_ip = ip
				socket.send_text("mirror1")
				socket.send_text("ping") # End of the restored turns and questions.
				check_mix_at = now + 2200
				view.idle = 0.0 # Back behind the plane, also when the Mac has nothing new.
				idle_music.begin_mirror()
			if packet != "watching":
				idle_music.clear_turns(now)
				watch.clear_project()
			state = packet
			if state != "watching":
				clear_activity()
			update_project()
			print("Source ",state)
			if started == 0: started = now
			continue
		var item = JSON.parse_string(packet)
		if state != "watching" or not item is Array or item.size() != 3:
			lost()
			return
		if item[2] is Dictionary and item[1] != "progress": watch.direct(item[1], item[2])
		if item[1] == "progress":
			var turn = item[2].get("turn","")
			view.speaker = turn if turn is String else ""
			var text: String = item[2].get("text","")
			if not extra_story or text != "":
				extra_story = false
				var source := hosts.identity(hosts.active) if extra.state != "" else ""
				watch.story(source + " · " + text if source != "" and text != "" else text)
				show_story(item[2],source)
				nudge("message")
		elif item[1] == "agent.worked": last_worked(item[2].get("app"))
		else:
			idle_music.direct(item[1], item[2], now)
			view.act.receive(item[1],item[2])
			if item[1] == "turn.started": worked(item[2].app)
		print("Received ",item[1])
		acks.append(item[0])

func update_project() -> void:
	if project_name != "" and state in ["waiting","watching"]:
		view.act.project_header(project_name, header_room)
	else:
		view.act.project_header("", header_room)

func tell_changes(now) -> bool:
	if not now is Dictionary: return false
	if not now.is_empty():
		if now.has("branch") or now.has("worktrees"):
			if not now.get("branch") is String or now.branch.length() > 20 or now.branch.contains("\n"): return false
			if not now.get("worktrees") is float or now.worktrees < 1 or now.worktrees > 1e9 or now.worktrees != floor(now.worktrees): return false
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

# Sent once on every connection, as the phone may have missed the start of that work.
func last_worked(app) -> void:
	if app not in ["codex","claude"]: return
	worked(app)
	view.call_lead(app)

func apply_home(home) -> void:
	if home != [] and not view.city.valid(home): return
	if home == view.city.given: return
	view.city.given = home
	view.city.reset()
	save_flight()

# A plain reply can be the original message. Remember only a distinct summary,
# and only while connected to this project. Recalling it is silent.
func show_story(story: Dictionary, source := "") -> void:
	last_summary = ""
	var text = story.get("text","")
	if text is String and not story.has("kind") and (story.get("original","") != "" or not story.get("points",[]).is_empty()):
		last_summary = text
	if source == "": view.shared_headline(story)
	else: view.display_headline(text,story.get("points",[]),story.get("original",""),story.get("kind",""),source)

func clear_activity(quiet_update := false, shared := false) -> void:
	if not quiet_update: last_summary = ""
	# On a shared Site each decoder stops its own audio. Changing the
	# displayed publisher must not cut off a line from the other computer.
	if not shared:
		lines.receive(Speech.MAIN,"voice.stop",PackedByteArray(),play_direct)
		if not lines.owner: voice.silence()
	if not extra_story and not (shared and remote.stream.both_live()): view.display_headline("")
	var previous := [Activity.signs,Activity.events,ToolLabel.on]
	Activity.signs = false
	Activity.events = false
	ToolLabel.on = false
	view.hush(false)
	for plane in view.planes:
		plane.quiet()
		plane.gust.clear()
	Activity.signs = previous[0]
	Activity.events = previous[1]
	ToolLabel.on = previous[2]
	view.act.clear()
	view.live.sweep()
	for balloon in view.live.balloons: balloon.node.queue_free()
	view.live.balloons.clear()
	if not quiet_update: view.live.take_back()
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
				"music":music.has_output(),"engine":view.engine.playing,
				"music_gain":view.music.volume_linear,"engine_gain":view.engine.volume_linear,
				"peak_db":AudioServer.get_bus_peak_volume_left_db(0,0),
				"driver":AudioServer.get_driver_name()}))
	for id in acks: socket.send_text(id)
	acks.clear()
	if started <= 0: return
	frames += 1
	var duration := Time.get_ticks_msec() - started
	if duration >= 60000:
		var file := FileAccess.open("user://live-fps.json",FileAccess.WRITE)
		if file: file.store_string(JSON.stringify({"frames":frames,"ms":duration,"fps":frames*1000.0/duration}))
		started = -1
