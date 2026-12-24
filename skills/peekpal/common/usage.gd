# Codex reports cumulative session counters and a copy of the last reply.
# Keep the deduplication cursor across turns, but price each reply separately.
# Claude reports each reply on its own. The caller counts it once.
extends RefCounted
var rates: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://common/rates.json"))
var model := ""
var counted := -1
var tokens := {}
var cost := 0.0
var priced := true

func reset_turn() -> void:
	tokens = {}
	cost = 0.0
	priced = true

func snapshot() -> Dictionary:
	if tokens.is_empty(): return {}
	return {"tokens":tokens.duplicate(), "costUsd":cost if priced else null}

func read(info, active: bool) -> Dictionary:
	if not info is Dictionary or not info.get("total_token_usage") is Dictionary: return {}
	var count = info.total_token_usage.get("total_tokens")
	var last = info.get("last_token_usage")
	if not (count is float or count is int) or count < 0 or count == counted or not last is Dictionary: return {}
	for field in ["input_tokens","cached_input_tokens","cache_write_input_tokens","output_tokens","reasoning_output_tokens"]:
		var n = last.get(field, 0)
		if not (n is float or n is int) or n < 0: return {}
	if not last.has("input_tokens") or not last.has("output_tokens"): return {}
	counted = int(count)
	if not active: return {}
	var cached := int(last.get("cached_input_tokens",0))
	var writes := int(last.get("cache_write_input_tokens",0))
	var prompt := int(last.input_tokens)
	var reply := {"input":maxi(0,prompt-cached-writes), "cacheRead":cached, "cacheWrite":writes,
		"output":int(last.output_tokens), "thinking":int(last.get("reasoning_output_tokens",0))}
	add(reply)
	return reply

func whole(value) -> int:
	return int(value) if (value is float or value is int) and value >= 0 else 0

func claude(info: Dictionary) -> Dictionary:
	var details = info.get("output_tokens_details")
	var writes := whole(info.get("cache_creation_input_tokens"))
	# Older versions do not record thinking tokens. Unknown is not zero.
	var reply := {"input":whole(info.get("input_tokens")), "cacheRead":whole(info.get("cache_read_input_tokens")), "cacheWrite":writes,
		"output":whole(info.get("output_tokens")), "thinking":whole(details.get("thinking_tokens")) if details is Dictionary else null}
	var creation = info.get("cache_creation")
	var long_writes := mini(writes, whole(creation.get("ephemeral_1h_input_tokens"))) if creation is Dictionary else 0
	add(reply, long_writes, (2.0 if info.get("speed") == "fast" else 1.0) * (1.1 if info.get("inference_geo") == "us" else 1.0))
	return reply

func add(reply: Dictionary, long_writes := 0, factor := 1.0) -> void:
	for key in reply:
		var before = tokens.get(key, 0)
		tokens[key] = null if before == null or reply[key] == null else before + reply[key]
	# Match server/src/pricing.js. Never show a partial estimate.
	var name := model
	if name.left(-8).ends_with("-") and name.right(8).is_valid_int(): name = name.left(-9)
	if not rates.has(name):
		priced = false
		return
	var rate: Array = rates[name]
	var prompt: int = reply.input + reply.cacheRead + reply.cacheWrite
	if name == "claude-haiku-5-5" and prompt > 100000: rate = [0.5, 0.05, 2.5]
	elif name.begins_with("gpt-") and prompt > 272000: rate = [rate[0] * 2, rate[1] * 2, rate[2] * 1.5]
	var written: float = (reply.cacheWrite - long_writes) * 1.25 + long_writes * 2
	cost += ((reply.input + written) * rate[0] + reply.cacheRead * rate[1] + reply.output * rate[2]) * factor / 1e6
