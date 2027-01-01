import test from 'node:test'
import assert from 'node:assert/strict'
import { join, dirname } from 'node:path'
import { mkdirSync, writeFileSync, readFileSync } from 'node:fs'
import { standIn } from './stand-in-voice.js'
import { spawnSync } from 'node:child_process'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot, install } from './app.js'

test('a Mac voice retries after a concurrent scan without holding its output pipe open', {skip: process.platform !== 'darwin'}, t => {
  const { home, env } = storyHome(t)
  const app = join(home, 'app')
  install(app)
  writeFileSync(join(app, 'check.gd'), `extends SceneTree
const Shell := preload("res://common/shell.gd")
func _initialize(): run.call_deferred()
func scan():
	return Shell.run("/bin/sh", ["-c", 'touch "$HOME/scanning"; for i in {1..100}; do test -e "$HOME/resume" && exit 0; sleep 0.05; done; exit 1'])
func run():
	var home := OS.get_environment("HOME")
	var voice = preload("res://common/served_voice.gd").new("qwen")
	voice.python = "/usr/bin/true" # Observe the launch without starting a server.
	voice.path = home + "/voice.sock"
	var worker := Thread.new()
	assert(worker.start(scan) == OK)
	while not FileAccess.file_exists(home + "/scanning"): await process_frame
	voice.connect_up(0)
	var deferred = voice.starter.is_empty()
	FileAccess.open(home + "/resume", FileAccess.WRITE).close()
	var status = worker.wait_to_finish()
	if not deferred or status != 0:
		voice.free()
		print("Voice did not defer until the scan completed")
		quit(1)
		return
	voice.connect_up(0.3)
	assert(not voice.starter.is_empty())
	voice.free()
	quit()
`)
  const result = spawnSync(godot, ['--headless','--path',app,'--script','check.gd','--',...fixtureArgs(env)],
    {env, encoding:'utf8', timeout:12000, killSignal:'SIGKILL'})
  assert.equal(result.status, 0, result.stdout + result.stderr)
  assert.doesNotMatch(result.stderr, /SCRIPT ERROR/)
})

test('Qwen loads with the window and outlasts a project switch, only when this Mac plays it', {skip: process.platform !== 'darwin'}, t => {
  const { home, project, env } = storyHome(t)
  const app = join(home, 'app')
  install(app)
  standIn(home)
  writeFileSync(join(app, 'check.gd'), `extends SceneTree
func _initialize():
	run.call_deferred()
func open(speaker, plays):
	var host = preload("res://common/host.gd").new()
	root.add_child(host)
	host.settings.write("speaker", speaker)
	host.settings.write("play_voice", plays)
	host.queue_free() # Saves what the next window reads.
	await process_frame
	host = preload("res://common/host.gd").new()
	root.add_child(host)
	return host
func run():
	for idle in [["qwen", false], ["kokoro", true], ["system", true]]:
		var quiet = await open(idle[0], idle[1])
		assert(not quiet.speech.qwen.on and not quiet.speech.kokoro.on)
		quiet.free()
	var host = await open("qwen", true)
	for turn in 2:
		var q = host.speech.qwen
		assert(q.on and q.saying == 0 and not host.speech.busy())
		for i in 150:
			if q.loaded: break
			await create_timer(0.04).timeout
		assert(q.loaded and q.troubles == 0)
		host.queue_free()
		host = preload("res://common/host.gd").new()
		root.add_child(host)
	host.free()
	quit()
`)
  const run = spawnSync(godot, ['--headless','--path',app,'--script','check.gd','--',...fixtureArgs(env), '--project='+project],
    {env,encoding:'utf8',timeout:40000})
  assert.equal(run.status, 0, run.stdout + run.stderr)
  assert.doesNotMatch(run.stderr, /SCRIPT ERROR/)
  assert.equal(readFileSync(join(home, 'qwen'), 'utf8'), 'start\n') // One server for both windows, and no line.
})

test('live and replay speech follow the displayed headline, pause, seek and mute', {skip: process.platform !== 'darwin'}, t => {
  const { home, project, env } = storyHome(t)
  const app = join(home, 'installed peekpal $test')
  install(app)
  standIn(home)
  writeFileSync(join(app, 'check.gd'), `extends SceneTree
class Narrator extends "res://common/story_server.gd":
	func fetch(route: String, data: Dictionary, http: HTTPRequest) -> Dictionary:
		http.queue_free()
		if route == "tags": return {"models":[{"name":"fixture"}]}
		if route == "show": return {"capabilities":["completion"], "model_info":{"size":42}}
		var input: String = data.messages[1].content
		assert(not input.contains("Skipped while seeking."))
		var title := "First replay line" if input.contains("First agent update.") else "重播。"
		return {"choices":[{"message":{"content":JSON.stringify({"headline":title})}}]}

class FakeSystem extends RefCounted:
	var said := []
	var calls := []
	var ended: Callable
	func has_feature(_what): return true
	func tts_set_utterance_callback(_event, what): ended = what
	func tts_get_voices(): return [["com.apple.speech.synthesis.voice.Boing", "Boing", "en-US"], ["com.apple.eloquence.en-US.Eddy", "Eddy", "en-US"],
		["voice en", "Samantha", "en-US"], ["voice gb", "Daniel", "en-GB"], ["voice fr", "Thomas", "fr-FR"]].map(func(v): return {"id":v[0], "name":v[1], "language":v[2]})
	func tts_speak(text, voice, volume, _pitch, _rate, id, _interrupt): said.append([text, voice, volume, id])
	func tts_pause(): calls.append("pause")
	func tts_resume(): calls.append("resume")
	func tts_stop(): calls.append("stop")
func _initialize():
	run.call_deferred()
func until(what):
	for i in 150:
		if what.call(): return
		await create_timer(0.04).timeout
	assert(false, "Waited too long")
func wait_for_read(language):
	var path = OS.get_environment("HOME").path_join("kokoro")
	for i in 100:
		if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).contains(language): return
		await create_timer(0.04).timeout
	assert(false, "No speech for " + language)
func run():
	var host = preload("res://common/host.gd").new()
	host.narrator.free()
	host.narrator = Narrator.new()
	root.add_child(host)
	var k = host.speech.kokoro
	assert(host.speech.muted and not k.on)
	host.screen.open()
	assert(not host.screen.keys.get_children().any(func(l): return l.text in ["V", "M"]))
	assert(host.screen.tabs[host.screen.PAGES.find("Voice")].visible)
	assert(host.screen.voice_playback[false].button_pressed)
	for row in [host.screen.sound_playback, host.screen.voice_playback]:
		assert(row[true].get_parent().get_index() == 0)
		assert(row[true].get_parent().get_child(0).text == "Play on this Mac")
	host.screen.show_page(host.screen.PAGES.find("Voice"))
	var volume = host.screen.sliders.voice
	assert(not volume.editable and volume.get_parent().modulate.a < 1)
	assert(not host.screen.speakers.kokoro.disabled and not host.screen.speakers.qwen.disabled)
	assert(not host.screen.installed.en.disabled and not host.screen.installed.zh.disabled)
	assert(host.screen.reset.visible and not host.screen.reset.disabled and host.screen.sliders.main.editable)
	host.speech.speak("Unheard.", true)
	host.speech.sample("en")
	assert(not k.on and not host.speech.qwen.on)
	host.screen.voice_playback[true].pressed.emit()
	volume.value = 0
	host.speech.speak("Zero volume.", true)
	assert(not k.on and not host.speech.listening())
	volume.value = 40
	host.screen.voice_playback[false].pressed.emit()
	host.screen.voice_playback[true].pressed.emit()
	assert(volume.editable and volume.get_parent().modulate.a == 1 and volume.value == 40)
	host.screen.close()
	var key = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_V
	root.push_input(key, true)
	assert(host.speech.listening() and not k.on)
	host.narrator.model = "fixture"
	host.settings.write("messages","off")
	host.receive("user.words", {"text":"private message"})
	host.narrator.story.headline = "restored"
	host.narrator.changed.emit()
	assert(k.saying == 0 and not k.on and not host.speech.qwen.on)
	host.narrator.asked_at = Time.get_ticks_msec() + 1
	host.narrator.story.headline = "Codex 发现了一个 API 兼容性问题。"
	host.narrator.summary_queued.emit()
	host.narrator.changed.emit()
	var line = k.saying
	host.narrator.changed.emit()
	assert(line > 0 and line == k.saying and host.headlines.is_empty())
	await wait_for_read("zh")
	host.narrator.story.headline = "The tests passed."
	host.narrator.summary_queued.emit()
	host.narrator.changed.emit()
	assert(line == k.saying)
	# The next line waits for both the display interval and the silent voice.
	# Finish the real display interval before advancing the voice clock.
	await until(func(): return host.view.headline_ready())
	assert(line == k.saying and host.speech.reading())
	k.spent = 12.0 # This voice stays silent. It no longer holds the next headline.
	await wait_for_read("en")
	assert(k.saying == line + 1)
	await until(func(): return k.playing)
	assert(k.stream.mix_rate == 24000)
	assert(is_equal_approx(k.volume_linear, 0.4))
	host.settings.write("voice", 70)
	assert(is_equal_approx(k.volume_linear, 0.7))
	await until(func(): return k.sound.size() == 96000)
	host.screen.voice_playback[false].pressed.emit()
	assert(not host.speech.listening() and not k.on)
	await create_timer(0.2).timeout
	await process_frame # Godot runs the mute fade after timers in the same frame.
	assert(not k.playing and not k.on)
	host.screen.voice_playback[true].pressed.emit()
	var replay = host.replay
	host.client.up = true
	replay.waiting = true
	replay.load_rows([
		{"at":1, "event":"progress", "data":{"session":1,"turn":"a","text":"First agent update."}},
		{"at":2, "event":"progress", "data":{"session":1,"turn":"a","text":"Skipped while seeking."}},
		{"at":3, "event":"progress", "data":{"session":1,"turn":"a","text":"Last agent update."}}
	], false)
	await until(func(): return k.playing)
	replay._process(6.0)
	assert(replay.current == "First replay line")
	host.view.controls.play.pressed.emit()
	assert(k.stream_paused)
	replay.seek(replay.queue[2][0])
	await create_timer(0.1).timeout
	assert(not k.playing and k.saying == 0)
	host.view.controls.play.pressed.emit()
	await wait_for_read("zh 重播。")
	host.view.controls.live.pressed.emit()
	assert(not replay.playing and k.saying == 0)
	# The system voice, picked by hand and then as the only one.
	var s = host.speech
	var fake = FakeSystem.new()
	s.tts = fake
	s.configure(host.client)
	assert(s.listening() and s.engine() == "kokoro")
	host.screen.open()
	assert(host.screen.speakers.kokoro.button_pressed and not host.screen.speakers.system.disabled and not host.screen.no_kokoro.visible)
	host.screen.show_page(host.screen.PAGES.find("Voice"))
	assert(host.screen.installed.en.item_count == 28 and host.screen.installed.zh.item_count == 100 and host.screen.installed.zh.selected == 0)
	host.screen.show_page(host.screen.PAGES.find("Voice"))
	host.screen.speakers.system.pressed.emit()
	assert(s.engine() == "system" and host.screen.speakers.system.button_pressed)
	host.screen.close()
	s.speak("First.")
	assert(s.busy() and k.saying == 0 and not k.on and fake.said == [["First.", "voice en", 70, 1]])
	s.hold(true)
	s.hold(false)
	s.speak("Second.")
	assert(fake.calls == ["pause", "resume", "stop"] and fake.said[1] == ["Second.", "voice en", 70, 2])
	fake.ended.call(1) # Late news of the line that was cancelled.
	assert(s.busy())
	fake.ended.call(2)
	assert(not s.busy())
	s.speak("没有声音。")
	assert(not s.busy() and fake.said.size() == 2)
	# Pick an installed voice and hear it. A removed one gives way to the best.
	host.screen.open()
	var menu = host.screen.installed.en
	assert(range(menu.item_count).map(menu.get_item_text) == ["Automatic (Samantha)", "Samantha (en-US)", "Daniel (en-GB)", "Eddy (en-US)"])
	assert(menu.selected == 0 and host.screen.installed.zh.disabled)
	menu.item_selected.emit(2)
	assert(fake.said[2] == [s.SAMPLES.en, "voice gb", 70, 3])
	host.screen.sync()
	assert(menu.selected == 2)
	host.screen.close()
	s.speak("Picked.")
	assert(fake.said[3][1] == "voice gb")
	host.settings.write("voice_en", "gone")
	s.speak("Replaced.")
	assert(fake.said[-1][1] == "voice en")
	host.settings.write("voice_en", "")
	s.speak("Third.")
	s._process(61.0)
	assert(not s.busy())
	host.settings.write("speaker", "kokoro")
	assert(s.engine() == "kokoro")
	k.available = false
	assert(s.engine() == "system")
	host.screen.open()
	assert(host.screen.speakers.kokoro.disabled and host.screen.speakers.system.button_pressed and host.screen.no_kokoro.visible)
	# Qwen, by the same way. It stays loaded between lines.
	var q = s.qwen
	assert(not q.on and not host.screen.speakers.qwen.disabled)
	host.screen.speakers.qwen.pressed.emit()
	assert(s.engine() == "qwen" and host.screen.heavy.visible and not host.screen.no_kokoro.visible)
	host.screen.close()
	s.speak("Endless.")
	await until(func(): return q.playing)
	assert(s.busy() and is_equal_approx(q.volume_linear, 0.7))
	s.hold(true)
	assert(q.stream_paused)
	s.speak("你好。")
	assert(not q.stream_paused)
	await until(func(): return not s.busy())
	# A pause before the first sound holds too.
	s.speak("Early.")
	s.hold(true)
	await until(func(): return q.complete)
	await create_timer(0.3).timeout
	assert(s.busy() and not q.playing)
	s.hold(false)
	await until(func(): return q.playing)
	await until(func(): return not s.busy())
	# A pause halfway stops there, and the rest follows.
	s.speak("Paused.")
	await until(func(): return q.complete and q.playing)
	s.hold(true)
	var spot = q.played
	await create_timer(0.4).timeout
	assert(s.busy() and q.stream_paused and q.played == spot and spot < 96000)
	s.hold(false)
	await until(func(): return q.played == 96000)
	await until(func(): return not s.busy())
	# A headline that is filtered or cleared stops the line that is being read.
	for replacement in ["private/path", ""]:
		s.speak("Replaced by " + str(replacement.length()))
		await until(func(): return q.started)
		host.present_headline(replacement)
		assert(not s.busy() and s.last == "")
	# The voice muted on this Mac, halfway and back. The mute of the sound does nothing to it.
	host.settings.set_muted(true)
	s.speak("Muted halfway.")
	await until(func(): return q.started)
	assert(is_equal_approx(q.volume_linear, 0.7))
	host.settings.write("play_voice", false)
	assert(not q.on and q.saying == 0 and not s.busy())
	host.settings.write("play_voice", true)
	assert(not q.on and not s.busy() and host.settings.read("muted"))
	host.settings.write("play_voice", false)
	# Nobody hears it, so nothing is made: live, in a replay or as a sample. A phone changes that for a live line only.
	s.speak("Unheard.", true)
	assert(q.saying == 0)
	s.elsewhere = func(_text): return true
	s.speak("Unheard replay.")
	s.sample("en")
	assert(q.saying == 0)
	s.speak("For the phone.", true)
	assert(q.saying > 0 and not s.busy())
	await until(func(): return q.playing)
	assert(q.volume_linear == 0.0)
	await until(func(): return q.saying == 0)
	s.elsewhere = func(_text): return false
	host.settings.write("play_voice", true)
	host.settings.set_muted(false)
	# A server that dies after half a line: the next one reads it from the beginning.
	s.speak("Half.")
	await until(func(): return q.complete)
	assert(q.sound.size() == 96000)
	await until(func(): return not s.busy())
	# One that dies after a whole line: the line plays to its end, and is not read again.
	s.speak("Last.")
	await until(func(): return q.complete)
	await until(func(): return not q.loaded)
	assert(s.busy() and q.playing)
	await until(func(): return q.loaded)
	assert(s.busy() and q.complete and q.sound.size() == 96000)
	await until(func(): return not s.busy())
	s.speak("Fine.")
	await until(func(): return not s.busy())
	# One bad line is no reason to give up a voice. A good one makes it forgotten.
	for i in 2:
		s.speak("Broken.")
		await until(func(): return not s.busy())
		s.last = ""
	assert(q.available and q.troubles == 2)
	s.speak("Good.")
	await until(func(): return not s.busy())
	assert(q.troubles == 0)
	# On and off without a line is no trouble either.
	for i in 4:
		host.settings.write("play_voice",false)
		assert(not q.on)
		host.settings.write("play_voice",true)
		assert(not q.on)
	assert(q.available and q.troubles == 0)
	# A voice that loads, but dies at every line, gives way.
	s.speak("Die.")
	await until(func(): return not q.available)
	assert(not s.busy() and s.engine() == "system")
	# So does one that stays silent.
	q.available = true
	host.settings.write("speaker", "qwen")
	s.speak("Endless.")
	await until(func(): return q.sound.size() == 96000)
	q.spent = 91.0
	await until(func(): return not q.available)
	assert(not s.busy() and s.engine() == "system")
	# Every voice has its own setting. Samples follow local demand.
	q.available = true
	s._process(0.0)
	host.settings.write("play_voice",false)
	host.screen.open()
	host.screen.show_page(host.screen.PAGES.find("Voice"))
	host.screen.installed.zh.item_selected.emit(3)
	assert(host.settings.read("qwen_zh") == "serena" and not q.on)
	host.screen.voice_playback[true].pressed.emit()
	host.screen.installed.zh.item_selected.emit(3)
	host.settings.write("qwen_zh", "nobody")
	assert(q.on and q.saying > 0)
	await until(func(): return q.complete)
	host.screen.voice_playback[false].pressed.emit()
	assert(not q.on)
	assert(host.settings.read("qwen_en") == "ryan" and host.settings.read("kokoro_zh") == "zf_001")
	host.screen.speakers.kokoro.pressed.emit()
	assert(s.key("en") == "voice_en") # Kokoro is missing here, so the system reads.
	host.screen.close()
	# Another version of any file the server reads means another server.
	var before = k.path
	var words = FileAccess.open("res://scripts/pronunciations.txt", FileAccess.READ_WRITE)
	words.seek_end()
	words.store_string("new")
	words.close()
	k.look(host.client.uid, k.guard)
	assert(k.path != before and k.path.length() < 104)
	quit()
`)
  // Several complete playbacks and server restarts share this deadline.
  // The script still bounds each individual wait.
  const run = spawnSync(godot, ['--headless','--path',app,'--script','check.gd','--',...fixtureArgs(env), '--project='+project],
    {env,encoding:'utf8',timeout:90000,killSignal:'SIGKILL'})
  assert.equal(run.status, 0, run.stdout + run.stderr)
  assert.doesNotMatch(run.stderr, /SCRIPT ERROR/ )
  // A mute can release the last connection long enough for the idle server to exit.
  // Check every utterance and require a restart after each simulated crash.
  const qwen = readFileSync(join(home, 'qwen'), 'utf8').trim().split('\n')
  assert.equal(qwen[0], 'start')
  assert.deepEqual(qwen.filter(row => row !== 'start'), [
    'en Endless.', 'zh 你好。', 'en Early.', 'en Paused.', 'en Replaced by 12', 'en Replaced by 0',
    'en Muted halfway.', 'en For the phone.', 'en Half.', 'en Half.', 'en Last.', 'en Fine.',
    'en Broken.', 'en Broken.', 'en Good.', 'en Die.', 'en Die.', 'en Die.', 'en Endless.',
    'zh serena 标题读出来是这样的。'
  ])
  for (const [i, row] of qwen.entries()) {
    if (i === qwen.indexOf('en Half.') || row === 'en Last.' || row === 'en Die.') assert.equal(qwen[i + 1], 'start')
  }
  assert.equal(readFileSync(join(home, 'kokoro'), 'utf8'), 'start\nzh Codex 发现了一个 API 兼容性问题。\nen The tests passed.\nen First replay line\nzh 重播。\n')
})
