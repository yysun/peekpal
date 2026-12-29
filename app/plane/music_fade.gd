# Music gain relative to the listener's selected level. Both native players
# measure elapsed work and rest on the monotonic clock, independent of FPS.
extends RefCounted
const FADE_MS := 5000.0
var idle_since := -1
var rising_since := 0
var rising_from := 1.0

func factor(now: int) -> float:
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

func rest(now: int) -> void:
	if idle_since == -1: idle_since = now
