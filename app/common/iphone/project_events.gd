# Send only display fields from the existing filtered reader. Never forward session dictionaries.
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

# Only the branch label and counts. No file or checkout paths.
static func changes(now: Dictionary) -> Dictionary:
	if now.is_empty(): return {}
	var result := {"uncommitted":counts(now.get("uncommitted"), ["files","added","deleted"]), "untracked":counts(now, ["untracked"]).untracked}
	if now.get("branch") is String and now.get("worktrees") is int and now.worktrees > 0:
		result.branch = now.branch.left(20)
		result.worktrees = now.worktrees
	return result

# Plane displays only the topic names, on a plane in the color of the agent. Keep evidence and topic details on the Mac.
static func story(title: String, streams: Array, app := "") -> Dictionary:
	var points := []
	for stream in streams.slice(0,4):
		points.append({"name":stream.name})
	var out := {"text":title,"points":points}
	if app in ["codex","claude"]: out.app = app
	return out

func project(event: String, data: Dictionary, mirror := false, words := false, labels := false) -> Dictionary:
	if event == "git.changed":
		var git := counts(data, ["commits"])
		if git.commits == 0: return {}
		git.committed = counts(data.get("committed"), ["files","added","deleted"])
		git.uncommitted = {"files":0,"added":0,"deleted":0}
		git.untracked = 0
		return git
	var app = data.get("app")
	if app not in ["codex","claude"]: return {}
	if not data.get("turn") is String: return {}
	var preview := mirror and words and event == "user.words" and data.get("text") is String
	if not preview and not (mirror and event in ["user.followup","question.asked","question.cleared"]) and event not in ["turn.started","turn.finished","tool.started","tool.finished","model.replied"]: return {}
	var id: String = data.turn
	if event == "question.cleared" and not turns.has(id): return {}
	if not turns.has(id):
		serial += 1
		turns[id] = {"handle":str(serial),"tools":{}}
		# A reconnect can bring a question back after the original turn ended.
		if event == "question.asked": turns[id].finished = true
	var turn: Dictionary = turns[id]
	if not event.begins_with("question."): turn.erase("finished")
	var out := {"app":app,"turn":turn.handle}
	if event.begins_with("question."):
		turn.asking = event == "question.asked"
		if turn.asking and data.get("blocks") == true: out.blocks = true
		if not turn.asking and turn.get("finished",false): turns.erase(id)
		return out
	if preview: out.text = data.text.left(160)
	if event.begins_with("tool."):
		if not data.get("tool") is String: return {}
		if mirror and labels and data.get("label") is String: out.label = data.label.left(60)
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
		if out.outcome == "stopped" and data.get("reason") == "limit": out.reason = "limit" # Older phones ignore it.
		if turn.get("asking",false): turn.finished = true
		else: turns.erase(id)
	if event in ["model.replied","turn.finished"] or data.get("total") is Dictionary:
		var total: Dictionary = data.total if data.get("total") is Dictionary else {}
		out.total = counts(total, ["elapsedMs"])
		out.total.tools = counts(total.get("tools"), ["finished"])
		if total.get("tokens") is Dictionary: out.total.tokens = tokens(total.tokens)
		# Without a known price the phone says so. Never send a zero in its place.
		var cost = total.get("costUsd")
		if (cost is int or cost is float) and cost >= 0 and cost <= 1e6: out.total.costUsd = float(cost)
	return out
