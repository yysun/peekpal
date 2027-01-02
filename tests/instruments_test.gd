extends SceneTree
# I toggles the desktop flight instruments. The readings agree with the plane.
var v
func _initialize() -> void: run.call_deferred()

func check(ok: bool, what: String) -> void:
	if ok: return
	push_error(what); quit(1)

func fly(seconds: float) -> void:
	for i in int(seconds * 20): v._process(0.05)

func click(at: Vector2, to := at, twice := false) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.double_click = twice and down
		e.position = at if down else to; e.global_position = e.position
		root.push_input(e, true)

func press_i(shift := false, echo := false) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_I; e.pressed = true; e.shift_pressed = shift; e.echo = echo
	root.push_input(e, true)

func run() -> void:
	root.content_scale_size = Vector2i(1920, 1200)
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	for i in 5: await process_frame
	host.set_process(false); host.client.set_process(false)
	v = host.view; v.set_process(false); v.awake = 1.0; v.awake_to = 1.0
	fly(3.0)
	var panel = v.instruments
	var sky := Vector2(1500, 420)
	check(not panel.visible, "shown at startup")
	click(sky, sky + Vector2(80, 0)); fly(0.5)
	check(not panel.visible, "a drag showed them")
	click(v.eye.unproject_position(v.star.body.global_position)); fly(0.5)
	check(not panel.visible and v.hit_object, "a click on the plane showed them")
	fly(8.0)
	click(sky); fly(0.5)
	check(not panel.visible, "a sky click showed them")
	press_i(true); fly(0.5)
	check(not panel.visible, "Shift+I showed them")
	press_i(); fly(0.5)
	check(panel.visible and panel.modulate.a == 1.0, "I did not show them")
	press_i(false, true); fly(0.5)
	check(panel.visible, "key repeat hid them")
	click(sky); fly(0.5)
	check(panel.visible, "a sky click hid them")
	v.set_photo(true); press_i()
	check(not panel.is_visible_in_tree() and panel.on, "I changed the instruments in photo mode")
	v.set_photo(false)
	fly(30.0)
	check(panel.visible, "gone without pressing I")
	check(v.star.is_visible_in_tree() and v.star.body.visible and v.eye.is_position_in_frustum(v.star.body.global_position), "the plane left the picture")
	press_i(); fly(0.5)
	check(not panel.visible, "a second I did not hide them")
	click(sky); click(sky, sky, true); fly(0.5)
	check(not panel.visible, "a double click left them on")
	# The readings, with the plane held above the equator at longitude 0, flying east.
	var p = v.star
	p.position = Vector3(0, 0, v.earth.R + 20.0); p.scale = Vector3.ONE; p.body.transform = Transform3D.IDENTITY; p.speed = 6.2
	var level := Basis.looking_at(Vector3.RIGHT, Vector3.BACK)
	p.basis = level; panel.read(p, v.earth.R)
	check(absf(panel.heading - 90.0) < 0.1 and absf(panel.pitch) < 0.1 and absf(panel.roll) < 0.1, "wrong when level")
	check(absf(panel.feet - 2000.0) < 1.0 and absf(panel.speed_pt - 620.0) < 0.1, "wrong height or speed")
	for sample in [[0.0, 0.0], [0.93, 93.0], [1.0, 100.0], [4.0, 400.0], [9.3, 930.0], [28.0, 2800.0]]:
		p.speed = sample[0]
		panel.read(p, v.earth.R)
		check(is_equal_approx(panel.speed_pt, sample[1]), "wrong PT reading at speed " + str(p.speed))
	check(panel.latitude == "0.00°N" and panel.longitude == "0.00°E", "wrong coordinates at the origin")
	p.basis = level * Basis(Vector3.RIGHT, deg_to_rad(20)); panel.read(p, v.earth.R)
	check(absf(panel.pitch - 20.0) < 0.1, "nose up reads " + str(panel.pitch))
	p.basis = level * Basis(Vector3.BACK, deg_to_rad(-30)); panel.read(p, v.earth.R)
	check(absf(panel.roll - 30.0) < 0.1, "right wing down reads " + str(panel.roll))
	p.basis = Basis.looking_at(Vector3.UP, Vector3.BACK); panel.read(p, v.earth.R)
	check(minf(panel.heading, 360.0 - panel.heading) < 0.1, "north reads " + str(panel.heading))
	# Follow the body even when a stunt takes it off the route.
	p.body.global_position = v.earth.spot(43.65, -79.38) * (v.earth.R + 20.0)
	panel.read(p, v.earth.R)
	check(panel.latitude == "43.65°N" and panel.longitude == "79.38°W", "wrong coordinates over Toronto")
	p.body.global_position = v.earth.spot(-33.87, 151.21) * (v.earth.R + 20.0)
	panel.read(p, v.earth.R)
	check(panel.latitude == "33.87°S" and panel.longitude == "151.21°E", "wrong coordinates over Sydney")
	# Without an HDR screen the green is as drawn. With one it is brighter than white, over a cap on everything else.
	check(not v.get_window().hdr_output_requested, "requested HDR on a headless display")
	check(panel.light == 1.0 and panel.line.is_equal_approx(panel.GREEN) and not v.hdr.visible, "HDR without such a screen")
	panel.light = v.hdr.MOST
	check(absf(panel.line.srgb_to_linear().g - 1.75) < 0.01, "the green is not 1.75 times white")
	check(v.hdr.z_index > v.act.z_index and panel.z_index > v.hdr.z_index, "the cap is not between the words and the instruments")
	print("flight instruments passed"); quit()
