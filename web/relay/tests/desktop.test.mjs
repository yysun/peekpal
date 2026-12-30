// Check the desktop publisher and browser transport together without using real sessions.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawn, execFileSync } from 'node:child_process'
import { once } from 'node:events'
import { join } from 'node:path'
import { mkdtempSync, rmSync, existsSync } from 'node:fs'
import { createHash } from 'node:crypto'
import { godot, install } from '../../../tests/app.js'
import { storyHome, fixtureArgs } from '../../../tests/story-home.js'
import { start } from '../server.mjs'
import { openStore } from '../src/store.mjs'
import { watch } from '../../viewer/src/live.js'
import WebSocket from 'ws'

test(
  'Godot publishes to self-hosted relay and the paired browser gets both agents without polling',
  { timeout: 32000, skip: process.platform !== 'darwin' },
  async (t) => {
    let cleanup
    const { home, project, env, chat, user, claudeChat, claudeUser, event, claudeSays } = storyHome({
      after: (fn) => (cleanup = fn),
    })
    const dir = mkdtempSync('/tmp/pp-push-')
    const socket = join(dir, 'plane-web', createHash('sha256').update(project).digest('hex').slice(0, 16) + '.sock')
    const file = join(dir, 'local.sqlite')
    const db = openStore(file)
    const relay = await start({ file, host: '127.0.0.1', origin: undefined, port: 0 })
    const page = new EventTarget()
    page.documentElement = { hasAttribute: (name) => name === 'data-relay-stream' }
    const cookie = 'peekpal=' + db.accept(db.pair())
    const old = globalThis.WebSocket
    let viewer,
      closed,
      log = ''
    t.after(async () => {
      page.hidden = true
      page.dispatchEvent(new Event('visibilitychange'))
      globalThis.WebSocket = old
      delete globalThis.document
      delete globalThis.location
      if (viewer?.exitCode === null) viewer.kill()
      await closed
      await relay.close()
      db.close()
      if (existsSync(socket)) execFileSync('/usr/bin/git', ['credential-cache', '--socket', socket, 'exit'], { env })
      rmSync(dir, { recursive: true, force: true })
      cleanup()
    })
    globalThis.document = page
    globalThis.location = { href: relay.origin }
    globalThis.WebSocket = class extends WebSocket {
      constructor(url) {
        super(url, { origin: relay.origin, headers: { cookie } })
      }
    }
    t.mock.method(globalThis, 'fetch', () => assert.fail('unexpected polling'))
    const seen = []
    const app = join(home, 'app')
    install(app)
    const cx = chat(user('DO_NOT_FORWARD'))
    const cl = claudeChat(claudeUser('DO_NOT_FORWARD'), project.replace(/[^a-zA-Z0-9]/g, '-'))
    execFileSync('/bin/sh', [join(import.meta.dirname, '../authorize.sh'), relay.origin, '--history-home', dir], {
      input: db.publisher() + '\n',
      cwd: project,
      env,
      stdio: 'pipe',
    })
    viewer = spawn(
      godot,
      ['--headless', '--path', app, '--log-file', join(home, 'test.log'), '--', ...fixtureArgs(env, dir), '--project=' + project, '--view=plane'],
      { env, timeout: 28000 },
    )
    closed = once(viewer, 'close')
    for (const stream of [viewer.stdout, viewer.stderr]) stream.on('data', (data) => (log += data))
    async function until(check) {
      for (let i = 0; i < 100; i++) {
        assert.doesNotMatch(log, /ERROR:|DO_NOT_FORWARD/)
        if (check(seen.at(-1))) return
        await new Promise((resolve) => setTimeout(resolve, 70))
      }
      assert.fail(JSON.stringify({ log, seen }))
    }
    const stored = () => JSON.parse(db.prepare('SELECT snapshot FROM flight').bind().first()?.snapshot ?? 'null')
    await until(() => stored()?.flight?.crew.length === 2)
    assert.equal(stored().onChange, 1)
    assert.doesNotMatch(JSON.stringify(stored()), /DO_NOT_FORWARD/)
    const sequence = () => db.prepare('SELECT seq FROM flight').bind().first().seq
    const before = sequence()
    await new Promise(resolve => setTimeout(resolve, 5500))
    assert.equal(sequence(), before)
    watch((e) => seen.push(e))
    await until((view) => view?.crew?.length === 2 && view.activity)
    const { activity, crew } = seen.at(-1)
    assert.ok(crew.some(([turn, app]) => turn === activity.turn && app === activity.app))
    assert.ok(activity.elapsed >= 0)
    assert.deepEqual(
      seen
        .at(-1)
        .crew.map((row) => row[1])
        .sort(),
      ['claude', 'codex'],
    )
    cx.append(event('task_complete'))
    cl.append(claudeSays('All done'))
    await until((view) => view?.title === 'Standing by' || view?.detail === 'Standing by')
    page.hidden = true
    page.dispatchEvent(new Event('visibilitychange'))
    await until(() => stored()?.ready && stored().codex.active === 0 && stored().claude.active === 0)
    assert.doesNotMatch(JSON.stringify(seen), /DO_NOT_FORWARD/)
  },
)
