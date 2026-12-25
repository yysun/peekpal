# Keep loops running together. Each mood keeps its place in the shuffle
# while another mood plays. Redirect fades from the actual audible mix.
extends AudioStreamPlayer

const BAR := 4.0 * 60.0 / 128.0
enum { IDLE, WORKING, AIRSHOW }
# The script outlives individual Plane views. The first three positions
# correspond to the mood enum. Jazz has a second idle and working pair.
const ORCHESTRAL := ["Idle", "Working", "Airshow"]
const JAZZ := ["WindowSeat", "GreenLights", "JazzAirshow", "SideStreet", "NightExpress"]
static var session_score: Array = [ORCHESTRAL, JAZZ].pick_random()
var names := session_score
# Integrated LUFS measured over each complete Ogg loop with FFmpeg ebur128.
# Match the quietest track before the user's volume control, without boosting peaks.
const TARGET_LUFS := -26.0
const LOUDNESS := {
	"Idle": -25.9, "Working": -24.4, "Airshow": -22.1,
	"WindowSeat": -26.0, "GreenLights": -24.5, "JazzAirshow": -22.2,
	"SideStreet": -19.5, "NightExpress": -24.4,
}
var tracks := AudioStreamSynchronized.new()
var selected := [IDLE, WORKING, AIRSHOW]
var remaining := [0.0, 0.0]
var target := IDLE
var current := -1
var weights := PackedFloat32Array()
var previous := PackedFloat32Array()
var elapsed := 0.0

func _ready() -> void:
	if names == JAZZ:
		selected[IDLE] = [0, 3].pick_random()
		selected[WORKING] = [1, 4].pick_random()
	tracks.stream_count = names.size()
	weights.resize(names.size())
	for i in names.size():
		var path := "res://plane/%s.ogg" % names[i]
		var loop: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else load(path)
		loop.loop = true
		tracks.set_sync_stream(i, loop)
		tracks.set_sync_stream_volume(i, -80.0)
	for mood in [IDLE, WORKING]:
		remaining[mood] = tracks.get_sync_stream(selected[mood]).get_length()
	stream = tracks
	volume_db = -80.0
	play()

func follow(working: bool, show: bool, gain: float, delta: float) -> void:
	target = AIRSHOW if show else WORKING if working else IDLE
	if target != AIRSHOW and names == JAZZ:
		if remaining[target] <= 0.0:
			selected[target] = target + 3 if selected[target] == target else target
			remaining[target] = tracks.get_sync_stream(selected[target]).get_length()
		remaining[target] -= delta
	if current != selected[target]:
		previous = weights.duplicate()
		current = selected[target]
		elapsed = 0.0
	if elapsed < BAR:
		elapsed = minf(BAR, elapsed + delta)
		var blend := 0.5 - 0.5 * cos(PI * elapsed / BAR)
		for i in weights.size():
			weights[i] = lerpf(previous[i], 1.0 if i == current else 0.0, blend)
			var trim_db: float = TARGET_LUFS - LOUDNESS[names[i]]
			tracks.set_sync_stream_volume(i, linear_to_db(maxf(0.0001, weights[i])) + trim_db)
	volume_linear = gain
