# One authorized origin while the scene sleeps. No redirect handling,
# discovery, cookies or saved credentials. One nonblocking HTTP operation per poll.
extends RefCounted
const Voice := preload("res://common/iphone/relay_voice.gd")
const Address := preload("res://common/relay_address.gd")
var adaptive := false
var waiting := false
var quiet := false
var client := HTTPClient.new()
var origin: String
var authorization: String
var decoder: Voice
var headline: Callable
var enabled: bool
var run: String
var seq: int
var fresh_until: int
var retry := false
var live := false
var idle_music := preload("res://common/iphone/idle_music.gd").new()
var rejoining := false
var next := 0
var deadline := 0
var requested := false
var body := PackedByteArray()

func _init(url: String, header: String, current_run: String, current_seq: int, voice: bool, output: Callable, show: Callable) -> void:
	origin = url
	authorization = header
	run = current_run
	seq = current_seq
	enabled = voice
	adaptive = voice and Address.sites(url)
	decoder = Voice.new(output)
	headline = show
	fresh_until = Time.get_ticks_msec() + 15000

func outage() -> bool:
	retry = true
	return false

# Sleep between reads and while the Site watches for speech. Cap the sleep
# so foreground handoff, Stop, gain ramps and calls stay responsive.
func sleep_ms(now: int) -> int:
	if now < next: return mini(80, next - now)
	if waiting and client.get_status() == HTTPClient.STATUS_REQUESTING: return 80
	return 20

func step(now: int) -> bool:
	if now >= fresh_until: return outage()
	if now < next: return true
	if deadline == 0:
		deadline = now + 4000
		if client.get_status() == HTTPClient.STATUS_DISCONNECTED:
			# The foreground accepts only bare HTTPS origins, including optional ports.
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
				if enabled: headers.append("X-PeekPal-Voice: " + decoder.cursor())
				# Older Sites ignore this hint and keep the ordinary fast cadence.
				waiting = adaptive and not rejoining and not decoder.initial and not decoder.playing and run.is_valid_hex_number()
				if waiting:
					headers.append("X-PeekPal-Wait: %s:%d%s" % [run, seq, ":quiet" if quiet else ""])
					deadline += 5000
				requested = true
				return client.request(HTTPClient.METHOD_GET, "/api/flight?events=5" if enabled else "/api/flight?events=4", headers) == OK or outage()
		HTTPClient.STATUS_BODY:
			if client.get_response_code() != 200: return failure(client.get_response_code())
			if client.get_response_body_length() > Voice.LIMIT: return false
			body.append_array(client.read_response_body_chunk())
			if body.size() > Voice.LIMIT: return false
			if client.get_status() == HTTPClient.STATUS_BODY: return true
		_: return outage()
	if client.get_response_code() != 200: return failure(client.get_response_code())
	var text := body.get_string_from_utf8()
	if text.strip_edges() == "null": return outage()
	var packet = JSON.parse_string(text)
	body.clear()
	requested = false
	waiting = false
	deadline = 0
	next = now + (Voice.POLL_MS if enabled else 2000)
	return accept(packet, now)

func failure(code: int) -> bool:
	# Access denied, redirects and all unrecognized replies are terminal.
	retry = code in [408, 429] or (code >= 500 and code < 600)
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
		return not enabled or decoder.accept({"voice":{"state":"ready"}})
	if not sample is Dictionary or not sample.get("ready") is bool: return false
	if not sample.ready:
		# An idle publisher wakes on the next heartbeat after our first read.
		if rejoining:
			next = now + 1000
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
		return not enabled or decoder.accept(sample)
	if packet.run != run: return outage()
	if packet.seq == seq: return not enabled or not decoder.initial or decoder.accept(sample)
	quiet = false
	seq = int(packet.seq)
	fresh_until = now + 15000
	live = true
	idle_music.relay(sample, now)
	var story = sample.get("story")
	if not headline.call(story.get("text") if story is Dictionary else ""): return false
	return not enabled or decoder.accept(sample)
