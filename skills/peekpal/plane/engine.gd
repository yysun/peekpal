# A small propeller engine for the followed plane. Godot mixes the two loops
# at variable pitch, so skipped render frames don't interrupt the sound.
extends AudioStreamPlayer

const RATE := 16000
static var level := 4
static var muted := false
var wind := AudioStreamPlayer.new()
var notice := Label.new()
var fade: Tween
var throttle := 0.0

# One second at 60 engine pulses and 15 propeller beats per second.
# Use a private noise source so audio never changes the route or stunt order.
static func make_loop(air: bool) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 318 if air else 713
	var data := PackedByteArray()
	data.resize(RATE * 2)
	var fast := 0.0
	var slow := 0.0
	for i in RATE:
		var t := float(i) / RATE
		var noise := rng.randf_range(-1, 1)
		fast += (noise - fast) * (0.42 if air else 0.18)
		slow += (fast - slow) * (0.16 if air else 0.06)
		var sample := (fast - slow) * smoothstep(0.0, 0.008, minf(t, 1.0 - t))
		if not air:
			var blade := TAU * 15 * t
			var p := 4 * blade + 0.12 * sin(blade) + 0.24 * sin(TAU * 3 * t)
			var motor := 0.46 * sin(p) + 0.61 * sin(2*p + 0.3) + 0.32 * sin(3*p + 0.72) + 0.13 * sin(4*p + 1.5)
			sample = tanh(motor * 1.35) * (0.72 + 0.17 * sin(blade) + 0.07 * sin(2*blade)) + sample * 0.48
		data.encode_s16(2 * i, roundi(clampf(sample, -1, 1) * 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = RATE
	wav.data = data
	return wav

func _ready() -> void:
	add_child(wind)
	for player in [self, wind]:
		player.stream = make_loop(player == wind)
		player.volume_db = -80
		player.play()

func control(e: InputEventKey) -> bool:
	if not e.pressed or e.ctrl_pressed or e.meta_pressed or e.alt_pressed: return false
	match e.keycode:
		KEY_M:
			if e.echo: return true
			muted = not muted
			if not muted and level == 0: level = 1
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
			level = mini(10, level + 1)
			muted = false
		KEY_MINUS, KEY_KP_SUBTRACT:
			level = maxi(0, level - 1)
			if level == 0: muted = true
		_: return false
	notice.text = "Sound muted" if muted else "Volume  %d%%" % (level * 10)
	notice.modulate.a = 1.0
	if fade: fade.kill()
	fade = create_tween()
	fade.tween_interval(1.1)
	fade.tween_property(notice, "modulate:a", 0.0, 0.3)
	return true

func master_gain() -> float:
	return 0.0 if muted else level * 0.1

func fly(plane: Node3D, away: float, delta: float) -> void:
	var speed := clampf(plane.speed / (plane.GLIDE + plane.WORK), 0.0, 1.0)
	var boost := 0.0
	var rush := 0.0
	if plane.stunt != "" and plane.stunt != "waggle":
		var t: float = plane.elapsed / plane.Stunts.DURATION[plane.stunt]
		boost = smoothstep(0, 0.14, t) * (1.0 - smoothstep(0.24, 0.88, t))
		rush = pow(sin(PI * t), 2)
	var stumble := minf(plane.spin, 1.0) * (0.5 + 0.5 * sin(plane.clock * 39))
	throttle = lerpf(throttle, speed + 0.6 * boost - 0.35 * stumble, 1.0 - exp(-delta * 9))
	pitch_scale = 0.65 + 0.52 * throttle
	wind.pitch_scale = 0.8 + 0.3 * speed + 0.4 * rush
	var gain := master_gain() * 0.56 * (1.0 - smoothstep(0.0, 0.8, away))
	volume_linear = gain * (0.13 + 0.27 * speed + 0.13 * boost) * (1.0 - 0.8 * stumble)
	wind.volume_linear = gain * (0.035 * speed + 0.32 * rush)
