# Run all loops on one clock. Activity changes stay in the same set.
# Begin the next set during the outgoing track’s last bar. Shows pause rotation.
extends AudioStreamPlayer

const BAR := 4.0 * 60.0 / 128.0
enum { IDLE, WORKING, AIRSHOW }
const NAMES := ["Idle", "Working", "Airshow", "WindowSeat", "GreenLights", "JazzAirshow", "SideStreet", "NightExpress", "Moonrise", "Orbit", "Supernova"]
const SETS := [[0, 1, 2], [3, 4, 5], [6, 7, 5], [8, 9, 10]]
# Keep the initial style odds even and retain the current set across view switches.
static var score: int = [0, [1, 2].pick_random(), 3].pick_random()
static var queue: Array = []
# Integrated LUFS measured over each complete Ogg loop with FFmpeg ebur128.
# Match the quietest track before the user's volume control, without boosting peaks.
const TARGET_LUFS := -26.0
const LOUDNESS := {
	"Idle": -25.9, "Working": -22.1, "Airshow": -24.3,
	"WindowSeat": -26.0, "GreenLights": -24.5, "JazzAirshow": -22.2,
	"SideStreet": -19.5, "NightExpress": -24.4,
	"Moonrise": -22.0, "Orbit": -22.0, "Supernova": -22.0,
}
var tracks := AudioStreamSynchronized.new()
var selected: Array = SETS[score]
var remaining := [0.0, 0.0]
var target := IDLE
var current := -1
var weights := PackedFloat32Array()
var previous := PackedFloat32Array()
var elapsed := 0.0
var fade := BAR

static func _static_init() -> void:
	start_shuffle()

static func start_shuffle() -> void:
	queue = range(SETS.size())
	queue.erase(score)
	queue.shuffle()

func _ready() -> void:
	tracks.stream_count = NAMES.size()
	weights.resize(NAMES.size())
	for i in NAMES.size():
		var path := "res://plane/%s.ogg" % NAMES[i]
		var loop: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else load(path)
		loop.loop = true
		tracks.set_sync_stream(i, loop)
		tracks.set_sync_stream_volume(i, -80.0)
	select_score()
	stream = tracks
	volume_db = -80.0
	play()

func select_score() -> void:
	selected = SETS[score]
	for mood in [IDLE, WORKING]:
		remaining[mood] = tracks.get_sync_stream(selected[mood]).get_length()

func fade_time(outgoing: int, incoming: int) -> float:
	# Side Street runs at 102 BPM. Only the sustained Idle strings can
	# overlap it for a full bar without a competing pulse.
	if outgoing >= 0:
		var a: String = NAMES[outgoing]
		var b: String = NAMES[incoming]
		if (a == "SideStreet" or b == "SideStreet") and a != "Idle" and b != "Idle":
			return BAR / 4.0
	return BAR

func follow(mood: int, gain: float, delta: float) -> void:
	target = mood
	var step := delta
	if target != AIRSHOW:
		if queue.is_empty():
			queue = range(SETS.size())
			queue.shuffle()
			if queue.back() == score:
				queue.push_front(queue.pop_back())
		var incoming: int = SETS[queue.back()][target]
		var overlap := fade_time(selected[target], incoming)
		remaining[target] -= delta
		if remaining[target] <= overlap:
			# Carry the overlap into the next countdown so the beat stays
			# aligned over successive 128 BPM loops.
			var tail: float = remaining[target]
			step = overlap - tail
			score = queue.pop_back()
			select_score()
			remaining[target] += tail
	if current != selected[target]:
		previous = weights.duplicate()
		fade = fade_time(current, selected[target])
		current = selected[target]
		elapsed = 0.0
	if elapsed < fade:
		elapsed = minf(fade, elapsed + step)
		var blend := 0.5 - 0.5 * cos(PI * elapsed / fade)
		for i in weights.size():
			# Interpolate power so unrelated tracks don't dip at the midpoint.
			weights[i] = lerpf(previous[i], 1.0 if i == current else 0.0, blend)
			var trim_db: float = TARGET_LUFS - LOUDNESS[NAMES[i]]
			tracks.set_sync_stream_volume(i, linear_to_db(maxf(0.0001, sqrt(weights[i]))) + trim_db)
	volume_linear = gain
