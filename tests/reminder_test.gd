# Drive the installed scene and its real reader against disposable linked worktrees.
extends SceneTree
var client
var view
var voice
var forwarded := []

class LocalVoice extends RefCounted:
	var lines := []
	func tts_get_voices():
		return [{"name":"Pat","language":"en-US","id":"pat"},{"name":"Lin","language":"zh-CN","id":"lin"}]
	func tts_speak(text, who, volume, _pitch, _rate, _id, _interrupt):
		lines.append([text, who, volume])
	func tts_stop(): pass

func _initialize() -> void:
	run.call_deferred()

class CountGit extends "res://common/commit_watch.gd":
	var checks := 0
	func git(project: String, args: Array) -> String:
		if args[0] == "status": checks += 1
		return super(project, args)

func scan() -> void:
	client.dispatch(client.scan(-1, false, null))
	view = client.get_parent().view

# Advance the reading interval without waiting for the full animation.
func advance() -> void:
	voice.done(voice.saying)
	view.check_headline = false
	if not view.live.heads.is_empty(): view.live.heads[-1].read_until = 0
	var host = client.get_parent()
	if host.showing.get("kind") == "notice":
		host.showing.erase("reading")
		host.showing.erase("resume_at")
		host.advance_delivery()
	host.remind()

func fixture(step: String) -> void:
	print("fixture ", step)
	while not FileAccess.file_exists(client.project.get_base_dir().path_join(step + ".ready")): await process_frame
	scan()

func run() -> void:
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	client = scene.client
	client.set_process(false)
	view = scene.view
	voice = scene.speech
	voice.system = true
	voice.tts = LocalVoice.new()
	voice.voices.clear()
	scene.settings.write("speaker", "system")
	scene.settings.write("voice", 65)
	scene.settings.write("play_voice", true)
	voice.live_requested.connect(func(text, _id): forwarded.append(text))
	client.commits = CountGit.new()
	scan()
	if client.commits.checks or not client.reminders.is_empty(): return quit(1)
	await fixture("live")
	if client.commits.checks != 3 or client.reminders.size() != 2: return quit(2)
	scene.clear_delivery()
	voice.cancel()
	var lines = voice.tts.lines
	lines.clear()
	forwarded.clear()
	view.display_headline("Finished.", [{"name":"Tests"}], "The original answer.")
	voice.speak("Finished.", true, 1)
	scene.remind()
	if lines.size() != 1 or not voice.reading() or view.notice: return quit(3)
	advance()
	var one := ["project has 1 uncommitted file.", "pat", 65]
	if lines.size() != 2 or lines[-1] != one or not voice.live: return quit(4)
	var first = view.live.heads[-1]
	if not first.notice or not first.name.contains("1 uncommitted file") or view.original != "": return quit(5)
	var face = first.words.get_child(0).material_override.get_shader_parameter("face")
	if not face.is_equal_approx(Vector3(view.live.UMBER.r,view.live.UMBER.g,view.live.UMBER.b)): return quit(6)
	if not is_finite(first.beam) or first.beam >= 0: return quit(34)
	var material = first.words.get_child(0).material_override
	view.live.shine(first, -first.beam)
	var start = material.get_shader_parameter("beam")
	view.live.shine(first, view.live.SWEEP / 2.0)
	if material.get_shader_parameter("beam") <= start: return quit(35)
	advance()
	if lines.size() != 3 or lines[-1] != one or not forwarded.is_empty(): return quit(7)
	if first.name == view.live.heads[-1].name or not view.live.gift.is_empty(): return quit(8)
	advance()
	var back = view.live.heads[-1]
	if back.name != "Finished." or back.notice or back.parts.get_child_count() != 2: return quit(9)
	if view.original != "The original answer." or lines.size() != 3: return quit(10)
	await fixture("again")
	if client.commits.checks != 5 or client.reminders.size() != 2: return quit(11)
	await fixture("partial")
	scan()
	if client.commits.checks != 5 or client.reminders.size() != 2: return quit(12)
	for i in 2:
		advance()
		if lines[-1][0] != "project has 2 uncommitted files.": return quit(13)
	if lines.size() != 5: return quit(14)
	advance()
	await fixture("removed")
	if client.commits.checks != 5 or not client.reminders.is_empty(): return quit(15)
	await fixture("restart")
	if client.commits.checks != 7 or client.reminders.size() != 2: return quit(16)
	await fixture("conflict")
	if client.reminders.size() != 1 or not client.reminders[0].label.begins_with("detached "): return quit(17)
	scene.clear_delivery()
	advance()
	if lines[-1] != one: return quit(18)
	await fixture("clear")
	if client.commits.checks != 8 or not client.reminders.is_empty(): return quit(19)
	scene.clear_delivery()
	voice.cancel()
	lines.clear()
	var info := {"files":3, "label":"main", "id":100, "repo":"peekpal"}
	view.set_photo(true)
	scene.queue_changes(info.duplicate())
	view.set_photo(false)
	view.switch_view(true)
	scene.queue_changes(info.duplicate())
	view.switch_view(false)
	if not client.reminders.is_empty(): return quit(20)
	scene.headlines.append({"text":"Queued.", "kind":"agent", "asks":false})
	scene.queue_changes(info.duplicate())
	advance()
	scene.headlines.clear()
	if not lines.is_empty(): return quit(21)
	advance()
	if lines != [["peekpal has 3 uncommitted files.", "pat", 65]]: return quit(22)
	if scene.iphone != null and scene.iphone.share.snapshot != {"text":lines[-1][0],"points":[],"kind":"notice"}: return quit(36)
	scene.enqueue_headline("Ready to commit?")
	if not view.notice: return quit(37)
	advance()
	if voice.last != "Ready to commit?" or not voice.reading() or view.notice: return quit(23)
	scene.clear_delivery()
	advance()
	if view.live.heads[-1].name != "Ready to commit?": return quit(24)
	for setting in ["play_voice","voice"]:
		scene.settings.write(setting, false if setting == "play_voice" else 0)
		scene.queue_changes(info.duplicate())
		scene.settings.write(setting, true if setting == "play_voice" else 65)
		advance()
		if lines.size() != 2 or not view.notice or view.live.heads[-1].name != "peekpal · 3 uncommitted files on main": return quit(25)
	scene.queue_changes({"files":1,"label":"secret-branch","id":101,"repo":"secret-repo"})
	advance()
	if lines.size() != 3 or lines[-1][0] != "You have 1 uncommitted file." or "secret" in view.live.heads[-1].name: return quit(26)
	scene.settings.write("headline_language","zh")
	scene.queue_changes(info.duplicate())
	advance()
	if lines.size() != 4 or lines[-1] != ["peekpal 有 3 个文件尚未提交。", "lin", 65]: return quit(27)
	# A photo must immediately discard even an outgoing notice, without
	# stopping the unrelated headline that replaced it.
	view.set_photo(true)
	if voice.busy() or view.notice or view.live.heads.any(func(h): return h.notice): return quit(28)
	if view.live.heads[-1].name != "Ready to commit?": return quit(29)
	view.set_photo(false)
	scene.queue_changes(info.duplicate())
	advance()
	if not view.notice: return quit(30)
	view.display_headline("Another update.")
	voice.speak("Another update.", true, 2)
	view.set_photo(true)
	if not voice.reading() or view.live.heads.any(func(h): return h.notice): return quit(31)
	view.set_photo(false)
	scene.queue_changes(info.duplicate())
	advance()
	if not view.notice: return quit(32)
	scene.replay.waiting = true
	scene.replay.note.emit("Loading")
	scene.replay.load_rows([],false)
	if voice.busy() or view.notice or view.live.heads[-1].name != "Another update.": return quit(33)
	print("reminder passed")
	quit()
