# Own one direct socket or one authorized relay while the scene sleeps.
# Never touch a Node or switch routes. Returning always takes a fresh snapshot.
extends RefCounted
const Link := preload("res://common/iphone/link.gd")
const Relay := preload("res://common/iphone/relay_listener.gd")
const Cues := preload("res://plane/cues.gd")
var audio: Callable
var thread := Thread.new()
var cancel := Semaphore.new()
var watching := false
var effects := 0.0
var voice := 0.0
var rate := 0
var received := 0
var pending := PackedByteArray()
var next := {}
var subtitle := ""

# Only the live headline belongs on iOS media displays. Bound by characters
# before crossing the native bridge, which accepts at most 2048 UTF-8 bytes.
func headline(text) -> bool:
	var line := ""
	if text is String and text.length() <= 8192:
		line = text.replace("\n", " ").replace("\t", " ").strip_escapes().strip_edges()
		if line.length() > 256: line = line.left(255) + "…"
	if line == subtitle: return true
	subtitle = line
	return audio.call("headline", line) == "ok"

func arm(output: Callable, current: String) -> bool:
	audio = output
	if audio.call("arm") != "ok": return false
	for key in ["music", "message", "commit"]:
		var data := FileAccess.get_file_as_bytes("res://listening/%s.m4a" % key)
		if data.is_empty() or audio.call("load." + key, "", data) != "ok":
			stop()
			return false
	if headline(current): return true
	stop()
	return false

func start_relay(remote, settings) -> void:
	voice = settings.gain("voice")
	var read := Relay.new(remote.origin, remote.authorization(), remote.run, remote.sequence, voice > 0 and not remote.legacy, relay_sound, headline)
	if audio.call("play", str(settings.gain("music"))) != "ok" or thread.start(poll_relay.bind(read)) != OK:
		stop()

func relay_sound(kind: String, bytes: PackedByteArray) -> bool:
	if kind == "pcm": return feed(bytes)
	return handle(null, kind, 0)

func poll_relay(read: Relay) -> void:
	watching = true
	while not cancel.try_wait() and audio.call("playing") == "ok" and read.step(Time.get_ticks_msec()):
		OS.delay_msec(20)
	read.client.close()
	audio.call("end")
	pending.clear()

func start(peer: WebSocketPeer, state: String, settings, acks: Array) -> void:
	watching = state == "watching"
	effects = settings.gain("effects")
	voice = settings.gain("voice")
	for id in acks:
		if peer.send_text(id) != OK:
			stop()
			return
	if audio.call("play", str(settings.gain("music"))) != "ok" or thread.start(run.bind(peer)) != OK:
		stop()

func stop() -> void:
	if thread.is_started():
		cancel.post()
		thread.wait_to_finish()
	elif audio.is_valid(): audio.call("end")

func run(peer: WebSocketPeer) -> void:
	poll(peer)
	audio.call("end")
	pending.clear()
	peer.close()

func poll(peer: WebSocketPeer) -> void:
	var ping := 0
	var deadline := Time.get_ticks_msec() + 8000
	if peer.send_text("voice.on" if voice > 0 else "voice.off") != OK: return
	while not cancel.try_wait():
		var now := Time.get_ticks_msec()
		if now >= deadline or audio.call("playing") != "ok": return
		peer.poll()
		if peer.get_ready_state() != WebSocketPeer.STATE_OPEN: return
		if now >= ping:
			if peer.send_text("ping") != OK: return
			ping = now + 2000
		while peer.get_available_packet_count():
			var bytes := peer.get_packet()
			deadline = now + 8000
			if peer.was_string_packet():
				if not handle(peer, bytes.get_string_from_utf8(), now): return
			elif not feed(bytes): return
		OS.delay_msec(40)

func feed(bytes: PackedByteArray) -> bool:
	if bytes.size() % 2 != 0 or received + bytes.size() > Link.MAX_VOICE: return false
	if rate == 0: return true
	received += bytes.size()
	pending.append_array(bytes)
	# Match the foreground player's initial cushion, then stream new chunks.
	return received < rate * 1.4 or flush_pcm()

func flush_pcm() -> bool:
	if pending.is_empty(): return true
	var ok: bool = audio.call("pcm", str(voice), pending) == "ok"
	pending = PackedByteArray()
	return ok

func handle(peer: WebSocketPeer, packet: String, now: int) -> bool:
	if packet == "pong": return true
	if packet in ["watching","mixed","unavailable","waiting"]: watching = packet == "watching"
	if packet in ["reset","waiting","mixed","unavailable"] and not headline(""): return false
	if packet in ["reset","voice.stop","waiting","mixed","unavailable"] or packet.begins_with("voice.start "):
		rate = 0
		pending.clear()
		received = 0
		if audio.call("voice.stop") != "ok": return false
		if packet.begins_with("voice.start ") and watching and voice > 0:
			var value := packet.substr(12)
			if not value.is_valid_int() or int(value) < 8000 or int(value) > 48000: return false
			rate = int(value)
			return audio.call("voice.start", str(rate)) == "ok"
		return true
	if packet == "voice.end":
		rate = 0
		received = 0
		return flush_pcm()
	if not packet.begins_with("["): return true # Ignore foreground preferences and relay grants.
	var item = JSON.parse_string(packet)
	if not watching or not item is Array or item.size() != 3 or not item[0] is String or not item[0].is_valid_int() or not item[2] is Dictionary: return false
	if peer.send_text(item[0]) != OK: return false
	if item[1] == "progress": return headline(item[2].get("text"))
	var cue := ""
	if item[1] == "git.changed" and item[2].get("commits", 0) > 0: cue = "commit"
	if item[1] == "user.followup" or (item[1] == "turn.started" and not item[2].has("total")): cue = "message"
	if cue == "" or effects <= 0 or now < next.get(cue, 0): return true
	next[cue] = now + int(1000 * Cues.GAP[cue])
	return audio.call(cue, str(effects * Cues.LEVEL[cue])) == "ok"
