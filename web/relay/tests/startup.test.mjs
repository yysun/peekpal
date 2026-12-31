// Restart the packaged entry point as a cloud provider would, sharing only its disk.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawn } from 'node:child_process'
import { once } from 'node:events'
import { createHash, randomBytes } from 'node:crypto'
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { DatabaseSync } from 'node:sqlite'

test('startup approves only a fresh, unoccupied relay on the same disk', { timeout: 20000 }, async t => {
  const cwd = mkdtempSync(join(tmpdir(), 'peekpal-cloud-'))
  let file = join(cwd, 'cloud.sqlite')
  let child, closed, origin, log
  async function stop() {
    if (!child) return
    child.kill()
    await closed
    child = undefined
  }
  t.after(async () => {
    await stop()
    rmSync(cwd, { recursive: true, force: true })
  })
  async function boot(code = '', dashboard = false) {
    await stop()
    writeFileSync(join(cwd, '.env'), 'PEEKPAL_APPROVE=' + (dashboard ? '' : code) + '\n')
    const env = { PEEKPAL_DB: file, PORT: '0', HOST: '127.0.0.1' }
    if (dashboard) env.PEEKPAL_APPROVE = code
    child = spawn(process.execPath, ['--env-file=.env', join(import.meta.dirname, '../server.mjs')], { cwd, env, timeout: 8000 })
    closed = once(child, 'close')
    log = ''
    child.stderr.on('data', chunk => { log += chunk })
    for await (const chunk of child.stdout) {
      log += chunk
      const match = log.match(/listening at (http:\/\/127\.0\.0\.1:\d+)\n/)
      if (match) {
        origin = match[1]
        if (code) assert.ok(!log.includes(code))
        return
      }
    }
    assert.fail(log)
  }
  const post = (action, body, headers) => fetch(origin + '/api/publisher/' + action, { method: 'POST', body, headers })
  async function request() {
    const key = randomBytes(32).toString('hex')
    const response = await post('request', createHash('sha256').update(key).digest('hex'))
    assert.equal(response.status, 200)
    return { code: await response.text(), claim: async () => (await post('claim', '', { authorization: 'Bearer ' + key })).status }
  }
  await boot()
  const expired = await request()
  await stop()
  const db = new DatabaseSync(file)
  db.exec('UPDATE access SET expires=1')
  db.close()
  await boot(expired.code)
  assert.equal(await expired.claim(), 410)
  const first = await request()
  const other = await request()
  await boot(first.code)
  assert.match(log, /First computer approved/)
  await boot(other.code, true)
  assert.equal(await other.claim(), 202)
  assert.equal(await first.claim(), 200)
  const later = await request()
  for (const code of [first.code, later.code, later.code + ' --replace']) {
    await boot(code, true)
    assert.equal(await later.claim(), 202)
    assert.equal(await first.claim(), 200)
  }
  await stop()
  // A separate new cloud disk can bootstrap directly from the dashboard too.
  file = join(cwd, 'other.sqlite')
  await boot()
  const dashboard = await request()
  await boot(dashboard.code, true)
  assert.equal(await dashboard.claim(), 200)
})
