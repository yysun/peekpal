# Run the same events through the iPhone Plane view and the Sites publisher.
extends SceneTree
var phone := preload("res://common/iphone/project_events.gd").new()
var sites := preload("res://common/sites.gd").new()
var host
func _initialize(): run.call_deferred()
func deliver(event, data, expected):
	var d := phone.project(event, data, true, false, false)
	var p = host.view.pilot(d.turn)
	if p != null:
		p.pending = ""
		p.gust.clear()
	host.view.act.receive(event,d)
	if p == null: p = host.view.pilot(d.turn)
	sites.receive(event,data)
	var actual = "spin" if p.spin>0 else "wind" if p.gust.active else p.pending
	var sent = sites.recent.back()
	assert(actual == expected and sent[4] == expected, str(event, actual, expected, sent))
	assert(sent[0] == int(d.turn) and sent[1] == d.app and sent[2] == event)
func run():
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	host.client.up = true
	sites.token = "fixture"
	sites.attach(host)
	for app in ["codex","claude"]:
		host.iphone.share.status("watching",1)
		host.present_headline("Landing in 北京", [{"name":"Map","quote":"private"},{"name":"Flight","changed":"private"},{"name":"测试"},{"name":"🌤"},{"name":"private"}],app,"private")
		var snapshot = sites.snapshot()
		assert(snapshot.story == host.iphone.share.snapshot)
		assert(snapshot.story == {"text":"Landing in 北京","points":[{"name":"Map"},{"name":"Flight"},{"name":"测试"},{"name":"🌤"}],"app":app})
		host.iphone.share.status("waiting",0)
		assert(not sites.snapshot().has("story"))
		host.iphone.share.status("watching",1)
		assert(sites.snapshot().story == snapshot.story)
		host.present_headline("")
		assert(not sites.snapshot().has("story"))
		var a = {"app":app,"turn":app+"-one","tool":"test"}
		var b = {"app":app,"turn":app+"-two","tool":"test"}
		deliver("turn.started",a,"waggle")
		deliver("turn.started",b,"waggle")
		deliver("question.asked",a,"")
		deliver("question.cleared",a,"")
		deliver("user.followup",a,"")
		deliver("tool.started",a.merged({"kind":"command"}),"")
		deliver("tool.finished",a.merged({"kind":"command","ok":true}),"barrel")
		deliver("tool.finished",a.merged({"kind":"read","ok":true}),"")
		deliver("tool.finished",a.merged({"kind":"edit","ok":true}),"waggle")
		deliver("tool.finished",a.merged({"kind":"command","ok":false}),"wind")
		deliver("tool.finished",a.merged({"kind":"command","ok":true}),"")
		deliver("tool.finished",b.merged({"kind":"command","ok":true}),"barrel")
		deliver("tool.finished",a.merged({"kind":"command","ok":true}),"") # The third one.
		deliver("tool.finished",a.merged({"kind":"command","ok":true}),"")
		deliver("model.replied",a.merged({"tokens":{"thinking":7}}),"")
		deliver("turn.finished",a.merged({"outcome":"completed","total":{"elapsedMs":61000}}),"loop")
		deliver("turn.finished",b.merged({"outcome":"stopped"}),"spin")
	assert(sites.recent.size()==32)
	print("FLIGHT ",JSON.stringify(sites.snapshot()))
	sites.completed(HTTPRequest.RESULT_SUCCESS,200,["X-PeekPal-Activity: 1"],"null".to_utf8_buffer())
	for app in ["codex","claude"]:
		var total = {"elapsedMs":62000,"tools":{"finished":2},"costUsd":0.12,
			"tokens":{"input":1000,"cacheRead":9000,"cacheWrite":500,"output":1500,"thinking":400}}
		var task = {"turn":"private-id","app":app,"total":total,"outcome":"completed"}
		host.view.act.receive("turn.started",task)
		sites.receive("turn.started",task)
		host.view.act._process(0.01)
		var line = sites.snapshot().activity
		assert(line.app == app and line.elapsed == 62)
		assert(line.doing == ("working" if app == "codex" else "thinking"))
		assert(line.usage == {"tokens":12000,"thinking":400,"costUsd":0.12})
		assert(line.turn == int(sites.filter.turns[task.turn].handle))
		host.view.act.receive("turn.finished",task)
		sites.receive("turn.finished",task)
		var end = sites.snapshot().activity
		assert(end.doing == "completed" and end.tools == 2 and end.usage == line.usage)
		# Older relays reject the new words, so each waits for the header.
		for status in [[], ["X-PeekPal-Status: 1"]]:
			sites.completed(HTTPRequest.RESULT_SUCCESS,200,["X-PeekPal-Activity: 1"] + status,"null".to_utf8_buffer())
			host.view.act.receive("turn.started",task)
			sites.receive("turn.started",task)
			host.view.act.receive("question.asked",task.merged({"blocks":true}))
			host.view.act._process(0.01)
			host.view.act._process(2.1)
			host.view.act._process(0.01)
			assert(sites.snapshot().activity.doing == ("using a tool" if status.is_empty() else "waiting for you"))
			host.view.act.receive("question.cleared",task)
			# So does the loop at the end of a turn.
			var long = {"app":app,"turn":app+"-long","outcome":"completed","total":total}
			host.view.act.receive("turn.started",long)
			sites.receive("turn.started",long)
			host.view.act.receive("turn.finished",long)
			sites.receive("turn.finished",long)
			assert(sites.snapshot().flight.recent.back()[4] == ("" if status.is_empty() else "loop"))
			var limit = task.merged({"outcome":"stopped","reason":"limit"},true)
			host.view.act.receive("turn.finished",limit)
			sites.receive("turn.finished",limit)
			assert(sites.recent.back()[3] == "stopped" and sites.recent.back()[4] == "spin")
			assert(sites.snapshot().activity.doing == ("stopped" if status.is_empty() else "limited"))
		host.view.act.clock += 91
		assert(not sites.snapshot().has("activity"))
	# Multiple tasks from one app need the same anonymous speaker on each side.
	for app in ["codex","claude"]:
		for id in ["first","second"]:
			var data = {"app":app,"turn":app+id}
			host.view.act.receive("turn.started",data)
			sites.receive("turn.started",data)
		host.present_headline("Second task",[],app,app+"second")
		assert(sites.snapshot().story.turn == int(sites.filter.turns[app+"second"].handle))
		assert(not host.iphone.share.snapshot.has("turn"))
		host.present_headline("")
	sites.free()
	host.queue_free()
	await process_frame
	quit()
