# Both viewers sample the rendered cloud shapes after the formation has moved.
extends Node3D

const FIRST_BANK := 65.0
const ENTRY := 0.08 # Ignore slivers where only the skin of the fuselage touches.
const MAX_WAKES := 16 # Eight active planes and room for departing planes.
const TIP := Vector3(2.25, -0.12, -0.2)
const PUFFS := preload("res://plane/earth.gd").PUFFS

# Inverse ellipsoids in layer space let the low banks drift without rebuilding them.
class Field:
	var layer: Node3D
	var cloud := ShaderMaterial.new()
	var puffs: Array[Transform3D] = []
	var centers := PackedVector3Array()
	var outer_radius := 0.0

	func _init(root: Node3D, spots: Array[Transform3D]) -> void:
		layer = root
		var field: MultiMeshInstance3D = layer.get_child(0)
		var sphere: SphereMesh = field.multimesh.mesh
		var shape := Basis.from_scale(Vector3(sphere.radius, sphere.height / 2.0, sphere.radius))
		for i in spots.size():
			var puff := spots[i]
			if i % PUFFS == 2: centers.append(puff.origin)
			puff.basis *= shape
			# Reject planes above the tallest puff, allowing for a banked wingtip.
			outer_radius = maxf(outer_radius, puff.origin.length() + puff.basis.x.length() + TIP.length())
			puffs.append(puff.affine_inverse())
		cloud.shader = preload("res://plane/cloud.gdshader")
		field.material_override = cloud

	# Use the union so overlapping puffs give one bump. Center, left tip, right tip.
	func contact(body: Node3D) -> Vector3:
		var pose := layer.global_transform.affine_inverse() * body.global_transform
		var left := pose * Vector3(-TIP.x, TIP.y, TIP.z)
		var right := pose * TIP
		var depth := Vector3.ZERO
		for i in centers.size():
			if centers[i].distance_squared_to(pose.origin) > 17.0 * 17.0: continue
			for j in PUFFS:
				var inv := puffs[i * PUFFS + j]
				depth.x = maxf(depth.x, 1.0 - (inv * pose.origin).length())
				depth.y = maxf(depth.y, 1.0 - (inv * left).length())
				depth.z = maxf(depth.z, 1.0 - (inv * right).length())
		return depth

class Crossing:
	var turn
	var vapor: Array[CPUParticles3D] = []
	var clear_time := 1.0
	var bump := 0.0
	var strength := 0.0
	var side := 1.0
	var entry := Vector3.ZERO
	var tail := Vector3.ZERO
	var wake := 0.0

signal lead_entered
var enabled := true
var view
var passes: Dictionary[Node3D, Crossing] = {}
var low: Field
var cruise: Field
var bank := Node3D.new()
var next_bank := FIRST_BANK
var wind := RandomNumberGenerator.new()
var starts := PackedVector4Array()
var ends := PackedVector4Array()
var puff := QuadMesh.new()
var followed: Node3D
var veil := ColorRect.new()
var filter := AudioEffectLowPassFilter.new()
var bus: StringName
var mist := 0.0
var deep := false
var sunlight := 0.0
var flow := 0.0
var mask := SubViewport.new()
var letters := Camera3D.new()

func _ready() -> void:
	view = get_parent()
	var earth = view.earth
	low = Field.new(earth.low_clouds, earth.low_puffs)
	earth.clouds.get_child(0).material_override = low.cloud
	wind.seed = 42
	add_child(bank)
	bank.hide()
	var spots: Array[Transform3D] = []
	# Stagger the lobes in height and distance so the formation meets them in sequence.
	for lobe in [Vector4(0, -0.6, 0, 3.1), Vector4(-9, 1, 2, 2.6), Vector4(10, 0.5, -2, 2.4)]:
		earth.add_cloud(spots, Transform3D(Basis.from_scale(Vector3.ONE * lobe.w), Vector3(lobe.x, lobe.y, lobe.z)), wind)
	earth.scatter_clouds(spots, bank)
	cruise = Field.new(bank, spots)
	starts.resize(MAX_WAKES)
	ends.resize(MAX_WAKES)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var haze := ShaderMaterial.new()
	haze.shader = preload("res://plane/mist.gdshader")
	# Two scales of the same seamless noise drift past the camera at different speeds.
	var noise := FastNoiseLite.new()
	noise.frequency = 0.026
	noise.fractal_octaves = 4
	var billows := NoiseTexture2D.new()
	billows.width = 256
	billows.height = 256
	billows.seamless = true
	billows.noise = noise
	haze.set_shader_parameter("billows", billows)
	veil.material = haze
	# Share the flight's 3D scene so the mask follows the actual letters, including their entrance and exit.
	mask.transparent_bg = true
	mask.gui_disable_input = true
	mask.msaa_3d = Viewport.MSAA_4X
	mask.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(mask)
	letters.cull_mask = preload("res://plane/pops.gd").HEADLINE_LAYER
	mask.add_child(letters)
	for material in [low.cloud, cruise.cloud, haze]:
		material.set_shader_parameter("headline_mask", mask.get_texture())
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.hide()
	view.layer.add_child(veil)
	view.layer.move_child(veil, 0) # Keep instruments and status above the mist.
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = soft
	mat.vertex_color_use_as_albedo = true
	puff.material = mat
	# Filter only the propeller. Music, alerts and spoken headlines stay clear.
	var index := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index, "Propeller")
	bus = AudioServer.get_bus_name(index)
	AudioServer.add_bus_effect(index, filter)
	AudioServer.set_bus_bypass_effects(index, true)
	view.engine.bus = bus

func _exit_tree() -> void:
	var index := AudioServer.get_bus_index(bus)
	if index > 0: AudioServer.remove_bus(index)

func emitters(pass_by: Crossing) -> void:
	for i in 2:
		var tip := CPUParticles3D.new()
		tip.emitting = false
		tip.local_coords = false
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tip.mesh = puff
		tip.amount = 26
		tip.spread = 18
		tip.color_ramp = Gradient.new()
		tip.color_ramp.colors = PackedColorArray([Color(0.85, 0.96, 1, 0.13), Color(1, 1, 1, 0)])
		tip.scale_amount_curve = Curve.new()
		tip.scale_amount_curve.max_value = 1.5
		tip.scale_amount_curve.add_point(Vector2(0, 0.22))
		tip.scale_amount_curve.add_point(Vector2(1, 1.4))
		add_child(tip)
		pass_by.vapor.append(tip)

# Once visible the bank stays put. Steering around it must really miss.
func place_bank() -> float:
	var left: float = next_bank - view.star.s
	if left < -38.0:
		bank.hide()
		next_bank = view.star.s + wind.randf_range(155.0, 210.0)
		return 0.0
	if left > 95.0: return 0.0
	if not bank.visible:
		var offset: Vector2 = view.star.offset_at(next_bank)
		if next_bank > FIRST_BANK: offset.x += wind.randf_range(-12, 12)
		bank.transform = Transform3D(view.earth.frame(next_bank), view.earth.beside(next_bank, offset.x, offset.y))
		bank.show()
	return smoothstep(-38.0, -23.0, left) * (1.0 - smoothstep(68.0, 95.0, left))

func _process(dt: float) -> void:
	var opacity := place_bank()
	var flying: bool = enabled and view.away < 0.3 and view.awake_to > 0.0
	var depth := 0.0
	var count := 0
	for plane in view.planes:
		var active: bool = flying and plane.visible and plane.body.visible
		if not active and not passes.has(plane): continue
		var crossing: Crossing = passes.get(plane)
		if crossing == null or (plane.turn != null and crossing.turn != plane.turn):
			var fresh := Crossing.new()
			if crossing != null:
				# Reuse the two emitters. A task starting in a cloud must not trigger another tap.
				fresh.vapor = crossing.vapor
				fresh.clear_time = crossing.clear_time
			crossing = fresh
			passes[plane] = crossing
		crossing.turn = plane.turn
		var hit := Vector3.ZERO
		var body: Node3D = plane.body
		if active:
			if body.global_position.length() <= low.outer_radius: hit = low.contact(body)
			if opacity > 0.0: hit = hit.max(cruise.contact(body))
		react(plane, crossing, hit, active, dt)
		if plane == view.star: depth = hit.x
		if crossing.wake > 0.0 and count < MAX_WAKES:
			var a := crossing.entry
			var b := crossing.tail
			starts[count] = Vector4(a.x, a.y, a.z, crossing.wake)
			ends[count] = Vector4(b.x, b.y, b.z, crossing.strength)
			count += 1
	follow_headline()
	for field in [low, cruise]:
		if not field.layer.visible: continue
		var cloud: ShaderMaterial = field.cloud
		cloud.set_shader_parameter("plane", view.star.body.global_position)
		cloud.set_shader_parameter("opacity", view.earth.cloud_opacity * (opacity if field == cruise else 1.0))
		cloud.set_shader_parameter("wake_count", count)
		if count > 0:
			cloud.set_shader_parameter("starts", starts)
			cloud.set_shader_parameter("ends", ends)
	if followed != view.star or not flying:
		followed = view.star
		mist = 0.0
		deep = false
		sunlight = 0.0
	haze_step(smoothstep(ENTRY, 0.55, depth), dt)

func follow_headline() -> void:
	var active: bool = not view.pops.heads.is_empty() and view.earth.cloud_opacity > 0.0
	if active != (mask.render_target_update_mode == SubViewport.UPDATE_ALWAYS):
		mask.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
		for material in [low.cloud, cruise.cloud, veil.material]:
			material.set_shader_parameter("has_headline", active)
	if not active: return
	var eye: Camera3D = view.eye
	var size := eye.get_viewport().get_visible_rect().size
	mask.size = Vector2i((size * (192.0 / minf(size.x, size.y))).round())
	letters.global_transform = eye.global_transform
	letters.set_perspective(eye.fov, eye.near, eye.far)

func react(plane: Node3D, c: Crossing, hit: Vector3, active: bool, dt: float) -> void:
	var body: Node3D = plane.body
	var rush := clampf(maxf(view.flight_speed - 1.0, (plane.speed - 4.0) / 8.0), 0.0, 1.0)
	if c.vapor.is_empty() and (hit.y > 0 or hit.z > 0): emitters(c)
	wisps(c, body, hit, rush)
	var free: bool = active and not plane.gust.active and plane.stunt == "" and plane.spin == 0
	if not active:
		c.clear_time = 0.0
		c.wake = 0.0
	elif hit.x > ENTRY:
		if c.clear_time >= 0.65 or c.wake == 0.0:
			c.entry = body.global_position
			c.strength = 1.0 + rush
			if c.clear_time >= 0.65 and free:
				c.bump = 0.55
				c.side = -1.0 if hit.y > hit.z else 1.0
				if plane == view.star: lead_entered.emit()
		c.tail = body.global_position
		c.wake = move_toward(c.wake, 1.0, dt * 8.0)
		c.clear_time = 0.0
	else:
		if hit.x == 0.0: c.clear_time += dt
		c.wake = move_toward(c.wake, 0.0, dt * 0.65)
	# The plane rebuilds its body pose each frame. Never accumulate roll or alter heading.
	if not free: c.bump = 0.0
	if c.bump > 0.0:
		var t := 1.0 - c.bump / 0.55
		var pulse := sin(t * TAU) * sin(t * PI) * c.strength
		body.rotation.z += c.side * pulse * 0.085
		body.position.y += pulse * 0.13
		c.bump = maxf(0.0, c.bump - dt)

func wisps(c: Crossing, body: Node3D, hit: Vector3, rush: float) -> void:
	for i in c.vapor.size():
		var tip := c.vapor[i]
		tip.emitting = hit[i + 1] > 0.0
		if not tip.emitting: continue
		var sign_x := -1.0 if i == 0 else 1.0
		tip.global_position = body.to_global(Vector3(TIP.x * sign_x, TIP.y, TIP.z))
		# Opposite curls shed by the two wingtips.
		var phase: float = view.clock * 13.0
		tip.direction = body.global_basis * Vector3(sign_x * cos(phase) * 0.45, sin(phase) * 0.45, 1)
		tip.gravity = body.global_basis * Vector3(sign_x * 3.5, 1.8, 0)
		tip.initial_velocity_min = 1.0 + rush
		tip.initial_velocity_max = 2.0 + rush
		tip.lifetime = 0.5 + 0.4 * rush

func haze_step(target: float, dt: float) -> void:
	mist = lerpf(mist, target, 1.0 - exp(-dt * (12.0 if target > mist else 5.0)))
	if mist < 0.003: mist = 0.0
	# Only a substantial crossing earns a break of light. A wing graze or camera
	# change cannot trigger it, and the propeller recovers independently of the light.
	if target > 0.0:
		if mist > 0.55: deep = true
		sunlight = 0.0
	elif deep:
		deep = false
		sunlight = 1.0
	else:
		sunlight = maxf(0.0, sunlight - dt / 0.75)
	var bus_index := AudioServer.get_bus_index(bus)
	var bypass := mist == 0.0
	if AudioServer.is_bus_bypassing_effects(bus_index) != bypass:
		AudioServer.set_bus_bypass_effects(bus_index, bypass)
	if mist > 0.0: filter.cutoff_hz = 16000.0 * pow(0.025, mist)
	veil.visible = mist > 0.0 or sunlight > 0.0
	if not veil.visible: return
	flow = fmod(flow + dt * clampf(view.star.speed / 6.2, 0.55, 2.2), 16.0)
	var light: Vector3 = view.eye.global_basis.inverse() * view.sun.global_basis.z
	veil.material.set_shader_parameter("sun", Vector2(light.x, -light.y))
	veil.material.set_shader_parameter("flow", flow)
	veil.material.set_shader_parameter("mist", mist)
	veil.material.set_shader_parameter("sunlight", sunlight)
