# Project onto the same canvas as the HUD so spacing stays readable through zoom.
extends Node2D
const Earth := preload("res://plane/earth.gd")
const Cities := preload("res://plane/cities.gd")
const CITIES := Cities.CITIES
const AMBER := Color(1.0, 0.74, 0.40)
const SOFT := Color(0.86, 0.91, 0.96)
const INK := Color(0.035, 0.085, 0.15, 0.88)
const SIZE := 18
const SMALL := 16 # Cities that are not among the major ones.
const HOME_SIZE := 24
const FADE := 0.3 # Seconds for a city to come or go.
var font: Font
var bold: Font
var places := []
var labels := {} # The cities that have a place now.
var shown := {} # Those and the ones still fading out: where they are and how far they have come in.
var reserved: Array[Rect2] = [] # Phone controls in canvas coordinates.
var home_visible := false
var home_name := ""
var home_at := Vector2.ZERO
var home_box := Rect2()
var strength := 1.0
var lit := 0.0 # Home lights up while the planes circle it.
var pulse := 0.0

func prepare(earth: Node3D, regular: Font, heavy: Font) -> void:
	font = regular
	bold = heavy
	for key in CITIES:
		var coords: Array = CITIES[key]
		var dir := Earth.spot(coords[0], coords[1])
		var title: String = key.get_slice(",", 0)
		var major: bool = key in Cities.MAJOR
		var width := (bold if major else font).get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE if major else SMALL).x
		places.append({dir=dir, world=dir * (Earth.R + maxf(earth.height(dir), 0.0) + 0.5), title=title, width=width, major=major})

func shine(d: float, arrived: bool) -> void:
	lit = move_toward(lit, 1.0 if arrived else 0.0, d * 0.8)
	pulse = fmod(pulse + d * 0.55, 1.0) if lit > 0.0 else 0.0

# `written` is where the country names are on the screen. Cities leave them free, and never cover a plane.
func place(eye: Camera3D, city: RefCounted, away: float, homing: bool, d := 1.0, written: Array[Rect2] = [], planes: Array[Rect2] = []) -> void:
	var screen := Rect2(Vector2.ZERO, get_viewport_rect().size / scale)
	var safe := screen.grow_individual(-12, -82 / scale.y, -12, -64)
	var camera := eye.global_position
	var home: Vector3 = city.target
	home_visible = false
	home_name = city.label
	var taken: Array[Rect2] = []
	for box in reserved + written + planes: taken.append(Rect2(box.position / scale, box.size / scale))
	if home != Vector3.ZERO:
		var dir: Vector3 = home
		var world := dir * (Earth.R + 2.0)
		if dir.dot(camera) > Earth.R and not eye.is_position_behind(world):
			home_at = eye.unproject_position(world) / scale
			home_visible = screen.has_point(home_at)
			if home_visible:
				var width := bold.get_string_size(home_name, HORIZONTAL_ALIGNMENT_LEFT, -1, HOME_SIZE).x + 32
				var x := clampf(home_at.x - width * 0.5, 8, screen.end.x - width - 8)
				home_box = Rect2(x, home_at.y + (18 if home_at.y < 58 else -52), width, 34)
				taken.append(home_box.grow(12))
				taken.append(Rect2(home_at - Vector2.ONE * 22, Vector2.ONE * 44))
	strength = 0.5 if homing else 1.0
	var candidates := []
	var center := screen.get_center()
	for p in places:
		var facing: float = p.dir.dot(camera) - Earth.R
		if facing <= 0 or eye.is_position_behind(p.world): continue
		var at := eye.unproject_position(p.world) / scale
		if not safe.has_point(at) or overlaps(at, taken): continue
		if home != Vector3.ZERO and p.dir.distance_squared_to(home) < 0.00001: continue
		var alpha := clear(facing, away)
		if alpha < 0.35: continue
		# Prefer the foreground in pursuit and the middle of the globe at rest.
		var rank := lerpf(camera.distance_to(p.world) * 5, center.distance_to(at), away)
		if p.major: rank -= lerpf(120, 250, away) # Before smaller ones, unless those are much nearer.
		if labels.has(p): rank -= 50
		candidates.append({place=p, at=at, rank=rank, alpha=alpha})
	candidates.sort_custom(func(a,b): return a.rank < b.rank)
	labels.clear()
	# A dot without a name says little, and hundreds of them hide the land. Only named cities get one.
	for c in candidates:
		if labels.size() >= (5 if away > 0.5 else 7): break
		var at: Vector2 = c.at
		var box := Rect2(at.x + 11, at.y - 12, c.place.width, 24)
		if box.end.x > safe.end.x: box.position.x = at.x - c.place.width - 11
		if not safe.encloses(box): continue
		var area := box.expand(at).grow(10)
		if taken.any(func(other): return area.intersects(other)): continue
		labels[c.place] = {box=box, at=at, alpha=c.alpha}
		taken.append(area)
	fade(eye, away, d, planes)
	queue_redraw()

# Cities come and go softly. One that lost its place stays on its spot while it fades.
func fade(eye: Camera3D, away: float, d: float, planes: Array[Rect2]) -> void:
	for p in labels:
		var item: Dictionary = labels[p]
		item.show = move_toward(shown[p].show if shown.has(p) else 0.0, 1.0, d / FADE)
		shown[p] = item
	for p in shown.keys():
		if labels.has(p): continue
		var item: Dictionary = shown[p]
		item.show = move_toward(item.show, 0.0, d / FADE)
		var facing: float = p.dir.dot(eye.global_position) - Earth.R
		if item.show == 0.0 or facing <= 0.0 or eye.is_position_behind(p.world):
			shown.erase(p)
			continue
		var at := eye.unproject_position(p.world) / scale
		item.box.position += at - item.at
		item.at = at
		item.alpha = clear(facing, away)
		var over := Rect2(item.box.position * scale, item.box.size * scale).expand(at * scale)
		if planes.any(func(box): return box.intersects(over)): shown.erase(p) # A plane got there first.

# Nothing at the horizon, and full strength some way in front of it.
func clear(facing: float, away: float) -> float:
	return smoothstep(0.0, lerpf(8, 180, away), facing)

func overlaps(at: Vector2, taken: Array[Rect2]) -> bool:
	for box in taken:
		if box.has_point(at): return true
	return false

func caption(face: Font, at: Vector2, title: String, size: int, color: Color) -> void:
	# Rasterize at the phone's display size instead of stretching small glyphs.
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE / scale)
	at = (at * scale).round()
	size = roundi(size * scale.y)
	draw_string_outline(face, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, size, roundi(6 * scale.y), Color(INK, color.a))
	draw_string(face, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	for p in shown:
		var item: Dictionary = shown[p]
		var alpha: float = item.alpha * item.show
		draw_circle(item.at, 7 if p.major else 3.6, Color(INK, INK.a * alpha), true, -1, true)
		draw_circle(item.at, 2.4, Color(Color.WHITE, alpha), true, -1, true)
		if p.major: draw_circle(item.at, 5, Color(Color.WHITE, alpha), false, 1.5, true)
		caption(bold if p.major else font, item.box.position + Vector2(0, 18), p.title, SIZE if p.major else SMALL, Color(Color.WHITE if p.major else SOFT, alpha * strength))
	if not home_visible: return
	if lit > 0.0:
		for i in 4: draw_circle(home_at, 58 - 11 * i, Color(AMBER, 0.09 * lit), true, -1, true)
		for i in 2: # Two rings going out, one after the other.
			var out := fmod(pulse + i * 0.5, 1.0)
			draw_circle(home_at, 14 + 50 * out, Color(AMBER, 0.8 * lit * (1.0 - out)), false, 2.5, true)
	draw_circle(home_at, 16, Color(AMBER, 0.24), true, -1, true)
	draw_circle(home_at, 12, INK, true, -1, true)
	draw_circle(home_at, 10, AMBER, false, 2, true)
	draw_circle(home_at, 5, AMBER, true, -1, true)
	var icon := home_box.position + Vector2(13, 17)
	var house := PackedVector2Array([Vector2(-10,0),Vector2(0,-9),Vector2(10,0),Vector2(8,0),Vector2(8,8),Vector2(-8,8),Vector2(-8,0),Vector2(-10,0)])
	for i in house.size(): house[i] += icon
	draw_polyline(house, INK, 5, true)
	house.resize(house.size() - 1)
	draw_colored_polygon(house, AMBER)
	draw_rect(Rect2(icon + Vector2(-2,2), Vector2(4,6)), INK)
	caption(bold, home_box.position + Vector2(30, 25), home_name, HOME_SIZE, AMBER)
