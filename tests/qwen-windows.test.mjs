// Exercise local voice workers and desktop playback with isolated Godot fixtures.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawn, spawnSync } from 'node:child_process'
import { once } from 'node:events'
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join } from 'node:path'
import { godot, install } from './app.js'

const python = process.platform === 'win32' ? 'python' : 'python3'
test('Windows viewers share one model across reconnects with separate cancellation and audio', {
  skip: process.platform !== 'win32' || spawnSync(python, ['--version']).status !== 0
}, () => {
  const result = spawnSync(python, ['-I', '-c', `
import json, runpy, struct, subprocess, sys, time
from pathlib import Path
from tempfile import TemporaryDirectory
from multiprocessing.connection import Client
worker = runpy.run_path(sys.argv[1])
with TemporaryDirectory() as folder:
    address, key = worker["endpoint"](Path(folder))
    assert worker["endpoint"](Path(folder), "kokoro")[0] != address
    program = """
import runpy, sys, time
from pathlib import Path
w = runpy.run_path(sys.argv[1])
w['shared'].GRACE = 1
def load():
    count = 0
    def generate(job, stale, emit):
        nonlocal count
        count += 1
        emit((str(count) + job['text']).encode())
        if job['text'] == 'cancel':
            while not stale(): time.sleep(0.01)
    return generate
w['server'](*w['endpoint'](Path(sys.argv[2])), load)
"""
    child = subprocess.Popen([sys.executable, '-I', '-c', program, sys.argv[1], folder])
    try:
        def connect():
            for _ in range(100):
                try:
                    link = Client(address, family="AF_PIPE", authkey=key)
                    assert link.recv_bytes() == struct.pack("<III", 0, 4, 24000)
                    return link
                except FileNotFoundError:
                    time.sleep(0.02)
            raise AssertionError("no server")
        def send(link, text, line=1, status=False):
            link.send_bytes(json.dumps(dict(id=line, language='en', text=text, status=status)).encode())
        def expect(link, text, line=1):
            assert link.poll(3)
            assert link.recv_bytes() == worker['shared'].frame(line, text.encode())
        with connect() as a, connect() as b:
            send(a, 'cancel')
            expect(a, '1cancel')
            send(b, 'Claude', status=True)
            assert b.poll(3) and b.recv_bytes() == struct.pack('<II', 1, worker['shared'].QUEUED)
            assert not b.poll(0.05)
            send(a, '', 0)
            assert b.poll(3) and b.recv_bytes() == struct.pack('<II', 1, worker['shared'].SYNTHESIZING)
            expect(b, '2Claude')
            expect(b, '')
            assert not a.poll(0.05)
        # Reconnect through the same stdio bridge Godot starts.
        bridge = """
import sys, runpy
from pathlib import Path
w = runpy.run_path(sys.argv[1])
w['bridge'](*w['endpoint'](Path(sys.argv[2])), sys.stdin.buffer, sys.stdout.buffer)
"""
        with subprocess.Popen([sys.executable, '-I', '-c', bridge, sys.argv[1], folder],
                              stdin=subprocess.PIPE, stdout=subprocess.PIPE) as c:
            try:
                assert c.stdout.read(12) == struct.pack("<III", 0, 4, 24000)
                c.stdin.write(b'{"id":1,"text":"Codex","language":"en"}\\n')
                c.stdin.flush()
                assert c.stdout.read(22) == worker['shared'].frame(1, b'3Codex') + worker['shared'].frame(1)
                c.stdin.close()
                assert c.wait(timeout=3) == 0
            finally:
                if c.poll() is None: c.kill()
        assert child.wait(timeout=5) == 0
    finally:
        if child.poll() is None:
            child.kill()
            child.wait()
`, join(import.meta.dirname, '../app/scripts/qwen_windows.py')], { encoding:'utf8', timeout:15000, windowsHide:true })
  assert.equal(result.status, 0, result.stderr)
})

test('Windows watchdog releases the same pipe after a native load or synthesis hang', {
  skip: process.platform !== 'win32' || spawnSync(python, ['--version']).status !== 0
}, () => {
  const result = spawnSync(python, ['-I', '-c', `
import json, runpy, struct, subprocess, sys, time
from multiprocessing.connection import Client
from pathlib import Path
from tempfile import TemporaryDirectory
w = runpy.run_path(sys.argv[1])
program = """
import ctypes, runpy, sys
from pathlib import Path
w = runpy.run_path(sys.argv[1])
w['shared'].LOAD_TIMEOUT = w['shared'].SYNTHESIS_TIMEOUT = w['shared'].GRACE = 1
def stall():
    assert sys.stdin.buffer.read(1) == b'!'  # The parent has seen the connection or status.
    ctypes.PyDLL('kernel32').Sleep(15000)  # Holds the GIL, unlike time.sleep.
def load():
    if sys.argv[3] == 'load': stall()
    def say(job, stale, emit):
        if sys.argv[3] == 'speech': stall()
        emit(b'OK')
    return say
w['server'](*w['endpoint'](Path(sys.argv[2])), load)
"""
with TemporaryDirectory() as home:
    address, key = w['endpoint'](Path(home))
    for stage in ['load', 'speech', 'restart']:
        child = subprocess.Popen([sys.executable, '-I', '-c', program, sys.argv[1], home, stage], stdin=subprocess.PIPE)
        try:
            for _ in range(100):
                try:
                    link = Client(address, family='AF_PIPE', authkey=key)
                    break
                except FileNotFoundError:
                    time.sleep(0.02)
            else:
                raise AssertionError('pipe unavailable')
            with link:
                if stage != 'load':
                    assert link.poll(3) and link.recv_bytes() == struct.pack('<III', 0, 4, 24000)
                    link.send_bytes(json.dumps(dict(id=2, text='Speak', language='en', status=True)).encode())
                    for flag in [w['shared'].QUEUED, w['shared'].SYNTHESIZING]:
                        assert link.poll(3) and link.recv_bytes() == struct.pack('<II', 2, flag)
                    if stage == 'restart':
                        assert link.poll(3) and link.recv_bytes() == w['shared'].frame(2, b'OK')
                        assert link.recv_bytes() == w['shared'].frame(2)
                if stage != 'restart':
                    child.stdin.write(b'!')
                    child.stdin.flush()
            assert child.wait(timeout=5) == (0 if stage == 'restart' else 1)
        finally:
            child.stdin.close()
            if child.poll() is None:
                child.kill()
                child.wait()
`, join(import.meta.dirname, '../app/scripts/qwen_windows.py')], {encoding:'utf8', timeout:25000, windowsHide:true})
  assert.equal(result.status, 0, result.stderr)
  assert.doesNotMatch(result.stderr, /Traceback/)
})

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

test('Windows only offers Kokoro when both language models and dependencies are present', t => {
  const app = mkdtempSync(join(tmpdir(), 'peekpal-voice-'))
  t.after(() => rmSync(app, {recursive:true, force:true, maxRetries:5}))
  install(app)
  const home = join(app, 'kokoro')
  for (const path of ['venv/Scripts/python.exe', 'venv/Lib/site-packages/sherpa_onnx/__init__.py', 'venv/Lib/site-packages/numpy/__init__.py']) {
    mkdirSync(join(home, path, '..'), {recursive:true})
    writeFileSync(join(home, path), '')
  }
  for (const folder of ['english', 'model']) {
    mkdirSync(join(home, folder, 'espeak-ng-data'), {recursive:true})
    for (const path of ['model.int8.onnx', 'tokens.txt', 'voices.bin', 'lexicon-us-en.txt', 'lexicon-zh.txt'])
      writeFileSync(join(home, folder, path), '')
  }
  writeFileSync(join(app, 'check.gd'), `extends SceneTree
func _initialize():
	var voice = preload("res://common/served_voice.gd").new("kokoro")
	voice.windows = true
	voice.installation = ProjectSettings.globalize_path("res://kokoro")
	voice.python = voice.installation.path_join("venv/Scripts/python.exe")
	for name in ["", "model/voices.bin", "english/lexicon-zh.txt", "venv/Lib/site-packages/numpy/__init__.py"]:
		var path = voice.installation.path_join(name)
		if name: assert(DirAccess.rename_absolute(path, path + ".old") == OK)
		voice.look("", null)
		assert(voice.available == name.is_empty())
		if name: assert(DirAccess.rename_absolute(path + ".old", path) == OK)
	voice.free()
	quit()
`)
  const run = spawnSync(godot, ['--headless', '--path', app, '--script', 'check.gd'],
    {timeout:15000, windowsHide:true, encoding:'utf8'})
  assert.equal(run.status, 0, run.stdout + run.stderr)
  assert.doesNotMatch(run.stderr, /SCRIPT ERROR/)
})

test('Qwen and Kokoro buffer uneven headlines and stream steady ones on both desktops', t => {
  const app = mkdtempSync(join(tmpdir(), 'peekpal-voice-'))
  t.after(() => rmSync(app, {recursive:true, force:true, maxRetries:5}))
  install(app)
  writeFileSync(join(app, 'check.gd'), `extends SceneTree
class Voice extends "res://common/served_voice.gd":
	func poll_windows(_delta: float) -> void: pass
	func connect_up(_delta: float) -> void: pass

func _initialize():
	run.call_deferred()

func run():
	var speech = preload("res://common/speech.gd").new()
	root.add_child(speech)
	speech.qwen.available = true
	speech.qwen.windows = true
	speech.wanted = "qwen"
	speech.live = true
	speech.qwen.saying = 1
	speech.qwen.spent = 15.0
	assert(speech.reading())
	speech.qwen.windows = false
	speech.qwen.phase = speech.qwen.QUEUED
	speech.qwen.spent = 95.0
	speech.qwen.wait = 1.0
	speech.qwen.on = true
	speech.qwen._process(0.01)
	assert(speech.reading() and speech.qwen.saying == 1)
	speech.qwen.on = false
	speech.qwen.bytes = PackedByteArray([0,0,0,0,4,0,0,0,192,93,0,0])
	speech.qwen.unpack()
	assert(speech.qwen.loaded and speech.reading())
	assert(speech.qwen.spent == 0)
	speech.qwen.phase = 0
	speech.qwen.spent = 12.0
	assert(not speech.reading())
	for flag in [speech.qwen.QUEUED, speech.qwen.SYNTHESIZING]:
		speech.qwen.bytes.resize(8)
		speech.qwen.bytes.encode_u32(0, 1)
		speech.qwen.bytes.encode_u32(4, flag)
		speech.qwen.unpack()
		assert(speech.qwen.phase == flag and speech.qwen.spent == 0)
		speech.qwen.spent = 15.0
		assert(speech.reading())
	speech.qwen.bytes = PackedByteArray([1,0,0,0,2,0,0,0,1,2])
	speech.qwen.unpack()
	assert(speech.qwen.phase == 0 and speech.reading())
	speech.free()
	for windows in [false, true]:
		for engine in ["qwen", "kokoro", "cosyvoice"]:
			check_player(windows, engine)
	quit()

func mac_pair(voice, at: int):
	if voice.windows: return
	voice.sound.resize(38400)
	voice.play_buffered(at)
	assert(not voice.started)

func check_player(windows: bool, engine: String):
	var session = preload("res://common/session.gd").new()
	var voice := Voice.new(engine)
	voice.windows = windows
	var first_bytes := 46080 if windows else 57600
	var deadline := 864 if windows else 1080
	voice.available = true
	root.add_child(voice)
	session.narration.connect(func(text): voice.speak(text, "en", "ryan"))
	if not windows and engine == "qwen":
		voice.faster_playback = true
		# An observed stall, a one-ms miss on each clock and a coalesced read.
		for trace in [[[400,183],[800,358],[1200,749],[1600,2181]],
				[[800,500],[1200,861]], [[800,800],[1200,1081]], [[1200,500]]]:
			voice.speak("Checking delivery.", "en", "ryan")
			for batch in trace:
				voice.sound.resize(batch[0] * 48)
				voice.play_buffered(voice.submitted_at + batch[1])
				assert(not voice.started)
			voice.cancel()
		voice.faster_playback = false
	for agent in ["codex", "claude"]:
		var update := {"app":agent, "turn":"fast", "text":"Comparing both recordings."}
		assert(not voice.faster_playback)
		session.dispatch({"state":"watching", "count":1, "events":[{"event":"progress", "data":update}]})
		voice.faster_playback = true
		mac_pair(voice, voice.submitted_at + 720)
		for batch in ([1, 2] if windows else [1]):
			voice.sound.resize(first_bytes * batch)
			voice.play_buffered(voice.submitted_at + deadline * batch)
			assert(not voice.started and not voice.relay_ready)
		voice.cancel()
		update.text = "Checking both recordings."
		session.dispatch({"state":"watching", "count":1, "events":[{"event":"progress", "data":update}]})
		assert(voice.job.text == update.text)
		voice.faster_playback = false
		voice.sound.resize(19200)
		voice.play_buffered(voice.requested_at + 400)
		assert(not voice.started)
		mac_pair(voice, voice.submitted_at + 720)
		voice.sound.resize(first_bytes - 2)
		voice.play_buffered(voice.submitted_at + deadline - 1)
		assert(not voice.started)
		voice.sound.resize(first_bytes)
		voice.hold(true)
		voice._process(0.01)
		assert(not voice.started)
		voice.hold(false)
		voice.play_buffered(voice.submitted_at + deadline)
		assert(voice.started == (engine == "qwen"))
		assert(not voice.relay_ready)
		voice.sound.resize(138240)
		voice.play_buffered(voice.requested_at + 2200)
		assert(voice.started and voice.relay_ready)
		voice.cancel()
		voice.faster_playback = true
		voice.speak("A slower replacement.", "en", "ryan")
		voice.sound.resize(first_bytes)
		for elapsed in ([865, 900, 901] if windows else [1081]):
			voice.play_buffered(voice.submitted_at + elapsed)
			assert(not voice.started and not voice.relay_ready)
		voice.sound.resize(92160)
		voice.play_buffered(voice.submitted_at + 1728)
		assert(voice.started == (windows and engine == "qwen"))
		assert(not voice.relay_ready)
		voice.speak("Too late to catch up.", "en", "ryan")
		voice.sound.resize(92160)
		voice.play_buffered(voice.submitted_at + 1729)
		assert(not voice.started and not voice.relay_ready)
		if engine == "qwen":
			voice.submitted_at -= 2000
			end_line(voice)
			assert(voice.last_line_slow)
			voice.speak("Cancelled during recovery.", "en", "ryan")
			mac_pair(voice, voice.submitted_at + 720)
			voice.sound.resize(first_bytes)
			voice.play_buffered(voice.submitted_at + deadline)
			assert(not voice.started)
			voice.sound.resize(92160)
			voice.play_buffered(voice.submitted_at + 1600)
			assert(not voice.started)
			voice.cancel()
			voice.speak("Still queued.", "en", "ryan")
		# A worker retry delivers status and the first audio in one read.
		voice.sound.clear()
		voice.reset_pace()
		voice.send(voice.job)
		voice.bytes.resize(16 + 19200)
		voice.bytes.encode_u32(0, voice.saying)
		voice.bytes.encode_u32(4, voice.SYNTHESIZING)
		voice.bytes.encode_u32(8, voice.saying)
		voice.bytes.encode_u32(12, 19200)
		var submitted := Time.get_ticks_msec() - 2100
		voice.submitted_at = submitted
		voice.unpack()
		assert(voice.submitted_at == submitted)
		assert(voice.sound.size() == 19200)
		mac_pair(voice, voice.requested_at + 720)
		voice.sound.resize(first_bytes)
		voice.play_buffered(voice.requested_at + deadline)
		assert(not voice.started)
		if engine == "qwen":
			voice.sound.resize(96000)
			end_line(voice)
			assert(voice.last_line_slow)
			voice.speak("This one arrives quickly.", "en", "ryan")
			mac_pair(voice, voice.submitted_at + 720)
			voice.sound.resize(first_bytes)
			voice.play_buffered(voice.submitted_at + deadline)
			assert(not voice.started)
			end_line(voice)
			assert(not voice.last_line_slow)
		voice.cancel()
		for slow in [true, false]:
			var data := {"app":agent, "turn":"one", "text":"The update is ready for review."}
			session.dispatch({"state":"watching", "count":1, "events":[{"event":"progress", "data":data}]})
			assert(voice.job.text == data.text)
			if slow: voice.submitted_at -= 5000
			mac_pair(voice, Time.get_ticks_msec())
			voice.sound.resize(maxi(2 * voice.rate, first_bytes))
			voice._process(0.01)
			assert(voice.started == (engine == "qwen" and not slow))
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
		# A slow start followed by two fast 960 ms batches. Neither the
		# first batch nor several reads of the same pipe burst prove speed.
		for uneven in [false, true]:
			var line := "A longer headline with enough text to need several more batches of audio."
			session.dispatch({"state":"watching", "count":1, "events":[{"event":"progress",
				"data":{"app":agent, "turn":"two", "text":line}}]})
			assert(voice.job.text == line)
			voice.sound.resize(46080)
			assert(not voice.can_stream(2133))
			voice.sound.resize(92160)
			assert(not voice.can_stream(3250 if uneven else 2967))
			assert(not voice.can_stream(3300))
			voice.sound.resize(138240)
			voice.requested_at = Time.get_ticks_msec() - 3767
			voice.submitted_at = voice.requested_at
			voice._process(0.01)
			assert(voice.started == (not uneven))
			voice.cancel()
		voice.speak("A new line after cancellation.", "en", "ryan")
		for batch in [1, 2, 3]:
			voice.sound.resize(46080 * batch)
			assert(not voice.can_stream(3800))
		voice.cancel()
		voice.faster_playback = false
	session.free()
	voice.free()

func end_line(voice):
	voice.bytes = PackedByteArray()
	voice.bytes.resize(8)
	voice.bytes.encode_u32(0, voice.saying)
	voice.unpack()
	assert(voice.complete)
`)
  const run = spawnSync(godot, ['--headless', '--path', app, '--script', 'check.gd'],
    {timeout:15000, windowsHide:true, encoding:'utf8'})
  assert.equal(run.status, 0, run.stdout + run.stderr)
  assert.doesNotMatch(run.stderr, /SCRIPT ERROR/)
})

// Opt in for each local model. A temporary voice home can hold test installations.
for (const engine of ['Qwen', 'Kokoro', 'CosyVoice']) test(`Windows ${engine} reads English and Mandarin through the Godot audio player`, {
  skip: process.platform !== 'win32' || process.env['PEEKPAL_TEST_' + engine.toUpperCase()] !== '1'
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
	voice = preload("res://common/served_voice.gd").new("${engine.toLowerCase()}")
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
	var english: String = {"qwen":"ryan", "kokoro":"af_heart", "cosyvoice":"english"}[voice.engine]
	var chinese: String = {"qwen":"vivian", "kokoro":"zf_001", "cosyvoice":"mandarin"}[voice.engine]
	voice.speak("Discard this." if voice.engine == "cosyvoice" else "Discard this before the next line starts. Skip this part, too.", "en", english)
	# Qwen starts with 0.4 s, Kokoro generates a clause at a time.
	while voice.saying and audio.size() < (19200 if voice.engine == "qwen" else 1):
		await process_frame
	if audio.is_empty() or (voice.engine == "qwen" and (audio.size() != 19200 or ended)):
		quit(6)
		return
	voice.cancel()
	var samples := [["The tests passed and the update is ready for review, including the changes we made to the settings panel and the new keyboard shortcuts.", "en", english], ["语音已就绪。", "zh", chinese]]
	if voice.engine == "cosyvoice":
		samples = [["Tests passed.", "en", english], ["语音已就绪。", "zh", chinese], ["代码改好啦，侬看一看。", "zh", "shanghai"]]
	for sample in samples:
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
    '--voice-home=' + (process.env.PEEKPAL_TEST_VOICE_HOME || join(homedir(), '.local/share/peekpal')).replaceAll('\\', '/')],
    {timeout:210000, windowsHide:true, encoding:'utf8'})
  const log = result.stdout + result.stderr
  assert.equal(result.status, 0, log)
  assert.match(log, /worker stopped/)
  assert.doesNotMatch(log, /SCRIPT ERROR/)
  console.log(result.stdout)
})
