# The levels that play on the phone: those of the Mac, until the user sets one here.
extends "res://common/settings.gd"
const PARTS := ["music", "effects", "voice"]
var own := {} # Only the parts set on this phone.

func keep(part: String, value) -> void:
	if part in PARTS and valid_value(part, value): own[part] = roundi(value)

# The Mac can still silence this phone. It sends a muted voice as 0.
func off(part: String) -> bool:
	if part == "voice": return read("voice") == 0
	return read("muted") or read("main") == 0

# In percent, also while the Mac has it off.
func level(part: String) -> float:
	if own.has(part): return own[part]
	return read("voice") if part == "voice" else read("main") * read(part) / 100.0

func gain(part: String) -> float:
	return 0.0 if off(part) else level(part) / 100.0
