# One already authenticated relay while the scene sleeps. No redirect handling,
# discovery, cookies or saved credentials. One nonblocking HTTP operation per poll.
extends RefCounted
const Voice := preload("res://common/iphone/relay_voice.gd")
var client := HTTPClient.new()
var origin: String
var authorization: String
var decoder: Voice
var headline: Callable
var enabled: bool
var run: String
var seq: int
var fresh_until: int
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
	decoder = Voice.new(output)
	headline = show
	fresh_until = Time.get_ticks_msec() + 15000

func step(now: int) -> bool:
	if now >= fresh_until: return false
	if now < next: return true
	if deadline == 0:
		deadline = now + 4000
		if client.get_status() == HTTPClient.STATUS_DISCONNECTED:
			# The foreground accepts only bare HTTPS origins, including optional ports.
			var host := origin.trim_prefix("https://")
			var port := int(host.get_slice(":",1)) if host.contains(":") else 443
			if client.connect_to_host(host.get_slice(":",0), port, TLSOptions.client()) != OK: return false
	if now >= deadline or client.poll() != OK: return false
	match client.get_status():
		HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING: return true
		HTTPClient.STATUS_CONNECTED:
			if not requested:
				var headers := PackedStringArray([authorization, "Accept-Encoding: identity"])
				if enabled: headers.append("X-PeekPal-Voice: " + decoder.cursor())
				requested = true
				return client.request(HTTPClient.METHOD_GET, "/api/flight?events=5" if enabled else "/api/flight?events=4", headers) == OK
		HTTPClient.STATUS_BODY:
			if client.get_response_code() != 200 or client.get_response_body_length() > Voice.LIMIT: return false
			body.append_array(client.read_response_body_chunk())
			if body.size() > Voice.LIMIT: return false
			if client.get_status() == HTTPClient.STATUS_BODY: return true
		_: return false
	if client.get_response_code() != 200: return false
	var packet = JSON.parse_string(body.get_string_from_utf8())
	body.clear()
	requested = false
	deadline = 0
	next = now + (Voice.POLL_MS if enabled else 2000)
	if not packet is Dictionary or packet.get("run") != run or not packet.get("seq") is float: return false
	if packet.seq < seq or packet.seq != floor(packet.seq) or packet.seq > 1e12: return false
	var sample = packet.get("snapshot")
	if not sample is Dictionary or sample.get("ready") != true or not sample.get("flight") is Dictionary: return false
	if packet.seq == seq and not decoder.initial: return true
	if packet.seq > seq:
		seq = int(packet.seq)
		fresh_until = now + 15000
		# A fresh story can arrive even when no speech was requested.
		var story = sample.get("story")
		if not headline.call(story.get("text") if story is Dictionary else ""): return false
	return not enabled or decoder.accept(sample)
