extends RefCounted

# Both controls draw from the same shuffled set. Automatic moves don't consume it.
const DURATION := {
	"barrel":2.5, "loop":3.4, "corkscrew":3.2, "four_point":3.0,
	"inverted":3.2, "knife_edge":3.1, "reverse_roll":3.5, "snap":2.2,
	"figure_eight":4.0, "slalom":3.5, "heart":4.2, "clover":4.6,
	"outside_loop":3.4, "double_loop":4.8, "twisted_loop":4.1, "side_loop":3.6,
	"pirouette":2.9, "flat_spin":3.7, "tailslide":3.6, "tumble":3.3,
	"wave":3.0, "rocking_climb":3.5, "spiral_dive":3.8, "victory_roll":3.6,
	"hammerhead":4.1, "falling_leaf":4.2, "pendulum":3.8, "rolling_circle":4.5,
	"arch":3.8, "bow_tie":4.4, "hesitation_flip":3.8, "scissors":3.6
}
const ROLL_CREST := 0.5
const WAGGLE := 1.65
const COOLDOWN := 1.4
const SHOW_GAP := 1.5
const LONG_TURN := 60000 # Milliseconds. A quick reply ends without a loop.

# The phone, desktop and Sites publisher decide milestones at the same point
# in each turn. The first successful command rolls and a long turn ends in a loop.
static func reaction(event: String, data: Dictionary, pilot, asking := false) -> String:
	match event:
		"turn.started":
			pilot.successes = 0
			return "waggle"
		"turn.finished":
			if data.outcome == "stopped": return "spin"
			# One that leaves a question open is not done yet.
			if data.outcome == "completed" and not asking and data.get("total", {}).get("elapsedMs", 0) >= LONG_TURN: return "loop"
		"tool.finished":
			if not data.ok: return "wind"
			if data.kind == "edit": return "waggle"
			if data.kind == "command":
				pilot.successes += 1
				if pilot.successes == 1: return "barrel"
	return ""

var remaining := []
var last := ""

# Prefer more involved moves on a chain, without taking any move twice per shuffle.
const TWISTS := ["corkscrew", "side_loop", "four_point", "victory_roll", "hammerhead", "outside_loop", "spiral_dive", "tumble"]
const FINISHES := ["clover", "heart", "figure_eight", "double_loop", "rolling_circle", "twisted_loop", "bow_tie"]

# These two tell what happened in a turn, so only an airshow plays them for fun.
const SIGNALS := ["barrel", "loop"]

func draw(chain := 0, show := false) -> String:
	var fits := func(move: String) -> bool: return move != last and (show or not move in SIGNALS)
	if not remaining.any(fits):
		remaining = DURATION.keys()
		remaining.shuffle()
	var pool := remaining.filter(fits)
	if chain >= 2:
		var fancy := pool.filter(func(move): return move in (TWISTS if chain == 2 else FINISHES))
		if not fancy.is_empty(): pool = fancy
	last = pool.back()
	remaining.erase(last)
	return last

# Local offsets only. All paths ease back to the same position and attitude.
static func pose(body: Node3D, move: String, t: float, cruise: float, home_roll := false) -> void:
	var a := TAU * smoothstep(0.0, 1.0, t)
	var x := sin(a)
	var lift := 1.0 - cos(a)
	var h := lift * 0.5
	body.position = Vector3.ZERO
	body.rotation = Vector3(0, 0, cruise)
	match move:
		"waggle":
			body.rotation.z += 0.48 * sin(2.0 * TAU * t) * pow(sin(PI * t), 2)
		"barrel":
			body.position = Vector3(0.85 * x, 0.65 * lift, -0.4 * lift)
			body.rotation.z -= a
		"corkscrew":
			body.position = Vector3(-1.5 * x, 1.25 * lift, -0.65 * lift)
			body.rotation.z += 2.0 * a
		"four_point":
			var q := t * 4.0
			body.rotation.z -= PI * 0.5 * (floorf(q) + smoothstep(0.1, 0.9, fmod(q, 1.0)))
			body.position.y = 0.55 * lift
		"inverted":
			body.position = Vector3(0, 1.4 * h, -2.2 * h)
			body.rotation.z += PI * (smoothstep(0, 0.3, t) + smoothstep(0.7, 1, t))
		"knife_edge":
			body.position = Vector3(2.5 * x, lift, -h)
			body.rotation.z -= 1.57 * sin(PI * 0.5 * x)
			body.rotation.y -= 0.36 * x
		"reverse_roll":
			body.position = Vector3(0, lift, -lift)
			body.rotation.z += TAU * h
		"snap":
			var snap := smoothstep(0.24, 0.76, t)
			body.position = Vector3(1.4 * h, 1.6 * h, -h)
			body.rotation += Vector3(0.42 * x, -0.55 * h, -TAU * snap)
		"figure_eight":
			body.position = Vector3(2.8 * x, 1.35 * sin(2 * a) + 1.2 * x * x, -lift)
			body.rotation += Vector3(0.5 * sin(2 * a), -0.45 * x, -1.1 * x)
		"slalom":
			body.position = Vector3(2.1 * sin(2 * a), h, -lift)
			body.rotation += Vector3(0, -0.45 * sin(2 * a), 0.95 * sin(2 * a))
		"heart":
			body.position = Vector3(2.6 * x * x * x, 1.3 * lift + 1.7 * x * x, -lift)
			body.rotation += Vector3(0.6 * x, -0.5 * x, -a)
		"clover":
			var radius := 1.8 * sin(2 * a)
			body.position = Vector3(radius * x, 1.5 * absf(radius) + radius * cos(a), -lift)
			body.rotation.z -= 0.95 * sin(4 * a)
		"loop":
			body.position = Vector3(0, 1.95 * lift, -1.95 * x - 0.8 * lift)
			body.rotation = Vector3(a, 0, cruise * (1.0 - h))
		"outside_loop":
			body.position = Vector3(0, 3.0 * pow(sin(PI * t), 2) - 1.4 * lift, -1.6 * x - lift)
			body.rotation.x = -a
		"double_loop":
			body.position = Vector3(1.5 * x, 1.45 * (1.0 - cos(2 * a)), -1.45 * sin(2 * a) - lift)
			body.rotation.x = 2 * a
		"twisted_loop":
			body.position = Vector3(0, 1.8 * lift, -1.8 * x - lift)
			body.rotation += Vector3(a, 0, TAU * smoothstep(0.3, 0.7, t))
		"side_loop":
			body.position = Vector3(1.65 * lift, 1.1 * lift, -1.8 * x - lift)
			body.rotation += Vector3(0, -a, -1.3 * h)
		"pirouette":
			body.position = Vector3(0, lift, -h)
			body.rotation += Vector3(0.28 * x, a, 0.35 * x)
		"flat_spin":
			body.position = Vector3(1.2 * sin(2 * a), 1.5 * lift, -lift)
			body.rotation += Vector3(-0.5 * h, -2 * a, 0.55 * h)
		"tailslide":
			body.position = Vector3(0, 1.95 * lift, -lift)
			body.rotation.x = 1.48 * (smoothstep(0, 0.32, t) - smoothstep(0.6, 1, t))
			body.rotation.z -= 0.42 * sin(3 * a) * h
		"tumble":
			body.position = Vector3(-1.7 * h, 1.55 * lift, -lift)
			body.rotation += Vector3(-a, a, -a)
		"wave":
			body.position = Vector3(0, 1.15 * (1.0 - cos(2 * a)), -1.3 * lift)
			body.rotation.x = 0.95 * sin(2 * a)
		"rocking_climb":
			body.position = Vector3(0.7 * sin(3 * a), 1.8 * lift, -lift)
			body.rotation += Vector3(0.68 * x, 0, 1.1 * sin(3 * a))
		"spiral_dive":
			var dive := TAU * smoothstep(0.42, 1, t)
			body.position = Vector3(1.6 * sin(dive), 1.85 * lift, -lift)
			body.rotation += Vector3(0.8 * x, 0, -2 * dive)
		"victory_roll":
			if home_roll:
				# One clean rotation. Leave yaw and the bank on descent to the route.
				body.position = Vector3(0, 1.6 * lift, -1.5 * lift)
				body.rotation += Vector3(0.32 * x, 0, TAU * smoothstep(0, ROLL_CREST, t))
			else:
				body.position = Vector3(-2.4 * h, 1.6 * lift, -1.5 * lift)
				body.rotation += Vector3(0.55 * x, 0.65 * x, TAU * smoothstep(0, 0.55, t) - 0.75 * sin(3 * a) * h)

		"hammerhead":
			var pivot := PI * smoothstep(0.32, 0.68, t)
			body.position = Vector3(1.4 * sin(pivot), 1.9 * lift, -lift)
			body.rotation += Vector3(1.52 * x, pivot - PI * smoothstep(0.68, 1, t), -0.6 * h)
		"falling_leaf":
			var fall := TAU * smoothstep(0.28, 1, t)
			body.position = Vector3(2.2 * sin(1.5 * fall), 3.8 * (smoothstep(0, 0.28, t) - fall / TAU), -lift)
			body.rotation += Vector3(0.65 * x, -0.5 * sin(1.5 * fall), 1.05 * sin(1.5 * fall))
		"pendulum":
			var swing := 1.3 * sin(1.5 * a)
			body.position = Vector3(2.8 * sin(swing), 2.8 * (1 - cos(swing)), -h)
			body.rotation.z += swing
		"rolling_circle":
			body.position = Vector3(2.3 * x, 1.7 * lift, -lift)
			body.rotation.z -= 3 * a
		"arch":
			var cross := PI * smoothstep(0.15, 0.85, t)
			# Stay within half a wingspan of the route on the low sides of the arch.
			body.position = Vector3(2.25 * (smoothstep(0, 0.22, t) - smoothstep(0.78, 1, t)) * cos(cross), 3.6 * sin(cross), -lift)
			body.rotation += Vector3(0.65 * sin(2 * cross), 0.7 * h, -2 * cross)
		"bow_tie":
			body.position = Vector3(2.7 * sin(2 * a), 1.6 * lift + 1.1 * sin(PI * t), -lift - sin(PI * t))
			body.rotation += Vector3(0.45 * x, -0.65 * sin(2 * a), PI * x)
		"hesitation_flip":
			body.position = Vector3(0, 1.6 * lift, -1.6 * x - lift)
			body.rotation.x = PI * (smoothstep(0, 0.34, t) + smoothstep(0.66, 1, t))
			body.rotation.z += 0.8 * sin(2 * a) * h
		"scissors":
			body.position = Vector3(2.2 * x, 0.85 * lift, -1.1 * (1 - cos(2 * a)))
			body.rotation += Vector3(0, -1.25 * x, 1.35 * sin(2 * a))
