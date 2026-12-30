# Phone-only controls. Start on unhandled touches so an overlay button owns its
# whole press. Once a second finger joins, flight stays neutral until both lift.
extends RefCounted

# Logical pixels on the phone canvas (1200 on the short edge). Separate axes let a nearly
# vertical drag climb without breaking the route home.
const TAP := 30.0 # A finger that stays this close only taps.
const DEAD := 16.0
const FULL := 200.0
const SWIPE := 150.0 # One eighth of the short edge, before the steering origin can move.
const SWIPE_MS := 180
const TILT_DEAD := deg_to_rad(3.0)
const TILT_FULL := deg_to_rad(22.0)
const PULL_FULL := deg_to_rad(14.0) # Pulling back turns the screen away from the eyes, so a climb needs less.
const SETTLE := 0.4 # Seconds at a steady angle before tilt takes over. Moving restarts it, so a longer wait feels dead.
const READY := 0.5 # Seconds the wings take to fade after a new neutral angle.
const DESK_ANGLE := deg_to_rad(5.0) # Face up, with room for a case or camera bump.
const DESK_DRIFT := deg_to_rad(0.35)
const DESK_TIME := 2.0
const TURN_RATE := deg_to_rad(45.0)
const BANK := deg_to_rad(46.0) # Matches the wings at full stick.
const ROLL_TIME := 0.16
const CLIMB_RATE := 7.0
const SINK_RATE := 1.5 # Back to the usual height, gently enough to look level.
const MAX_LIFT := 20.0 # Above the route.
const MIN_LIFT := -22.0 # Terrain can stop a dive sooner.
const CLEAR := 5.0 # Always this far above the ground, also where a turn leads over other land.
const DIVE := 2.0 # How much faster a full dive is. A full climb is as much slower.
const GRAVITY := 0.06 # Change in squared cruise speed per unit of height.
const DRAG := 0.8 # Per second. After a dive the plane coasts for a few seconds.
const PILOTED := 30.0 # As long as the camera stays close behind the plane.
var flying := false
var gravity_frame := ""
var neutral := Vector3.ZERO
var steady := 0.0
var settling := false # Tilt waits for a steady angle.
var ready := 0.0 # Seconds left to show that it has one.
var desk_sample := Vector3.ZERO
var desk_time := 0.0
var lift := 0.0
var bank := 0.0
var stick := Vector2.ZERO # The pilot's input, even when lift is limited.
var swipe_until := 0
var felt := false # This step set the neutral angle or reached the ceiling.
var fingers := {}
var origin := Vector2.ZERO
var multi := false
var center := Vector2.ZERO
var span := 0.0

func cancel() -> void:
	fingers.clear()
	multi = false
	flying = false
	neutral = Vector3.ZERO
	steady = 0.0
	settling = false
	ready = 0.0
	desk_time = 0.0
	bank = 0.0
	stick = Vector2.ZERO
	swipe_until = 0

func press(e: InputEventScreenTouch, view) -> void:
	if fingers.is_empty():
		origin = e.position
		swipe_until = 0 if view.homing or view.airshow else Time.get_ticks_msec() + SWIPE_MS
	fingers[e.index] = e.position
	if fingers.size() > 2:
		cancel()
		return
	if fingers.size() == 2:
		multi = true
		swipe_until = 0
		cancel_tap(view)
		center = (finger(0) + finger(1)) * 0.5
		span = finger(0).distance_to(finger(1))

func finger(index: int) -> Vector2:
	return fingers.values()[index]

func cancel_tap(view) -> void:
	view.pressed_words = false
	view.clicked = null
	view.sky_pending = false
	view.sky_tap = false
	view.hit_object = false
	view.hit_plane = null

func drag(e: InputEventScreenDrag, view) -> void:
	if not fingers.has(e.index): return
	fingers[e.index] = e.position
	if not multi and origin.distance_to(e.position) > TAP: flying = true
	if multi or flying: cancel_tap(view)
	swipe(e.position, view)
	# The neutral point follows a finger that goes too far, so turning back works at once.
	origin = origin.clamp(e.position - Vector2(FULL, FULL), e.position + Vector2(FULL, FULL))

# Decide on the first fast stroke, even if the finger lifts between frames.
# A diagonal or busy plane uses up the gesture too. Never queue a surprise stunt.
func swipe(at: Vector2, view) -> void:
	if swipe_until == 0 or Time.get_ticks_msec() > swipe_until: return
	var offset := at - origin
	if offset.length() < SWIPE: return
	swipe_until = 0
	cancel_tap(view)
	if view.homing or view.airshow or view.queued_stunts > 0: return
	var plane = view.star
	if plane.stunt != "" or plane.pending != "" or plane.requested: return
	if plane.spin > 0.0 or plane.gust.active or plane.here < 0.95: return
	if absf(offset.x) >= 2.5 * absf(offset.y):
		plane.start_stunt("barrel", false, Vector2(signf(offset.x), 0))
	elif absf(offset.y) >= 2.5 * absf(offset.x):
		plane.start_stunt("loop" if offset.y > 0.0 else "outside_loop", false, Vector2(0, signf(offset.y)))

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
	if not e.canceled:
		camera(view)
		swipe(e.position, view) # The last few pixels may arrive only on lift.
	fingers.erase(e.index)
	if multi or e.canceled: cancel_tap(view)
	if fingers.is_empty():
		var on_desk := desk_time >= DESK_TIME
		cancel()
		# A tap or drag explicitly sets center. No startup delay here.
		if not e.canceled:
			neutral = Input.get_gravity()
			if not neutral.is_zero_approx():
				steady = SETTLE
				ready = READY
			# Tapping a resting phone must not turn the next pickup into a climb.
			if on_desk and not neutral.is_zero_approx() and desk_sample.angle_to(neutral) <= TILT_DEAD:
				desk_time = DESK_TIME

func axis(distance: float, dead := DEAD, full := FULL) -> float:
	return signf(distance) * clampf((absf(distance) - dead) / (full - dead), 0.0, 1.0)

# Gravity in screen axes, with +X toward the right edge and +Y toward the top.
func angles(g: Vector3) -> Vector2:
	match gravity_frame:
		"left": g = Vector3(g.y, -g.x, g.z)
		"right": g = Vector3(-g.y, g.x, g.z)
		"inverted": g = Vector3(-g.x, -g.y, g.z)
	return Vector2(atan2(g.x, Vector2(g.y, g.z).length()), atan2(-g.y, -g.z))

# A held turn or dive is valid input. Only a motionless, face-up phone can rest.
# The screen normal is the same in portrait and both landscape orientations.
func resting(g: Vector3, dt: float) -> bool:
	if desk_time >= DESK_TIME:
		if desk_sample.angle_to(g) <= TILT_DEAD: return true
		cancel() # Picked up. Settle in the new grip before allowing any steering.
	if dt > 0.1 or g.angle_to(Vector3.FORWARD) > DESK_ANGLE or Input.get_gyroscope().length() > deg_to_rad(1.0):
		desk_time = 0.0
	elif desk_time == 0.0 or desk_sample.angle_to(g) > DESK_DRIFT:
		desk_sample = g
		desk_time = dt
	else:
		desk_time += dt
	return desk_time >= DESK_TIME

func tilt(dt: float) -> Vector2:
	var g := Input.get_gravity()
	if g.is_zero_approx():
		cancel()
		return Vector2.ZERO
	if resting(g, dt):
		ready = 0.0
		return Vector2.ZERO
	# Ignore the rotation from picking up the phone and turning it sideways.
	if steady < SETTLE:
		if neutral.is_zero_approx() or neutral.angle_to(g) > TILT_DEAD:
			neutral = g
			steady = 0.0
		else:
			steady += dt
			if steady >= SETTLE:
				neutral = g
				ready = READY
				felt = g.angle_to(Vector3.FORWARD) > DESK_ANGLE # Not on a desk.
		settling = steady < SETTLE
		return Vector2.ZERO
	var start := angles(neutral)
	var now := angles(g)
	var pull := angle_difference(start.y, now.y)
	return Vector2(axis(now.x - start.x, TILT_DEAD, TILT_FULL),
		axis(pull, TILT_DEAD, PULL_FULL if pull > 0.0 else TILT_FULL))

# Look across the wings as well as straight ahead. A ridge can miss the fuselage.
func ground_under(earth, at: Vector3, wing: Vector3) -> float:
	return maxf(earth.height(at.normalized()), maxf(earth.height((at + wing).normalized()), earth.height((at - wing).normalized())))

func keep_clear(plane, earth) -> float:
	var way: Vector3 = earth.ahead(plane.s) * maxf(plane.speed, 6.0)
	var wing := way.cross(plane.position).normalized() * 2.35 # Half the wingspan.
	var ground := maxf(0.0, ground_under(earth, plane.position, wing))
	var base: float = earth.R - earth.at(plane.s).length()
	# The spring can lag the target on a sharp turn. Keep the actual plane clear too.
	plane.off.y = maxf(plane.off.y, base + ground + CLEAR)
	for t in [0.4, 0.8, 1.2, 1.6]:
		ground = maxf(ground, ground_under(earth, plane.position + way * t, wing))
	return base + ground + CLEAR - plane.place.y

# Cruise is 1 in every activity mode. Trade kinetic energy (speed squared)
# against height above the route. Autopilot and terrain corrections are powered.
func fly(view, floor_height: float, dt: float) -> float:
	var speed: float = view.flight_speed
	var pitch := stick.y
	if pitch > 0.0:
		# Keep the nose up through a sustained climb. Ease off near stall speed.
		pitch *= smoothstep(0.4, 0.62, speed)
	var climb := 0.0
	if stick.y == 0.0:
		lift = move_toward(lift, 0.0, SINK_RATE * dt)
	else:
		var bottom := clampf(floor_height, MIN_LIFT, 0.0)
		lift = maxf(lift, bottom)
		var height := clampf(lift + pitch * CLIMB_RATE * minf(speed, 1.5) * dt, bottom, MAX_LIFT)
		climb = height - lift
		if climb > 0.0 and height == MAX_LIFT: felt = true
		lift = height
	# Engine assist sustains a low pass. Pulling hard or banking costs speed.
	var up := maxf(stick.y, 0.0)
	var down := maxf(-stick.y, 0.0)
	var power := 1.0 + 3.5 * down * down - 0.2 * up * up
	power -= 0.2 * pow(bank / BANK, 2)
	# On a pull-up, spend the extra speed on height before returning to cruise.
	var drag := DRAG * (1.0 - 0.5 * up)
	var energy := lerpf(speed * speed, power, 1.0 - exp(-drag * dt)) - GRAVITY * climb
	view.flight_speed = sqrt(clampf(energy, 1.0 / (DIVE * DIVE), DIVE * DIVE))
	if stick == Vector2.ZERO and absf(view.flight_speed - 1.0) < 0.005: view.flight_speed = 1.0
	return pitch

func step(phone, dt: float) -> void:
	var view = phone.view
	camera(view)
	felt = false
	settling = false
	ready = maxf(ready - dt, 0.0)
	stick = Vector2.ZERO # Drag right to turn right, down to pull the nose up.
	if phone.suspended or phone.panel.visible or phone.candidate != "":
		cancel()
	elif fingers.is_empty():
		# Fly home steers by itself. Tilt starts again from the angle held when it ends.
		if view.homing: cancel()
		else: stick = tilt(dt)
	elif flying and not multi and fingers.size() == 1:
		var offset := finger(0) - origin
		stick = Vector2(axis(offset.x), axis(offset.y))
	# Roll into the turn. Releasing the controls still holds the chosen course.
	if bank * stick.x <= 0.0: bank = 0.0
	bank = lerpf(bank, stick.x * BANK, 1.0 - exp(-dt / ROLL_TIME))
	var floor_height := keep_clear(view.star, view.earth)
	var pitch := fly(view, floor_height, dt)
	for plane in view.planes:
		if not plane.visible: continue
		plane.stick = Vector2(stick.x, pitch)
		plane.lift = maxf(lift, floor_height if plane == view.star else keep_clear(plane, view.earth))
	if stick == Vector2.ZERO: return
	if flying:
		phone.peek = 0
		view.piloted = PILOTED # Only a deliberate drag raises idle speed for 30 seconds.
	view.idle = 0.0
	if stick.x == 0.0: return
	if view.homing: view.fly_home() # Only a sideways drag gets here on the way home.
	# A coordinated turn widens at speed. Cap the rate at low airspeed.
	var angle := clampf(tan(bank) / (tan(BANK) * view.flight_speed), -1.0, 1.0) * TURN_RATE * dt
	var earth = view.earth
	# Pivot the route about the lead's local vertical. Unlike a future bend,
	# this starts now even at idle, without displacing the lead along the globe.
	var rotation := Basis(earth.at(view.star.s).normalized(), -angle)
	for sample in earth.way:
		sample.dir = (rotation * sample.dir).normalized()
		sample.head = (rotation * sample.head).normalized()
	earth.aim = rotation * earth.aim
	for item in view.live.balloons:
		if item.plane != null:
			item.node.position = rotation * item.node.position
			item.node.basis = rotation * item.node.basis
	for i in view.live.balloons.size():
		earth.stops[i] = view.live.balloons[i].node.position
