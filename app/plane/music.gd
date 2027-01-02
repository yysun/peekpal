# Run all loops on one clock. Activity changes stay in the same set.
# Begin the next set during the outgoing track’s last bar. Only manual shows pause rotation.
extends AudioStreamPlayer

var idle_scale := 1.0 # The desktop host follows live work even when the track is chosen manually.
const BAR := 4.0 * 60.0 / 128.0
enum { IDLE, WORKING, AIRSHOW }
const NAMES := [
	"Idle", "Working", "Airshow",
	"SideStreet", "NightExpress", "FlyBy",
	"Moonrise", "Orbit", "Supernova",
	"OpenSky", "Sunward", "Updraft",
	"CafeBrasileiro", "Copacabana", "VooLivre",
	"ReflectedLight", "Waterlines", "Swifts",
	"NightShift", "OpenTabs", "Overpass",
]
# Keep the recordings and loudness keys stable across title changes.
const TITLES := {"Idle": "Reverie", "Working": "Momentum", "Airshow": "Crescendo", "CafeBrasileiro": "Café Brasileiro"}
const GENRES := ["Orchestral", "Jazz", "Synth", "Ambient", "Bossa Nova", "Impressionist", "Lo-Fi Hip-Hop"]
const SETS := [
	[0, 1, 2], # Orchestral
	[3, 4, 5], # Jazz Funk
	[6, 7, 8], # Retro Synth
	[9, 10, 11], # Ambient
	[12, 13, 14], # Bossa Nova
	[15, 16, 17], # Impressionist
	[18, 19, 20], # Lo-Fi Hip-Hop
]
# Kart seeds Godot's global generator for scenery. Keep playback independent.
static var rng := RandomNumberGenerator.new()
static var score := rng.randi_range(0, SETS.size() - 1)
static var queue: Array = []
# Integrated LUFS measured over each complete Ogg loop with FFmpeg ebur128.
# Normalize before applying listening adjustments and the user's volume control.
const TARGET_LUFS := -26.0
const LOUDNESS := {
	"Idle": -26.3, "Working": -22.1, "Airshow": -24.3,
	"SideStreet": -19.5, "NightExpress": -24.5, "FlyBy": -17.3,
	"Moonrise": -22.0, "Orbit": -22.0, "Supernova": -22.0,
	"OpenSky": -26.0, "Sunward": -26.0, "Updraft": -25.9,
	"CafeBrasileiro": -19.0, "Copacabana": -19.0, "VooLivre": -19.0,
	"ReflectedLight": -22.9, "Waterlines": -23.0, "Swifts": -23.0,
	"NightShift": -22.9, "OpenTabs": -23.0, "Overpass": -23.0,
}
# These two mixes sound quieter alongside the other sets at matched LUFS.
const GAIN_DB := {"OpenSky": 2.0, "Sunward": 2.0}
var tracks := AudioStreamSynchronized.new()
var selected: Array = SETS[score]
var remaining := [0.0, 0.0, 0.0]
var target := IDLE
var current := -1
var weights := PackedFloat32Array()
var previous := PackedFloat32Array()
var elapsed := 0.0
var fade := BAR

static func _static_init() -> void:
	start_shuffle()

static func start_shuffle() -> void:
	# Shuffle the remaining sets once per window with the player's own RNG.
	queue = range(SETS.size())
	queue.erase(score)
	for i in range(queue.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var next: int = queue[j]
		queue[j] = queue[i]
		queue[i] = next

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
	start_output()

func start_output() -> void:
	play()

func has_output() -> bool:
	return playing

func track_title(index: int) -> String:
	if index < 0: return ""
	var recording: String = NAMES[index]
	return TITLES.get(recording, recording.capitalize())

func track_caption(index: int) -> String:
	for group in SETS.size():
		if index in SETS[group]:
			return "♪ %s  ·  %s" % [GENRES[group], track_title(index)]
	return ""

func select_score() -> void:
	selected = SETS[score]
	for mood in [IDLE, WORKING, AIRSHOW]:
		remaining[mood] = tracks.get_sync_stream(selected[mood]).get_length()

func next_genre() -> void:
	queue.push_front(score)
	score = queue.pop_back()
	select_score()

func fade_time(outgoing: int, incoming: int) -> float:
	# Side Street runs at 102 BPM. Only the sustained Idle strings can
	# overlap it for a full bar without a competing pulse.
	if outgoing >= 0:
		var a: String = NAMES[outgoing]
		var b: String = NAMES[incoming]
		if (a == "SideStreet" or b == "SideStreet") and a != "Idle" and b != "Idle":
			return BAR / 4.0
	return BAR

func for_turns(count: int, homing := false) -> int:
	if count >= 2: return AIRSHOW
	return WORKING if count == 1 or homing else IDLE

# Shared synth parts add in phase. Include their measured stereo correlations
# in the mixed power, even when a second switch interrupts the first fade.
func mix_power() -> float:
	var moon := weights[6]
	var orbit := weights[7]
	var nova := weights[8]
	return 1.0 + 2.0 * (0.55 * sqrt(moon * orbit) + 0.44 * sqrt(moon * nova) + 0.84 * sqrt(orbit * nova))

func follow(mood: int, gain: float, delta: float, manual_show := false) -> void:
	target = AIRSHOW if manual_show else mood
	var step := delta
	if not manual_show:
		var incoming: int = SETS[queue.back()][target]
		var overlap := fade_time(selected[target], incoming)
		remaining[target] -= delta
		if remaining[target] <= overlap:
			# Carry the overlap into the next countdown so each set gets its full duration.
			var tail: float = remaining[target]
			step = overlap - tail
			next_genre()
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
		var power := mix_power()
		for i in weights.size():
			var recording: String = NAMES[i]
			var trim_db: float = TARGET_LUFS - LOUDNESS[recording] + GAIN_DB.get(recording, 0.0)
			tracks.set_sync_stream_volume(i, maxf(-80.0, linear_to_db(sqrt(weights[i] / power)) + trim_db))
	volume_linear = gain if manual_show else gain * idle_scale
