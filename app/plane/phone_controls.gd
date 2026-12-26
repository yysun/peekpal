# Phone-only controls. Start on unhandled touches so an overlay button owns its
# whole press. Once a second finger joins, neither release can be a swipe.
extends RefCounted

const STEP := deg_to_rad(20.0)
const SWIPE := 96.0 # Logical pixels on the 1200-high landscape canvas.
var fingers := {}
var origin := Vector2.ZERO
var multi := false
var center := Vector2.ZERO
var span := 0.0
var remaining := 0.0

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

func release(e: InputEventScreenTouch, phone) -> void:
	if not fingers.has(e.index): return
	var view = phone.view
	if not e.canceled: camera(view)
	fingers.erase(e.index)
	if multi or e.canceled or view.photo:
		if multi or e.canceled: cancel_tap(view)
		if fingers.is_empty(): cancel()
		return
	var delta := e.position - origin
	if delta.length() < SWIPE: return
	cancel_tap(view)
	if absf(delta.y) > absf(delta.x) * 1.5:
		phone.change_speed(1 if delta.y < 0 else -1)
	elif absf(delta.x) > absf(delta.y) * 1.5:
		if view.homing: view.fly_home()
		view.idle = 0.0
		remaining += signf(delta.x) * STEP

func step(view, dt: float) -> void:
	camera(view)
	if view.homing: remaining = 0.0
	if remaining == 0.0: return
	var angle := clampf(remaining, -STEP * dt, STEP * dt)
	remaining -= angle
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
