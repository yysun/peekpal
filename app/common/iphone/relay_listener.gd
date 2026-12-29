# One authorized socket delivers all changes. Only a voice notice starts a
# download. The background thread and foreground use the same transport.
extends RefCounted
const Voice := preload("res://common/iphone/relay_voice.gd")
var socket: WebSocketPeer
var client := HTTPClient.new()
var origin: String
var authorization: String
var decoder: Voice
var headline: Callable
var foreground: Callable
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
var body := PackedByteArray()
var checking := false
var received := false
var audio := 0
var title := ""
var announced := -1
var fetching := -1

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

func cancel_download() -> void:
	client.close()
	body.clear()
	requested = false
	deadline = 0
	fetching = -1

func close() -> void:
	cancel_download()
	if socket: socket.close()
	socket = null

func sleep_ms(_now: int) -> int:
	return 80 if received and audio == 0 and not checking else 20

func step(now: int) -> bool:
	if now >= fresh_until: return outage()
	if checking: return download(now)
	if socket == null:
		socket = WebSocketPeer.new()
		socket.inbound_buffer_size = 131072
		socket.handshake_headers = PackedStringArray([authorization])
		var path := "/api/stream?activity=3&notify=1" + ("&voice=1" if enabled else "")
		var url := "wss://" + origin.trim_prefix("https://") + path
		if socket.connect_to_url(url, TLSOptions.client()) != OK: return outage()
		fresh_until = now + 7000
		received = false
	socket.poll()
	while socket.get_available_packet_count():
		var bytes := socket.get_packet()
		if not socket.was_string_packet() or bytes.size() > 70000: return false
		if not notice(JSON.parse_string(bytes.get_string_from_utf8()), now): return false
		received = true
		fresh_until = now + 20000
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		if socket.get_close_code() == 1008: return false
		if received and socket.get_close_code() == 1000 and socket.get_close_reason() == "Renew":
			socket = null # Planned Worker rotation keeps the cursor and pending download.
		elif received: return outage()
		else:
			# WebSocketPeer hides upgrade HTTP status. Check access without asking for events.
			cancel_download()
			checking = true
	if checking or fetching >= 0 or announced >= 0: return download(now)
	return true

func notice(value, now: int) -> bool:
	if not value is Dictionary or not value.has("event") or not Voice.count_ok(value.get("audio")): return false
	var packet = value.event
	if packet == null: return outage()
	if not packet is Dictionary or not packet.get("run") is String or not packet.get("seq") is float: return false
	if packet.run == run and packet.seq < seq: return true
	var sample = packet.get("snapshot")
	if quiet and packet.run == run and packet.seq == seq and sample != null: return true
	var id := int(value.audio)
	var story = sample.get("story") if sample is Dictionary else null
	if id and (not enabled or not story is Dictionary or not story.get("text") is String): return false
	var changed: bool = packet.run != run
	if foreground.is_valid():
		if not foreground.call(packet): return false
		run = packet.run
		seq = int(packet.seq)
		quiet = sample == null
	elif not accept(packet, now): return false
	if not enabled: return true
	if changed:
		if not decoder.silence(): return false
		decoder = Voice.new(decoder.sink)
	if changed or id != audio or (id and title != story.text):
		cancel_download()
		announced = -1
		if not decoder.silence(): return false
		audio = id
		title = story.text if id else ""
	if not id:
		return decoder.accept({"voice":{"state":"ready"}})
	if decoder.initial:
		# The first frame can describe a line already playing before we joined.
		decoder.initial = false
		decoder.id = id
		decoder.finished = true
	if id > decoder.id or (id == decoder.id and not decoder.finished):
		announced = seq
	return true

func download(now: int) -> bool:
	if deadline == 0:
		fetching = announced
		announced = -1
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
				if not checking: headers.append("X-PeekPal-Voice: " + decoder.cursor())
				requested = true
				var path := "/api/stream" if checking else "/api/flight?events=5"
				return client.request(HTTPClient.METHOD_GET, path, headers) == OK or outage()
		HTTPClient.STATUS_BODY:
			if checking or client.get_response_code() != 200: return failure(client.get_response_code())
			if client.get_response_body_length() > Voice.LIMIT: return false
			body.append_array(client.read_response_body_chunk())
			if body.size() > Voice.LIMIT: return false
			if client.get_status() == HTTPClient.STATUS_BODY: return true
		_: return outage()
	if checking or client.get_response_code() != 200: return failure(client.get_response_code())
	var packet = JSON.parse_string(body.get_string_from_utf8())
	var minimum := fetching
	cancel_download()
	if packet == null: return true
	if not packet is Dictionary or packet.get("run") != run or not packet.get("seq") is float or packet.seq < minimum: return true
	var sample = packet.get("snapshot")
	if not sample is Dictionary or not sample.get("story") is Dictionary or sample.story.get("text") != title: return true
	if not sample.get("voice") is Dictionary or not sample.voice.get("line") is Dictionary or sample.voice.line.get("id") != audio: return true
	if packet.seq >= announced: announced = -1
	return decoder.accept(sample)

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
		if not rejoining and run != "" and run != packet.run: return outage()
		run = packet.run
		seq = int(packet.seq)
		quiet = true
		idle_music.quiet_relay(now)
		rejoining = false
		fresh_until = now + 15000
		live = true
		if not headline.call("Waiting for updates"): return false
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
		rejoining = false
		run = packet.run
		seq = int(packet.seq)
		return true
	if packet.run != run: return outage()
	if packet.seq == seq: return true
	quiet = false
	seq = int(packet.seq)
	fresh_until = now + 15000
	live = true
	idle_music.relay(sample, now)
	var story = sample.get("story")
	if not headline.call(story.get("text") if story is Dictionary else ""): return false
	return true
