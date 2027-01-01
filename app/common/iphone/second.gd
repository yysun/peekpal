# An additional paired Wi-Fi mirror. Only stories and speech cross into the
# primary view. Keep its activity handles, preferences and grants separate.
extends RefCounted
const Link := preload("res://common/iphone/link.gd")
var id := ""
var label := ""
var ip := ""
var pem := ""
var token := ""
var socket: WebSocketPeer
var state := ""
var sent := false
var voice := false
var controls := false
var confirmed := false
var deadline := 0
var ping := 0
var retry := 0

func connect_saved(now: int) -> void:
	socket = Link.pinned(ip, pem, Link.LOCAL_PATH)
	deadline = now + 6000
	retry = now + 3000

func close() -> void:
	if socket: socket.close()
	socket = null
	state = ""
	sent = false
	controls = false
	confirmed = false
	voice = false

func step(now: int, audible: bool, story: Callable, speech: Callable) -> bool:
	if now > deadline: return false
	socket.poll()
	if socket.get_ready_state() >= WebSocketPeer.STATE_CLOSING: return false
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN: return true
	if not sent:
		if socket.send_text(token) != OK: return false
		sent = true
	if state != "" and now >= ping:
		if socket.send_text("ping") != OK: return false
		ping = now + 2000
	while socket.get_available_packet_count():
		var bytes := socket.get_packet()
		deadline = now + 8000
		if not socket.was_string_packet():
			if state != "watching" or not speech.call("pcm", bytes): return false
			continue
		var packet := bytes.get_string_from_utf8()
		if state == "":
			controls = packet.begins_with("ready ")
			packet = packet.trim_prefix("ready ")
			if packet not in ["watching","waiting","unavailable","mixed"]: return false
			if socket.send_text("mirror1") != OK: return false
			if socket.send_text("ping") != OK: return false
			ping = now + 2000
		if packet in ["watching","waiting","unavailable","mixed","reset"]:
			if packet != "reset": state = packet
			if packet != "watching":
				if not speech.call("voice.stop", PackedByteArray()) or not story.call({}): return false
		elif packet == "pong":
			confirmed = true
		elif packet.begins_with("voice."):
			if packet != "voice.stop" and (state != "watching" or not audible): continue
			if not speech.call(packet, PackedByteArray()): return false
		elif packet.begins_with("["):
			var item = JSON.parse_string(packet)
			if state != "watching" or not item is Array or item.size() != 3: return false
			if not item[0] is String or not item[0].is_valid_int() or not item[2] is Dictionary: return false
			if item[1] == "progress" and not story.call(item[2]): return false
			if socket.send_text(item[0]) != OK: return false
	if controls and voice != audible:
		voice = audible
		if socket.send_text("voice.on" if voice else "voice.off") != OK: return false
	return true
