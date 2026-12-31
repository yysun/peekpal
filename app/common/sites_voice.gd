# Mirror only the live, displayed line. Keep a few overlapping chunks for
# missed polls, and pace speech that was synthesized faster than real time.
extends RefCounted
const MAX_BYTES := preload("res://common/iphone/link.gd").MAX_VOICE
const WINDOW := 5
var host: Node
var until := 0
var offer := ""
var offered_session := 0
var expires := 0
var offered_id := 0
var checked_until := 0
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
	speech.elsewhere = func(text): return phone.call(text) or (listening() and host.iphone.share.snapshot.get("text","") == text)
	speech.live_requested.connect(requested)
	speech.line_started.connect(begin)
	speech.line_sound.connect(append)
	speech.line_ended.connect(finish)
	speech.line_stopped.connect(cancel)

func holding(text: String) -> bool:
	if offer == text and Time.get_ticks_msec() < expires: return true
	if title != text or line.is_empty() or not listening(): return false
	return not pending.is_empty() or Time.get_ticks_msec() < next

func listening() -> bool:
	return Time.get_ticks_msec() < until and host.client.up and host.iphone != null and host.iphone.share.state == "watching"

# The first eligible headline after silence doubles as a demand check.
# Never synthesize just for Relay until its own POST confirms a listener.
func requested(text: String, session: int) -> void:
	if (listening() and until - Time.get_ticks_msec() > 1500) or host.speech.engine() not in ["kokoro","qwen"]: return
	if host.iphone == null or host.iphone.share.snapshot.get("text","") != text: return
	offer = text
	offered_session = session
	offered_id += 1
	expires = Time.get_ticks_msec() + 4500

# A cold voice engine can take longer than the remaining listener grant.
# Recheck only while preparing this live line, once per expiring grant.
func needs_check(now: int, story: Dictionary) -> bool:
	if not listening() or until - now > 2000 or until <= checked_until: return false
	var speech = host.speech
	if not speech.live or speech.last == "" or speech.last != story.get("text",""): return false
	if speech.engine() not in ["kokoro","qwen"] or (not line.is_empty() and not line.chunks.is_empty()): return false
	var engine = speech.served()
	if not engine.saying or engine.complete or engine.spent >= 12.0: return false
	checked_until = now + 2500
	return true

func pending_id(story: Dictionary) -> int:
	if offer == "" or story.get("text","") != offer or Time.get_ticks_msec() >= expires: return 0
	return offered_id

func confirm(id: int) -> void:
	if id == 0 or offered_id != id or offer == "": return
	if not listening() or host.replay.playing or pending_id(host.iphone.share.snapshot) != id:
		cancel()
		return
	var text := offer
	var session := offered_session
	offer = ""
	offered_session = 0
	if host.speech.last == "" and not host.speech.listening(): host.speech.speak(text, true, session)

func cancel() -> void:
	offer = ""
	offered_session = 0
	clear_line()

func clear_line() -> void:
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
	clear_line()
	if rate != 24000 or not host.speech.live: return
	if not listening() and (offer == "" or host.speech.last != offer): return
	title = host.iphone.share.snapshot.get("text","")
	if title == "" or title != host.speech.last: return
	serial += 1
	line = {"id":serial,"first":0,"chunks":[],"end":false}
	next = Time.get_ticks_msec()

func append(bytes: PackedByteArray) -> void:
	if line.is_empty() or complete: return
	total += bytes.size()
	if total > MAX_BYTES or bytes.size() % 2 != 0 or (not listening() and (title != offer or Time.get_ticks_msec() >= expires)):
		cancel()
		return
	pending.append_array(bytes)

func finish() -> void:
	complete = true

func state() -> String:
	if host.speech.engine() == "": return "off"
	if host.speech.engine() not in ["kokoro","qwen"]: return "system"
	return "listening" if listening() else "ready"

func sample(story: Dictionary, now := Time.get_ticks_msec()) -> Dictionary:
	var out := {"state":state()}
	if offer != "":
		if pending_id(story) == 0: cancel()
		else: return {"state":"ready"}
	if line.is_empty(): return out
	if out.state != "listening" or story.get("text","") != title or not host.speech.live or (retire > 0 and now >= retire):
		cancel()
		return out
	# Mono signed little-endian PCM, 24 kHz as in both local voice servers.
	# Qwen on Windows produces uneven bursts. Wait for the desktop's adaptive
	# buffer (also used when muted), or send the whole short line once complete.
	var windows := OS.get_name() == "Windows"
	if windows and line.chunks.is_empty():
		if not complete and not host.speech.served().started: return out
		next = now
	# Stay three half-second chunks ahead on Windows, with two more slots
	# for overlap. A late poll can still recover the beginning of the line.
	var lead := 1000 if windows else 0
	if now + lead >= next and not line.end:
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
			if windows:
				if sent == 3 or next > now + lead: break
			elif sent == 2 or next > now + 500: break
	if complete and pending.is_empty() and not line.end:
		line.end = true
		retire = maxi(next,now) + 2500
	if not line.chunks.is_empty(): out.line = line
	return out
