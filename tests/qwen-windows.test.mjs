import test from 'node:test'
import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join } from 'node:path'
import { godot, install } from './app.js'

const python = process.platform === 'win32' ? 'python' : 'python3'
test('Windows Qwen prefers CPU, preserves cancellation and retries once on CUDA', {
  skip: spawnSync(python, ['--version']).status !== 0
}, () => {
  const result = spawnSync(python, ['-I', '-c', `
import runpy, sys
from unittest.mock import Mock
prefer = runpy.run_path(sys.argv[1])['prefer_cpu']
current = lambda: False
cpu = Mock(side_effect=[b'first', InterruptedError(), b'second', ValueError('bad audio')])
cuda = Mock(return_value=b'retried')
factory = Mock(return_value=cuda)
say = prefer(lambda: cpu, factory)
assert say(1, current) == b'first'
try:
    say(2, current)
    raise AssertionError('lost cancellation')
except InterruptedError:
    pass
assert say(3, current) == b'second'
factory.assert_not_called()
assert say(4, current) == b'retried'
cuda.assert_called_once_with(4, current)
assert say(5, current) == b'retried'
factory.assert_called_once_with()
assert cpu.call_count == 4
assert prefer(Mock(side_effect=ImportError()), factory) is cuda
cuda.side_effect = RuntimeError('CUDA failed')
try:
    say(6, current)
    raise AssertionError('lost CUDA error')
except RuntimeError:
    pass
assert cuda.call_count == 3
`, join(import.meta.dirname, '../app/scripts/qwen_windows.py')], {encoding:'utf8', windowsHide:true})
  assert.equal(result.status, 0, result.stderr)
})

// Opt in: this exercises the installed Qwen model with the available backend.
test('Windows Qwen reads English and Mandarin through the Godot audio player', {
  skip: process.platform !== 'win32' || process.env.PEEKPAL_TEST_QWEN !== '1'
}, t => {
  const app = mkdtempSync(join(tmpdir(), 'peekpal-voice-'))
  t.after(() => rmSync(app, {recursive:true, force:true, maxRetries:5}))
  install(app)
  writeFileSync(join(app, 'check.gd'), `extends SceneTree
var voice
var audio := PackedByteArray()
var ended := false

func _initialize():
	run.call_deferred()

func run():
	voice = preload("res://common/served_voice.gd").new("qwen")
	root.add_child(voice)
	voice.look("", null)
	if not voice.available:
		quit(2)
		return
	voice.line_sound.connect(func(chunk): audio.append_array(chunk))
	voice.line_ended.connect(func(): ended = true)
	voice.open()
	while not voice.loaded and voice.available:
		await process_frame
	if not voice.loaded:
		quit(5)
		return
	voice.speak("Discard this before the next line starts.", "en", "ryan")
	await create_timer(0.25).timeout
	voice.cancel()
	for sample in [["The voice is ready.", "en", "ryan"], ["语音已就绪。", "zh", "vivian"]]:
		audio.clear()
		ended = false
		var played := false
		voice.speak(sample[0], sample[1], sample[2])
		while voice.saying:
			await process_frame
			played = played or voice.played > 0
		var peak := 0
		for i in range(0, audio.size() - 1, 2):
			peak = maxi(peak, absi(audio.decode_s16(i)))
		print(sample[1], " frames=", audio.size()/2, " peak=", peak, " played=", played)
		if not played or not ended or voice.rate != 24000 or audio.size() < 12000 or peak < 100:
			quit(3)
			return
	var pid: int = voice.starter.pid
	voice.close()
	for i in 100:
		if not OS.is_process_running(pid):
			print("worker stopped")
			quit()
			return
		await create_timer(0.05).timeout
	quit(4)
`)
  const result = spawnSync(godot, ['--headless', '--path', app, '--script', 'check.gd', '--',
    '--voice-home=' + join(homedir(), '.local/share/peekpal').replaceAll('\\', '/')],
    {timeout:210000, windowsHide:true, encoding:'utf8'})
  const log = result.stdout + result.stderr
  assert.equal(result.status, 0, log)
  assert.match(log, /worker stopped/)
  assert.doesNotMatch(log, /SCRIPT ERROR/)
  console.log(result.stdout)
})
