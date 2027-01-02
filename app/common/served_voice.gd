# A voice that scripts/voice_server.py keeps loaded for all windows. Plays its sound while the rest is still being made.
# Headlines go through a private socket, never through process arguments or logs.
extends "res://common/streamed_sound.gd"
# The same sound for the iPhone. A line that is made again starts again.
signal line_started(rate: int)
signal line_sound(bytes: PackedByteArray)
signal line_ended
signal line_stopped
const SCRIPT := "res://scripts/voice_server.py"
const WORDS := "res://scripts/pronunciations.txt"
const SECOND := 3 # The server left because another one has the lock.
const FAILED := 0xFFFFFFFF
const QUEUED := FAILED - 1
const SYNTHESIZING := FAILED - 2
var phase := 0 # Header-only server status for the current line, cleared by the first sample.
const WINDOWS_SCRIPT := "res://scripts/qwen_windows.py"
var windows := OS.get_name() == "Windows"
var installation := ""
var engine: String
var python: String
var path := ""
var available := false
var on := false
var loaded := false
var guard: RefCounted # Checks that a folder is this user's alone.
var trusted := false
var link: StreamPeerUDS
var starter := {}
var troubles := 0 # Starts and lines that failed since the last complete line.
var wait := 0.0
var line := 0 # A replaced headline may still have sound on its way. Its number tells.
var saying := 0
var job := {}
var sending := PackedByteArray()
var unsent := {} # Waits until the line before has gone out.
var bytes := PackedByteArray()
var spent := 0.0
var requested_at := 0
var submitted_at := 0
var faster_playback := false
var fast_line := false # A settings change applies to the next request.
var last_line_slow := false
var relay_ready := false
var pace_at := -1
var pace_audio_ms := 0
var fast_intervals := 0

func _init(name: String) -> void:
	engine = name
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--voice-home="):
			# Wu-SFT shares the CosyVoice 3 runtime. Its weights live in cosyvoice2-wu.
			installation = arg.trim_prefix("--voice-home=").path_join("cosyvoice3" if engine == "cosyvoice" else engine)
			python = installation.path_join("venv/Scripts/python.exe" if windows else "venv/bin/python")
			break

func look(user: String, checker: RefCounted) -> void:
	if engine == "cosyvoice" and not has_cosyvoice():
		available = false
		return
	if windows:
		available = false
		if not installation.is_absolute_path() or not FileAccess.file_exists(python) or not FileAccess.file_exists(WINDOWS_SCRIPT): return
		var packages := installation.path_join("venv/Lib/site-packages")
		if engine == "cosyvoice":
			available = true
		elif engine == "kokoro":
			available = (FileAccess.file_exists(packages.path_join("sherpa_onnx/__init__.py"))
				and FileAccess.file_exists(packages.path_join("numpy/__init__.py"))
				and has_kokoro("english") and has_kokoro("model"))
		elif engine == "qwen":
			available = (FileAccess.file_exists(packages.path_join("qwen_tts/__init__.py"))
				and (has_model("model-1.7b") or has_model("model")))
		return
	guard = checker
	available = OS.get_name() == "macOS" and user != "" and FileAccess.file_exists(python)
	# Another version of our files or another installation gets its own server. A socket path must be short.
	var version := python + FileAccess.get_file_as_string(SCRIPT) + FileAccess.get_file_as_string(WORDS)
	path = "/tmp/peekpal-%s/%s-%s.sock" % [user, engine, version.sha256_text().left(16)]

func has_cosyvoice() -> bool:
	# Reuse the CosyVoice runtime, without loading or requiring the v3 weights.
	if not installation.is_absolute_path(): return false
	for item in ["src/cosyvoice/cli/cosyvoice.py", "src/third_party/Matcha-TTS/matcha/utils/audio.py", "src/asset/zero_shot_prompt.wav"]:
		if not FileAccess.file_exists(installation.path_join(item)): return false
	var wu := installation.get_base_dir().path_join("cosyvoice2-wu")
	for item in ["src/figs/A0002_S0003_0_G0003_G0004_33.wav", "model/cosyvoice2.yaml", "model/CosyVoice-BlankEN/model.safetensors",
			"model/campplus.onnx", "model/speech_tokenizer_v2.onnx", "model/llm.pt", "model/flow.pt", "model/hift.pt"]:
		if not FileAccess.file_exists(wu.path_join(item)): return false
	return true

func has_kokoro(folder: String) -> bool:
	var base := installation.path_join(folder)
	for item in ["model.int8.onnx", "voices.bin", "tokens.txt", "lexicon-us-en.txt", "lexicon-zh.txt"]:
		if not FileAccess.file_exists(base.path_join(item)): return false
	return DirAccess.dir_exists_absolute(base.path_join("espeak-ng-data"))

func has_model(folder: String) -> bool:
	var base := installation.path_join(folder)
	for item in ["config.json", "model.safetensors", "speech_tokenizer/model.safetensors"]:
		if not FileAccess.file_exists(base.path_join(item)): return false
	return true

func open() -> void:
	if not available or on: return
	on = true
	troubles = 0
	trusted = false
	wait = 0.0

# The server leaves by itself once no window needs it.
func close() -> void:
	cancel()
	on = false
	lose()
	starter.clear()

func lose() -> void:
	phase = 0
	if link: link.disconnect_from_host()
	link = null
	loaded = false
	bytes.clear()
	sending.clear()
	unsent = {}

# Without this voice another one reads from here on.
func fail(why: String) -> void:
	push_warning(why)
	close()
	available = false

func speak(text: String, language: String, voice: String) -> void:
	# A local reminder starts only when idle. A redundant stop here would
	# discard the previous headline still buffered on a paired phone.
	if saying != 0: cancel()
	open()
	line += 1
	saying = line
	phase = 0
	begin(rate)
	reset_pace()
	requested_at = Time.get_ticks_msec()
	# A delayed SYNTHESIZING notification can arrive with the first audio.
	# Only a new request opens this window, never a status update or retry.
	submitted_at = requested_at
	fast_line = engine == "qwen" and faster_playback
	spent = 0.0
	job = {"id":line, "language":language, "voice":voice, "text":text, "status":true}
	send(job)

# Never wait for the server. Only the newest line matters.
func send(what: Dictionary) -> void:
	unsent = what
	push_out()

func push_out() -> void:
	while link:
		if sending.is_empty():
			if unsent.is_empty(): return
			sending = (JSON.stringify(unsent) + "\n").to_utf8_buffer()
			unsent = {}
		var gone: int = link.put_partial_data(sending)[1]
		if gone <= 0: return
		sending = sending.slice(gone)

func cancel() -> void:
	phase = 0
	if saying > 0 and not complete: send({"id":0, "language":"en", "text":""})
	saying = 0
	silence()
	line_stopped.emit()

func _process(delta: float) -> void:
	if not on: return
	if windows: poll_windows(delta)
	elif link: listen()
	else: connect_up(delta)
	if not on or saying == 0 or held: return
	if not complete: spent += delta # Since the last new sound.
	if loaded and phase == QUEUED and spent > 90.0: cancel() # A busy server is still usable.
	elif spent > (180.0 if not loaded else 90.0): fail("The %s voice timed out." % engine)
	else: play_buffered(Time.get_ticks_msec())

func play_buffered(now: int) -> void:
	# Keep measuring Relay's usual lead after desktop playback has started.
	if not complete and not relay_ready:
		relay_ready = can_stream(now - requested_at)
		if not relay_ready and not started:
			if not fast_line or last_line_slow: return
			var elapsed := now - submitted_at
			var reserve := 1200
			if windows:
				# 400 + 560 ms, with a second chance one batch later.
				reserve = 960 if elapsed <= 864 else 1920
			# MLX sends 400 ms batches. A fast first pair can hide a
			# slowdown. Require the third batch within its own 90% budget.
			elif pace_audio_ms != 800 or now - requested_at - pace_at > 360:
				return
			if elapsed > reserve * 0.9 or sound.size() * 1000 < reserve * 2 * rate: return
	play_on()

func reset_pace() -> void:
	relay_ready = false
	pace_at = -1
	pace_audio_ms = 0
	fast_intervals = 0

# A voice can take longer to start than to sustain speech. Measure two
# substantial intervals after startup, ignoring the small pipe fragments.
# Retain at least a second beyond Relay's initial 1.5 seconds of sound.
func steady_stream(audio_ms: int, elapsed_ms: int) -> bool:
	var added := audio_ms - pace_audio_ms
	if added < 800: return false
	var took := elapsed_ms - pace_at
	if pace_at >= 0 and took > 0 and took <= added * 0.9:
		fast_intervals += 1
	else:
		fast_intervals = 0
	pace_at = elapsed_ms
	pace_audio_ms = audio_ms
	return audio_ms >= 2500 and fast_intervals >= 2

# If the recent pace is uneven, cover the expected deficit over the
# rest of the line using the full synthesis time, including startup.
func can_stream(elapsed_ms: int) -> bool:
	var seconds := sound.size() / (2.0 * rate)
	if steady_stream(roundi(seconds * 1000), elapsed_ms): return true
	if seconds < 2.0: return false
	var cost := elapsed_ms / (1000.0 * seconds)
	if cost <= 0.8: return true
	if cost > 1.5: return false
	var duration: float = job.text.length() / (3.0 if job.language == "zh" else 11.0)
	return seconds >= 3.5 + maxf(0.0, cost - 0.95) * maxf(0.0, duration - seconds)

# Now and then a server or a line fails. A voice that keeps failing is as good as missing.
func trouble() -> void:
	troubles += 1
	if troubles >= 3: fail("The %s voice keeps failing." % engine)

# Windows uses inherited pipes. Only write after the worker starts reading.
# Keep the frame loop responsive even when a whole utterance arrives at once.
func poll_windows(delta: float) -> void:
	if starter.is_empty():
		wait -= delta
		if wait > 0: return
		wait = 1.0
		starter = preload("res://common/shell.gd").start(python, ["-I", ProjectSettings.globalize_path(WINDOWS_SCRIPT), engine])
		if starter.is_empty(): trouble()
		return
	if not OS.is_process_running(starter.pid):
		starter.clear()
		lose()
		trouble()
		if complete or not on: return
		if started: cancel()
		elif saying > 0:
			sound.clear()
			reset_pace()
			send(job)
		return
	var pipe: FileAccess = starter.stdio
	for i in 32:
		var count := pipe.get_length()
		if count <= 0: break
		bytes.append_array(pipe.get_buffer(mini(count, 16384)))
	unpack()
	if on and loaded and not unsent.is_empty():
		pipe.store_buffer((JSON.stringify(unsent) + "\n").to_utf8_buffer())
		unsent = {}

func connect_up(delta: float) -> void:
	wait -= delta
	if wait > 0.0: return
	wait = 0.25
	var folder := DirAccess.open(path.get_base_dir())
	if folder and folder.file_exists(path.get_file()):
		if not trusted: trusted = guard.private_path(path.get_base_dir(), true)
		if not trusted:
			fail("Cannot trust " + path.get_base_dir())
			return
		var fresh := StreamPeerUDS.new()
		if fresh.connect_to_host(path) == OK:
			fresh.poll()
			if fresh.get_status() == StreamPeerSocket.STATUS_CONNECTED:
				link = fresh
				if saying > 0 and not complete: send(job)
				return
	if not starter.is_empty():
		if OS.is_process_running(starter.pid): return
		var second := OS.get_process_exit_code(starter.pid) == SECOND
		starter = {}
		if second: wait = 2.0 # The other one is about to be ready, or to leave.
		else: trouble()
		return
	starter = preload("res://common/shell.gd").start_when_idle(python, ["-I", ProjectSettings.globalize_path(SCRIPT), engine, path])

func listen() -> void:
	link.poll()
	push_out()
	while link.get_status() == StreamPeerSocket.STATUS_CONNECTED: # A socket holds only a few KB.
		var arrived := link.get_available_bytes()
		if arrived <= 0: break
		bytes.append_array(link.get_data(arrived)[1])
		link.poll()
	unpack()
	if not link: return
	if link.get_status() == StreamPeerSocket.STATUS_CONNECTED: return
	# It stopped. Start again, but not forever. A headline that was half read is over.
	lose()
	starter = {}
	trouble()
	if saying == 0 or complete: return # All its sound is here.
	if started: cancel()
	else:
		sound.clear() # The new server begins again.
		reset_pace()
		send(job)

func unpack() -> void:
	var at := 0
	while bytes.size() - at >= 8:
		var id := bytes.decode_u32(at)
		var count := bytes.decode_u32(at + 4)
		if count in [QUEUED, SYNTHESIZING]:
			at += 8
			if id == saying and saying != 0:
				phase = count
				spent = 0.0
				if phase == SYNTHESIZING: requested_at = Time.get_ticks_msec()
			continue
		if count == FAILED:
			at += 8
			if id != saying: continue
			finish()
			line_ended.emit()
			trouble()
			if not on: return
			continue
		if bytes.size() - at - 8 < count: break
		if id == 0:
			if not loaded: spent = 0.0 # Start the synthesis interval after loading.
			loaded = true
			rate = bytes.decode_u32(at + 8)
		elif id == saying:
			phase = 0
			spent = 0.0
			if count == 0:
				# A fast prefix can hide a stalled tail. Only a whole line
				# delivered with 10% to spare can restore early starts.
				if engine == "qwen" and not sound.is_empty():
					last_line_slow = Time.get_ticks_msec() - submitted_at > 900.0 * sound.size() / (2 * rate)
				complete = true
				troubles = 0
				line_ended.emit()
			else:
				var more := bytes.slice(at + 8, at + 8 + count)
				if sound.is_empty(): line_started.emit(rate)
				sound.append_array(more)
				line_sound.emit(more)
		at += 8 + count
	if at > 0: bytes = bytes.slice(at)

func finish() -> void:
	phase = 0
	saying = 0
	super()

func _exit_tree() -> void:
	close()
