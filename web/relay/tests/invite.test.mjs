// The live Mac can invite a viewer. Only the operator can authorize a Mac.
import test from 'node:test'
import assert from 'node:assert/strict'
import { createHash, randomBytes } from 'node:crypto'
import { mkdtempSync, rmSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { DatabaseSync } from 'node:sqlite'
import { start } from '../server.mjs'
import { openStore } from '../src/store.mjs'

test('Mac browser codes require the current publisher and only grant read access', async t => {
  const dir = mkdtempSync(join(tmpdir(), 'peekpal-invites-'))
  const file = join(dir, 'test.sqlite')
  const relay = await start({ file, host: '127.0.0.1', port: 0, origin: undefined })
  const db = openStore(file)
  const sql = new DatabaseSync(file)
  t.after(async () => {
    await relay.close()
    db.close()
    sql.close()
    rmSync(dir, { recursive: true, force: true })
  })
  const origin = relay.origin
  const url = origin + '/api/publisher/pair'
  const auth = key => ({ authorization: 'Bearer ' + key })
  const invite = headers => fetch(url, { method: 'POST', headers })
  const pair = code => fetch(origin + '/pair', {
    method: 'POST', headers: { origin }, body: new URLSearchParams({ code }), redirect: 'manual',
  })
  const key = randomBytes(32).toString('hex')
  const headers = auth(key)
  const pending = db.requestPublisher(createHash('sha256').update(key).digest('hex'))
  assert.equal((await invite(headers)).status, 401)
  assert.equal(db.approve(pending, false), null)
  assert.equal((await invite(headers)).status, 401)
  assert.equal(db.claim(key), 200)
  assert.equal((await fetch(url, { headers })).status, 405)
  assert.equal((await fetch(url + '?x', { method: 'POST', headers })).status, 404)
  for (const hint of [{ origin }, { cookie: 'a=b' }, { 'sec-fetch-site': 'same-origin' }])
    assert.equal((await invite({ ...headers, ...hint })).status, 403)
  assert.equal((await invite({ authorization: 'PeekPalRead ' + key })).status, 401)
  assert.equal((await invite()).status, 401)
  const old = db.pair()
  const response = await invite(headers)
  assert.equal(response.status, 200)
  assert.match(response.headers.get('cache-control'), /no-store/)
  const code = await response.text()
  assert.match(code, /^[A-F0-9]{4}(-[A-F0-9]{4}){3}$/)
  assert.equal((await pair(old)).status, 403)
  assert.equal(sql.prepare("SELECT digest FROM access WHERE role='pair'").get().digest,
    createHash('sha256').update(code.replaceAll('-', '')).digest('hex'))
  const session = await pair(code)
  assert.equal(session.status, 303)
  assert.equal((await pair(code)).status, 403)
  const cookie = session.headers.get('set-cookie').split(';')[0]
  const view = () => fetch(origin + '/api/flight', { headers: { cookie } })
  assert.equal((await view()).status, 200)
  assert.equal((await invite({ cookie })).status, 403)
  assert.equal((await invite(auth(cookie.split('=')[1]))).status, 401)
  assert.equal((await fetch(origin + '/api/flight', { method: 'POST', headers: { cookie } })).status, 401)
  const expired = await (await invite(headers)).text()
  sql.exec("UPDATE access SET expires=0 WHERE role='pair'")
  assert.equal((await pair(expired)).status, 403)
  const stale = await (await invite(headers)).text()
  const replacement = db.publisher()
  assert.equal((await invite(headers)).status, 401)
  assert.equal((await pair(stale)).status, 403)
  const unused = await (await invite(auth(replacement))).text()
  assert.equal((await view()).status, 200)
  db.forget()
  assert.equal((await view()).status, 401)
  assert.equal((await pair(unused)).status, 403)
  assert.equal((await pair(db.pair())).status, 303)
})
