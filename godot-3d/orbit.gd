# The camera: drag to look around, right-drag to slide, scroll or pinch to zoom towards the pointer. R or a double click goes home.
# Until it is moved it drifts slowly by itself and leans towards the writing.
extends Camera3D
const HOME := Vector3(0.0, 0.0, 13.0) # Turn, height angle, distance.
const NEAREST := 2.0
var hole := Vector3.ZERO
var hole_size := 1.0
var sea := -5.0
var clock := 0.0
var lean := 0.0 # 0 to 1 while something is being written.
var jolt := 0.0
var want := HOME
var view := HOME
var want_pivot := Vector3.ZERO
var pivot := Vector3.ZERO
var free := 0.0 # 0 at home, 1 once moved.
var moved := false

func home() -> void:
	moved = false; want_pivot = Vector3.ZERO
	view.x = wrapf(view.x, -PI, PI); want = HOME

func turn(by: Vector2) -> void:
	moved = true; want.x -= by.x * 0.005; want.y = clampf(want.y + by.y * 0.005, -0.5, 1.5)

func slide(by: Vector2) -> void:
	moved = true
	var k := 2.0 * want.z * tan(deg_to_rad(fov) / 2.0) / get_viewport().get_visible_rect().size.y
	want_pivot = (want_pivot + (-basis.x * by.x + basis.y * by.y) * k).clamp(Vector3(-90, sea, -110), Vector3(90, 60, 60))

func zoom(by: float, pointer: Vector2) -> void:
	moved = true
	var was := want.z; want.z = clampf(was * by, NEAREST, 150.0)
	# What is under the pointer stays under it.
	var ray := project_ray_normal(pointer); var ahead := -basis.z
	want_pivot += (ray / maxf(ray.dot(ahead), 0.2) - ahead) * (was - want.z)
	# Closer than this, keep flying forward instead, on to the headline and the hole.
	if was * by < NEAREST: want_pivot += ray * (NEAREST - was * by) * 4.0
	want_pivot = want_pivot.clamp(Vector3(-90, sea, -110), Vector3(90, 60, 60))

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE) or (e.button_mask & MOUSE_BUTTON_MASK_LEFT and e.shift_pressed): slide(e.relative)
		elif e.button_mask & MOUSE_BUTTON_MASK_LEFT: turn(e.relative)
	elif e is InputEventMouseButton and e.pressed:
		var step: float = 0.1 * (e.factor if e.factor > 0.0 else 1.0)
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom(exp(-step), e.position)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom(exp(step), e.position)
		elif e.button_index == MOUSE_BUTTON_LEFT and e.double_click: home()
	elif e is InputEventPanGesture: zoom(exp(e.delta.y * 0.06), e.position)
	elif e is InputEventMagnifyGesture: zoom(1.0 / maxf(e.factor, 0.2), e.position)
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_R: home()

func step(d: float) -> void:
	clock += d
	var soft := 1.0 - exp(-d * 9.0) if moved else 1.0 - exp(-d * 3.0)
	view = view.lerp(want, soft); pivot = pivot.lerp(want_pivot, soft); free = lerpf(free, 1.0 if moved else 0.0, 1.0 - exp(-d * 3.0))
	var calm := 1.0 - free
	var x := view.x + sin(clock * 0.13) * 0.03 * calm; var y := view.y + (0.012 + sin(clock * 0.19) * 0.012) * calm
	var away := view.z + (0.25 - lean * 0.45) * calm
	var from := pivot + Vector3(sin(x) * cos(y), sin(y), cos(x) * cos(y)) * away
	from.y = maxf(from.y, sea + 0.7)
	if from.distance_to(hole) < hole_size * 3.5: from = hole + (from - hole).normalized() * hole_size * 3.5
	position = from + Vector3(sin(clock * 71.0), cos(clock * 57.0), 0) * jolt * jolt * 0.09
	basis = Basis.from_euler(Vector3(-y, x, sin(clock * 0.11) * 0.006 * calm))
