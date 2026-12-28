# Audio and the autopilot switch are local from launch, before pairing and while offline.
extends "res://common/settings.gd"
const LEVELS := {"music":40, "effects":40, "voice":40}
var own := {}

func keep(part: String, value) -> void:
	if LEVELS.has(part) and valid_value(part, value): own[part] = roundi(value)

var autopilot: bool:
	get: return own.get("autopilot", true)
	set(value): own.autopilot = value

func level(part: String) -> float:
	return own.get(part, LEVELS[part])

func gain(part: String) -> float:
	return level(part) / 100.0
