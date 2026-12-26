# The camera, with Voyage's own controls: drag to look around, scroll or pinch to zoom, R or a double click to go back behind the plane.
# main.gd decides where it is when nobody touches it. This only holds how far it is turned and moved away from there.
extends "res://common/chase.gd"
const WHOLE := HOME.z * 79.2 # The whole Earth is in view, so there is nothing further out.
var homed := false

# Plane checks what was clicked before resetting the camera.
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.double_click: return
	super(e)

func zoom(by: float) -> void:
	super(by); want.z = minf(want.z, WHOLE)

func home() -> void:
	super(); homed = true

# How far out it is, from 0 behind the plane to 1 for the whole Earth. Untouched, it follows the given one.
func out(d: float, given: float) -> float:
	if not moved: want = Vector3(HOME.x, HOME.y, lerpf(HOME.z, WHOLE, given * given))
	var soft := 1.0 - exp(-d * (7.0 if moved else 2.2))
	view.x = lerpf(view.x, want.x, soft); view.y = lerpf(view.y, want.y, soft); view.z = exp(lerpf(log(view.z), log(want.z), soft))
	return sqrt(clampf(inverse_lerp(HOME.z, WHOLE, view.z), 0.0, 1.0))

# The given place, turned about the middle and moved closer.
func around(at: Transform3D, middle: Vector3, up: Vector3) -> Transform3D:
	var by := Basis(up, view.x); by = Basis((by * at.basis.x).normalized(), HOME.y - view.y) * by
	var near := minf(view.z / HOME.z, 1.0); by = Basis(by * at.basis.x, (near - 1.0) * 0.35) * by # Close in it looks lower, or the plane would slip under the controls.
	return Transform3D(by * at.basis, middle + (Basis(by * at.basis.x, (1.0 - near) * 0.35) * by) * (at.origin - middle) * near)
