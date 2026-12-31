extends Node3D
# PeekPal Plane: running turns are small planes on a trip around a small Earth, and stories, events and commits come up on the way. The iPhone can steer the route.
# earth.gd draws the world, plane.gd flies, pops.gd shows what comes up. Watch Claude Code and Codex Desktop across active projects.
const TINT := {"claude": Color(1.0, 0.45, 0.13), "codex": Color(0.18, 0.47, 0.98)}
const QUIET := Color(0.80, 0.85, 0.93)
const HAZE := Color(0.45, 0.74, 0.96)
const MOST := 8
# Places beside, above and ahead of the followed plane, so that the camera behind it sees everyone.
const PLACES := [Vector3(9, 1.5, 9), Vector3(-9, 2, 11), Vector3(17, 3, 21), Vector3(-17, 3.5, 23), Vector3(25, 4, 34), Vector3(-25, 4.5, 36), Vector3(33, 5, 48)]
var clock := 0.0
var client: Node
var act: Node2D
var check_headline := false
var flash := ColorRect.new()
var city := preload("res://plane/city.gd").new()
var cities := preload("res://plane/city_marks.gd").new()
var idle := 0.0 # Seconds without work or a new story, live only.
var awake := 0.0
var awake_to := 0.0
# Slot identities survive a resize, including a handoff between leads.
var places := PLACES
var spread := 1.0
var flight_speed := 1.0 # Scale travel only. The formation follows the lead at its actual speed.
var piloted := 0.0 # Seconds left in which the phone counts as flying the plane.
var earth: Node3D = preload("res://plane/earth.gd").new()
var planes: Array[Node3D] = []
var star: Node3D # The plane the camera follows.
var pops: Node3D # What is in the air now: the live one, or that of a replay.
var live: Node3D
var foot := Label.new()
var first := "" # The agent that worked last. The first plane has its color, before anyone works.
var bold := SystemFont.new()
var thin := SystemFont.new()
var wind := preload("res://plane/airflow.gd").new()
var eye: Camera3D = load("res://plane/view.gd").new()
var chase_pitch := 0.0 # Rotate the default close view around the plane.
var home := Transform3D.IDENTITY # Where the camera would be if nobody had turned it.
var from := Vector3.ZERO # The camera near the plane, before resting moves it away.
var look := Vector3.ZERO
var tilt := 0.0
var glide := 10.0
var follow := Vector3.ZERO # Camera target in route coordinates (right, up, distance).
var away := 0.0 # From 0 behind the plane to 1 for the whole Earth, by resting or by zooming.
var sun := DirectionalLight3D.new()
var plane_light := DirectionalLight3D.new()
var env := Environment.new()
var sky := ShaderMaterial.new()
var dome := MeshInstance3D.new()

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--" + k + "="): return a.substr(k.length() + 3)
	return d

func _ready() -> void:
	bold.font_names = ["Avenir Next", "Helvetica Neue"]; bold.font_weight = 800; thin.font_names = bold.font_names; thin.font_weight = 600; randomize()
	add_child(earth); earth.write_names(bold); light(); live = air(); pops = live
	star = hire(first if TINT.has(first) else "codex"); star.join(null, star, true); star.speed = star.now.speed
	cities.prepare(earth, thin, bold)
	add_child(cities)
	film(0.0); hud(); connect_stream()

func air() -> Node3D:
	var p: Node3D = load("res://plane/pops.gd").new(); p.earth = earth; p.bold = bold; p.thin = thin; add_child(p); return p

func light() -> void:
	env.background_mode = Environment.BG_COLOR; env.background_color = HAZE; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.70, 0.82, 1.0); env.ambient_light_energy = 0.42
	env.fog_enabled = true; env.fog_sky_affect = 0.0; env.fog_light_color = HAZE; env.fog_density = 0.0025; eye.environment = env; eye.far = 2500; add_child(eye)
	add_child(wind)
	sun.light_color = Color(1.0, 0.93, 0.80); sun.light_energy = 0.95; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 130; add_child(sun)
	# Keep the world sun's shadow map, including the shadows cast by the planes.
	plane_light.light_cull_mask = preload("res://plane/plane.gd").BODY_LAYER
	sun.light_cull_mask &= ~plane_light.light_cull_mask
	plane_light.light_color = sun.light_color
	plane_light.light_energy = sun.light_energy
	add_child(plane_light)
	sky.shader = load("res://plane/sky.gdshader"); sky.render_priority = -128; dome.mesh = earth.ball(1500.0); dome.material_override = sky; dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(dome)

var layer := CanvasLayer.new()
var top_shade := TextureRect.new()
var bottom_shade := TextureRect.new()
var instruments := preload("res://plane/instruments.gd").new()
var photo := false
signal photo_changed(active: bool)

func set_photo(active: bool) -> void:
	if photo == active: return
	photo = active
	layer.visible = not photo
	# Hide small activity labels while the live headline and map stay in shot.
	const TEXT_LAYER := preload("res://common/solid_text.gd").TEXT_LAYER
	if photo: eye.cull_mask &= ~TEXT_LAYER
	else: eye.cull_mask |= TEXT_LAYER
	if not live.gift.is_empty(): live.gift.node.visible = not photo
	clicked = null
	sky_pending = false
	hit_object = false
	photo_changed.emit(photo)

func _input(e: InputEvent) -> void:
	if photo and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		set_photo(false)
		get_viewport().set_input_as_handled()

func hud() -> void:
	add_child(layer)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT); flash.color = Color(1.0, 0.98, 0.92, 0.0); flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(flash)
	for low in [false, true]: # The words are light, so the sky and the sea darken behind them.
		var g := Gradient.new(); g.set_color(0, Color(0.03, 0.05, 0.12, 0.85)); g.set_color(1, Color(0.03, 0.05, 0.12, 0.0)); var t := GradientTexture2D.new(); t.gradient = g
		t.fill_from = Vector2(0, 1.0 if low else 0.0); t.fill_to = Vector2(0, 0.0 if low else 1.0); var r := bottom_shade if low else top_shade; r.texture = t; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; layer.add_child(r); r.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if low else Control.PRESET_TOP_WIDE)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.offset_top = -90 if low else 0; r.offset_bottom = 0 if low else 150
	foot.add_theme_font_override("font", thin); foot.add_theme_font_size_override("font_size", 17); foot.add_theme_color_override("font_color", QUIET); foot.text = "waiting for Claude Code or Codex"; layer.add_child(foot)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); foot.offset_left = 96; foot.offset_top = -44
	instruments.font = thin
	layer.add_child(instruments)
	act = load("res://common/pulse.gd").new()
	act.font = thin
	layer.add_child(act)
	act.happened.connect(func(event,d):
		if act.visible: react(event,d)
		elif event == "git.changed": commits(d))
	past = preload("res://common/pulse.gd").new()
	past.font = thin
	past.visible = false
	layer.add_child(past)
	past.happened.connect(react)
	replay = make_replay()
	replay.past = past
	controls = preload("res://common/controls.gd").new()
	controls.replay = replay
	controls.font = thin
	layer.add_child(controls)

func make_replay() -> Node:
	return preload("res://common/replay.gd").new()

var session_count := 0
var past: Node2D
var replay: Node
var controls: HBoxContainer

func update_count() -> void:
	if replay.playing or replay.waiting: return
	foot.text = "LIVE   ·   %d sessions   ·   %d active" % [session_count, act.turns.size()]
	if act.turns.size() > MOST: foot.text += "   ·   %d waiting for a plane" % (act.turns.size() - MOST)

func connect_stream() -> void:
	print("viewer ", OS.get_process_id())
	client = preload("res://common/session.gd").new()
	client.activity.connect(func(event, data):
		print(event, " failed" if data.get("ok") == false else "")
		act.receive(event, data)
		if event.begins_with("turn."):
			update_count()
			print("active ", act.turns.size()))
	replay.bind_session(client)
	client.invalidate.connect(replay.go_live)
	replay.headline.connect(display_headline)
	replay.switch_view.connect(switch_view)
	replay.note.connect(func(text):
		if text == "": update_count()
		else: foot.text = text)
	add_child(replay)
	client.status.connect(func(state, count):
		session_count = count
		awake_to = 1.0 if client.up else 0.0
		if client.up: update_count()
		else:
			replay.go_live()
			act.clear()
			switch_view(false)
			display_headline("")
			foot.text = "Two Codex accounts in the last day · paused" if state == "mixed" else "Cannot read sessions · check permissions"
		print(state, " ", count))
	add_child(client)
	client.follow_project(arg)

var original := ""
var pressed_words := false

func display_headline(text: String, points := [], excerpt = "", kind := "", project := "") -> void:
	original = excerpt if excerpt is String and excerpt.length() <= 300 and excerpt != text and text != "" else ""
	pressed_words = false
	pops.close_original()
	if text.is_empty():
		if not pops.heads.is_empty(): print("headline cleared")
		for h in pops.heads: h.root.queue_free()
		pops.heads.clear()
		check_headline = false
		return
	idle = 0
	var line := {"head":text, "streams":points, "project":project}
	if kind == "user": line.receipt = act.YOU
	if kind == "notice": line.notice = true
	pops.headline(line)
	check_headline = true

const Stunts := preload("res://plane/stunts.gd")
var show_moves := Stunts.new()
var queued_stunts := 0
var airshow := false
var show_wait := 0.0
enum Flight { FREE, WAITING, ROLLING, HOME }
var flight := Flight.FREE
var homing: bool:
	get: return flight != Flight.FREE
var lap := 0.0 # How far they have come around it.
var stayed := 0.0 # Seconds since they arrived.
var home_stay := 0.0 # How long they stay. 0 is once around.
var facing := false # The camera looks towards home, unless it was already turned by hand.
var greeted := false
var arrival := 0.0 # How far the camera has come round to it.
var city_at := Vector3.ZERO
var city_turn := 0.0 # How far home is to the side of the route.
var city_way := Vector3.ZERO # The way to it over the ground.
var home_warning := 0.0 # Seconds left to show the missing-city hint.
var can_pop_balloons := false
var clicked: Node3D
var sky_pending := false
var sky_tap := false # One tap on the empty sky.
var on_sky: Callable # The phone shows its buttons on a tap and undoes that tap on a double tap.
var pressed_at: Vector2
var hit_object := false # The first click may already have popped a balloon or left Photo mode.
var hit_plane: Node3D # A quick second click goes to the same plane, which may have moved.

# A finger drifts more than a mouse. Godot marks the clicks it makes from touches.
func slipped(e: InputEventMouse) -> bool:
	return e.position.distance_to(pressed_at) > (30.0 if e.device == InputEvent.DEVICE_ID_EMULATION else 6.0)

func toggle_airshow() -> void:
	airshow = not airshow
	show_wait = 0.0
	queued_stunts = show_moves.DURATION.size() if airshow else 0
	idle = 0.0

func _unhandled_input(e: InputEvent) -> void:
	if OS.has_feature("movie"): return
	if pressed_words:
		if e is InputEventMagnifyGesture or e is InputEventPanGesture or (e is InputEventMouseMotion and slipped(e)):
			pressed_words = false
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			pressed_words = false
			if not photo and original != "" and pops.hit_words(eye, e.position):
				pressed_words = true
				pressed_at = e.position
				hit_object = true
				hit_plane = null
				return
		elif pressed_words:
			pressed_words = false
			if not slipped(e) and not photo:
				pops.toggle_original(original)
				idle = 0.0
			return
	if past.visible:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and e.double_click: eye.home()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_P and e.get_modifiers_mask() == 0:
			set_photo(not photo)
			get_viewport().set_input_as_handled()
			return
		elif e.keycode == KEY_I and e.get_modifiers_mask() == 0 and not photo and not OS.has_feature("mobile"):
			instruments.tap()
			get_viewport().set_input_as_handled()
			return
		elif e.keycode == KEY_SPACE:
			queued_stunts = maxi(1, queued_stunts)
		elif e.keycode == KEY_Q and e.get_modifiers_mask() == 0:
			toggle_airshow()
		elif e.keycode == KEY_H and e.get_modifiers_mask() == 0 and awake_to > 0.0:
			fly_home()
		else:
			return
		idle = 0.0
		get_viewport().set_input_as_handled()
	elif e is InputEventMagnifyGesture or e is InputEventPanGesture:
		clicked = null
		sky_tap = false
		sky_pending = false
	elif e is InputEventMouseMotion and (clicked != null or sky_pending or sky_tap):
		if slipped(e):
			clicked = null
			sky_tap = false
			sky_pending = false
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var double_on_object: bool = e.double_click and hit_object
			hit_object = false
			clicked = null
			sky_pending = false
			sky_tap = false
			pressed_at = e.position
			if photo:
				sky_pending = true
				return
			if double_on_object:
				hit_object = true
				clicked = hit_plane
				return
			hit_plane = null
			var ray := eye.project_ray_normal(pressed_at)
			if live.holds(eye.global_position, ray):
				hit_object = true
				if not e.double_click: clicked = live.gift.node
				return
			var nearest := INF
			for plane in planes:
				var distance: float = plane.hit_distance(eye.global_position, ray)
				if distance < nearest:
					nearest = distance
					clicked = plane
			hit_plane = clicked
			if can_pop_balloons:
				var balloon: Node3D = live.balloon_hit(eye.global_position, ray, nearest)
				if balloon != null:
					clicked = balloon
					hit_plane = null
			hit_object = clicked != null
			sky_tap = on_sky.is_valid() and not hit_object and not e.double_click
			if e.double_click:
				sky_pending = clicked == null
				if sky_pending and on_sky.is_valid(): on_sky.call(true)
				clicked = null
		else:
			if sky_tap and not slipped(e): on_sky.call(false)
			sky_tap = false
			if sky_pending and not slipped(e):
				if photo:
					set_photo(false)
					# A double click also only leaves, so the camera keeps its place.
					hit_object = true
					hit_plane = null
				else:
					# A phone has no R key. From far away the balloon could not be read.
					if e.device == InputEvent.DEVICE_ID_EMULATION or away > 0.2: eye.home()
					idle = 0.0
					sky_tapped.emit(pressed_at)
			elif is_instance_valid(clicked) and clicked.is_visible_in_tree() and not slipped(e):
				if clicked in planes:
					# A working plane also takes the lead, and keeps it while it works.
					if clicked != star and clicked.turn != null and clicked.here >= 0.95: take_lead(clicked)
					clicked.requested = true
					idle = 0.0
				elif clicked == live.gift.get("node"):
					live.open()
				elif live.pop_balloon(clicked):
					heard.emit("pop")
			clicked = null
			sky_pending = false

# A place on the screen, from the plane: right, up and back, a little further away than it. The camera may still be on its
# way back, so then this goes by where it will be. From far away that says nothing, and the answer is zero.
func from_star(at: Vector2) -> Vector3:
	if away > 0.2: return Vector3.ZERO
	var screen := get_viewport().get_visible_rect().size
	# Whole in the picture, with its words, and above the buttons.
	at = Vector2(clampf(at.x, 380.0, screen.x - 380.0), clampf(at.y, 190.0, screen.y - 330.0))
	var seen := eye.global_transform if eye.moved else home
	var ray: Vector3 = seen.basis * (eye.global_basis.inverse() * eye.project_ray_normal(at))
	var far: float = (3.0 + (star.position - seen.origin).dot(-seen.basis.z)) / ray.dot(-seen.basis.z)
	return earth.frame(star.s).inverse() * (seen.origin + ray * far - star.position) / star.scale.x

# There, or on again.
func fly_home() -> void:
	# Cancel the route immediately, but let any airborne stunt finish smoothly.
	if homing: flight = Flight.FREE
	elif airshow:
		flight = Flight.HOME
	else: flight = Flight.WAITING
	if homing and pops == live: heard.emit("home")
	lap = 0.0
	stayed = 0.0
	home_warning = 0.0
	idle = 0.0

func formation_ready() -> bool:
	for p in planes:
		if p.visible and (p.stunt != "" or p.spin > 0.0 or p.gust.active): return false
	return true

# At the crest, let the route bank the planes through the descent.
func departure() -> void:
	if flight == Flight.WAITING and formation_ready():
		for p in planes:
			if p.visible: p.start_stunt("victory_roll", true)
		flight = Flight.ROLLING
		pops.sparkle(star, pops.DEPARTURE)
	elif flight == Flight.ROLLING:
		var crest: float = show_moves.DURATION.victory_roll * show_moves.ROLL_CREST
		for p in planes:
			if p.visible and p.stunt == "victory_roll" and p.elapsed < crest and not is_equal_approx(p.elapsed, crest): return
		flight = Flight.HOME

func formation_stunt(d: float) -> void:
	if not formation_ready(): return
	# Count only level flight after the whole formation has finished the move.
	if show_wait > 0.0:
		show_wait -= d
		return
	# A full show starts a fresh shuffle, even after a few solo tricks.
	if queued_stunts == show_moves.DURATION.size(): show_moves.remaining.clear()
	var move := show_moves.draw(0, airshow)
	idle = 0.0
	for p in planes:
		if p.visible: p.start_manual(move)
	whistle = 1.0
	queued_stunts -= 1
	if airshow:
		live.trick(star, move)
		if queued_stunts > 0: show_wait = Stunts.SHOW_GAP
	elif pops == live:
		heard.emit("whoosh")

func switch_view(back: bool) -> void:
	pressed_words = false
	original = ""
	set_photo(false)
	live.take_back()
	flight = Flight.FREE
	airshow = false
	show_wait = 0.0
	queued_stunts = 0
	clicked = null
	sky_pending = false
	hit_object = false
	home_warning = 0.0
	facing = false
	arrival = 0.0
	if pops != live: pops.queue_free()
	pops = air() if back else live
	live.visible = not back
	act.visible = not back
	past.visible = back
	check_headline = false
	for p in planes:
		p.turn = null
		p.quiet()
		p.status = ""
		p.halted = 0.0
		p.requested = false
		p.combo = 0
		p.gust.clear()
		p.pending = ""
		p.completion_ms = 0
		p.stunt = ""
		p.successes = 0
		p.tips = [[], []]

# What each running turn last said: the newest message, or the one of that moment in a replay.
func said() -> Dictionary: return replay.captions if past.visible else client.headlines if client != null else {}

func now() -> Node2D: return past if past.visible else act

# --- Who flies

signal heard(kind: String) # Live sounds only.
var whistle := 1.0 # The pitch of the next whoosh. It rises a whole tone with each move of a chain.
signal sky_tapped(at: Vector2) # Twice, beside the planes.

func hire(app: String) -> Node3D:
	var p: Node3D = load("res://plane/plane.gd").new(); add_child(p); p.show_moves = show_moves
	p.completion_burst.connect(func(): pops.sparkle(p, pops.COMPLETION))
	p.gust.warning.connect(func(): pops.warning(p))
	p.gust.arrived.connect(func():
		if pops == live: heard.emit("rush"))
	p.answered.connect(func(move):
		if pops != live: return
		live.trick(p, move)
		if p.combo == 3: join_in(p, move)
		whistle = pow(2.0, clampi(p.combo - 1, 0, 6) / 6.0)
		heard.emit("whoosh"))
	p.font = thin; p.question.font = bold; p.start(earth, app, TINT.get(app, Color(0.85, 0.88, 0.95))); planes.append(p); return p

# The two nearest planes with nothing else to fly copy the first big finish of a chain.
func join_in(lead: Node3D, move: String) -> void:
	var free := planes.filter(func(p): return p != lead and p.visible and p.here >= 0.95 and p.stunt == "" and p.pending == "" and not p.requested and p.spin <= 0.0 and not p.gust.active)
	free.sort_custom(func(a, b): return a.position.distance_squared_to(lead.position) < b.position.distance_squared_to(lead.position))
	for p in free.slice(0, 2): p.start_stunt(move)

func pilot(id) -> Node3D:
	for p in planes: if p.turn == id: return p
	return null

func repository_for(a: Node2D, id) -> String:
	return a.nearby.get(id,{}).get("project",a.repository_label)

func repository_key(label: String) -> String:
	return label.to_lower() if OS.get_name() == "Windows" else label

# An open question keeps its plane without counting as ongoing work.
func crew(d := 0.0) -> void:
	var a := now()
	var asking: Dictionary = a.visible_questions()
	var active: Dictionary = a.visible_turns()
	var flights := active if asking.is_empty() else active.merged(asking)
	var show_names := false
	if a.desktop_live and not a.nearby.is_empty():
		var projects := {}
		for id in flights:
			if asking.has(id) or a.clock - flights[id].touched < 900.0:
				var repo := repository_for(a,id)
				projects[repository_key(repo)] = true
		show_names = projects.size() > 1
	var assigned := 0
	for p in planes:
		if p.turn == null: continue
		if not asking.has(p.turn) and (not active.has(p.turn) or a.clock - active[p.turn].touched > 900.0): p.turn = null
		else: assigned += 1
	for id in flights:
		if assigned >= MOST: break
		var t: Dictionary = flights[id]
		if pilot(id) != null or (not asking.has(id) and a.clock - t.touched > 900.0): continue
		if star.turn == null and star.spin <= 0.0 and star.app == t.app:
			star.join(id, star, false)
			assigned += 1
			continue
		# Keep a bounded pool per color. Let a departing lead finish peeling away.
		var fleet := planes.filter(func(p): return p.app == t.app)
		var spare := fleet.filter(func(p): return p.turn == null and p.spin <= 0.0 and not p.finishing() and (not p.visible or p.place.z >= 0.0))
		if spare.is_empty() and fleet.size() >= MOST: continue
		var p: Node3D = hire(t.app) if spare.is_empty() else spare[0]
		assigned += 1
		if assigned == 1:
			p.place = Vector3(4.8 if t.app == "claude" else -4.8, 0.6, 7.5)
		elif not (p.visible and places.has(p.place)):
			p.place = free_place(p)
		p.join(id, star, false, assigned == 1)
	# Only the selected project supplies live headlines, even while delivery is queued.
	var headline: bool = show_names and pops != null and pops.heads.any(func(h): return h.root.visible)
	for p in planes:
		if p.question.visible or asking.has(p.turn): p.asking(a.events and asking.has(p.turn), d)
		p.status = status(p.turn)
		var label := repository_for(a,p.turn) if p.turn != null and show_names else ""
		p.identify(label, headline and label != "" and repository_key(label) == repository_key(a.repository_label))

# The same facts as the status line. Tools sent together mostly run in turn, so the oldest is at work.
func status(id) -> String:
	var a := now()
	if id == null: return ""
	if a.questions.has(id) or a.asking_elsewhere.has(id): return "asking"
	if a.working_elsewhere.has(id): return "working"
	if not a.turns.has(id): return ""
	return "helper" if a.turns[id].running.values().slice(0, 1) == ["agent"] else "working"

func free_place(p: Node3D) -> Vector3:
	for spot in places: if not planes.any(func(o): return o != p and o != star and o.visible and o.place == spot): return spot
	return places[-1]

# The plane to follow: one that is working, and the same one for as long as it works. A tumble or a loop is seen to its end.
func pick() -> void:
	if star.turn != null or star.spin > 0.0 or (star.finishing() and queued_stunts == 0): return
	# Hold the shot until the new plane is full size. A short turn may already be over.
	var working := planes.filter(func(p): return p.turn != null and p.here >= 0.95)
	if working.is_empty(): working = planes.filter(func(p): return p.called and p.here >= 0.95)
	if working.is_empty(): return
	take_lead(working[0])

# Someone else worked while this scene did not watch. A plane keeps its color, so another one comes to lead.
func call_lead(app: String) -> void:
	for p in planes: p.called = false
	if star.app == app or not TINT.has(app) or planes.any(func(p): return p.turn != null): return
	var fleet := planes.filter(func(p): return p.app == app)
	var p: Node3D = hire(app) if fleet.is_empty() else fleet[0]
	if not p.visible: p.place = Vector3(4.8 if app == "claude" else -4.8, 0.6, 7.5)
	p.join(null, star, false, true)
	p.called = true

func take_lead(plane: Node3D) -> void:
	for p in planes: p.called = false
	var old := star
	star = plane
	# One that still works moves into the free place. One that has finished falls back and leaves.
	old.place = star.place if old.turn != null else Vector3(-16.0 if star.off.x > old.off.x else 16.0, 5.0, -10.0)
	star.place = Vector3.ZERO
	glide = 0.0

func commits(d: Dictionary) -> void:
	if d.commits > 0 and pops == live: heard.emit("commit")
	for i in clampi(int(d.commits), 0, 3): live.balloon(float(d.committed.added + d.committed.deleted) / maxf(d.commits, 1.0), star)

# The work not committed yet, or that of the new commits once nothing is left. Git counts every change, also those made by shell commands.
func files(d: Dictionary) -> String:
	var g: Dictionary = d.uncommitted if d.uncommitted.files > 0 else d.committed; var out: Array[String] = []
	if g.files > 0: out.append("%d file%s +%d −%d" % [g.files, "" if g.files == 1 else "s", g.added, g.deleted])
	if d.untracked != null and d.untracked > 0: out.append("%d new" % d.untracked)
	return "  ·  ".join(out)

func react(event: String, d: Dictionary) -> void:
	# Zoomed out to the whole Earth, new work brings the camera back.
	if event == "turn.started" and pops == live and away >= 0.9:
		eye.home()
	var p: Node3D = pilot(d.turn) if d.has("turn") else null
	if event == "turn.finished" and p != null:
		var end := Stunts.reaction(event, d, p, now().questions.has(d.turn))
		if end == "spin":
			p.spin = 1.6
			p.halted = p.HALT
		elif end == "loop":
			p.perform(end)
			if p.pending == "loop": p.completion_ms = d.total.elapsedMs
	crew()
	if event == "git.changed":
		commits(d); var text := files(d)
		if text != "": pops.changes(text, star)
		return
	p = pilot(d.turn) if d.has("turn") else null
	if p == null: return
	if event == "question.asked":
		p.question_age = 0.0
		return
	var move := Stunts.reaction(event,d,p) if event != "turn.finished" else ""
	p.tool.receive(event, d)
	# A turn that comes with a total was already running when the viewer opened.
	if pops == live and (event == "user.followup" or event == "turn.started" and not d.has("total")): heard.emit("message")
	if event == "turn.started":
		# Desktop user messages belong in the headline area. Phone cues stay on the plane.
		if not act.desktop_live: pops.launch(p)
		p.requested = false
		p.combo = 0
		p.pending = ""
		p.completion_ms = 0
		p.perform(move)
	elif event == "user.followup" and not act.desktop_live: pops.launch(p)
	elif event == "user.words" and not act.desktop_live: pops.cue(p, d.text)
	elif event == "tool.finished":
		if move == "wind":
			if not p.gust.active: p.gust.start()
			return
		# Fewer words beside the plane you follow. While that one is idle, another is on its way to lead.
		if p == star or star.turn == null or d.kind in ["command", "agent"]: pops.work(act.PAST.get(d.kind, "tool"), p)
		if move != "": p.perform(move)

# --- The camera

# Close behind the plane, turning a little later than it does. Only zooming out by hand shows the whole Earth.
func film(d: float) -> void:
	pick(); glide += d
	# Ease the whole camera frame along the route. Keep moving forward through the handoff.
	var target := Vector3(star.off.x, star.off.y, star.s)
	if glide < 2.5 and d > 0.0:
		follow.z += star.speed * d
		follow = follow.lerp(target, 1.0 - exp(-d * 6.0 * glide * glide))
	else:
		follow = target
	var way: Basis = earth.frame(follow.z)
	var up := way.y
	var ahead := -way.z
	from = earth.beside(follow.z, follow.x * (0.72 if spread == 1.0 else 1.0), follow.y * 0.72 + star.rise * 0.2) # A climb keeps the plane below the headline.
	var want: Vector3 = up * (3.3 - star.soar) - ahead * 9.2 + way.x * follow.x * -0.05 * spread; var gaze: Vector3 = up * 0.9 + ahead * 14.0 + way.x * (star.pull.x * 0.25 + star.stick.x * 3.0) + up * star.stick.y # Lower behind a climb.
	look = look.lerp(gaze, 1.0 - exp(-d * 5.0)) if d > 0.0 else gaze
	tilt = lerpf(tilt, -star.bank * 0.16, 1.0 - exp(-d * 2.5)); away = eye.out(d); var r := away
	var near := Transform3D(Basis.looking_at(look - want, up).rotated((look - want).normalized(), -tilt), from + want)
	var pivot := from + up * 0.9
	if chase_pitch != 0.0:
		# Follow the nose up during a pull-up so we still see past the wings.
		var pitch: float = chase_pitch * (1.0 - star.soar)
		near = near.translated(-pivot).rotated(near.basis.x, pitch).translated(pivot)
	if facing or arrival > 0.0: near = toward_city(near, ahead, d)
	var side: Vector3 = (up * 0.72 - ahead * 0.62 + way.x * 0.30).normalized(); var there: Vector3 = side * earth.R * 3.6; var above: Vector3 = (up - side * up.dot(side)).normalized()
	var distant := Transform3D(Basis.looking_at(above * earth.R * 0.5 - there, above), there)
	home = Transform3D(Basis(near.basis.get_rotation_quaternion().slerp(distant.basis.get_rotation_quaternion(), r)), near.origin.lerp(distant.origin, r * r))
	eye.transform = eye.around(home, pivot.lerp(Vector3.ZERO, r * r), up.lerp(distant.basis.y, r).normalized()); eye.position = eye.position.normalized() * maxf(eye.position.length(), earth.R + earth.height(eye.position.normalized()) + 2.0) # Never into the ground.
	eye.fov = lerpf(64.0 + star.now.fov + 8.0 * (flight_speed - 1.0), 52.0, r) # Wider in a dive on the phone.
	if spread < 1.0:
		eye.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(eye.fov) / 2.0) / sqrt(spread)))
	env.fog_density = 0.0025 * (1.0 - r) * (1.0 - r); sky.set_shader_parameter("up", eye.position.normalized().lerp(up, 1.0 - r).normalized()); sky.set_shader_parameter("space", smoothstep(0.25, 0.8, r)); dome.position = eye.position
	star.scale = Vector3.ONE * (1.0 + 7.0 * r * r) # A toy plane that can be seen from space. It grows no faster than the camera leaves, so zooming out never enlarges it.
	var dive := clampf(flight_speed - 1.0, 0.0, 1.0)
	var fade := awake * (1.0 - smoothstep(0.0, 0.3, r))
	wind.update_wind(star, homing, dive, fade, d)
	var orbit := (eye.basis * Vector3(0.5, -0.55, -0.75)).normalized()
	var beam := (-up * 0.85 + ahead * 0.35 + way.x * 0.45).normalized()
	sun.basis = Basis.looking_at(beam.lerp(orbit, r).normalized(), ahead)
	# Only the aircraft see the lower sun, 38° above the left horizon.
	var side_light := (-up * 0.61 - ahead * 0.27 + way.x * 0.74).normalized()
	plane_light.basis = Basis.looking_at(side_light.lerp(orbit, r).normalized(), ahead)

# From H until the end of the lap the camera looks towards home. From far away that is the way over the horizon, with
# the plane below as usual. Closer in it rises and moves aside, so the city is in the middle and nothing covers it.
func toward_city(near: Transform3D, ahead: Vector3, d: float) -> Transform3D:
	var up := from.normalized()
	var flat := ahead.slide(up).normalized()
	var toward := (city_at - from).slide(up).normalized()
	if arrival == 0.0: city_way = toward; city_turn = flat.signed_angle_to(toward, up)
	# Turning at a steady pace when the plane passes over it, and never the long way round halfway.
	city_way = city_way.slide(up).normalized()
	city_way = city_way.rotated(up, clampf(city_way.signed_angle_to(toward, up), -d * 0.9, d * 0.9))
	city_turn += angle_difference(city_turn, flat.signed_angle_to(city_way, up))
	if arrival == 1.0: city_turn = wrapf(city_turn, -PI, PI)
	arrival = move_toward(arrival, 1.0 if facing else 0.0, d * 0.3)
	var t := smoothstep(0.0, 1.0, arrival)
	pops.aside = t
	if t == 0.0: return near
	var far := up.angle_to(city_at)
	var close := smoothstep(0.42, 0.16, far) * t
	var way := flat.rotated(up, city_turn * t)
	var there := from - way * 9.2 + up * lerpf(3.3, 8.5, close) + up.cross(way) * 6.0 * close
	var sight := (from + up * 0.9 + way * 14.0 - there).normalized().slerp((city_at - there).normalized(), smoothstep(0.55, 0.3, far) * t)
	# The usual view comes round first, so the two never add up to a fast swing.
	var round_it := Basis(up, city_turn * t)
	var usual := Transform3D(round_it * near.basis, from + round_it * (near.origin - from))
	return usual.interpolate_with(Transform3D(Basis.looking_at(sight, up), there), t)

const Modes := preload("res://plane/modes.gd")

# Flight and engine behavior stay the same for one or several active turns.
func mode() -> int:
	return Modes.SHOW if airshow else Modes.WORK if homing or planes.any(func(p): return p.turn != null) else Modes.FLY if piloted > 0.0 else Modes.IDLE

var was_homing := false

# How far along the way planes and new balloons already are.
func settled(at_crest: bool) -> float:
	# bend() keeps one extra sample. Preserve the camera's 1.5-unit sight line
	# at the crest, but let the wings anticipate the turn immediately.
	var lead := 0.5 if at_crest else 6.0
	var far: float = star.s + lead
	for p in planes: if p.visible: far = maxf(far, p.s + lead)
	for one in pops.balloons: if one.plane != null: far = maxf(far, one.s + 3.0)
	return far

# Where the planes are on the screen. The city names are drawn over everything, so they keep out of there.
func in_front() -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	for p in planes:
		if not p.visible or eye.is_position_behind(p.global_position): continue
		var at := eye.unproject_position(p.global_position)
		var wide := at.distance_to(eye.unproject_position(p.global_position + eye.global_basis.x * 2.6 * p.scale.x))
		boxes.append(Rect2(at - Vector2(wide, wide * 0.6), Vector2(wide * 2.0, wide * 1.2)))
	return boxes

func _process(d: float) -> void:
	clock += d; crew(d); awake = lerpf(awake, awake_to, 1.0 - exp(-d * 3.0)); flash.color.a *= exp(-d * 4.0)
	var quiet: bool = pops == live and not homing and act.busy < 0.05 and awake > 0.9 and not pops.unmet(star) and act.questions.is_empty()
	idle = idle + d if quiet else 0.0
	var before := city.label
	var point := city.update(homing)
	if home_warning > 0.0:
		home_warning = 0.0 if city.target != Vector3.ZERO else maxf(0.0, home_warning - d)
		if home_warning == 0.0: update_count()
	if homing and point == Vector3.ZERO:
		flight = Flight.FREE
		home_warning = 5.0
		foot.text = "Choose a home city in Settings → Home"
	elif homing != was_homing or homing and before != city.label:
		if homing and not was_homing and away >= 0.9: eye.home()
		if homing and not was_homing:
			facing = not eye.moved
			if flight == Flight.HOME: pops.sparkle(star, pops.DEPARTURE) # An airshow skips the departure roll.
		update_count()
	was_homing = homing
	if homing: city_at = point * (earth.R + 2.0) if arrival == 0.0 else city_at.slerp(point * (earth.R + 2.0), 1.0 - exp(-d * 3.0))
	var rolling := flight == Flight.ROLLING
	departure()
	var departing := flight == Flight.WAITING or flight == Flight.ROLLING
	if departing: point = Vector3.ZERO
	if point != earth.city:
		lap = 0.0
		earth.set_city(point, star.s, settled(rolling and flight == Flight.HOME))
	for p in planes: if p.turn != null and p.hear(said().get(p.turn, "")): pops.flash()
	if not departing and queued_stunts > 0: formation_stunt(d)
	var wait_for_group := departing or queued_stunts > 0
	piloted = maxf(0.0, piloted - d)
	var how := mode()
	star.step(d, awake, pops.unmet(star), null, how, wait_for_group, flight_speed)
	for p in planes:
		if p == star: continue
		p.scale = Vector3.ONE
		p.step(d, awake, pops.unmet(p), star, how, wait_for_group, flight_speed, spread < 1.0)
	if flight == Flight.HOME and star.speed * d > 0.0 and earth.circling(star.s):
		if lap == 0.0:
			greeted = false
		# The fireworks wait until the city is in the picture.
		if not greeted and (not facing or arrival > 0.7):
			greeted = true
			live.homecoming(point, eye, facing)
			heard.emit("arrive")
		lap += star.speed * d
		if home_stay == 0.0 and lap > TAU * earth.ORBIT: fly_home()
	if homing and lap > 0.0:
		stayed += d
		if home_stay > 0.0 and stayed >= home_stay: fly_home()
	if not homing: facing = false
	# The last move is still flying after the queue empties.
	if airshow and queued_stunts == 0 and star.stunt == "":
		airshow = false
		pops.sparkle(star, pops.FINALE)
	film(d)
	cities.shine(d, flight == Flight.HOME and lap > 0.0)
	earth.turn_names(eye, away)
	cities.place(eye, city, away, homing, d, earth.written(eye), in_front())
	instruments.step(d, star, earth.R, past.visible)
	earth.thin_clouds(away)
	pops.step(d, clock, star, eye, home, away)
	if check_headline and not pops.heads.is_empty():
		var h: Dictionary = pops.heads[-1]
		if h.root.is_visible_in_tree() and h.show > 0.9 and h.words.get_child_count() > 0 and h.words.get_child(0).scale.x > 0.5:
			print("floating headline")
			check_headline = false
	var full := get_viewport().get_visible_rect().size
	controls.position = Vector2((full.x - controls.size.x) / 2.0, full.y - 54.0)
	for a in [act, past]: a.position.x = (full.x - a.meter.size.x) / 2.0 - a.LEFT
	if arg("report", "") != "" and int(clock) != int(clock - d): print("AT ", int(clock), " FPS ", Engine.get_frames_per_second(), " SPEED ", snappedf(star.speed, 0.1), " REST ", snappedf(away, 0.01))
	if clock > float(arg("quit", "1e9")): get_tree().quit()
