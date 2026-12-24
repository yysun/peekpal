// Regressions of the skill's reader and launcher, on disposable homes. No window opens.
import test, { before, after } from 'node:test'
import assert from 'node:assert/strict'
import { spawn, execFileSync } from 'node:child_process'
import { chmodSync, cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, renameSync, rmSync, utimesSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { tmpdir } from 'node:os'
import { setTimeout as wait } from 'node:timers/promises'
import { storyHome } from '../fixtures/story-home.js'
import { estimateCost } from '../src/pricing.js'

const godot = process.env.GODOT || '/Applications/Godot.app/Contents/MacOS/Godot'
const repo = join(import.meta.dirname, '..')
let built, app
before(() => {
  built = mkdtempSync(join(tmpdir(), 'peekpal-skill-test-'))
  app = join(built, 'peekpal')
  execFileSync(join(import.meta.dirname, 'package.sh'), [app])
  cpSync(join(import.meta.dirname, 'plane/reader_test.gd'), join(app, 'reader_test.gd'))
})
after(() => rmSync(built, { recursive: true, force: true }))

// Rows as if they were written some minutes ago.
const ago = (minutes, rows) => rows.replace(/"timestamp":"[^"]+"/g,
  `"timestamp":"${new Date(Date.now() - minutes * 60000).toISOString()}"`)

function reader(t, { env, project }, ...args) {
  const child = spawn(godot, ['--headless', '--path', app, '--script', 'res://reader_test.gd', '--', '--project=' + project, ...args], { env })
  const closed = new Promise(resolve => child.on('close', resolve))
  t.after(async () => { child.kill(); await closed })
  let out = ''
  for (const stream of [child.stdout, child.stderr]) stream.on('data', data => { out += data })
  const seen = () => out.split('\n').slice(0, -1).filter(line => line[0] === '@').map(line => JSON.parse(line.slice(1)))
  return {
    seen, out: () => out,
    async until(done, what) {
      for (const end = Date.now() + 15000; ; await wait(50)) {
        const found = seen().find(([name, data]) => done(name, data))
        if (found) return found[1]
        assert.ok(Date.now() < end && child.exitCode === null, `no ${what}\n${out}`)
      }
    },
    names: () => seen().filter(([name]) => /^(turn|tool)\./.test(name)).map(([name, d]) => name + (d.kind ? ' ' + d.kind : '') + (d.ok === false ? ' failed' : '')),
  }
}
const status = (state, count) => (name, data) => name === 'status' && data[0] === state && data[1] === count
const near = (actual, expected) => assert.ok(Math.abs(actual - expected) < 5000, `${actual} is not about ${expected}`)
const command = (event, id, exit_code = 0) => event('item_completed', { item: { id, type: 'CommandExecution', exit_code } })

test('a turn keeps its real length live and in replay', async t => {
  const home = storyHome(t), { chat, event, user } = home
  chat(ago(20, user('done')) + ago(10, event('task_complete')))
  chat(ago(10, user('running')) + command(event, 'a'))
  const r = reader(t, home, '--replay=1')
  near((await r.until(name => name === 'turn.started', 'running turn')).total.elapsedMs, 600_000)
  const rows = await r.until(name => name === 'replay', 'replay')
  near(rows.find(row => row.event === 'turn.finished').data.total.elapsedMs, 600_000)
})

test('a quiet turn returns once it continues, and stays hidden if another replaces it', async t => {
  const home = storyHome(t), { chat, event, user } = home
  const first = chat(ago(30, user('long build')) + ago(20, command(event, 'a')))
  const second = chat(ago(30, user('abandoned')))
  const r = reader(t, home)
  await r.until(status('watching', 2), 'status')
  await wait(1000)
  assert.deepEqual(r.names(), [])
  first.append(command(event, 'b', 1) + event('task_complete'))
  near((await r.until(name => name === 'turn.started', 'resumed turn')).total.elapsedMs, 1_800_000)
  await r.until(name => name === 'turn.finished', 'end')
  assert.deepEqual(r.names(), ['turn.started', 'tool.finished command failed', 'turn.finished'])
  second.append(event('task_started', { turn_id: 'next' }))
  await r.until((name, d) => name === 'turn.started' && d.turn.endsWith('next'), 'next turn')
  assert.deepEqual(r.names().slice(3), ['turn.started'])
})

test('every kind of Codex tool appears once', async t => {
  const home = storyHome(t), { chat, event, user } = home
  const c = chat(user('go'))
  const r = reader(t, home)
  await r.until(name => name === 'turn.started', 'turn')
  const item = (type, fields = {}) => event('item_completed', { item: { id: type + JSON.stringify(fields), type, status: 'completed', ...fields } })
  const rows = item('McpToolCall') + item('McpToolCall', { status: 'failed' }) + item('DynamicToolCall') + item('WebSearch') +
    item('ImageView') + item('CollabAgentToolCall') + item('Extension', { kind: 'web.search' }) + item('Reasoning')
  c.append(rows + rows + event('task_complete'))
  await r.until(name => name === 'turn.finished', 'end')
  assert.deepEqual(r.names().slice(1, -1), ['tool', 'tool failed', 'tool', 'web', 'read', 'agent', 'web'].map(kind => 'tool.finished ' + kind))
})

test('a missing folder waits for the first chat', async t => {
  const home = storyHome(t), { root, chat, user } = home
  const sessions = join(root, 'sessions')
  renameSync(sessions, join(root, 'away'))
  const r = reader(t, home)
  await r.until(status('watching', 0), 'waiting')
  renameSync(join(root, 'away'), sessions)
  chat(user('first'))
  await r.until(status('watching', 1), 'first chat')
})

test('moving files do no harm, and an unreadable folder is an error', async t => {
  const home = storyHome(t), { root, chat, user } = home
  const sessions = join(root, 'sessions')
  chat(user('first'))
  const r = reader(t, home)
  await r.until(status('watching', 1), 'first chat')
  const busy = join(sessions, 'busy'), archive = join(root, 'archive')
  mkdirSync(busy); mkdirSync(archive)
  for (const end = Date.now() + 5000; Date.now() < end; await wait(1)) {
    const files = Array.from({ length: 40 }, (_, n) => `rollout-${n}-${Math.random()}.jsonl`)
    for (const file of files) writeFileSync(join(busy, file), '{}\n')
    await wait(1)
    for (const file of files) renameSync(join(busy, file), join(archive, file))
  }
  assert.ok(!r.seen().some(([name, data]) => name === 'status' && data[0] === 'unavailable'), r.out())
  chmodSync(busy, 0)
  await r.until(status('unavailable', 0), 'error')
})

test('only accounts used in the last day conflict, and an earlier account stays out', async t => {
  const home = storyHome(t), { chat, event, user } = home
  const old = chat(ago(3000, user('before') + command(event, 'old') + event('task_complete')), undefined, 'other')
  const before = new Date(Date.now() - 3000 * 60000)
  utimesSync(old.file, before, before)
  chat(user('now') + command(event, 'new'))
  const r = reader(t, home, '--replay=1')
  await r.until(status('watching', 1), 'current account')
  const rows = await r.until(name => name === 'replay', 'replay')
  assert.deepEqual(rows.filter(row => row.event === 'tool.finished').map(row => row.data.tool), ['new'])
  old.append(event('task_started', { turn_id: 'again' }))
  await r.until(status('mixed', 0), 'conflict')
})

test('a folder name is never run as a command', async t => {
  const home = storyHome(t), { chat, user } = home
  const project = join(home.project, 'a "$(touch pwned)" `touch pwned`')
  mkdirSync(project)
  chat(user('go'), project + '/.')
  chat(user('go'), join(home.home, '$(touch ' + join(home.home, 'pwned') + ')'))
  const git = (...args) => execFileSync('/usr/bin/git', ['-c', 'user.name=T', '-c', 'user.email=t@example.org', ...args], { cwd: project, env: home.env, stdio: 'pipe' })
  git('init', '-q')
  git('commit', '-q', '--allow-empty', '-m', 'first')
  const r = reader(t, { ...home, project })
  await r.until(status('watching', 1), 'the oddly named project')
  await wait(1500) // The first check of the tips only sets the baseline.
  git('commit', '-q', '--allow-empty', '-m', 'second')
  assert.equal((await r.until(name => name === 'git.changed', 'commit')).commits, 1)
  for (const folder of [home.home, project, app, process.cwd()]) assert.ok(!existsSync(join(folder, 'pwned')), folder)
  for (const file of readdirSync(join(app, 'common')).filter(name => name.endsWith('.gd') && name !== 'shell.gd'))
    assert.doesNotMatch(readFileSync(join(app, 'common', file), 'utf8'), /OS\.execute/, file)
})

test('a Claude turn in a nested worktree belongs to that worktree', async t => {
  const home = storyHome(t), { project, claudeChat, claudeUser } = home
  mkdirSync(join(project, 'tree/deep'), { recursive: true })
  writeFileSync(join(project, 'tree/.git'), 'gitdir: elsewhere')
  const c = claudeChat(claudeUser('nested', { cwd: join(project, 'tree/deep') }), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const r = reader(t, home)
  await r.until(status('watching', 1), 'chat')
  await wait(1000)
  c.append(claudeUser('nested again', { cwd: join(project, 'tree') }) + claudeUser('here', { cwd: join(project, 'src') }))
  await r.until(name => name === 'turn.started', 'turn in the project')
  await wait(800)
  assert.deepEqual(r.names(), ['turn.started'])
})

test('Claude Code chats show their work, words and cost, and nothing private', async t => {
  const home = storyHome(t), { project, env, claudeChat, claudeRow, claudeUser, chat, user, agent } = home
  Object.assign(home, { env: { ...env } })
  const folder = project.replace(/[^a-zA-Z0-9]/g, '-')
  const usage = { input_tokens: 1000, cache_read_input_tokens: 20000, cache_creation_input_tokens: 3000,
    cache_creation: { ephemeral_1h_input_tokens: 1000 }, output_tokens: 500, output_tokens_details: { thinking_tokens: 100 } }
  const reply = (id, parts, stop_reason = 'tool_use', fields) => parts.map(part =>
    claudeRow('assistant', [part], fields, { id, model: 'claude-opus-5-6', stop_reason, usage })).join('')
  const text = value => ({ type: 'text', text: value })
  const call = (id, name, input = {}) => ({ type: 'tool_use', id, name, input })
  const result = (id, content, is_error = false) => claudeRow('user', [{ type: 'tool_result', tool_use_id: id, is_error, content }])

  const c = claudeChat(ago(10, claudeUser('private prompt')) + reply('m1', [text('Checking the wings'), call('a', 'Bash')]), folder)
  claudeChat(claudeUser('elsewhere', { cwd: join(project, 'nested') }) + reply('x', [call('n', 'Bash')], 'tool_use'), folder + '-nested')
  claudeChat(claudeUser('moved', { cwd: home.home }) + reply('y', [call('m', 'Bash')]), folder)
  const r = reader(t, home)
  await r.until(status('watching', 2), 'chats')
  const live = await r.until(name => name === 'tool.started', 'running tool')
  assert.equal(live.app, 'claude')
  near((await r.until(name => name === 'turn.started', 'turn')).total.elapsedMs, 600_000)
  await r.until((name, d) => name === 'headline' && d === 'Checking the wings', 'commentary')

  c.append(result('a', 'private output', true) + reply('m2', [{ type: 'thinking', thinking: 'private thought' }, text('private output'),
    text('Fixing the tail'), call('b', 'Edit', { file_path: 'x' }), call('c', 'mcp__docs__read')]) + 'not json\n' +
    claudeRow('assistant', [call('s', 'Bash')], { isSidechain: true }) + result('b', 'ok') + result('c', 'ok'))
  await r.until((name, d) => name === 'headline' && d === 'Fixing the tail', 'second commentary')
  c.append(reply('m3', [text('private answer')], 'end_turn') + reply('m3', [text('private rest')], 'end_turn'))
  const { total } = await r.until(name => name === 'turn.finished', 'end')
  assert.deepEqual(r.names(), ['turn.started', 'tool.started command', 'tool.finished command failed', 'tool.started edit',
    'tool.started tool', 'tool.finished edit', 'tool.finished tool', 'turn.finished'])
  const tokens = { input: 1000, cacheRead: 20000, cacheWrite: 3000, output: 500 }
  assert.ok(Math.abs(total.costUsd - 3 * estimateCost('claude-opus-5-6', tokens, { longWrites: 1000 })) < 1e-9, JSON.stringify(total))
  assert.equal(total.tokens.thinking, 300)
  assert.equal(total.outcome, undefined)

  // Claude's folder follows cd, it wakes without a prompt, and a person can interrupt it.
  const count = r.names().length
  c.append(claudeUser('in a subfolder', { cwd: join(project, 'src') }) + claudeUser('[Request interrupted by user]') +
    reply('m4', [call('d', 'Read')], 'tool_use', { cwd: join(project, 'src') }))
  await r.until((name, d) => name === 'tool.started' && d.kind === 'read', 'woken turn')
  assert.deepEqual(r.names().slice(count), ['turn.started', 'turn.finished', 'turn.started', 'tool.started read'])

  // A copied chat repeats old rows. They are not news.
  claudeChat(ago(60, claudeUser('copied') + reply('m0', [call('z', 'Bash')]) + reply('m9', [text('x')], 'end_turn')), folder)
  await r.until(status('watching', 3), 'copy')
  await wait(800)
  assert.equal(r.names().length, count + 4)

  // Two Codex accounts pause Codex only.
  chat(user('one') + agent('Codex words'), undefined, 'one'); chat(user('two'), undefined, 'two')
  await r.until(status('mixed', 3), 'pause')
  c.append(result('d', 'ok'))
  await r.until((name, d) => name === 'tool.finished' && d.kind === 'read', 'Claude continues')
  assert.doesNotMatch(r.out(), /private|"app":"codex"\},"two|SCRIPT ERROR|ERROR:/)
})

test('launches take turns, and a failed import says so', async t => {
  const home = mkdtempSync(join(tmpdir(), 'peekpal-launch-test-'))
  t.after(() => rmSync(home, { recursive: true, force: true }))
  const skill = join(home, 'skill'), fake = join(home, 'Fake.app/Contents/MacOS'), project = join(home, 'project')
  for (const folder of [skill, fake, project, join(home, '.codex')]) mkdirSync(folder, { recursive: true })
  cpSync(join(repo, '.agents/skills/peekpal/live.sh'), join(skill, 'live.sh'))
  writeFileSync(join(skill, 'project.godot'), '')
  writeFileSync(join(skill, 'runtime.sh'), `echo '${join(home, 'Fake.app')}'\n`)
  writeFileSync(join(fake, 'Godot'), `#!/bin/bash\necho start >> '${home}/order'\nsleep 1\necho end >> '${home}/order'\nexit 1\n`, { mode: 0o755 })
  const launch = () => new Promise(resolve => {
    const child = spawn('/bin/bash', [join(skill, 'live.sh')], { cwd: project, env: { HOME: home } })
    let err = ''
    child.stderr.on('data', data => { err += data })
    child.on('close', code => resolve({ code, err }))
  })
  for (const { code, err } of await Promise.all([launch(), launch()])) {
    assert.equal(code, 1)
    assert.match(err, /Godot import failed/)
  }
  assert.ok(existsSync(join(home, 'order')))
  assert.equal(readFileSync(join(home, 'order'), 'utf8'), 'start\nend\nstart\nend\n')
})
