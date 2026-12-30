import test from 'node:test'
import assert from 'node:assert/strict'
import { spawn, spawnSync } from 'node:child_process'
import { once } from 'node:events'
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join } from 'node:path'
import { godot, install } from './app.js'

const python = process.platform === 'win32' ? 'python' : 'python3'
test('Windows Qwen selects 1.7B CUDA, restores the previous installation and preserves cancellation', {
  skip: spawnSync(python, ['--version']).status !== 0
}, () => {
  const result = spawnSync(python, ['-I', '-c', `
import runpy, sys
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import Mock
worker = runpy.run_path(sys.argv[1])
prefer = worker['prefer']
load = worker['load_installed']
gpu, host = Mock(), Mock()
load.__globals__.update(load_cuda=gpu, load_cpu=host)
with TemporaryDirectory() as temp:
    home = Path(temp)
    large = home / 'model-1.7b'
    (large / 'speech_tokenizer').mkdir(parents=True)
    (large / 'config.json').touch()
    (large / 'model.safetensors').touch()
    load(home)
    gpu.assert_called_once_with(home / 'model')
    (large / 'speech_tokenizer/model.safetensors').touch()
    load(home)
    gpu.assert_called_with(large)
    (home / 'openvino/model').mkdir(parents=True)
    gpu.reset_mock()
    load(home)
    gpu.assert_called_once_with(large)
    host.assert_not_called()
    disabled = large.rename(home / 'model-1.7b.off')
    load(home)
    host.assert_called_once_with(home / 'openvino/model')
    disabled.rename(large)
    gpu.side_effect = RuntimeError('out of memory')
    load(home)
    assert gpu.call_count == 2 and host.call_count == 2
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

# A failed CUDA graph retries only the current frame, then stays disabled.
predictor = Mock()
standard = predictor.generate
frame = Mock(shape=(1, 2, 1024))
predict = Mock(side_effect=['fast', RuntimeError('replay failed')])
config = dict(max_new_tokens=15, do_sample=True, top_k=50, top_p=1.0, temperature=0.9)
worker['install_predictor'](predictor, predict)
assert predictor.generate(frame, **config) == 'fast'
predictor.generate(frame, **dict(config, top_k=20))
assert predict.call_count == 1 and standard.call_count == 1
predictor.generate(frame, **config)
standard.assert_called_with(inputs_embeds=frame, **config)
assert predictor.generate is standard
`, join(import.meta.dirname, '../app/scripts/qwen_windows.py')], {encoding:'utf8', windowsHide:true})
  assert.equal(result.status, 0, result.stderr)
})

test('Windows Qwen skips missing speakers without switching backends or substituting on CPU', {
  skip: spawnSync(python, ['--version']).status !== 0, timeout: 10000
}, async t => {
  // Send the selected backend and voice as the audio so the pipe proves which model ran.
  const child = spawn(python, ['-I', '-c', `
import runpy, sys
from unittest.mock import MagicMock
worker = runpy.run_path(sys.argv[1])
sys.modules["torch"] = MagicMock()
generator = worker["generator"]
generator.__globals__["pcm"] = lambda audio, rate: audio
def backend(name, speakers):
    model = MagicMock()
    model.get_supported_speakers.return_value = speakers
    def synthesize(text, speaker, **kwargs):
        if name == "gpu" and text == "fail": raise RuntimeError()
        return [(name + " " + speaker).encode()], 24000
    model.generate_custom_voice = synthesize
    return generator(model)
def load():
    return worker["prefer"](lambda: backend("gpu", ["serena"]), lambda: backend("cpu", ["eric"]))
worker["serve"](sys.stdin.buffer, sys.stdout.buffer, load)
`, join(import.meta.dirname, '../app/scripts/qwen_windows.py')], { windowsHide:true, stdio:['pipe', 'pipe', 'inherit'] })
  t.after(() => child.kill())
  const exited = once(child, 'exit'), output = child.stdout[Symbol.asyncIterator]()
  let pending = Buffer.alloc(0)
  async function frame(id, data = '') {
    const expected = Buffer.alloc(8 + data.length)
    expected.writeUInt32LE(id)
    expected.writeUInt32LE(data.length, 4)
    Buffer.from(data).copy(expected, 8)
    while (pending.length < expected.length) {
      const { value, done } = await output.next()
      assert(!done, 'worker stopped before the next frame')
      pending = Buffer.concat([pending, value])
    }
    assert.deepEqual(pending.subarray(0, expected.length), expected)
    pending = pending.subarray(expected.length)
  }
  const rate = Buffer.alloc(4)
  rate.writeUInt32LE(24000)
  await frame(0, rate)
  for (const [id, voice, expected, text = 'hello', language = 'en'] of [
    [1, 'eric'], [2, 'eric'], [3, 'eric'], [4, 'serena', 'gpu serena'],
    [5, 'serena', '', 'fail'], [6, 'serena'], [7, 'eric', 'cpu eric', '你好', 'zh'],
    [8, '', 'cpu ryan'], [9, '', 'cpu vivian', '你好', 'zh'],
  ]) {
    child.stdin.write(JSON.stringify({ id, voice, text, language }) + '\n')
    if (expected) await frame(id, expected)
    await frame(id)
  }
  child.stdin.end()
  assert.equal((await exited)[0], 0)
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
generator.__globals__.update(pcm=lambda samples, rate: samples, SAMPLES=1)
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

test('Windows Qwen buffers slow headlines and streams fast ones from both agents', t => {
  const app = mkdtempSync(join(tmpdir(), 'peekpal-voice-'))
  t.after(() => rmSync(app, {recursive:true, force:true, maxRetries:5}))
  install(app)
  writeFileSync(join(app, 'check.gd'), `extends SceneTree
class Voice extends "res://common/served_voice.gd":
	func poll_windows(_delta: float) -> void: pass

func _initialize():
	run.call_deferred()

func run():
	var session = preload("res://common/session.gd").new()
	var voice := Voice.new("qwen")
	voice.windows = true
	voice.available = true
	root.add_child(voice)
	session.narration.connect(func(text): voice.speak(text, "en", "ryan"))
	for agent in ["codex", "claude"]:
		for slow in [true, false]:
			var data := {"app":agent, "turn":"one", "text":"The update is ready for review."}
			session.dispatch({"state":"watching", "count":1, "events":[{"event":"progress", "data":data}]})
			assert(voice.job.text == data.text)
			voice.sound.resize(2 * voice.rate)
			voice._process(0.01)
			assert(not voice.started)
			voice.sound.resize(6 * voice.rate)
			assert(not voice.can_stream(3000))
			voice.sound.resize(8 * voice.rate)
			assert(voice.can_stream(4000))
			voice.job.text = "A long message. ".repeat(17)
			assert(not voice.can_stream(4800))
			voice.sound.resize(16 * voice.rate)
			assert(voice.can_stream(9600))
			voice.sound.resize(6 * voice.rate)
			if slow: voice.requested_at -= 5000
			voice._process(0.01)
			assert(voice.started == (not slow))
			voice.complete = true
			voice._process(0.01)
			assert(voice.started)
			voice.cancel()
	session.free()
	quit()
`)
  const run = spawnSync(godot, ['--headless', '--path', app, '--script', 'check.gd'],
    {timeout:15000, windowsHide:true, encoding:'utf8'})
  assert.equal(run.status, 0, run.stdout + run.stderr)
  assert.doesNotMatch(run.stderr, /SCRIPT ERROR/)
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
	for sample in [["The tests passed and the update is ready for review, including the changes we made to the settings panel and the new keyboard shortcuts.", "en", "ryan"], ["语音已就绪。", "zh", "vivian"]]:
		audio.clear()
		ended = false
		var played := false
		var start := Time.get_ticks_msec()
		var first := -1
		var playback := -1
		var skips := 0
		voice.speak(sample[0], sample[1], sample[2])
		while voice.saying:
			await process_frame
			if first < 0 and not audio.is_empty(): first = Time.get_ticks_msec() - start
			if not played and voice.played > 0: playback = Time.get_ticks_msec() - start
			played = played or voice.played > 0
			if voice.started and (not ended or voice.played < audio.size()):
				skips = voice.get_stream_playback().get_skips()
		var peak := 0
		for i in range(0, audio.size() - 1, 2):
			peak = maxi(peak, absi(audio.decode_s16(i)))
		print(sample[1], " frames=", audio.size()/2, " peak=", peak, " first_ms=", first, " playback_ms=", playback, " skips=", skips)
		if skips or not played or not ended or voice.rate != 24000 or audio.size() < 12000 or peak < 100:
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
