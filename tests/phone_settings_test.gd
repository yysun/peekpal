# The settings panel of the phone, by touch. No Mac and no network: its messages are handed in.
extends SceneTree

class Phone extends "res://phone.gd":
	var searches := 0
	func discover(_now: int) -> void: searches += 1

const MIX := {"enabled":false, "main":50, "music":80, "effects":60, "voice":70, "muted":false, "home":[], "changes":true}
var phone
var panel
var folder := OS.get_environment("HOME").path_join("phone")

func _initialize() -> void:
	root.content_scale_size = Vector2i(2596, 1200)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	run.call_deferred()
	create_timer(40.0).timeout.connect(quit.bind(1)) # A failed check stops run() for good.

func frames(count := 3) -> void:
	for i in count: await process_frame

# As on iOS: the touch, and the mouse that Godot makes of it.
func finger(at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = at; touch.pressed = down
	root.push_input(touch, true)
	var e := InputEventMouseButton.new()
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at
	root.push_input(e, true)

func tap(at: Vector2) -> void:
	finger(at, true)
	await frames(1)
	finger(at, false)
	await frames()

func press(button: Control) -> void:
	assert(button.is_visible_in_tree())
	await tap(button.get_global_rect().get_center())

func drag(from: Vector2, to: Vector2) -> void:
	finger(from, true)
	await frames(1)
	var touch := InputEventScreenDrag.new()
	touch.position = to; touch.relative = to - from
	root.push_input(touch, true)
	var e := InputEventMouseMotion.new()
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.position = to; e.global_position = to; e.relative = to - from; e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)
	await frames(2)

func along(part: String, share: float) -> Vector2:
	var box: Rect2 = panel.sliders[part].get_global_rect()
	return Vector2(lerpf(box.position.x + 34, box.end.x - 34, share), box.get_center().y)

func start() -> void:
	phone = Phone.new()
	root.add_child(phone)
	panel = phone.panel
	phone.cache = folder.path_join("pair.json")
	phone.restore_sound()
	phone.restore()
	await frames(6)

func live() -> void:
	phone.state = "watching"
	phone.apply_audio(MIX)
	await frames()

func near(value: float, wanted: float) -> bool: return absf(value - wanted) < 0.02

# The iPhone reports portrait gravity in the landscape-left viewer.
func tilt_flight() -> void:
	var sky := Vector2(440, 280)
	var level := Vector3(1, 0, -1).normalized() * 9.81
	var star = phone.view.star
	var controls = phone.flight_controls
	# The app can start flat or sideways while the phone is being picked up.
	Input.set_gravity(Vector3(0, 0, -9.81))
	controls.step(phone, 0.1)
	Input.set_gravity(Vector3(0, 9.81, 0))
	for i in 12: controls.step(phone, 1.0 / 30)
	assert(star.stick == Vector2.ZERO and phone.view.piloted == 0.0 and phone.view.flight_speed == 1.0)
	# No touch. Settle at the first of two iPhone samples about 22 degrees apart.
	Input.set_gravity(Vector3(0.342516, 0.392725, -0.853493) * 9.81)
	for i in 40: controls.step(phone, 1.0 / 30)
	await frames()
	assert(star.stick == Vector2.ZERO and not phone.tilt.visible)
	assert(phone.view.piloted == 0.0 and phone.view.flight_speed == 1.0)
	Input.set_gravity(Vector3(0.257909, 0.714461, -0.650406) * 9.81)
	var earth = phone.view.earth
	var normal: Vector3 = earth.at(star.s).normalized()
	var start: Vector3 = earth.frame(star.s).x
	controls.step(phone, 0.25)
	assert(star.stick.x > 0.95 and star.stick.y == 0.0, "Landscape bank changed pitch")
	assert(phone.view.mode() == star.Modes.IDLE and phone.view.flight_speed == 1.0)
	var right: Vector3 = earth.frame(star.s).x
	assert(rad_to_deg(start.signed_angle_to(right, normal)) < -10.0)
	Input.set_gravity(Vector3(0.342516, -0.392725, -0.853493) * 9.81)
	controls.step(phone, 0.25)
	assert(rad_to_deg(right.signed_angle_to(earth.frame(star.s).x, normal)) > 10.0)
	await frames()
	assert(phone.tilt.visible and star.stick == Vector2.LEFT and phone.tilt.rotation < 0)
	Input.set_gravity(Vector3(0.257909, 0.714461, -0.650406) * 9.81)
	await frames()
	assert(phone.tilt.rotation > 0 and phone.tilt.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	# Drag overrides tilt and release sets the new neutral angle.
	await drag(sky, sky + Vector2.DOWN * 200)
	Input.set_gravity(level)
	await frames()
	assert(star.stick == Vector2(0, 1) and not phone.tilt.visible)
	assert(phone.view.piloted > 0.0)
	finger(sky + Vector2.DOWN * 200, false)
	await frames()
	assert(star.stick == Vector2.ZERO and not phone.gauges.visible)
	Input.set_gravity(level.rotated(Vector3.UP, deg_to_rad(2)))
	await frames()
	assert(star.stick == Vector2.ZERO)
	Input.set_gravity(Vector3(0, 0, -9.81))
	await frames()
	assert(star.stick == Vector2(0, -1))
	Input.set_gravity(Vector3(9.81, 0, 0))
	await frames()
	assert(star.stick == Vector2(0, 1))
	await tap(sky)
	assert(phone.gauges.visible and star.stick == Vector2.ZERO)
	await tap(sky)
	phone.open_settings()
	Input.set_gravity(level)
	await frames()
	assert(star.stick == Vector2.ZERO and not phone.tilt.visible)
	panel.close()
	await frames()
	assert(star.stick == Vector2.ZERO)
	Input.set_gravity(Vector3.ZERO)
	await frames()

func run() -> void:
	# Before pairing the gear and Connect are there without a tap, and the sound can be set.
	await start()
	assert(phone.gear.visible and phone.pair.visible and not phone.gauges.visible)
	await tilt_flight()
	await press(phone.gear)
	assert(panel.visible and not panel.forget.visible and panel.link.text == "Not paired yet" and panel.reconnect.text == "Connect")
	assert(root.get_visible_rect().encloses(panel.done.get_global_rect()) and root.get_visible_rect().encloses(panel.amounts.voice.get_global_rect()))
	await press(panel.done)
	assert(not panel.visible and not FileAccess.file_exists(phone.cache + ".sound"))

	# Paired and live, a tap brings the gear for a moment, and no Reconnect on the picture.
	phone.token = "a".repeat(64)
	phone.pem = Crypto.new().generate_self_signed_certificate(Crypto.new().generate_rsa(2048)).save_to_string()
	assert(phone.save_pair())
	await live()
	assert(not phone.gear.visible and not phone.pair.visible and not phone.show_button.visible)
	assert(phone.route.is_visible_in_tree() and phone.route.text == "Wi-Fi")
	assert(near(phone.settings.gain("music"), 0.4) and near(phone.settings.gain("effects"), 0.3) and near(phone.voice.level, 0.7))
	await tap(Vector2(1300, 300))
	assert(phone.gauges.visible and phone.go_home.visible and phone.gear.visible)
	assert(phone.status_bar.get_global_rect().end.x < phone.gauges.get_global_rect().position.x)
	# The show works without a home city. Reveal the row again to stop mid-move.
	assert(phone.go_home.disabled and phone.show_button.tooltip_text == "Start airshow")
	await press(phone.show_button)
	var view = phone.view
	var move: String = view.star.stunt
	assert(view.airshow and move != "" and view.queued_stunts == 31)
	assert(view.music.target == view.music.AIRSHOW and not view.homing)
	phone.peek = 0
	await frames()
	assert(not phone.show_button.visible and view.airshow)
	phone.show_buttons()
	await frames()
	assert(phone.show_button.tooltip_text == "Stop airshow")
	await press(phone.show_button)
	assert(not view.airshow and view.queued_stunts == 0 and view.star.stunt == move)
	assert(view.music.target == view.music.IDLE and phone.show_button.tooltip_text == "Start airshow")
	await press(phone.gear)
	assert(panel.visible and panel.link.text == "Wi-Fi · Watching Mac" and panel.forget.visible and panel.amounts.music.text == "40%")

	# A drag on the panel, on a slider or beside it, never steers.
	await drag(Vector2(60, 60), Vector2(400, 60))
	assert(not phone.flight_controls.flying and phone.flight_controls.fingers.is_empty())
	finger(Vector2(400, 60), false)
	await drag(along("music", 0.4), along("music", 0.9))
	finger(along("music", 0.9), false)
	await frames()
	assert(not phone.flight_controls.flying and phone.peek == 0)
	assert(near(phone.settings.gain("music"), 0.9) and near(phone.settings.gain("effects"), 0.3))
	await tap(along("voice", 0.5))
	assert(near(phone.voice.level, 0.5))

	# The Mac moves only what was not set here.
	phone.apply_audio(MIX.merged({"main":100, "music":10, "effects":20, "voice":30}, true))
	await frames()
	assert(near(phone.settings.gain("music"), 0.9) and near(phone.settings.gain("effects"), 0.2) and near(phone.voice.level, 0.5))
	assert(panel.amounts.effects.text == "20%")

	# Its switches still silence the phone, each on its own. Main at 0 counts as one.
	for silent in [{"muted":true}, {"main":0}]:
		phone.apply_audio(MIX.merged(silent, true))
		await frames()
		assert(phone.settings.gain("music") == 0.0 and phone.settings.gain("effects") == 0.0 and near(phone.voice.level, 0.5))
		assert(panel.amounts.music.text == "Off on your Mac" and not panel.sliders.music.editable and panel.sliders.voice.editable)
	phone.apply_audio(MIX.merged({"voice":0}, true))
	await frames()
	assert(phone.voice.level == 0.0 and near(phone.settings.gain("music"), 0.9) and panel.amounts.voice.text == "Off on your Mac")
	await live()
	assert(near(phone.voice.level, 0.5))
	await press(panel.done)

	# It stays after a restart, offline.
	phone.lost()
	phone.free()
	await start()
	assert(phone.token != "" and phone.gear.visible and not phone.pair.visible)
	assert(near(phone.settings.gain("music"), 0.9) and near(phone.settings.gain("effects"), 0.3) and near(phone.voice.level, 0.5))
	phone.open_settings()
	await frames()
	assert(panel.link.text == "Looking for your Mac…")

	panel.close()

	# Disconnect stays offline, also after a pause of the app. Reconnect goes back to automatic.
	await live()
	phone.open_settings()
	await frames()
	assert(panel.reconnect.text == "Disconnect")
	await press(panel.reconnect)
	assert(phone.offline and phone.state == "" and phone.token != "" and panel.link.text == "Disconnected" and panel.reconnect.text == "Reconnect")
	phone.notification(NOTIFICATION_APPLICATION_PAUSED)
	phone.notification(NOTIFICATION_APPLICATION_RESUMED)
	phone.searches = 0
	await frames(10)
	assert(phone.offline and phone.searches == 0 and phone.view.foot.text == "Offline · Tap the gear to reconnect")
	await press(panel.reconnect)
	assert(not phone.offline and phone.searches > 0 and panel.link.text == "Looking for your Mac…")
	# A lost connection is not the user's choice, so the phone goes on looking.
	await live()
	phone.lost()
	assert(not phone.offline)
	panel.close()

	# Forget works while live, asks first, and goes back to the default sound.
	await live()
	phone.open_settings()
	await frames()
	await press(panel.forget)
	assert(phone.warning.visible and phone.token != "")
	phone.warning.get_cancel_button().pressed.emit()
	await frames()
	assert(phone.token != "" and phone.state == "watching")
	await press(panel.forget)
	phone.warning.get_ok_button().pressed.emit()
	await frames()
	assert(phone.token == "" and phone.state == "" and panel.link.text == "Not paired yet" and not panel.forget.visible)
	for end in ["", ".flight", ".sound"]: assert(not FileAccess.file_exists(phone.cache + end))
	assert(phone.settings.own.is_empty() and near(phone.settings.gain("music"), 0.4) and phone.voice.level == 1.0)
	panel.close()
	assert(not FileAccess.file_exists(phone.cache + ".sound"))

	# A broken file changes nothing.
	for bad in ["", "[]", "{\"music\":500,\"voice\":\"x\",\"main\":3}"]:
		var file := FileAccess.open(phone.cache + ".sound", FileAccess.WRITE)
		file.store_string(bad)
		file.close()
		phone.restore_sound()
		assert(phone.settings.own.is_empty())
	print("Phone settings passed")
	quit()
