# Plays mono 16-bit sound while the rest of it is still arriving. The Mac and the iPhone both use it.
extends AudioStreamPlayer
var opened := false # From the start of a line to its last sample.
var rate := 24000
var sound := PackedByteArray()
var played := 0 # Bytes of it handed to the player.
var complete := false # All of it has arrived.
var started := false
var held := false # stream_paused is lost while nothing plays yet.
var ahead := 0.7 # Seconds to have before playing, against gaps on a busy computer or network.
var room := 0 # Free space of an empty buffer. Back at this, everything has played.
var level := 1.0
var fade: Tween

func begin(speed: int) -> void:
	silence()
	opened = true
	rate = speed

func hold(value: bool) -> void:
	held = value
	stream_paused = value

func set_level(value: float) -> void:
	level = value
	if not (fade and fade.is_running()): volume_linear = level

# Stop at once, but without a click.
func silence() -> void:
	forget()
	if held or not is_inside_tree():
		held = false
		stream_paused = false
		stop()
	elif playing and not (fade and fade.is_running()):
		fade = create_tween()
		fade.tween_property(self, "volume_linear", 0.0, 0.08)
		fade.tween_callback(stop)

func forget() -> void:
	opened = false
	complete = false
	started = false
	sound.clear()
	played = 0

# Everything has played.
func finish() -> void:
	forget()
	stop()

func play_on() -> void:
	if not opened or held: return
	var left := (sound.size() - played) / 2
	var enough := complete or left >= ahead * rate
	if not started:
		if not enough: return
		if left == 0: # Nothing to say.
			finish()
			return
		var output := AudioStreamGenerator.new()
		output.mix_rate = rate
		output.buffer_length = 1.0
		if fade: fade.kill()
		volume_linear = level
		stream = output
		play()
		room = get_stream_playback().get_frames_available()
		started = true
	var playback: AudioStreamGeneratorPlayback = get_stream_playback()
	var free_now := playback.get_frames_available()
	if free_now >= room:
		if complete and left == 0:
			finish()
			return
		if not enough: return # Ran dry. One pause is better than a stutter.
	var next := PackedVector2Array()
	next.resize(mini(mini(free_now, left), 4800))
	if next.is_empty(): return
	for i in next.size():
		var sample := sound.decode_s16(played + 2 * i) / 32768.0
		next[i] = Vector2(sample, sample)
	playback.push_buffer(next)
	played += 2 * next.size()
