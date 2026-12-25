# Optional local Kokoro installation. Keep headlines out of process arguments and logs.
extends AudioStreamPlayer
const Choice := preload("res://common/choice.gd")
var python := OS.get_environment("HOME").path_join(".local/share/peekpal/kokoro/venv/bin/python")
var choice: Choice
var enabled := false
var last := ""
var worker := {}
var pcm := PackedByteArray()
var fade: Tween
var held := false
var level := 1.0 # From the settings.
var started := 0
var han := RegEx.create_from_string(r"\p{Han}")

func configure(client: Node) -> void:
	if OS.get_name() != "macOS" or not FileAccess.file_exists(python): return
	choice = Choice.new("voice", client.project, client.store_home, client.uid)
	enabled = choice.recall() == "kokoro"

func toggle() -> void:
	if not choice: return
	enabled = not enabled
	if not enabled: cancel()
	if not choice.remember("kokoro" if enabled else ""): push_warning("Could not save speech preference.")

func set_level(value: float) -> void:
	level = value
	if not (fade and fade.is_running()): volume_linear = level

func busy() -> bool:
	return enabled and (not worker.is_empty() or playing)

func hold(value: bool) -> void:
	held = value
	if playing: stream_paused = value

func cancel() -> void:
	held = false
	if stream_paused: finish_playback()
	last = ""
	if not worker.is_empty() and OS.is_process_running(worker.pid): OS.kill(worker.pid)
	worker.clear()
	pcm.clear()
	if playing and is_inside_tree() and not (fade and fade.is_running()):
		fade = create_tween()
		fade.tween_property(self, "volume_linear", 0.0, 0.08)
		fade.tween_callback(finish_playback)

func finish_playback() -> void:
	stop()
	stream = null

func speak(text: String) -> void:
	if not enabled or text.is_empty() or text == last: return
	cancel()
	var script := ProjectSettings.globalize_path("res://scripts/speak.py")
	var language := "zh" if han.search(text) else "en"
	worker = preload("res://common/shell.gd").start(python, ["-I", script, language])
	if worker.is_empty():
		push_warning("Could not start Kokoro.")
		return
	last = text
	started = Time.get_ticks_msec()
	worker.stdio.store_line(text)

func _process(_delta: float) -> void:
	if worker.is_empty(): return
	# Drain both pipes while Python runs. Only read bytes already available.
	var running := OS.is_process_running(worker.pid)
	var available: int = worker.stdio.get_length()
	if available > 0: pcm.append_array(worker.stdio.get_buffer(available))
	var errors: int = worker.stderr.get_length()
	if errors > 0: worker.stderr.get_buffer(errors)
	if running:
		if Time.get_ticks_msec() - started > 30000:
			cancel()
			push_warning("Kokoro timed out.")
		return
	var success := OS.get_process_exit_code(worker.pid) == 0
	worker.clear()
	if not success or pcm.size() < 6 or pcm.size() % 2 != 0:
		pcm.clear()
		last = ""
		push_warning("Kokoro could not read the headline.")
		return
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = pcm.decode_u32(0)
	clip.data = pcm.slice(4)
	pcm.clear()
	if fade: fade.kill()
	volume_linear = level
	stream = clip
	play()
	stream_paused = held

func _exit_tree() -> void:
	if not worker.is_empty() and OS.is_process_running(worker.pid): OS.kill(worker.pid)
