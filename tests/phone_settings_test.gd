# The settings panel of the phone, by touch. No Mac and no network: its messages are handed in.
extends SceneTree

class Phone extends "res://phone.gd":
	var searches := 0
	func discover(_now: int) -> void: searches += 1

var phone
var panel
var folder := OS.get_environment("HOME").path_join("phone")

func _initialize() -> void:
	root.content_scale_size = Vector2i(2596, 1200)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	run.call_deferred()
	create_timer(90.0).timeout.connect(quit.bind(1)) # A failed check stops run() for good.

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
	await frames()

func near(value: float, wanted: float) -> bool: return absf(value - wanted) < 0.02

# Recorded samples from a landscape-left iPhone reporting portrait gravity.
func tilt_flight() -> void:
	var sky := Vector2(440, 280)
	var level := Vector3(1, 0, -1).normalized() * 9.81
	var star = phone.view.star
	var controls = phone.flight_controls
	controls.gravity_frame = "left"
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
	for i in 15: controls.step(phone, 1.0 / 60)
	assert(star.stick.x > 0.95 and star.stick.y == 0.0, "Landscape bank changed pitch")
	assert(phone.view.mode() == star.Modes.IDLE and phone.view.flight_speed < 1.0)
	var right: Vector3 = earth.frame(star.s).x
	assert(rad_to_deg(start.signed_angle_to(right, normal)) < -3.5)
	Input.set_gravity(Vector3(0.342516, -0.392725, -0.853493) * 9.81)
	for i in 15: controls.step(phone, 1.0 / 60)
	assert(rad_to_deg(right.signed_angle_to(earth.frame(star.s).x, normal)) > 3.5)
	await frames()
	assert(phone.tilt.visible and star.stick == Vector2.LEFT and phone.tilt.rotation < 0)
	Input.set_gravity(Vector3(0.257909, 0.714461, -0.650406) * 9.81)
	await frames()
	assert(phone.tilt.rotation > 0 and phone.tilt.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	# Drag overrides tilt and release sets the new neutral angle.
	await drag(sky, sky + Vector2.DOWN * 200)
	Input.set_gravity(level)
	await frames()
	assert(controls.stick == Vector2.DOWN and star.stick.y > 0.0 and not phone.tilt.visible)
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
	assert(controls.stick == Vector2.DOWN)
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

func hold_angle(g: Vector3, frames_held: int, fps: int) -> void:
	Input.set_gravity(g * 9.81)
	for i in frames_held: phone.flight_controls.step(phone, 1.0 / fps)

func momentum() -> void:
	var view = phone.view
	var controls = phone.flight_controls
	var grip := Vector3(0, -1, -1).normalized()
	var dive := grip.rotated(Vector3.RIGHT, deg_to_rad(25.0))
	var climb := grip.rotated(Vector3.RIGHT, deg_to_rad(-25.0))
	var right := (grip + Vector3.RIGHT * 0.5).normalized()
	var s: float = view.star.s
	var earth = view.earth
	var up: Vector3 = earth.at(s).normalized()
	controls.gravity_frame = ""
	for fps in [30, 60]:
		controls.cancel()
		hold_angle(grip, 9 * fps, fps)
		assert(view.flight_speed == 1.0 and controls.lift == 0.0)
		hold_angle(climb, 6 * fps, fps)
		var usual: float = controls.lift
		assert(usual > 4.0 and usual < 5.0)
		assert(view.star.stick.y == 0 and controls.stick.y == 1 and view.flight_speed == 0.5)
		hold_angle(grip, 9 * fps, fps)
		hold_angle(dive, 4 * fps, fps)
		assert(view.flight_speed == 2.0 and view.star.lift >= controls.lowest(view.star, earth))
		for i in fps / 2: view._process(1.0 / fps)
		assert(view.streaks.visible and view.streaks.speed > 0.9)
		# The camera can look sideways independently of the plane's dive angle.
		var saved: Vector3 = view.eye.view
		view.eye.view.x += PI / 2
		view._process(0.0)
		assert(not view.streaks.visible)
		view.eye.view = saved
		hold_angle(grip, fps, fps)
		assert(absf(view.flight_speed - 1.53) < 0.02)
		for i in fps / 2: view._process(1.0 / fps)
		assert(not view.streaks.visible and view.wind.visible) # Still coasting.
		var low: float = controls.lift
		hold_angle(climb, 6 * fps, fps)
		assert(controls.lift - low > 2.0 * usual and controls.lift <= controls.FARTHEST)
		assert(view.star.stick.y == 0 and view.flight_speed == 0.5)
		# Compare the same one-second bank from cruise and from a dive.
		hold_angle(grip, 9 * fps, fps)
		var before: Vector3 = earth.frame(s).x
		hold_angle(right, fps, fps)
		var after: Vector3 = earth.frame(s).x
		var turn := -rad_to_deg(before.signed_angle_to(after, up))
		assert(turn > 36 and turn < 39 and view.flight_speed < 1.0)
		hold_angle(dive, 4 * fps, fps)
		hold_angle(right, fps, fps)
		var fast := -rad_to_deg(after.signed_angle_to(earth.frame(s).x, up))
		assert(fast > 18 and fast < turn * 0.7)
		hold_angle(grip, 9 * fps, fps)
		assert(view.flight_speed == 1.0 and controls.lift == 0.0)
	Input.set_gravity(Vector3.ZERO)
	controls.cancel()

# In every mode the streaks grow and fade with the extra speed of a dive.
func streak_fade() -> void:
	var view = phone.view
	var controls = phone.flight_controls
	var wind = view.wind
	var star = view.star
	var Modes = star.Modes
	var profile = star.profile
	var stunt: String = star.stunt
	star.stunt = "" # An idle trick has its own bursts.
	star.profile = Modes.new()
	for mode in [Modes.IDLE, Modes.WORK, Modes.SHOW]:
		star.profile.current = mode
		star.profile.now = Modes.ALL[mode].duplicate()
		for fps in [30, 60]:
			controls.cancel()
			controls.lift = 0.0
			view.flight_speed = 1.0
			wind.previous = mode # Already under way, so no burst.
			wind.duration = 0.0
			var last := 0.0
			for frame in 12 * fps:
				controls.stick = Vector2.UP if frame < 2 * fps else Vector2.ZERO
				controls.fly(view, -controls.FARTHEST, 1.0 / fps)
				wind.update_wind(star, false, clampf(view.flight_speed - 1.0, 0.0, 1.0), 1.0, 1.0 / fps)
				var ink: float = wind.ink.albedo_color.a if wind.visible else 0.0
				assert(absf(ink - last) < 0.05, "Streaks appeared or vanished at once")
				if frame == 2 * fps - 1: assert(ink > 0.5 and wind.multimesh.visible_instance_count == 20)
				if frame >= 2 * fps: assert(ink <= last)
				last = ink
			assert(not wind.visible)
	# A shallow dive must not hide the burst when an airshow starts.
	wind.previous = Modes.IDLE
	for i in 30: wind.update_wind(star, false, 0.05, 1.0, 1.0 / 60)
	assert(is_equal_approx(wind.ink.albedo_color.a, 0.30) and wind.multimesh.visible_instance_count == 8)
	wind.previous = Modes.IDLE
	wind.duration = 0.0
	wind.cooldown = 0.0
	star.profile = profile
	star.stunt = stunt
	controls.cancel()

# The screen streaks start with a dive and ease out after it, even in a sharp pull-up.
func edge_fade() -> void:
	var wind = phone.view.wind
	var star = phone.view.star
	var nose: float = star.nose
	var stunt: String = star.stunt
	star.stunt = ""
	for fps in [30, 60]:
		wind.edge_dive = 0.0
		star.nose = -0.15
		wind.update_wind(star, false, 1.0, 1.0, 1.0 / fps)
		assert(wind.edge_speed == 1.0) # No delay going in.
		star.nose = 0.15
		var frames_left := 0
		while wind.edge_speed > 0.0:
			var last: float = wind.edge_speed
			wind.update_wind(star, false, 1.0, 1.0, 1.0 / fps)
			assert(wind.edge_speed < last and last - wind.edge_speed < 2.6 / fps, "Screen streaks stopped at once")
			frames_left += 1
		assert(absf(frames_left / float(fps) - wind.EDGE_FADE) < 0.05)
	star.nose = nose
	star.stunt = stunt

func put_down_and_pick_up() -> void:
	var controls = phone.flight_controls
	var star = phone.view.star
	var flat := Vector3.FORWARD
	var grip := flat.rotated(Vector3.RIGHT, deg_to_rad(-45))
	var desk := flat.rotated(Vector3.RIGHT, deg_to_rad(-2))
	controls.gravity_frame = ""
	for fps in [30, 60]:
		controls.cancel()
		hold_angle(grip, fps, fps)
		# Steady hands alone must never cancel a bank or a dive.
		hold_angle((grip + Vector3.RIGHT * 0.5).normalized(), 4 * fps, fps)
		assert(star.stick == Vector2.RIGHT)
		hold_angle(flat.rotated(Vector3.RIGHT, deg_to_rad(-15)), 4 * fps, fps)
		assert(star.stick == Vector2.UP)
		Input.set_gyroscope(Vector3(0, 0, 0.1))
		hold_angle(flat, 3 * fps, fps)
		assert(star.stick == Vector2.UP)
		Input.set_gyroscope(Vector3.ZERO)
		# A brief pass through flat, and motion even close to flat, still steer.
		hold_angle(flat, fps, fps)
		for i in 4:
			hold_angle(desk if i % 2 == 0 else flat, fps / 2, fps)
			assert(star.stick == Vector2.UP)
		hold_angle(desk, fps, fps)
		assert(star.stick == Vector2.UP)
		hold_angle(desk, fps + 3, fps)
		assert(star.stick == Vector2.ZERO, "A phone at rest kept diving")
		hold_angle(desk, 9 * fps, fps)
		assert(phone.view.flight_speed == 1.0 and controls.lift == 0.0)
		# A tap on the table should still allow an immediate pickup.
		if fps == 30: await tap(Vector2(440, 280))
		# A new grip, with a pause on the way up, must never steer during pickup.
		var next := flat.rotated(Vector3.RIGHT, deg_to_rad(-65))
		hold_angle(grip, fps / 2, fps)
		assert(star.stick == Vector2.ZERO)
		hold_angle(next, fps / 2, fps)
		assert(star.stick == Vector2.ZERO)
		hold_angle(next, fps / 2, fps)
		assert(star.stick == Vector2.ZERO)
		hold_angle(grip, 1, fps)
		assert(star.stick.y < -0.8, "Steering did not resume from the new grip")
	Input.set_gravity(Vector3.ZERO)
	controls.cancel()

# Rotate with the same scene and settings. The axis correction is supplied only
# when Godot has left gravity in the device frame.
func rotate() -> void:
	var view = phone.view
	var controls = phone.flight_controls
	var wide := Vector2i(2596, 1200)
	var tall := Vector2i(1200, 2596)
	var sky := Vector2(320, 320)
	await drag(sky, sky + Vector2.RIGHT * 200)
	assert(controls.flying)
	for sample in [[tall, "", Vector3.DOWN, Vector3.RIGHT],
			[tall, "inverted", Vector3.UP, Vector3.LEFT],
			[wide, "right", Vector3.LEFT, Vector3.DOWN],
			[wide, "left", Vector3.RIGHT, Vector3.UP],
			[wide, "", Vector3.DOWN, Vector3.RIGHT]]:
		Engine.set_meta("peekpal_gravity_frame", func(): return sample[1])
		root.content_scale_size = sample[0]
		DisplayServer.orientation_changed.emit(DisplayServer.SENSOR_ORIENTATION_LANDSCAPE if sample[0] == wide else DisplayServer.SENSOR_ORIENTATION_PORTRAIT)
		var level: Vector3 = (sample[2] + Vector3.FORWARD).normalized()
		Input.set_gravity(level * 9.81)
		await frames()
		assert(controls.fingers.is_empty() and not controls.flying and not view.sky_pending)
		assert(view.star.stick == Vector2.ZERO and controls.steady < controls.SETTLE)
		for i in 30: controls.step(phone, 1.0 / 30)
		for side in [1, -1]:
			Input.set_gravity((level + sample[3] * side * 0.5).normalized() * 9.81)
			await frames()
			assert(view.star.stick == Vector2(side, 0) and signf(phone.tilt.rotation) == side)
		Input.set_gravity(Vector3.FORWARD * 9.81)
		await frames()
		assert(view.star.stick == Vector2.UP)
		Input.set_gravity(sample[2] * 9.81)
		await frames()
		assert(controls.stick == Vector2.DOWN)
	Input.set_gravity(Vector3.ZERO)
	Engine.remove_meta("peekpal_gravity_frame")
	finger(sky + Vector2.RIGHT * 200, false)
	await frames()
	phone.show_buttons()
	root.content_scale_size = tall
	await frames()
	assert(phone.portrait and phone.row.get_global_rect().end.y < phone.status_bar.get_global_rect().position.y)
	for button in [phone.gear, phone.pair, phone.gauges, phone.go_home, phone.show_button]:
		assert(root.get_visible_rect().encloses(button.get_global_rect()))
	await press(phone.gear)
	assert(panel.visible and panel.link.get_global_rect().position.y > panel.sliders.voice.get_global_rect().end.y)
	assert(root.get_visible_rect().encloses(panel.done.get_global_rect()))
	await tap(along("effects", 0.7))
	assert(near(phone.settings.gain("effects"), 0.7))
	root.content_scale_size = wide
	await frames()
	assert(panel.visible and panel.link.get_global_rect().position.x > panel.sliders.voice.get_global_rect().end.x)
	assert(near(phone.settings.gain("effects"), 0.7))
	panel.sliders.effects.value = 40
	await press(panel.done)

func formation() -> void:
	var view = phone.view
	phone.state = "watching"
	phone.project_name = "a-long-project-name".repeat(4)
	phone.show_buttons()
	view.instruments.on = true
	for i in 8:
		view.act.receive("turn.started", {"app":"codex" if i % 2 == 0 else "claude", "turn":str(i)})
	view.display_headline("Checking the new flight controls on iPhone", [{"name":"Camera framing"}, {"name":"Steering"}, {"name":"Portrait layout"}, {"name":"Verification"}])
	var lead = view.star
	var story = view.live.heads.back()
	for height in [2596, 2130]:
		root.content_scale_size = Vector2i(1200, height)
		await frames()
		for i in 240: view._process(1.0 / 30)
		assert(view.star == lead and view.planes.size() == 8 and view.live.heads.back() == story)
		assert(view.act.status.get_global_rect().end.x < phone.tilt.position.x - 48)
		assert(not view.act.meter.visible)
		var screen := root.get_visible_rect()
		assert(view.instruments.position.y + view.instruments.scale.y * view.instruments.BOX.y < phone.row.position.y)
		var centers: Array[Vector2] = []
		for plane in view.planes:
			var center: Vector2 = view.eye.unproject_position(plane.position)
			for other in centers: assert(other.distance_to(center) > 70)
			centers.append(center)
			for side in [-1, 1]:
				var tip: Vector2 = view.eye.unproject_position(plane.body.to_global(Vector3(side * 2.35, 0, 0)))
				assert(screen.has_point(tip) and tip.y < phone.row.position.y)
		for side in [-1, 1]:
			var end: Vector2 = view.eye.unproject_position(story.root.to_global(Vector3(side * story.half.x, 0, 0)))
			assert(screen.has_point(end) and end.y < centers[0].y)
	root.content_scale_size = Vector2i(2596, 1200)
	await frames()
	assert(view.star == lead and story.fit == 1.0 and view.act.meter.visible)
	for plane in view.planes: assert(plane == lead or plane.place in view.PLACES)

# Move the lead through real puffs in a drifting cloud. No device haptics in tests.
func cloud_pass() -> void:
	var view = phone.view
	var plane = view.star
	var body: Node3D = plane.body
	var saved := body.transform
	var clouds = view.clouds
	var low: Node3D = view.earth.low_clouds
	var puffs: Array[Transform3D] = view.earth.low_puffs
	var original := low.transform
	low.rotate_y(0.04)
	var pulses := []
	Engine.set_meta("peekpal_cloud_touch", func(): pulses.append(true))
	var bus := AudioServer.get_bus_index(view.engine.bus)
	assert(bus > 0 and view.music.bus != view.engine.bus and phone.voice.bus != view.engine.bus)
	var middle := low.global_transform * puffs[2].orthonormalized()
	assert(middle.origin.length() > view.earth.R)
	var above := middle.translated_local(Vector3.UP * 20)
	var dt := 1.0 / 60
	# Just the tip of one wing enters the end puff.
	for i in 2:
		var edge := low.global_transform * puffs[4 if i == 0 else 0]
		var sign_x := 1.0 if i == 0 else -1.0
		body.global_transform = edge.orthonormalized().translated_local(Vector3(sign_x * (edge.basis.x.length() + 1.25), 0.12, 0.2))
		clouds._process(dt)
		assert(clouds.passes[plane].vapor[i].emitting and not clouds.passes[plane].vapor[1 - i].emitting)
		assert(pulses.is_empty() and clouds.mist == 0.0 and clouds.sunlight == 0.0)
	# A nearby aircraft can cross the center while the phone stays clear and quiet.
	body.global_transform = above
	var other = view.hire("claude")
	other.visible = true
	other.body.global_transform = middle
	clouds._process(dt)
	assert(clouds.passes[other].bump > 0.0 and clouds.passes[plane].bump == 0.0)
	assert(pulses.is_empty() and clouds.mist == 0.0 and AudioServer.is_bus_bypassing_effects(bus))
	other.hide()
	var course: Vector3 = view.earth.ahead(plane.s)
	var slow := 0.0
	for speed in [1.0, 2.0]:
		view.flight_speed = speed
		var peak := 0.0
		for i in 90:
			body.global_transform = middle
			clouds._process(dt)
			peak = maxf(peak, body.global_basis.x.cross(middle.basis.x).length() + body.global_position.distance_to(middle.origin))
		assert(clouds.veil.visible and clouds.mist > 0.95 and clouds.passes[plane].bump == 0.0)
		assert(not AudioServer.is_bus_bypassing_effects(bus) and clouds.filter.cutoff_hz < 500)
		assert(view.earth.ahead(plane.s).is_equal_approx(course))
		assert(pulses.size() == int(speed))
		if speed == 1.0: slow = peak
		else: assert(slow > 0.0 and peak > 1.7 * slow and clouds.passes[plane].vapor[0].lifetime > 0.8)
		body.global_transform = above
		clouds._process(dt)
		assert(clouds.sunlight == 1.0 and clouds.veil.visible)
		for i in 99: clouds._process(dt)
		assert(clouds.sunlight == 0.0)
		assert(not clouds.veil.visible and AudioServer.is_bus_bypassing_effects(bus))
		assert(not clouds.passes[plane].vapor[0].emitting and not clouds.passes[plane].vapor[1].emitting)
	plane.gust.start()
	body.global_transform = middle
	clouds._process(dt)
	assert(clouds.passes[plane].bump == 0.0 and pulses.size() == 2)
	plane.gust.clear()
	body.transform = saved
	low.transform = original
	view.flight_speed = 1.0
	Engine.remove_meta("peekpal_cloud_touch")

func frame_rate() -> void:
	assert(ProjectSettings.get_setting("application/run/max_fps") == 30)
	assert(Engine.max_fps == 60)
	var view = phone.view
	view.awake = 1.0
	phone.quiet_time = 30.0
	view.idle = 29.0
	await frames()
	assert(Engine.max_fps == 60)
	view.idle = 30.0
	await frames()
	assert(Engine.max_fps == 30)
	var drag := InputEventScreenDrag.new()
	root.push_input(drag, true)
	await frames()
	assert(Engine.max_fps == 60 and view.idle >= 30.0)
	phone.quiet_time = 30.0
	await frames()
	assert(Engine.max_fps == 30)
	view.act.receive("turn.started", {"app":"codex", "turn":"1"})
	await frames(2)
	assert(Engine.max_fps == 60)
	await frames(6)
	phone.quiet_time = 30.0
	await frames()
	assert(Engine.max_fps == 60)
	phone.clear_activity()

# Fly home is automatic: the button turns it on and off, tilt does nothing, and stunts still play.
func home_flight() -> void:
	var view = phone.view
	var controls = phone.flight_controls
	var sky := Vector2(440, 280)
	var level := Vector3(0, -1, -1).normalized() * 9.81
	var leaning := (level.normalized() + Vector3.RIGHT * 0.5).normalized() * 9.81
	controls.gravity_frame = ""
	phone.go_offline()
	# Paired without a city, the faint house says what is missing.
	phone.show_buttons()
	await frames()
	assert(phone.go_home.disabled and phone.view.foot.text == "Offline · Pick a home city on the Mac, then connect")
	view.city.given = ["Montreal", 45.5, -73.6]
	view.city.reset()
	phone.remote.message = "Cannot reach relay · Looking for Mac"
	await frames()
	assert(view.foot.text == phone.remote.message)
	# Tap the house while the phone already leans, and keep leaning.
	controls.cancel()
	hold_angle(level.normalized(), 60, 60)
	hold_angle(leaning.normalized(), 5, 60)
	assert(controls.stick.x > 0.5)
	await press(phone.go_home)
	assert(view.homing and view.star.stick == Vector2.ZERO and not phone.tilt.visible)
	assert(view.foot.text.begins_with("Offline · ") and view.foot.text.contains("Flying home to Montreal"))
	for i in 400:
		view._process(0.02)
		if view.flight == view.Flight.HOME and view.star.stunt == "": break
	assert(view.flight == view.Flight.HOME and view.star.stunt == "")
	# A tapped plane does its stunt on the way.
	await tap(view.eye.unproject_position(view.star.global_position))
	view._process(0.02)
	assert(view.star.stunt != "" and view.homing)
	for i in 400:
		if view.star.stunt == "": break
		view._process(0.02)
	assert(view.star.stunt == "" and view.homing)
	# So does the whole formation in the airshow, which the Mac starts with Q.
	phone.show_buttons()
	await frames()
	await press(phone.show_button)
	view._process(0.02)
	assert(view.airshow and view.star.stunt != "" and view.homing)
	for i in 3000:
		if view.lap > 0.0: break
		view._process(0.02)
	assert(view.lap > 0.0 and view.airshow and view.homing)
	# The button turns it off. The held angle becomes neutral, so the plane does not swerve.
	phone.show_buttons()
	await frames()
	await press(phone.go_home)
	assert(not view.homing and view.airshow)
	hold_angle(leaning.normalized(), 60, 60)
	assert(controls.stick == Vector2.ZERO)
	hold_angle(level.normalized(), 5, 60)
	assert(controls.stick.x < -0.5)
	view.toggle_airshow()
	# A sideways drag takes over by hand. Up and down does not.
	view.fly_home()
	await drag(sky, sky + Vector2.UP * 200)
	assert(view.homing)
	finger(sky + Vector2.UP * 200, false)
	await drag(sky, sky + Vector2.RIGHT * 200)
	assert(not view.homing)
	finger(sky + Vector2.RIGHT * 200, false)
	Input.set_gravity(Vector3.ZERO)
	view.city.given = []
	view.city.reset()
	phone.remote.message = ""
	await frames()

func fly(seconds: float, until := Callable()) -> float:
	var t := 0.0
	while t < seconds and not (until.is_valid() and until.call()):
		phone._process(0.05)
		phone.view.act._process(0.05)
		phone.view._process(0.05)
		t += 0.05
	return t

# Left alone, the phone visits home and flies on, again and again, and never shows the whole Earth by itself.
func autopilot() -> void:
	var view = phone.view
	var heard := []
	var listen := func(kind): heard.append(kind)
	view.heard.connect(listen)
	var level := Vector3(0, -1, -1).normalized()
	phone.flight_controls.gravity_frame = ""
	Input.set_gravity(level * 9.81)
	phone.flight_controls.cancel()
	var home := func(): return view.homing
	var free := func(): return not view.homing
	var fresh := func():
		view.idle = 0.0
		phone.quiet_time = 0.0
		phone.free_time = 0.0
	# Without a city nothing happens.
	fresh.call()
	fly(40.0, home)
	assert(not view.homing and view.idle > 35.0 and view.rest == 0.0 and view.away < 0.02 and view.earth.city == Vector3.ZERO)
	view.city.given = ["Montreal", 45.5, -73.6]
	view.city.reset()
	fresh.call()
	var waited := fly(60.0, home)
	assert(absf(waited - 30.0) < 1.0 and view.auto and view.star.stunt == "")
	assert(fly(120.0, func(): return view.lap > 0.0 or not view.homing) < 120.0 and view.auto)
	assert(Engine.max_fps == 30 and view.away < 0.02 and view.music.target == view.music.IDLE)
	assert(absf(fly(60.0, free) - 30.0) < 1.0)
	# Free for as long again, then the next visit. The frame rate stays low all along.
	assert(Engine.max_fps == 30)
	assert(absf(fly(60.0, home) - 30.0) < 1.0 and view.auto)
	assert(heard.is_empty())
	# A stunt and the airshow play on the way.
	fly(1.0)
	view.star.requested = true
	fly(0.2)
	assert(view.star.stunt != "" and view.auto)
	fly(12.0, func(): return view.star.stunt == "")
	view.toggle_airshow()
	fly(0.2)
	assert(view.star.stunt != "" and view.auto)
	view.toggle_airshow()
	# Tilt takes over at once, unlike on a tapped trip.
	fly(2.0)
	Input.set_gravity((level + Vector3.RIGHT * 0.5).normalized() * 9.81)
	fly(0.1)
	assert(not view.homing and phone.flight_controls.stick.x > 0.5)
	fly(40.0, home)
	assert(not view.homing) # Still steering.
	Input.set_gravity(level * 9.81)
	# So do the button and new work.
	fresh.call()
	assert(fly(60.0, home) < 60.0)
	phone.show_buttons()
	await frames()
	await press(phone.go_home)
	assert(not view.homing and not view.auto)
	fresh.call()
	assert(fly(60.0, home) < 60.0)
	view.act.receive("turn.started", {"app":"claude", "turn":"9"})
	fly(1.0, free)
	assert(not view.homing)
	fly(40.0, home)
	assert(not view.homing)
	phone.clear_activity()
	fly(5.0)
	# Pinched out to the whole Earth, the camera stays there.
	view.eye.zoom(100.0)
	fly(5.0)
	assert(view.away > 0.9)
	fresh.call()
	assert(fly(60.0, home) < 60.0)
	fly(3.0)
	assert(view.away > 0.9 and view.homing)
	view.eye.home()
	# The switch ends an automatic trip and is remembered. The settings hold the next one back.
	phone.open_settings()
	await frames()
	assert(panel.autopilot.text == "On" and view.auto)
	for size in [Vector2i(1200, 2130), Vector2i(2596, 1200)]:
		root.content_scale_size = size
		await frames(6)
		assert(root.get_visible_rect().encloses(panel.done.get_global_rect()) and root.get_visible_rect().encloses(panel.autopilot.get_global_rect()))
	await press(panel.autopilot)
	assert(panel.autopilot.text == "Off" and not view.homing)
	await press(panel.done)
	fresh.call()
	fly(40.0, home)
	assert(not view.homing and view.rest == 0.0)
	phone.settings.own.erase("autopilot")
	phone.restore_sound()
	assert(not phone.settings.autopilot)
	# The house works with the switch off, stays as long, and keeps its sounds.
	heard.clear()
	view.fly_home()
	assert(fly(120.0, func(): return view.lap > 0.0) < 120.0 and not view.auto)
	assert(heard == ["home", "arrive"])
	assert(absf(fly(60.0, free) - 30.0) < 1.0)
	phone.open_settings()
	await frames()
	await press(panel.autopilot)
	fresh.call()
	fly(40.0, home)
	assert(phone.settings.autopilot and not view.homing)
	await press(panel.done)
	view.heard.disconnect(listen)
	Input.set_gravity(Vector3.ZERO)
	view.city.given = []
	view.city.reset()
	await frames()

func run() -> void:
	# Before pairing the gear and Connect are there without a tap, and the sound can be set.
	await start()
	cloud_pass()
	await frame_rate()
	assert(phone.gear.visible and phone.pair.visible and not phone.gauges.visible)
	assert(near(phone.settings.gain("music"), 0.4) and near(phone.settings.gain("effects"), 0.4) and near(phone.voice.level, 0.4))
	await tilt_flight()
	momentum()
	streak_fade()
	edge_fade()
	await put_down_and_pick_up()
	await press(phone.gear)
	assert(panel.visible and not panel.forget.visible and panel.link.text == "Not paired yet" and panel.reconnect.text == "Connect")
	assert(root.get_visible_rect().encloses(panel.done.get_global_rect()) and root.get_visible_rect().encloses(panel.amounts.voice.get_global_rect()))
	await press(panel.done)
	assert(not panel.visible and not FileAccess.file_exists(phone.cache + ".sound"))

	await rotate()

	# Paired and live, a tap brings the gear for a moment, and no Reconnect on the picture.
	phone.token = "a".repeat(64)
	phone.pem = Crypto.new().generate_self_signed_certificate(Crypto.new().generate_rsa(2048)).save_to_string()
	assert(phone.save_pair())
	await live()
	assert(not phone.gear.visible and not phone.pair.visible and not phone.show_button.visible)
	assert(phone.route.is_visible_in_tree() and phone.route.text == "Wi-Fi")
	assert(near(phone.settings.gain("music"), 0.4) and near(phone.settings.gain("effects"), 0.4) and near(phone.voice.level, 0.4))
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
	assert(near(phone.settings.gain("music"), 0.9) and near(phone.settings.gain("effects"), 0.4))
	await tap(along("voice", 0.5))
	assert(near(phone.voice.level, 0.5))

	# The same controls are available with no Mac settings, including zero volume.
	assert(panel.amounts.effects.text == "40%" and panel.amounts.voice.text == "50%")
	for part in panel.sliders:
		assert(panel.sliders[part].editable)
	panel.sliders.effects.value = 0
	assert(phone.settings.gain("effects") == 0 and panel.amounts.effects.text == "0%")
	panel.sliders.effects.value = 40
	await press(panel.done)

	# It stays after a restart, offline.
	phone.lost()
	phone.free()
	await start()
	assert(phone.token != "" and phone.gear.visible and not phone.pair.visible)
	assert(near(phone.settings.gain("music"), 0.9) and near(phone.settings.gain("effects"), 0.4) and near(phone.voice.level, 0.5))
	phone.open_settings()
	await frames()
	assert(panel.link.text == "Looking for your Mac…")

	panel.close()

	await live()
	await home_flight()
	await autopilot()
	phone.offline = false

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
	root.content_scale_size = Vector2i(1200, 2130)
	await frames()
	assert(root.get_visible_rect().encloses(Rect2(phone.warning.position, phone.warning.size)))
	phone.warning.get_cancel_button().pressed.emit()
	await frames()
	assert(phone.token != "" and phone.state == "watching")
	await press(panel.forget)
	phone.settings.autopilot = false
	phone.warning.get_ok_button().pressed.emit()
	await frames()
	assert(phone.token == "" and phone.state == "" and panel.link.text == "Not paired yet" and not panel.forget.visible)
	assert(phone.settings.autopilot and panel.autopilot.text == "On")
	for end in ["", ".flight", ".sound"]: assert(not FileAccess.file_exists(phone.cache + end))
	assert(phone.settings.own.is_empty() and near(phone.settings.gain("music"), 0.4) and near(phone.voice.level, 0.4))
	panel.close()
	assert(not FileAccess.file_exists(phone.cache + ".sound"))

	# A broken file changes nothing.
	for bad in ["", "[]", "{\"music\":500,\"voice\":\"x\",\"main\":3}"]:
		var file := FileAccess.open(phone.cache + ".sound", FileAccess.WRITE)
		file.store_string(bad)
		file.close()
		phone.restore_sound()
		assert(phone.settings.own.is_empty())

	# Preserve an explicit mute or volume from a previous build.
	for level in [0, 80]:
		var saved := FileAccess.open(phone.cache + ".sound", FileAccess.WRITE)
		saved.store_string(JSON.stringify({"voice":level}))
		saved.close()
		phone.free()
		await start()
		assert(phone.settings.level("voice") == level and near(phone.voice.level, level / 100.0))
	await formation()
	print("Phone settings passed")
	quit()
