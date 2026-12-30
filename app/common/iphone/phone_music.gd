extends "res://plane/music.gd"

# Godot owns the score and fade weights. On iOS only the native players
# render music, including while the scene and its audio driver are suspended.
var output: Callable
var levels := PackedFloat32Array()
var awaiting_activity := false
var suspended := false
var primary := false

func start_output() -> void:
	if not Engine.has_meta("peekpal_listen"):
		super.start_output()
		return
	output = Engine.get_meta("peekpal_listen")
	levels.resize(NAMES.size())

func has_output() -> bool:
	return not suspended and (output.is_valid() or playing)

func set_primary(enabled: bool) -> void:
	if output.is_valid() and primary != enabled:
		if output.call("music.primary", "1" if enabled else "0") == "ok": primary = enabled

func suspend(listening: bool) -> void:
	suspended = true
	if output.is_valid():
		if not listening:
			output.call("music.off")
			primary = false
		levels.fill(0.0)
	else:
		stream_paused = true

func resume_from(offset: int) -> void:
	if not suspended: return
	suspended = false
	if not output.is_valid(): stream_paused = false
	if offset < 0: return
	primary = false # Recheck after a remote Stop or route loss.
	awaiting_activity = true
	for step in offset: next_genre()
	# The native player is already looping this recording. Discard a partial
	# foreground fade without seeking, restarting or rotating on the first frame.
	select_score()
	current = selected[target]
	weights.fill(0.0)
	weights[current] = 1.0
	elapsed = fade

func follow(mood: int, gain: float, delta: float, manual_show := false) -> void:
	if suspended: return
	super.follow(target if awaiting_activity else mood, gain, delta, manual_show)
	if not output.is_valid(): return
	# The AACs already include the per-recording loudness adjustments.
	var scale := volume_linear / sqrt(mix_power())
	for i in weights.size():
		var level := float(sqrt(weights[i]) * scale)
		if levels[i] == level or (levels[i] > 0 and level > 0 and is_equal_approx(levels[i], level)): continue
		var key := "mix." + str(i)
		var result: String = output.call(key, str(level))
		if result == "load":
			var data := FileAccess.get_file_as_bytes("res://listening/%s.m4a" % NAMES[i])
			result = output.call(key, str(level), data)
		if result == "ok": levels[i] = level

func _exit_tree() -> void:
	if output.is_valid(): output.call("music.off")
