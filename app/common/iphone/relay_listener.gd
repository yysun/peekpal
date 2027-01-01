# The foreground and background share one authorized stream. Each binary
# frame carries the matching headline and its new signed 16-bit PCM samples.
extends RefCounted
const CONNECTED := "Relay connected"
const Voice := preload("res://common/iphone/relay_voice.gd")
var socket: WebSocketPeer
var client := HTTPClient.new()
var origin: String
var authorization: String
var decoder: Voice
var headline: Callable
var foreground: Callable
var watch: RefCounted
var enabled: bool
var run: String
var seq: int
var fresh_until: int
var retry := false
var live := false
var idle_music := preload("res://common/iphone/idle_music.gd").new()
var rejoining := false
var quiet := false
var deadline := 0
var requested := false
var checking := false
var received := false
var audio := 0

func _init(url: String, header: String, current_run: String, current_seq: int, voice: bool, output: Callable, show: Callable) -> void:
	origin = url
	authorization = header
	run = current_run
	seq = current_seq
	enabled = voice
	decoder = Voice.new(output)
	headline = show
	fresh_until = Time.get_ticks_msec() + 15000

func outage() -> bool:
	retry = true
	return false

func close() -> void:
	client.close()
	if socket: socket.close()
	socket = null

func sleep_ms(_now: int) -> int:
	return 80 if received and audio == 0 and not checking else 20

func step(now: int) -> bool:
	if now >= fresh_until: return outage()
	if checking: return check_access(now)
	if socket == null:
		socket = WebSocketPeer.new()
		socket.inbound_buffer_size = 256 * 1024
		socket.handshake_headers = PackedStringArray([authorization])
		if foreground.is_valid(): socket.handshake_headers = PackedStringArray([authorization, "X-PeekPal-Original: 1"])
		var activity := "4" if foreground.is_valid() else "3"
		var path := "/api/stream?activity=" + activity + "&notify=1" + ("&voice=2" if enabled else "")
		var url := "wss://" + origin.trim_prefix("https://") + path
		if socket.connect_to_url(url, TLSOptions.client()) != OK: return outage()
		fresh_until = now + 7000
		received = false
	socket.poll()
	while socket.get_available_packet_count():
		var bytes := socket.get_packet()
		if not frame(bytes, socket.was_string_packet(), now): return false
		received = true
		fresh_until = now + 20000
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		if socket.get_close_code() == 1008: return false
		if received and socket.get_close_code() == 1000 and socket.get_close_reason() == "Renew":
			socket = null # Planned Worker rotation keeps the decoder cursor.
		elif received: return outage()
		else:
			# WebSocketPeer hides upgrade HTTP status. Check access without asking for events.
			checking = true
	return true

func frame(bytes: PackedByteArray, text: bool, now: int) -> bool:
	var pcm := PackedByteArray()
	if text:
		if bytes.size() > 70000: return false
	else:
		if not enabled or bytes.size() < 4: return false
		var length := bytes.decode_u32(0)
		if length > 70000 or length + 4 > bytes.size(): return false
		pcm = bytes.slice(4 + length)
		bytes = bytes.slice(4, 4 + length)
	var value = JSON.parse_string(bytes.get_string_from_utf8())
	if not value is Dictionary or not value.has("event") or not Voice.count_ok(value.get("audio")): return false
	if text != (value.audio == 0): return false
	if not text and not Voice.valid(value, pcm): return false
	var packet = value.event
	if packet == null: return outage()
	if not packet is Dictionary or not packet.get("run") is String or not packet.get("seq") is float: return false
	if packet.run == run and packet.seq < seq: return true
	var sample = packet.get("snapshot")
	if quiet and packet.run == run and packet.seq == seq and sample != null: return true
	var id := int(value.audio)
	if sample is Dictionary:
		if value.get("kind") in ["user","notice"] and sample.get("story") is Dictionary:
			sample.story.kind = value.kind
		var voice = sample.get("voice")
		if voice is Dictionary and voice.has("line"): return false
		if id:
			if not voice is Dictionary or voice.get("state") != "listening": return false
			if not sample.get("story") is Dictionary or not sample.story.get("text") is String: return false
	elif id: return false
	var changed: bool = packet.run != run
	if foreground.is_valid():
		if value.has("headline"):
			if sample != null or not value.headline is String or value.headline.length() > 8192: return false
			packet.headline = value.headline
		if not foreground.call(packet): return false
		run = packet.run
		seq = int(packet.seq)
		quiet = sample == null
	elif not accept(packet, now): return false
	if not enabled: return true
	if changed:
		if not decoder.silence(): return false
		decoder = Voice.new(decoder.sink)
	audio = id
	if not id: return decoder.accept({"voice":{"state":"ready"}})
	sample.voice.line = {"id":value.audio, "first":value.first, "end":value.end}
	return decoder.accept(sample, pcm)

# WebSocketPeer hides the HTTP status of failed upgrades. Probe access only.
func check_access(now: int) -> bool:
	if deadline == 0:
		deadline = now + 4000
		if client.get_status() == HTTPClient.STATUS_DISCONNECTED:
			var host := origin.trim_prefix("https://")
			var port := int(host.get_slice(":",1)) if host.contains(":") else 443
			if client.connect_to_host(host.get_slice(":",0), port, TLSOptions.client()) != OK: return outage()
	if now >= deadline: return outage()
	var result := client.poll()
	if client.get_status() == HTTPClient.STATUS_TLS_HANDSHAKE_ERROR: return false
	if result != OK: return outage()
	match client.get_status():
		HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING: return true
		HTTPClient.STATUS_CONNECTED:
			if not requested:
				var headers := PackedStringArray([authorization, "Accept-Encoding: identity"])
				requested = true
				return client.request(HTTPClient.METHOD_GET, "/api/stream", headers) == OK or outage()
		HTTPClient.STATUS_BODY: return failure(client.get_response_code())
		_: return outage()
	return failure(client.get_response_code())

func failure(code: int) -> bool:
	# Access denied, redirects and all unrecognized replies are terminal.
	retry = (checking and code == 426) or code in [408, 429] or (code >= 500 and code < 600)
	return false

func accept(packet, now: int) -> bool:
	if not packet is Dictionary or not packet.get("run") is String or packet.run.length() != 32: return false
	if not packet.get("seq") is float or packet.seq != floor(packet.seq) or packet.seq < 0 or packet.seq > 1e12: return false
	var sample = packet.get("snapshot")
	# An authenticated quiet cursor is different from JSON null (Stop or outage).
	if packet.has("snapshot") and sample == null:
		if run == packet.run and packet.seq < seq: return true
		if watch and run != packet.run: watch.clear_project()
		run = packet.run
		seq = int(packet.seq)
		quiet = true
		idle_music.quiet_relay(now)
		if watch: watch.waiting()
		rejoining = false
		fresh_until = now + 15000
		live = true
		if not headline.call(CONNECTED): return false
		return true
	if not sample is Dictionary or not sample.get("ready") is bool: return false
	if not sample.ready:
		if rejoining:
			return true
		return outage()
	if not sample.get("flight") is Dictionary: return false
	# A reconnect can land on a cached snapshot. Prime the voice cursor but
	# wait for a later publisher sequence before restoring live metadata.
	if run == packet.run and packet.seq < seq: return true
	if rejoining or run == "":
		if watch: watch.relay(sample, true)
		rejoining = false
		run = packet.run
		seq = int(packet.seq)
		return true
	# A project change on the authenticated connection starts a new viewer
	# cursor. Revocation and transport failures are handled by the socket.
	if packet.run != run:
		if watch: watch.clear_project()
		run = packet.run
		seq = -1
	if packet.seq == seq: return true
	quiet = false
	seq = int(packet.seq)
	fresh_until = now + 15000
	live = true
	idle_music.relay(sample, now)
	if watch: watch.relay(sample)
	var story = sample.get("story")
	if not headline.call(story.get("text") if story is Dictionary else ""): return false
	return true
