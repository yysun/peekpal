// Run the shipped story-only CLI on a real local port with disposable chats.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawn, spawnSync } from 'node:child_process'
import { appendFileSync, existsSync, readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { once } from 'node:events'
import { setTimeout as wait } from 'node:timers/promises'
import { fileURLToPath } from 'node:url'
import { join } from 'node:path'
import { port } from '../src/stream.js'
import { storyHome } from '../fixtures/story-home.js'

const cli = fileURLToPath(new URL('../bin/peekpal.js', import.meta.url))
const noWatch = fileURLToPath(new URL('../fixtures/no-fs-wakeups.js', import.meta.url))

function setup(t, { missNotifications = false } = {}) {
  const fixture = storyHome(t)
  const { home, root, project, env, chat, user, agent, event } = fixture
  env.PEEKPAL_PORT = String(port)
  if (missNotifications) env.NODE_OPTIONS = '--import ' + noWatch
  const readme = join(project, 'README.md')
  writeFileSync(readme, '# PeekPal fixture documentation\n')
  for (const args of [['init', '-q'], ['add', 'README.md']]) {
    const git = spawnSync('git', args, { cwd: project, env, encoding: 'utf8' })
    assert.equal(git.status, 0, git.stderr)
  }
  appendFileSync(readme, 'New working copy note\n')
  const wal = join(root, 'state_5.sqlite-wal')
  writeFileSync(wal, 'not a SQLite WAL')
  chat(user('Previous request') + agent('Existing baseline result', 'final_answer') + event('task_complete'))
  chat(user('Outside project') + agent('Outside project', 'final_answer') + event('task_complete'), join(home, 'outside'))
  const children = []
  t.after(async () => {
    for (const child of children) {
      if (child.exitCode === null && child.signalCode === null) {
        const done = once(child, 'exit')
        child.kill()
        await done
      }
    }
  })
  function run(...args) {
    const child = spawn(process.execPath, [cli, ...args], {
      cwd: project, env, stdio: ['ignore', 'pipe', 'pipe'],
    })
    children.push(child)
    child.out = ''
    child.err = ''
    child.stdout.setEncoding('utf8').on('data', data => { child.out += data })
    child.stderr.setEncoding('utf8').on('data', data => { child.err += data })
    return child
  }
  return { ...fixture, wal, run }
}

async function expect(child, pattern, key = 'out', timeout = 5500) {
  const end = Date.now() + timeout
  while (!pattern.test(child[key])) {
    if (child.exitCode !== null || Date.now() > end) {
      assert.fail('Missing ' + pattern + ' in ' + child[key] + ' ' + child.err)
    }
    await wait(25)
  }
}

test('invalid ports never start a listener or connect to a viewer', t => {
  const { env, project } = storyHome(t)
  for (const value of ['0', '65536', '4321x', '127.0.0.1:4321']) {
    const result = spawnSync(process.execPath, [cli, 'watch'], {
      cwd: project, env: { ...env, PEEKPAL_PORT: value }, encoding: 'utf8', timeout: 2000,
    })
    assert.equal(result.status, 1)
    assert.match(result.stderr, /PEEKPAL_PORT must be a decimal port/)
    assert.equal(result.stdout, '')
  }
})

test('startup and WAL-only signals stay quiet; a changed project log triggers a story', { timeout: 15_000 }, async t => {
  const { home, root, env, chat, user, agent, event, wal, run } = setup(t)
  const server = run('serve')
  await expect(server, /listening on/, 'err')
  const stories = run('watch', '--stories')
  await expect(stories, /event: snapshot/)
  assert.equal(stories.out, 'id: 1\nevent: snapshot\ndata: {}\n\n')
  for (const path of ['/events', '/conversation', '/stories']) {
    const rejected = await fetch('http://127.0.0.1:' + port + path)
    assert.equal(rejected.status, 403)
  }

  appendFileSync(wal, '\nWAL-only wakeup')
  await wait(2400)
  assert.equal(existsSync(env.PEEKPAL_TEST_EXEC_CALLS), false)
  chat(user('Verify the working copy') + agent('Watcher result', 'final_answer') + event('task_complete'))
  await expect(stories, /event: story.updated[\s\S]*PeekPal · Watcher result/)
  assert.equal(readFileSync(env.PEEKPAL_TEST_EXEC_CALLS, 'utf8'), 'exec\n')
  assert.match(readFileSync(wal, 'utf8'), /^not a SQLite WAL/)
  assert.ok(!readdirSync(root).includes('state_5.sqlite'))

  const viewer = run('watch', '--json')
  await expect(viewer, /"event":"snapshot"/)
  assert.equal(JSON.parse(viewer.out.trim()).data.story.markdown, '# PeekPal · Watcher result')
  assert.doesNotMatch(stories.out + server.err, /Existing baseline result|Outside project|App Server/)
  const closed = once(server, 'close')
  server.kill('SIGTERM')
  await closed
  assert.equal(readdirSync(home).filter(file => file.endsWith('.key')).length, 0)
})

test('missed notifications recover on the fallback; Codex can skip routine progress', { timeout: 55_000 }, async t => {
  const { env, chat, user, agent, event, run } = setup(t, { missNotifications: true })
  const server = run('serve')
  await expect(server, /listening on/, 'err')
  const stories = run('watch', '--stories')
  await expect(stories, /event: snapshot/)
  const work = chat(user('Check the panel') + agent('Routine progress'))
  await wait(800)
  assert.equal(existsSync(env.PEEKPAL_TEST_EXEC_CALLS), false)
  async function untilResult(pattern) {
    const end = Date.now() + 23_000
    while (Date.now() < end) {
      if (existsSync(env.PEEKPAL_TEST_RESULT_LOG) && pattern.test(readFileSync(env.PEEKPAL_TEST_RESULT_LOG, 'utf8'))) return
      assert.equal(server.exitCode, null, server.err)
      await wait(40)
    }
    assert.fail('Expected narration decision did not arrive. ' + server.err)
  }
  await untilResult(/^skip\n$/)
  assert.equal(readFileSync(env.PEEKPAL_TEST_EXEC_CALLS, 'utf8'), 'exec\n')
  assert.doesNotMatch(stories.out, /event: story.updated/)
  await expect(server, /PeekPal story timing .*"tools":\[\{"name":"read_project_update","ms":\d+,"bytes":\d+\}\]/, 'err')

  work.append(agent('Fallback result', 'final_answer') + event('task_complete'))
  await untilResult(/^skip\nstory\n$/)
  await expect(stories, /event: story.updated[\s\S]*PeekPal · Fallback result/)
  assert.equal(readFileSync(env.PEEKPAL_TEST_EXEC_CALLS, 'utf8'), 'exec\nexec\n')
  await expect(server, /PeekPal story timing \{"revision":2,.*"tools":\[\{"name":"read_project_update","ms":\d+,"bytes":\d+\}\]/, 'err')
})
