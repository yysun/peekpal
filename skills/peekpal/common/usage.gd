# Codex reports cumulative session counters and a copy of the last reply.
# Keep the deduplication cursor across turns, but price each reply separately.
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
	for key in reply: tokens[key] = tokens.get(key,0) + reply[key]
	# Match src/pricing.js for GPT models. Never show a partial estimate.
	var name := model
	if name.left(-8).ends_with("-") and name.right(8).is_valid_int(): name = name.left(-9)
	if not name.begins_with("gpt-") or not rates.has(name):
		priced = false
	else:
		var rate: Array = rates[name]
		var long_prompt := prompt > 272000
		var input_cost: float = (reply.input + writes * 1.25) * rate[0] + cached * rate[1]
		cost += (input_cost * (2 if long_prompt else 1) + reply.output * rate[2] * (1.5 if long_prompt else 1.0)) / 1e6
	return reply
