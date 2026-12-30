# Fly a real formation, then move the camera between planes during a crossing.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var count := AudioServer.bus_count
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	if not formation(host.view): quit(1); return
	if not headline_mask(host.view): quit(3); return
	host.view.free()
	if AudioServer.bus_count != count: quit(2); return
	print("Clouds passed")
	quit()

func headline_mask(scene) -> bool:
	var clouds = scene.clouds
	scene.display_headline("Ready to fly", [{"name":"Controls"}])
	clouds.follow_headline()
	assert(clouds.mask.render_target_update_mode == SubViewport.UPDATE_ALWAYS)
	assert(clouds.letters.global_transform.is_equal_approx(scene.eye.global_transform))
	assert(is_equal_approx(clouds.letters.fov, scene.eye.fov))
	var headline: Dictionary = scene.pops.heads[-1]
	for group in [headline.words, headline.parts]:
		assert(group.get_child_count() > 0)
		for mesh in group.get_children():
			assert(mesh.layers == clouds.letters.cull_mask)
			assert(mesh.layers & scene.eye.cull_mask)
	assert(not (clouds.bank.get_child(0).layers & clouds.letters.cull_mask))
	for material in [clouds.low.cloud, clouds.cruise.cloud, clouds.veil.material]:
		assert(material.get_shader_parameter("has_headline"))
		assert(material.get_shader_parameter("headline_mask") == clouds.mask.get_texture())
	scene.display_headline("")
	clouds.follow_headline()
	assert(clouds.mask.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	for material in [clouds.low.cloud, clouds.cruise.cloud, clouds.veil.material]:
		assert(not material.get_shader_parameter("has_headline"))
	return true

func formation(scene) -> bool:
	var clouds = scene.clouds
	# Both drifting layers and the bank ahead need the same height data for continuous shading.
	for layer in [scene.earth.clouds, scene.earth.low_clouds, clouds.bank]:
		var field: MultiMeshInstance3D = layer.get_child(0)
		assert(field.multimesh.use_custom_data)
		assert(field.material_override.shader == preload("res://plane/cloud.gdshader"))
	assert(clouds.low.centers.size() == 210)
	for i in clouds.low.centers.size():
		var altitude: float = clouds.low.centers[i].length() - scene.earth.R
		if i % 4 == 0: assert(altitude >= 13.0 and altitude < 21.02)
		else: assert(altitude >= 5.5 and altitude < 8.52)
	var dt := 1.0 / 30
	var engine := AudioServer.get_bus_index(scene.engine.bus)
	assert(engine > 0 and scene.music.bus != scene.engine.bus)
	scene.awake = 1.0
	scene.awake_to = 1.0
	scene.act.receive("turn.started", {"turn":"lead", "app":scene.star.app})
	scene.act.receive("turn.started", {"turn":"one", "app":"claude"})
	scene.act.receive("turn.started", {"turn":"two", "app":"codex"})
	# Isolate the first bank. A random route can also cross a drifting
	# cloud before the bank. Test that layer separately below.
	var low_radius = clouds.low.outer_radius
	clouds.low.outer_radius = 0.0
	var entries := {}
	var overlapping := false
	var exits := 0
	for i in 450:
		scene._process(dt)
		assert(not scene.streaks.visible) # The work burst stays local.
		var before: float = clouds.sunlight
		clouds._process(dt)
		if clouds.sunlight > before: exits += 1
		var wakes := 0
		for plane in scene.planes:
			var crossing = clouds.passes[plane]
			if crossing.wake > 0.0: wakes += 1
			if crossing.bump > 0.0 and not entries.has(plane.turn): entries[plane.turn] = i
		if wakes > 1: overlapping = true
		if not entries.has("lead"):
			assert(clouds.mist == 0.0 and clouds.sunlight == 0.0 and AudioServer.is_bus_bypassing_effects(engine))
	assert(entries.size() == 3 and overlapping and exits == 1)
	assert(entries.one != entries.two and entries.lead > maxi(entries.one, entries.two))
	assert(clouds.mist == 0.0 and not clouds.veil.visible)
	for plane in scene.planes:
		var crossing = clouds.passes[plane]
		assert(crossing.wake == 0.0 and crossing.bump == 0.0)
		for tip in crossing.vapor: assert(not tip.emitting)

	# A spiral dive gets screen streaks only in its descent window.
	scene.star.start_manual("spiral_dive")
	var peak := 0.0
	for i in 120:
		scene._process(dt)
		if scene.streaks.visible:
			assert(scene.star.stunt == "spiral_dive" and scene.star.elapsed >= 2.1 and scene.star.elapsed <= 3.31)
			peak = maxf(peak, scene.streaks.speed)
	assert(peak > 0.9 and not scene.streaks.visible)

	clouds.low.outer_radius = low_radius
	var lead = scene.star
	var wing = scene.pilot("one")
	var here: Transform3D = scene.earth.low_clouds.global_transform * scene.earth.low_puffs[2].orthonormalized()
	for i in 10:
		wing.body.global_transform = here
		clouds._process(dt)
	assert(clouds.passes[wing].bump > 0.0 and clouds.passes[lead].bump == 0.0)
	assert(clouds.mist == 0.0 and clouds.sunlight == 0.0 and AudioServer.is_bus_bypassing_effects(engine))
	scene.take_lead(wing)
	for i in 6: clouds._process(dt)
	assert(clouds.mist > 0.55 and not AudioServer.is_bus_bypassing_effects(engine))
	scene.take_lead(lead)
	clouds._process(dt)
	assert(clouds.mist == 0.0 and clouds.sunlight == 0.0 and AudioServer.is_bus_bypassing_effects(engine))
	wing.turn = "new"
	wing.body.global_transform = here.translated_local(Vector3.UP * 24.0)
	clouds._process(dt)
	assert(clouds.passes[wing].wake == 0.0 and clouds.passes[wing].bump == 0.0)
	return true
