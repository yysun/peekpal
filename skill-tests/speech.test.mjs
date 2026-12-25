import test from 'node:test'
import assert from 'node:assert/strict'
import { join, dirname } from 'node:path'
import { mkdirSync, writeFileSync, readFileSync } from 'node:fs'
import { spawnSync } from 'node:child_process'
import { storyHome } from './story-home.js'
import { godot, install } from './skill.js'

test('live and replay speech follow the displayed headline, pause, seek and mute', {skip: process.platform !== 'darwin'}, t => {
  const { home, project, env } = storyHome(t)
  const app = join(home, 'installed peekpal $test')
  install(app)
  // Stands in for scripts/voice_server.py. Notes what it gets. The text says how it answers.
  for (const name of ['kokoro', 'qwen']) {
    const python = join(home, `.local/share/peekpal/${name}/venv/bin/python`)
    mkdirSync(dirname(python), {recursive:true})
    writeFileSync(python, `#!/usr/bin/env node
const { appendFileSync, existsSync, mkdirSync, rmSync } = require('node:fs'), { dirname } = require('node:path')
const [, , , script, engine, path] = process.argv
if (!script.endsWith('voice_server.py')) process.exit(1)
const note = text => appendFileSync(process.env.HOME + '/' + engine, text + '\\n')
const leave = code => { rmSync(path, {force:true}); process.exit(code) }
let windows = 0, timer
mkdirSync(dirname(path), {recursive:true, mode:0o700}); rmSync(path, {force:true}); note('start')
require('node:net').createServer(link => {
  windows++; clearTimeout(timer)
  const send = (id, sound = Buffer.alloc(0), count = sound.length) => { const head = Buffer.alloc(8); head.writeUInt32LE(id, 0); head.writeUInt32LE(count, 4); link.write(Buffer.concat([head, sound])) }
  const rate = Buffer.alloc(4); rate.writeUInt32LE(24000); send(0, rate)
  link.on('error', () => {}).on('close', () => { if (!--windows) timer = setTimeout(leave, 2000, 0) })
  require('node:readline').createInterface({ input: link }).on('line', row => {
    const { id, language, voice, text } = JSON.parse(row)
    if (!text) return
    note(language + ' ' + (['af_heart', 'zf_001', 'ryan', 'vivian'].includes(voice) ? '' : voice + ' ') + text)
    if (text === 'Die.') leave(1)
    if (text === 'Half.' && !existsSync(process.env.HOME + '/half')) { appendFileSync(process.env.HOME + '/half', ''); send(id, Buffer.alloc(24000)); return setTimeout(leave, 100, 1) }
    if (text === 'Broken.') return send(id, undefined, 0xffffffff)
    if (/Codex|重播/.test(text)) return
    for (let i = 0; i < 4; i++) send(id, Buffer.alloc(24000))
    if (text !== 'Endless.') send(id)
    if (text === 'Last.') setTimeout(leave, 300, 1)
  })
}).listen(path)
`, {mode:0o700})
  }
  writeFileSync(join(app, 'check.gd'), `extends SceneTree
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
	root.add_child(host)
	var k = host.speech.kokoro
	var key = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_V
	assert(not host.speech.enabled)
	assert(host.screen.keys.get_children().any(func(l): return l.text == "V"))
	host.screen.open()
	assert(host.screen.tabs[2].visible and host.screen.voice[false].button_pressed)
	host.screen.voice[true].pressed.emit()
	assert(host.speech.enabled and host.screen.voice[true].button_pressed)
	host.screen.voice[false].pressed.emit()
	assert(not host.speech.enabled)
	host.screen.sliders.voice.value = 40
	host.screen.close()
	host._unhandled_key_input(key)
	assert(host.speech.enabled)
	host.narrator.model = "fixture"
	host.ask("private message")
	host.narrator.story.headline = "restored"
	host.narrator.changed.emit()
	assert(k.saying == 0 and k.on and not host.speech.qwen.on)
	host.narrator.asked_at = Time.get_ticks_msec() + 1
	host.narrator.story.headline = "Codex 发现了一个 API 兼容性问题。"
	host.narrator.changed.emit()
	var line = k.saying
	host.narrator.changed.emit()
	assert(line > 0 and line == k.saying)
	await wait_for_read("zh")
	host.narrator.story.headline = "The tests passed."
	host.narrator.changed.emit()
	await wait_for_read("en")
	assert(k.saying == line + 1)
	await until(func(): return k.playing)
	assert(k.stream.mix_rate == 24000)
	assert(is_equal_approx(k.volume_linear, 0.4))
	host.settings.write("voice", 70)
	assert(is_equal_approx(k.volume_linear, 0.7))
	await until(func(): return k.sound.size() == 96000)
	host._unhandled_key_input(key)
	assert(k.playing and k.fade.is_running())
	assert(not host.speech.enabled)
	await create_timer(0.2).timeout
	assert(not k.playing and not k.on)
	host._unhandled_key_input(key)
	var replay = host.replay
	host.client.up = true
	replay.waiting = true
	replay.load_rows([
		{"at":1, "event":"progress", "data":{"session":1,"turn":"a","text":"First replay line."}},
		{"at":2, "event":"progress", "data":{"session":1,"turn":"a","text":"Skipped while seeking."}},
		{"at":3, "event":"progress", "data":{"session":1,"turn":"a","text":"重播。"}}
	], false)
	await until(func(): return k.playing)
	replay._process(6.0)
	assert(replay.current == "First replay line.")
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
	assert(s.enabled and s.engine() == "kokoro")
	host.screen.open()
	assert(host.screen.speakers.kokoro.button_pressed and not host.screen.speakers.system.disabled and not host.screen.no_kokoro.visible)
	host.screen.show_page(2)
	assert(host.screen.installed.en.item_count == 28 and host.screen.installed.zh.item_count == 100 and host.screen.installed.zh.selected == 0)
	host.screen.show_page(2)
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
	# Pick an installed voice and hear it, also while reading is off. A removed one gives way to the best.
	host.screen.open()
	var menu = host.screen.installed.en
	assert(range(menu.item_count).map(menu.get_item_text) == ["Automatic (Samantha)", "Samantha (en-US)", "Daniel (en-GB)", "Eddy (en-US)"])
	assert(menu.selected == 0 and host.screen.installed.zh.disabled)
	host.set_voice(false)
	menu.item_selected.emit(2)
	assert(fake.said[2] == [s.SAMPLES.en, "voice gb", 70, 3])
	host.screen.sync()
	assert(menu.selected == 2)
	host.screen.close()
	host.set_voice(true)
	s.speak("Picked.")
	assert(fake.said[3][1] == "voice gb")
	host.settings.write("voice_en", "gone")
	assert(s.voice_for("en") == "voice en")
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
		host.set_voice(false)
		assert(not q.on)
		host.set_voice(true)
	await until(func(): return q.loaded)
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
	# Every voice has its own setting. A sample while reading is off leaves no server behind.
	q.available = true
	s._process(0.0)
	host.set_voice(false)
	host.screen.open()
	host.screen.show_page(2)
	host.screen.installed.zh.item_selected.emit(3)
	assert(host.settings.read("qwen_zh") == "serena")
	host.settings.write("qwen_zh", "nobody")
	assert(q.on and q.saying > 0)
	await until(func(): return not q.on)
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
  const run = spawnSync(godot, ['--headless','--path',app,'--script','check.gd','--','--project='+project],
    {env,encoding:'utf8',timeout:40000})
  assert.equal(run.status, 0, run.stdout + run.stderr)
  assert.equal(readFileSync(join(home, 'qwen'), 'utf8').replace(/^(start\n)+/gm, 'start\n').replace(/start\n(?=zh serena)/, ''), 'start\nen Endless.\nzh 你好。\nen Early.\nen Paused.\nen Replaced by 12\nen Replaced by 0\nen Half.\nstart\nen Half.\nen Last.\nstart\nen Fine.\nen Broken.\nen Broken.\nen Good.\nen Die.\nstart\nen Die.\nstart\nen Die.\nstart\nen Endless.\nzh serena 标题读出来是这样的。\n')
  assert.equal(readFileSync(join(home, 'kokoro'), 'utf8'), 'start\nzh Codex 发现了一个 API 兼容性问题。\nen The tests passed.\nen First replay line.\nzh 重播。\n')
})
