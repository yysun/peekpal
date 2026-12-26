# The camera flies behind the ship. Drag to look around, scroll or pinch to zoom, R or a double click to go back behind it.
# Close in it turns with the ship. Far out it holds still over the whole journey.
extends Camera3D
const HOME := Vector3(0.0, 0.13, 13.0) # Turn, height angle, distance.
const FARTHEST := 16000.0
var want := HOME
var view := HOME
var moved := false
var clock := 0.0
var jolt := 0.0
var rush := 0.0
var heading := Basis.IDENTITY
var ready_once := false
var sweep := 0.0
var duration := 0.0
var arc := Vector3.ZERO

func cruise(d: float) -> void:
	if moved: return
	# Pick a new arc only at home, where both position and velocity match.
	if sweep >= duration:
		sweep -= duration
		duration = randf_range(19.0, 26.0)
		arc = Vector3(randf_range(0.09, 0.137) * (-1 if randf() < 0.5 else 1),
			randf_range(0.01, 0.018), randf_range(0.8, 1.35))
	sweep += d
	var phase := TAU * smoothstep(0.0, duration, sweep)
	var pull := 1.0 - cos(phase)
	want = HOME + arc * Vector3(sin(phase), pull, pull)

func home() -> void:
	moved = false; view.x = wrapf(view.x, -PI, PI); want = HOME
	sweep = 0.0; duration = 0.0

func turn(by: Vector2) -> void:
	if OS.has_feature("movie"): return # A video is not steered by a stray pointer.
	if not moved: want = view
	moved = true; want.x -= by.x * 0.005; want.y = clampf(want.y + by.y * 0.005, -1.35, 1.5)

func zoom(by: float) -> void:
	if OS.has_feature("movie"): return
	if not moved: want = view
	moved = true; want.z = clampf(want.z * by, 4.5, FARTHEST)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT: turn(e.relative)
	elif e is InputEventMouseButton and e.pressed:
		var k: float = 0.12 * (e.factor if e.factor > 0.0 else 1.0)
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom(exp(-k))
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom(exp(k))
		elif e.button_index == MOUSE_BUTTON_LEFT and e.double_click: home()
	elif e is InputEventPanGesture: zoom(exp(e.delta.y * 0.07))
	elif e is InputEventMagnifyGesture: zoom(1.0 / maxf(e.factor, 0.2))
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_R: home()

func step(d: float, ship: Vector3, along: Basis, middle: Vector3) -> void:
	clock += d
	var soft := 1.0 - exp(-d * (7.0 if moved else 2.2))
	view.x = lerpf(view.x, want.x, soft); view.y = lerpf(view.y, want.y, soft); view.z = exp(lerpf(log(view.z), log(want.z), soft))
	var out := smoothstep(120.0, 900.0, view.z)
	if not ready_once: heading = along; ready_once = true
	heading = heading.slerp(along, (1.0 - exp(-d * 1.6)) * (1.0 - out)).orthonormalized()
	var level := Basis(Vector3.UP, atan2(heading.z.x, heading.z.z))
	var frame := heading.slerp(level, smoothstep(30.0, 200.0, view.z)).orthonormalized()
	var look := frame * Basis.from_euler(Vector3(-view.y, view.x, 0))
	# Looking ahead, the ship sits low in the picture and leaves the sky to the words.
	var lift := 3.1 * smoothstep(0.0, 1.0, cos(clampf(view.x, -PI, PI)) * 0.5 + 0.5) * minf(view.z / HOME.z, 1.6) * (1.0 - smoothstep(40.0, 150.0, view.z))
	var pivot := ship.lerp(middle, out) + frame.y * lift
	position = pivot + look.z * view.z + (look.x * sin(clock * 71.0) + look.y * cos(clock * 57.0)) * (jolt * jolt * 0.30 + rush * 0.006)
	basis = look; fov = 50.0 + rush * 7.0 * (1.0 - out)
