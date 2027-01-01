// The real voice server with a stand-in voice. Windows are plain sockets here; speech.test.mjs has the real ones.
import test from 'node:test'
import assert from 'node:assert/strict'
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, statSync } from 'node:fs'
import { spawn, spawnSync } from 'node:child_process'
import { once } from 'node:events'
import { connect } from 'node:net'
import { join } from 'node:path'
import { setTimeout as sleep } from 'node:timers/promises'

const skip = process.platform !== 'darwin' || spawnSync('python3', ['--version']).status !== 0
const server = join(import.meta.dirname, '../app/scripts/voice_server.py')
const FAILED = 0xffffffff
const load = `
import importlib.util, json, sys, time
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("voice_server", ${JSON.stringify(server)})
v = importlib.util.module_from_spec(spec); spec.loader.exec_module(v)
`
const python = process.platform === 'win32' ? 'python' : 'python3'
test('CosyVoice caches each dialect separately and passes the headline through as text', {
  skip: spawnSync(python, ['--version']).status !== 0
}, () => {
  const result = spawnSync(python, ['-I', '-c', load + `
from unittest.mock import Mock
sys.modules["numpy"] = Mock()
voice = v.CosyVoiceWu.__new__(v.CosyVoiceWu)
voice.model, voice.reference, voice.wu_reference, voice.cached = Mock(), "mandarin.wav", "wu.wav", set()
voice.model.inference_zero_shot.side_effect = lambda *a, **kw: iter(())
voice.model.inference_cross_lingual.side_effect = lambda *a, **kw: iter(())
for dialect in ["shanghai", "mandarin", ""]:
    list(voice.speak("完成了。", "zh", dialect))
    call = voice.model.inference_zero_shot.call_args
    wu = dialect != "mandarin"
    assert call.args == ("完成了。", voice.shanghai if wu else voice.mandarin, "wu.wav" if wu else "mandarin.wav")
    assert call.kwargs["zero_shot_spk_id"] == (dialect or "shanghai")
list(voice.speak("Done.", "en", ""))
assert voice.model.inference_cross_lingual.call_args.args == ("Done.", "mandarin.wav")
assert voice.model.add_zero_shot_spk.call_count == 2
assert not list(voice.speak("Done.", "en", "shanghai"))
assert voice.model.inference_zero_shot.call_count == 3
assert voice.model.inference_cross_lingual.call_count == 1
headline = "改是改好了，不过测试还勿曾跑过"
generate = voice.model.inference_zero_shot
generate.reset_mock()
list(voice.speak(headline, "zh", "shanghai"))
assert generate.call_count == 1 and generate.call_args.args[0] == headline
assert not generate.call_args.kwargs["stream"]
generate.reset_mock()
list(voice.speak(headline * 2, "zh", "shanghai"))
assert generate.call_count > 1 and all(c.kwargs["stream"] for c in generate.call_args_list)
`], { encoding:'utf8', windowsHide:true })
  assert.equal(result.status, 0, result.stderr)
})

const stand = load + `
v.GRACE, v.LOOK = 1, 0.2
class Voice:
    rate = 24000
    def __init__(self):
        open(sys.argv[2], "a").write("load\\n"); time.sleep(0.5)
    def speak(self, text, language, voice):
        if text == "broken": raise RuntimeError("no")
        if text == "voice": text = voice or "none"
        if text == "huge": yield b"h" * 5_000_000; return
        for i in range(200 if text == "long" else 2):
            yield text.encode().ljust(1000, b"."); time.sleep(0.02)
v.serve(Voice, sys.argv[1])
`

function place(t, script = stand) {
  const root = mkdtempSync('/tmp/peekpal-test-') // A socket path must be short.
  t.after(() => rmSync(root, { recursive: true, force: true }))
  const path = join(root, 'own', 'voice.sock'), notes = join(root, 'notes')
  const start = (stdio = 'ignore') => { const child = spawn('python3', ['-c', script, path, notes], { stdio }); t.after(() => child.kill('SIGKILL')); return child }
  return { root, path, start, loads: () => readFileSync(notes, 'utf8') }
}

async function window(path) {
  let link
  for (let i = 0; ; i++) {
    link = connect(path)
    try { await once(link, 'connect'); break } catch (e) { if (i > 100) throw e; await sleep(30) }
  }
  const frames = []
  let rest = Buffer.alloc(0)
  link.on('error', () => {}).on('data', data => {
    rest = Buffer.concat([rest, data])
    while (rest.length >= 8) {
      const id = rest.readUInt32LE(0), count = rest.readUInt32LE(4), size = count === FAILED ? 0 : count
      if (rest.length < 8 + size) break
      frames.push({ id, count, text: rest.subarray(8, 8 + Math.min(size, 12)).toString().replace(/\.+$/, '') })
      rest = rest.subarray(8 + size)
    }
  })
  const until = async what => { for (let i = 0; i < 250; i++) { if (frames.some(what)) return; await sleep(20) } assert.fail('waited too long: ' + JSON.stringify(frames.slice(-3))) }
  return { link, frames, until, say: (id, text, voice, language = 'en') => link.write(JSON.stringify({ id, language, voice, text }) + '\n'),
    ended: id => until(f => f.id === id && f.count === 0) }
}

test('Kokoro and Qwen end missing speakers silently and keep the next voice intact', { skip }, async t => {
  // Keep the real generators and socket framing. Record the speaker at the model boundary.
  const { path, start, loads } = place(t, load + `
from types import SimpleNamespace
from unittest.mock import MagicMock
v.GRACE, v.LOOK = 1, 0.2
sys.modules["numpy"] = MagicMock()
sys.modules["sherpa_onnx"] = SimpleNamespace(GenerationConfig=SimpleNamespace)
def record(speaker):
    with open(sys.argv[2], "a") as log:
        print(speaker, file=log)
    return []
kokoro = object.__new__(v.Kokoro)
kokoro.known = {"ok": "OK"}
kokoro.speakers = {"en": {"am_michael": 0}, "zh": {"zm_009": 7}}
model = SimpleNamespace(generate=lambda text, how: SimpleNamespace(samples=record(how.sid)))
kokoro.voices = {"en": model, "zh": model}
qwen = object.__new__(v.Qwen)
qwen.speakers = {"serena": 0}
qwen.model = SimpleNamespace(generate_custom_voice=lambda speaker, **kwargs: record(speaker))
class Voice:
    rate = 24000
    def speak(self, text, language, voice):
        reader = kokoro if text == "ok" else qwen
        return reader.speak(text, language, voice)
v.serve(Voice, sys.argv[1])
`)
  const child = start(), a = await window(path)
  for (const [id, text, voice, language] of [
    [1, 'ok', 'zm_009', 'en'], [2, 'ok', 'am_michael', 'zh'], [3, '好', 'dylan', 'zh'],
    [4, 'ok', 'am_michael'], [5, 'ok', 'zm_009', 'zh'], [6, '好', 'serena', 'zh'],
    [7, 'ok', ''], [8, 'Ready.'], [9, '好', '', 'zh'],
  ]) {
    a.say(id, text, voice, language)
    await a.ended(id)
    if (id <= 3) assert.deepEqual(a.frames.filter(f => f.id === id).map(f => f.count), [0])
  }
  assert.equal(loads(), '0\n7\nserena\n3\nryan\nvivian\n')
  const left = once(child, 'exit')
  a.link.destroy()
  assert.equal((await left)[0], 0)
})

test('one server, two windows, and each hears its own newest line', { skip }, async t => {
  const { path, start, loads } = place(t)
  const both = [start(), start()], codes = Promise.race(both.map(child => once(child, 'exit')))
  const a = await window(path), b = await window(path)
  a.say(1, 'early') // While the voice loads.
  assert.equal((await codes)[0], 3, 'the second start leaves')
  await a.ended(1)
  assert.equal(statSync(join(path, '..')).mode & 0o777, 0o700)
  a.say(2, 'one'); b.say(2, 'two')
  await Promise.all([a.ended(2), b.ended(2)])
  assert.deepEqual([...new Set(a.frames.filter(f => f.id && f.count).map(f => f.text))], ['early', 'one'])
  assert.deepEqual([...new Set(b.frames.filter(f => f.id && f.count).map(f => f.text))], ['two'])

  a.say(3, 'long'); await a.until(f => f.id === 3)
  a.say(4, 'newer'); await a.ended(4)
  assert(!a.frames.some(f => f.id === 3 && f.count === 0))
  assert(a.frames.findLastIndex(f => f.id === 3) < a.frames.findIndex(f => f.id === 4))
  a.say(5, 'long'); await a.until(f => f.id === 5)
  a.say(0, ''); await sleep(150)
  const heard = a.frames.length
  await sleep(150)
  assert.equal(a.frames.length, heard, 'an empty line cancels')

  a.say(6, 'broken'); await a.until(f => f.id === 6 && f.count === FAILED)
  a.say(7, 'fine'); await a.ended(7)
  a.say(10, 'voice', 'bella'); await a.ended(10)
  a.say(11, 'voice'); await a.ended(11)
  assert.deepEqual([10, 11].map(id => a.frames.find(f => f.id === id).text), ['bella', 'none'])

  b.link.pause(); b.say(8, 'huge'); await sleep(200)
  a.say(8, 'beside'); await a.ended(8)
  b.link.resume(); await b.ended(8)
  assert(b.frames.some(f => f.id === 8 && f.count === 5_000_000), 'a slow window still gets it whole')

  const kept = both.find(child => child.exitCode === null), left = once(kept, 'exit')
  a.link.destroy(); b.say(9, 'still here'); await b.ended(9)
  b.link.destroy()
  assert.equal((await left)[0], 0)
  assert(!existsSync(path))
  assert.equal(loads(), 'load\n')
})

test('a vanished socket file makes room for a new server', { skip }, async t => {
  const { path, start } = place(t)
  const old = start(), a = await window(path)
  await a.until(f => f.id === 0)
  rmSync(path); await sleep(600)
  const fresh = start(), b = await window(path)
  await b.until(f => f.id === 0)
  a.say(1, 'old'); b.say(1, 'new'); await Promise.all([a.ended(1), b.ended(1)])
  const gone = once(old, 'exit'); a.link.destroy(); await gone
  assert(existsSync(path), 'the old server leaves the new socket alone')
  assert.equal(fresh.exitCode, null)
  b.link.destroy()
})

test('a window that leaves before it is let in does no harm', { skip }, async t => {
  const { path, start } = place(t)
  const child = start(), a = await window(path)
  await a.until(f => f.id === 0)
  child.kill('SIGSTOP')
  const brief = connect(path)
  await once(brief, 'connect'); brief.destroy(); await sleep(100)
  child.kill('SIGCONT')
  a.say(1, 'still served'); await a.ended(1)
  const b = await window(path); await b.until(f => f.id === 0)
  const gone = once(child, 'exit'); a.link.destroy(); b.link.destroy()
  assert.equal((await gone)[0], 0)
})

test('a pipe of another program does not stay open in the server', { skip }, async t => {
  const { path, start } = place(t)
  const child = start(['ignore', 'ignore', 'ignore', 'ignore', 'pipe'])
  let open = true
  child.stdio[4].on('error', () => {}).on('close', () => { open = false }).resume()
  const a = await window(path)
  await a.until(f => f.id === 0)
  assert.equal(open, false, 'whoever reads that pipe would wait for the server to leave')
  a.say(1, 'fine'); await a.ended(1)
  const gone = once(child, 'exit'); a.link.destroy(); await gone
})

test('a folder that others can enter is refused', { skip }, async t => {
  const { path, start } = place(t)
  mkdirSync(join(path, '..')); chmodSync(join(path, '..'), 0o755)
  assert.equal((await once(start(), 'exit'))[0], 1)
  assert(!existsSync(path))
})

test('a line is split where the voice may pause', { skip }, () => {
  const lines = ['All 39 tests pass, and the settings page now fits.', 'Yes, it works. Version 1.2.3 is out: done', '好，Codex 发现了一个 API 问题，正在修改 host 文件。', 'Ok', '']
  const run = spawnSync('python3', ['-c', load + 'print(json.dumps([v.clauses(t) for t in json.loads(sys.argv[1])]))', JSON.stringify(lines)], { encoding: 'utf8' })
  assert.deepEqual(JSON.parse(run.stdout), [['All 39 tests pass,', 'and the settings page now fits.'], ['Yes, it works.', 'Version 1.2.3 is out:', 'done'],
    ['好，Codex 发现了一个 API 问题，', '正在修改 host 文件。'], ['Ok'], []])
})

test('Kokoro gets every number and word of an English line', { skip }, () => {
  const known = { scan: 'SCAN', of: 'OF', label: 'LABEl', work: 'WˈORk', tree: 'TRˈEi', "i'll": 'ILL', restore: 'RESTOɹ', test: 'TESt', box: 'BOks', retry: 'RETRi',
    stop: 'STOp', minus: 'MINUS', point: 'POINT', percent: 'PERCENT', git: 'GIt', hub: 'HUb', g: 'G', p: 'P', x: 'X' }
  for (const word of 'zero one two three four five eight eighteen twenty forty fifty hundred thousand first'.split(' ')) known[word] = word.toUpperCase()
  const says = {
    'Scan 18 of 20 labels.': 'SCAN EIGHTEEN OF TWENTY LABElz.',
    'I’ll test, 2,048': 'ILL TESt,TWO THOUSAND FORTY EIGHT',
    '0.35 1.2.3 -5 50% 21st 404': 'ZERO POINT THREE FIVE ONE POINT TWO POINT THREE MINUS FIVE FIFTY PERCENT TWENTY FIRST FOUR HUNDRED FOUR',
    'restored tested boxes retries stopped testing': 'RESTOɹd TEStᵻd BOksᵻz RETRiz STOpt TEStɪŋ',
    'worktrees GitHub GPX': 'WˈORkTRˌEiz GItHUb G P X',
    '🎉': '',
  }
  const run = spawnSync('python3', ['-c', load + 'known, lines = json.loads(sys.argv[1]); print(json.dumps([v.english(t, known) for t in lines]))', JSON.stringify([known, Object.keys(says)])], { encoding: 'utf8' })
  assert.equal(run.stderr, '')
  assert.deepEqual(JSON.parse(run.stdout), Object.values(says))
})

test('Kokoro gets numbers in Chinese, and English words it has, in a Chinese line', { skip }, () => {
  const lines = ['修复了 2 个问题，404 错误，进度 50%', '共 110 项，10010 行，1.5 秒', '更新 labels 和 GPX，I’ll 看 worktree', 'No Chinese 18']
  const run = spawnSync('python3', ['-c', load + 'known = dict.fromkeys(["label", "g", "p", "x", "i\'ll", "work", "tree"], "a"); print(json.dumps([v.mandarin(t, known) for t in json.loads(sys.argv[1])]))', JSON.stringify(lines)], { encoding: 'utf8' })
  assert.deepEqual(JSON.parse(run.stdout), ['修复了 两 个问题，四百零四 错误，进度 百分之五十', '共 一百一十 项，一万零一十 行，一点五 秒', '更新 label 和 g p x，i\'ll 看 work tree', 'No Chinese 18'])
})

test('a Qwen line gets time for its text, and no more', { skip }, () => {
  const lines = ['Crash reproduced with empty GPX file', 'Log shows 9 model replied but only 3 headlines', '三个路线已同步']
  const run = spawnSync('python3', ['-c', load + `
class Model:
    def generate_custom_voice(self, max_tokens, **_): asked.append(max_tokens); return []
asked, qwen = [], object.__new__(v.Qwen); qwen.model, qwen.speakers = Model(), {}
sys.modules["numpy"] = type(sys)("numpy") # Not used without sound.
for text in json.loads(sys.argv[1]): list(qwen.speak(text, "en", ""))
print(json.dumps(asked))`, JSON.stringify(lines)], { encoding: 'utf8' })
  assert.equal(run.stderr, '')
  const seconds = JSON.parse(run.stdout).map(tokens => tokens / 12.5)
  // The longest usual takes were 5.8 and 7.3 seconds. A runaway one had passed 12.
  assert(seconds[0] > 6.5 && seconds[0] < 9 && seconds[1] > 8 && seconds[1] < 12 && seconds[2] > 4 && seconds[2] < 8, seconds.join(' '))
})
