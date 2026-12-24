// Run the shipped story-only CLI on a real local port with disposable chats.
import test from 'node:test'
import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { spawn, spawnSync } from 'node:child_process'
import { appendFileSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs'
import { once } from 'node:events'
import { setTimeout as wait } from 'node:timers/promises'
import { fileURLToPath } from 'node:url'
import { join } from 'node:path'
import { port } from '../src/stream.js'
import { fakeOllama } from '../fixtures/fake-ollama.js'
import { storyHome } from '../fixtures/story-home.js'

const cli = fileURLToPath(new URL('../bin/peekpal.js', import.meta.url))
const noWatch = fileURLToPath(new URL('../fixtures/no-fs-wakeups.js', import.meta.url))

async function setup(t, { missNotifications = false } = {}) {
  const fixture = storyHome(t)
  const { home, root, project, env, chat, user, agent, event } = fixture
  env.PEEKPAL_PORT = String(port)
  const ollama = await fakeOllama(t)
  env.PEEKPAL_OLLAMA_PORT = String(ollama.port)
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
  return { ...fixture, wal, run, ollama }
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

test('startup and WAL-only signals stay quiet; a changed Claude chat triggers a story', { timeout: 45_000 }, async t => {
  const { home, root, chat, user, agent, event, claudeChat, claudeUser, claudeSays, wal, run, ollama } = await setup(t)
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
  assert.equal(ollama.calls.length, 0)
  chat(user('Outside again') + agent('Outside again', 'final_answer') + event('task_complete'), join(home, 'outside'))
  await wait(1200)
  assert.equal(ollama.calls.length, 0)
  claudeChat(claudeUser('Verify the working copy') + claudeSays('Watcher result'))
  await expect(stories, /event: story.updated[\s\S]*project · Watcher result/)
  assert.equal(ollama.calls.length, 1)
  assert.match(readFileSync(wal, 'utf8'), /^not a SQLite WAL/)
  assert.ok(!readdirSync(root).includes('state_5.sqlite'))

  const viewer = run('watch', '--json')
  await expect(viewer, /"event":"snapshot"/)
  assert.match(JSON.parse(viewer.out.trim()).data.story.markdown, /^# project · Watcher result\n/)
  assert.doesNotMatch(stories.out + server.err, /Existing baseline result|Outside project|App Server/)
  const closed = once(server, 'close')
  server.kill('SIGTERM')
  await closed
  assert.equal(readdirSync(home).filter(file => file.endsWith('.key')).length, 0)
})

test('live activity follows Claude and Codex turns without leaking what they say', { timeout: 60_000 }, async t => {
  const { home, project, env, chat, user, agent, event, claudeChat, claudeUser, claudeRow, run } = await setup(t)
  const git = (...args) => assert.equal(spawnSync('git', ['-c', 'user.name=T', '-c', 'user.email=t@example.com', ...args],
    { cwd: project, env }).status, 0)
  git('commit', '-qam', 'Private commit message')
  const server = run('serve')
  await expect(server, /listening on/, 'err')
  const live = run('watch', '--sse')
  const stories = run('watch', '--stories')
  await expect(live, /event: snapshot/)
  await expect(stories, /event: snapshot/)
  const frames = name => live.out.split('\n\n').filter(frame => frame.includes('event: ' + name + '\n'))
    .map(frame => JSON.parse(frame.split('data: ')[1]))

  const usage = { input_tokens: 1000, cache_read_input_tokens: 40_000, output_tokens: 2000, output_tokens_details: { thinking_tokens: 1500 } }
  const reply = (id, part, stop_reason) => claudeRow('assistant', [part], {}, { id, stop_reason, model: 'claude-opus-5-6', usage })
  const work = claudeChat(claudeUser('Private prompt') +
    reply('m1', { type: 'tool_use', id: 'a', name: 'Bash', input: { command: 'private-command' } }, 'tool_use'))
  await expect(live, /event: tool.started/)
  assert.equal(frames('tool.finished').length, 0)
  const newcomer = run('watch', '--json')
  await expect(newcomer, /"active"/)
  assert.deepEqual(JSON.parse(newcomer.out.split('\n')[0]).data.active[0].running, [{ tool: 1, kind: 'command' }])
  const reader = run('watch')
  await expect(reader, /waiting for a project story/)

  appendFileSync(join(project, 'README.md'), 'Another private line\n')
  work.append(claudeRow('user', [{ type: 'tool_result', tool_use_id: 'a', content: 'private-output' }]) +
    reply('m2', { type: 'text', text: 'Watched reply' }, 'end_turn'))
  await expect(live, /event: git.changed/)
  const [end] = frames('turn.finished')
  assert.equal(end.outcome, 'completed')
  assert.deepEqual(end.total.tokens, { input: 2000, cacheRead: 80_000, cacheWrite: 0, output: 4000, thinking: 3000 })
  assert.equal(end.total.costUsd, 0.104)
  assert.deepEqual(frames('git.changed'), [{ commits: 0, committed: { files: 0, added: 0, deleted: 0 },
    uncommitted: { files: 1, added: 1, deleted: 0 }, untracked: 0 }])

  chat(user('Outside project') + event('task_complete'), join(home, 'outside'))
  chat(user('Private request') + JSON.stringify({ timestamp: new Date().toISOString(), type: 'turn_context',
    payload: { model: 'gpt-6.3-astra' } }) + '\n' +
    event('token_count', { info: { total_token_usage: { total_tokens: 1100 },
      last_token_usage: { input_tokens: 1000, output_tokens: 100 } } }) +
    event('item_completed', { started_at_ms: 1, completed_at_ms: 51,
      item: { id: 'x', type: 'CommandExecution', status: 'completed', exit_code: 0, command: ['private-command'] } }) +
    agent('Watched result', 'final_answer') + event('task_complete'))
  await expect(live, /"app":"codex"[^\n]*"outcome":"completed"/)
  assert.equal(frames('model.replied').at(-1).costUsd, 0.012)
  assert.equal(frames('tool.finished').at(-1).durationMs, 50)
  assert.equal(frames('turn.started').length, 2)
  // Stories keep their own pace of at least 20 seconds between model calls.
  await expect(stories, /event: story.updated/, 'out', 25_000)

  const activity = live.out.split('\n\n').filter(frame => !/event: (snapshot|story.updated)/.test(frame)).join()
  assert.doesNotMatch(activity, /private|Watched|Outside|Bash|README|account/i)
  assert.ok(!activity.includes(home))
  assert.doesNotMatch(stories.out + reader.out, /turn\.|tool\.|git\.|model\.|active/)
  assert.equal(server.err.includes('activity unavailable'), false)
})

test('missed notifications recover on the fallback; the model can skip routine progress', { timeout: 75_000 }, async t => {
  const { chat, user, agent, event, run, ollama } = await setup(t, { missNotifications: true })
  const server = run('serve')
  await expect(server, /listening on/, 'err')
  const stories = run('watch', '--stories')
  await expect(stories, /event: snapshot/)
  const work = chat(user('Check the panel') + agent('Routine progress'))
  await wait(800)
  assert.equal(ollama.calls.length, 0)
  await expect(server, /PeekPal story timing \{"revision":1,.*"promptTokens":1/, 'err', 23_000)
  assert.equal(ollama.calls.length, 1)
  assert.doesNotMatch(stories.out, /event: story.updated/)

  work.append(agent('Fallback result', 'final_answer') + event('task_complete'))
  await expect(stories, /event: story.updated[\s\S]*project · Fallback result/, 'out', 40_000)
  assert.equal(ollama.calls.length, 2)
})

test('saved activity survives a stopped server and a deleted chat', async t => {
  const { project, home, env, run, claudeChat, claudeUser, claudeSays } = await setup(t)
  const early = new Date(Date.now() - 60_000).toISOString()
  const chat = claudeChat(claudeUser('Unwatched private-prompt') + claudeSays('Unwatched private-reply'))
  const server = run('serve')
  await expect(server, /listening/, 'err')
  const hash = createHash('sha256').update(project).digest('hex')
  const key = readFileSync(join(home, 'peekpal-' + process.getuid() + '-' + hash + (port === 4321 ? '' : '-' + port) + '.key'), 'utf8')
  const ask = (since, token = key) => fetch('http://127.0.0.1:' + port + '/history?since=' + since, { headers: { authorization: 'Bearer ' + token } })
  const claude = ({ events }) => events.filter(({ data }) => data.app === 'claude').map(({ event }) => event)
  assert.deepEqual(claude(await (await ask(early)).json()), ['turn.started', 'turn.finished'])
  rmSync(chat.file)
  const again = await (await ask(early)).json()
  assert.deepEqual([claude(again), again.stale], [['turn.started', 'turn.finished'], false])
  assert.doesNotMatch(JSON.stringify(again), /private/)
  assert.deepEqual((await (await ask(new Date().toISOString())).json()).events, [])
  assert.deepEqual([(await ask('soon')).status, (await ask(early, 'x')).status], [400, 403])
  const report = run('report')
  await once(report, 'exit')
  assert.match(report.out, /~\/project +2 /)
  assert.ok(readdirSync(join(env.HOME, '.peekpal')).includes('usage.sqlite'))
})

test('the last story returns after a restart and joins the history', async t => {
  const { project, home, run, claudeChat, claudeUser, claudeSays } = await setup(t)
  const early = new Date(Date.now() - 60_000).toISOString()
  const first = run('serve')
  await expect(first, /listening/, 'err')
  claudeChat(claudeUser('Tell it') + claudeSays('Story to keep'))
  await expect(first, /story timing/, 'err', 9000)
  await wait(300)
  first.kill()
  await once(first, 'exit')
  const second = run('serve')
  await expect(second, /listening/, 'err')
  const viewer = run('watch')
  await expect(viewer, /Story to keep/)
  const key = readFileSync(join(home, 'peekpal-' + process.getuid() + '-' + createHash('sha256').update(project).digest('hex') + (port === 4321 ? '' : '-' + port) + '.key'), 'utf8')
  const history = await (await fetch('http://127.0.0.1:' + port + '/history?since=' + early, { headers: { authorization: 'Bearer ' + key } })).json()
  const told = history.events.filter(({ event }) => event === 'story.updated')
  assert.equal(history.story, null)
  assert.match(told[0].data.markdown, /Story to keep/)
})

test('linked commits reach the live feed without a local turn or cross-worktree narration', {timeout:30000}, async t => {
  const { project, env, run, chat, agent, user, event, claudeChat, claudeUser, claudeSays, ollama } = await setup(t)
  function git(cwd,...args) {
    const result = spawnSync('git',['-c','user.name=T','-c','user.email=t@example.com',...args],{cwd,env,encoding:'utf8'})
    assert.equal(result.status,0,result.stderr)
  }
  git(project,'commit','-qam','base')
  const linked = join(project,'linked tree')
  git(project,'worktree','add','-b','feature',linked)
  const server = run('serve')
  await expect(server,/listening on/,'err')
  const live = run('watch','--sse')
  await expect(live,/event: snapshot/)
  chat(user('Foreign request')+agent('Foreign answer','final_answer')+event('task_complete'),linked,'other')
  claudeChat(claudeUser('Foreign request',{cwd:linked})+claudeSays('Foreign answer','end_turn',{cwd:linked}))
  appendFileSync(join(linked,'README.md'),'foreign committed line\n')
  git(linked,'commit','-qam','foreign commit')
  appendFileSync(join(linked,'README.md'),'foreign dirty line\n')
  writeFileSync(join(linked,'other'),'foreign')
  await expect(live,/event: git.changed/,'out',10000)
  const frames = () => live.out.split('\n\n').filter(frame => frame.includes('event: git.changed\n'))
    .map(frame => JSON.parse(frame.split('data: ')[1]))
  assert.deepEqual(frames(),[{commits:1,committed:{files:1,added:1,deleted:0},
    uncommitted:{files:0,added:0,deleted:0},untracked:0}])
  assert.doesNotMatch(live.out,/turn.started|foreign|linked tree/i)
  assert.equal(ollama.calls.length,0)
  const follow = event('item_completed',{item:{type:'UserMessage',id:'id2',content:[{type:'Text',text:'Local follow-up'}]}})
  chat(user('Local request')+follow+follow+agent('Local result','final_answer')+event('task_complete'))
  await expect(live,/Local result/,'out',10000)
  assert.doesNotMatch(JSON.stringify(ollama.calls),/foreign|linked tree/i)
  assert.equal(live.out.match(/event: user.followup/g)?.length,1)
  assert.doesNotMatch(live.out,/Local follow-up/)
  assert.equal(frames().length,1)
})
