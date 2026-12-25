# Reads headlines with an optional local Kokoro installation, or with the voice of the system.
# Keep headlines out of process arguments and logs.
extends AudioStreamPlayer
signal cancelled
var deliver := Callable()
var rendering_system := false
const Choice := preload("res://common/choice.gd")
var python := OS.get_environment("HOME").path_join(".local/share/peekpal/kokoro/venv/bin/python")
var kokoro := false
var system := false
var wanted := "kokoro" # From the settings. The other one steps in when it is missing.
var tts: Object = DisplayServer
var voices := {} # The system takes a moment to list them, so ask once per language.
var line := 0 # Numbers the lines given to the system. A cancelled line may report its end late.
var saying := 0 # The line the system reads now.
var spent := 0.0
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
	kokoro = OS.get_name() == "macOS" and FileAccess.file_exists(python)
	system = tts.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)
	if engine() == "": return
	if system:
		for event in [DisplayServer.TTS_UTTERANCE_ENDED, DisplayServer.TTS_UTTERANCE_CANCELED]:
			tts.tts_set_utterance_callback(event, done)
	choice = Choice.new("voice", client.project, client.store_home, client.uid)
	enabled = choice.recall() != ""

# Who reads now: "kokoro", "system" or, with neither, "".
func engine() -> String:
	if kokoro and (wanted == "kokoro" or not system): return "kokoro"
	return "system" if system else ""

func set_wanted(value: String) -> void:
	var before := engine()
	wanted = value
	if engine() != before: cancel()

func done(id: int) -> void:
	if id == saying: saying = 0

func toggle() -> void:
	if not choice: return
	enabled = not enabled
	if not enabled: cancel()
	if not choice.remember("on" if enabled else ""): push_warning("Could not save speech preference.")

# The system keeps the volume a line started with.
func set_level(value: float) -> void:
	level = value
	if not (fade and fade.is_running()): volume_linear = level

func busy() -> bool:
	return enabled and (not worker.is_empty() or playing or saying > 0)

func hold(value: bool) -> void:
	held = value
	if playing: stream_paused = value
	if saying > 0:
		if value: tts.tts_pause()
		else: tts.tts_resume()

func cancel() -> void:
	deliver = Callable()
	cancelled.emit()
	held = false
	if stream_paused: finish_playback()
	last = ""
	hush()
	if not worker.is_empty() and OS.is_process_running(worker.pid): OS.kill(worker.pid)
	worker.clear()
	pcm.clear()
	if playing and is_inside_tree() and not (fade and fade.is_running()):
		fade = create_tween()
		fade.tween_property(self, "volume_linear", 0.0, 0.08)
		fade.tween_callback(finish_playback)

func hush() -> void:
	if saying == 0: return
	saying = 0
	tts.tts_stop()

func finish_playback() -> void:
	stop()
	stream = null

func speak(text: String, send := Callable()) -> void:
	if not enabled or text.is_empty() or text == last: return
	cancel()
	var language := "zh" if han.search(text) else "en"
	if engine() == "system" and not send.is_valid():
		speak_system(text, language)
		return
	deliver = send
	rendering_system = engine() == "system"
	if rendering_system:
		var helper := ProjectSettings.globalize_path("res://scripts/system_voice.swift")
		worker = preload("res://common/shell.gd").start("/usr/bin/swift", [helper, "zh-CN" if language == "zh" else "en-US"])
		if worker.is_empty():
			deliver = Callable()
			speak_system(text, language)
			return
		last = text
		started = Time.get_ticks_msec()
		worker.stdio.store_line(text)
	else: speak_kokoro(text, language)

func speak_system(text: String, language: String) -> void:
	if not voices.has(language): voices[language] = tts.tts_get_voices_for_language(language)
	if voices[language].is_empty():
		push_warning("The system has no voice for this language: " + language)
		return
	last = text
	line += 1
	saying = line
	spent = 0.0
	tts.tts_speak(text, voices[language][0], roundi(level * 100), 1.0, 1.0, line, true)

func speak_kokoro(text: String, language: String) -> void:
	var script := ProjectSettings.globalize_path("res://scripts/speak.py")
	worker = preload("res://common/shell.gd").start(python, ["-I", script, language])
	if worker.is_empty():
		push_warning("Could not start Kokoro.")
		return
	last = text
	started = Time.get_ticks_msec()
	worker.stdio.store_line(text)

func _process(delta: float) -> void:
	if saying > 0 and not held:
		spent += delta
		if spent > 60.0: # Its end was never reported. Do not hold up a replay.
			cancel()
			push_warning("The system voice timed out.")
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
			push_warning("Speech synthesis timed out.")
		return
	var success := OS.get_process_exit_code(worker.pid) == 0
	worker.clear()
	if not success or pcm.size() < 6 or pcm.size() % 2 != 0:
		pcm.clear()
		var failed := last
		last = ""
		deliver = Callable()
		if rendering_system:
			speak_system(failed, "zh" if han.search(failed) else "en")
		push_warning("Could not render headline audio.")
		return
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = pcm.decode_u32(0)
	clip.data = pcm.slice(4)
	if deliver.is_valid(): deliver.call(pcm)
	deliver = Callable()
	pcm.clear()
	if fade: fade.kill()
	volume_linear = level
	stream = clip
	play()
	stream_paused = held

func _exit_tree() -> void:
	hush()
	if not worker.is_empty() and OS.is_process_running(worker.pid): OS.kill(worker.pid)
