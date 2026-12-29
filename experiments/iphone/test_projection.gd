# Run against the same projector that feeds the socket. Include secrets inside otherwise valid objects.
extends SceneTree

func _init() -> void:
	var filter := preload("res://common/iphone/project_events.gd").new()
	var d := {"app":"codex","turn":"private","tool":"private","kind":"private","ok":true,
		"text":"private","label":"private","tokens":{"input":321,"output":"private"},
		"total":{"tools":{"finished":2},"elapsedMs":"private","tokens":{"cacheRead":4,"thinking":"private"}}}
	for event in ["turn.started","tool.started","tool.finished","model.replied","turn.finished"]:
		var result := filter.project(event,d)
		assert(result.turn == "1" and not JSON.stringify(result).contains("private"))
		if event == "tool.finished": assert(result.ok and result.kind == "tool" and result.tool == "2")
		if event == "model.replied": assert(result.tokens.input == 321 and result.total.tokens.cacheRead == 4)
	assert(filter.turns.is_empty())
	for cost in [0.0, 1.25]:
		d.total.costUsd = cost
		assert(filter.project("model.replied",d).total.costUsd == cost)
	for cost in [null, "private", -1.0, NAN, INF]:
		d.total.costUsd = cost
		assert(not filter.project("model.replied",d).total.has("costUsd"))
	d.total.erase("costUsd")
	filter = preload("res://common/iphone/project_events.gd").new()
	for hidden in ["user.words","progress","answer"]:
		assert(filter.project(hidden,d).is_empty())
	d.kind = "command"
	assert(not filter.project("tool.finished",d).has("label"))
	assert(filter.project("plan.changed",d).is_empty())
	for app in ["codex","claude"]:
		d.app = app
		assert(filter.project("turn.started",d).app == app)
		assert(filter.project("progress",d).is_empty())
		assert(filter.project("progress",d,true).is_empty()) # Only the reader’s display signal sends headlines.
		assert(filter.project("user.words",d,true,false,true).is_empty())
		assert(filter.project("user.words",d,true,true,false).text == "private")
		assert(filter.project("answer",d,true,true,true).is_empty())
		assert(not filter.project("tool.finished",d,true,true,false).has("label"))
		assert(filter.project("tool.finished",d,true,false,true).label == "private")
	d.app = "other"
	assert(filter.project("turn.started",d).is_empty())
	assert(filter.project("tool.finished",{}).is_empty())
	var git := filter.project("git.changed",{"commits":1,"committed":{"files":2,"path":"private","added":"private"}})
	assert(git.committed.files == 2 and not JSON.stringify(git).contains("private"))
	var topics := []
	for name in ["One","Two","Three","Four","private"]:
		topics.append({"name":name,"changed":"private","open":"private","quote":"private"})
	var snapshot := filter.story("Title",topics)
	assert(snapshot.points.size() == 4 and snapshot.points[3] == {"name":"Four"})
	assert(not JSON.stringify(snapshot).contains("private"))
	assert(not snapshot.has("app") and not filter.story("Title",[],"private").has("app") and filter.story("Title",[],"claude").app == "claude")
	print("Projection passed")
	quit()
