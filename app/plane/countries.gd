# Natural Earth 5.1.1, 1:110m Admin 0 Countries (public domain).
# Each polygon has its display name, bounding box, exterior and any holes.
extends Resource

@export var polygons: Array

func at(position: Vector3, earth: Node3D) -> String:
	if position.is_zero_approx(): return ""
	var dir := position.normalized()
	var point := Vector2(rad_to_deg(atan2(dir.x, dir.z)), rad_to_deg(asin(clampf(dir.y, -1.0, 1.0))))
	# Match the sea level of the hand-drawn globe, including its lakes.
	if earth.shore(point.y, point.x) <= 0.42: return ""
	for polygon in polygons:
		if not polygon[1].has_point(point): continue
		var inside := false
		for ring in range(2, polygon.size()):
			if Geometry2D.is_point_in_polygon(point, polygon[ring]): inside = not inside
		if inside: return polygon[0]
	return ""
