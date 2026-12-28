# One batch of streaks runs from ahead of the propeller past the wings.
# In body space -Z is the nose and +Z points back towards the tail.
extends MultiMeshInstance3D

const Modes = preload("res://plane/modes.gd")
# Shared with the browser build. Each descent is [start, duration] in stunt
# seconds. An outside loop descends first, a double loop uses its last dive.
const BURSTS := {
	"cooldown": 8.0,
	"work": {"seconds": 0.8, "count": 4, "opacity": 0.12},
	"show": {"seconds": 1.2, "count": 8, "opacity": 0.30},
	"descents": {
		"loop": [2.0, 0.7], "outside_loop": [0.7, 0.7],
		"double_loop": [3.4, 0.7], "twisted_loop": [2.4, 0.7],
		"spiral_dive": [2.1, 1.2], "hammerhead": [2.8, 0.8]
	}
}
const CRUISE := 8
const DIVE := 20
const EDGE_FADE := 0.4 # Seconds. The nose levels in a few frames, too fast for the streaks to stop with it.
var ink := StandardMaterial3D.new()
var lanes := PackedVector3Array()
var phase := 0.0
var previous := Modes.IDLE
var cooldown := 0.0
var age := 0.0
var duration := 0.0
var gentle := false
var descent := ""
var edge_speed := 0.0
var edge_dive := 0.0 # The part from a manual dive. A stunt brings its own fade.

func _init() -> void:
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.disable_fog = true
	var line := BoxMesh.new()
	line.size = Vector3(0.032, 0.032, 1.9)
	line.material = ink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = line
	multimesh.instance_count = DIVE
	visible = false
	# Leave a gap around the fuselage and vary the distance from each wing.
	for i in DIVE:
		var angle := i * 2.4
		var radius := 1.25 + (i * 7 % 13) * 0.15
		lanes.append(Vector3(cos(angle) * radius, sin(angle) * radius * 0.72, 0))

# Trigger once at the crossing. A missed cue never plays late, even if
# the cooldown expires while the plane is still descending.
func burst(dt: float, mode: int, homing: bool, move: String, elapsed: float) -> float:
	if dt > 0.0:
		cooldown = maxf(0.0, cooldown - dt)
		var seconds := 0.0
		var dive_move := ""
		var starting_work := mode == Modes.WORK and previous in [Modes.IDLE, Modes.FLY]
		if homing or (previous == Modes.SHOW and mode != Modes.SHOW) or (gentle and mode != Modes.WORK):
			duration = 0.0
		if not homing and mode == Modes.SHOW and previous != Modes.SHOW:
			seconds = BURSTS.show.seconds
		elif not homing and cooldown < 0.00001:
			if starting_work:
				seconds = BURSTS.work.seconds
			elif BURSTS.descents.has(move):
				var cue: Array = BURSTS.descents[move]
				if elapsed >= cue[0] and elapsed - dt < cue[0]:
					seconds = cue[1]
					dive_move = move
		previous = mode
		if seconds > 0.0:
			descent = dive_move
			gentle = starting_work
			duration = seconds
			age = 0.0
			cooldown = BURSTS.cooldown
		age = minf(duration, age + dt)
	if age >= duration: return 0.0
	var t := age / duration
	return smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.6, 1.0, t))

func update_wind(plane: Node3D, homing: bool, dive: float, fade: float, dt: float) -> void:
	var pulse := burst(dt, plane.profile.current, homing, plane.stunt, plane.elapsed)
	# Screen streaks only on the dive itself. The local airflow can outlast it.
	var manual := smoothstep(0.42, 0.95, dive) * smoothstep(0.025, 0.105, -plane.nose)
	var automatic := pulse if descent != "" and descent == plane.stunt else 0.0
	edge_dive = maxf(manual, edge_dive - dt / EDGE_FADE)
	edge_speed = maxf(edge_dive, automatic) * fade
	var diving := dive > 0.01
	visible = (diving or pulse > 0.0001) and fade > 0.01
	if not visible: return
	global_transform = plane.body.global_transform.translated_local(Vector3(0, 0, -4.5))
	var effect: Dictionary = BURSTS.work if gentle else BURSTS.show
	var strength := 0.24 if gentle else 1.0
	var opacity: float = effect.opacity * pulse
	var count: int = effect.count
	var deep := 0.0
	# Stick and tilt keep their continuous airflow, independent of the cooldown.
	# It follows the extra speed alone in every mode, so it fades out with it.
	# A stronger burst still shows through a shallow dive.
	if diving and 0.55 * dive >= opacity:
		strength = dive * fade
		opacity = 0.55 * dive
		deep = smoothstep(0.24, 1.0, strength)
		count = DIVE if deep > 0.0 else CRUISE
	ink.albedo_color = Color(1, 1, 1, opacity * fade)
	phase = fmod(phase + dt * (1.4 + strength + 0.5 * dive), 1.0)
	multimesh.visible_instance_count = count
	for i in count:
		var life := fmod(phase + i * 0.137, 1.0)
		var size := smoothstep(0.0, 0.25, life) * (1.0 - smoothstep(0.55, 1.0, life))
		if i >= CRUISE: size *= deep
		var at := lanes[i] + Vector3.BACK * (life * 9.0)
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at))
