# One clock follows the phone between foreground and locked playback.
# Only the current owner advances it. The user's chosen levels stay separate.
extends RefCounted
const FADE_MS := 5000.0
const QUIET_MS := 900000 # Same live-turn lifetime as the Mac mirror.
var turns := {}
var expires_at := 0
var idle_since := -1
var rising_since := 0
var rising_from := 1.0

func factor(now: int) -> float:
	# An abandoned turn may never send a finish.
	if expires_at and now >= expires_at: clear_turns(expires_at)
	if idle_since != -1:
		var elapsed := now - idle_since
		if elapsed >= 300000: return lerpf(0.5, 0.05, minf(1.0, (elapsed - 300000) / FADE_MS))
		if elapsed >= 120000: return lerpf(1.0, 0.5, minf(1.0, (elapsed - 120000) / FADE_MS))
	return lerpf(rising_from, 1.0, clampf((now - rising_since) / FADE_MS, 0.0, 1.0))

func work(now: int) -> void:
	if idle_since == -1: return
	rising_from = factor(now)
	rising_since = now
	idle_since = -1

# A new connection assigns new handles. Preserve the fade until the Mac
# sends its live turns, followed by the reply to our first ping.
func begin_mirror() -> void:
	turns.clear()
	expires_at = 0

func confirm_mirror(now: int) -> void:
	if turns.is_empty() and idle_since == -1: idle_since = now

func clear_turns(now: int) -> void:
	begin_mirror()
	confirm_mirror(now)

func direct(event: String, data: Dictionary, now: int) -> void:
	if not data.get("turn") is String: return
	match event:
		"turn.finished":
			if not turns.erase(data.turn): return
			expires_at = 0 if turns.is_empty() else int(turns.values().max())
			if now >= expires_at: clear_turns(now)
		"turn.started", "user.followup", "tool.started", "tool.finished", "model.replied":
			work(now)
			expires_at = now + QUIET_MS
			turns[data.turn] = expires_at

func relay(sample: Dictionary, now: int) -> void:
	# The visible crew is capped and may include a question from a finished turn.
	begin_mirror()
	for app in ["codex", "claude"]:
		var counts = sample.get(app)
		if counts is Dictionary and typeof(counts.get("active")) in [TYPE_FLOAT, TYPE_INT] and counts.active > 0:
			work(now)
			return
	confirm_mirror(now)
