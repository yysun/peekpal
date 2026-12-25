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
const server = join(import.meta.dirname, '../skills/peekpal/scripts/voice_server.py')
const FAILED = 0xffffffff
const load = `
import importlib.util, json, sys, time
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("voice_server", ${JSON.stringify(server)})
v = importlib.util.module_from_spec(spec); spec.loader.exec_module(v)
`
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

function place(t) {
  const root = mkdtempSync('/tmp/peekpal-test-') // A socket path must be short.
  t.after(() => rmSync(root, { recursive: true, force: true }))
  const path = join(root, 'own', 'voice.sock'), notes = join(root, 'notes')
  const start = (stdio = 'ignore') => { const child = spawn('python3', ['-c', stand, path, notes], { stdio }); t.after(() => child.kill('SIGKILL')); return child }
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
  return { link, frames, until, say: (id, text, voice) => link.write(JSON.stringify({ id, language: 'en', voice, text }) + '\n'),
    ended: id => until(f => f.id === id && f.count === 0) }
}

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
