# Keep all three 16-bar loops on one clock. A new cue can redirect a fade
# from the current mix without restarting any of the instruments.
extends AudioStreamPlayer

const BAR := 4.0 * 60.0 / 128.0
const IDLE := Vector3.RIGHT
const WORKING := Vector3.UP
const AIRSHOW := Vector3.BACK
var tracks := AudioStreamSynchronized.new()
var weights := Vector3.ZERO
var previous := Vector3.ZERO
var target := Vector3.ZERO
var elapsed := 0.0

func _ready() -> void:
	tracks.stream_count = 3
	var names := ["Idle", "Working", "Airshow"]
	for i in names.size():
		# Loose skill installs have raw files. Exports remap them to imported resources.
		var path := "res://plane/%s.ogg" % names[i]
		var loop: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(path) if FileAccess.file_exists(path) else load(path)
		loop.loop = true
		tracks.set_sync_stream(i, loop)
		tracks.set_sync_stream_volume(i, -80.0)
	stream = tracks
	volume_db = -80.0
	play()

func follow(working: bool, show: bool, gain: float, delta: float) -> void:
	var next := AIRSHOW if show else WORKING if working else IDLE
	if next != target:
		previous = weights
		target = next
		elapsed = 0.0
	if elapsed < BAR:
		elapsed = minf(BAR, elapsed + delta)
		weights = previous.lerp(target, 0.5 - 0.5 * cos(PI * elapsed / BAR))
		for i in 3:
			tracks.set_sync_stream_volume(i, linear_to_db(maxf(0.0001, weights[i])))
	volume_linear = gain
