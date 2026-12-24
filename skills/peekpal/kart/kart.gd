# One kart. Its speeds are Voyage's: fast while its turn runs, a slow roll once that has ended, and later home to the pits.
extends Node3D
const SIZE := 2.1
const CRUISE := 20.5 # A turn is running. A smashed cube adds up to 9.
const CATCH := 17.0 # Nothing is running, but cubes are still ahead.
const ROLL := 2.5 # Nothing is running.
const PIT := 62.0 # Where the first parked kart stands. The next ones stop behind it.
const CARS := {"claude": "race", "codex": "race-future"} # Orange and blue.
var track: Node3D
var app := "claude"
var turn = null # The turn it drives for. Null once that has ended.
var slot := 0
var s := 0.0
var speed := 0.0
var lane := 0.0
var out := 0.0
var parked := false
var boost := 0.0
var wobble := 0.0
var spin := 0.0
var drift := 0.0 # How far the tail swings out in a bend.
var sparks: CPUParticles3D
var patience := 1.0 # Below 1 it holds back, to keep out of the camera's way.
var clock := randf() * 10.0
var body: Node3D
var wheels: Array[Node3D] = []
var fire: CPUParticles3D
var smoke: CPUParticles3D

func puff(c: Color, size: float, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new(); var ball := SphereMesh.new(); ball.radius = size; ball.height = size * 2; ball.radial_segments = 8; ball.rings = 4
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; ball.material = m
	p.mesh = ball; p.amount = 26; p.lifetime = life; p.direction = Vector3(0, 0.4, -1); p.spread = 18; p.initial_velocity_min = 2; p.initial_velocity_max = 5; p.gravity = Vector3(0, 1.5, 0)
	var shrink := Curve.new(); shrink.add_point(Vector2(0, 1)); shrink.add_point(Vector2(1, 0)); p.scale_amount_curve = shrink; p.emitting = false; add_child(p); return p

func start(on: Node3D, whose: String, tint: Color, number: int) -> void:
	track = on; app = whose; slot = number; lane = [-2.6, 2.4, 0.0, -1.2][number % 4]
	body = load("res://kart/kit/%s.glb" % CARS.get(app, "race")).instantiate(); body.scale = Vector3.ONE * SIZE; add_child(body)
	for n in body.find_children("wheel-*", "", true, false): wheels.append(n)
	fire = puff(tint.lerp(Color.WHITE, 0.25), 0.34, 0.45); fire.position = Vector3(0, 0.7, -2.9)
	smoke = puff(Color(0.92, 0.92, 0.95), 0.6, 1.1); smoke.position = Vector3(0, 0.4, -1.0)
	sparks = puff(tint.lerp(Color(1.0, 0.95, 0.5), 0.35), 0.13, 0.35); sparks.initial_velocity_max = 8; sparks.spread = 40; sparks.position = Vector3(0, 0.2, -1.9)
	parked = true; s = place(); out = 9.4; pose(0.0)

func place() -> float: return PIT - slot * 6.5

func go(id) -> void: turn = id; parked = false

func step(d: float, awake: float, home: bool, unmet: bool) -> void:
	clock += d; boost *= exp(-d * 0.9); wobble *= exp(-d * 1.7); spin = move_toward(spin, 0.0, d * 0.75)
	var pace := CRUISE if turn != null else CATCH if unmet else CRUISE * 1.4 if home else ROLL
	var want := (pace + 9.0 * boost) * (1.0 - 0.75 * spin) * patience * awake; var side := lane + sin(clock * 0.35) * 0.7
	if turn == null and home and not unmet and not parked: # Leave the road just before the pits and stop at the free place.
		var left := fposmod(place() - s, track.length)
		if left < 34.0: side = lerpf(9.4, side, smoothstep(12.0, 34.0, left)); want = minf(want, 1.0 + left * 0.45)
		if left < 0.25 or left > track.length - 1.5: parked = true
	if parked: want = 0.0; side = 9.4; speed = 0.0
	speed = lerpf(speed, want, 1.0 - exp(-d * 1.8)); s = fposmod(s + speed * d, track.length)
	out = lerpf(out, side, 1.0 - exp(-d * (1.4 if speed > 1.0 else 0.0)))
	fire.emitting = boost > 0.25 and not parked; smoke.emitting = spin > 0.05 or wobble > 0.35; sparks.emitting = absf(drift) > 0.2 and speed > 8.0
	pose(d)

func pose(d: float) -> void:
	var f: Vector3 = track.ahead(s); var bend: float = track.ahead(s + 6.0).cross(f).y
	drift = lerpf(drift, -bend * 1.35 * clampf(speed / CRUISE, 0.0, 1.2), 1.0 - exp(-d * 3.5))
	position = track.beside(s, out) + Vector3.UP * 0.05
	basis = Basis.looking_at(-f, Vector3.UP) # The models face +Z.
	body.rotation = Vector3(-0.10 * boost, sin(clock * 13.0) * 0.30 * wobble + smoothstep(0.0, 1.0, spin) * TAU * 2.0 + drift, bend * 0.15)
	body.position.y = absf(sin(clock * 17.0)) * 0.05 * minf(speed / CRUISE, 1.0)
	for w in wheels:
		w.rotation.x += speed * d / (0.3 * SIZE)
		if "front" in w.name: w.rotation.y = -bend * 0.8
