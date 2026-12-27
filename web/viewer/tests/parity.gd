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
	sites.project = host.client.project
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
		deliver("tool.finished",a.merged({"kind":"command","ok":true}),"loop")
		deliver("tool.finished",a.merged({"kind":"command","ok":true}),"")
		deliver("model.replied",a.merged({"tokens":{"thinking":7}}),"")
		deliver("turn.finished",a.merged({"outcome":"completed"}),"")
		deliver("turn.finished",b.merged({"outcome":"stopped"}),"spin")
	assert(sites.recent.size()==32)
	print("FLIGHT ",JSON.stringify(sites.snapshot()))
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
