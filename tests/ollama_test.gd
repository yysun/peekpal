# Verify discovery, model readiness and isolated headline requests without a live model.
extends SceneTree
class Stub extends "res://common/story_server.gd":
	var calls := []
	var reply := {}
	var delayed := false
	var remote := false
	func fetch(route: String, data: Dictionary, http: HTTPRequest) -> Dictionary:
		if delayed and route == "chat/completions": add_child(http)
		else: http.queue_free()
		calls.append([route,data])
		match route:
			"tags": return {"models":[{"name":"gemma4:e4b"},{"name":"chat:cloud"},{"name":"alias"},{"name":"embed"}]}
			"show": return {"capabilities":["embedding" if data.model == "embed" else "completion"], "model_info":{"size":42}} if data.model != "alias" and not remote else {"capabilities":["completion"],"remote_host":"elsewhere","model_info":{"size":42}}
		if delayed: await get_tree().create_timer(0.35).timeout
		return reply

func _initialize() -> void:
	run.call_deferred()

func append(path: String, data: String) -> void:
	var f := FileAccess.open(path,FileAccess.READ_WRITE)
	f.seek_end()
	f.store_string(data)

# A point keeps its place. Only the ones Ollama names change, so Living Type rewrites nothing else.
func places(stub) -> bool:
	var bad := func(code: int) -> bool: print(stub.story.streams); quit(code); return false
	var tell := func(name: String, number, words := "Now it works.") -> Array:
		stub.story.merge({"meaningful":true,"headline":"News","workstreams":[{"quote":"","updates":number,"name":name,"changed":words,"open":""}]})
		return stub.story.streams.map(func(p): return p.name)
	stub.reset()
	for name in ["Login","Search","Export","Build"]: tell.call(name,0)
	if stub.story.news != {3:"new"}: return bad.call(71)
	var before: Array = stub.story.streams.duplicate(true)
	if tell.call("登录",1,"登录可以使用。") != ["登录","Search","Export","Build"]: return bad.call(65) # A translated name.
	if tell.call("search",2,"Search is faster.") != ["登录","Search","Export","Build"] or stub.story.streams[1].changed != "Search is faster.": return bad.call(66)
	if stub.story.streams.slice(2) != before.slice(2): return bad.call(67)
	# Views get the mark. The story that is saved and sent to Ollama does not.
	if stub.story.points().map(func(p): return p.get("news","")) != ["","updated","",""] or stub.story.streams.any(func(p): return p.has("news")): return bad.call(72)
	tell.call("search",2,"Search is faster.")
	if stub.story.news != {}: return bad.call(73) # Nothing changed.
	# Another name in the same language is another goal, whatever the number says. It replaces the point unchanged for longest.
	if tell.call("Startup",4) != ["登录","Search","Startup","Build"] or stub.story.news != {2:"new"}: return bad.call(68)
	if tell.call("Sound",0) != ["登录","Search","Startup","Sound"]: return bad.call(69)
	for number in [9,-1,"2",null]:
		if tell.call("Sound",number,"Sound %s." % str(number)) != ["登录","Search","Startup","Sound"]: return bad.call(70)
	return true

# A picked language wins over that of the chats. Ollama still gets the story on screen as it is, and no topic is lost.
func languages(stub) -> bool:
	var bad := func(code: int) -> bool: quit(code); return false
	var four := []
	for name in ["Login","Search","Export","Build"]: four.append({"name":name,"changed":name+" works.","open":""})
	var numbered := []
	for i in 4: numbered.append({"point":i+1}.merged(four[i]))
	stub.reset()
	stub.story.headline = "Build works"
	stub.story.streams = four.duplicate(true)
	var sent := func(words: String) -> Array:
		return stub.story.request("m",{"sessions":[{"messages":[{"kind":"user","text":words}]}]}).messages.map(func(m): return m.content)
	var automatic: Array = sent.call("Fix the login")
	var calls: int = stub.calls.size()
	for case in [["zh","Fix the login","简体中文","in English"],["en","修复登录","in English","中文"]]:
		stub.language = case[0]
		if stub.story.streams != four or stub.story.headline != "Build works" or stub.calls.size() != calls: return bad.call(57)
		var both: Array = sent.call(case[1])
		if not both[1].contains(case[2]) or both[1].contains(case[3]): return bad.call(58)
		if both[0].contains("latest user request.") or both[0].contains("user’s language") or both[0].contains("choose the language") or both[0].contains("match the message") or not both[0].contains("whatever language the chats"): return bad.call(59) # Nothing speaks against it.
		if not both[1].contains(JSON.stringify({"headline":"Build works","workstreams":numbered},"",false)): return bad.call(60)
		if both[1].contains("About the project") or both[1].contains("context") or not both[1].contains("最后一条" if case[0] == "zh" else "latest agent message"): return bad.call(61)
	stub.language = "zh"
	var reply := {"meaningful":true,"headline":"登录完成","workstreams":[{"name":"Login","changed":"登录已经可以使用。","open":""}]}
	if not stub.story.merge(reply) or stub.story.streams.size() != 4 or stub.story.streams[0].changed != "登录已经可以使用。" or stub.story.streams.slice(1) != four.slice(1): return bad.call(62)
	stub.reset()
	if stub.story.language != "zh": return bad.call(63)
	stub.language = "auto"
	stub.story.headline = "Build works"
	stub.story.streams = four.duplicate(true)
	if sent.call("Fix the login") != automatic: return bad.call(64)
	# A language pick overrides the latest user message for any model.
	var update := {"kind":"progress","text":"I'm checking the build.","appended":true}
	var user := {"kind":"user","text":"检查 Godot 构建"}
	var messages := [user,update]
	var evidence := {"sessions":[{"messages":messages}]}
	var prompt := func(lang: String) -> String:
		stub.language = lang
		return stub.story.request("local-model",evidence).messages[1].content
	var zh: String = prompt.call("auto")
	for example in ["备份校验失败了，我会查看日志", "我正在对比两组设置改动", "镜头跟着卡丁车过弯"]:
		if not zh.contains(example): return bad.call(81)
	var en: String = prompt.call("en")
	if not en.contains("Pick one complete fact") or en.contains("翻译示例"): return bad.call(82)
	user.text = "Check the build"
	update.text = "正在检查构建。"
	if not prompt.call("zh").contains("翻译示例") or not prompt.call("auto").contains("Pick one complete fact"): return bad.call(83)
	messages.erase(user)
	if not prompt.call("auto").contains("翻译示例"): return bad.call(84)
	stub.shanghainese = func(): return true
	for case in [["zh","Check playback",true], ["auto","检查播放",true], ["auto","Check playback",false], ["en","检查播放",false]]:
		stub.language = case[0]
		var words: String = case[1]
		stub.reply = {"choices":[{"message":{"content":JSON.stringify({"headline":"检查播放"})}}]}
		stub.update(stub.Update.new(),stub.story,{"sessions":[{"messages":[{"kind":"user","text":words},update]}]})
		var headline_prompt: String = stub.calls[-1][1].messages[1].content
		for example in ["上海话", "两条录音我辣海比", "新语音快伐，还勿曾晓得"]:
			assert(headline_prompt.contains(example) == case[2])
		stub.single_headline(stub.Update.new(),words)
		assert(stub.calls[-1][1].messages[1].content.contains("上海话") == case[2])
		stub.reply = {"choices":[{"message":{"content":JSON.stringify({"receipt":"收到。侬想晓得播放好了伐？"})}}]}
		var receipt = stub.acknowledge(stub.Update.new(),words,[])
		assert(stub.calls[-1][1].messages[0].content.contains("上海话") == case[2])
		if case[2]: assert(receipt.ends_with("侬想晓得播放好了伐？"))
	stub.shanghainese = func(): return false
	stub.language = "auto"
	return true

func run() -> void:
	# Words older than a day are dropped, and never stored when an old log is read.
	var chat = load("res://common/story_chat.gd").new()
	chat.clock(1000.0,"2026-01-01T00:00:00Z")
	chat.open("t")
	chat.write("user","Old words","event","a")
	chat.clock(1000.0 + chat.DAY,"2026-01-02T00:00:00Z")
	chat.write("user","New words","event","b")
	chat.forget(2000.0)
	if chat.entries.size() != 1 or chat.entries[0].text != "New words" or not chat.earlier: return quit(41)
	chat.clock(1500.0,"2026-01-01T00:00:00Z")
	chat.write("user","Older words","event","c")
	if chat.entries.size() != 1: return quit(42)
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	var oracle = JSON.parse_string(FileAccess.get_file_as_string(host.arg("oracle")))
	var stub := Stub.new()
	root.add_child(stub)
	stub.unsafe = host.client.pattern
	host.client.narrator = stub
	host.client.evidence_ready.connect(stub.generate)
	while not host.client.up: await process_frame
	if not stub.calls.is_empty(): return quit(1)
	stub.discover()
	if stub.models != ["gemma4:e4b"]: return quit(2)
	stub.choose("gemma4:e4b")
	for i in 2:
		stub.reply = {"choices":[{"message":{"content":JSON.stringify(oracle.replies[i])}}]}
		if i == 1:
			append(oracle.file,oracle.later.left(27))
			await create_timer(1.0).timeout
			if stub.calls.size() != 6: return quit(3)
			append(oracle.file,oracle.later.substr(27))
		for tick in 60:
			if stub.story.streams.size() == i+1: break
			await create_timer(0.1).timeout
		if stub.story.streams.size() != i+1: return quit(4)
		if stub.by.get("original") != ["The replay controls and view picker now stay aligned in all four views.", "The new model selector lists two local chat models."][i]: return quit(85)
		var req = JSON.parse_string(JSON.stringify(stub.calls[-1][1]))
		if req != oracle.requests[i]:
			# All evidence is synthetic. Emit only mismatched keys.
			for key in req:
				if req[key] != oracle.requests[i].get(key): print("mismatch ",key)
			return quit(5)
	var count := stub.calls.size()
	append(oracle.file,oracle.tool)
	await create_timer(1.2).timeout
	if stub.calls.size() != count: return quit(6)
	# Two new eligible files in one scan, with identical item and turn IDs.
	var contents := FileAccess.get_file_as_string(oracle.file)
	var original_id = JSON.parse_string(contents.get_slice("\n",0)).payload.id
	for digit in ["1","2"]:
		var id: String = digit.repeat(8)+"-1234-1234-1234-123456789012"
		var out := FileAccess.open(oracle.file.replace(original_id,id),FileAccess.WRITE)
		out.store_string(contents.replace(original_id,id))
		out.close()
	for tick in 45:
		if stub.calls.size() >= count+12: break
		await create_timer(0.1).timeout
	if stub.calls.size() != count+12: return quit(22)
	var by_chat := {}
	for i in range(count+1,stub.calls.size(),2):
		var section = stub.calls[i][1].messages[1].content.split("\n\n")[1]
		var session = JSON.parse_string(section).sessions[0]
		var fresh = session.messages.filter(func(m): return m.appended and m.kind != "user")
		if fresh.size() != 1: return quit(23)
		if not by_chat.has(session.session): by_chat[session.session] = []
		by_chat[session.session].append(fresh[0].kind)
	if by_chat.size() != 2 or not by_chat.values().all(func(kinds): return kinds == ["progress","answer","answer"]): return quit(56)
	# One new message and a concurrent tool change must share the digest.
	var task = JSON.parse_string(contents.get_slice("\n",1))
	task.payload.turn_id = "next-turn"
	task.timestamp = JSON.parse_string(oracle.later.get_slice("\n",0)).timestamp
	var header := JSON.stringify(task)+"\n"
	var other := "11111111-1234-1234-1234-123456789012"
	var new_tool = JSON.parse_string(oracle.tool)
	new_tool.timestamp = task.timestamp
	new_tool.payload.turn_id = "next-turn"
	append(oracle.file.replace(original_id,other),header+JSON.stringify(new_tool)+"\n")
	append(oracle.file,header+oracle.later.replace("test-turn","next-turn"))
	# Wait for this scan's model check and request before reading the digest.
	for tick in 45:
		if stub.calls.size() >= count+14: break
		await create_timer(0.1).timeout
	if stub.calls.size() != count+14: return quit(24)
	var mixed = JSON.parse_string(stub.calls.back()[1].messages[1].content.split("\n\n")[1]).sessions
	if mixed.size() != 2 or not mixed.any(func(s): return s.commands.passed == 1 and s.messages.all(func(m): return not m.appended)): return quit(24)
	# The latest user request sets the display language, even on a later answer.
	var user_msg := {"kind":"user","text":"用 Godot 恢复时间轴。","appended":false}
	var turn := [{"messages":[{"kind":"user","text":"Earlier request"},user_msg,{"kind":"answer","text":"Timeline restored.","appended":true}]}]
	var hint = stub.story.language_hint(turn)
	if not hint.contains("中文") or not hint.contains("headline") or not hint.contains("name"): return quit(51)
	user_msg.text = "Restore the 时间轴 in the video."
	turn[0].messages.back().text = "时间轴已恢复。"
	if not stub.story.language_hint(turn).contains("Latin alphabet"): return quit(52)
	# Without a user request, an English update needs no extra language hint.
	var fresh := {"kind":"progress","appended":true,"text":"Checking the window log."}
	var latest = stub.story.request(stub.model,{"sessions":[{"messages":[fresh]}]})
	var prompt: String = latest.messages[1].content
	if not prompt.contains("## On screen now") or not prompt.ends_with(stub.story.HEADLINE_EN): return quit(73)
	if JSON.stringify(latest).contains("context") or JSON.stringify(latest).contains("README"): return quit(74)
	var evidence := {"sessions":[{}]}
	for bad in [{},{"message":{"content":"bad json"}},{"message":{"content":JSON.stringify({"meaningful":false})}},{"message":{"content":JSON.stringify({"meaningful":true,"headline":"password=private","workstreams":oracle.replies[0].workstreams})}}]:
		stub.reply = {"choices":[bad]}
		stub.generate(evidence)
		if stub.story.headline != oracle.replies[1].headline: return quit(7)
	stub.remote = true
	var before := stub.calls.size()
	stub.generate(evidence)
	if stub.calls.size() != before+1 or stub.calls[-1][0] != "show": return quit(8)
	stub.remote = false
	if not places(stub) or not languages(stub): return
	stub.reset()
	for update in oracle.updates: stub.story.merge(update)
	if stub.story.streams != oracle.expected.streams or stub.story.headline != oracle.expected.headline: return quit(9)
	# A routine update can replace a plan with a result without changing any of the four dots.
	var routine := {"meaningful":false,"headline":"Four commits pushed","workstreams":oracle.replies[0].workstreams}
	if not stub.story.merge(routine) or stub.story.headline != "Four commits pushed" or stub.story.streams != oracle.expected.streams: return quit(55)
	var private_evidence := {"sessions":[],"owners":["owner-18"]}
	stub.story.headline = "owner-18"
	stub.story.streams[0].changed = "owner-18"
	if stub.story.request(stub.model,private_evidence).messages[1].content.contains("owner-18"): return quit(25)
	stub.delayed = true
	stub.reply = {"choices":[{"message":{"content":JSON.stringify(oracle.replies[0])}}]}
	stub.generate(evidence)
	stub.generate(evidence)
	if stub.pending == null: return quit(10)
	stub.choose("")
	await create_timer(0.5).timeout
	if not stub.story.streams.is_empty() or stub.pending != null: return quit(11)
	host.client.narrator = host.narrator
	stub.queue_free()
	var n = host.narrator
	var model := "gemma4:e4b"
	var store = host.client.store_home
	host.client.store_home = oracle.store
	var cache = load("res://common/story_cache.gd").new(host.client.project,oracle.store,host.client.uid,host.client.account)
	if not cache.save(JSON.stringify({"version":1,"headline":oracle.expected.headline,"context":"Legacy description","workstreams":oracle.expected.streams})): return quit(47)
	var legacy = cache.read_story()
	if legacy.is_empty() or legacy.contains("Legacy description") or n.story.restore("bad story",[]): return quit(26)
	if OS.get_name() == "Windows":
		# The Windows scanner must reject a file with another hard link.
		var original = cache.path
		cache.path = oracle.store.path_join("shared.json")
		if not FileAccess.file_exists(cache.path) or cache.read_story() != "": return quit(27)
		cache.path = original
	else:
		FileAccess.set_unix_permissions(cache.path,420)
		if cache.read_story() != "": return quit(27)
		FileAccess.set_unix_permissions(cache.path,384)
	n.models.assign([model])
	n.choose(model)
	for tick in 40:
		if not n.restore_pending: break
		await create_timer(0.1).timeout
	if n.story.streams != oracle.expected.streams or n.story.headline != oracle.expected.headline: return quit(28)
	var restored = n.story.request(model,evidence).messages[1].content
	if restored.contains("About the project") or not restored.contains("On screen now") or restored.contains("Legacy description"): return quit(29)
	if host.view.pops.heads.is_empty() or host.view.pops.heads[-1].name != n.story.headline: return quit(30)
	# Exercise the remaining view checks with a fresh update.
	if not n.story.merge({}, "Should we check playback?"): return quit(48)
	n.asked_at = Time.get_ticks_msec()
	n.summary_queued.emit()
	n.changed.emit()
	if host.view.pops.heads.is_empty() or host.view.pops.heads[-1].name != n.story.headline: return quit(49)
	# A question to the user stays that question, whatever the model makes of it.
	var asked = n.Story.new()
	asked.unsafe = n.unsafe
	if not asked.merge({"meaningful":false,"headline":"Checking the remote","workstreams":[]}) or asked.headline != "Checking the remote" or not asked.streams.is_empty(): return quit(53)
	if asked.merge({"meaningful":false,"headline":"password=private"}): return quit(54)
	var said := {"meaningful":true,"headline":"The build fails","workstreams":[{"name":"Build","changed":"It fails.","open":""}]}
	if not asked.merge(said, "Is it fine to drop Node 18?") or asked.headline != "Is it fine to drop Node 18?": return quit(41)
	if not asked.merge(said) or asked.headline != "The build fails": return quit(42)
	if not asked.merge({"meaningful":false}, "Shall I push it?") or asked.headline != "Shall I push it?" or asked.streams.size() != 1: return quit(43)
	if not asked.merge({"meaningful":false}, "Shall I push it?") or asked.merge({"meaningful":false}): return quit(44)
	if not asked.merge({}, "Is it done?") or asked.headline != "Is it done?": return quit(45) # A reply that cannot be read.
	said.workstreams[0].changed = "See /private/file.md"
	if not asked.merge(said, "Shall I push it now?") or asked.headline != "Shall I push it now?" or asked.streams[0].changed != "It fails.": return quit(46)
	# One source: while a model is on, nothing an agent says takes the headline, and a turn start alone does not clear it.
	var tell := func(event: String, app: String, text := ""): host.client.dispatch({"state":"watching","count":1,"more":false,"events":[{"event":event,"data":{"turn":"9-"+app,"session":9,"app":app,"text":text,"outcome":"interrupted","total":{"elapsedMs":0,"tools":{"finished":0}}}}]})
	var leads := func(text: String) -> bool: return host.live_text().ends_with(text) and host.view.pops.heads[-1].name.ends_with(text)
	var headline: String = n.story.headline
	for app in ["codex","claude"]:
		tell.call("turn.started",app)
		tell.call("progress",app,"Painting the wings")
		if not leads.call(headline) or host.view.foot.text.contains("Ollama"): return quit(32)
	var topics: Array = host.view.pops.heads[-1].parts.get_children()
	tell.call("progress","claude","Painting the nose")
	if topics.is_empty() or host.view.pops.heads[-1].parts.get_children() != topics: return quit(40) # They stay as they are.
	for index in [1,2,3,0]:
		host.picker.item_selected.emit(index)
		await process_frame
	if not leads.call(headline) or host.view.pops.heads[-1].parts.get_child_count() == 0: return quit(33)
	tell.call("turn.finished","codex")
	tell.call("turn.started","codex")
	if not leads.call(headline): return quit(34)
	# Replay has already generated its headline. Live activity waits behind it.
	host.replay.playing = true
	host.replay.headline.emit("Replay summary")
	tell.call("progress","claude","Painting the tail")
	if host.view.pops.heads[-1].name != "Replay summary": return quit(35)
	host.replay.go_live()
	if not leads.call(headline): return quit(36)
	# Without a model it is what agents say, at once.
	n.choose("")
	if not leads.call("Painting the tail") or host.view.foot.text.contains("Ollama"): return quit(37)
	tell.call("progress","codex","Checking the engine")
	if not leads.call("Checking the engine"): return quit(38)
	n.choose(model)
	for tick in 40:
		if not n.restore_pending: break
		await create_timer(0.1).timeout
	if not leads.call(oracle.expected.headline): return quit(39)
	host.client.dispatch({"state":"mixed","count":0,"events":[]})
	if n.story.headline != "" or n.restore_pending: return quit(31)
	n.choose("")
	host.client.store_home = store
	host.client.last_status = ""
	while not host.client.up: await process_frame
	print("controlled narration passed")
	if not "--real" in OS.get_cmdline_user_args(): return quit(0)
	host.client.store_home = store.path_join("real")
	var menu = host.models
	if menu.text != "Agent messages" or n.discovering or menu.get_global_rect().intersects(host.picker.get_global_rect()): return quit(12)
	menu.show_popup()
	while n.discovering: await process_frame
	if not "gemma4:e4b" in n.models or "qwen3-embedding:0.6b" in n.models: return quit(13)
	menu.get_popup().hide()
	menu.item_selected.emit(n.models.find("gemma4:e4b")+1)
	append(oracle.file,oracle.realTurn)
	for tick in 1250:
		if n.story.headline != "": break
		await create_timer(0.1).timeout
	if n.story.streams.is_empty(): return quit(15)
	var version = n.asked_at
	for index in [1,2,3,0]:
		host.picker.item_selected.emit(index)
		await process_frame
		if index == 3:
			var story = host.view.parse(host.view.live_story)
			if story.streams[0].chg != n.story.streams[0].changed or story.streams[0].open != n.story.streams[0].open or story.head != "PeekPal · " + host.live_text(): return quit(16)
		if index == 0 and host.view.pops.heads[-1].parts.get_child_count() == 0: return quit(17)
		if host.live_text() == "" or n.asked_at != version: return quit(18)
	host.replay.playing = true
	host.replay.headline.emit("Replay summary")
	if host.view.pops.heads[-1].name != "Replay summary": return quit(19)
	host.replay.go_live()
	if host.view.pops.heads[-1].name != n.story.headline or n.asked_at != version: return quit(20)
	menu.item_selected.emit(0)
	if host.live_text() != host.client.visible_text or menu.text != "Agent messages" or not n.story.streams.is_empty(): return quit(21)
	print("real narration passed")
	quit(0)
