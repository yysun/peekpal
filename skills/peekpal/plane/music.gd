# Keep loops running together. Each mood keeps its place in the shuffle
# while another mood plays. Redirect fades from the actual audible mix.
extends AudioStreamPlayer

const BAR := 4.0 * 60.0 / 128.0
enum { IDLE, WORKING, AIRSHOW }
const NAMES := ["Idle", "Working", "Airshow", "WindowSeat", "SideStreet", "GreenLights", "NightExpress"]
# Match the original Side Street master (-19.5 LUFS) to Idle (-25.9 LUFS).
const TRIM_DB := {"SideStreet": -6.5}
const POOLS := [[0, 3, 4], [1, 5, 6]]
var tracks := AudioStreamSynchronized.new()
var bags := [[], []]
var selected := [-1, -1, 2]
var remaining := [0.0, 0.0]
var target := IDLE
var current := -1
var weights := PackedFloat32Array()
var previous := PackedFloat32Array()
var elapsed := 0.0

func _ready() -> void:
	tracks.stream_count = NAMES.size()
	weights.resize(NAMES.size())
	for i in NAMES.size():
		var path := "res://plane/%s.ogg" % NAMES[i]
		var loop: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else load(path)
		loop.loop = true
		tracks.set_sync_stream(i, loop)
		tracks.set_sync_stream_volume(i, -80.0)
	stream = tracks
	volume_db = -80.0
	play()

func advance(mood: int) -> void:
	var bag: Array = bags[mood]
	if bag.is_empty():
		bag.assign(POOLS[mood])
		bag.shuffle()
		if bag.back() == selected[mood]:
			bag.push_front(bag.pop_back())
	selected[mood] = bag.pop_back()
	remaining[mood] = tracks.get_sync_stream(selected[mood]).get_length()

func follow(working: bool, show: bool, gain: float, delta: float) -> void:
	target = AIRSHOW if show else WORKING if working else IDLE
	if target != AIRSHOW:
		if remaining[target] <= 0.0:
			advance(target)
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
			tracks.set_sync_stream_volume(i, linear_to_db(maxf(0.0001, weights[i])) + TRIM_DB.get(NAMES[i], 0.0))
	volume_linear = gain
