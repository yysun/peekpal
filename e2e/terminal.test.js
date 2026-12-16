// Launch only the shipped CLI and an isolated Codex home on the real local port.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawn } from 'node:child_process'
import { appendFileSync, readdirSync } from 'node:fs'
import { once } from 'node:events'
import { setTimeout as wait } from 'node:timers/promises'
import { fileURLToPath } from 'node:url'
import { join } from 'node:path'
import { fixture } from '../fixtures/archive.js'

const cli = fileURLToPath(new URL('../bin/peekpal.js', import.meta.url))

test('serve and watch share private, scoped, current facts', { timeout: 25_000 }, async t => {
  const { home, project, message, event, item, db, session } = fixture(t)
  session(message('Unrelated'), join(home, 'other', 'app'))
  const { file, id } = session(event('user_message', { message: 'Private prompt' }) +
    message('Checking warnings') + item({ type: 'CommandExecution', id: 'cmd', status: 'failed',
      exit_code: 1, output: 'Private tool output' }))
  const children = []
  function run(...args) {
    const child = spawn(process.execPath, [cli, ...args], {
      cwd: project, env: { HOME: home, TMPDIR: home }, stdio: ['ignore', 'pipe', 'pipe'],
    })
    children.push(child)
    child.out = ''
    child.err = ''
    child.stdout.setEncoding('utf8').on('data', data => { child.out += data })
    child.stderr.setEncoding('utf8').on('data', data => { child.err += data })
    return child
  }
  async function expect(child, pattern, key = 'out') {
    const end = Date.now() + 5500
    while (!pattern.test(child[key])) {
      if (child.exitCode !== null || Date.now() > end) {
        assert.fail('Missing ' + pattern + ' in ' + child[key] + ' ' + child.err)
      }
      await wait(25)
    }
  }
  try {
    const server = run('serve')
    await expect(server, /listening on/, 'err')
    const keys = () => readdirSync(home).filter(f => f.endsWith('.key'))
    assert.equal(keys().length, 1)
    const forbidden = await fetch('http://127.0.0.1:4321/events')
    assert.equal(forbidden.status, 403)
    const text = run('watch')
    const raw = run('watch', '--sse')
    const json = run('watch', '--json')
    await expect(text, /Checking warnings/)
    await expect(raw, /\n\n/)
    await expect(json, /\n/)
    assert.match(text.out, /commands 0 passed, 1 failed/)
    const first = JSON.parse(json.out)
    assert.equal(first.data.sessions.length, 1)
    assert.equal(first.data.sessions[0].progress, 'Checking warnings')
    assert.equal(raw.out, 'id: 1\nevent: snapshot\ndata: ' + JSON.stringify(first.data) + '\n\n')

    const bytes = Buffer.from(message('Warnings fit ✓', 'final_answer', 'b'))
    const cut = bytes.indexOf('✓') + 1
    appendFileSync(file, bytes.subarray(0, cut))
    await wait(2150)
    assert.doesNotMatch(raw.out, /event: update/)
    appendFileSync(file, Buffer.concat([bytes.subarray(cut), Buffer.from(event('task_complete').repeat(2))]))
    await expect(raw, /Warnings fit ✓/)
    await expect(json, /Warnings fit ✓/)
    await expect(text, /Answer +Warnings fit ✓/)
    const fresh = run('watch', '--sse')
    await expect(fresh, /Warnings fit ✓/)
    assert.match(fresh.out, /^id: 2\nevent: snapshot/)
    db.prepare('UPDATE threads SET archived=1 WHERE id=?').run(id)
    await expect(raw, /"removed":\[1\]/)
    await expect(text, /#1 · removed/)
    assert.equal(raw.out.match(/event: update/g)?.length, 2)
    assert.equal(raw.out.match(/Warnings fit ✓/g)?.length, 1)
    for (const child of children) {
      assert.doesNotMatch(child.out + child.err, /Unrelated|Private|rollout-|creator_account|Bearer/)
    }
    const done = once(server, 'exit')
    server.kill('SIGTERM')
    assert.deepEqual(await done, [0, null])
    assert.equal(keys().length, 0)
    await expect(raw, /Feed unavailable/, 'err')
  } finally {
    for (const child of children) {
      if (child.exitCode === null && child.signalCode === null) {
        const done = once(child, 'exit')
        child.kill()
        await done
      }
    }
  }
})
