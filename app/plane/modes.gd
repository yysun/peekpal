# Free flight targets, shared with the browser build. Speed is in route units
# per second, propeller in radians per second and FOV in extra degrees.
extends RefCounted
enum { IDLE, WORK, SHOW, FLY }
const ALL := [
	{"speed": 0.93, "engine": 0.15, "propeller": 12.0, "fov": 0.0, "wind": 0.0, "opacity": 0.0, "show": 0.0},
	{"speed": 6.2, "engine": 1.0, "propeller": 31.0, "fov": 2.0, "wind": 0.24, "opacity": 0.132, "show": 0.0},
	{"speed": 9.3, "engine": 1.25, "propeller": 40.0, "fov": 5.0, "wind": 1.0, "opacity": 0.36, "show": 1.0},
	{"speed": 4.0, "engine": 0.6, "propeller": 24.0, "fov": 0.0, "wind": 0.0, "opacity": 0.0, "show": 0.0}
]

var current := IDLE
var now: Dictionary = ALL[IDLE].duplicate()
var initial: Dictionary
var elapsed := 0.0
var duration := 0.0

# Blending from the current values also handles stopping mid-acceleration.
func step(mode: int, dt: float) -> void:
	if mode != current:
		initial = now.duplicate()
		duration = 2.0 if current == SHOW else (0.4 if mode == FLY else 1.5)
		elapsed = 0.0
		current = mode
	if elapsed >= duration: return
	elapsed = minf(duration, elapsed + dt)
	var weight := smoothstep(0.0, duration, elapsed)
	for key in now: now[key] = lerpf(initial[key], ALL[mode][key], weight)
