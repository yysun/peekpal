# Keep one local player through calls and network gaps. Only the foreground reads Nodes.
# The worker takes over the direct mirrors or Relay, using only existing credentials.
extends RefCounted
const Link := preload("res://common/iphone/link.gd")
const Relay := preload("res://common/iphone/relay_listener.gd")
const Cues := preload("res://plane/cues.gd")
var audio: Callable
var wifi: Callable # Native atomic status only. No scene access on the worker.
const Watch := preload("res://common/iphone/watch.gd")
var watch := Watch.new()
var track_offset := -1
var voice_only := false
var returning := Semaphore.new()
var thread := Thread.new()
var cancel := Semaphore.new()
var stopped := false
var interrupted := false
var ack_failed := false
var watching := false
var idle_music := preload("res://common/iphone/idle_music.gd").new()
var music := 0.0
var gain := 0.0
var effects := 0.0
var voice := 0.0
var rate := 0
var received := 0
var pending := PackedByteArray()
var next := {}
var subtitle := ""
const GAP_MS := 300000
var expires := 0
var ip := ""
var pin := ""
var token := ""
var origin := ""
var authorization := ""
var relay_key := ""
var relay_voice := false
var last_run := ""
var last_seq := -1
const Speech := preload("res://common/iphone/direct_speech.gd")
var lines := Speech.new()
const Second := preload("res://common/iphone/second.gd")
var extra: Second
var primary := ""
var extra_story := false
var played_until := 0
var finished := false

# Only the live headline belongs on iOS media displays. Bound by characters
# before crossing the native bridge, which accepts at most 2048 UTF-8 bytes.
func headline(text) -> bool:
	if voice_only: return true
	var line := Watch.media_line(text)
	if line == subtitle: return true
	subtitle = line
	return audio.call("headline", line) == "ok"

func arm(output: Callable, current: String, player) -> bool:
	audio = output
	if audio.call("arm") != "ok": return false
	voice_only = player == null
	if voice_only: return true
	# The foreground takes from the back of its circular shuffle queue.
	var order: Array = player.queue.duplicate()
	order.reverse()
	order.push_front(player.score)
	for key in ["message", "commit"]:
		var cue := FileAccess.get_file_as_bytes("res://listening/%s.m4a" % key)
		if cue.is_empty() or audio.call("load." + key, "", cue) != "ok":
			stop()
			return false
	for genre in order:
		var index: int = player.SETS[genre][player.target]
		var data := FileAccess.get_file_as_bytes("res://listening/%s.m4a" % player.NAMES[index])
		if data.is_empty() or audio.call("load.music", str(index), data) != "ok":
			stop()
			return false
	if headline(current): return true
	stop()
	return false

func start(phone) -> void:
	# Snapshot before the foreground clears its connection and Relay state.
	wifi = phone.wifi_status
	var remote = phone.remote
	effects = 0.0 if voice_only else phone.settings.level("effects") / 100.0
	voice = phone.settings.gain("voice")
	if remote.read_key != "" and remote.origin != "":
		origin = remote.origin
		relay_key = remote.read_key
		authorization = remote.authorization()
		relay_voice = voice > 0
	var peer: WebSocketPeer
	var read: Relay
	if remote.active:
		if origin == "":
			stop()
			return
		read = Relay.new(origin, authorization, remote.run, remote.sequence, relay_voice, relay_sound, headline)
	else:
		ip = phone.last_ip
		pin = phone.pem
		token = phone.token
		if phone.extra.state != "":
			primary = phone.hosts.identity(phone.hosts.active)
			extra = phone.extra
			phone.extra = Second.new()
			extra_story = phone.extra_story
			phone.extra_story = false
		peer = phone.socket if phone.state != "" else null
		watching = phone.state == "watching"
		for id in phone.acks:
			if peer.send_text(id) != OK:
				peer.close()
				peer = null
				break
	idle_music = phone.idle_music
	music = 0.0 if voice_only else phone.settings.level("music") / 100.0
	gain = music * idle_music.factor(Time.get_ticks_msec())
	var started: bool = audio.call("voice.only" if voice_only else "play", str(gain)) == "ok"
	if not started or thread.start(run.bind(peer, read)) != OK:
		stop()

func relay_sound(kind: String, bytes: PackedByteArray) -> bool:
	if kind == "pcm": return feed(bytes)
	return handle(null, kind, 0)

func stop(resuming := false) -> void:
	if thread.is_started():
		if resuming: returning.post()
		cancel.post()
		thread.wait_to_finish()
	elif audio.is_valid(): audio.call("end")
	watch.end()

func second_story(story: Dictionary) -> bool:
	var text := Watch.media_line(story.get("text"))
	if text == "" and not extra_story: return true
	extra_story = text != ""
	var line := extra.label + " · " + text if extra_story else ""
	var was_confirmed := watch.confirmed
	watch.confirmed = extra.confirmed
	watch.story(line)
	watch.confirmed = was_confirmed
	return headline(line)

func speak(kind: String, bytes: PackedByteArray) -> bool:
	if kind == "pcm": return feed(bytes)
	finished = kind == "voice.end"
	if not finished: played_until = 0
	return handle(null,kind,Time.get_ticks_msec())

func second_speech(kind: String, bytes: PackedByteArray) -> bool:
	return lines.receive(Speech.SECOND,kind,bytes,speak)

func poll_second(now: int) -> bool:
	if finished and now >= played_until:
		finished = false
		if not lines.advance(speak): return false
	if not extra: return true
	if not extra.socket and not without_wifi() and now >= extra.retry:
		extra.connect_saved(now)
	if extra.socket and (without_wifi() or not extra.step(now,voice > 0,second_story,second_speech)):
		extra.close()
		extra.retry = now + 3000
		return second_speech("voice.stop",PackedByteArray()) and second_story({})
	return true

func running(now: int) -> bool:
	if stopped or interrupted: return false
	if cancel.try_wait():
		stopped = true
		return false
	var state: String = audio.call("playing")
	if state == "skip":
		idle_music.skipped(now)
		state = "ok"
	# A suspended phone can return long after the previous network deadline.
	interrupted = state == "paused"
	stopped = not interrupted and state != "ok"
	if not stopped and not interrupted:
		stopped = not poll_second(now) or (expires != 0 and now >= expires)
		if extra and extra.state != "": expires = 0
	if stopped or interrupted: return false
	# Connectivity can change during backoff, before the next socket attempt.
	if expires != 0 and watch.status in ["Reconnecting", Watch.NO_NETWORK]:
		var missing := no_network()
		if missing != (watch.status == Watch.NO_NETWORK) and not show_gap(missing):
			stopped = true
			return false
	if now >= watch.refresh and watch.output.is_valid(): watch.publish()
	var level := music * idle_music.factor(now)
	if not voice_only and level != gain:
		if audio.call("music.gain", str(level)) != "ok":
			stopped = true
			return false
		gain = level
	return true

# Both transports have closed. Acknowledge only after dropping all partial speech.
func resume_after_call() -> bool:
	if extra: extra.close()
	lines = Speech.new()
	finished = false
	extra_story = false
	watch.reset("Paused")
	pending.clear()
	rate = 0
	received = 0
	watching = false
	subtitle = ""
	while not cancel.try_wait():
		match audio.call("rejoin"):
			"paused": OS.delay_msec(100)
			"ok":
				interrupted = false
				gain = -1.0 # Reapply any change that raced the interruption.
				expires = 0
				return true
			_: return false
	return false

func gap(now: int) -> bool:
	watching = false
	if extra:
		if not lines.receive(Speech.MAIN,"voice.stop",PackedByteArray(),speak): return false
		if extra.state != "": return true
	else:
		lines = Speech.new()
		finished = false
		if not handle(null,"voice.stop",now): return false
	if expires == 0: expires = now + GAP_MS
	return show_gap(no_network())

func show_gap(missing: bool) -> bool:
	watch.reset(Watch.NO_NETWORK if missing else "Reconnecting")
	return headline(Watch.NETWORK_LINE if missing else "Reconnecting…")

func no_network() -> bool:
	return wifi.is_valid() and wifi.call() == "no_network"

func without_wifi() -> bool:
	return wifi.is_valid() and wifi.call() in ["absent", "no_network"]

func wait_before_retry(delay: int, from_direct := false) -> bool:
	var due := Time.get_ticks_msec() + delay
	while running(Time.get_ticks_msec()):
		if from_direct and origin != "" and without_wifi(): return true
		if Time.get_ticks_msec() >= due: return true
		OS.delay_msec(40)
	return false

func run(peer: WebSocketPeer, read: Relay) -> void:
	var delay := 500
	while not stopped:
		var retry := true
		var from_direct := peer != null
		if peer:
			retry = poll(peer)
			peer.close()
			peer = null
		elif read:
			retry = poll_relay(read)
			read.close()
			last_run = read.run
			last_seq = read.seq
			read = null
		if interrupted:
			if not resume_after_call(): break
		elif not retry or stopped: break
		if expires == 0: delay = 500
		if not gap(Time.get_ticks_msec()): break
		if not wait_before_retry(delay,from_direct): continue # Call, expiry or cancellation.
		delay = mini(10000, delay * 2)
		if ip != "" and not without_wifi():
			peer = reconnect()
			if peer: continue
		if origin != "" and running(Time.get_ticks_msec()):
			if extra and extra.state != "": continue
			if extra: extra.close()
			extra = null
			read = Relay.new(origin, authorization, last_run, last_seq, relay_voice, relay_sound, headline)
			read.rejoining = true
	if extra: extra.close()
	watch.end()
	# Only an explicit return to the foreground may keep music running.
	var result: String = audio.call("end", "foreground" if returning.try_wait() else "")
	if not voice_only:
		if result.begins_with("skip:"): idle_music.skipped(Time.get_ticks_msec())
		track_offset = result.trim_prefix("skip:").to_int()
	pending.clear()

# Only an authenticated greeting permits mirror and voice requests. Never pair here.
func reconnect() -> WebSocketPeer:
	var peer := Link.pinned(ip, pin, Link.LOCAL_PATH)
	if not peer: return null
	var sent := false
	var until := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < until and running(Time.get_ticks_msec()):
		if without_wifi(): break
		peer.poll()
		if peer.get_ready_state() >= WebSocketPeer.STATE_CLOSING: break
		if peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
			if not sent:
				if peer.send_text(token) != OK: break
				sent = true
			if peer.get_available_packet_count():
				var line := peer.get_packet().get_string_from_utf8()
				if not peer.was_string_packet() or line not in ["ready watching","ready waiting","ready mixed","ready unavailable"]: break
				if peer.send_text("mirror1") != OK: break
				watching = line == "ready watching"
				if watching: idle_music.begin_mirror()
				else: idle_music.clear_turns(Time.get_ticks_msec())
				return peer
		OS.delay_msec(40)
	peer.close()
	return null

# A false result ends the session. Only transport failures enter recovery.
func shared_sound(kind: String, bytes: PackedByteArray, source: int) -> bool:
	return lines.receive(source,kind,bytes,speak)

func poll_relay(read: Relay) -> bool:
	read.shared_sound = shared_sound
	read.idle_music = idle_music
	read.watch = watch
	watching = true
	while running(Time.get_ticks_msec()):
		if no_network(): return true
		if not read.step(Time.get_ticks_msec()): return read.retry
		if read.live and expires != 0:
			# Stay on this route until the owner reopens the app.
			ip = ""
			pin = ""
			token = ""
			expires = 0
		OS.delay_msec(read.sleep_ms(Time.get_ticks_msec()))
	return false

func poll(peer: WebSocketPeer) -> bool:
	if not running(Time.get_ticks_msec()): return false
	ack_failed = false
	var ping := 0
	var deadline := Time.get_ticks_msec() + 8000
	if peer.send_text("voice.on" if voice > 0 else "voice.off") != OK: return true
	while running(Time.get_ticks_msec()):
		var now := Time.get_ticks_msec()
		if without_wifi() or now >= deadline: return true
		peer.poll()
		if peer.get_ready_state() != WebSocketPeer.STATE_OPEN: return true
		if now >= ping:
			if peer.send_text("ping") != OK: return true
			ping = now + 2000
		while peer.get_available_packet_count():
			var bytes := peer.get_packet()
			deadline = now + 8000
			if peer.was_string_packet():
				var packet := bytes.get_string_from_utf8()
				if extra and packet.begins_with("voice."):
					if packet != "voice.stop" and (not watching or voice <= 0): continue
					if not lines.receive(Speech.MAIN,packet,PackedByteArray(),speak): return false
				elif not handle(peer,packet,now): return ack_failed
			elif extra:
				if not lines.receive(Speech.MAIN,"pcm",bytes,speak): return false
			elif not feed(bytes): return false
		OS.delay_msec(40)
	return false

func feed(bytes: PackedByteArray) -> bool:
	if bytes.size() % 2 != 0 or received + bytes.size() > Link.MAX_VOICE: return false
	if rate == 0: return true
	received += bytes.size()
	pending.append_array(bytes)
	# Match the foreground player's initial cushion, then stream new chunks.
	return received < rate * 1.4 or flush_pcm()

func flush_pcm() -> bool:
	if pending.is_empty(): return true
	# Native playback drains after the last packet. Keep the other line queued
	# through the duration of the samples already handed to the audio engine.
	if lines.owner and rate > 0:
		played_until = maxi(played_until,Time.get_ticks_msec()) + ceili(pending.size() * 500.0 / rate)
	var ok: bool = audio.call("pcm", str(voice), pending) == "ok"
	pending = PackedByteArray()
	return ok

func handle(peer: WebSocketPeer, packet: String, now: int) -> bool:
	if packet.begins_with("display "):
		var flags = JSON.parse_string(packet.substr(8))
		watch.display(flags[4] if flags is Array and flags.size() == 5 else "")
		return true
	if packet == "pong":
		watch.confirmed = true
		if watch.status in ["Reconnecting", Watch.NO_NETWORK]:
			watch.status = "Waiting"
			watch.publish()
		idle_music.confirm_mirror(now)
		var recovering := expires != 0
		expires = 0
		return not recovering or subtitle not in ["Reconnecting…", Watch.NETWORK_LINE] or headline("")
	if packet.begins_with("relay "):
		# Never adopt new credentials on a worker. A changed grant revokes fallback.
		var grant = JSON.parse_string(packet.substr(6))
		if not grant is Dictionary or grant.get("url") != origin or grant.get("sites", grant.get("read")) != relay_key:
			origin = ""
		return true
	if packet in ["watching","mixed","unavailable","waiting"]: watching = packet == "watching"
	if packet in ["reset","waiting","mixed","unavailable"]:
		idle_music.clear_turns(now)
		watch.clear_project()
		if not extra_story and not headline(""): return false
		if extra: return lines.receive(Speech.MAIN,"voice.stop",PackedByteArray(),speak)
	if packet in ["reset","voice.stop","waiting","mixed","unavailable"] or packet.begins_with("voice.start "):
		rate = 0
		pending.clear()
		received = 0
		if audio.call("voice.stop") != "ok": return false
		var speaking := extra.state == "watching" if extra and lines.owner == Speech.SECOND else watching
		if packet.begins_with("voice.start ") and speaking and voice > 0:
			var value := packet.substr(12)
			if not value.is_valid_int() or int(value) < 8000 or int(value) > 48000: return false
			rate = int(value)
			return audio.call("voice.start", str(rate)) == "ok"
		return true
	if packet == "voice.end":
		var ok := flush_pcm()
		rate = 0
		received = 0
		return ok
	if not packet.begins_with("["): return true # Ignore foreground preferences.
	var item = JSON.parse_string(packet)
	if not watching or not item is Array or item.size() != 3 or not item[0] is String or not item[0].is_valid_int() or not item[2] is Dictionary: return false
	if peer.send_text(item[0]) != OK:
		ack_failed = true
		return false
	if item[1] == "progress" and extra:
		var text := Watch.media_line(item[2].get("text"))
		if text == "" and extra_story: return true
		extra_story = false
		var line := primary + " · " + text if text != "" else ""
		watch.story(line)
		return headline(line)
	watch.direct(item[1], item[2])
	if item[1] == "progress": return headline(item[2].get("text"))
	if item[1] is String: idle_music.direct(item[1], item[2], now)
	var cue := ""
	if item[1] == "git.changed" and item[2].get("commits", 0) > 0: cue = "commit"
	if item[1] == "user.followup" or (item[1] == "turn.started" and not item[2].has("total")): cue = "message"
	if cue == "" or effects <= 0 or now < next.get(cue, 0): return true
	next[cue] = now + int(1000 * Cues.GAP[cue])
	return audio.call(cue, str(effects * Cues.LEVEL[cue])) == "ok"
