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
  const python = join(home, '.local/share/peekpal/kokoro/venv/bin/python')
  mkdirSync(dirname(python), {recursive:true})
  writeFileSync(python, '#!/bin/sh\nread -r line\ntest -f "$2" || exit 1\necho "$3 $line" >> "$HOME/read"\nif [ "$3" = en ]; then printf "\\300\\135\\000\\000"; exec /bin/dd if=/dev/zero bs=48000 count=2; fi\nexec /bin/sleep 10\n', {mode:0o700})
  writeFileSync(join(app, 'check.gd'), `extends SceneTree
func _initialize():
	run.call_deferred()
func wait_for_read(language):
	var path = OS.get_environment("HOME").path_join("read")
	for i in 100:
		if FileAccess.file_exists(path) and FileAccess.get_file_as_string(path).contains(language): return
		await create_timer(0.04).timeout
	assert(false, "No speech for " + language)
func run():
	var host = preload("res://common/host.gd").new()
	root.add_child(host)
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
	assert(host.speech.worker.is_empty())
	host.narrator.asked_at = Time.get_ticks_msec() + 1
	host.narrator.story.headline = "Codex 发现了一个 API 兼容性问题。"
	host.narrator.changed.emit()
	var pid = host.speech.worker.pid
	host.narrator.changed.emit()
	assert(pid == host.speech.worker.pid)
	await wait_for_read("zh")
	host.narrator.story.headline = "The tests passed."
	host.narrator.changed.emit()
	await wait_for_read("en")
	assert(not OS.is_process_running(pid))
	for i in 100:
		if host.speech.playing: break
		await create_timer(0.04).timeout
	assert(host.speech.playing)
	assert(host.speech.stream.mix_rate == 24000)
	assert(is_equal_approx(host.speech.volume_linear, 0.4))
	host.settings.write("voice", 70)
	assert(is_equal_approx(host.speech.volume_linear, 0.7))
	assert(host.speech.stream.data.size() == 96000)
	host._unhandled_key_input(key)
	assert(host.speech.playing and host.speech.fade.is_running())
	assert(not host.speech.enabled)
	await create_timer(0.2).timeout
	assert(not host.speech.playing)
	host._unhandled_key_input(key)
	var replay = host.replay
	host.client.up = true
	replay.waiting = true
	replay.load_rows([
		{"at":1, "event":"progress", "data":{"session":1,"turn":"a","text":"First replay line."}},
		{"at":2, "event":"progress", "data":{"session":1,"turn":"a","text":"Skipped while seeking."}},
		{"at":3, "event":"progress", "data":{"session":1,"turn":"a","text":"重播。"}}
	], false)
	for i in 100:
		if host.speech.playing: break
		await create_timer(0.04).timeout
	assert(host.speech.playing)
	replay._process(6.0)
	assert(replay.current == "First replay line.")
	host.view.controls.play.pressed.emit()
	assert(host.speech.stream_paused)
	replay.seek(replay.queue[2][0])
	await create_timer(0.1).timeout
	assert(not host.speech.playing and host.speech.worker.is_empty())
	host.view.controls.play.pressed.emit()
	await wait_for_read("zh 重播。")
	host.view.controls.live.pressed.emit()
	assert(not replay.playing and host.speech.worker.is_empty())
	quit()
`)
  const run = spawnSync(godot, ['--headless','--path',app,'--script','check.gd','--','--project='+project],
    {env,encoding:'utf8',timeout:12000})
  assert.equal(run.status, 0, run.stdout + run.stderr)
  assert.equal(readFileSync(join(home, 'read'), 'utf8'), 'zh Codex 发现了一个 API 兼容性问题。\nen The tests passed.\nen First replay line.\nzh 重播。\n')
})
