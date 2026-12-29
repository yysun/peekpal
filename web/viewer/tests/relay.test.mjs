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
import { storyHome } from '../../../tests/story-home.js'
import { godot, install } from '../../../tests/app.js'
import worker, { flight } from '../../relay/src/worker.mjs'
import { capture } from '../capture.mjs'
import { maneuver, sample as poseAt, shuffle } from '../src/motion.js'
import { update, watch } from '../src/live.js'
import { valid, lifetime } from '../../relay/src/schema.mjs'

function database(t) {
  const db = new DatabaseSync(':memory:')
  t.after(() => db.close())
  db.exec(readFileSync(new URL('../../relay/drizzle/0000_flight.sql', import.meta.url), 'utf8'))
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
      '--project=' + project,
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
  const data = capture(),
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
  const data = capture()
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
  const data = capture()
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

test('web viewer connects on open, retries a dropped request and resumes when visible', async (t) => {
  const page = new EventTarget()
  page.hidden = false
  globalThis.document = page
  t.after(() => {
    delete globalThis.document
  })
  const events = [],
    calls = []
  let retry
  t.mock.method(globalThis, 'setTimeout', (fn, ms) => {
    if (ms === 2000) retry = fn
    return 0
  })
  t.mock.method(globalThis, 'fetch', async (path, options) => {
    calls.push({ path, options })
    if (calls.length === 1) throw Error('offline')
    const sample = message()
    sample.seq = calls.length
    if (calls.length === 3) sample.snapshot.codex.tools = 2
    return Response.json(sample)
  })
  watch((event) => events.push(event))
  await wait(0)
  assert.equal(events.at(-1).badge, 'OFFLINE')
  assert.equal(calls[0].path, '/api/flight?events=4&activity=3')
  assert.equal(calls[0].options.redirect, 'manual')
  await retry()
  assert.equal(events.at(-1).badge, 'LIVE')
  page.hidden = true
  page.dispatchEvent(new Event('visibilitychange'))
  assert.equal(calls.length, 2)
  assert.ok(calls[1].options.signal.aborted)
  page.hidden = false
  page.dispatchEvent(new Event('visibilitychange'))
  await wait(0)
  assert.equal(calls.length, 3)
  assert.equal(events.at(-1).badge, 'LIVE')
  assert.deepEqual(events.at(-1).cues, [])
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
    env.PEEKPAL_HOME = store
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
          '--project=' + project,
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
      res.writeHead(result.status, { 'Content-Type': 'application/json' }).end(await result.text())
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
      [join(import.meta.dirname, '../../relay/authorize.sh'), 'https://fixture.owner.chatgpt.site'],
      {
        env,
        cwd: project,
        input: 'fixture-only\n',
      },
    )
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
    await until((s) => s.codex.active === 1 && s.claude.active === 1)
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
  current.snapshot.story = { ...story, points: [{ name: 'Changed' }] }
  assert.equal((await flight(write(current), db)).status, 200)
  assert.deepEqual(update(await get(3), packet).story.points, [{ name: 'Changed' }])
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
      '--project=' + project,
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

test('opting in moves from push to a private cursor and restores push on mute', async (t) => {
  const page = new EventTarget()
  page.documentElement = { hasAttribute: () => true }
  const before = globalThis.WebSocket
  globalThis.document = page
  globalThis.location = { href: 'https://example.test/' }
  const sockets = [],
    requests = [],
    played = []
  globalThis.WebSocket = class {
    constructor() {
      sockets.push(this)
    }
    close() {
      this.closed = true
    }
  }
  t.after(() => {
    page.hidden = true
    page.dispatchEvent(new Event('visibilitychange'))
    globalThis.WebSocket = before
    delete globalThis.document
    delete globalThis.location
  })
  let listen = false,
    changed
  const voice = {
    header: () => (listen ? '9.2' : null),
    onChange(fn) {
      changed = fn
    },
    accept(data, cursor) {
      played.push([data?.seq, cursor])
    },
  }
  t.mock.method(globalThis, 'fetch', async (path, init) => {
    requests.push([path, init.headers])
    return Response.json(message())
  })
  const seen = []
  watch((v) => seen.push(v), voice)
  sockets[0].onmessage({ data: JSON.stringify(message()) })
  assert.equal(requests.length, 0)
  listen = true
  changed()
  await wait(0)
  assert.equal(sockets[0].closed, true)
  assert.deepEqual(requests, [['/api/flight?events=5&activity=3', { 'X-PeekPal-Voice': '9.2' }]])
  assert.deepEqual(played, [[1, '9.2']])
  assert.equal(seen.length, 1)
  listen = false
  changed()
  assert.equal(sockets.length, 2)
  sockets[1].onmessage({ data: JSON.stringify({ ...message(), seq: 2 }) })
  assert.equal(seen.length, 2)
  const silent = { ...message(), seq: 2, snapshot: null }
  for (const packet of [silent, silent, { ...message(), seq: 2 }])
    sockets[1].onmessage({ data: JSON.stringify(packet) })
  assert.equal(seen.length, 3)
  assert.equal(seen.at(-1).badge, 'WAITING')
  sockets[1].onmessage({ data: JSON.stringify({ ...message(), seq: 3 }) })
  assert.equal(seen.at(-1).badge, 'LIVE')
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

test('muted reads wake one flight, internal reads and expired viewers do not', async t => {
  const db = database(t)
  const data = message()
  const publish = async (at, snapshot = data.snapshot) => {
    const response = await flight(write({ ...data, seq: at, snapshot }), db, at)
    assert.equal(response.status, 200)
    assert.equal(await response.json(), null)
    return Number(response.headers.get('X-PeekPal-Watch'))
  }
  assert.equal(await publish(1), 0)
  await flight(new Request(url), db, 2, false)
  assert.equal(await publish(3), 0)
  const read = await flight(new Request(url + '?events=4'), db, 4)
  assert.deepEqual((await read.json()).snapshot, data.snapshot)
  assert.equal(await publish(5), 11999)
  assert.deepEqual((await (await flight(new Request(url), db, 6)).json()).snapshot, data.snapshot)
  assert.equal(await publish(12005), 0)
  await flight(new Request(url), db, 12006)
  assert.equal(await publish(12007, null), 0)
  assert.equal(await (await flight(new Request(url), db, 12008)).json(), null)
})

// Advance only the Worker clock. The phone has one GET in flight at a time.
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
      if (clock.events) assert.equal(r.headers.get('X-PeekPal-Events'), '1')
      assert.equal(r.status, 200)
      return [Number(r.headers.get('X-PeekPal-Watch')), (await r.json()) ?? 0]
    },
    async get(wait = data.run + ':' + data.seq, cursor = '0.0', signal) {
      const headers = { 'X-PeekPal-Voice': cursor }
      if (wait) headers['X-PeekPal-Wait'] = wait
      clock.requests++
      const request = new Request(url + '?events=5', { headers, signal })
      return (await worker.fetch(request, { DB: db })).json()
    },
    async advance(ms) {
      now += ms
      await clock.tick?.(now)
    },
  }
  t.mock.method(Date, 'now', () => now)
  t.mock.method(globalThis, 'setTimeout', (fn, ms) => {
    assert.ok(ms > 0 && ms <= 320)
    return clock.advance(ms).then(fn)
  })
  return clock
}

test('locked phone leaves quiet reads open across skewed Mac heartbeats and stops renewing after Stop', async t => {
  const site = quietSite(t)
  const start = Date.now()
  assert.deepEqual(await site.publish(), [0, 0])
  let accepted = await site.get(null)
  let heartbeat = start + 4000, leases = [start + 12000, start + 12000]
  site.tick = async now => {
    if (now < heartbeat) return
    assert.ok(leases.every(expiry => expiry > now), 'Mac lost a viewer between heartbeats')
    const [watch, listen] = await site.publish()
    // Mac counts watch from POST start and voice from response receipt.
    leases = [now - 100 + watch, now + 100 + listen]
    heartbeat += 5000
  }
  while (Date.now() - start < 30000) {
    await site.advance(420) // phone wait plus 100 ms transport
    accepted = await site.get(accepted.run + ':' + accepted.seq)
    assert.deepEqual(accepted.snapshot, site.data.snapshot)
  }
  assert.ok(site.requests <= 9)
  t.diagnostic('Idle requests in first 30 s including primer: ' + site.requests)
  assert.ok(heartbeat > start + 30000)
  site.tick = async () => {
    site.data.snapshot.voice.line = { first: 0, id: 1, chunks: ['AQI='], end: true }
    await site.publish()
  }
  const line = (await site.get()).snapshot.voice.line
  assert.deepEqual(line.chunks, ['AQI='])
  delete site.data.snapshot.voice.line
  await site.get(null)
  const remaining = await site.publish()
  const stop = new AbortController()
  site.tick = () => stop.abort()
  const before = Date.now()
  assert.equal(await site.get(undefined, '1.1', stop.signal), null)
  assert.deepEqual(await site.publish(), remaining.map(ms => ms - (Date.now() - before)))
  site.tick = null
  await site.advance(12001)
  assert.deepEqual(await site.publish(), [0, 0])
})

for (const agent of ['codex', 'claude']) {
  test('quiet Sites GET wakes on ' + agent + ' activity, headlines and rolling voice', async t => {
    const site = quietSite(t), s = site.data.snapshot
    await site.publish()
    await site.get(null)
    const previous = site.data.run + ':' + site.data.seq
    const start = Date.now()
    s.story.text = 'Between requests'
    await site.publish()
    assert.equal((await site.get(previous)).snapshot.story.text, 'Between requests')
    for (const [wait, cursor] of [[null, '0.0'], ['bad', '0.0'], [site.data.run, 'bad']])
      await site.get(wait, cursor)
    assert.equal(Date.now(), start)
    site.tick = async () => {
      s[agent].active = 1
      await site.publish()
    }
    assert.equal((await site.get()).snapshot[agent].active, 1)
    assert.equal(Date.now() - start, 320)
    site.tick = null
    await site.get()
    assert.equal(Date.now() - start, 1320)
    site.tick = async () => {
      s.story.text = 'New headline'
      await site.publish()
    }
    assert.equal((await site.get()).snapshot.story.text, 'New headline')
    assert.equal(Date.now() - start, 1640)
    site.tick = async () => {
      s.voice.line = { id: 1, first: 0, end: true, chunks: ['AQI='] }
      await site.publish()
    }
    assert.deepEqual((await site.get()).snapshot.voice.line.chunks, ['AQI='])
    site.tick = null
    const speaking = Date.now()
    const chunks = Array.from({ length: 9 }, (_, i) => Buffer.alloc(24000, i).toString('base64'))
    const received = []
    for (let i = 0; i < chunks.length; i++) {
      const first = Math.max(0, i - 4)
      s.voice.line = { id: 2, first, end: i === 8, chunks: chunks.slice(first, i + 1) }
      await site.publish()
      const line = (await site.get(undefined, i ? '2.' + i : '1.1')).snapshot.voice.line
      received.push(...line.chunks)
    }
    assert.deepEqual(received, chunks)
    assert.equal(Date.now(), speaking)
    await site.advance(lifetime + 1)
    assert.equal(await site.get(), null)
  })
}

test('a cold publisher wakes for muted viewers, shares voice only on demand and can go idle again', async t => {
  const site = quietSite(t), live = site.data.snapshot
  const idle = { ...sample(), ready: false }
  site.data.snapshot = idle
  assert.deepEqual(await site.publish(), [0, 0])
  assert.equal((await site.muted()).snapshot.ready, false)
  await site.advance(5000)
  assert.deepEqual(await site.publish(), [7000, 0])
  site.data.snapshot = live
  assert.deepEqual(await site.publish(), [7000, 0])
  assert.equal((await site.muted()).snapshot.voice, undefined)
  await site.get(null)
  await site.advance(5000)
  assert.deepEqual(await site.publish(), [2000, 7000])
  await site.muted()
  await site.advance(8000)
  assert.deepEqual(await site.publish(), [4000, 0])
  await site.advance(5000)
  site.data.snapshot = idle
  assert.deepEqual(await site.publish(), [0, 0])
  assert.deepEqual((await site.muted()).snapshot, idle)
})

test('event-only sharing stays quiet, forgets private content and delivers the first new voice line', async t => {
  const site = quietSite(t)
  site.events = true
  const { data, db } = site
  const s = data.snapshot
  assert.deepEqual(await site.publish(), [0, 0])
  const first = await site.muted()
  assert.equal(first.snapshot.onChange, undefined)
  await site.advance(30000)
  const quiet = { ...data, snapshot: null }
  assert.deepEqual(await site.muted(), quiet)
  assert.equal(update(quiet, first).title, 'Waiting for updates')
  const row = () => JSON.parse(db.prepare('SELECT snapshot FROM flight').bind().first().snapshot)
  assert.deepEqual(row(), { onChange: 1, listenUntil: null })
  assert.equal((await flight(write(data), db)).status, 409)
  assert.deepEqual(await site.get(null), quiet)
  const waitAt = data.run + ':' + data.seq + ':quiet'
  const start = Date.now()
  while (Date.now() < start + 30000) {
    assert.deepEqual(await site.get(waitAt), quiet)
    await site.advance(420)
  }
  assert.ok(site.requests <= 8)
  let onset
  site.tick = async now => {
    site.tick = null
    onset = now
    s.story.text = 'First after silence'
    assert.ok((await site.publish())[1] > 0)
  }
  assert.equal((await site.get(waitAt)).snapshot.story.text, s.story.text)
  assert.equal(Date.now(), onset)
  s.voice.line = { id: 1, first: 0, chunks: ['AQI='], end: true }
  await site.publish()
  assert.deepEqual((await site.get()).snapshot.voice.line, s.voice.line)
  await site.advance(30000)
  assert.equal((await site.muted()).snapshot, null)
  assert.equal(row().voice, undefined)
  delete s.voice.line
  assert.deepEqual(await site.publish(), [0, 0])
  data.snapshot = null
  await site.publish()
  assert.equal(await site.get(), null)
})

test('a live cursor crossing the quiet threshold between reads returns immediately', async t => {
  const site = quietSite(t)
  site.events = true
  await site.publish()
  await site.get(null)
  await site.advance(9800)
  await site.get(null)
  await site.advance(420)
  const start = Date.now()
  assert.equal((await site.get()).snapshot, null)
  assert.equal(Date.now(), start)
  await site.get(site.data.run + ':' + site.data.seq + ':quiet')
  assert.equal(Date.now() - start, 5000)
})
