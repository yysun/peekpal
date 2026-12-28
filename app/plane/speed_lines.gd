# Short tapered streaks race out through the edges of the chase view. Draw
# only their triangles, keeping the center clear even on a portrait phone.
extends Node2D

const UVS := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
var speed := 0.0
var travel := 0.0

func _init() -> void:
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://plane/speed_line.gdshader")
	material = ink
	hide()

func step(amount: float, dt: float) -> void:
	speed = amount
	visible = speed > 0.01
	if not visible: return
	travel = fmod(travel + dt * (1.7 + speed * 1.4), 4.0)
	queue_redraw()

func _draw() -> void:
	var size := get_viewport_rect().size
	var center := size * Vector2(0.5, 0.54)
	var width := minf(size.x, size.y) * 0.005
	for i in 32:
		# Seeded by lane so the pattern is stable across frame rates and rotations.
		var life := fposmod(travel * (1.0 + (i % 3) * 0.25) + i * 0.618, 1.0)
		var along := fposmod(floori(i * 0.25) * 0.375 + (i % 4) * 0.27 + 0.04, 1.0)
		var edge := Vector2(float(i % 2), along) if i % 4 < 2 else Vector2(along, float(i % 2))
		var ray := size * edge - center
		var head := center + ray * lerpf(0.76, 1.26, life)
		var tail := head - ray * minf(life * 0.5, 0.12 + 0.13 * speed)
		var across := ray.normalized().orthogonal() * width * (0.8 + life)
		var shine := Color(0.84, 0.96, 1.0, 0.67 * speed * sin(life * PI))
		draw_primitive(PackedVector2Array([tail - across, head - across, head + across, tail + across]),
			PackedColorArray([shine]), PackedVector2Array(UVS))
