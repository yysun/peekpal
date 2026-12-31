// Exercise actual HTTP, WebSocket and CLI clients against an isolated SQLite database.
import test from 'node:test'
import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { EventEmitter, once } from 'node:events'
import { mkdtempSync, rmSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { tmpdir } from 'node:os'
import { DatabaseSync } from 'node:sqlite'
import { execFileSync } from 'node:child_process'
import WebSocket from 'ws'
import { start } from '../server.mjs'
import { openStore } from '../src/store.mjs'
import { flight, subscribe } from '../src/worker.mjs'
import { lifetime } from '../src/schema.mjs'

const totals = { active: 0, failed: 0, tools: 0, questions: 0 }
const snapshot = {
  ready: true,
  lead: 'claude',
  kind: 'tool',
  commits: 0,
  codex: totals,
  claude: { ...totals, active: 1 },
  flight: { cursor: 1, recent: [[1, 'claude', 'turn.started', '', 'waggle']], crew: [[1, 'claude', false]] },
  story: { text: 'Test flight', points: [], app: 'claude', turn: 1 },
}
const sample = { run: 'a'.repeat(32), seq: 1, snapshot }

test(
  'one-time viewer pairing, authenticated push, SQLite recovery, expiry and revocation',
  { timeout: 18000 },
  async (t) => {
    const dir = mkdtempSync(join(tmpdir(), 'peekpal-test-'))
    const file = join(dir, 'db.sqlite')
    let server
    const admin = (name) =>
      execFileSync(process.execPath, [join(import.meta.dirname, '../server.mjs'), name], {
        env: { ...process.env, PEEKPAL_DB: file },
        encoding: 'utf8',
        stdio: 'pipe',
      }).trim()
    const sql = new DatabaseSync(file)
    t.after(async () => {
      await server?.close()
      sql.close()
      rmSync(dir, { recursive: true, force: true })
    })
    const launch = async () => {
      server = await start({ file, port: 0, host: '127.0.0.1', origin: undefined })
    }
    await launch()
    const secret = admin('publisher')
    const expiredCode = admin('pair')
    sql.exec("UPDATE access SET expires=0 WHERE role='pair'")
    const pair = (input) =>
      fetch(server.origin + '/pair', {
        method: 'POST',
        redirect: 'manual',
        headers: { Origin: server.origin },
        body: new URLSearchParams({ code: input }),
      })
    assert.match(await (await fetch(server.origin)).text(), /Pair this browser/)
    assert.equal((await pair('bad')).status, 403)
    assert.equal((await pair(expiredCode)).status, 403)
    const shortSession = await pair(admin('pair'))
    const expiredCookie = shortSession.headers.get('set-cookie').split(';')[0]
    sql.exec('UPDATE viewers SET expires=0')
    assert.equal((await fetch(server.origin + '/api/flight', { headers: { cookie: expiredCookie } })).status, 401)
    const code = admin('pair')
    const response = await pair(code)
    assert.equal(response.status, 303)
    assert.equal((await pair(code)).status, 403)
    const cookie = response.headers.get('set-cookie').split(';')[0]
    for (const path of ['/manifest.webmanifest', '/plane-180.png', '/plane-192.png', '/plane-512.png']) {
      assert.equal((await fetch(server.origin + path)).status, 401)
      const asset = await fetch(server.origin + path, { headers: { cookie } })
      assert.equal(asset.status, 200)
      assert.equal(asset.headers.get('cache-control'), 'private, no-store')
      assert.equal(asset.headers.get('content-type'), path.endsWith('.png') ? 'image/png' : 'application/manifest+json')
      assert.deepEqual(Buffer.from(await asset.arrayBuffer()), readFileSync(new URL('../public' + path, import.meta.url)))
    }
    assert.equal((await fetch(server.origin + '/sw.js', { headers: { cookie } })).status, 404)
    const music = (headers) => fetch(server.origin + '/music/1', { headers })
    assert.equal((await music()).status, 401)
    const track = await music({ cookie })
    assert.equal(track.headers.get('content-type'), 'audio/mpeg')
    assert.ok((await track.arrayBuffer()).byteLength > 250000)
    for (const index of [12, 13, 14, 15, 16, 17, 18, 19, 20]) {
      const url = server.origin + '/music/' + index
      assert.equal((await fetch(url)).status, 401)
      const song = await fetch(url, { headers: { cookie } })
      assert.equal(song.headers.get('content-type'), 'audio/mpeg')
      assert.deepEqual(Buffer.from(await song.arrayBuffer()), readFileSync(new URL('../public/music/' + index + '.mp3', import.meta.url)))
    }
    assert.equal((await fetch(server.origin + '/music/21', { headers: { cookie } })).status, 404)
    assert.match(response.headers.get('set-cookie'), /HttpOnly; SameSite=Lax/)
    for (const value of [secret, code, cookie.split('=')[1]]) assert.ok(!readFileSync(file).includes(value))
    const page = await fetch(server.origin, { headers: { cookie } })
    assert.equal(page.headers.get('cache-control'), 'private, no-store')
    const html = await page.text()
    assert.match(html, /<html lang="en" data-relay-stream>/)
    assert.match(html, /rel="manifest" href=".\/manifest.webmanifest" crossorigin="use-credentials"/)
    assert.doesNotMatch(html, /serviceWorker|peekpal-demo/)
    const get = (headers = { cookie }) => fetch(server.origin + '/api/flight?events=4', { headers })
    const post = (value, extra = {}) =>
      fetch(server.origin + '/api/flight', {
        method: 'POST',
        body: JSON.stringify(value),
        headers: { Authorization: 'Bearer ' + secret, 'Content-Type': 'application/json', ...extra },
      })
    assert.equal((await get({})).status, 401)
    assert.equal((await post(sample, { Authorization: 'Bearer ' + cookie.split('=')[1] })).status, 401)
    assert.equal((await post(sample, { Origin: server.origin })).status, 403)
    assert.equal((await post({ ...sample, extra: 'no' })).status, 400)
    assert.equal((await post('a'.repeat(66000))).status, 413)
    const connect = (origin = server.origin, token = cookie) =>
      new WebSocket(server.origin.replace('http:', 'ws:') + '/api/stream', { origin, headers: { cookie: token } })
    for (const ws of [connect('https://wrong.invalid'), connect(server.origin, '')]) {
      const [error] = await once(ws, 'error')
      assert.match(error.message, /403/)
    }
    const next = async (ws) => JSON.parse((await once(ws, 'message'))[0])
    const first = connect(),
      second = connect()
    assert.deepEqual(await Promise.all([next(first), next(second)]), [null, null])
    const both = Promise.all([next(first), next(second)])
    const key = 'c'.repeat(64)
    const mobile = { Authorization: 'PeekPalRead ' + key }
    const grant = { 'X-PeekPal-Phone': createHash('sha256').update(key).digest('hex') }
    assert.equal((await get(mobile)).status, 401)
    assert.equal((await post(sample, grant)).status, 200)
    assert.deepEqual(await (await get(mobile)).json(), sample)
    const socketUrl = () => server.origin.replace('http:', 'ws:') + '/api/stream?activity=3&notify=1&voice=1'
    const paired = new WebSocket(socketUrl(), { headers: mobile })
    assert.deepEqual(await next(paired), { event: sample, audio: 0 })
    for (const headers of [{ Authorization: 'Bearer ' + secret }, { ...mobile, Origin: server.origin }]) {
      const [error] = await once(new WebSocket(socketUrl(), { headers }), 'error')
      assert.match(error.message, /403/)
    }
    assert.equal((await get({ ...mobile, Origin: server.origin })).status, 401)
    assert.equal((await get({ Authorization: 'PeekPalRead ' + secret })).status, 401)
    assert.equal((await post(sample, mobile)).status, 401)
    assert.equal((await post(sample, { Authorization: 'Bearer ' + key })).status, 401)
    assert.deepEqual(await both, [sample, sample])
    assert.deepEqual(await (await get()).json(), sample)
    assert.equal((await post(sample)).status, 409)
    assert.equal((await post({ ...sample, run: 'b'.repeat(32) })).status, 409)
    assert.equal((await get(mobile)).status, 200)
    await server.close()
    await launch()
    assert.equal((await get(mobile)).status, 401)
    const restored = connect()
    assert.deepEqual(await next(restored), sample)
    // Pages opened before new status words keep a feed they accept.
    const feeds = ['', '?activity=1', '?activity=2', '?activity=3'].map(
      (query) => new WebSocket(server.origin.replace('http:', 'ws:') + '/api/stream' + query, { origin: server.origin, headers: { cookie } }),
    )
    await Promise.all(feeds.map(next))
    const limited = structuredClone(sample)
    limited.seq = 2
    limited.snapshot.flight = { ...snapshot.flight, recent: [[1, 'claude', 'turn.finished', 'completed', 'loop']] }
    limited.snapshot.activity = { app: 'claude', turn: 1, doing: 'limited', elapsed: 1, tools: 1 }
    const words = Promise.all([...feeds.map(next), next(restored)])
    const accepted = await post(limited)
    assert.equal(accepted.status, 200)
    assert.equal(accepted.headers.get('x-peekpal-status'), '2')
    const got = (await words).map(({ snapshot }) => [snapshot.activity?.doing, snapshot.flight.recent[0][4]])
    assert.deepEqual(got, [[undefined, ''], ['stopped', ''], ['limited', ''], ['limited', 'loop'], [undefined, '']])
    for (const ws of feeds) ws.close()
    const removed = next(restored)
    await post({ ...sample, seq: 3, snapshot: null })
    assert.equal(await removed, null)
    const fresh = next(restored)
    await post({ ...sample, seq: 4 }, grant)
    assert.equal((await get(mobile)).status, 200)
    const phoneSocket = new WebSocket(socketUrl(), { headers: mobile })
    assert.equal((await next(phoneSocket)).event.seq, 4)
    const denied = once(phoneSocket, 'close')
    const demand = { 'X-PeekPal-Changes': sample.run + '.' + 'd'.repeat(32) }
    assert.equal((await get(demand)).status, 401)
    assert.equal((await get({ ...mobile, ...demand })).status, 202)
    const requested = await post({ ...sample, seq: 5 })
    assert.equal(requested.headers.get('X-PeekPal-Changes'), 'd'.repeat(32))
    assert.equal((await denied)[0], 1008)
    assert.equal((await get(mobile)).status, 401)
    assert.equal((await fresh).seq, 4)
    const expired = next(restored)
    sql.prepare('UPDATE flight SET received=?').run(Date.now() - lifetime)
    assert.equal(await expired, null)
    assert.equal(await (await get()).json(), null)
    const listen = async (cursor) =>
      (await fetch(server.origin + '/api/flight?events=5', {
        headers: cursor ? { cookie, 'X-PeekPal-Voice': cursor } : { cookie },
      })).json()
    const voice = { state: 'ready' }
    const spoken = (seq) => ({ ...sample, seq, snapshot: { ...snapshot, voice } })
    const ready = next(restored)
    const phoneVoice = (cursor, extra = {}) => fetch(server.origin + '/api/flight?events=5', {
      headers: { ...mobile, 'X-PeekPal-Voice': cursor, ...extra },
    })
    await post(spoken(5), grant)
    assert.equal((await ready).snapshot.voice, undefined)
    assert.equal((await phoneVoice('0.0', { Origin: server.origin })).status, 401)
    assert.equal((await phoneVoice('0.0', { Authorization: 'PeekPalRead ' + secret })).status, 401)
    assert.equal((await (await phoneVoice('bad')).json()).snapshot.voice, undefined)
    assert.deepEqual((await (await phoneVoice('0.0')).json()).snapshot.voice, voice)
    assert.deepEqual((await listen('0.0')).snapshot.voice, voice)
    const pcm = Buffer.alloc(24000).toString('base64')
    voice.state = 'listening'
    voice.line = { id: 7, first: 0, end: true, chunks: Array(5).fill(pcm) }
    const muted = next(restored)
    const listening = new WebSocket(socketUrl(), { origin: server.origin, headers: { cookie } })
    assert.equal((await next(listening)).audio, 0)
    const notice = next(listening)
    assert.ok((await (await post(spoken(6), grant)).json()) > 0)
    const announced = await notice
    assert.equal(announced.audio, 7)
    assert.equal(announced.event.snapshot.voice.line, undefined)
    assert.equal((await muted).snapshot.voice, undefined)
    assert.equal((await (await phoneVoice('7.4')).json()).snapshot.voice.line.chunks.length, 1)
    assert.equal((await (await get(mobile)).json()).snapshot.voice, undefined)
    assert.equal((await listen('7.4')).snapshot.voice.line.chunks.length, 1)
    assert.equal((await listen()).snapshot.voice.line, undefined)
    assert.equal((await (await get()).json()).snapshot.voice, undefined)
    const closed = once(restored, 'close')
    admin('forget')
    assert.equal((await closed)[0], 1008)
    assert.equal((await music({ cookie })).status, 401)
    assert.equal(JSON.parse(sql.prepare('SELECT snapshot FROM flight').get().snapshot).voice.line, undefined)
    assert.equal((await get()).status, 401)
    assert.equal((await post({ ...sample, seq: 7 }, grant)).status, 200)
    sql.prepare('UPDATE flight SET received=?').run(Date.now() - lifetime)
    const offline = await get(mobile)
    assert.equal(offline.status, 200)
    assert.equal(await offline.json(), null)
    assert.equal((await get({ Authorization: 'PeekPalRead ' + secret })).status, 401)
    admin('publisher')
    assert.equal((await phoneVoice('7.4')).status, 401)
    assert.equal((await get(mobile)).status, 401)
    assert.equal((await post(sample)).status, 401)
  },
)

// Use real Node upgrades and the Worker subscription with its own isolated DB.
for (const site of [false, true]) test((site ? 'Site' : 'Node') + ' streams raw voice independently to two listeners', { timeout: 12000 }, async t => {
  const root = mkdtempSync(join(tmpdir(), 'peekpal-binary-'))
  const file = join(root, 'relay.sqlite'), db = openStore(file)
  const server = site ? null : await start({ file, host: '127.0.0.1', port: 0, origin: undefined })
  const origin = server?.origin ?? 'https://fixture.invalid'
  const token = db.publisher(), phone = 'b'.repeat(64), cookie = 'peekpal=' + db.accept(db.pair())
  const clients = []
  t.after(async () => {
    for (const socket of clients) socket.close()
    await server?.close()
    db.close()
    rmSync(root, { recursive: true, force: true })
  })
  class LocalSocket extends EventEmitter {
    readyState = 1
    addEventListener(...args) { this.on(...args) }
    send(data) { this.emit('frame', Buffer.from(data), typeof data !== 'string') }
    close() { this.readyState = 3; this.emit('close') }
  }
  function connect(native, voice) {
    const url = new URL('/api/stream?activity=3&notify=1' + (voice ? '&voice=2' : ''), origin)
    url.protocol = 'ws:'
    const socket = site ? new LocalSocket() : new WebSocket(url, native ?
      { headers: { authorization: 'PeekPalRead ' + phone } } : { origin, headers: { cookie } })
    clients.push(socket)
    if (site) subscribe(socket, url, db)
    return socket
  }
  const next = socket => once(socket, site ? 'frame' : 'message')
  const voice = { state: 'ready' }
  let seq = 0
  async function publish(grant = true, project) {
    const body = JSON.stringify({ ...sample, seq: ++seq, snapshot: { ...snapshot, voice } })
    const request = new Request(origin + '/api/flight', { method: 'POST', body, headers: {
      authorization: 'Bearer ' + token, 'Content-Type': 'application/json', 'Content-Length': String(body.length),
      ...(project ? { 'X-PeekPal-Project': project, 'X-PeekPal-Events': '1' } : {}),
      'X-PeekPal-Phone': grant ? createHash('sha256').update(phone).digest('hex') : '',
    } })
    const response = site ? await flight(request, db) : await fetch(request)
    assert.equal(response.status, 200)
  }
  await publish()
  const a = connect(true, true), b = connect(false, true), quiet = connect(false, false)
  for (const [data, binary] of await Promise.all([a,b,quiet].map(next))) {
    assert.equal(binary, false)
    assert.equal(JSON.parse(data).audio, 0)
  }
  async function send(listeners, id, first, chunks, end, expectedFirst, expected) {
    const frames = Promise.all([...listeners, quiet].map(next))
    voice.state = 'listening'
    voice.line = { id, first, chunks: chunks.map(c => c.toString('base64')), end }
    await publish()
    const received = await frames
    const [activity, binary] = received.pop()
    assert.equal(binary, false)
    assert.equal(JSON.parse(activity).event.snapshot.voice, undefined)
    for (const [data, raw] of received) {
      assert.equal(raw, true)
      const offset = 4 + data.readUInt32LE()
      const meta = JSON.parse(data.subarray(4, offset))
      assert.equal(meta.event.snapshot.voice.line, undefined)
      assert.deepEqual([meta.event.seq, meta.audio, meta.first, meta.end], [seq, id, expectedFirst, end])
      assert.deepEqual(data.subarray(offset), Buffer.concat(expected))
    }
  }
  const short = Buffer.from([1, 2]), full = Buffer.alloc(24000, 4)
  await send([a,b], 1, 0, [short], true, 0, [short])
  await send([a,b], 2, 0, [full], false, 0, [full])
  b.close()
  await send([a], 2, 0, [full, short], true, 1, [short])
  if (!site) {
    // Switching projects changes the Git request scope but keeps a paired listener.
    voice.state = 'ready'
    delete voice.line
    for (const project of ['a'.repeat(32), 'b'.repeat(32)]) {
      const frame = next(a)
      await publish(true, project)
      assert.equal(JSON.parse((await frame)[0]).event.run, project)
    }
    const closed = once(a, 'close')
    await publish(false)
    assert.equal((await closed)[0], 1008)
  }
})
