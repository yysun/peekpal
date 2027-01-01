// Regressions of the app's reader, on disposable homes. No window opens.
import test, { before, after } from 'node:test'
import assert from 'node:assert/strict'
import { spawn, execFileSync } from 'node:child_process'
import { chmodSync, cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, renameSync, rmSync, utimesSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { tmpdir } from 'node:os'
import { setTimeout as wait } from 'node:timers/promises'
import { signature, storyHome, fixtureArgs } from './story-home.js'
import { godot, source } from './app.js'
import { installForTest, configureHome } from './godot.js'
import { slashes } from '../app/scripts/runtime.mjs'

let built, app
before(() => {
  built = mkdtempSync(join(tmpdir(), 'peekpal-reader-test-'))
  app = join(built, 'peekpal')
  installForTest(app)
  cpSync(join(import.meta.dirname, 'reader_test.gd'), join(app, 'reader_test.gd'))
})
after(() => rmSync(built, { recursive: true, force: true, maxRetries: 5 }))

// Rows as if they were written some minutes ago.
const ago = (minutes, rows) => rows.replace(/"timestamp":"[^"]+"/g,
  `"timestamp":"${new Date(Date.now() - minutes * 60000).toISOString()}"`)

// Node runs after hooks in registration order. Windows can refuse to
// delete an open log, so register shutdown before storyHome adds cleanup.
const readersByTest = new WeakMap()
test.beforeEach(t => {
  const readers = []
  readersByTest.set(t, readers)
  t.after(() => Promise.all(readers.map(stop => stop())))
})

function reader(t, { env, project }, ...args) {
  configureHome(app, env)
  const child = spawn(godot, ['--headless', '--path', app, '--script', 'res://reader_test.gd', '--', ...fixtureArgs(env), '--project=' + slashes(project), ...args], { env })
  const closed = new Promise(resolve => child.on('close', resolve))
  readersByTest.get(t).push(() => { child.kill(); return closed })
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

test('compaction appears once per live turn and never exposes summary text', async t => {
  const home = storyHome(t), { chat, event, user, claudeChat, claudeUser, claudeRow } = home
  const compact = id => event('item_completed', { item: { type: 'ContextCompaction', id } })
  const boundary = fields => claudeRow('system', 'private', { subtype: 'compact_boundary', ...fields })
  const cx = chat(user('go') + compact('old'))
  const cl = claudeChat(claudeUser('go') + boundary(), home.project.replace(/[^a-zA-Z0-9]/g, '-'))
  const r = reader(t, home)
  for (const app of ['claude', 'codex'])
    await r.until((name, d) => name === 'turn.started' && d.app === app, app)
  cx.append(compact('new') + compact('new') + event('task_complete'))
  cl.append(boundary({ isSidechain: true }) + boundary() + claudeUser('private', { isCompactSummary: true }) + home.claudeSays([{ type: 'text', text: 'done' }]))
  for (const app of ['claude', 'codex'])
    await r.until((name, d) => name === 'turn.finished' && d.app === app, app)
  const notices = r.seen().filter(([name]) => name === 'context.compacted')
  assert.deepEqual(notices.map(([, d]) => d.app).sort(), ['claude', 'codex'])
  assert.ok(!JSON.stringify(notices).includes('private'))
})

// Codex keeps recordings in its log and copies them each time it compacts the chat.
test('a huge log loads soon, and does not hold up a short one', async t => {
  const home = storyHome(t), { chat, user, claudeChat, claudeUser, project } = home
  const huge = chat(user('running'))
  const row = JSON.stringify({ timestamp: new Date().toISOString(), type: 'compacted', payload: { audio: 'A'.repeat(30_000_000) } }) + '\n'
  for (let i = 0; i < 10; i++) huge.append(row)
  claudeChat(claudeUser('short'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const r = reader(t, home)
  // One scan for each megabyte would take longer than this waits.
  await r.until((name, d) => name === 'turn.started' && d.app === 'codex', 'turn of the huge log')
  assert.deepEqual(r.seen().filter(([name]) => name === 'turn.started').map(([, d]) => d.app), ['claude', 'codex'])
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
  home.claudeChat(home.claudeUser('second'), home.project.replace(/[^a-zA-Z0-9]/g, '-'))
  const r = reader(t, home)
  await r.until(status('watching', 2), 'both chats')
  await r.until(() => r.names().length >= 2, 'both turns')
  const busy = join(sessions, 'busy'), archive = join(root, 'archive')
  mkdirSync(busy); mkdirSync(archive)
  for (const end = Date.now() + 5000; Date.now() < end; await wait(1)) {
    const files = Array.from({ length: 40 }, (_, n) => `rollout-${n}-${Math.random()}.jsonl`)
    for (const file of files) writeFileSync(join(busy, file), '{}\n')
    await wait(1)
    for (const file of files) renameSync(join(busy, file), join(archive, file))
  }
  assert.ok(!r.seen().some(([name, data]) => name === 'status' && data[0] === 'unavailable'), r.out())
  assert.deepEqual(r.names(), ['turn.started', 'turn.started'], r.out())
  // A file in place of the inventory root also makes the scan fail on Windows.
  if (process.platform === 'win32') {
    renameSync(sessions, join(root, 'away'))
    writeFileSync(sessions, '')
  } else chmodSync(busy, 0)
  try {
    await r.until(status('unavailable', 0), 'error')
  } finally {
    // Let the disposable home be removed even if the assertion failed.
    if (process.platform !== 'win32') chmodSync(busy, 0o700)
  }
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
  const project = join(home.project, process.platform === 'win32' ? 'a & mkdir pwned & rem' : 'a "$(touch pwned)" `touch pwned`')
  mkdirSync(project)
  chat(user('go'), process.platform === 'win32' ? project : project + '/.')
  chat(user('go'), join(home.home, '$(touch ' + join(home.home, 'pwned') + ')'))
  const git = (...args) => execFileSync(process.platform === 'win32' ? 'git' : '/usr/bin/git', ['-c', 'user.name=T', '-c', 'user.email=t@example.org', ...args], { cwd: project, env: home.env, stdio: 'pipe' })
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

test('what is not committed yet is counted when asked, without names', async t => {
  const home = storyHome(t), { chat, user, project } = home
  chat(user('go'))
  const git = (...args) => execFileSync(process.platform === 'win32' ? 'git' : '/usr/bin/git', ['-c', 'user.name=T', '-c', 'user.email=t@example.org', ...args], { cwd: project, env: home.env, stdio: 'pipe' })
  const changes = async () => { const r = reader(t, home, '--count=on'); return [await r.until(name => name === 'changes', 'counts'), r] }
  assert.deepEqual((await changes())[0], {}) // No Git here.
  git('init', '-q')
  writeFileSync(join(project, 'one.txt'), 'a\nb\n')
  writeFileSync(join(project, 'two.txt'), 'a\n')
  writeFileSync(join(project, '.gitignore'), 'ignored\n')
  git('add', '.')
  git('commit', '-q', '-m', 'first')
  const branch = git('branch', '--show-current').toString().trim()
  assert.deepEqual((await changes())[0], { branch, worktrees: 1, uncommitted: { files: 0, added: 0, deleted: 0 }, untracked: 0 })
  writeFileSync(join(project, 'one.txt'), 'a\nc\nd\n')
  writeFileSync(join(project, 'two.txt'), 'a\nb\n')
  git('add', 'two.txt') // Staged counts too.
  for (const name of ['secret-name.txt', 'ignored']) writeFileSync(join(project, name), 'x\n')
  const [now, r] = await changes()
  assert.deepEqual(now, { branch, worktrees: 1, uncommitted: { files: 2, added: 3, deleted: 1 }, untracked: 1 })
  assert.doesNotMatch(r.out(), /secret-name|one\.txt/)
  const linked = join(home.home, 'linked checkout')
  git('worktree', 'add', '-b', 'topic/test', linked)
  const other = reader(t, { ...home, project: linked }, '--count=on')
  const result = await other.until(name => name === 'changes', 'linked checkout first')
  assert.equal(result.worktrees, 2)
  assert.equal(result.branch, 'topic/test')
  git('branch', 'unused')
  git('-C', linked, 'switch', '--detach')
  const detached = reader(t, { ...home, project: linked }, '--count=on')
  const tip = await detached.until(name => name === 'changes', 'detached checkout')
  assert.equal(tip.branch, 'detached')
  assert.equal(tip.worktrees, 2)
  assert.equal(result.untracked, 0)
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

  c.append(result('a', 'private output', true) + reply('m2', [{ type: 'thinking', thinking: 'private thought' },
    ...[signature('thinking'), 'narration', '', undefined, 7].map(signature => ({ type: 'thinking', thinking: 'private reasoning', signature })),
    { type: 'thinking', thinking: 'The left wing is loose, so the tail comes next.\n\n', signature: signature('narration') }, text('private output'),
    text('Fixing the tail'), call('b', 'Edit', { file_path: 'x' }), call('c', 'mcp__docs__read')]) + 'not json\n' +
    claudeRow('assistant', [call('s', 'Bash')], { isSidechain: true }) + result('b', 'ok') + result('c', 'ok'))
  await r.until((name, d) => name === 'headline' && d === 'The left wing is loose, so the tail comes next.', 'narration')
  await r.until((name, d) => name === 'headline' && d === 'Fixing the tail', 'second commentary')
  // The answer shows too, also after a thinking row that already ends the turn. A notice of Claude Code itself does not.
  c.append(claudeRow('assistant', [text('private API error')], {}, { id: 'err', model: '<synthetic>', stop_reason: 'pause_turn' }) +
    reply('m3', [{ type: 'thinking', thinking: 'private thought' }, text('Both wings hold.')], 'end_turn'))
  const { total } = await r.until(name => name === 'turn.finished', 'end')
  assert.equal(r.seen().filter(([name]) => name === 'headline').at(-1)[1], 'Both wings hold.')
  assert.deepEqual(r.names(), ['turn.started', 'tool.started command', 'tool.finished command failed', 'tool.started edit',
    'tool.started tool', 'tool.finished edit', 'tool.finished tool', 'turn.finished'])
  // Three replies. A cache write costs 1.25 times the input price, or twice if it is kept for an hour.
  const [input, cached, output] = JSON.parse(readFileSync(join(source, 'common/rates.json'), 'utf8'))['claude-opus-5-6']
  const cost = 3 * ((1000 + 2000 * 1.25 + 1000 * 2) * input + 20000 * cached + 500 * output) / 1e6
  assert.ok(Math.abs(total.costUsd - cost) < 1e-9, JSON.stringify(total))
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

test('messages and tool labels can stay in the reader, and messages never go into replay', async t => {
  const home = storyHome(t), { project, chat, event, user, claudeChat, claudeRow, claudeUser } = home
  const folder = project.replace(/[^a-zA-Z0-9]/g, '-')
  const codex = chat(event('task_complete')), claude = claudeChat(claudeUser('before the launch') +
    claudeRow('assistant', [{ type: 'thinking', thinking: 'The paint needs a stir first.', signature: signature('narration') }], {}, { id: 'first', stop_reason: 'tool_use' }), folder)
  const quiet = reader(t, home, '--messages=off'), usual = reader(t, home), r = reader(t, home, '--messages=on', '--replay=1'), flip = reader(t, home, '--messages=on', '--flip=1')
  for (const one of [quiet, usual, r, flip]) await one.until(status('watching', 2), 'chats')
  const item = (id, text) => event('item_completed', { item: { type: 'UserMessage', id, content: [{ type: 'Text', text }] } })
  codex.append(event('task_started') + item('one', 'Make the clouds softer\nand more') + user('Make the clouds softer\nand more') + item('two', 'Then check the replay'))
  const typed = ['yes', 'my password is hunter2', '<pasted_content id="1">\nconfidential log\n</pasted_content>', '把飞机的颜色改成绿色',
    'Please make every single balloon rise a little more slowly today, then look at the picture and tell me whether the clouds still cover the planes when there are many of them in the sky', 'Paint the wings\npassword is hunter2', `I still see 'go!' in plane/pops.gd`, 'use sk-abcdefgh12345 here', 'log in as me@example.org']
  claude.append(typed.map(text => claudeUser(text)).join('') + claudeRow('assistant', [{ type: 'tool_use', id: 'mix', name: 'Bash', input: { command: 'mix', description: 'Stir the paint' } }], {}, { id: 'stir', stop_reason: 'tool_use' }) + claudeRow('assistant', [{ type: 'text', text: 'done' }], {}, { id: 'end', stop_reason: 'end_turn' }))
  for (const one of [quiet, usual, r]) await one.until((name, d) => name === 'turn.finished' && d.outcome === 'completed' && d.app === 'claude', 'end')
  const words = app => r.seen().filter(([name, d]) => name === 'user.words' && d.app === app).map(([, d]) => d.text)
  assert.deepEqual(words('codex'), ['Make the clouds softer and more', 'Then check the replay'])
  assert.deepEqual(words('claude'), ['yes', '把飞机的颜色改成绿色', 'Please make every single balloon rise a little more slowly today, then look at the picture and tell me whether the clouds still cover the planes when there are…', `I still see 'go!' in plane/pops.gd`])
  // Each one follows the event whose "go!" it replaces.
  const seen = r.seen().filter(([name]) => name !== 'headline')
  seen.forEach(([name, d], i) => { if (name === 'user.words') assert.match(seen[i - 1][0], /^(turn\.started|user\.followup)$/, d.text) })
  assert.doesNotMatch(r.out(), /hunter2|confidential|before the launch|abcdefgh|example\.org/)
  assert.match(r.out(), /Stir the paint/)
  assert.match(usual.out(), /user\.words/) // For Living Type.
  assert.doesNotMatch(usual.out(), /Stir|"label"/)
  assert.ok(quiet.seen().some(([name, d]) => name === 'tool.started' && d.kind === 'command'))
  assert.doesNotMatch(quiet.out(), /user\.words|clouds|balloon|Stir|"label"/)
  // Turned off while it runs, also for a chat already being read.
  await flip.until((name, d) => name === 'turn.finished' && d.outcome === 'completed' && d.app === 'claude', 'end')
  assert.match(flip.out(), /Stir the paint/)
  claude.append(claudeUser('Polish the propeller too') + claudeRow('assistant', [{ type: 'tool_use', id: 'rub', name: 'Bash', input: { command: 'rub', description: 'Rub the brass' } }], {}, { id: 'rubbing', stop_reason: 'tool_use' }))
  await r.until((name, d) => name === 'tool.started' && d.label === 'Rub the brass', 'label')
  await flip.until((name, d) => name === 'tool.started' && !d.label && flip.seen().filter(([n]) => n === 'tool.started').length > 1, 'no label')
  assert.match(r.out(), /Polish the propeller/)
  assert.doesNotMatch(flip.out(), /Polish|Rub the/)
  assert.ok(r.seen().filter(([name]) => name === 'replay').some(([, rows]) => rows.some(row => row.event === 'progress' && row.data.text === 'The paint needs a stir first.')))
  assert.ok(!r.seen().filter(([name]) => name === 'replay').some(([, rows]) => rows.some(row => row.event === 'user.words')))
})

test('a message sent while Claude works is a follow-up in the same turn', async t => {
  const home = storyHome(t), { project, claudeChat, claudeRow, claudeUser } = home
  const c = claudeChat(claudeUser('before the launch'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const r = reader(t, home, '--messages=on')
  await r.until(status('watching', 1), 'chat')
  let n = 0
  const queued = (prompt, commandMode = 'prompt', kind = 'human', fields = {}) => JSON.stringify({ type: 'attachment', uuid: 'q' + ++n, timestamp: new Date().toISOString(),
    cwd: project, isSidechain: false, attachment: { type: 'queued_command', prompt, commandMode, origin: { kind } }, ...fields }) + '\n'
  const once = queued('Also fix the wing colours')
  c.append(claudeUser('Paint the wings') + once + once + queued([{ type: 'text', text: 'And the tail please' }]) +
    queued('<task-notification>private</task-notification>', 'task-notification', 'task-notification') + queued('Private helper message', 'prompt', 'human', { isSidechain: true }) +
    claudeRow('assistant', [{ type: 'text', text: 'done' }], {}, { id: 'end', stop_reason: 'end_turn' }) + queued('Too late for this turn'))
  await r.until((name, d) => name === 'turn.finished' && d.outcome === 'completed', 'end')
  await wait(800)
  const seen = r.seen().filter(([name]) => /^(turn|user)\./.test(name)), at = seen.findIndex(([, d]) => d.text === 'Paint the wings')
  assert.deepEqual(seen.slice(at - 1).map(([name, d]) => d.text ?? name),
    ['turn.started', 'Paint the wings', 'user.followup', 'Also fix the wing colours', 'user.followup', 'And the tail please', 'turn.finished'])
  assert.equal(new Set(seen.slice(at - 1).map(([, d]) => d.turn)).size, 1)
  assert.doesNotMatch(r.out(), /[Pp]rivate|Too late|SCRIPT ERROR/)
})

test('a message shows the moment it is sent, and only once', async t => {
  const home = storyHome(t), { project, claudeChat, claudeRow, claudeUser } = home
  const c = claudeChat(claudeUser('before the launch'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const r = reader(t, home, '--messages=on')
  await r.until(status('watching', 1), 'chat')
  const now = () => new Date().toISOString()
  const sent = content => JSON.stringify({ type: 'queue-operation', operation: 'enqueue', timestamp: now(), content }) + '\n'
  const taken = (uuid, prompt) => JSON.stringify({ type: 'attachment', uuid, timestamp: now(), cwd: project, isSidechain: false,
    attachment: { type: 'queued_command', prompt, commandMode: 'prompt', origin: { kind: 'human' } } }) + '\n'
  c.append(claudeUser('Paint the wings') + sent('Also fix the wing colours') + sent('<task-notification>private</task-notification>'))
  await r.until((name, d) => d.text === 'Also fix the wing colours', 'message before Claude picks it up')
  c.append(taken('q1', 'Also fix the wing colours') + sent('Now the tail please') +
    claudeRow('assistant', [{ type: 'text', text: 'done' }], {}, { id: 'end', stop_reason: 'end_turn' }) +
    // Sent between turns, or picked up as the next one: that turn shows it.
    sent('Sent while nothing runs') + claudeUser('Now the tail please') + taken('q2', 'And the cockpit window'))
  await r.until((name, d) => d.text === 'And the cockpit window', 'end')
  const seen = r.seen().filter(([name]) => /^(turn|user)\./.test(name)), at = seen.findIndex(([, d]) => d.text === 'Paint the wings')
  assert.deepEqual(seen.slice(at - 1).map(([name, d]) => d.text ?? name),
    ['turn.started', 'Paint the wings', 'user.followup', 'Also fix the wing colours', 'user.followup', 'Now the tail please', 'turn.finished',
      'turn.started', 'Now the tail please', 'user.followup', 'And the cockpit window'])
  assert.doesNotMatch(r.out(), /private|nothing runs|SCRIPT ERROR/)
})

test('every message shows, for both agents and with the answer, unless it could hold a credential', async t => {
  const home = storyHome(t), { project, chat, user, event, claudeChat, claudeRow, claudeUser } = home
  const codex = chat(user('paint')), c = claudeChat(claudeUser('before the launch'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const r = reader(t, home)
  await r.until(status('watching', 2), 'chats')
  const long = 'Steady wings. '.repeat(200).trim(), output = 'Private output. '.repeat(200).trim()
  const shown = ['Windows\r\nlines and a family 👩‍👧', 'Run `npm test` in "server/src", then read ~/notes.md', 'First line\n\n- a list, with C:\\tail', 'prompt: it is done', '## **Ready**\n- [x] [View](https://example.org/a) _file_name_ with `test_run`', '**' + long + '**', 'The last one']
  const hidden = ['Private sk-abcdefgh12345', 'Private password is hunter2', 'Private someone@example.com', '[Private](https://someone@example.com)', 'Private **pass**word', output]
  const texts = [...hidden, ...shown], expected = [
    'Windows lines and a family 👩‍👧', 'Run npm test in "server/src", then read ~/notes.md',
    'First line a list, with C:\\tail', 'prompt: it is done', 'Ready View file_name with test_run', long.slice(0, 299) + '…', 'The last one',
  ]
  let n = 0
  const claude = text => claudeRow('assistant', [{ type: 'text', text }], {}, { id: 'r' + ++n, stop_reason: 'tool_use' })
  const agent = text => event('item_completed', { item: { type: 'AgentMessage', id: 'a' + ++n, phase: 'commentary', content: [{ type: 'Text', text }] } })
  const command = event('item_completed', { item: { id: 'cmd', type: 'CommandExecution', exit_code: 0, status: 'completed', aggregated_output: output } })
  codex.append(command + texts.slice(0, -1).map(agent).join('') + agent('The last one').replace('commentary', 'final_answer'))
  c.append(claudeUser('Paint the wings') + claudeRow('user', [{ type: 'tool_result', tool_use_id: 'x', content: output }]) + texts.slice(0, -1).map(claude).join('') +
    claudeRow('assistant', [{ type: 'text', text: 'The last one' }], {}, { id: 'answer', stop_reason: 'end_turn' }))
  for (const source of ['codex', 'claude']) {
    await r.until((name, data) => name === 'spoken' && data[0] === source && data[1] === 'The last one', source)
    assert.deepEqual(r.seen().filter(([name, data]) => name === 'spoken' && data[0] === source).map(([, data]) => data[1]), expected)
  }
  assert.doesNotMatch(r.out(), /Private|SCRIPT ERROR/)
})

test('a reply Claude gives beside its work shows as a headline', async t => {
  const home = storyHome(t), { project, claudeChat, claudeRow, claudeUser } = home
  const c = claudeChat(claudeUser('before the launch'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const r = reader(t, home)
  await r.until(status('watching', 1), 'chat')
  let n = 0
  const quote = text => 'The user has read this reply of yours: ' + JSON.stringify(text)
  const note = (content, attachment = {}, fields = {}) => JSON.stringify({ type: 'attachment', uuid: 's' + ++n, timestamp: new Date().toISOString(), cwd: project, isSidechain: false,
    attachment: { type: 'hook_additional_context', hookName: 'prompt.submit', hookEvent: 'UserPromptSubmit', isOwnText: true,
      content: ['Private instructions before', content, 'Private instructions after'], ...attachment }, ...fields }) + '\n'
  const once = note(quote('The "wings" come first.\n\nThen the tail.'))
  c.append(claudeUser('Paint the wings') + once + once +
    // A person's own hook, another wording, a broken quote, a helper and a credential.
    note(quote('Private hook'), { hookName: 'UserPromptSubmit', isOwnText: undefined }) + note('Private wording: "Private"') + note('The user has read this reply of yours: "Private') +
    note(quote('Private helper'), {}, { isSidechain: true }) + note(quote('Private password is hunter2')) + note(null, { content: 'Private text' }) +
    note(quote('The tail is next.')) + claudeRow('assistant', [{ type: 'text', text: 'done' }], {}, { id: 'end', stop_reason: 'end_turn' }) + note(quote('Private, after the turn')))
  await r.until((name, d) => name === 'turn.finished' && d.outcome === 'completed', 'end')
  await wait(800)
  const said = r.seen().filter(([name, text]) => name === 'headline' && text).map(([, text]) => text)
  assert.deepEqual([...new Set(said)], ['The "wings" come first.  Then the tail.', 'The tail is next.', 'done'])
  assert.doesNotMatch(r.out(), /Private|SCRIPT ERROR/)
})

test('tools carry a short label and plans their steps, for any view', async t => {
  const home = storyHome(t), { project, chat, user, event, claudeChat, claudeRow, claudeUser } = home
  const codex = chat(user('paint')), c = claudeChat(claudeUser('before the launch'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const r = reader(t, home, '--messages=on')
  await r.until(status('watching', 2), 'chats')
  let n = 0
  const call = (name, input) => claudeRow('assistant', [{ type: 'tool_use', id: 't' + ++n, name, input }], {}, { id: 'r' + n, stop_reason: 'tool_use' })
  const plan = input => call('mcp__ccd_turn__update_plan', input)
  const step = (content, status) => ({ content, status })
  const item = fields => event('item_completed', { item: { id: 'i' + ++n, status: 'completed', ...fields } })
  c.append(claudeUser('Paint the wings') + call('Bash', { command: 'Private command', description: 'Fix the paint' }) + call('Edit', { file_path: '/Private/wings.md', old_string: 'Private' }) +
    call('Grep', { pattern: 'tail' }) + call('Bash', { command: 'Private', description: 'Use password=Private' }) + call('Skill', { skill: 'Private' }) +
    claudeRow('assistant', [{ type: 'text', text: 'Mixing now' }], {}, { id: 'both', stop_reason: 'tool_use' }) +
    claudeRow('assistant', [{ type: 'tool_use', id: 'both1', name: 'mcp__ccd_turn__update_plan', input: { intro: 'Private, as this reply has text' } }], {}, { id: 'both', stop_reason: 'tool_use' }) +
    plan({ intro: 'I will paint the wings.', items: [step('Mix', 'completed'), step('Paint', 'in_progress'), step('Dry', 'pending')] }) + plan({ advance: true }) + plan({ done: [3], start: 1 }) + plan({ done: [9], start: 9 }) +
    call('mcp__mail__search', { query: 'Private', description: 'Private' }) + call('mcp__ccd_turn__wrap_up', { recap: 'Private' }))
  codex.append(item({ type: 'CommandExecution', exit_code: 0, command: ['/bin/zsh', '-lc', 'make wings\nPrivate'], aggregated_output: 'Private' }) +
    item({ type: 'FileChange', changes: { '/Private/wing.md': { type: 'update' }, '/Private/tail.md': { type: 'add' } } }) + item({ type: 'CommandExecution', exit_code: 0, command: 'export API_KEY=Private' }))
  await r.until((name, d) => name === 'plan.changed' && d.steps.every(s => s.state === 'done'), 'plan')
  await r.until((name, d) => name === 'tool.finished' && d.tool === 'i' + n, 'codex')
  // The sentence above the steps is a message. Text in the same reply comes first.
  const said = r.seen().filter(([name, text]) => name === 'headline' && text).map(([, text]) => text)
  assert.deepEqual([...new Set(said)], ['Mixing now', 'I will paint the wings.'])
  const tools = (name, app) => r.seen().filter(([event, d]) => event === name && d.app === app).map(([, d]) => d.label)
  assert.deepEqual(tools('tool.started', 'claude').slice(0, 5), ['Fix the paint', 'wings.md', 'tail', undefined, undefined])
  assert.deepEqual(tools('tool.finished', 'codex'), ['make wings', 'wing.md +1 more', undefined])
  assert.deepEqual(r.seen().filter(([name]) => name === 'plan.changed').map(([, d]) => d.steps.map(s => s.text + ' ' + s.state)), [
    ['Mix done', 'Paint current', 'Dry waiting'], ['Mix done', 'Paint done', 'Dry current'], ['Mix current', 'Paint done', 'Dry done'], ['Mix done', 'Paint done', 'Dry done']])
  assert.doesNotMatch(r.out(), /Private|SCRIPT ERROR/)
})

test('work leaves questions open and form replies clear only matching items', async t => {
  const home = storyHome(t), { chat, user, event, agent, claudeChat, claudeUser, claudeRow, project } = home
  const item = payload => JSON.stringify({ type: 'response_item', timestamp: new Date().toISOString(), payload }) + '\n'
  const name = 'request_user_input_async'
  const ask = (call_id, count = 1) => item({ type: 'function_call', name, call_id, status: 'completed',
    arguments: JSON.stringify({ questions: Array(count).fill({ question: 'Private question?' }) }) })
  const reply = (id, index) => {
    const answers = [{ questionItemId: JSON.stringify([name, id, index]), question: 'Private question?', answer: 'Private answer' }]
    const text = '<send_user_message_question_reply>\n' + JSON.stringify(answers) + '\n</send_user_message_question_reply>\n'
    const content = [{ type: 'input_text', text }]
    return item({ type: 'message', role: 'user', content }) +
      event('item_completed', { item: { id: id + index, type: 'UserMessage', content } })
  }
  const form = event('item_completed', { item: { type: 'AgentMessage', id: 'pending', delivery: 'async', phase: 'final_answer',
    questions: [{ title: 'Private question?' }, { title: 'Private question?' }], content: [] } })
  const cx = chat(user('go') + ask('pending', 2) + form + item({ type: 'function_call_output', call_id: 'pending', output: '{"accepted":true}' }))
  const tool = { type: 'tool_use', id: 'other', name: 'AskUserQuestion', input: { questions: [{ question: 'Private question?' }] } }
  const cl = claudeChat(claudeUser('go') + claudeRow('assistant', [tool], {}, { stop_reason: 'tool_use' }), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const result = id => claudeRow('user', [{ type: 'tool_result', tool_use_id: id, content: 'Private answer' }])
  const r = reader(t, home, '--replay=1')
  const pending = app => r.until((n, d) => n === 'question.asked' && d.app === app, app + ' question')
  const codex = await pending('codex'), { blocks, ...claude } = await pending('claude')
  assert.equal(blocks, true) // Claude waits for its form. Codex works on beside it.
  const rows = await r.until(n => n === 'replay', 'replay')
  assert.equal(rows.filter(x => x.event === 'question.asked').length, 2)
  assert.deepEqual(Object.keys(codex).sort(), ['app', 'session', 'turn'])
  cx.append(command(event, 'run') + reply('other', 0) + reply('pending', 0) + agent('Still working?','final_answer') + event('task_complete'))
  cl.append(result('pending') + claudeRow('assistant', [{ type: 'text', text: 'Checking' }], {}, { stop_reason: 'tool_use' }))
  await r.until(n => n === 'turn.finished', 'completed work')
  await r.until((n,d) => n === 'headline' && d.includes('Checking'), 'Claude update')
  const cleared = () => r.seen().filter(([n]) => n === 'question.cleared').map(([,d]) => d)
  assert.deepEqual(cleared(), [])
  cl.append(result('other'))
  await r.until(n => n === 'question.cleared', 'Claude reply')
  assert.deepEqual(cleared(), [claude])
  cx.append(reply('pending', 1))
  await r.until((n,d) => n === 'question.cleared' && d.app === 'codex', 'late Codex reply')
  assert.deepEqual(cleared(), [claude, codex])
  assert.equal(r.seen().filter(([n]) => n === 'question.asked').length, 2)
  assert.doesNotMatch(r.out(), /Private question|Private answer|SCRIPT ERROR/)
})

test('plain replies clear only their own chat, even with message previews off', async t => {
  const home = storyHome(t), { chat, user, event, claudeChat, claudeUser, claudeRow, project } = home
  const form = id => event('item_completed', { item: { type: 'AgentMessage', id, delivery: 'async', questions: [{ title: 'Install?' }], content: [] } })
  const codex = chat(user('start') + form('first'))
  const other = chat(user('start') + form('second'))
  const ask = id => claudeRow('assistant', [{ type: 'tool_use', id, name: 'AskUserQuestion', input: {} }], {}, { stop_reason: 'tool_use' })
  const claude = claudeChat(claudeUser('start') + ask('first'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const r = reader(t, home, '--messages=off')
  const signals = name => r.seen().filter(([n]) => n === name).map(([,d]) => d)
  const cleared = () => signals('question.cleared')
  await r.until(() => signals('question.asked').length === 3, 'three open chats')
  const message = (text, type) => JSON.stringify({ type: 'response_item', timestamp: new Date().toISOString(), payload: {
    type: 'message', role: 'user', content: [{ type: 'input_text', text }],
    internal_chat_message_metadata_passthrough: { turn_id: 'test-turn', content_item_kinds: ['user.text'], content_item_metadata: [{ provenance: { type } }] }
  } }) + '\n'
  const sent = content => JSON.stringify({ type: 'queue-operation', operation: 'enqueue', timestamp: new Date().toISOString(), content }) + '\n'
  const typed = 'Install once fixed'
  other.append(message('Automatic context', 'system') + command(event, 'still-working'))
  claude.append(sent('<task-notification>done</task-notification>') + claudeUser('Automatic update', { isMeta: true }))
  codex.append(message(typed, 'user') + event('item_completed', { item: { id: 'reply', type: 'UserMessage', content: [{ type: 'text', text: typed }] } }) + event('task_complete'))
  const finished = await r.until(n => n === 'turn.finished', 'installation finished')
  assert.deepEqual(cleared().map(d => d.turn), [finished.turn])
  claude.append(sent('yes'))
  await r.until(() => cleared().length === 2, 'queued Claude reply')
  assert.equal(cleared()[1].app, 'claude')
  other.append(event('task_complete') + user('What about the other option?'))
  await r.until(() => cleared().length === 3, 'late Codex message')
  assert.deepEqual(cleared().map(d => d.turn).sort(), signals('question.asked').map(d => d.turn).sort())
  assert.equal(signals('turn.started').length, 3)
  assert.doesNotMatch(r.out(), /Install once fixed|user\.words|SCRIPT ERROR/)
  const again = reader(t, home, '--messages=off', '--replay=1')
  const rows = await again.until(n => n === 'replay', 'history after reopening')
  assert.equal(rows.filter(x => x.event === 'question.cleared').length, 3)
  assert.ok(!again.seen().some(([n]) => n === 'question.asked'))
  assert.doesNotMatch(again.out(), /Install once fixed|user\.words|SCRIPT ERROR/)
})

test('cancelled prompts stay in replay and a live cancellation releases the marker', async t => {
  const home = storyHome(t), { chat, user, event } = home
  const question = JSON.stringify({ type: 'response_item', timestamp: new Date().toISOString(), payload: {
    type: 'function_call', name: 'request_user_input_async', call_id: 'prompt', arguments: '{"questions":[{"question":"Where?"}]}'
  } }) + '\n'
  const c = chat(user('go') + question + event('turn_aborted'))
  const r = reader(t, home, '--replay=1')
  const rows = await r.until(n => n === 'replay', 'history')
  assert.deepEqual(rows.filter(x => x.event.startsWith('question.')).map(x => x.event), ['question.asked','question.cleared'])
  assert.equal(r.seen().filter(([n]) => n.startsWith('question.')).length, 0)
  c.append(event('task_started', { turn_id: 'next' }) + event('item_completed', { turn_id: 'next',
    item: { type: 'AgentMessage', id: 'form', delivery: 'async', questions: [{ title: 'Where?' }], content: [] } }))
  const request = await r.until(n => n === 'question.asked', 'request')
  c.append(event('turn_aborted', { turn_id: 'next' }))
  assert.deepEqual(await r.until(n => n === 'question.cleared', 'cancel'), request)
})

// Rows as Claude Code writes them for a helper in the background.
function helped(home) {
  const { claudeRow, claudeSays } = home, stamp = () => new Date().toISOString()
  const note = (id, status) => `<task-notification>\n<task-id>${id}</task-id>\n<tool-use-id>t</tool-use-id>\n<status>${status}</status>\n<summary>private summary</summary>\n<result>private report</result>\n</task-notification>`
  const result = (id, toolUseResult) => claudeRow('user', [{ type: 'tool_result', tool_use_id: id, content: 'private launch' }], { toolUseResult })
  const call = (id, name) => claudeRow('assistant', [{ type: 'tool_use', id, name, input: { prompt: 'private task' } }], {}, { id: 'm-' + id, stop_reason: 'tool_use' })
  let n = 0
  return {
    chat: body => home.claudeChat(body, home.project.replace(/[^a-zA-Z0-9]/g, '-')),
    launch: (id, agentId = 'agent-' + id) => call(id, 'Agent') + result(id, { status: 'async_launched', agentId, isAsync: true }),
    resume: (id, agentId) => call(id, 'SendMessage') + result(id, { success: true, resumedAgentId: agentId }),
    report: (id, status = 'completed', operation = 'enqueue') => JSON.stringify({ type: 'queue-operation', operation, timestamp: stamp(), content: note(id, status) }) + '\n',
    wake: (id, status = 'completed') => claudeRow('user', note(id, status), { origin: { kind: 'task-notification' } }),
    pickup: (id, status = 'completed') => JSON.stringify({ type: 'attachment', uuid: 'p' + ++n, timestamp: stamp(), isSidechain: false,
      attachment: { type: 'queued_command', prompt: note(id, status), commandMode: 'task-notification' } }) + '\n',
    says: text => claudeSays(text, 'end_turn').replace('"message":{', `"message":{"id":"r${++n}","model":"claude-opus-5-6","usage":{"input_tokens":1,"output_tokens":1},`),
  }
}
const ends = r => r.seen().filter(([name]) => name === 'turn.finished').map(([, d]) => d)
const says = text => (name, d) => name === 'headline' && d === text

test('a turn waits for its helpers and ends once', async t => {
  const home = storyHome(t), { claudeUser } = home, h = helped(home)
  const c = h.chat(claudeUser('start') + h.launch('a') + h.launch('b') + h.says('Both are on it.'))
  const r = reader(t, home) // It opens while Claude rests.
  await r.until((name, d) => name === 'tool.started' && d.kind === 'agent', 'helper at launch')
  c.append(h.report('agent-a') + h.report('agent-a', 'completed', 'remove') + h.wake('agent-a') + h.says('One is back.'))
  await r.until(says('One is back.'), 'first report')
  await wait(800)
  assert.equal(ends(r).length, 0)
  assert.equal(r.names().at(-1), 'tool.started agent') // The other one is told again.
  // This report comes just before an answer. Reading something else is not reading it.
  c.append(h.report('agent-b', 'failed') + h.pickup('shell') + h.says('Nearly there.'))
  await r.until(says('Nearly there.'), 'answer before the report is read')
  await wait(800)
  assert.equal(ends(r).length, 0)
  c.append(h.pickup('agent-b') + h.says('All done.'))
  const end = await r.until(name => name === 'turn.finished', 'end')
  assert.equal(end.outcome, 'completed')
  assert.equal(end.total.tools.finished, 2)
  assert.deepEqual(r.names().filter(name => name.startsWith('tool.finished')), ['tool.finished agent', 'tool.finished agent failed'])
  await wait(800)
  assert.equal(r.names().filter(name => name === 'turn.started').length, 1)
  assert.equal(ends(r).length, 1)
  assert.doesNotMatch(r.out(), /private|agent-[ab]|SCRIPT ERROR/)
})

test('a helper started while another holds the turn keeps it open too', async t => {
  const home = storyHome(t), { claudeUser } = home, h = helped(home)
  const c = h.chat(claudeUser('start'))
  const r = reader(t, home)
  await r.until(name => name === 'turn.started', 'turn')
  c.append(h.launch('a') + h.launch('b') + h.says('Two are on it.') + h.report('agent-a') + h.wake('agent-a') + h.launch('c') + h.says('One more.'))
  await r.until(says('One more.'), 'new helper')
  c.append(h.report('agent-b') + h.wake('agent-b') + h.says('Only the new one is left.'))
  await r.until(says('Only the new one is left.'), 'second report')
  await wait(800)
  assert.equal(ends(r).length, 0)
  c.append(h.report('agent-c') + h.wake('agent-c') + h.says('All done.'))
  assert.equal((await r.until(name => name === 'turn.finished', 'end')).total.tools.finished, 3)
  await wait(800)
  assert.equal(ends(r).length, 1)
  assert.equal(r.names().filter(name => name === 'turn.started').length, 1)
})

test('a resumed helper holds the turn again, and a stopped one lets it go', async t => {
  const home = storyHome(t), { claudeUser } = home, h = helped(home)
  const c = h.chat(claudeUser('start'))
  const r = reader(t, home)
  await r.until(name => name === 'turn.started', 'turn')
  c.append(h.launch('a') + h.says('Waiting.') + h.report('agent-a') + h.wake('agent-a') + h.resume('s', 'agent-a') + h.says('Again.'))
  await r.until(says('Again.'), 'second wait')
  await wait(800)
  assert.equal(ends(r).length, 0)
  assert.equal(r.names().at(-1), 'tool.started agent')
  c.append(h.report('agent-a', 'stopped'))
  assert.equal((await r.until(name => name === 'turn.finished', 'end')).outcome, 'interrupted')
})

test('a new message ends the turn, and its helper holds the next one', async t => {
  const home = storyHome(t), { claudeUser, claudeRow } = home, h = helped(home)
  const c = h.chat(claudeUser('start'))
  const r = reader(t, home)
  await r.until(name => name === 'turn.started', 'turn')
  c.append(h.launch('a') + h.says('Waiting.') + claudeUser('something else') + h.says('Answered.'))
  await r.until(says('Answered.'), 'answer')
  await wait(800)
  assert.deepEqual(ends(r).map(d => d.outcome), ['unknown'])
  assert.equal(r.names().at(-1), 'tool.started agent')
  c.append(claudeRow('user', [{ type: 'text', text: '[Request interrupted by user]' }]))
  await r.until((name, d) => name === 'turn.finished' && d.outcome === 'interrupted', 'interruption')
  const before = r.names().length
  c.append(h.report('agent-a')) // Nothing is open, so nothing opens.
  await wait(1000)
  assert.equal(r.names().length, before)
  c.append(h.wake('agent-a') + h.says('Read it.'))
  await r.until((name, d) => name === 'turn.finished' && d.outcome === 'completed', 'answer to the late report')
})

test('a helper that never reported is forgotten after a quiet time', async t => {
  const home = storyHome(t), { claudeUser } = home, h = helped(home)
  const c = h.chat(ago(20, claudeUser('start') + h.launch('a') + h.says('Waiting.')))
  const r = reader(t, home)
  await r.until(status('watching', 1), 'chat')
  c.append(claudeUser('back again') + h.says('Hello.'))
  assert.equal((await r.until(name => name === 'turn.finished', 'end')).outcome, 'completed')
})

test('a usage limit is named, another error is not, and neither is quoted', async t => {
  const home = storyHome(t), { claudeUser, claudeRow } = home, h = helped(home)
  const failed = error => claudeRow('assistant', [{ type: 'text', text: 'private notice' }], { isApiErrorMessage: true, error },
    { id: error, model: '<synthetic>', stop_reason: 'stop_sequence' })
  const c = h.chat(claudeUser('start'))
  const r = reader(t, home)
  await r.until(name => name === 'turn.started', 'turn')
  c.append(h.launch('a') + failed('rate_limit'))
  const end = await r.until(name => name === 'turn.finished', 'limit')
  assert.deepEqual([end.outcome, end.reason], ['stopped', 'limit'])
  const before = r.names().length
  c.append(h.report('agent-a', 'failed'))
  await wait(1000)
  assert.equal(r.names().length, before)
  c.append(claudeUser('again') + failed('server_error'))
  await r.until((name, d) => name === 'turn.finished' && !d.reason, 'other error')
  assert.equal(ends(r).at(-1).outcome, 'stopped')
  assert.doesNotMatch(r.out(), /private|SCRIPT ERROR/)
})

test('Codex shows a wait for its helpers, and counts each helper once', async t => {
  const home = storyHome(t), { chat, event, user } = home
  const rest = (type, fields, turn = 'test-turn') => JSON.stringify({ type: 'response_item', timestamp: new Date().toISOString(),
    payload: { type, internal_chat_message_metadata_passthrough: { turn_id: turn }, ...fields } }) + '\n'
  const wait_ = (id, turn) => rest('function_call', { name: 'wait_agent', call_id: id, arguments: '{"private":1}' }, turn)
  const output = id => rest('function_call_output', { call_id: id, output: 'private output' })
  const item = fields => event('item_completed', { item: fields })
  const over = id => item({ type: 'CollabAgentToolCall', id, tool: 'wait', status: 'completed' })
  const helper = (id, kind = 'completed') => item({ type: 'SubAgentActivity', id, kind, agent_path: 'private path', agent_thread_id: 'private thread' })
  const c = chat(user('go') + wait_('early'))
  const r = reader(t, home, '--replay=1')
  // Opened during a wait.
  await r.until((name, d) => name === 'tool.started' && d.kind === 'agent', 'running wait')
  c.append(helper('call', 'started') + helper('one') + over('early') + output('early') + // Ends the wait.
    helper('two') + helper('two') + // Outside a wait, and logged twice.
    wait_('other', 'another turn') + wait_('late') + over('late') + output('late') + // Ends without a helper.
    wait_('third') + output('third') + helper('three') + event('task_complete'))
  const { total } = await r.until(name => name === 'turn.finished', 'end')
  assert.deepEqual(r.names(), ['turn.started', 'tool.started agent', 'tool.finished agent', 'tool.finished agent',
    'tool.started agent', 'tool.started agent', 'tool.finished agent', 'turn.finished'])
  assert.equal(total.tools.finished, 3)
  const tools = r.seen().filter(([name]) => name.startsWith('tool.')).map(([, d]) => d.tool)
  assert.equal(tools[0], tools[1])
  assert.equal(new Set(tools).size, 5)
  await r.until((name, rows) => name === 'replay' && rows.some(row => row.event === 'tool.started'), 'replay')
  assert.doesNotMatch(r.out(), /private|SCRIPT ERROR|ERROR:/)
})
