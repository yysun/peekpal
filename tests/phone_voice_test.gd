# The real sharing of the Mac and the real phone viewer, over their encrypted connection, within this computer.
extends SceneTree
const Link := preload("res://common/iphone/link.gd")

class Reader extends Node:
	signal status(state, count)
	signal invalidate
	signal changes(counts)
	var now := {}
	func count_changes() -> void: changes.emit(now)
	var project := "/private/hidden-parent/peekpal"
	var label := "peekpal"
	var store_home := ""
	var uid := OS.get_environment("TEST_UID")
	var worker := Thread.new()
	var words := false
	var labels := false

# No Wi-Fi and no Bonjour.
class Here extends "res://common/iphone/mac.gd":
	func listen() -> void:
		if address != "": return
		assert(server.listen(Link.PORT, "127.0.0.1") == OK)
		address = "127.0.0.1"

# The Mac is found at once. Connecting again after a loss is the phone's own work.
class Phone extends "res://phone.gd":
	func discover(now: int) -> void:
		ip = "127.0.0.1"
		connect_pinned(now)

var reader := Reader.new()
var mac := Here.new()
var phone
var speech
var settings
var heard := PackedByteArray() # What the Mac got for the current line.

func _initialize() -> void:
	# The shape of an iPhone, as a headless window is square.
	root.content_scale_size = Vector2i(2596, 1200)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	run.call_deferred()
	create_timer(115.0).timeout.connect(quit.bind(1)) # A failed check stops run() for good.

func until(what: Callable, seconds := 8.0) -> void:
	var caller := get_stack().slice(1,2)
	var end := Time.get_ticks_msec() + seconds * 1000
	while Time.get_ticks_msec() < end:
		if what.call(): return
		await process_frame
	assert(false, "Waited too long at " + str(caller))

func say(text: String, kind := "") -> void:
	heard.clear()
	mac.headline(text, [], "", "", "", kind)
	speech.speak(text, true)

func connect_phone() -> void:
	phone.lost()
	phone.token = "a".repeat(64)
	phone.pem = mac.pem
	phone.retry = 0
	await until(func(): return mac.mirror and phone.state == "watching")

func touch(at: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.pressed = down
		event.position = at
		root.push_input(event, true)

# How far the camera looks down on the wings, in degrees. Level flight has about 15 to 25.
func wings_seen() -> float:
	var star = phone.view.star
	return rad_to_deg(asin((phone.view.eye.global_position - star.global_position).normalized().dot(star.global_basis.y.normalized())))

# What Godot makes of a tap for the scene.
func click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.device = InputEvent.DEVICE_ID_EMULATION
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e, true)

func finger(index: int, at: Vector2, down: bool, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = at
	e.pressed = down
	e.canceled = canceled
	root.push_input(e, true)

func drag(index: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = at
	root.push_input(e, true)

# Advance the controls without automatic travel to measure just the manual turn.
func hold(frames: int) -> void:
	for i in frames: phone.flight_controls.step(phone, 1.0 / 30)

func gestures() -> void:
	var eye = phone.view.eye
	var start := Vector2(500, 500)
	var earth = phone.view.earth
	var distance: float = phone.view.star.s
	var initial: Vector3 = earth.frame(distance).x
	var normal: Vector3 = earth.at(distance).normalized()
	var air = phone.view.live
	air.balloon(10, phone.view.star)
	var offset: Vector3 = earth.frame(distance).inverse() * air.balloons[0].node.position
	var heading := func(): return rad_to_deg(initial.signed_angle_to(earth.frame(distance).x, normal))
	var controls = phone.flight_controls
	var star = phone.view.star
	finger(0, start, true)
	drag(0, start + Vector2(20, 20))
	hold(15)
	assert(star.stick == Vector2.ZERO and absf(heading.call()) < 0.01)
	# Halfway between the dead zone and the full 200, then all the way, for half a second each.
	drag(0, start + Vector2(-108, 108))
	hold(15)
	# The roll builds before the turn. A half-stick climb spends a little speed.
	assert(heading.call() > 6.0 and heading.call() < 8.0 and absf(controls.lift - 1.70) < 0.05)
	phone.peek = Time.get_ticks_msec() + 5000
	drag(0, start + Vector2(-200, 200))
	hold(15)
	assert(absf(heading.call() - 26.6) < 0.5 and absf(controls.lift - 4.81) < 0.1)
	assert(controls.stick == Vector2(-1, 1) and star.lift >= controls.lift and phone.peek == 0)
	assert(star.stick.x == -1.0 and star.stick.y == 1.0)
	# The wings and the nose follow, and the climb costs speed.
	var level: float = star.off.y
	for i in 15: star.step(1.0 / 30, 1.0, false, null, star.Modes.FLY)
	assert(star.bank < -0.6 and star.off.y > level + 1.0 and phone.view.flight_speed < 0.85)
	assert((-star.basis.z).dot(star.position.normalized()) > 0.1) # Only a little, as it looks nose-up already.
	distance = star.s; initial = earth.frame(distance).x; normal = earth.at(distance).normalized()
	offset = earth.frame(distance).inverse() * air.balloons[0].node.position
	# Past the end the neutral point comes along, so a turn back works at once.
	drag(0, start + Vector2(-500, 200))
	drag(0, start - Vector2(200, 0))
	hold(15)
	assert(star.stick.x > 0.4 and star.stick.y == 0.0 and heading.call() > 5.0)
	# A held climb reaches the ceiling with the nose up. Release holds the course.
	drag(0, start + Vector2(-300, 500))
	hold(270)
	var crest: float = controls.lift
	assert(crest == 20.0 and phone.view.flight_speed > 0.7 and phone.view.flight_speed < 0.9)
	assert(controls.stick.y == 1.0 and star.stick.y == 1.0)
	finger(0, start + Vector2(-300, 500), false)
	var held: float = heading.call()
	hold(30)
	assert(star.stick == Vector2.ZERO and absf(heading.call() - held) < 0.05 and absf(controls.lift - (crest - 1.5)) < 0.01)
	finger(0, start, true)
	drag(0, start + Vector2.UP * 200)
	hold(270)
	var bottom := clampf(controls.keep_clear(star, earth), -22.0, 0.0)
	assert(is_equal_approx(controls.lift, bottom) and phone.view.flight_speed == 2.0)
	finger(0, start + Vector2.UP * 200, false, true)
	hold(15 * 30)
	assert(star.stick == Vector2.ZERO and is_zero_approx(star.lift) and phone.view.flight_speed == 1.0) # Level again.
	# A hard level turn costs a little speed.
	finger(0, start, true)
	drag(0, start + Vector2(200, 0))
	hold(30)
	assert(star.stick == Vector2(1, 0) and absf(phone.view.flight_speed - 0.95) < 0.01 and not eye.moved)
	finger(0, start + Vector2(200, 0), false)
	hold(1)
	held = heading.call()
	assert(not eye.moved)
	assert(earth.stops[0] == air.balloons[0].node.position)
	assert(offset.distance_to(earth.frame(distance).inverse() * earth.stops[0]) < 0.01)
	air.remove_balloon(0)
	var before: Vector3 = eye.view
	finger(0, Vector2(400,500), true)
	finger(1, Vector2(600,500), true)
	drag(0, Vector2(500,500))
	drag(1, Vector2(700,500))
	await process_frame
	assert(eye.moved and eye.want.x < before.x and is_equal_approx(eye.want.z, before.z))
	drag(0, Vector2(400,500))
	drag(1, Vector2(800,500))
	finger(1, Vector2(800,500), false)
	drag(0, Vector2(400,100))
	hold(15)
	finger(0, Vector2(400,100), false)
	assert(eye.want.z < before.z and absf(heading.call() - held) < 0.05 and controls.lift == 0.0)
	eye.home()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--history-home="): reader.store_home = arg.trim_prefix("--history-home=")
	assert(reader.store_home.is_absolute_path())
	root.add_child(reader)
	settings = load("res://common/settings.gd").new(reader.store_home, reader.uid)
	speech = load("res://common/speech.gd").new()
	root.add_child(speech)
	speech.configure(reader)
	speech.kokoro.line_sound.connect(func(bytes): heard.append_array(bytes))
	mac.key = mac.crypto.generate_rsa(2048)
	mac.cert = mac.crypto.generate_self_signed_certificate(mac.key, "CN=peekpal.local,O=PeekPal,C=CA")
	var pair = load("res://common/iphone/pairing.gd").new(reader.store_home, reader.uid)
	assert(pair.remember(true, mac.key, mac.cert.save_to_string(), "a".repeat(64).sha256_text()))
	mac.attach(reader)
	assert(mac.enabled and mac.problem == "")
	assert(mac.server.is_listening(), "Saved sharing must start before the first history scan")
	# Previous versions saved per-phone mutes. Playback now belongs to the viewer.
	settings.chosen.merge({"phone_muted":true, "phone_voice_muted":true})
	mac.bind_audio(settings, speech)
	root.add_child(mac)
	mac.status("watching", 1)
	phone = Phone.new()
	phone.retry = Time.get_ticks_msec() + 60000 # Not before it has the pairing.
	root.add_child(phone)
	var bar = phone.status_bar
	assert(not bar.live.visible and phone.project_name == "")
	var marks = phone.view.cities
	assert(marks.SIZE * marks.scale.y >= phone.view.foot.get_theme_font_size("font_size"))
	await until(func(): return phone.is_processing() and mac.address != "")
	if OS.get_environment("PHONE_MODE") == "background":
		await background()
		return
	if OS.get_environment("PHONE_MODE") == "current":
		click(Vector2(400, 350))
		await until(func(): return phone.go_home.visible and phone.view.music.volume_linear > 0 and phone.view.music.playing)
		assert(phone.go_home.disabled and phone.gauges.visible and not bar.live.visible)
		# A dive speeds the plane up, with wind and trails. A climb slows it down, and level flight is as before.
		var middle := Vector2(1300, 500)
		finger(0, middle, true)
		drag(0, middle + Vector2.UP * 200)
		await until(func(): return phone.view.flight_speed == 2.0 and phone.view.star.speed > 7.0)
		assert(phone.view.music.pitch_scale == 1.0)
		await until(func(): return phone.view.wind.visible and phone.view.wind.multimesh.visible_instance_count == 20 and phone.view.star.tips[0][-1][1].a > 0.7)
		# Pull up from the full dive, even when the plane reaches top speed first.
		await create_timer(1.5).timeout
		drag(0, middle + Vector2.DOWN * 200)
		await until(func(): return phone.view.flight_speed < 0.95 and phone.view.star.speed < 3.9)
		assert(wings_seen() < 40.0) # Not its whole back.
		finger(0, middle + Vector2.DOWN * 200, false)
		await until(func(): return phone.view.flight_speed == 1.0 and absf(phone.view.star.speed - 4.0) < 0.2)
		assert(not phone.view.wind.visible)
		# After a fast pull-up the plane may still be descending at cruise speed.
		# Let it recover its usual height before measuring the next climb.
		await until(func(): return phone.flight_controls.lift == 0.0 and absf(phone.view.star.rise) < 0.05)
		await gestures()
		phone.peek = 0
	await connect_phone()
	if OS.get_environment("PHONE_MODE") == "legacy":
		say("Nothing for an old phone.")
		await until(func(): return speech.kokoro.complete)
		assert(not mac.local_controls and mac.waiting.is_empty() and not mac.line_sent)
		await until(func(): return not phone.view.live.heads.is_empty())
		assert(phone.state == "watching" and not phone.voice.opened and phone.project_name == "")
		quit()
		return
	assert(mac.local_controls and phone.can_request_voice)
	await until(func(): return phone.view.act.status.text == "peekpal")
	assert(phone.project_name == "peekpal" and phone.view.act.status.material.get_shader_parameter("sweep") == 1.0)

	# The bottom line names the track that plays on the phone, also after a change of track.
	var music = phone.view.music
	for i in 2:
		await until(func(): return bar.track.is_visible_in_tree() and bar.track.text == music.track_caption(music.current))
		assert(bar.badge.text == "Wi-Fi" and bar.badge.is_visible_in_tree() and phone.view.foot.text == phone.view.flight_note())
		assert(bar.track.get_theme_font_size("font_size") == 32)
		if i == 0:
			var was: int = music.current
			music.remaining[music.IDLE] = 0.0
			await until(func(): return music.current != was)

	# A touch and its emulated click skip just one genre without steering or showing the sky controls.
	var next: int = music.SETS[music.get_script().queue.back()][music.IDLE]
	var genre: Vector2 = bar.track.get_global_rect().get_center()
	finger(0, genre, true)
	assert(phone.flight_controls.fingers.is_empty())
	click(genre)
	finger(0, genre, false)
	await until(func(): return music.current == next and bar.track.text == music.track_caption(next))
	assert(not phone.go_home.visible)

	# The same cost as on the Mac, for both agents. A model without a price has none.
	for app in ["codex", "claude"]:
		for cost in [[1.25, "≈ $1.25"], [null, "cost unavailable"]]:
			var turn := "%s %s" % [app, cost[1]]
			mac.forward("turn.started", {"app":app, "turn":turn})
			mac.forward("model.replied", {"app":app, "turn":turn, "total":{"elapsedMs":1000, "costUsd":cost[0],
				"tokens":{"input":900, "output":100, "cacheRead":0, "cacheWrite":0, "thinking":0}}})
			await until(func(): return phone.view.act.meter.text.ends_with(cost[1]))
			var line = phone.view.act.status
			assert(line.text.begins_with("peekpal · " + app.capitalize() + " is "))
			assert(line.material.get_shader_parameter("sweep") == 1.0)
			assert(line.get_minimum_size().x * line.scale.x <= phone.view.act.header_room + 0.1)
			var question := {"app":app,"turn":turn,"text":"Never send this"}
			mac.forward("question.asked", question)
			await until(func(): return not phone.view.act.questions.is_empty())
			var mark: Dictionary = phone.view.act.questions.values()[0]
			assert(mark.size() == 2 and mark.app == app and mark.turn != turn)
			assert(phone.view.pilot(mark.turn).question.visible)
			mac.forward("turn.finished", {"app":app, "turn":turn, "outcome":"completed"})
			await until(func(): return phone.view.act.turns.is_empty() and phone.view.act.status.text == "peekpal")
			assert(phone.view.pilot(mark.turn).question.visible)
			if app == "codex" and cost[0] == null:
				await connect_phone()
				await until(func(): return not phone.view.act.questions.is_empty())
				assert(phone.view.act.turns.is_empty())
			mac.forward("question.cleared", question)
			await until(func(): return phone.view.act.questions.is_empty())
			assert(phone.view.act.turns.is_empty() and not mac.filter.turns.has(turn))

	# Opened again, the phone starts with a plane in the color of the agent that worked last.
	for app in ["codex", "claude"]:
		mac.forward("turn.started", {"app":app, "turn":"last " + app})
		await until(func(): return phone.view.first == app)
		mac.forward("turn.finished", {"app":app, "turn":"last " + app, "outcome":"completed"})
		await until(func(): return phone.view.act.turns.is_empty())
		var again := Phone.new()
		again.retry = Time.get_ticks_msec() + 60000
		root.add_child(again)
		assert(again.view.star.app == app and again.view.star.tint == again.view.TINT[app])
		again.free()

	# Work that began and ended while the phone was away. The other plane flies in to lead, and none changes its color.
	for app in ["codex", "claude", "codex", "claude"]:
		await until(func(): return phone.view.planes.all(func(p): return p == phone.view.star or not p.visible))
		phone.lost()
		phone.retry = Time.get_ticks_msec() + 60000
		await until(func(): return not mac.paired)
		mac.forward("turn.started", {"app":app, "turn":"away " + app})
		mac.forward("turn.finished", {"app":app, "turn":"away " + app, "outcome":"completed"})
		var before = phone.view.star
		var paint = before.app
		await connect_phone()
		await until(func(): return phone.view.first == app and phone.view.star.app == app and phone.view.star.here >= 0.95)
		assert(before.app == paint and phone.view.act.turns.is_empty() and FileAccess.get_file_as_string(phone.AGENT) == app)
		assert(phone.view.star == before or paint != app)
	# Work that still runs shows at once, with its age, and leads although the other agent worked before.
	for app in ["codex", "claude"]:
		phone.lost()
		phone.retry = Time.get_ticks_msec() + 60000
		await until(func(): return not mac.paired)
		mac.forward("turn.started", {"app":app, "turn":"long " + app, "total":{"elapsedMs":60000}})
		await connect_phone()
		await until(func(): return phone.view.act.turns.size() == 1)
		var turn: Dictionary = phone.view.act.turns.values()[0]
		assert(turn.app == app and phone.view.act.clock - turn.since >= 60.0 and phone.view.act.clock - turn.since < 75.0)
		await until(func(): return phone.view.star.app == app and phone.view.star.turn != null)
		mac.forward("turn.finished", {"app":app, "turn":"long " + app, "outcome":"completed"})
		await until(func(): return phone.view.act.turns.is_empty())
		assert(mac.running.is_empty())
	await until(func(): return phone.view.planes.all(func(p): return p == phone.view.star or not p.visible))

	# The same plane keeps its paint through idle headlines and a reconnect.
	var original = phone.view.star
	var color = original.app
	var next_agent := "claude" if color == "codex" else "codex"
	var remembered = phone.view.first
	mac.headline("Idle headline", [], next_agent, "", "All tests are complete.")
	await until(func(): return phone.view.live.heads.any(func(h): return h.name == "Idle headline"))
	assert(phone.view.star == original and original.app == color and phone.view.first == remembered)
	await connect_phone()
	await until(func(): return phone.view.live.heads.any(func(h): return h.name == "Idle headline"))
	assert(phone.view.star == original and original.app == color and phone.view.first == remembered)
	await until(func(): return phone.view.live.heads.size() == 1 and phone.view.live.heads[-1].age > 0.6)
	var card = phone.view.live.heads[-1]
	assert(phone.view.original == "All tests are complete.")
	for showing in [false, true]:
		click(phone.view.eye.unproject_position(card.root.global_position))
		assert(card.words.visible == showing and phone.view.original == mac.snapshot.original)
	mac.forward("turn.started", {"app":next_agent, "turn":"busy"})
	await until(func(): return not phone.view.act.turns.is_empty())
	var incoming = phone.view.pilot(phone.view.act.turns.keys()[0])
	assert(incoming != original and phone.view.star == original and incoming.visible)
	await until(func(): return phone.view.star == incoming)
	assert(incoming.app == next_agent and original.visible and original.app == color)
	assert(music.target == music.WORKING) # Two visible planes, only one active turn.
	mac.headline("Said by the other", [], color)
	await until(func(): return phone.view.live.heads.any(func(h): return h.name == "Said by the other"))
	assert(phone.view.star == incoming and incoming.app == next_agent)
	await until(func(): return not original.visible)
	# A tap on another working plane follows it through a stunt, and the lead before it stays in the formation.
	mac.forward("turn.started", {"app":color, "turn":"second"})
	await until(func(): return phone.view.act.turns.size() == 2 and phone.view.planes.any(func(p): return p != incoming and p.turn != null and p.here == 1.0))
	assert(music.target == music.AIRSHOW and not phone.view.airshow)
	var wing = phone.view.planes.filter(func(p): return p != incoming and p.turn != null)[0]
	assert(phone.view.star == incoming)
	await until(func(): return incoming.stunt == "" and wing.stunt == "" and wing.pending == "" and absf(wing.s - phone.view.star.s) > 3.0)
	click(phone.view.eye.unproject_position(wing.body.global_position))
	await until(func(): return phone.view.star == wing, 1.0)
	assert((wing.requested or wing.stunt != "") and incoming.place != Vector3.ZERO and wing.place == Vector3.ZERO)
	await until(func(): return wing.stunt != "", 1.0)
	await create_timer(3.0).timeout
	assert(phone.view.star == wing and incoming.visible and incoming.turn != null)
	mac.forward("turn.finished", {"app":color, "turn":"second", "outcome":"completed"})
	await until(func(): return phone.view.star == incoming)
	assert(music.target == music.WORKING)
	mac.forward("turn.finished", {"app":next_agent, "turn":"busy", "outcome":"completed"})
	phone.peek = 0
	await until(func(): return phone.view.act.turns.is_empty() and music.target == music.IDLE)
	mac.headline("", [])

	# Fly home is there after a tap. It goes to the city picked on the Mac, or that of its time zone, and on again.
	assert(not phone.go_home.visible)
	assert(bar.offset_right == -160 and bar.track.autowrap_mode == TextServer.AUTOWRAP_OFF)
	settings.write("city", "Montreal, Canada")
	settings.write("home", "city")
	phone.peek = Time.get_ticks_msec() + 5000
	await until(func(): return phone.go_home.visible and phone.go_home.tooltip_text == "Fly home" and phone.view.city.given == ["Montreal", 45.5, -73.6])
	var home_sound = phone.view.cues.players.home
	phone.go_home.pressed.emit()
	assert(home_sound.playing)
	home_sound.stop()
	await until(func(): return phone.view.city.label == "Montreal" and phone.view.foot.text.contains("Flying home to Montreal"))
	assert(bar.get_global_rect().end.x <= phone.go_home.get_global_rect().position.x)
	var saved_position = phone.view.star.position
	phone.view.star.position = phone.view.earth.spot(51, -110) * 239
	phone.view.sample_country()
	phone.view.sample_country()
	assert(phone.route.text == "Wi-Fi" and phone.route.is_visible_in_tree())
	phone.show_status(bar.live.visible)
	assert(phone.view.foot.text == "Over Canada  ·  Flying home to Montreal")
	assert(bar.track.get_global_rect().end.x <= phone.view.foot.get_global_rect().position.x)
	phone.view.star.position = saved_position
	assert(phone.go_home.tooltip_text == "Fly freely" and phone.view.city.target != Vector3.ZERO)
	await until(func(): return phone.view.star.stunt == "victory_roll")
	assert(phone.view.earth.city == Vector3.ZERO)
	await until(func(): return phone.view.earth.city == phone.view.city.target)
	assert(phone.view.star.stunt == "victory_roll" and phone.view.star.elapsed >= 1.8 and phone.view.star.elapsed < 2.1)
	await until(func(): return phone.view.star.stunt == "")
	var City = load("res://plane/city.gd")
	var near: Array = City.zone_city(City.system_zone())
	settings.write("home", "zone")
	# The numbers lose their last digits on the way.
	await until(func(): return phone.view.city.given.slice(0, 1) == near.slice(0, 1))
	for i in range(1, near.size()): assert(absf(phone.view.city.given[i] - near[i]) < 0.001)
	if not near.is_empty(): await until(func(): return phone.view.city.label == near[0] and phone.view.homing)
	for bad in [null, "Rome", ["Rome", 95.0, 0.0], ["", 1.0, 1.0], ["Rome", "x", 1.0]]: assert(not City.valid(bad))
	if phone.view.homing: phone.go_home.pressed.emit()
	await until(func(): return not phone.view.homing and not phone.view.foot.text.contains("home"))
	assert(not home_sound.playing)
	# Cancel during the departure roll. Level out without starting the route.
	phone.view.city.given = ["Montreal", 45.5, -73.6]
	phone.go_home.pressed.emit()
	assert(home_sound.playing)
	await until(func(): return phone.view.foot.text.contains("Flying home to Montreal"))
	await until(func(): return phone.view.star.stunt == "victory_roll")
	finger(0, Vector2(500, 500), true)
	drag(0, Vector2(510, 700))
	await until(func(): return phone.view.star.lift > 1.0)
	assert(phone.view.homing)
	drag(0, Vector2(740, 500))
	await until(func(): return not phone.view.homing)
	finger(0, Vector2(740, 500), false)
	await until(func(): return phone.view.star.stunt == "")
	assert(phone.view.earth.city == Vector3.ZERO and not phone.view.homing)
	assert(phone.go_home.tooltip_text == "Fly home" and not phone.view.foot.text.contains("city") and not phone.view.foot.text.contains("home"))
	phone.view.city.given = []
	phone.view.city.zone = "UTC"
	phone.view.city.reset()
	await process_frame
	phone.go_home.pressed.emit()
	await until(func(): return not phone.view.homing and phone.view.foot.text.contains("cannot find your city"))
	settings.write("city", "Montreal, Canada")
	settings.write("home", "city")
	await until(func(): return phone.view.city.label == "Montreal" and not phone.view.foot.text.contains("cannot find your city"), 3.0)
	assert(not phone.view.homing)
	phone.peek = 0
	await until(func(): return not phone.go_home.visible)
	phone.view.city.zone = ""

	# A commit and a new message sound on the phone too. A turn that was already running does not.
	var cues := []
	var hear := func(kind): cues.append(kind)
	phone.view.heard.connect(hear)
	var total := {"elapsedMs":9000, "tools":{"finished":0}}
	mac.forward("turn.started", {"app":"codex", "turn":"resumed", "total":total})
	mac.forward("turn.finished", {"app":"codex", "turn":"resumed", "outcome":"completed", "total":total})
	mac.forward("turn.started", {"app":"codex", "turn":"sounds"})
	mac.forward("git.changed", {"commits":1, "committed":{"files":1,"added":2,"deleted":0}})
	await until(func(): return cues.has("commit"))
	assert(cues == ["message", "commit"])
	mac.forward("turn.finished", {"app":"codex", "turn":"sounds", "outcome":"completed", "total":total})
	await until(func(): return phone.view.act.turns.is_empty())
	phone.view.heard.disconnect(hear)

	var tap := func(at: Vector2, twice := false, drift := Vector2.ZERO):
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.device = InputEvent.DEVICE_ID_EMULATION
			e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.double_click = twice and down
			e.position = at if down else at + drift
			e.global_position = e.position
			root.push_input(e, true)
	phone.peek = Time.get_ticks_msec() + 5000
	await until(func(): return phone.gauges.is_visible_in_tree())
	# A tap on the sky only shows the buttons. The instruments have their own, and the next tap hides everything.
	var blank := Vector2(280, 380)
	var hud = phone.view.instruments
	assert(not hud.on)
	phone.gauges.pressed.emit()
	await until(func(): return hud.is_visible_in_tree() and phone.gauges.visible)
	tap.call(blank, false, Vector2(80, 0))
	assert(hud.on and phone.peek > 0)
	tap.call(blank); tap.call(blank, true)
	assert(hud.on and phone.peek > 0) # A double tap has its own meaning.
	phone.view.live.take_back()
	tap.call(blank)
	await until(func(): return not hud.visible and not phone.gauges.visible and not phone.go_home.visible)
	assert(bar.is_visible_in_tree())
	tap.call(blank)
	await until(func(): return phone.gauges.visible and phone.go_home.visible)
	assert(not hud.on)
	# They leave by themselves, and the instruments stay until a tap.
	phone.gauges.pressed.emit()
	phone.peek = 1
	await until(func(): return not phone.gauges.visible and hud.visible)
	tap.call(blank)
	await until(func(): return not hud.visible)
	assert(not phone.gauges.visible)
	mac.headline("", [])
	# Dragging leaves the commit alone. A tap with a little finger drift pops it.
	var air = phone.view.live
	var marker = air.balloons[0]
	await until(func(): return marker.node.scale.x >= 0.9)
	var center = marker.bag.to_global(Vector3.UP * 3.0)
	var point = phone.view.eye.unproject_position(center)
	var pop_sound = phone.view.cues.players.pop
	tap.call(point, false, Vector2(45, 0))
	assert(air.balloons.size() == 1 and not pop_sound.playing)
	tap.call(point, false, Vector2(12, 0))
	assert(air.balloons.is_empty() and phone.view.earth.stops.is_empty())
	assert(pop_sound.playing and pop_sound.volume_linear > 0.0)
	tap.call(point, true) # The first tap removed the balloon. The second must not count as sky.
	assert(air.gift.is_empty())
	assert(air.get_children().any(func(n): return n is CPUParticles3D and n.emitting and n.global_position.is_equal_approx(center)))

	# Two taps on the sky bring a balloon. A tap on it tells what is not committed yet, with the last file if tool labels show.
	var sky := Vector2(420, 300)
	var ToolLabel = load("res://common/tool_label.gd")
	reader.labels = true; ToolLabel.on = true
	mac.forward("turn.started", {"app":"claude", "turn":"edits"})
	mac.forward("tool.started", {"app":"claude", "turn":"edits", "tool":"e", "kind":"edit", "label":"wings.gd"})
	await until(func(): return phone.view.last_edit == "wings.gd")
	mac.forward("turn.finished", {"app":"claude", "turn":"edits", "outcome":"completed"})
	await until(func(): return phone.view.act.turns.is_empty())
	tap.call(sky)
	assert(air.gift.is_empty())
	for one in [[{"uncommitted":{"files":3,"added":120,"deleted":45},"untracked":2,"path":"private","worktrees":2,"branch":"main"}, "main · 2 worktrees\n3 files +120 −45  ·  2 new\nlast edit wings.gd"],
			[{"uncommitted":{"files":0,"added":0,"deleted":0},"untracked":0}, "all committed"], [{}, "no Git here"]]:
		reader.now = one[0]
		phone.view.eye.turn(Vector2(20, 0))
		tap.call(sky)
		tap.call(sky, true)
		assert(not phone.view.eye.moved) # Two taps also bring the camera back here.
		assert(not air.gift.is_empty() and air.gift.words == null)
		await until(func(): return air.gift.text == one[1])
		assert(air.gift.size == (0.52 if one[0].get("uncommitted", {}).get("added", 0) == 120 else 0.4))
		var gift_at = phone.view.eye.unproject_position(air.gift.node.global_position + air.gift.node.global_basis.y * 1.8 * air.gift.size)
		tap.call(gift_at, false, Vector2(45, 0))
		assert(air.gift.words == null)
		tap.call(gift_at, false, Vector2(12, 0))
		assert(air.gift.words != null and air.gift.words.text == one[1] and not air.gift.has("panel"))
	assert(phone.state == "watching" and mac.paired)
	air.gift.left = 0.0
	await until(func(): return air.gift.is_empty())
	ToolLabel.on = false; reader.labels = false
	# A Mac that cannot count is never asked. It would hang up.
	phone.can_count = false
	tap.call(sky, true)
	assert(air.gift.is_empty())

	# A tap names its stunt right above the plane, and so does one kept for after it. A stunt for work has no name.
	var star = phone.view.star
	var named = func(): return star.get_children().filter(func(n): return n.has_meta("cue") and not n.is_queued_for_deletion()).map(func(n): return n.text)
	await until(func(): return star.stunt == "" and star.pending == "" and star.here == 1.0 and named.call().is_empty(), 12.0)
	cues.clear()
	phone.view.heard.connect(hear)
	var plane_at = phone.view.eye.unproject_position(star.body.global_position)
	tap.call(plane_at)
	await until(func(): return star.stunt != "")
	phone.view.eye.turn(Vector2(10, 0))
	tap.call(plane_at, true)
	assert(phone.view.eye.moved and star.requested) # The quick second tap keeps one more.
	star.requested = false
	phone.view.eye.home()
	assert(cues == ["whoosh"] and phone.view.cues.players.whoosh.playing)
	assert(named.call() == [star.stunt.replace("_", " ") + "!"])
	var label = star.get_children().filter(func(n): return n.has_meta("cue") and not n.is_queued_for_deletion())[0]
	for i in 30:
		await process_frame
		label._process(0.0) # It follows the plane off its path, and never turns upside down.
		var above: float = (label.global_position - star.body.global_position).dot(label.global_basis.y.normalized())
		var lift: float = label.lift * star.global_basis.get_scale().x
		assert(absf(above - lift) < 0.001, "%.6f instead of %.6f" % [above, lift])
		assert(absf(label.lean) <= 1.1)
	var first: String = star.stunt
	star.requested = true
	await until(func(): return star.stunt not in ["", first])
	assert(cues == ["whoosh", "whoosh"] and phone.view.cues.players.whoosh.playing)
	assert(is_equal_approx(phone.view.cues.players.whoosh.pitch_scale, pow(2.0, 1.0 / 6.0)))
	assert(star.combo == 2 and star.stunt in star.Stunts.TWISTS)
	assert(named.call() == [star.stunt.replace("_", " ") + " ×2"])
	await until(func(): return star.stunt == "" and named.call().is_empty())
	assert(cues == ["whoosh", "whoosh"])
	star.cooldown = 0.0
	star.perform("barrel")
	await until(func(): return star.stunt == "barrel")
	assert(named.call().is_empty())
	await until(func(): return star.stunt == "")
	assert(cues == ["whoosh", "whoosh"])
	phone.view.heard.disconnect(hear)

	# A new phone asks for speech at its own default level even with the Mac muted.
	speech.set_muted(true)
	assert(mac.listening and is_equal_approx(phone.voice.level, 0.4))
	phone.panel.sync()
	# Echo and reminders use the same progress event and voice frames.
	for title in ["Roger. You want the logs checked.", "You have 2 uncommitted files."]:
		var kind := "user" if title.begins_with("Roger") else "notice"
		say(title, kind)
		await until(func(): return phone.voice.complete)
		assert(phone.view.live.heads[-1]["receipt" if kind == "user" else "notice"])
		assert(phone.voice.sound == heard and heard.size() == 96000)
		assert(phone.view.live.heads[-1].name == title and phone.view.original == "")
		speech.cancel()
		await until(func(): return not phone.voice.opened)
	say("Long phone only.")
	await until(func(): return phone.voice.started)
	assert(speech.kokoro.volume_linear == 0.0 and is_equal_approx(phone.voice.volume_linear, 0.4))
	phone.panel.sliders.voice.value = 0
	await until(func(): return not mac.listening and not speech.kokoro.on and not phone.voice.opened)
	assert(mac.waiting.is_empty() and not mac.line_open)
	say("Nobody listening.")
	assert(not speech.kokoro.on and not mac.line_sent)
	phone.panel.sliders.voice.value = 100
	await until(func(): return mac.listening)
	assert(not speech.kokoro.on)
	speech.set_muted(false)
	# The same sound on both, at about the same time.
	say("One line.")
	await until(func(): return speech.kokoro.started)
	var at := Time.get_ticks_msec()
	await until(func(): return phone.voice.started)
	print("Phone started after ", Time.get_ticks_msec() - at, " ms")
	assert(Time.get_ticks_msec() - at < 500)
	await until(func(): return phone.voice.complete)
	assert(phone.voice.sound == heard and heard.size() == 96000)
	await until(func(): return not phone.voice.opened and speech.kokoro.saying == 0)

	# A long line leaves room for headlines, and a newer one replaces it.
	say("Long line.")
	await until(func(): return phone.voice.started)
	mac.send_event("progress", {"text":"Beside the sound", "points":[]})
	await until(func(): return phone.view.live.heads.any(func(h): return h.name == "Beside the sound"), 2.0)
	say("Newer line.")
	await until(func(): return phone.voice.complete and phone.voice.sound.size() == 96000)
	assert(phone.voice.sound == heard)

	# The Mac has finished, the phone has not: a cleared headline still stops it.
	await until(func(): return speech.kokoro.saying == 0)
	phone.voice.begin(24000)
	phone.voice.sound.resize(96000)
	assert(mac.line_sent)
	mac.headline("", [])
	speech.cancel()
	await until(func(): return not phone.voice.opened)

	# Local volume and mutes on either end leave the other viewer alone.
	speech.set_muted(true)
	say("Long and muted.")
	await until(func(): return phone.voice.started and speech.kokoro.started)
	assert(speech.kokoro.volume_linear == 0.0 and phone.voice.volume_linear == 1.0 and phone.settings.gain("music") > 0.0)
	speech.set_muted(false)
	phone.panel.sync()
	phone.panel.sliders.voice.value = 0
	assert(phone.voice.volume_linear == 0.0 and speech.kokoro.volume_linear == 1.0)
	await until(func(): return not mac.listening and not phone.voice.opened)
	assert(speech.kokoro.playing and phone.settings.gain("music") > 0.0)
	phone.panel.sliders.voice.value = 50
	await until(func(): return mac.listening)
	say("Long after opting back in.")
	await until(func(): return phone.voice.started)
	phone.panel.sliders.music.value = 0
	await until(func(): return bar.live.visible and not bar.track.visible)
	assert(is_equal_approx(phone.voice.volume_linear, 0.5) and phone.voice.playing and settings.gain("music") > 0.0)
	phone.panel.sliders.music.value = 40
	settings.set_main(0)
	settings.write("voice", 0)
	# Even an old Mac's bundled audio packet cannot overwrite any local level.
	var legacy := {"enabled":false, "main":0, "music":0, "effects":0, "voice":0, "muted":true, "changes":true}
	mac.socket.send_text("audio " + JSON.stringify(legacy))
	await create_timer(0.3).timeout
	assert(is_equal_approx(phone.settings.gain("music"), 0.4) and is_equal_approx(phone.voice.volume_linear, 0.5))
	assert(is_equal_approx(phone.settings.gain("effects"), 0.4) and mac.listening)
	settings.set_main(40)
	settings.write("voice", 100)
	speech.cancel()
	await until(func(): return not phone.voice.opened)

	# Only what the phone shows, only live, and only while the source is watching.
	mac.headline("Shown.", [])
	for other in [["Something else.", true], ["Shown.", false]]:
		speech.speak(other[0], other[1])
		await until(func(): return speech.kokoro.complete)
		assert(mac.waiting.is_empty() and not mac.line_sent and not phone.voice.opened)
		speech.cancel()
	say("Long and interrupted.")
	await until(func(): return phone.voice.started)
	mac.status("waiting", 0)
	await until(func(): return phone.state == "waiting" and not phone.voice.opened and not bar.live.visible)
	assert(phone.view.foot.text == "Connected · Waiting for activity")
	assert(phone.view.act.status.text == "peekpal")
	await create_timer(0.3).timeout
	assert(mac.waiting.is_empty() and phone.state == "waiting" and mac.paired)
	mac.status("watching", 1)
	await until(func(): return phone.state == "watching")
	say("Long and reset.")
	await until(func(): return phone.voice.started)
	mac.reset()
	await until(func(): return not phone.voice.opened)

	# A new connection gets nothing of the old line.
	await create_timer(0.2).timeout
	say("Long and cut off.")
	await until(func(): return phone.voice.started)
	speech.set_muted(true)
	phone.lost()
	await until(func(): return not mac.paired and not speech.kokoro.on)
	assert(not mac.listening and not phone.voice.opened and mac.waiting.is_empty() and not mac.line_open)
	await connect_phone()
	await until(func(): return mac.listening)
	speech.set_muted(false)
	await create_timer(0.5).timeout
	assert(not phone.voice.opened and phone.voice.sound.is_empty())
	say("Fresh line.")
	await until(func(): return phone.voice.complete)
	assert(phone.voice.sound == heard)

	# A phone that reads slowly: the voice waits, the connection stays, and headlines still fit.
	phone.set_process(false)
	say("Long and slow.")
	await until(func(): return speech.kokoro.complete)
	for i in 20: mac.send_event("progress", {"text":"While slow %d" % i, "points":[]})
	await create_timer(1.0).timeout
	assert(mac.paired and not mac.waiting.is_empty())
	print("Waiting in the socket ", mac.socket.get_current_outbound_buffered_amount())
	phone.set_process(true)
	await until(func(): return phone.voice.complete and phone.voice.sound.size() == heard.size())
	assert(mac.paired and heard.size() == 1440000)

	# Sound that makes no sense ends the connection. Sound without a line does not.
	say("Final.")
	speech.cancel()
	await create_timer(0.3).timeout
	mac.socket.send(PackedByteArray([1, 0]))
	await create_timer(0.3).timeout
	assert(phone.state == "watching" and phone.voice.sound.is_empty())
	mac.socket.send(PackedByteArray([1, 0, 1]))
	await until(func(): return phone.state == "")
	await offline_flight()
	print("Phone voice passed")
	quit()

func offline_flight() -> void:
	settings.write("city", "Toronto, Canada")
	settings.write("home", "city")
	settings.write("music", 65)
	await connect_phone()
	phone.cache = reader.store_home.path_join("phone.json")
	assert(phone.save_pair())
	await until(func(): return phone.view.city.given == ["Toronto", 43.6, -79.4])
	# A city update after pairing saves the offline flight. Mac volume changes no longer do.
	settings.write("city", "Montreal, Canada")
	await until(func(): return phone.view.city.given == ["Montreal", 45.5, -73.6])
	var saved = JSON.parse_string(FileAccess.get_file_as_string(phone.cache + ".flight"))
	assert(saved.size() == 2 and saved.has("pair") and saved.has("home"))
	assert(is_equal_approx(phone.settings.gain("music"), 0.4))
	phone.peek = Time.get_ticks_msec() + 5000
	await until(func(): return phone.go_home.visible and not phone.go_home.disabled)
	phone.lost()
	assert(not phone.status_bar.live.visible and not phone.voice.opened)
	assert(phone.project_name == "" and phone.view.act.idle_project == "")
	await until(func(): return phone.go_home.visible and not mac.paired)
	touch(phone.go_home.get_global_rect().get_center())
	await until(func(): return phone.view.star.stunt == "victory_roll")
	phone.lost()
	assert(phone.view.homing and phone.view.city.label == "Montreal" and phone.view.music.volume_linear > 0)
	touch(phone.go_home.get_global_rect().get_center())
	assert(not phone.view.homing)
	phone.panel.sliders.music.value = 0
	phone.save_sound()
	await until(func(): return phone.state == "watching" and phone.settings.gain("music") == 0)
	var path: String = phone.cache
	phone.lost()
	phone.free()
	phone = Phone.new()
	phone.retry = Time.get_ticks_msec() + 60000
	root.add_child(phone)
	phone.cache = path
	phone.restore_sound()
	phone.restore()
	assert(phone.view.city.given[0] == "Montreal")
	assert(phone.settings.gain("music") == 0 and is_equal_approx(phone.settings.gain("effects"), 0.4))
	phone.view.city.given = []
	phone.token = "b".repeat(64)
	phone.restore_flight()
	assert(phone.view.city.given.is_empty())
	phone.restore()
	var file := FileAccess.open(path + ".flight", FileAccess.WRITE)
	file.store_string(JSON.stringify({"pair":phone.token.sha256_text(),"home":["Bad",100,0],"muted":true}))
	file.close()
	phone.restore_flight()
	assert(is_equal_approx(phone.settings.gain("effects"), 0.4) and phone.view.city.given[0] == "Montreal")
	assert(phone.listen.button_pressed) # Old levels file has no background key.
	phone.listen.button_pressed = false
	phone.forget_mac()
	assert(JSON.parse_string(FileAccess.get_file_as_string(path + ".sound")) == {"background":false})
	phone.listen.set_pressed_no_signal(true)
	phone.restore_sound()
	assert(not phone.listen.button_pressed)
	assert(phone.token == "" and phone.view.city.given.is_empty() and not FileAccess.file_exists(path + ".flight"))
	assert(phone.settings.gain("music") > 0)
	print("Offline flight passed")

# The device replaces this sink with the native extension. Read its log only after joining.
class Output extends RefCounted:
	var other_audio := false
	var calls := []
	var gains := []
	var skipped := false
	var expected_start := 0.4
	var headlines := []
	var interrupted := Semaphore.new()
	var incoming := Semaphore.new()
	var held := Semaphore.new()
	var allowed := Semaphore.new()
	var reconnecting := Semaphore.new()
	var pcm := PackedByteArray()
	var lines := 0
	var playlist := []
	var indices := []
	func play(kind, value := "", bytes := PackedByteArray()) -> String:
		if kind == "other.audio": return "yes" if other_audio else "no"
		if kind == "playing":
			if skipped:
				skipped = false
				return "skip"
			if incoming.try_wait():
				held.post()
				return "paused"
			return "" if interrupted.try_wait() else "ok"
		if kind == "rejoin": return "ok" if allowed.try_wait() else "paused"
		calls.append(kind)
		if kind == "load.music":
			playlist.append(bytes.get_string_from_utf8())
			indices.append(int(value))
		if kind == "end": return "1" if value == "foreground" else "0"
		if kind == "headline":
			headlines.append(value)
			if value == "Reconnecting…": reconnecting.post()
		if kind == "pcm":
			assert(is_equal_approx(float(value), 0.4))
			pcm.append_array(bytes)
		if kind == "voice.start":
			assert(value == "24000")
			lines += 1
		if kind == "play": assert(is_equal_approx(float(value), expected_start))
		if kind in ["play","music.gain"]: gains.append(float(value))
		return "ok"

func tap_control(at: Vector2) -> void:
	for down in [true, false]:
		finger(0, at, down)
		var e := InputEventMouseButton.new()
		e.device = InputEvent.DEVICE_ID_EMULATION
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e, true)
		await process_frame

func check_idle_music() -> void:
	var fade := preload("res://common/iphone/idle_music.gd").new()
	fade.clear_turns(0)
	assert(fade.factor(119999) == 1.0 and fade.factor(120000) == 1.0)
	assert(fade.factor(122500) == 0.75 and fade.factor(125000) == 0.5)
	assert(fade.factor(300000) == 0.5 and is_equal_approx(fade.factor(302500), 0.275))
	var one := {"turn":"1", "app":"codex"}
	var two := {"turn":"2", "app":"claude"}
	fade.direct("turn.started", one, 302500)
	assert(is_equal_approx(fade.factor(302500), 0.275))
	assert(is_equal_approx(fade.factor(305000), 0.6375) and fade.factor(307500) == 1.0)
	fade.direct("turn.started", two, 308000)
	fade.direct("turn.finished", one, 309000)
	assert(fade.factor(700000) == 1.0)
	fade.direct("turn.finished", two, 700000)
	fade.direct("question.asked", two, 800000)
	assert(fade.factor(819999) == 1.0 and is_equal_approx(fade.factor(1005000), 0.05))
	fade.direct("turn.started", two, 1005000)
	fade.begin_mirror() # Foreground reconnect two seconds into the rise.
	fade.direct("turn.started", {"turn":"3", "app":"claude"}, 1007000)
	fade.confirm_mirror(1007100)
	assert(fade.factor(1010000) == 1.0 and fade.factor(1907000) == 1.0)
	assert(fade.factor(2032000) == 0.5) # An abandoned turn expired.
	print("Idle thresholds, overlapping agents, reversal and live-turn expiry passed")

func check_watch() -> void:
	var log := []
	var card = preload("res://common/iphone/watch.gd").new()
	card.start(func(cmd, state, project, line): log.append([cmd, state, project, line]))
	card.background = true
	for source in ["codex", "claude"]:
		card.reset("Reconnecting")
		card.display("/private/project")
		card.direct("progress", {"text":"Summary", "original":"secret"})
		assert(log.back() == ["update", "Reconnecting", "", "Summary"])
		var a := {"turn":"1", "app":source, "outcome":"completed"}
		var b := {"turn":"2", "app":source, "outcome":"completed"}
		card.direct("question.asked", a)
		card.confirmed = true
		card.direct("progress", {"text":"Summary", "app":source})
		card.direct("progress", {"text":"  New\nline  ", "original":"secret", "app":source})
		card.direct("progress", {"text":"New line", "app":source})
		card.direct("progress", {"text":""})
		card.direct("question.asked", a)
		card.direct("turn.finished", a)
		card.direct("turn.started", b)
		card.direct("turn.finished", b)
		assert(card.previous[0] == "Question")
		card.direct("question.cleared", a)
		card.direct("question.asked", b)
		card.direct("turn.finished", {"app":source, "turn":"3", "outcome":"interrupted"})
	assert(log.count(["question","","",""]) == 2 and log.count(["done","","",""]) == 2)
	assert(log.filter(func(entry): return entry[0] == "message") == [["message","","","New line"], ["message","","","New line"]])
	assert(not str(log).contains("secret"))
	var listening = preload("res://common/iphone/listening.gd").new()
	listening.audio = func(_command): return "ok"
	listening.watch = card
	assert(listening.handle(null, "pong", 0))
	for boundary in ["reset", "waiting", "mixed", "unavailable"]:
		log.clear()
		assert(listening.handle(null, boundary, 1))
		assert(listening.handle(null, "watching", 2))
		card.direct("question.asked", {"turn":"1","app":"codex"})
		card.direct("turn.finished", {"turn":"2","app":"claude","outcome":"completed"})
		assert(log.count(["question","","",""]) == 1 and log.count(["done","","",""]) == 1)
		assert(card.previous == ["Question", "", ""])
	card.reset()
	log.clear()
	var flight := {"cursor":5, "crew":[], "recent":[]}
	var sample := {"ready":true, "flight":flight, "codex":{"active":0, "questions":0}, "claude":{"active":0, "questions":0}}
	sample.story = {"text":"Restored", "original":"secret"}
	card.relay(sample, true)
	card.relay(sample)
	card.waiting()
	card.relay(sample)
	sample.story.text = "Late headline"
	card.relay(sample)
	card.relay(sample)
	assert(log.filter(func(entry): return entry[0] == "message") == [["message","","","Late headline"]])
	assert(not str(log).contains("secret"))
	flight.cursor = 9
	flight.recent = [[1,"codex","question.asked","",""], [1,"codex","turn.finished","completed",""],
		[1,"codex","question.cleared","",""], [2,"claude","turn.finished","completed",""]]
	card.relay(sample)
	card.relay(sample)
	assert(log.count(["question","","",""]) == 1 and log.count(["done","","",""]) == 1)
	flight.cursor = 50
	for id in range(1,9): flight.crew.append([id,"codex",false])
	sample.codex.questions = 1
	card.relay(sample)
	assert(card.previous[0] == "Question")
	flight.cursor = 51
	flight.recent = [[9,"codex","turn.finished","completed",""]]
	sample.codex.questions = 0
	card.relay(sample)
	flight.cursor = 53
	flight.recent.append(["bad"])
	card.relay(sample)
	assert(log.count(["done","","",""]) == 1 and card.cursor == -1)
	card.end()
	assert(log.back()[0] == "end")

# Drive the iOS branch with the same callable contract as the native extension.
func check_native_music() -> void:
	var active := {}
	var loads := []
	Engine.set_meta("peekpal_listen", func(kind, value := "", bytes := PackedByteArray()):
		if kind == "music.off":
			active.clear()
			return "ok"
		var index := int(kind.trim_prefix("mix."))
		if float(value) == 0.0:
			active.erase(index)
		else:
			if not active.has(index):
				if bytes.is_empty(): return "load"
				loads.append(bytes.get_string_from_utf8())
			active[index] = float(value)
		return "ok")
	var native := preload("res://common/iphone/phone_music.gd").new()
	root.add_child(native)
	Engine.remove_meta("peekpal_listen")
	native.follow(native.IDLE, 0.4, native.BAR)
	assert(not native.playing and native.has_output())
	assert(loads == [native.NAMES[native.current]] and active.size() == 1)
	native.follow(native.WORKING, 0.4, 0.05)
	assert(active.size() == 2)
	native.follow(native.WORKING, 0.4, native.BAR)
	assert(active.size() == 1 and active.has(native.current))
	native.suspend(true)
	native.resume_from(0)
	native.follow(native.IDLE, 0.2, 0.02)
	assert(loads.size() == 2 and is_equal_approx(active[native.current], 0.2))
	native.suspend(false)
	assert(active.is_empty())
	native.free()

func check_locked_network() -> void:
	var worker := preload("res://common/iphone/listening.gd").new()
	var out := Output.new()
	var cards := []
	var path := ["no_network"]
	worker.audio = out.play
	worker.wifi = func(): return path[0]
	worker.watch.background = true
	worker.watch.start(func(cmd, state, project, line): cards.append([cmd, state, project, line]))
	worker.watch.display("Old project")
	worker.watch.story("Old headline")
	cards.clear()
	var relay := preload("res://common/iphone/relay_listener.gd").new("https://example.test", "", "", -1, false, Callable(), Callable())
	# A locked Relay should notice network loss without waiting for its socket timeout.
	assert(worker.poll_relay(relay) and relay.socket == null)
	assert(worker.gap(1000) and worker.running(1100))
	assert(cards == [["update", "No network", "", "Check Airplane Mode"]])
	assert(out.headlines == ["No network · Check Airplane Mode"])
	path[0] = "absent" # Cellular is back, still waiting for the server.
	assert(worker.running(1200) and worker.running(1300))
	assert(cards.size() == 2 and cards.back() == ["update", "Reconnecting", "", ""])
	assert(out.headlines == ["No network · Check Airplane Mode", "Reconnecting…"])
	path[0] = "no_network"
	assert(worker.running(1400) and worker.expires == 301000)
	assert(cards.back()[1] == "No network" and out.headlines.back() == "No network · Check Airplane Mode")
	path[0] = "available"
	assert(worker.handle(null, "pong", 1500) and worker.expires == 0)
	assert(cards.back() == ["update", "Waiting", "", ""] and out.headlines.back() == "")
	# Voice-only sessions update the Live Activity without taking over Now Playing.
	worker.voice_only = true
	path[0] = "no_network"
	out.headlines.clear()
	assert(worker.gap(2000) and not worker.running(302000))
	assert(cards.back()[1] == "No network" and out.headlines.is_empty())
	worker.watch.end()

func background() -> void:
	check_native_music()
	check_watch()
	check_locked_network()
	check_idle_music()
	phone.cache = reader.store_home.path_join("phone.json")
	var out := Output.new()
	phone.audio_output = out.play
	var saved: Dictionary = phone.settings.own.duplicate()
	out.other_audio = true
	phone.check_audio()
	assert(phone.settings.gain("music") == 0 and phone.settings.gain("effects") == 0)
	assert(phone.settings.gain("voice") == phone.settings.level("voice") / 100.0)
	out.other_audio = false
	phone.check_audio()
	assert(phone.settings.own == saved and not phone.settings.other_audio)
	var button: Button = phone.listen
	assert(not button.is_visible_in_tree() and not phone.panel.visible)
	phone.tap_sky(false)
	await process_frame
	await process_frame
	assert(not button.is_visible_in_tree() and phone.panel.is_ancestor_of(button))
	phone.open_settings()
	assert(button.is_visible_in_tree())
	assert(not phone.eligible() and button.button_pressed and not button.disabled)
	button.button_pressed = false
	phone.listen.set_pressed_no_signal(true)
	phone.restore_sound()
	assert(not button.button_pressed)
	button.button_pressed = true
	phone.panel.close()
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	assert(not phone.listener and out.calls.is_empty())
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	await connect_phone()
	await until(func(): return mac.listening and phone.eligible())
	phone.open_settings()
	await process_frame
	assert(button.is_visible_in_tree() and phone.panel.visible)
	await process_frame
	await process_frame
	await tap_control(button.get_global_rect().get_center())
	assert(not button.button_pressed and not phone.listener)
	var path: String = phone.cache + ".sound"
	assert(JSON.parse_string(FileAccess.get_file_as_string(path)).background == false)
	phone.listen.set_pressed_no_signal(true)
	phone.restore_sound()
	assert(not button.button_pressed and button.tooltip_text == "Background playback")
	phone.panel.close()
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	await until(func(): return not mac.paired)
	assert(out.calls.is_empty())
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	await until(func(): return mac.listening)
	phone.open_settings()
	await process_frame
	await process_frame
	await tap_control(button.get_global_rect().get_center())
	assert(button.button_pressed and not phone.listener and phone.panel.visible)
	phone.panel.sliders.music.value = 0
	phone.panel.sliders.voice.value = 0
	assert(not phone.eligible())
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	assert(out.calls.is_empty())
	await until(func(): return not mac.paired)
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	phone.panel.sliders.voice.value = 40
	await until(func(): return mac.listening and phone.eligible())
	var spoken := Output.new()
	phone.audio_output = spoken.play
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	assert(phone.listener.voice_only and phone.listener.thread.is_started())
	mac.forward("git.changed", {"commits":1})
	say("Voice without music.")
	await until(func(): return speech.kokoro.complete and heard.size() == 96000)
	await create_timer(0.8).timeout
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	assert(spoken.pcm == heard and spoken.calls.count("voice.only") == 1)
	assert(spoken.headlines.is_empty() and spoken.playlist.is_empty())
	assert(not spoken.calls.has("play") and not spoken.calls.has("commit") and not spoken.calls.has("load.message"))
	phone.audio_output = out.play
	phone.panel.sliders.music.value = 40
	await until(func(): return mac.listening and phone.eligible())
	phone.panel.close()
	# Advance idle time before handoff, leaving the normal listener clock running.
	out.expected_start = 0.2
	phone.idle_music.idle_since = Time.get_ticks_msec() - 125000
	await until(func(): return is_equal_approx(phone.view.music.volume_linear, 0.2))
	assert(phone.settings.level("music") == 40 and phone.panel.sliders.music.value == 40)
	assert(is_equal_approx(phone.settings.gain("effects"), 0.4))
	mac.headline("First line", [{"name":"Private topic"}], "codex")
	await until(func(): return not phone.view.live.heads.is_empty() and phone.view.live.heads[-1].name == "First line")
	var notices := []
	Engine.set_meta("peekpal_watch", func(cmd, state, project, line): notices.append([cmd, state, project, line]))
	await process_frame
	await process_frame
	assert(notices.back()[0] == "start" and notices.back()[3] == "First line")
	phone.open_settings()
	await process_frame
	await process_frame
	var alerts: Button = phone.alerts
	assert(alerts.is_visible_in_tree() and alerts.button_pressed)
	await tap_control(alerts.get_global_rect().get_center())
	await process_frame
	assert(not alerts.button_pressed and notices.back()[0] == "end")
	assert(JSON.parse_string(FileAccess.get_file_as_string(path)).watch == false)
	alerts.set_pressed_no_signal(true)
	phone.restore_sound()
	assert(not alerts.button_pressed)
	await tap_control(alerts.get_global_rect().get_center())
	await process_frame
	assert(alerts.button_pressed and notices.back()[0] == "start")
	assert(not JSON.parse_string(FileAccess.get_file_as_string(path)).has("watch"))
	phone.panel.close()
	# Set the test track after the taps so idle frames cannot switch it back.
	var player = phone.view.music
	var following: int = player.queue.back()
	player.follow(player.WORKING, 0.2, player.BAR)
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	assert(out.playlist.size() == player.SETS.size())
	assert(player.suspended and out.indices[0] == player.current)
	assert(out.playlist[0] == player.NAMES[player.selected[player.target]])
	for i in player.queue.size():
		assert(out.playlist[i+1] == player.NAMES[player.SETS[player.queue[-1-i]][player.target]])
	assert(phone.socket == null and phone.listener.thread.is_started() and not phone.voice.opened)
	await create_timer(9.0).timeout
	assert(mac.paired and mac.listening)
	var expected := PackedByteArray()
	for app in ["codex", "claude"]:
		mac.forward("turn.started", {"turn":app, "app":app})
		say("News from " + app + ".")
		await until(func(): return speech.kokoro.complete and heard.size() == 96000)
		expected.append_array(heard)
		await create_timer(0.8).timeout
		mac.forward("turn.finished", {"turn":app, "app":app, "outcome":"completed"})
	await create_timer(5.1).timeout
	mac.forward("git.changed", {"commits":1})
	mac.send_event("user.words", {"text":"Not a headline"})
	mac.headline("", [])
	mac.headline("  测试\n完成 ✅ ", [], "claude")
	for batch in 3:
		for i in 50: mac.send_event("progress", {"text":"test", "points":[]})
		await until(func(): return mac.pending.is_empty())
	mac.reset()
	mac.status("waiting", 0)
	await create_timer(0.2).timeout
	assert(mac.paired)
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	assert(not phone.listener and button.button_pressed)
	assert(player.score == following and player.current == player.SETS[following][player.WORKING])
	assert(player.weights[player.current] == 1.0)
	await process_frame
	assert(player.target == player.WORKING and player.has_output())
	assert(notices.count(["message","","","test"]) == 1)
	assert(notices.count(["message","","","测试 完成 ✅"]) == 1)
	assert(notices.count(["message","","","First line"]) == 0)
	assert(notices.count(["done","","",""]) == 2 and notices.back()[0] == "end")
	# Reconnecting can refresh the project label immediately after starting.
	var resumed_at := notices.size()
	await until(func(): return phone.watch.output.is_valid())
	var resumed_commands := notices.slice(resumed_at).map(func(entry): return entry[0])
	assert(resumed_commands.front() == "start" and resumed_commands.count("start") == 1)
	assert(resumed_commands.slice(1).all(func(cmd): return cmd == "update"))
	Engine.remove_meta("peekpal_watch")
	assert(out.calls.count("play") == 1 and out.calls.count("message") == 2 and out.calls.count("commit") == 1)
	assert(out.calls.find("headline") < out.calls.find("play"))
	assert(is_equal_approx(out.gains[0], 0.2) and is_equal_approx(out.gains[-1], 0.4))
	assert(out.gains.size() > 10 and is_equal_approx(phone.settings.gain("music"), 0.4))
	assert(JSON.parse_string(FileAccess.get_file_as_string(path)).music == 40)
	assert(out.gains.all(func(x): return x >= 0.1999 and x <= 0.4001))
	out.gains.clear()
	out.expected_start = 0.4
	assert(out.headlines == ["First line", "News from codex.", "News from claude.", "", "测试 完成 ✅", "test", ""])
	assert(out.lines == 2 and out.pcm == expected and out.calls[-1] == "end")
	assert(out.calls[-2] == "voice.stop" and not phone.voice.opened)
	mac.status("watching", 1)
	await until(func(): return mac.listening and phone.state == "watching")
	# Silence partial audio, close the old TLS stream and reauthenticate after a call.
	out.calls.clear()
	out.headlines.clear()
	out.pcm.clear()
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	await until(func(): return mac.listening)
	mac.socket.send_text("voice.start 24000")
	mac.socket.send(PackedByteArray([3,4]))
	await create_timer(0.15).timeout
	out.incoming.post()
	await until(func(): return out.held.try_wait())
	await until(func(): return not mac.paired)
	mac.headline("During the call", [], "claude")
	await create_timer(0.35).timeout
	assert(not mac.paired and phone.listener.thread.is_alive())
	out.allowed.post()
	await until(func(): return out.reconnecting.try_wait())
	await until(func(): return mac.mirror and mac.listening)
	say("Only after hanging up.")
	await until(func(): return speech.kokoro.complete and heard.size() == 96000)
	await create_timer(0.8).timeout
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	assert(out.pcm == heard and out.calls.count("play") == 1 and out.calls.count("end") == 1)
	assert(out.headlines[-1] == "Only after hanging up.")
	await until(func(): return mac.listening and phone.state == "watching")
	print("Call resumed direct speech after discarding partial audio")
	# A network break interrupts a partial line but not the music.
	out.calls.clear()
	out.headlines.clear()
	out.pcm.clear()
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	await until(func(): return mac.listening)
	mac.socket.send_text("voice.start 24000")
	mac.socket.send(PackedByteArray([1,2]))
	mac.forward("turn.started", {"turn":"gap", "app":"claude"})
	await until(func(): return mac.pending.is_empty())
	await create_timer(0.15).timeout
	mac.drop()
	mac.forward("turn.finished", {"turn":"gap", "app":"claude","outcome":"completed"})
	await until(func(): return out.reconnecting.try_wait())
	await until(func(): return mac.mirror and mac.listening)
	say("Fresh after reconnect.")
	await until(func(): return speech.kokoro.complete and heard.size() == 96000)
	await create_timer(0.8).timeout
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	assert(out.calls.count("play") == 1 and out.calls.count("end") == 1)
	assert(out.headlines.has("Reconnecting…") and out.headlines[-1] == "Fresh after reconnect.")
	assert(phone.idle_music.turns.is_empty() and phone.idle_music.idle_since != -1)
	assert(out.pcm == heard)
	await until(func(): return mac.listening and phone.state == "watching")
	mac.headline("", [])
	await until(func(): return phone.view.live.heads.is_empty())
	for failure in ["disconnect", "interruption"]:
		out.calls.clear()
		out.headlines.clear()
		phone.panel.sliders.voice.value = 0
		phone.panel.sliders.effects.value = 0
		phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
		await until(func(): return not mac.listening)
		mac.forward("git.changed", {"commits":1})
		mac.send_event("progress", {"text":"界".repeat(300)})
		mac.send_event("progress", {"text":42})
		mac.socket.send_text("voice.start 24000")
		mac.socket.send(PackedByteArray([1, 2]))
		mac.socket.send_text("voice.end")
		await until(func(): return mac.pending.is_empty())
		if failure == "disconnect":
			mac.drop()
			await until(func(): return out.reconnecting.try_wait())
			out.incoming.post()
			await until(func(): return out.held.try_wait())
			out.allowed.post()
			await until(func(): return out.reconnecting.try_wait())
			await until(func(): return mac.mirror and not mac.listening)
			await create_timer(0.2).timeout
			mac.drop()
			await until(func(): return out.reconnecting.try_wait())
		out.interrupted.post()
		await until(func(): return not phone.listener.thread.is_alive())
		phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
		var shown := ["界".repeat(255) + "…", ""]
		if failure == "disconnect": shown.append_array(["Reconnecting…", "Reconnecting…", "", "Reconnecting…"])
		assert(out.headlines == shown and out.calls.count("play") == 1)
		assert(out.calls[-1] == "end" and not out.calls.has("pcm") and not out.calls.has("commit"))
		assert(not phone.listener and button.button_pressed)
		await until(func(): return phone.state == "watching")
		assert(not phone.voice.opened)
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	mac.drop()
	await until(func(): return out.reconnecting.try_wait())
	var active = phone.listener
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	assert(not active.thread.is_started() and out.calls[-1] == "end")
	await until(func(): return phone.state == "watching")
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	out.incoming.post()
	await until(func(): return out.held.try_wait())
	var held = phone.listener
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	assert(not held.thread.is_started() and out.calls[-1] == "end")
	var muted_call := preload("res://common/iphone/listening.gd").new()
	assert(muted_call.arm(spoken.play, "", null))
	spoken.incoming.post()
	assert(not muted_call.running(1000) and muted_call.interrupted)
	spoken.allowed.post()
	assert(muted_call.resume_after_call() and muted_call.running(2000))
	assert(not spoken.calls.has("music.gain"))
	muted_call.stop()
	var long_call := preload("res://common/iphone/listening.gd").new()
	long_call.audio = out.play
	long_call.music = 0.4
	assert(long_call.gap(1000))
	out.incoming.post()
	assert(not long_call.running(601000) and long_call.interrupted and not long_call.stopped)
	out.allowed.post()
	assert(long_call.resume_after_call() and long_call.running(601000))
	assert(long_call.gap(601000) and long_call.expires == 901000)
	var locked := preload("res://common/iphone/listening.gd").new()
	locked.music = 0.4
	locked.audio = out.play
	locked.idle_music.clear_turns(0)
	out.gains.clear()
	for ms in [0, 120000, 122500, 125000, 300000, 302500, 305000, 400000]:
		assert(locked.running(ms))
	assert(out.gains.size() == 5)
	var expected_gains := [0.4, 0.3, 0.2, 0.11, 0.02]
	for i in out.gains.size(): assert(is_equal_approx(out.gains[i], expected_gains[i]))
	assert(locked.expires == 0 and not locked.stopped)
	out.skipped = true
	assert(locked.running(400000) and is_equal_approx(locked.gain, 0.02))
	assert(locked.running(402500) and is_equal_approx(locked.gain, 0.21))
	assert(locked.running(405000) and is_equal_approx(locked.gain, 0.4))
	assert(locked.idle_music.turns.is_empty())
	assert(locked.running(525000) and is_equal_approx(locked.gain, 0.2))
	assert(locked.running(705000) and is_equal_approx(locked.gain, 0.02))
	locked.idle_music.direct("turn.started", {"turn":"5"}, 706000)
	out.skipped = true
	assert(locked.running(711000) and locked.idle_music.idle_since == -1)
	locked.idle_music.begin_mirror() # Drop again before sync finishes.
	assert(locked.gap(715000) and locked.running(865000))
	assert(is_equal_approx(locked.gain, 0.4))
	locked.idle_music.begin_mirror()
	assert(locked.handle(null, "pong", 865000))
	assert(locked.running(990000) and is_equal_approx(locked.gain, 0.2))
	var timed := preload("res://common/iphone/listening.gd").new()
	timed.audio = out.play
	timed.origin = "https://relay.example.org"
	timed.relay_key = "saved"
	assert(timed.handle(null, 'relay {"url":"https://relay.example.org","read":"saved"}', 0))
	assert(timed.origin != "")
	assert(timed.handle(null, "relay {}", 1) and timed.origin == "")
	assert(timed.gap(1000) and timed.gap(299000))
	assert(timed.running(300999) and not timed.running(301000))
	print("Pinned recovery, fresh speech, mute, stop and five-minute cutoff passed")
	print("Background handoff passed after 9s, two agents and 150 receipts")
	quit()
