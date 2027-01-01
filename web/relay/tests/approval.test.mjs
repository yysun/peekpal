// Use a real operator process and an isolated database, including concurrent rotations.
import test from 'node:test'
import assert from 'node:assert/strict'
import { createHash, randomBytes } from 'node:crypto'
import { mkdtempSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { spawnSync } from 'node:child_process'
import { DatabaseSync } from 'node:sqlite'
import { once } from 'node:events'
import WebSocket from 'ws'
import { start } from '../server.mjs'

test('only a local approval and a live Mac together can replace the publisher', async t => {
  const dir = mkdtempSync(join(tmpdir(), 'relay-approval-'))
  const file = join(dir, 'db.sqlite')
  const server = await start({ file, host: '127.0.0.1', port: 0, origin: undefined })
  const db = new DatabaseSync(file)
  t.after(async () => {
    db.close()
    await server.close()
    rmSync(dir, { recursive: true, force: true })
  })
  const cli = (...args) => spawnSync(process.execPath, [join(import.meta.dirname, '../server.mjs'), ...args],
    { encoding: 'utf8', env: { ...process.env, PEEKPAL_DB: file } })
  // The synchronous operator CLI can outlive the server's idle socket between requests.
  const post = (path, body, headers) => fetch(server.origin + '/api/' + path, {
    method: 'POST', headers: { connection: 'close', ...headers }, body,
  })
  const key = () => randomBytes(32).toString('hex')
  const hash = value => createHash('sha256').update(value).digest('hex')
  const request = (secret, headers) => post('publisher/request', hash(secret), headers)
  const auth = secret => ({ authorization: 'Bearer ' + secret })
  const claim = async secret => (await post('publisher/claim', '', auth(secret))).status
  const publish = async secret => (await post('flight', '{}', auth(secret))).status
  const first = key(), next = key()
  for (const h of [{ origin: server.origin }, { cookie: 'peekpal=abc' }, { 'sec-fetch-site': 'same-origin' }]) {
    assert.equal((await request(first, h)).status, 403)
    assert.equal((await post('publisher/claim', '', { ...h, ...auth(first) })).status, 403)
  }
  assert.equal((await post('publisher/request', 'bad')).status, 400)
  assert.equal((await post('publisher/request', 'b'.repeat(65))).status, 413)
  const code = await (await request(first)).text()
  assert.match(code, /^[A-F0-9]{4}(-[A-F0-9]{4}){2}$/)
  assert.equal(await publish(first), 401)
  assert.equal(await claim(first), 202)
  assert.equal(cli('approve', code).status, 0)
  assert.equal(cli('approve', code).status, 1)
  assert.equal(await claim(key()), 410)
  assert.equal(await publish(first), 401)
  assert.equal(await claim(first), 200)
  assert.equal(await claim(first), 200)
  assert.equal(await publish(first), 400) // authenticated, invalid packet
  assert.equal(db.prepare("SELECT digest FROM access WHERE role='publisher'").get().digest, hash(first))
  const expire = () => db.exec("UPDATE access SET expires=1 WHERE expires IS NOT NULL")
  const stale = await (await request(next)).text()
  expire()
  assert.equal(cli('approve', stale, '--replace').status, 1)
  const late = await (await request(next)).text()
  assert.equal(cli('approve', late, '--replace').status, 0)
  expire()
  assert.equal(await claim(next), 410)
  const fresh = await (await request(next)).text()
  assert.match(cli('approve', fresh).stderr, /--replace/)
  assert.equal(cli('approve', fresh, '--typo').status, 2)
  assert.equal(await claim(next), 202)
  assert.equal(cli('approve', fresh, '--replace').status, 0)
  assert.equal(await publish(first), 400)
  const paired = await fetch(server.origin + '/pair', {
    method: 'POST', headers: { origin: server.origin }, redirect: 'manual',
    body: new URLSearchParams({ code: cli('pair').stdout.trim() }),
  })
  const cookie = paired.headers.get('set-cookie').split(';')[0]
  const baseline = async () => {
    const ws = new WebSocket(server.origin.replace('http:', 'ws:') + '/api/stream', { origin: server.origin, headers: { cookie } })
    try { return JSON.parse((await once(ws, 'message'))[0]) } finally { ws.close() }
  }
  const totals = { active: 0, failed: 0, tools: 0, questions: 0 }
  const packet = { run: 'a'.repeat(32), seq: 1, snapshot: {
    ready: true, lead: 'claude', kind: 'tool', commits: 0, codex: totals, claude: { ...totals, active: 1 },
    flight: { cursor: 1, recent: [[1, 'claude', 'turn.started', '', 'waggle']], crew: [[1, 'claude', false]] },
  } }
  assert.equal((await post('flight', JSON.stringify(packet), { ...auth(first), 'Content-Type': 'application/json' })).status, 200)
  assert.equal((await baseline()).run, packet.run)
  const unused = await (await request(key())).text()
  assert.equal(await claim(next), 200)
  assert.equal(await baseline(), null)
  assert.equal(await publish(first), 401)
  assert.equal(cli('approve', unused, '--replace').status, 1)
  assert.equal(await publish(next), 400)
  for (let i = 0; i < 32; i++) assert.equal((await request(key())).status, 200)
  assert.equal((await request(key())).status, 429)
  assert.equal(await publish(next), 400)
  assert.equal(cli('publisher').status, 0)
  assert.equal(await claim(next), 410)
  assert.equal((await request(key())).status, 200)
})
