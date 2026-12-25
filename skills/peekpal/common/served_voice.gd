# A voice that scripts/voice_server.py keeps loaded for all windows. Plays its sound while the rest is still being made.
# Headlines go through a private socket, never through process arguments or logs.
extends AudioStreamPlayer
const SCRIPT := "res://scripts/voice_server.py"
const WORDS := "res://scripts/pronunciations.txt"
const SECOND := 3 # The server left because another one has the lock.
const FAILED := 0xFFFFFFFF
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
var rate := 24000
var line := 0 # A replaced headline may still have sound on its way. Its number tells.
var saying := 0
var job := {}
var sending := PackedByteArray()
var unsent := {} # Waits until the line before has gone out.
var complete := false # All sound of this headline has arrived.
var bytes := PackedByteArray()
var sound := PackedByteArray() # Mono, 16 bits.
var played := 0 # Bytes of it handed to the player.
var started := false
var held := false # stream_paused is lost while nothing plays yet.
var ahead := 0.7 # Seconds to have before playing, against gaps on a busy computer.
var room := 0 # Free space of an empty buffer. Back at this, everything has played.
var level := 1.0
var fade: Tween
var spent := 0.0

func _init(name: String) -> void:
	engine = name
	python = OS.get_environment("HOME").path_join(".local/share/peekpal/%s/venv/bin/python" % engine)

func look(user: String, checker: RefCounted) -> void:
	guard = checker
	available = OS.get_name() == "macOS" and user != "" and FileAccess.file_exists(python)
	# Another version of our files or another installation gets its own server. A socket path must be short.
	var version := python + FileAccess.get_file_as_string(SCRIPT) + FileAccess.get_file_as_string(WORDS)
	path = "/tmp/peekpal-%s/%s-%s.sock" % [user, engine, version.sha256_text().left(16)]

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
	cancel()
	open()
	line += 1
	saying = line
	spent = 0.0
	job = {"id":line, "language":language, "voice":voice, "text":text}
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

func hold(value: bool) -> void:
	held = value
	stream_paused = value

func set_level(value: float) -> void:
	level = value
	if not (fade and fade.is_running()): volume_linear = level

func cancel() -> void:
	if saying > 0 and not complete: send({"id":0, "language":"en", "text":""})
	saying = 0
	complete = false
	started = false
	sound.clear()
	played = 0
	if held or not is_inside_tree():
		held = false
		stream_paused = false
		stop()
	elif playing and not (fade and fade.is_running()):
		fade = create_tween()
		fade.tween_property(self, "volume_linear", 0.0, 0.08)
		fade.tween_callback(stop)

func _process(delta: float) -> void:
	if not on: return
	if link: listen()
	else: connect_up(delta)
	if not on or saying == 0 or held: return
	if not complete: spent += delta # Since the last new sound.
	if spent > 90.0: fail("The %s voice timed out." % engine)
	else: play_on()

# Now and then a server or a line fails. A voice that keeps failing is as good as missing.
func trouble() -> void:
	troubles += 1
	if troubles >= 3: fail("The %s voice keeps failing." % engine)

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
	starter = preload("res://common/shell.gd").start(python, ["-I", ProjectSettings.globalize_path(SCRIPT), engine, path])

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
		send(job)

func unpack() -> void:
	var at := 0
	while bytes.size() - at >= 8:
		var id := bytes.decode_u32(at)
		var count := bytes.decode_u32(at + 4)
		if count == FAILED:
			at += 8
			if id != saying: continue
			finish()
			trouble()
			if not on: return
			continue
		if bytes.size() - at - 8 < count: break
		if id == 0:
			loaded = true
			rate = bytes.decode_u32(at + 8)
		elif id == saying:
			spent = 0.0
			if count == 0:
				complete = true
				troubles = 0
			else: sound.append_array(bytes.slice(at + 8, at + 8 + count))
		at += 8 + count
	if at > 0: bytes = bytes.slice(at)

func play_on() -> void:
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

func finish() -> void:
	sound.clear()
	played = 0
	saying = 0
	complete = false
	started = false
	stop()

func _exit_tree() -> void:
	close()
