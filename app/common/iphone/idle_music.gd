# One clock follows the phone between foreground and locked playback.
# Only the current owner advances it. The user's chosen levels stay separate.
extends "res://plane/music_fade.gd"
const QUIET_MS := 900000 # Same live-turn lifetime as the Mac mirror.
var turns := {}
var known := false
var expires_at := 0

# Listening again restarts the fade without changing live turns.
func skipped(now: int) -> void:
	if idle_since == -1: return
	work(now)
	rest(now)

func factor(now: int) -> float:
	# An abandoned turn may never send a finish.
	if expires_at and now >= expires_at: clear_turns(expires_at)
	return super.factor(now)

# A new connection assigns new handles. Preserve the fade until the Mac
# sends its live turns, followed by the reply to our first ping.
func begin_mirror() -> void:
	known = true
	turns.clear()
	expires_at = 0

func confirm_mirror(now: int) -> void:
	if turns.is_empty(): rest(now)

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

func quiet_relay(now: int) -> void:
	# A viewer opening on a quiet feed has no work yet. Preserve known live turns.
	if not known: rest(now)

func relay(sample: Dictionary, now: int) -> void:
	# The visible crew is capped and may include a question from a finished turn.
	begin_mirror()
	for app in ["codex", "claude"]:
		var counts = sample.get(app)
		if counts is Dictionary and typeof(counts.get("active")) in [TYPE_FLOAT, TYPE_INT] and counts.active > 0:
			work(now)
			return
	confirm_mirror(now)
