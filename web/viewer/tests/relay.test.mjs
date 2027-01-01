// Verify the shared Worker protocol and viewer against isolated flight storage.
import test from 'node:test'
import assert from 'node:assert/strict'
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { execFileSync, spawn } from 'node:child_process'
import { createHash } from 'node:crypto'
import { createServer } from 'node:http'
import { join } from 'node:path'
import { DatabaseSync } from 'node:sqlite'
import { setTimeout as wait } from 'node:timers/promises'
import { storyHome, fixtureArgs } from '../../../tests/story-home.js'
import { godot, install } from '../../../tests/app.js'
import { installForTest } from '../../../tests/godot.js'
import worker, { flight, publisherSocket, sendUpdate, subscribe } from '../../relay/src/worker.mjs'
import { capturePoses } from '../capture.mjs'
import { maneuver, sample as poseAt, shuffle } from '../src/motion.js'
import { canAsk, summary } from '../src/changes.js'
import { update, watch } from '../src/live.js'
import { valid, lifetime } from '../../relay/src/schema.mjs'

function database(t) {
  const db = new DatabaseSync(':memory:')
  t.after(() => db.close())
  db.exec(readFileSync(new URL('../../relay/drizzle/0000_flight.sql', import.meta.url), 'utf8'))
  db.exec(readFileSync(new URL('../../relay/drizzle/0001_windows_flight.sql', import.meta.url), 'utf8'))
  return {
    prepare(sql) {
      const statement = db.prepare(sql)
      return {
        bind(...params) {
          return { first: () => statement.get(...params), run: () => ({ meta: statement.run(...params) }) }
        },
      }
    },
  }
}

const url = 'https://example.test/api/flight'
const empty = () => ({ active: 0, failed: 0, questions: 0, tools: 0 })
const sample = () => ({ ready: true, codex: empty(), claude: empty(), lead: 'codex', kind: 'command', commits: 0 })
const message = () => ({ snapshot: sample(), run: 'a'.repeat(32), seq: 1 })
const write = (data, extra = {}) => {
  const body = JSON.stringify(data)
  return new Request(url, {
    method: 'POST',
    body,
    headers: { 'Content-Length': String(Buffer.byteLength(body)), 'Content-Type': 'application/json', ...extra },
  })
}

test('private Sites viewers can read but cannot publish, replace or clear a flight', async t => {
  const key = 'c'.repeat(64)
  const auth = { 'X-PeekPal-Publisher': key }
  const env = { DB: database(t), PEEKPAL_PUBLISHER_SHA256: createHash('sha256').update(key).digest('hex') }
  const response = await worker.fetch(write(message(), auth), env)
  assert.equal(response.status, 200)
  assert.equal(response.headers.get('X-PeekPal-Write-Guard'), '1')
  const clear = { ...message(), snapshot: null, seq: 2 }
  for (const headers of [{}, { 'X-PeekPal-Publisher': 'd'.repeat(64) }, { ...auth, Origin: url }]) {
    assert.equal((await worker.fetch(write(clear, headers), env)).status, 403)
    assert.equal((await worker.fetch(write({ ...message(), seq: 2 }, headers), env)).status, 403)
  }
  assert.equal((await worker.fetch(write(clear, auth), { DB: env.DB })).status, 403)
  assert.deepEqual(await (await worker.fetch(new Request(url), env)).json(), message())
})

test('two Sites publishers send overlapping speech and stop independently on one phone socket', async t => {
  const keys = ['c'.repeat(64), 'd'.repeat(64)]
  const [primary, windows] = keys.map(key => createHash('sha256').update(key).digest('hex'))
  const env = { DB: database(t), PEEKPAL_PUBLISHER_SHA256: primary, PEEKPAL_WINDOWS_PUBLISHER_SHA256: windows }
  const post = (key, data, config = env) => worker.fetch(write(data, {
    'X-PeekPal-Publisher': key, 'X-PeekPal-Events': '1',
  }), config).then(response => response.status)
  const read = async () => (await worker.fetch(new Request(url), env)).json()
  assert.equal(await post(keys[1], message(), { ...env, PEEKPAL_WINDOWS_PUBLISHER_SHA256: undefined }), 403)
  assert.equal(await post('e'.repeat(64), message()), 403)
  const data = (i, seq) => {
    const line = { id: 1, first: 0, end: true, chunks: [Buffer.from([i + 1, 0]).toString('base64')] }
    return { ...message(), seq, snapshot: { ...sample(), flight: { crew: [], cursor: 0, recent: [] },
      story: { text: 'PC ' + i, points: [] }, voice: seq === 1 ? { state: 'ready' } : { state: 'listening', line } } }
  }
  const both = seq => Promise.all(keys.map((key,i) => post(key, data(i, seq))))
  assert.deepEqual(await both(1), [200, 200])
  for (const key of keys) {
    assert.equal(await post(key, message()), 409)
    assert.equal(await post(key, { ...message(), run: 'e'.repeat(32) }), 409)
    assert.equal(await post(key, { ...message(), run: 'e'.repeat(32), snapshot: null }), 409)
  }
  class Socket extends EventTarget {
    readyState = 1
    frames = []
    send(data) {
      if (typeof data === 'string') this.frames.push(JSON.parse(data))
      else {
        const bytes = Buffer.from(data)
        const start = bytes.readUInt32LE() + 4
        this.frames.push({ ...JSON.parse(bytes.subarray(4,start)), pcm: [...bytes.subarray(start)] })
      }
    }
    close() { this.readyState = 3; this.dispatchEvent(new Event('close')) }
  }
  const phone = new Socket(), legacy = new Socket()
  t.after(() => { phone.close(); legacy.close() })
  const stream = new URL('https://example.test/api/stream?activity=4&notify=1&voice=2')
  subscribe(phone, stream, env.DB, true, true, true)
  subscribe(legacy, stream, env.DB, true, true)
  await wait(10)
  assert.deepEqual(phone.frames.map(frame => frame.feed), [0,1])
  assert.notEqual(phone.frames[0].event.run, phone.frames[1].event.run)
  assert.equal(legacy.frames.length, 1)
  assert.equal(legacy.frames[0].feed, undefined)
  assert.deepEqual(await both(2), [200, 200])
  for (let n = 0; n < 80 && phone.frames.length < 4; n++) await wait(25)
  for (const i of [0,1]) {
    const frame = phone.frames.at(2+i)
    assert.equal(frame.feed, i)
    assert.equal(frame.audio, 1)
    assert.equal(frame.event.snapshot.story.text, 'PC ' + i)
    assert.deepEqual(frame.pcm, [i+1,0])
  }
  env.DB.prepare('UPDATE flight SET received=?').bind(Date.now()-10500).run()
  assert.equal((await read()).run, phone.frames[1].event.run)
  assert.equal(await post(keys[1], { ...message(), seq: 3, snapshot: null }), 200)
  assert.deepEqual(await read(), { run: phone.frames[0].event.run, seq: 2, snapshot: null })
  assert.equal(await post(keys[0], data(0, 3)), 200)
  assert.equal(await post(keys[0], { ...message(), seq: 4, snapshot: null }), 200)
  assert.equal(await read(), null)
})

test('a burst keeps the ordered 32-cue tail and the newest headline on the shared Site', async t => {
  const keys = ['a'.repeat(64), 'b'.repeat(64)]
  const [primary, windows] = keys.map(key => createHash('sha256').update(key).digest('hex'))
  const env = { DB: database(t), PEEKPAL_PUBLISHER_SHA256: primary, PEEKPAL_WINDOWS_PUBLISHER_SHA256: windows }
  const cues = Array.from({ length: 50 }, (_, n) => [n + 1, n % 2 ? 'claude' : 'codex', 'turn.started', '', 'waggle'])
  const send = (n, key = keys[1]) => {
    const snapshot = sample()
    snapshot.story = { text: 'Update ' + n, points: [] }
    snapshot.flight = { cursor: n, crew: [], recent: cues.slice(0, n).slice(-32) }
    return worker.fetch(write({ ...message(), seq: n + 1, snapshot }, { 'X-PeekPal-Publisher': key }), env)
  }
  const read = async () => (await worker.fetch(new Request(url + '?events=4'), env)).json()
  assert.equal((await send(0)).status, 200)
  const initial = await read()
  const replies = await Promise.all(cues.map((_, i) => send(i + 1)))
  assert.equal(replies.at(-1).status, 200)
  assert.ok(replies.every(r => [200, 409].includes(r.status)))
  for (const n of [50, 1, 49]) assert.equal((await send(n)).status, 409)
  const current = await read()
  assert.equal(update(current, initial).title, 'Update 50')
  assert.deepEqual(update(current, initial).cues, cues.slice(-32))
  assert.deepEqual(update(await read(), current).cues, [])
  env.DB.prepare('UPDATE windows_flight SET received=1').bind().run()
  assert.equal((await send(1, keys[0])).status, 200)
  assert.deepEqual(update(await read(), current).cues, [])
})

test('one live sample, strict schema, browser writes rejected, stale sessions expire', async (t) => {
  const db = database(t),
    data = message()
  const get = async (time) => (await flight(new Request(url), db, time)).json()
  const post = async (value, headers) => (await flight(write(value, headers), db, 1)).status
  assert.equal(await get(0), null)
  for (const field of [{ words: 'private' }, { kind: 'npm test' }, { codex: { ...empty(), path: 'private' } }])
    assert.equal(await post({ ...data, snapshot: { ...sample(), ...field } }), 400)
  assert.equal(await post(data, { Origin: 'https://example.test' }), 403)
  assert.equal(await post(data, { 'oai-authenticated-user-id': 'viewer' }), 403)
  assert.equal(await post(data), 200)
  assert.equal(await post(data), 409)
  assert.equal(await post({ ...data, run: 'b'.repeat(32) }), 409)
  assert.deepEqual(await get(2), data)
  assert.equal(await get(lifetime + 1), null)
  const fresh = { ...data, run: 'c'.repeat(32) }
  assert.equal((await flight(write(fresh), db, lifetime + 2)).status, 200)
  await flight(write({ ...data, snapshot: null }), db, lifetime + 3)
  assert.deepEqual(await get(lifetime + 4), fresh)
  await flight(write({ ...fresh, snapshot: null }), db, lifetime + 5)
  assert.equal(await get(lifetime + 6), null)
})

test('new commits produce one balloon, reconnect starts clean, no sample activity when offline', () => {
  const first = message(),
    latest = message()
  latest.snapshot.commits = 2
  assert.equal(update(latest, first).commit, true)
  assert.equal(update(latest, latest).commit, false)
  assert.ok(!update(latest, null).commit)
  assert.equal(update(null, latest).badge, 'OFFLINE')
  assert.equal(update(first, null).title, 'Standing by')
})

test(
  'the iPhone Plane scene and the relay agree for parallel turns from both sources',
  { timeout: 45000, skip: process.platform !== 'darwin' },
  async (t) => {
    const { home, project, env } = storyHome(t)
    const app = join(home, 'app')
    install(app)
    const run = (args) =>
      execFileSync(godot, ['--headless', '--path', app, '--log-file', join(home, 'flight.log'), ...args], {
        env,
        timeout: 25000,
        encoding: 'utf8',
        stdio: 'pipe',
      })
    run(['--import'])
    const result = run([
      '--script',
      join(import.meta.dirname, 'parity.gd'),
      '--',
      ...fixtureArgs(env), '--project=' + project,
      '--view=plane',
    ])
    assert.doesNotMatch(readFileSync(join(home, 'flight.log'), 'utf8'), /SCRIPT ERROR|ERROR:/)
    const published = JSON.parse(result.match(/^FLIGHT (.*)$/m)[1])
    // Check the viewer's snapshot after the relay removes optional publisher voice status.
    const db = database(t)
    assert.equal((await flight(write({ ...message(), snapshot: published }), db)).status, 200)
    const { snapshot } = await (await flight(new Request(url + '?events=4'), db)).json()
    const { voice, ...activity } = published
    assert.deepEqual(snapshot, activity)
    assert.ok(valid(snapshot))
    assert.equal(snapshot.flight.cursor, 34)
    assert.equal(snapshot.flight.recent.length, 32)
    assert.doesNotMatch(JSON.stringify(published), /codex-one|claude-two|test|project|tokens/)
  },
)

test('ordered cues survive missed polls, without replay on load, heartbeat or another run', async (t) => {
  const m = message(),
    db = database(t)
  m.snapshot.flight = {
    cursor: 0,
    crew: [
      [1, 'codex', false],
      [2, 'codex', true],
    ],
    recent: [],
  }
  const latest = structuredClone(m)
  const batch = [
    [1, 'codex', 'tool.finished', 'command', 'barrel'],
    [2, 'codex', 'tool.finished', 'read', ''],
    [1, 'codex', 'tool.finished', 'command', 'loop'], // An older publisher.
    [1, 'codex', 'turn.finished', 'completed', 'loop'],
  ]
  latest.snapshot.flight.recent = batch
  latest.snapshot.flight.cursor = batch.length
  assert.deepEqual(update(latest, m).cues, batch)
  assert.deepEqual(update(latest, latest).cues, [])
  assert.deepEqual(update(latest, null).cues, [])
  assert.deepEqual(update({ ...latest, run: 'b'.repeat(32) }, m).cues, [])
  assert.deepEqual(update(latest, m).crew, m.snapshot.flight.crew)
  assert.equal((await flight(write(latest), db)).status, 200)
  const earlier = structuredClone(latest)
  earlier.snapshot.flight.recent[3][4] = '' // This page does not know the loop at the end of a turn.
  assert.deepEqual(await (await flight(new Request(url + '?events=2'), db)).json(), earlier)
  assert.deepEqual(await (await flight(new Request(url + '?events=1'), db)).json(), message())
  for (const invalid of [
    [1, 'codex', 'tool.finished', 'secret', 'barrel'],
    ['session-id', 'codex', 'turn.started', '', 'waggle'],
    [1, 'codex', 'question.asked', '', '', 'text'],
    [1, 'codex', 'turn.finished', 'interrupted', 'loop'],
    [1, 'codex', 'turn.finished', 'stopped', 'loop'],
  ]) {
    const bad = structuredClone(latest)
    bad.snapshot.flight.recent[0] = invalid
    assert.equal((await flight(write(bad), db)).status, 400)
  }
})

test('the headline follows the pilot waiting for an answer', () => {
  const m = message()
  m.snapshot.codex.active = 1
  m.snapshot.claude.questions = 1
  m.snapshot.flight = {
    cursor: 0,
    crew: [
      [1, 'codex', false],
      [2, 'claude', true],
    ],
    recent: [],
  }
  assert.equal(update(m, null).pilot, 1)
  m.snapshot.flight.crew[1][2] = false
  assert.equal(update(m, null).pilot, 0)
})

test('the hosted build uses native pose tracks, cooldown, loop priority and gust timing', () => {
  const data = capturePoses(),
    deck = shuffle(data)
  assert.equal(deck.reset(), 32)
  const moves = new Set(Array.from({ length: 32 }, () => deck.draw(0, true)))
  assert.equal(moves.size, 32)
  // A tap never plays a move that tells what happened in a turn.
  const tapped = new Set(Array.from({ length: 30 }, () => deck.draw(1)))
  assert.equal(tapped.size, 30)
  assert.ok(!tapped.has('barrel') && !tapped.has('loop'))
  for (const name of [...moves, 'waggle', 'wind']) assert.ok(data.tracks[name].every(Number.isFinite))
  assert.deepEqual(poseAt(data, 'barrel', 1.25), [0, 1.3, -0.8, 0, 0, -3.1416])
  assert.deepEqual(poseAt(data, 'loop', 1.7), [0, 3.9, -1.6, 3.1416, 0, 0])
  const taps = maneuver(data, deck)
  for (let n = 1; n <= 3; n++) {
    taps.tap()
    const start = taps.step(0.01)
    assert.equal(start.join, n === 3)
    assert.equal(taps.free, false)
    if (n < 3) taps.tap()
    taps.step(8)
  }
  assert.equal(taps.free, true)
  const m = maneuver(data, deck)
  m.cue([1, 'codex', 'turn.started', '', 'waggle'])
  assert.equal(m.step(0.1).move, 'waggle')
  m.cue([1, 'codex', 'tool.finished', 'command', 'barrel'])
  m.cue([1, 'codex', 'turn.finished', 'completed', 'loop'])
  assert.equal(m.ending, true)
  m.cue([1, 'codex', 'tool.finished', 'edit', 'waggle'])
  m.step(1.56)
  assert.equal(m.step(1.3).move, '')
  assert.equal(m.step(0.11).move, 'loop')
  assert.equal(m.ending, true)
  m.cue([1, 'codex', 'tool.finished', 'read', 'wind'])
  assert.equal(m.step(0.43).warning, '!')
  assert.equal(m.step(0.36).warning, '!!!')
  m.asking(true)
  assert.match(m.step(0.37).text, /\?\?\?/)
})

test('the trail shows how a turn stands, and labels what happened', () => {
  const data = capturePoses()
  const m = maneuver(data, shuffle(data))
  const cue = (event, kind = '', action = '') => m.cue([1, 'codex', event, kind, action])
  const now = (dt = 0.01) => m.step(dt)
  assert.equal(now().status, '')
  m.turn(true)
  cue('turn.started')
  cue('tool.finished', 'read')
  assert.equal(now().label, 'go!')
  assert.equal(now(2.8).status, 'working')
  // A plane beside the main one names only commands and helpers.
  for (const kind of ['read', 'edit', 'search', 'web', 'tool']) m.cue([1, 'codex', 'tool.finished', kind, ''], false)
  assert.equal(now().label, '')
  m.cue([1, 'codex', 'tool.finished', 'agent', ''], false)
  assert.equal(now().label, 'helper')
  m.cue([1, 'codex', 'tool.finished', 'command', ''], false)
  assert.equal(now().label, 'command')
  now(2)
  for (let i = 0; i < 4; i++) cue('tool.finished', 'command')
  assert.equal(now().label, 'command ×4')
  cue('tool.started', 'agent')
  assert.equal(now().status, 'helper')
  cue('tool.finished', 'agent')
  assert.equal(now().label, 'helper')
  assert.equal(now().status, 'working')
  cue('tool.started', 'agent')
  cue('model.replied', 'thought')
  assert.equal(now().status, 'working')
  cue('tool.finished', 'read', 'wind')
  assert.equal(now().label, 'helper')
  m.asking(true)
  assert.equal(now().status, 'asking')
  m.asking(false)
  cue('turn.finished', 'interrupted')
  m.turn(false)
  assert.equal(now().status, '')
  cue('turn.finished', 'stopped', 'spin')
  assert.equal(now(4).status, 'stopped')
  assert.equal(m.ending, true)
  assert.equal(now(1.1).status, '')
  assert.equal(m.ending, false)
  cue('turn.finished', 'stopped', 'spin')
  cue('turn.started')
  m.turn(true)
  assert.equal(now().status, 'working')
})

test('a page opened late sees a helper on a plane the status line does not follow', () => {
  const late = message()
  late.snapshot.codex.active = late.snapshot.claude.active = 1
  late.snapshot.activity = { app: 'codex', turn: 1, doing: 'working', elapsed: 3 }
  late.snapshot.flight = {
    cursor: 5,
    crew: [
      [1, 'codex', false],
      [2, 'claude', false],
    ],
    recent: [
      [2, 'claude', 'turn.started', '', 'waggle'],
      [2, 'claude', 'tool.finished', 'command', 'barrel'],
      [2, 'claude', 'tool.started', 'agent', ''],
      [1, 'codex', 'turn.started', '', 'waggle'],
      [1, 'codex', 'turn.finished', 'stopped', 'spin'],
    ],
  }
  const event = update(late, null)
  assert.deepEqual(event.cues, [])
  const data = capturePoses()
  const look = (turn, doing) => {
    const m = maneuver(data, shuffle(data))
    m.turn(true)
    m.recall(event.recent.filter((row) => row[0] === turn), doing)
    const { status, label, move } = m.step(0.01)
    return [status, label, move]
  }
  assert.deepEqual(look(2, ''), ['helper', '', ''])
  assert.deepEqual(look(1, 'working with a helper'), ['working', '', ''])
  assert.deepEqual(look(3, 'working with a helper'), ['helper', '', ''])
  assert.equal(update(late, late).recent, null)
  // A tab that comes back after more rows than it can get reads them again.
  const later = structuredClone(late)
  later.snapshot.flight.cursor = 90
  assert.equal(update(later, late).recent.length, 5)
  const m = maneuver(data, shuffle(data))
  m.turn(true)
  m.cue([1, 'codex', 'tool.started', 'agent', ''])
  assert.equal(m.step(0.01).status, 'helper')
  m.recall(update(later, late).recent.filter((row) => row[0] === 1), '')
  assert.equal(m.step(0.01).status, 'working')
})

test('failed upgrades retry only the socket, including after the page resumes', async t => {
  const before = globalThis.WebSocket, page = new EventTarget(), sockets = []
  globalThis.document = page
  globalThis.location = { href: 'https://test.invalid/' }
  page.documentElement = { hasAttribute: () => true }
  t.after(() => {
    globalThis.WebSocket = before
    delete globalThis.document
    delete globalThis.location
  })
  globalThis.WebSocket = class {
    constructor() { sockets.push(this) }
    close() { this.closed = true }
  }
  const get = t.mock.method(globalThis, 'fetch', () => assert.fail('no HTTP notification fallback'))
  let retry
  t.mock.method(globalThis, 'setTimeout', (fn) => { retry = fn; return 0 })
  const events = []
  watch(e => events.push(e))
  for (let i = 0; i < 3; i++) {
    sockets[i].onclose({ code: 1006 })
    assert.equal(events.at(-1).badge, 'OFFLINE')
    retry()
  }
  assert.equal(sockets.length, 4)
  page.hidden = true
  page.dispatchEvent(new Event('visibilitychange'))
  assert.equal(sockets.at(-1).closed, true)
  page.hidden = false
  page.dispatchEvent(new Event('visibilitychange'))
  sockets.at(-1).onmessage({ data: JSON.stringify({ event: message(), audio: 0 }) })
  assert.equal(events.at(-1).badge, 'LIVE')
  assert.equal(get.mock.callCount(), 0)
})

test(
  'desktop Godot shares one reader, retries and reconnects with private logs from both sources',
  { timeout: 45000, skip: process.platform !== 'darwin' },
  async (t) => {
    let cleanup
    const home = storyHome({
      after: (fn) => {
        cleanup = fn
      },
    })
    const { chat, user, event, agent, claudeChat, claudeUser, claudeRow, claudeSays, project, env } = home
    const cx = chat(user('secret prompt') + agent('Flight controls ready'))
    const cl = claudeChat(claudeUser('secret prompt'), project.replace(/[^a-zA-Z0-9]/g, '-'))
    chat(user('secret elsewhere'), home.home)
    const db = database(t)
    const history = []
    const app = join(home.home, 'app')
    const store = mkdtempSync('/tmp/peekpal-')
    const folder = join(store, 'plane-web')
    const key = createHash('sha256').update(project).digest('hex')
    const socket = join(folder, key.slice(0, 16) + '.sock')
    const cache = (...args) => ['credential-cache', '--socket', socket, ...args]
    let output = '',
      viewer,
      closed,
      attempts = 0,
      offset = 0
    function launch() {
      viewer = spawn(
        godot,
        [
          '--headless',
          '--path',
          app,
          '--log-file',
          join(home.home, 'viewer.log'),
          '--',
          ...fixtureArgs(env, store), '--project=' + project,
          '--messages=on',
          '--view=plane',
        ],
        { env },
      )
      for (const stream of [viewer.stdout, viewer.stderr]) stream.on('data', (data) => (output += data))
      closed = new Promise((resolve) => viewer.once('close', resolve))
    }
    async function close() {
      if (viewer?.exitCode === null && !viewer.signalCode) viewer.kill()
      await closed
    }
    const server = createServer(async (req, res) => {
      let raw = ''
      for await (const chunk of req) raw += chunk
      assert.equal(req.method, 'POST')
      assert.equal(req.url, '/api/flight')
      assert.equal(req.headers['oai-sites-authorization'], 'Bearer fixture-only')
      assert.doesNotMatch(raw, /secret|project|session|account|\.jsonl/)
      if (++attempts === 1) return res.writeHead(400).end()
      if (attempts === 2) return res.writeHead(503).end()
      const result = await flight(
        new Request(url, { method: 'POST', headers: req.headers, body: raw }),
        db,
        Date.now() + offset,
      )
      if (result.status === 409) offset += lifetime
      const seen = await (await flight(new Request(url + '?events=4'), db, Date.now() + offset)).json()
      history.push({ raw: seen?.snapshot, view: update(seen, history.at(-1)?.packet), packet: seen })
      res.writeHead(result.status, Object.fromEntries(result.headers)).end(await result.text())
    })
    t.after(async () => {
      await close()
      server.close()
      if (existsSync(socket)) execFileSync('/usr/bin/git', cache('exit'), { env })
      rmSync(store, { recursive: true, force: true })
      cleanup()
    })
    await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve))
    install(app)
    // Only this disposable install uses a loopback Worker and test controls.
    const script = join(app, 'common/sites.gd')
    writeFileSync(
      script,
      readFileSync(script, 'utf8').replace('"https://" + site', '"http://127.0.0.1:' + server.address().port + '"'),
    )
    const host = join(app, 'common/host.gd')
    writeFileSync(
      host,
      readFileSync(host, 'utf8').replace(
        'settings.step(d)',
        `settings.step(d)
	if FileAccess.file_exists(client.store_home.path_join("stop")) and sites != null and sites.token != "" and not sites.stopping:
		screen.open()
		screen.stop_sites.pressed.emit()`,
      ),
    )
    mkdirSync(folder, { mode: 0o700 })
    execFileSync(
      '/bin/sh',
      [join(import.meta.dirname, '../../relay/authorize.sh'), 'https://fixture.owner.chatgpt.site', '--history-home', store],
      {
        env,
        cwd: project,
        input: 'fixture-only\n',
      },
    )
    const git = (...args) => execFileSync('/usr/bin/git', args, { cwd: project, env, stdio: 'pipe' })
    git('init', '-b', 'topic/test')
    git('-c', 'user.name=Test', '-c', 'user.email=test@example.org', 'commit', '--allow-empty', '-m', 'start')
    git('worktree', 'add', '--detach', join(home.home, 'second-checkout'))
    launch()
    async function eventually(check) {
      for (let i = 0; i < 220; i++) {
        assert.doesNotMatch(output, /SCRIPT ERROR|ERROR:|fixture-only|secret/)
        if (check()) return
        await wait(80)
      }
      assert.fail(JSON.stringify({ output, attempts, history: history.slice(-3) }))
    }
    async function until(match) {
      const found = () => history.find((entry) => entry.raw && match(entry.raw, entry.view))
      await eventually(found)
      return found()
    }
    const current = await until((s) => s.codex.active === 1 && s.claude.active === 1)
    const ask = () => flight(new Request(url, { headers: { 'X-PeekPal-Changes': current.packet.run + '.' + 'b'.repeat(32) } }), db, Date.now() + offset)
    assert.equal((await ask()).status, 202)
    writeFileSync(join(project, 'secret-file'), 'not shared')
    for (const [key, pilot] of [
      ['codex', 0],
      ['claude', 1],
    ]) {
      for (const failed of [false, true]) {
        const id = 'secret-' + key + failed
        if (key === 'codex')
          cx.append(event('item_completed', { item: { id, type: 'CommandExecution', exit_code: Number(failed) } }))
        else
          cl.append(
            claudeRow(
              'assistant',
              [{ type: 'tool_use', id, name: 'Bash', input: { command: 'secret' } }],
              {},
              { stop_reason: 'tool_use' },
            ) + claudeRow('user', [{ type: 'tool_result', tool_use_id: id, content: 'secret', is_error: failed }]),
          )
        const result = await until((s) => s[key].tools === (failed ? 2 : 1))
        assert.ok(valid(result.raw))
        const cue = result.view.cues.find((row) => row[2] === 'tool.finished')
        assert.equal(cue[4], failed ? 'wind' : 'barrel')
        assert.equal(cue[1], key)
        assert.equal(result.view.crew.find((row) => row[0] === cue[0])[1], key)
      }
    }
    let reply
    for (let i = 0; i < 50; i++) {
      reply = await ask()
      if (reply.status !== 202) break
      await wait(100)
    }
    assert.equal(reply.status, 200)
    assert.deepEqual(summary(await reply.json()), ['topic/test · 2 worktrees', '1 new'])
    cx.append(event('task_complete'))
    await until((s, view) => s.story?.app === 'codex' && view.title.includes('Flight controls ready'))
    cl.append(claudeSays('Route updated'))
    await until(
      (s, view) => s.codex.active === 0 && s.claude.active === 0 && s.codex.tools === 2 && s.claude.tools === 2,
    )
    await until((s, view) => s.story?.app === 'claude' && view.title.includes('Route updated'))
    const finished = history.at(-1).raw
    assert.equal(finished.codex.events.ends, 1)
    assert.equal(finished.claude.events.ends, 1)
    chat(user('secret instant') + event('task_complete'))
    const quick = await until((s) => s.ready && s.codex.events.ends === 2)
    assert.equal(quick.raw.codex.active, 0)
    assert.ok(quick.raw.codex.events.starts > finished.codex.events.starts)
    assert.deepEqual(
      quick.view.cues.filter((c) => c[2].startsWith('turn.')).map((c) => c[4]),
      ['waggle', ''],
    )
    // The relay shows whichever project the window shows, without a gap that viewers see as offline.
    history.length = 0
    chat(user('secret next project'), home.home)
    await eventually(() => output.includes('following away'))
    await until((s) => s.ready && s.codex.active > 0)
    chat(user('secret back'))
    await eventually(() => output.includes('following home'))
    assert.ok(history.every((h) => h.packet !== null))
    history.splice(0, history.length - 1)
    await until((s) => s.ready && s.codex.active === 1)
    assert.ok(history.every((h) => h.packet !== null))
    await close()
    const oldRun = history.at(-1).packet.run
    history.length = 0
    launch()
    await eventually(() => history.some((h) => h.raw?.ready && h.packet.run !== oldRun))
    assert.equal(offset, lifetime)
    writeFileSync(join(store, 'stop'), '')
    await eventually(() => !existsSync(socket) && history.at(-1)?.packet === null)
    await close()
    const count = attempts
    output = ''
    launch()
    await eventually(() => output.includes('watching '))
    await wait(700)
    assert.equal(attempts, count)
  },
)

test('parallel turns and unanswered questions have the same treatment for either source', () => {
  for (const [index, key] of ['codex', 'claude'].entries()) {
    const m = message()
    m.snapshot[key].active = 2
    assert.equal(update(m, null).crew.length, 2)
    m.snapshot[key].active = 0
    m.snapshot[key].questions = 1
    assert.equal(update(m, null).pilot, index)
    assert.equal(update(m, null).title, 'Question waiting')
    m.snapshot[key].questions = 0
    assert.equal(update(m, null).title, 'Standing by')
  }
})

test('one active task shows only its own plane, even when the last event came from the other agent', () => {
  const m = message()
  assert.deepEqual(update(m, null).crew, [])
  for (const [i, key] of ['codex', 'claude'].entries()) {
    m.snapshot = sample()
    const other = i ? 'codex' : 'claude'
    m.snapshot.lead = other
    m.snapshot[key].active = 1
    assert.deepEqual(
      update(m, null).crew.map((c) => c[1]),
      [key],
    )
    m.snapshot[key].active = 2
    assert.deepEqual(
      update(m, null).crew.map((c) => c[1]),
      [key, key],
    )
    m.snapshot[other].active = 1
    assert.deepEqual(
      update(m, null).crew.map((c) => c[1]),
      [other, key, key],
    )
    m.snapshot[key].active = 1
    assert.deepEqual(
      update(m, null).crew.map((c) => c[1]),
      [other, key],
    )
  }
})

test('short-lived activity survives a poll gap and the legacy feed keeps its shape', async (t) => {
  const db = database(t),
    m = message()
  const counters = { starts: 0, ends: 0, asks: 0, clears: 0, launches: 0, replies: 0, followups: 0, edits: 0 }
  m.snapshot.codex.events = { ...counters }
  const bad = structuredClone(m)
  bad.snapshot.codex.events.text = 'private'
  assert.equal((await flight(write(bad), db)).status, 400)
  assert.equal((await flight(write(m), db)).status, 200)
  assert.deepEqual(await (await flight(new Request(url), db)).json(), message())
  assert.deepEqual(await (await flight(new Request(url + '?events=1'), db)).json(), m)
  assert.deepEqual(await (await flight(new Request(url + '?events=2'), db)).json(), m)
})

test('the current phone story survives reconnect, stays out of old feeds, and clears with the Mac', async (t) => {
  const db = database(t)
  const input = message()
  input.snapshot.flight = { cursor: 0, crew: [], recent: [] }
  const story = { app: 'claude', text: 'First <test> ✓', points: [{ name: '地图' }, { name: 'Launch' }] }
  const current = structuredClone(input)
  current.snapshot.story = story
  const get = async (version) => (await flight(new Request(url + '?events=' + version), db)).json()
  assert.equal((await flight(write(current), db)).status, 200)
  const packet = await get(3)
  assert.deepEqual(packet, current)
  const view = update(packet, null)
  assert.equal(view.title, story.text)
  assert.equal(view.pilot, 1)
  assert.deepEqual(view.story.points, story.points)
  assert.deepEqual(await get(2), input)
  for (const version of [0, 1]) assert.equal((await get(version)).snapshot.story, undefined)
  for (const extra of [
    { app: 'unknown' },
    { turn: 'secret' },
    { text: '' },
    { text: {} },
    { original: {} },
    { kind: "unknown" },
    { original: 'a'.repeat(301) },
    { original: 'a\nb' },
    { points: [{ name: 'Map', quote: 'secret' }] },
    { points: Array(5).fill({ name: 'Map' }) },
  ]) {
    const bad = structuredClone(current)
    Object.assign(bad.snapshot.story, extra)
    assert.equal((await flight(write(bad), db)).status, 400)
  }
  const paused = structuredClone(current)
  paused.snapshot.ready = false
  assert.equal((await flight(write(paused), db)).status, 400)
  current.seq++
  current.snapshot.story = { ...story, points: [{ name: 'Changed' }], original: 'Starting the flight.' }
  assert.equal((await flight(write(current), db)).status, 200)
  assert.deepEqual(update(await get(3), packet).story.points, [{ name: 'Changed' }])
  for (const version of ['4&activity=3', '5&activity=3']) assert.equal((await get(version)).snapshot.story.original, undefined)
  for (const version of ['4&activity=4', '5&activity=4']) assert.deepEqual((await get(version)).snapshot.story, current.snapshot.story)
  input.seq = 3
  assert.equal((await flight(write(input), db)).status, 200)
  assert.equal(update(await get(3), current).title, 'Standing by')
  assert.ok(!update(null, current).story)
})

test('a headline identifies only the speaking plane and older clients still see the story', async (t) => {
  const db = database(t),
    m = message()
  m.snapshot.flight = {
    cursor: 0,
    crew: [
      [3, 'codex', false],
      [5, 'codex', false],
      [7, 'claude', false],
    ],
    recent: [],
  }
  m.snapshot.story = { app: 'codex', turn: 5, text: 'Second plane', points: [] }
  assert.equal((await flight(write(m), db)).status, 200)
  const get = async (v) => (await flight(new Request(url + '?events=' + v), db)).json()
  assert.equal(update(await get(4), null).story.turn, 5)
  const other = await get(4)
  other.snapshot.flight.crew[2][2] = true
  assert.equal(update(other, null).detail, 'Claude Code has a question')
  assert.deepEqual((await get(3)).snapshot.story, { app: 'codex', text: 'Second plane', points: [] })
  for (const turn of [7, 32, '5', 'session-id']) {
    m.snapshot.story.turn = turn
    assert.equal((await flight(write(m), db)).status, 400)
  }
})

test('older feeds omit voice status and malformed audio is rejected', async (t) => {
  const db = database(t)
  const value = message()
  value.snapshot.voice = { state: 'ready' }
  assert.equal((await flight(write(value), db)).status, 200)
  assert.deepEqual(await (await flight(new Request(url + '?events=4'), db)).json(), message())
  value.snapshot.voice.line = 'unused'
  assert.equal((await flight(write(value), db)).status, 400)
})

test('legacy voice levels never reach storage or the HTML viewer', async (t) => {
  const db = database(t)
  const value = message()
  const read = async () => (await (await flight(new Request(url + '?events=5'), db, 2)).json()).snapshot.voice
  value.snapshot.voice = { state: 'ready', volume: 0 }
  assert.equal(valid(value.snapshot), false)
  assert.equal((await flight(write(value), db, 1)).status, 200)
  const row = db.prepare('SELECT snapshot FROM flight').bind().first()
  assert.deepEqual(JSON.parse(row.snapshot).voice, { state: 'ready' })
  assert.deepEqual(await read(), { state: 'ready' })
  // The last snapshot written by a previous Worker may still be live after an upgrade.
  db.prepare('UPDATE flight SET snapshot=?').bind(JSON.stringify(value.snapshot)).run()
  assert.deepEqual(await read(), { state: 'ready' })
  value.seq++
  for (const volume of [-1, 101, 'private']) {
    value.snapshot.voice.volume = volume
    assert.equal((await flight(write(value), db, 3)).status, 400)
  }
})

test('delayed stop cannot erase a resumed run and a late update cannot undo stop', async (t) => {
  const db = database(t)
  const send = async (seq, snapshot, run = message().run) => (await flight(write({ seq, snapshot, run }), db, 1)).status
  const read = async () => (await flight(new Request(url), db, 2)).json()
  assert.equal(await send(3, sample()), 200)
  assert.equal(await send(2, null), 409)
  assert.equal((await read()).seq, 3)
  assert.equal(await send(4, null), 200)
  assert.equal(await read(), null)
  assert.equal(await send(3, sample()), 409)
  assert.equal(await read(), null)
  assert.equal(await send(1, sample(), 'b'.repeat(32)), 200)
  assert.equal((await read()).run, 'b'.repeat(32))
})

import { standIn } from '../../../tests/stand-in-voice.js'
test(
  'Mac shares only live matching lines with a listening viewer while local voice is muted',
  { skip: process.platform !== 'darwin' },
  (t) => {
    const { home, project, env } = storyHome(t),
      app = join(home, 'app')
    install(app)
    standIn(home)
    const run = (args) =>
      execFileSync(godot, ['--headless', '--path', app, '--log-file', join(home, 'voice.log'), ...args], {
        env,
        timeout: 18000,
        encoding: 'utf8',
        stdio: 'pipe',
      })
    run(['--import'])
    const result = run([
      '--script',
      join(import.meta.dirname, 'voice_test.gd'),
      '--',
      ...fixtureArgs(env), '--project=' + project,
      '--view=plane',
    ])
    assert.doesNotMatch(readFileSync(join(home, 'voice.log'), 'utf8'), /SCRIPT ERROR|ERROR:/)
    assert.match(result, /VOICE OK/)
  },
)

test('voice leases expire, clip overlapping PCM, reject invalid audio and leave older viewers silent', async (t) => {
  const db = database(t),
    m = message()
  const get = async (time, want, ver = 5) =>
    (
      await flight(new Request(url + '?events=' + ver, { headers: want ? { 'X-PeekPal-Voice': want } : {} }), db, time)
    ).json()
  Object.assign(m.snapshot, {
    flight: { crew: [], recent: [], cursor: 0 },
    story: { text: 'Landing', points: [] },
    voice: { state: 'ready' },
  })
  assert.equal((await flight(write(m), db, 100)).status, 200)
  await get(200, '0.0')
  m.seq++
  assert.equal(await (await flight(write(m), db, 300)).json(), 11900)
  m.seq++
  const pcm = Buffer.alloc(24000).toString('base64')
  m.snapshot.voice = {
    state: 'listening',
    line: { id: 7, first: 2, end: true, chunks: [pcm, pcm, pcm, pcm, 'AQI='] },
  }
  assert.equal((await flight(write(m), db, 500)).status, 200)
  const heard = (await get(550, '7.6')).snapshot.voice
  assert.equal(heard.line.chunks.length, 1)
  assert.equal(Object.hasOwn(heard, 'volume'), false)
  assert.equal((await get(560, '7.7')).snapshot.voice.line.chunks.length, 0)
  assert.equal((await get(570, '0.0', 4)).snapshot.voice, undefined)
  assert.equal((await get(580)).snapshot.voice.line, undefined)
  assert.equal((await get(580, 'invalid')).snapshot.voice.line, undefined)
  assert.equal((await get(12300, '7.4')).snapshot.voice.line, undefined)
  assert.equal(await get(16000, '0.0'), null)
  m.seq++
  m.snapshot.voice.line.chunks = ['AQ==']
  assert.equal((await flight(write(m), db, 16001)).status, 400)
})

test('browser receives binary voice on the activity socket and rejects malformed or late frames', async t => {
  const page = new EventTarget(), before = globalThis.WebSocket
  globalThis.document = page
  globalThis.location = { href: 'https://example.test/' }
  page.documentElement = { hasAttribute: () => true }
  const sockets = [], requests = [], played = [], seen = []
  globalThis.WebSocket = class {
    constructor(url) { this.url = url.href; sockets.push(this) }
    send(event, audio = 0) { this.onmessage({ data: JSON.stringify({ event, audio }) }) }
    close() { this.closed = true }
  }
  t.after(() => {
    page.hidden = true
    page.dispatchEvent(new Event('visibilitychange'))
    globalThis.WebSocket = before
    delete globalThis.document
    delete globalThis.location
  })
  let listen = false, changed
  const voice = {
    cursor: () => listen ? '9.2' : null,
    onChange(fn) { changed = fn },
    accept(data) { if (data?.snapshot?.voice?.line) played.push([data.seq, ...data.snapshot.voice.line.chunks[0]]) },
  }
  t.mock.method(globalThis, 'fetch', (path, init) => new Promise(resolve => requests.push({ path, init, resolve })))
  watch(v => seen.push(v), voice)
  sockets[0].send(message())
  listen = true
  changed()
  assert.equal(sockets[0].closed, true)
  assert.match(sockets[1].url, /notify=1&voice=2/)
  assert.equal(sockets[1].binaryType, 'arraybuffer')
  sockets[1].send(message())
  const quiet = { ...message(), snapshot: null }
  sockets[1].send(quiet)
  sockets[1].send(quiet)
  sockets[1].send(message())
  assert.deepEqual(seen.map(v => v.badge), ['LIVE', 'WAITING'])
  assert.equal(requests.length, 0)
  const event = { ...message(), seq: 2 }
  event.snapshot.flight = { crew: [], recent: [], cursor: 0 }
  event.snapshot.story = { text: 'Live', points: [] }
  event.snapshot.voice = { state: 'listening' }
  let frame
  sendUpdate({ send: data => { frame = data } }, { notify: true, binary: true }, {
    event, kind: 'user', line: { id: 9, first: 2, chunks: ['AQI='], end: true },
  })
  sockets[1].onmessage({ data: frame })
  assert.deepEqual(played, [[2, 1, 2]])
  assert.equal(seen.at(-1).story.kind, 'user')
  listen = false
  changed()
  sockets[1].onmessage({ data: frame })
  assert.equal(played.length, 1)
  assert.doesNotMatch(sockets[2].url, /voice=/)
  sockets[2].onmessage({ data: frame })
  assert.ok(sockets[2].closed)
  listen = true
  for (const data of [frame.slice(0, 2), frame.slice(0, 6), frame.slice(0, -1)]) {
    changed()
    sockets.at(-1).onmessage({ data })
    assert.ok(sockets.at(-1).closed)
  }
  assert.equal(requests.length, 0)
  assert.equal(played.length, 1)
})

test('activity follows the held turn, independently of the narrator, for opted-in viewers only', async (t) => {
  const db = database(t)
  const data = message()
  const s = data.snapshot
  s.flight = { cursor: 0, crew: [[1, 'codex', false], [2, 'claude', false]], recent: [] }
  s.codex.active = s.claude.active = 1
  s.story = { text: 'Update', points: [], app: 'claude', turn: 2 }
  const usage = { tokens: 12000, thinking: 400, costUsd: 0.12 }
  const line = s.activity = { app: 'codex', turn: 1, doing: 'editing', elapsed: 59, usage }
  for (const bad of [{turn: 2}, {doing: 'private'}, {usage: {...usage, costUsd: -1}}, {usage: {...usage, path: 'private'}}])
    assert.equal(valid({...s, activity: {...line, ...bad}}), false)
  const response = await flight(write(data), db)
  assert.equal(response.headers.get('X-PeekPal-Activity'), '1')
  const { statusText } = await import('../src/status.js')
  for (const version of ['4','5']) {
    const get = async (suffix) => (await flight(new Request(url + '?events=' + version + suffix), db)).json()
    assert.equal((await get('')).snapshot.activity, undefined)
    const event = update(await get('&activity=1'), null)
    assert.equal(event.pilot, 1)
    assert.deepEqual(statusText(event, 2), ['Codex is editing', '1m 01s · +1 more · 12.0k tokens · 400 thinking · ≈ $0.12'])
  }
  s.activity = { app:'claude', turn:2, doing:'completed', elapsed:3720, tools:1, usage:{tokens:999500, thinking:0, costUsd:null} }
  s.codex.active = s.claude.active = 0
  s.flight.crew = []
  delete s.story
  assert.ok(valid(s))
  assert.deepEqual(statusText(update(data), 5), ['Claude finished','1h 02m · 1 tool · 1.0M tokens · cost unavailable'])
  s.activity.usage.costUsd = 0.001
  assert.match(statusText(update(data))[1], /< \$0\.01$/)
})

test('new words reach new pages, and pages opened earlier get the old ones', async (t) => {
  const db = database(t)
  const { statusText } = await import('../src/status.js')
  const data = message()
  const s = data.snapshot
  s.flight = { cursor: 0, crew: [[2, 'claude', true]], recent: [] }
  s.codex.active = 0
  s.claude.active = s.claude.questions = 1
  const words = async (wants) => {
    const got = await (await flight(new Request(url + '?events=4&activity=' + wants), db)).json()
    assert.ok(valid(got.snapshot))
    return got.snapshot.activity.doing
  }
  s.activity = { app: 'claude', turn: 2, doing: 'waiting for you', elapsed: 5 }
  const response = await flight(write(data), db)
  assert.equal(response.headers.get('X-PeekPal-Status'), '2')
  assert.deepEqual([await words(1), await words(2)], ['using a tool', 'waiting for you'])
  assert.deepEqual(statusText(update(data), 1), ['Claude is waiting for you', '6s'])
  s.activity = { app: 'claude', turn: 2, doing: 'limited', elapsed: 5, tools: 1 }
  s.claude.active = s.claude.questions = 0
  s.flight.crew = []
  data.seq++
  assert.equal((await flight(write(data), db)).status, 200)
  assert.deepEqual([await words(1), await words(2)], ['stopped', 'limited'])
  // Only a page that knows the loop at the end of a turn gets it.
  s.flight = { cursor: 1, crew: [], recent: [[2, 'claude', 'turn.finished', 'completed', 'loop']] }
  data.seq++
  assert.equal((await flight(write(data), db)).status, 200)
  for (const [query, move] of [['4', ''], ['4&activity=1', ''], ['4&activity=2', ''], ['4&activity=3', 'loop'], ['5&activity=3', 'loop']]) {
    const got = await (await flight(new Request(url + '?events=' + query), db)).json()
    assert.equal(got.snapshot.flight.recent[0][4], move, query)
  }
  assert.deepEqual(statusText(update(data)), ['Claude hit its usage limit', '5s · 1 tool'])
  // Codex ended its turn with a question. The question matters more than another chat's result.
  s.flight.crew = [[3, 'codex', true]]
  s.codex.questions = 1
  assert.deepEqual(statusText(update(data)), ['Codex is waiting for you', 'Question waiting'])
})

// Advance the Worker clock without creating any viewer timers.
function quietSite(t) {
  const db = database(t), data = message()
  const s = data.snapshot
  s.flight = { crew: [], recent: [], cursor: 0 }
  s.story = { text: 'Ready', points: [] }
  s.voice = { state: 'listening' }
  let now = 100000
  const clock = {
    data, db, requests: 0,
    async muted() {
      return (await worker.fetch(new Request(url + '?events=4'), { DB: db })).json()
    },
    async publish() {
      data.seq++
      const r = await flight(write(data, clock.events ? { 'X-PeekPal-Events': '1' } : {}), db)
      assert.equal(r.status, 200)
      return (await r.json()) ?? 0
    },
    async get() {
      const headers = { 'X-PeekPal-Voice': '0.0' }
      const request = new Request(url + '?events=5', { headers })
      return (await worker.fetch(request, { DB: db })).json()
    },
    async advance(ms) { now += ms },
  }
  t.mock.method(Date, 'now', () => now)
  return clock
}

test('a reopened Site receives only the last generated headline until a replacement or Stop', async t => {
  const site = quietSite(t)
  site.events = true
  const { data, db } = site
  const snapshot = data.snapshot
  snapshot.story = { text: 'Build passed', original: 'Private original', points: [{ name: 'Private topic' }] }
  await site.publish()
  await site.advance(30000)
  // The first idle read can be from an older phone.
  assert.deepEqual(await site.muted(), { run: data.run, seq: data.seq, snapshot: null })
  const stored = () => JSON.parse(db.prepare('SELECT snapshot FROM flight').bind().first().snapshot)
  assert.deepEqual(stored(), { onChange: 1, listenUntil: null, headline: 'Build passed' })

  const page = new EventTarget(), sockets = [], seen = []
  page.documentElement = { hasAttribute: () => true }
  const before = globalThis.WebSocket
  globalThis.document = page
  globalThis.location = { href: 'https://example.test/' }
  globalThis.WebSocket = class {
    constructor(url) { this.url = url; sockets.push(this) }
    close() {}
  }
  t.after(() => {
    page.hidden = true
    page.dispatchEvent(new Event('visibilitychange'))
    globalThis.WebSocket = before
    delete globalThis.document
    delete globalThis.location
  })
  const read = (native = false, activity = 4) => new Promise((resolve, reject) => {
    const server = new EventTarget()
    server.readyState = 1
    server.send = frame => resolve(JSON.parse(frame))
    server.close = () => reject(Error('stream closed'))
    const stream = new URL(sockets.at(-1).url)
    stream.searchParams.set('activity', activity)
    subscribe(server, stream, db, native)
    t.after(() => server.dispatchEvent(new Event('close')))
  })
  watch(event => seen.push(event))
  assert.equal(seen.length, 0)
  assert.equal((await read(true, 3)).headline, undefined)
  assert.equal((await read(false, 3)).headline, undefined)
  assert.deepEqual(await read(true), {event:{run:data.run, seq:data.seq, snapshot:null}, audio:0, headline:'Build passed'})
  const receive = async () => sockets.at(-1).onmessage({ data: JSON.stringify(await read()) })
  await receive()
  assert.deepEqual(seen.at(-1), { title: 'Build passed', detail: 'Last update', badge: 'WAITING', pilot: 0, run: data.run })
  snapshot.story = { text: 'Plain agent message', points: [] }
  await site.publish()
  await site.advance(30000)
  await receive()
  assert.equal(seen.at(-1).title, 'Waiting for updates')
  assert.equal(stored().headline, undefined)
  assert.equal((await read(true)).headline, undefined)
  snapshot.story = { text: 'New headline', points: [], original: 'Another private message' }
  await site.publish()
  await site.advance(30000)
  await receive()
  assert.equal(seen.at(-1).title, 'New headline')
  data.snapshot = null
  await site.publish()
  await receive()
  assert.equal(seen.at(-1).badge, 'OFFLINE')
  assert.equal(stored(), null)
})

test('event-only sharing stays quiet, forgets private content and delivers the first new voice line', async t => {
  const site = quietSite(t)
  site.events = true
  const { data, db } = site
  const s = data.snapshot
  assert.equal(await site.publish(), 0)
  const first = await site.muted()
  assert.equal(first.snapshot.onChange, undefined)
  await site.advance(30000)
  const quiet = { ...data, snapshot: null }
  assert.deepEqual(await site.muted(), quiet)
  const waiting = update(quiet, first)
  assert.equal(waiting.title, 'Ready')
  assert.equal(waiting.badge, 'WAITING')
  assert.equal(waiting.activity, undefined)
  assert.equal(update(quiet, null).title, 'Waiting for updates')
  assert.equal(update({ ...quiet, seq: quiet.seq + 1 }, first).story, undefined)
  assert.equal(update({ ...quiet, run: 'b'.repeat(32) }, first).story, undefined)
  const row = () => JSON.parse(db.prepare('SELECT snapshot FROM flight').bind().first().snapshot)
  assert.deepEqual(row(), { onChange: 1, listenUntil: null })
  assert.equal((await flight(write(data), db)).status, 409)
  assert.deepEqual(await site.get(null), quiet)
  await site.advance(6000)
  s.story.text = 'First after silence'
  assert.ok((await site.publish()) > 0)
  assert.equal((await site.get()).snapshot.story.text, s.story.text)
  s.voice.line = { id: 1, first: 0, chunks: ['AQI='], end: true }
  await site.publish()
  assert.deepEqual((await site.get()).snapshot.voice.line, s.voice.line)
  await site.advance(30000)
  assert.equal((await site.muted()).snapshot, null)
  assert.equal(row().voice, undefined)
  delete s.voice.line
  assert.equal(await site.publish(), 0)
  data.snapshot = null
  await site.publish()
  assert.equal(await site.get(), null)
})

test('only the requesting viewer gets the current branch and worktree count, once', async t => {
  const db = database(t), source = message(), id = 'b'.repeat(32)
  const request = (key = id) => new Request(url, { headers: { 'X-PeekPal-Changes': source.run + '.' + key } })
  const data = { branch: 'topic/test', worktrees: 2, untracked: 1, uncommitted: { files: 1, added: 20, deleted: 0 } }
  await flight(write(source), db, 1)
  assert.equal((await flight(request(), db, 2)).status, 202)
  const next = await flight(write({ ...source, seq: 2 }), db, 3)
  assert.equal(next.headers.get('X-PeekPal-Changes'), id)
  const send = data => flight(write({ ...source, seq: 3, changes: { id, data } }), db, 4)
  assert.equal((await send({ ...data, path: 'private' })).status, 400)
  assert.equal((await send(data)).status, 200)
  assert.deepEqual((await (await flight(new Request(url), db, 5)).json()).snapshot, source.snapshot)
  assert.equal((await flight(request('c'.repeat(32)), db, 6)).status, 409)
  assert.deepEqual(await (await flight(request(), db, 7)).json(), data)
  assert.equal((await flight(request(), db, 8)).status, 202)
  assert.equal((await flight(write({ ...source, seq: 4 }), db, 13000)).headers.get('X-PeekPal-Changes'), null)
})

test(
  'headless desktop answers a quiet Node flight twice across publisher disconnect',
  { timeout: 60000 },
  async (t) => {
    const { start } = await import('../../relay/src/http.mjs')
    const { openStore } = await import('../../relay/src/store.mjs')
    const { home, project, env } = storyHome(t)
    const app = join(home, 'app'),
      file = join(home, 'relay.db')
    const git = (...args) => execFileSync('git', args, { cwd: project, env })
    git('init', '-q', '-b', 'idle-test')
    git('-c', 'user.name=Test', '-c', 'user.email=test@example.org', 'commit', '-qm', 'start', '--allow-empty')
    writeFileSync(join(project, 'new.txt'), 'test')
    installForTest(app, env)
    const args = ['--headless', '--path', app, '--log-file', join(home, 'idle.log')]
    execFileSync(godot, [...args, '--import'], { env, timeout: 25000, stdio: 'pipe' })
    const db = openStore(file)
    env.PROBE_KEY = db.publisher()
    db.close()
    const relay = await start({ file, port: 0 })
    env.PROBE_URL = relay.origin
    env.PROBE_REPO = project
    const child = spawn(
      godot,
      [
        ...args,
        '--script',
        join(import.meta.dirname, 'idle-publisher.gd'),
        '--',
        ...fixtureArgs(env),
        '--project=' + project,
        '--view=plane',
      ],
      { env, timeout: 30000 },
    )
    let log = ''
    for (const stream of [child.stdout, child.stderr]) stream.on('data', (buf) => (log += buf))
    const exit = new Promise((resolve) => child.once('exit', resolve))
    try {
      const read = (headers = {}) =>
        fetch(relay.origin + '/api/flight', { headers: { Authorization: 'PeekPalRead ' + 'f'.repeat(64), ...headers } })
      let live
      for (let i = 0; i < 60 && !live; i++) {
        await wait(100)
        const response = await read()
        if (response.ok) live = await response.json()
      }
      assert.ok(live?.snapshot?.ready, log)
      await wait(11000)
      const quiet = await (await read()).json()
      assert.deepEqual(quiet, { run: live.run, seq: live.seq, snapshot: null }, log)
      for (const letter of ['a', 'b']) {
        const headers = { 'X-PeekPal-Changes': quiet.run + '.' + letter.repeat(32) }
        let result = await read(headers)
        assert.equal(result.status, 202)
        for (let i = 0; i < 55 && result.status === 202; i++) {
          await wait(120)
          result = await read(headers)
        }
        assert.equal(result.status, 200, log)
        assert.deepEqual(await result.json(), {
          branch: 'idle-test',
          worktrees: 1,
          untracked: 1,
          uncommitted: { files: 0, added: 0, deleted: 0 },
        })
        assert.deepEqual(await (await read()).json(), quiet)
      }
      assert.equal(await exit, 0, log)
      assert.doesNotMatch(log, /SCRIPT ERROR|ERROR:/)
    } finally {
      child.kill()
      await exit
      await relay.close()
    }
  },
)

test('Sites publisher only receives its own pending Git ID across quiet cleanup', async (t) => {
  const db = database(t),
    now = Date.now()
  const key = '1'.repeat(64),
    other = '2'.repeat(64)
  const hash = (k) => createHash('sha256').update(k).digest('hex')
  const env = { DB: db, PEEKPAL_PUBLISHER_SHA256: hash(key), PEEKPAL_WINDOWS_PUBLISHER_SHA256: hash(other) }
  const project = 'e'.repeat(32),
    id = 'f'.repeat(32),
    source = message()
  const headers = { 'X-PeekPal-Publisher': key, 'X-PeekPal-Project': project, 'X-PeekPal-Events': '1' }
  const upgrade = (h) =>
    new Request('https://example.test/api/publisher', {
      headers: {
        Upgrade: 'websocket',
        'X-PeekPal-Run': source.run,
        'X-PeekPal-Project': project,
        ...h,
      },
    })
  for (const h of [{}, { ...headers, Origin: url }, { ...headers, 'X-PeekPal-Publisher': '3'.repeat(64) }])
    assert.equal((await worker.fetch(upgrade(h), env)).status, 403)
  const post = (data, h = headers) => worker.fetch(write(data, h), env)
  assert.equal((await post(source)).headers.get('X-PeekPal-Project'), project)
  const ask = (run = project, at = now) =>
    flight(new Request(url, { headers: { 'X-PeekPal-Changes': run + '.' + id } }), db, at)
  const state = () => db.prepare('SELECT * FROM flight WHERE id=?').bind(1).first()
  const lease = state()
  const get = async (at) => (await flight(new Request(url), db, at)).json()
  assert.deepEqual(await get(now), { ...source, run: project })
  assert.equal((await ask()).status, 202)
  assert.deepEqual(await get(lease.received + 10001), { run: project, seq: 1, snapshot: null })
  const sent = []
  class Socket extends EventTarget {
    readyState = 1
    send(value) {
      sent.push(value)
    }
    close(code) {
      this.code = code
      this.readyState = 3
      this.dispatchEvent(new Event('close'))
    }
  }
  for (const run of [source.run, lease.run]) {
    const socket = new Socket()
    publisherSocket(socket, db, run, project)
    await wait(0)
    if (run === source.run) assert.equal(socket.code, 1008)
    socket.close()
  }
  assert.deepEqual(sent, [id])
  const data = { branch: 'work', worktrees: 2, untracked: 0, uncommitted: { files: 1, added: 5, deleted: 2 } }
  const answer = { run: source.run, changes: { id, data } }
  assert.equal((await post(answer, { ...headers, 'X-PeekPal-Publisher': other })).status, 409)
  assert.equal((await post(answer)).status, 200)
  assert.equal((await post(answer)).status, 409)
  assert.equal(state().received, lease.received)
  assert.deepEqual(await get(lease.received + 10002), { run: project, seq: 1, snapshot: null })
  const results = await Promise.all([ask(), ask()])
  assert.deepEqual(results.map((r) => r.status).sort(), [200, 409])
  assert.deepEqual(await results.find((r) => r.status === 200).json(), data)
  assert.equal((await ask()).status, 202)
  await get(now + 13000)
  assert.equal((await post(answer)).status, 409)
  assert.equal((await ask()).status, 202)
  const next = '9'.repeat(32)
  assert.equal((await post({ ...source, seq: 2 }, { ...headers, 'X-PeekPal-Project': next })).status, 200)
  assert.equal((await ask()).status, 409)
  assert.equal((await post(answer)).status, 409)
  assert.equal((await ask(next)).status, 202)
  db.prepare('UPDATE flight SET received=?').bind(now - lifetime - 1).run()
  const otherHeaders = { ...headers, 'X-PeekPal-Publisher': other, 'X-PeekPal-Project': '8'.repeat(32) }
  assert.equal((await post(source, otherHeaders)).status, 200)
  const tap = run => worker.fetch(new Request(url, { headers: { 'X-PeekPal-Changes': run + '.' + id } }), env)
  assert.equal((await tap(next)).status, 202)
  assert.equal((await tap(otherHeaders['X-PeekPal-Project'])).status, 202)
  assert.equal((await post(answer, { ...otherHeaders, 'X-PeekPal-Project': next })).status, 409)
  assert.equal((await post(answer, otherHeaders)).status, 200)
  assert.equal((await tap(otherHeaders['X-PeekPal-Project'])).status, 200)
  assert.equal((await tap(next)).status, 202)
  assert.equal((await post({ ...source, seq: 3, snapshot: null }, otherHeaders)).status, 200)
  assert.equal((await tap(otherHeaders['X-PeekPal-Project'])).status, 409)
  assert.equal((await tap(next)).status, 202)
})

test('hosted Git gesture stays available across idle and a fresh waiting connection', () => {
  const live = message()
  const quiet = { ...live, snapshot: null }
  for (const event of [update(live), update(quiet, live), update(quiet)])
    assert.equal(canAsk({ ...event, run: live.run }), true)
  assert.equal(canAsk(update(null)), false)
  assert.equal(canAsk({ badge: 'PAUSED', run: live.run }), false)
})
