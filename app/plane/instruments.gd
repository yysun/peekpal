# Green lines, as on a fighter's head-up display, for the plane in focus.
# The feel of a flight simulator, not a measurement: the scales are made up, so that a small Earth reads like a light plane's flight.
extends Node2D
const GREEN := Color(0.42, 1.0, 0.52)
const INK := Color(0.0, 0.10, 0.07, 0.9) # Around every line, or bright clouds would swallow the green.
const BOX := Vector2(430, 294)
const BALL := Vector2(215, 104)
const ROUND := 82.0
const PITCH := 1.7 # Pixels per degree.
const POINTS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
var font: Font
var margin := Vector2(96, 84) # From the lower left corner.
var on := false
var line := GREEN
var light := 1.0: # Above 1 it is brighter than white, on an HDR screen.
	set(value):
		light = value
		var c := GREEN.srgb_to_linear()
		line = Color(c.r * light, c.g * light, c.b * light).linear_to_srgb()
var knots := 0.0
var feet := 0.0
var heading := 0.0 # Degrees clockwise from north.
var latitude := ""
var longitude := ""
var pitch := 0.0 # Degrees, nose up.
var roll := 0.0 # Degrees, right wing down.

func _init() -> void:
	visible = false
	modulate.a = 0.0

func tap() -> void: on = not on

func step(d: float, plane: Node3D, ground: float, hidden: bool) -> void:
	modulate.a = move_toward(modulate.a, 1.0 if on and not hidden else 0.0, d * 4.0)
	visible = modulate.a > 0.0
	if not visible: return
	read(plane, ground)
	position = Vector2(margin.x, get_viewport_rect().size.y - margin.y - BOX.y * scale.y)
	queue_redraw()

func read(plane: Node3D, ground: float) -> void:
	# About 70 knots idle and 120 at work. Below that it is only getting ready.
	knots = minf(plane.speed * 80.0, 60.0 + plane.speed * 10.0)
	# The body also flies the stunts, so a loop shows on the altimeter and the ball.
	var at: Vector3 = plane.body.global_position
	feet = maxf(at.length() - ground, 0.0) * 100.0
	var up := at.normalized()
	# Inverse of Earth.spot(), with north along +Y and Greenwich along +Z.
	var lat := rad_to_deg(asin(clampf(up.y, -1.0, 1.0)))
	var lon := rad_to_deg(atan2(up.x, up.z))
	latitude = "%.2f°%s" % [absf(lat), "S" if lat < 0 else "N"]
	longitude = "%.2f°%s" % [absf(lon), "W" if lon < 0 else "E"]
	var body: Basis = plane.body.global_basis.orthonormalized()
	pitch = rad_to_deg(asin(clampf((-body.z).dot(up), -1.0, 1.0)))
	roll = rad_to_deg(atan2(-body.x.dot(up), body.y.dot(up)))
	# By the route, as a loop would turn the compass around twice.
	var ahead: Vector3 = -plane.global_basis.z
	var east := Vector3.UP.cross(up).normalized()
	heading = fposmod(rad_to_deg(atan2(ahead.dot(east), ahead.dot(up.cross(east)))), 360.0)

func _draw() -> void:
	ball()
	tape(12, knots, 10, 20, "KT", false)
	tape(BOX.x - 98, feet, 100, 200, "FT", true)
	compass()
	words(Vector2(BALL.x - 64, 277), latitude, 20)
	words(Vector2(BALL.x + 64, 277), longitude, 20)

func stroke(points: PackedVector2Array, wide := 2.0) -> void:
	draw_polyline(points, INK, wide + 3.0, true)
	draw_polyline(points, line, wide, true)

func bar(a: Vector2, b: Vector2, wide := 2.0) -> void: stroke(PackedVector2Array([a, b]), wide)

func frame(r: Rect2) -> void:
	stroke(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]))

# Rasterized at the size on screen, as the city names are. `at` is the middle.
func words(at: Vector2, text: String, size: int) -> void:
	var real := roundi(size * scale.y)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, real)
	var from := (at * scale + Vector2(-wide.x * 0.5, real * 0.36)).round()
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE / scale)
	draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, real, roundi(7 * scale.y), INK)
	draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, real, line)
	draw_set_transform(Vector2.ZERO)

# The horizon stays level with the real one while the small wings stay still.
func ball() -> void:
	draw_circle(BALL, ROUND, INK, false, 5.0, true)
	draw_circle(BALL, ROUND, line, false, 2.0, true)
	var turn := deg_to_rad(-roll)
	var sink := clampf(pitch * PITCH, -ROUND * 0.86, ROUND * 0.86)
	var half := sqrt(ROUND * ROUND - sink * sink)
	# The horizon leaves room for the wings in the middle.
	for side in [-1, 1]: bar(BALL + Vector2(side * 24, sink).rotated(turn), BALL + Vector2(side * half, sink).rotated(turn))
	for degree: int in [-40, -30, -20, -10, 10, 20, 30, 40]:
		var y := sink - degree * PITCH
		if Vector2(34, y).length() > ROUND - 12.0: continue
		for side in [-1, 1]:
			if degree > 0: bar(BALL + Vector2(side * 14, y).rotated(turn), BALL + Vector2(side * 34, y).rotated(turn), 1.5)
			else: # Broken below the horizon.
				for x in [14, 26]: bar(BALL + Vector2(side * x, y).rotated(turn), BALL + Vector2(side * (x + 8), y).rotated(turn), 1.5)
	for angle in [-60, -30, 0, 30, 60]:
		var out := Vector2.UP.rotated(deg_to_rad(angle))
		bar(BALL + out * ROUND, BALL + out * (ROUND + (11.0 if angle == 0 else 7.0)))
	var mark := Vector2.UP.rotated(turn)
	var tip := BALL + mark * (ROUND - 3)
	var foot := BALL + mark * (ROUND - 14)
	stroke(PackedVector2Array([tip, foot + mark.orthogonal() * 6, foot - mark.orthogonal() * 6, tip]))
	stroke(PackedVector2Array([BALL + Vector2(-20, 0), BALL + Vector2(-8, 0), BALL + Vector2(-4, 7), BALL, BALL + Vector2(4, 7), BALL + Vector2(8, 0), BALL + Vector2(20, 0)]), 2.5)

# Marks run past a box that holds the value.
func tape(x: float, value: float, mark: int, label: int, unit: String, right: bool) -> void:
	var wide := 86.0
	var top := 22.0; var low := 186.0; var mid := BALL.y
	var gap := 22.0 # Between marks.
	var edge := x if right else x + wide
	var inward := 1.0 if right else -1.0
	for part in [[top, mid - 17], [mid + 17, low]]: bar(Vector2(edge, part[0]), Vector2(edge, part[1]))
	var one := int(value / mark) - 4
	for i in range(maxi(one, 0), one + 10):
		var y := mid + (value / mark - i) * gap
		if y < top or y > low or absf(y - mid) < 20.0: continue
		var major := i * mark % label == 0
		bar(Vector2(edge, y), Vector2(edge + inward * (12 if major else 7), y), 1.5)
		if major and absf(y - mid) > 26.0 and y > top + 6 and y < low - 6: words(Vector2(edge + inward * 44, y), str(i * mark), 16)
	frame(Rect2(x, mid - 17, wide, 34))
	words(Vector2(x + wide * 0.5, mid), str(roundi(value / (10.0 if right else 1.0)) * (10 if right else 1)), 24)
	words(Vector2(x + wide * 0.5, 10), unit, 15)

func compass() -> void:
	var y := 214.0; var half := 196.0; var mid := BOX.x * 0.5
	bar(Vector2(mid - half, y), Vector2(mid + half, y))
	for angle in range(0, 360, 15):
		var x := wrapf(angle - heading, -180.0, 180.0) * 2.6
		if absf(x) > half: continue
		var major := angle % 45 == 0
		if absf(x) > 36.0: bar(Vector2(mid + x, y), Vector2(mid + x, y + (10 if major else 6)), 1.5)
		if major and absf(x) > 48.0 and absf(x) < half - 12: words(Vector2(mid + x, y + 24), POINTS[angle / 45], 18)
	frame(Rect2(mid - 34, y + 8, 68, 31))
	words(Vector2(mid, y + 23.5), "%03d°" % (roundi(heading) % 360), 22)
