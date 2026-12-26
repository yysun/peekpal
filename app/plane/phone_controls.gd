# Phone-only controls. Start on unhandled touches so an overlay button owns its
# whole press. Once a second finger joins, flight stays neutral until both lift.
extends RefCounted

# Logical pixels on the 1200-high phone canvas. Separate axes let a nearly
# vertical drag adjust speed without breaking the route home.
const DEAD := 36.0
const FULL := 240.0
const TURN_RATE := deg_to_rad(36.0)
const SPEED_RATE := 0.6
var fingers := {}
var origin := Vector2.ZERO
var multi := false
var center := Vector2.ZERO
var span := 0.0

func cancel() -> void:
	fingers.clear()
	multi = false

func press(e: InputEventScreenTouch, view) -> void:
	if fingers.is_empty(): origin = e.position
	fingers[e.index] = e.position
	if fingers.size() > 2:
		cancel()
		return
	if fingers.size() == 2:
		multi = true
		cancel_tap(view)
		center = (finger(0) + finger(1)) * 0.5
		span = finger(0).distance_to(finger(1))

func finger(index: int) -> Vector2:
	return fingers.values()[index]

func cancel_tap(view) -> void:
	view.clicked = null
	view.sky_pending = false
	view.hit_object = false
	view.hit_plane = null

func drag(e: InputEventScreenDrag, view) -> void:
	if not fingers.has(e.index): return
	var by: Vector2 = e.position - fingers[e.index]
	fingers[e.index] = e.position
	if multi or origin.distance_to(e.position) > 30.0: cancel_tap(view)
	if view.photo and not multi: view.eye.turn(by)

# Sample both fingers together so parallel drags don't briefly zoom the camera.
func camera(view) -> void:
	if fingers.size() != 2: return
	var middle := (finger(0) + finger(1)) * 0.5
	var width := finger(0).distance_to(finger(1))
	if middle != center: view.eye.turn(middle - center)
	if span > 10.0 and width > 10.0 and width != span: view.eye.zoom(span / width)
	center = middle
	span = width

func release(e: InputEventScreenTouch, view) -> void:
	if not fingers.has(e.index): return
	if not e.canceled: camera(view)
	fingers.erase(e.index)
	if multi or e.canceled: cancel_tap(view)
	if fingers.is_empty(): cancel()

func axis(distance: float) -> float:
	return signf(distance) * clampf((absf(distance) - DEAD) / (FULL - DEAD), 0.0, 1.0)

func step(phone, dt: float) -> void:
	var view = phone.view
	camera(view)
	if multi or fingers.size() != 1 or view.photo: return
	var offset := finger(0) - origin
	var steer := axis(offset.x)
	var throttle := -axis(offset.y)
	if steer == 0.0 and throttle == 0.0: return
	phone.peek = Time.get_ticks_msec() + 5000
	view.idle = 0.0
	if throttle != 0.0: phone.set_speed(view.flight_speed + throttle * SPEED_RATE * dt)
	if steer == 0.0: return
	if view.homing: view.fly_home()
	var angle := steer * TURN_RATE * dt
	var earth = view.earth
	# Pivot the route about the lead's local vertical. Unlike a future bend,
	# this starts now even at idle, without displacing the lead along the globe.
	var rotation := Basis(earth.at(view.star.s).normalized(), -angle)
	for sample in earth.way:
		sample.dir = (rotation * sample.dir).normalized()
		sample.head = (rotation * sample.head).normalized()
	earth.aim = rotation * earth.aim
	for plane in view.planes:
		if plane.visible: plane.bank += angle * 2.0
	for item in view.live.items + view.live.balloons:
		if item.plane != null:
			item.node.position = rotation * item.node.position
			item.node.basis = rotation * item.node.basis
	for i in view.live.balloons.size():
		earth.stops[i] = view.live.balloons[i].node.position
