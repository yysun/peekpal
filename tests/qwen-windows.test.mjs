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
emit = Mock()
cpu = Mock(side_effect=[b'first', InterruptedError(), b'second', ValueError('bad audio')])
cuda = Mock(return_value=b'retried')
factory = Mock(return_value=cuda)
say = prefer(lambda: cpu, factory)
assert say(1, current, emit) == b'first'
try:
    say(2, current, emit)
    raise AssertionError('lost cancellation')
except InterruptedError:
    pass
assert say(3, current, emit) == b'second'
factory.assert_not_called()
assert say(4, current, emit) == b'retried'
cuda.assert_called_once_with(4, current, emit)
assert say(5, current, emit) == b'retried'
factory.assert_called_once_with()
assert cpu.call_count == 4
assert prefer(Mock(side_effect=ImportError()), factory) is cuda
cuda.side_effect = RuntimeError('CUDA failed')
try:
    say(6, current, emit)
    raise AssertionError('lost CUDA error')
except RuntimeError:
    pass
assert cuda.call_count == 3
def partial(job, stale, send):
    send(b'prefix')
    raise ValueError('decoder failed')
retry = Mock()
say = prefer(lambda: partial, lambda: retry)
try:
    say(7, current, emit)
    raise AssertionError('replayed partial line')
except ValueError:
    pass
emit.assert_called_once_with(b'prefix')
retry.assert_not_called()
say(8, current, emit)
retry.assert_called_once_with(8, current, emit)
`, join(import.meta.dirname, '../app/scripts/qwen_windows.py')], {encoding:'utf8', windowsHide:true})
  assert.equal(result.status, 0, result.stderr)
})

test('Qwen streams each frame once, including short lines and the final partial chunk', {
  skip: spawnSync(python, ['--version']).status !== 0
}, () => {
  const result = spawnSync(python, ['-I', '-c', `
import runpy, sys
from types import SimpleNamespace
from unittest.mock import MagicMock
worker = runpy.run_path(sys.argv[1])
generator = worker['generator']
generator.__globals__.update(pcm=lambda samples, rate: samples, monotonic=lambda: 0, SAMPLES=1)
class Batch(list):
    def __getitem__(self, key):
        if isinstance(key, tuple):
            return self
        return super().__getitem__(key)
    def __eq__(self, token):
        return SimpleNamespace(any=lambda: token in self)
sys.modules['torch'] = SimpleNamespace(cat=lambda frames, dim: Batch(frames))
model = MagicMock()
talker = model.model.talker
talker.config.codec_eos_token_id = -1
def decode(items):
    batch = items[0]['audio_codes']
    assert len(batch) <= 25 + 12
    return [list(batch)], 24000
model.model.speech_tokenizer.decode = decode
def synthesize(**kwargs):
    hook = talker.register_forward_hook.call_args.args[0]
    for frame in [None, *expected, -1]:
        hook(None, (), SimpleNamespace(hidden_states=(None, frame)))
        if frame == 4:
            assert received == expected[:5]
    return [expected], 24000
model.generate_custom_voice = synthesize
say = generator(model)
for size in (3, 4, 5, 12, 14, 60, 63):
    expected, received = list(range(size)), []
    say(dict(text='Hello', language='en'), lambda: False, received.extend)
    assert received == expected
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
	# Cancel after the first 0.4 s of audio, while synthesis is still running.
	while voice.saying and audio.size() < 19200:
		await process_frame
	if audio.size() != 19200 or ended:
		quit(6)
		return
	voice.cancel()
	for sample in [["The tests passed and the update is ready for review.", "en", "ryan"], ["语音已就绪。", "zh", "vivian"]]:
		audio.clear()
		ended = false
		var played := false
		var start := Time.get_ticks_msec()
		var first := -1
		var playback := -1
		voice.speak(sample[0], sample[1], sample[2])
		while voice.saying:
			await process_frame
			if first < 0 and not audio.is_empty(): first = Time.get_ticks_msec() - start
			if not played and voice.played > 0: playback = Time.get_ticks_msec() - start
			played = played or voice.played > 0
		var peak := 0
		for i in range(0, audio.size() - 1, 2):
			peak = maxi(peak, absi(audio.decode_s16(i)))
		print(sample[1], " frames=", audio.size()/2, " peak=", peak, " first_ms=", first, " playback_ms=", playback)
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
