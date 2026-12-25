# Rebuild each event from trusted categories and numbers. Never forward session dictionaries.
extends RefCounted
var turns := {}
var serial := 0

static func counts(source, names: Array) -> Dictionary:
	var result := {}
	for name in names:
		var value = source.get(name) if source is Dictionary else null
		result[name] = int(value) if (value is int or value is float) and value >= 0 and value <= 1e15 else 0
	return result

static func tokens(source) -> Dictionary:
	return counts(source, ["input","output","cacheRead","cacheWrite","thinking"])

func project(event: String, data: Dictionary) -> Dictionary:
	if event == "git.changed":
		var git := counts(data, ["commits"])
		if git.commits == 0: return {}
		git.committed = counts(data.get("committed"), ["files","added","deleted"])
		git.uncommitted = {"files":0,"added":0,"deleted":0}
		git.untracked = 0
		return git
	if event not in ["turn.started","turn.finished","tool.started","tool.finished","model.replied"]: return {}
	if data.get("app") != "codex" or not data.get("turn") is String: return {}
	var id: String = data.turn
	if not turns.has(id):
		serial += 1
		turns[id] = {"handle":str(serial),"tools":{}}
	var turn: Dictionary = turns[id]
	var out := {"app":"codex","turn":turn.handle}
	if event.begins_with("tool."):
		if not data.get("tool") is String: return {}
		var kind = data.get("kind")
		out.kind = kind if kind in ["command","read","edit","search","web","agent"] else "tool"
		if not turn.tools.has(data.tool):
			serial += 1
			turn.tools[data.tool] = str(serial)
		out.tool = turn.tools[data.tool]
		if event == "tool.finished":
			out.ok = data.get("ok") == true
			turn.tools.erase(data.tool)
	if event == "model.replied":
		out.tokens = tokens(data.get("tokens"))
		turn.tools.clear()
	if event == "turn.finished":
		var outcome = data.get("outcome")
		out.outcome = outcome if outcome in ["completed","interrupted"] else "stopped"
		turns.erase(id)
	if event in ["model.replied","turn.finished"] or data.get("total") is Dictionary:
		var total: Dictionary = data.total if data.get("total") is Dictionary else {}
		out.total = counts(total, ["elapsedMs"])
		out.total.tools = counts(total.get("tools"), ["finished"])
		if total.get("tokens") is Dictionary: out.total.tokens = tokens(total.tokens)
	return out
