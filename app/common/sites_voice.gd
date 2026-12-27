# Mirror only the live, displayed line. Keep a few overlapping chunks for
# missed polls, and pace speech that was synthesized faster than real time.
extends RefCounted
const MAX_BYTES := preload("res://common/iphone/link.gd").MAX_VOICE
const WINDOW := 5
var host: Node
var until := 0
var serial := 0
var title := ""
var pending := PackedByteArray()
var total := 0
var line := {}
var complete := false
var next := 0
var retire := 0

func bind(window: Node) -> void:
	host = window
	var speech = host.speech
	var phone: Callable = speech.elsewhere
	speech.elsewhere = func(): return phone.call() or listening()
	speech.line_started.connect(begin)
	speech.line_sound.connect(append)
	speech.line_ended.connect(finish)
	speech.line_stopped.connect(cancel)

func listening() -> bool:
	return Time.get_ticks_msec() < until and host.client.up and host.iphone != null and host.iphone.share.state == "watching" and not host.settings.read("phone_voice_muted") and host.settings.read("voice") > 0

func cancel() -> void:
	title = ""
	pending.clear()
	line = {}
	complete = false
	retire = 0
	total = 0

func reset() -> void:
	until = 0
	cancel()

func begin(rate: int) -> void:
	cancel()
	if not listening() or rate != 24000 or not host.speech.live: return
	title = host.iphone.share.snapshot.get("text","")
	if title == "" or title != host.speech.last: return
	serial += 1
	line = {"id":serial,"first":0,"chunks":[],"end":false}
	next = Time.get_ticks_msec()

func append(bytes: PackedByteArray) -> void:
	if line.is_empty() or complete: return
	total += bytes.size()
	if total > MAX_BYTES or bytes.size() % 2 != 0 or not listening():
		cancel()
		return
	pending.append_array(bytes)

func finish() -> void:
	complete = true

func state() -> String:
	if not host.speech.enabled: return "off"
	if host.speech.engine() not in ["kokoro","qwen"]: return "system"
	if host.settings.read("phone_voice_muted") or host.settings.read("voice") == 0: return "muted"
	return "listening" if listening() else "ready"

func sample(story: Dictionary) -> Dictionary:
	var out := {"state":state(),"volume":host.settings.read("voice")}
	if line.is_empty(): return out
	var now := Time.get_ticks_msec()
	if out.state != "listening" or story.get("text","") != title or not host.speech.live or (retire > 0 and now >= retire):
		cancel()
		return out
	# Mono signed little-endian PCM, 24 kHz as in both local voice servers.
	# A half-second chunk is 24,000 bytes. Prime with up to one second.
	if now >= next and not line.end:
		var sent := 0
		while pending.size() >= 24000 or (complete and not pending.is_empty()):
			var n := mini(pending.size(),24000)
			line.chunks.append(Marshalls.raw_to_base64(pending.slice(0,n)))
			pending = pending.slice(n)
			if line.chunks.size() > WINDOW:
				line.chunks.pop_front()
				line.first += 1
			next = maxi(next,now - 500) + n / 48
			sent += 1
			if sent == 2 or next > now + 500: break
	if complete and pending.is_empty() and not line.end:
		line.end = true
		retire = maxi(next,now) + 2500
	if not line.chunks.is_empty(): out.line = line
	return out
