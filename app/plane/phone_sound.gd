# Audio is local from launch, before pairing and while offline.
extends "res://common/settings.gd"
const LEVELS := {"music":40, "effects":40, "voice":40}
var own := {}
var other_audio := false
var music_scale := 1.0

func keep(part: String, value) -> void:
	if LEVELS.has(part) and valid_value(part, value): own[part] = roundi(value)

func level(part: String) -> float:
	return own.get(part, LEVELS[part])

func gain(part: String) -> float:
	if other_audio and part != "voice": return 0.0
	return level(part) / 100.0 * (music_scale if part == "music" else 1.0)
