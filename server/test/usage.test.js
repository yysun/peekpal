// The private usage store: incremental export, no double counting, history equal to live activity.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawn, spawnSync } from 'node:child_process'
import { randomBytes } from 'node:crypto'
import { once } from 'node:events'
import { appendFileSync, chmodSync, copyFileSync, mkdirSync, readFileSync, renameSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { basename, dirname, join } from 'node:path'
import { DatabaseSync } from 'node:sqlite'
import { fileURLToPath } from 'node:url'
import { zstdCompressSync } from 'node:zlib'
import { createActivity } from '../src/activity.js'
import { sessionFiles } from '../src/session-files.js'
import { createStoryFeed } from '../src/stream.js'
import { createUsageHistory } from '../src/usage-history.js'
import { summarize } from '../src/usage-report.js'
import { exportUsage, openStore, readUsageHistory, savedEvents, saveStory, storePath, storyAt } from '../src/usage-store.js'
import { storyHome } from '../fixtures/story-home.js'

const cli = fileURLToPath(new URL('../bin/peekpal.js', import.meta.url))

function setup(t) {
  const fixture = storyHome(t)
  process.env.PEEKPAL_HOME = join(fixture.home, 'store')
  t.after(() => { delete process.env.PEEKPAL_HOME })
  const homes = { codexHome: fixture.root, claudeHome: fixture.claudeHome }
  const reply = (id, content, stop_reason, usage = {}, model = 'claude-opus-5-6') => content.map(part =>
    fixture.claudeRow('assistant', [part], {}, { id, model, stop_reason, usage: { input_tokens: 0, output_tokens: 0, ...usage } })).join('')
  const call = (id, name) => ({ type: 'tool_use', id, name, input: { command: 'private-command' } })
  const result = (id, is_error = false) => fixture.claudeRow('user', [{ type: 'tool_result', tool_use_id: id, is_error, content: 'private-output' }])
  const says = text => ({ type: 'text', text })
  const context = JSON.stringify({ timestamp: new Date().toISOString(), type: 'turn_context', payload: { model: 'gpt-6.2-sol' } }) + '\n'
  const count = (total, output) => fixture.event('token_count', { info: { total_token_usage: { total_tokens: total },
    last_token_usage: { input_tokens: 1000, cached_input_tokens: 800, output_tokens: output, reasoning_output_tokens: 0 } } })
  const save = () => exportUsage(homes)
  function open(work) {
    const db = openStore()
    try { return work(db) } finally { db.close() }
  }
  const events = () => open(db => [...savedEvents(db)])
  return { ...fixture, homes, reply, call, result, says, context, count, save, open, events }
}

test('a second export reads nothing, and new work adds only itself', async t => {
  const { save, events, claudeChat, claudeUser, reply, call, result, says } = setup(t)
  const chat = claudeChat(claudeUser('private-prompt') + reply('m1', [call('a', 'Bash')], 'tool_use', { output_tokens: 10 }))
  assert.deepEqual(await save(), { read: 1, added: 3, unreadable: 0, unavailable: 0, refused: 0, mixed: 0 })
  assert.deepEqual([(await save()).read, events().length], [0, 3])
  chat.append(result('a') + reply('m2', [says('private-reply')], 'end_turn') + '{"half":')
  const next = await save()
  assert.deepEqual([next.read, next.added, next.unreadable], [1, 3, 0])
  assert.deepEqual(events().map(({ event }) => event),
    ['turn.started', 'model.replied', 'tool.started', 'tool.finished', 'model.replied', 'turn.finished'])
  // A row that is complete but broken is reported, and the rest of the chat is kept.
  chat.append('\n' + claudeUser('More'))
  const broken = await save()
  assert.deepEqual([broken.added, broken.unreadable], [1, 1])
  rmSync(chat.file)
  assert.deepEqual([(await save()).unavailable, events().length], [0, 7])
})

test('copied, moved, compressed and archived chats count once', async t => {
  const { root, save, events, chat, user, event, context, count, claudeChat, claudeUser, reply, call, says } = setup(t)
  const prompt = claudeUser('Go')
  const first = reply('m1', [call('a', 'Bash')], 'tool_use')
  // The truncated copy is older on disk, so it is read first and must not hide the real end.
  const copy = claudeChat(prompt + first + claudeUser('Another way'))
  await new Promise(resolve => setTimeout(resolve, 10))
  claudeChat(prompt + first + reply('m2', [says('Done')], 'end_turn'))
  const work = chat(user('Go') + context + count(1100, 100) + event('task_complete'))
  await save()
  const before = events()
  assert.equal(before.filter(({ event }) => event === 'turn.started').length, 3)
  assert.deepEqual(before.filter(({ event }) => event === 'turn.finished').map(({ app, facts }) => [app, facts.outcome]).sort(),
    [['claude', 'completed'], ['codex', 'completed']])

  writeFileSync(work.file + '.zst', zstdCompressSync(readFileSync(work.file)))
  rmSync(work.file)
  assert.deepEqual([(await save()).added, events().length], [0, before.length])
  mkdirSync(join(root, 'archived_sessions'))
  renameSync(work.file + '.zst', join(root, 'archived_sessions', basename(work.file) + '.zst'))
  renameSync(copy.file, join(dirname(copy.file), 'moved.jsonl'))
  assert.deepEqual([(await save()).added, events().length], [0, before.length])
})

test('a compressed archived chat is saved on first sight, and a damaged one waits', async t => {
  const { root, save, events, chat, user, event, context, count } = setup(t)
  const work = chat(user('Go') + context + count(1100, 100) + event('note', { filler: randomBytes(400_000).toString('hex') }) + event('task_complete'))
  const packed = zstdCompressSync(readFileSync(work.file))
  rmSync(work.file)
  mkdirSync(join(root, 'archived_sessions'))
  const file = join(root, 'archived_sessions', basename(work.file) + '.zst')
  writeFileSync(file, 'damaged')
  assert.deepEqual([(await save()).unavailable, events().length], [1, 0])
  // Node unpacks a cut-off file without an error, so half a chat must not pass for a whole one.
  writeFileSync(file, packed.subarray(0, packed.length >> 1))
  assert.deepEqual([(await save()).unavailable, events().length], [1, 0])
  writeFileSync(file, packed)
  assert.deepEqual([(await save()).unavailable, events().length], [0, 3])
})

test('unowned, subagent and mixed-account chats stay out', async t => {
  const { home, save, events, chat, user } = setup(t)
  chat(user('No creator'), undefined, '')
  const sub = chat(user('Helper'))
  writeFileSync(sub.file, readFileSync(sub.file, 'utf8').replace('"thread_source":"user"', '"thread_source":"subagent"'))
  chat(user('Mine'), join(home, 'shared'))
  chat(user('Theirs'), join(home, 'shared'), 'other-account')
  const { added, refused, mixed } = await save()
  assert.deepEqual([added, refused, mixed, events().length], [0, 1, 2, 0])
  assert.equal((await save()).refused, 1)
})

test('two exports at once save each event once', async t => {
  const { env, home, project, events, claudeChat, claudeUser, reply, says } = setup(t)
  for (let i = 0; i < 20; i++) claudeChat(claudeUser('Go') + reply('m' + i, [says('Done')], 'end_turn'))
  const run = () => spawn(process.execPath, [cli, 'export'], { cwd: project, env: { ...env, PEEKPAL_HOME: join(home, 'store') }, stdio: 'ignore' })
  const codes = await Promise.all([run(), run()].map(child => once(child, 'exit')))
  assert.deepEqual(codes.map(([code]) => code), [0, 0])
  assert.equal(events().length, 60)
})

test('the store is private and holds no text', async t => {
  const { save, claudeChat, claudeUser, reply, call, result, says, chat, user, event } = setup(t)
  claudeChat(claudeUser('private-prompt') + reply('m1', [{ type: 'thinking', thinking: 'private-thought' },
    call('a', 'mcp__private-server__x')], 'tool_use', {}, 'private model') + result('a') + reply('m2', [says('private-reply')], 'end_turn'))
  chat(user('private-prompt') + event('item_completed', { item: { id: 'x', type: 'CommandExecution', command: ['private-command'] } }))
  await save()
  const bytes = readFileSync(storePath(), 'latin1')
  assert.doesNotMatch(bytes, /private[- ](?:prompt|thought|server|reply|output|command|model)|mcp__|"account"/)
  assert.equal(statSync(storePath()).mode & 0o777, 0o600)
  chmodSync(storePath(), 0o644)
  assert.throws(() => openStore(), /private file/)
  chmodSync(storePath(), 0o600)
  const db = new DatabaseSync(storePath())
  db.exec('PRAGMA user_version = 99')
  db.close()
  await assert.rejects(save(), /another PeekPal version/)
})

test('history rebuilds exactly what a live viewer saw', async t => {
  const { homes, project, save, open, claudeChat, claudeUser, claudeRow, reply, call, result, says, chat, user, event, context, count } = setup(t)
  const live = createActivity(project, homes, Date.now() - 5)
  const seen = []
  const scan = async () => { seen.push(...live.scan(await sessionFiles(homes)).events) }
  const pause = () => new Promise(resolve => setTimeout(resolve, 3))
  await scan()
  const usage = { input_tokens: 1000, cache_creation_input_tokens: 2000, cache_creation: { ephemeral_1h_input_tokens: 2000 }, output_tokens: 500, speed: 'fast' }
  const own = claudeChat(claudeUser('Go') + reply('m1', [call('a', 'Bash')], 'tool_use', usage))
  await scan(); await pause()
  own.append(result('a', true)); await scan(); await pause()
  own.append(reply('m2', [says('Done')], 'end_turn')); await scan(); await pause()
  own.append(claudeRow('user', '<task-notification>x</task-notification>', { origin: { kind: 'task-notification' } }) + reply('m3', [call('b', 'Read')], 'tool_use'))
  await scan(); await pause()
  own.append(claudeUser('Next')); await scan(); await pause()
  const codex = chat(user('Go') + context + count(1100, 100)); await scan(); await pause()
  codex.append(event('item_completed', { started_at_ms: 1, completed_at_ms: 9, item: { id: 'x', type: 'FileChange', status: 'failed' } })); await scan(); await pause()
  codex.append(event('task_complete')); await scan(); await pause()
  own.append(claudeUser('[Request interrupted by user]')); await scan()
  await save()
  assert.ok(seen.length > 14)
  assert.deepEqual(open(db => readUsageHistory(db, project, 0)), { story: null, skipped: 0, events: seen })

  // Starting inside a turn leaves out what was watched, and keeps the whole turn's totals.
  const middle = Date.parse(seen[2].data.at)
  const rest = open(db => readUsageHistory(db, project, middle)).events
  assert.deepEqual(rest.map(({ event, data: { at, total } }) => [event, at, total]),
    seen.filter(({ data }) => Date.parse(data.at) > middle).map(({ event, data: { at, total } }) => [event, at, total]))
  assert.deepEqual(open(db => readUsageHistory(db, project, Date.now())).events, [])
  assert.deepEqual(open(db => readUsageHistory(db, project + '-other', 0)).events, [])
})

test('the report adds up tokens, cost, failures and missing data', async t => {
  const { home, project, env, save, events, claudeChat, claudeUser, reply, call, result, says } = setup(t)
  mkdirSync(join(project, '.git'))
  const inside = { cwd: join(project, 'src', 'gone') }
  claudeChat(claudeUser('Go', inside) + reply('m1', [call('a', 'Bash'), call('b', 'Read')], 'tool_use', { output_tokens: 1_000_000 }) +
    result('a') + result('b', true) + reply('m2', [says('Done')], 'end_turn', { output_tokens: 1000 }, 'claude-future-1'))
  claudeChat(claudeUser('Quiet', { cwd: home }))
  await save()
  const { projects, weeks, models, silent } = summarize(events())
  const { ms, ...usage } = projects.get(project)
  assert.deepEqual(usage, { turns: 1, replies: 2, tools: 2, failed: 1, tokens: 1_001_000, costUsd: 20, unpriced: 1 })
  assert.deepEqual([[...weeks.values()][0].turns, models.get('claude-future-1').unpriced, silent], [2, 1, 1])

  const run = (...args) => spawnSync(process.execPath, [cli, ...args], { cwd: project, encoding: 'utf8', env: { ...env, PEEKPAL_HOME: join(home, 'store') } })
  const { stdout, status } = run('report')
  assert.equal(status, 0)
  assert.match(stdout, /~\/project +1 .*\$20\.00\+/)
  assert.match(stdout, /claude-future-1 +1 +1\.0k +no price/)
  assert.match(stdout, /1 turns have no token data/)
  rmSync(join(home, 'store'), { recursive: true })
  const empty = run('report')
  assert.deepEqual([empty.status, /Run peekpal export first/.test(empty.stderr)], [1, true])
})

test('a history request waits for an export that starts after it, and shares it', async t => {
  const { home, project, save } = setup(t)
  await save()
  const log = join(home, 'runs')
  const gate = join(home, 'gate')
  writeFileSync(log, '')
  // Stands in for the export. Each run notes its start, then waits for the gate.
  const script = `const fs = require('fs'); fs.appendFileSync(${JSON.stringify(log)}, 'x')
    const timer = setInterval(() => { if (fs.existsSync(${JSON.stringify(gate)})) { clearInterval(timer); process.exit(Number(fs.readFileSync(${JSON.stringify(gate)}, 'utf8'))) } }, 5)`
  const errors = []
  const history = createUsageHistory(project, { command: [process.execPath, '-e', script], onError: error => errors.push(error) })
  t.after(history.stop)
  const first = history.refresh()
  while (!readFileSync(log, 'utf8')) await new Promise(resolve => setTimeout(resolve, 5))
  const answers = [history.read(0), history.read(0)]
  writeFileSync(gate, '0')
  await first
  assert.deepEqual((await Promise.all(answers)).map(({ stale }) => stale), [false, false])
  assert.equal(readFileSync(log, 'utf8'), 'xx')
  writeFileSync(gate, '1')
  assert.deepEqual([(await history.read(0)).stale, errors.length], [true, 1])
})

test('history needs the key and a valid time', async t => {
  const asked = []
  const feed = createStoryFeed('secret', () => [], async since => {
    asked.push(since)
    if (since === 0) throw new Error('No store')
    return { events: [] }
  })
  feed.server.listen(0, '127.0.0.1')
  await once(feed.server, 'listening')
  t.after(feed.close)
  const ask = (path, key = 'secret') => fetch('http://127.0.0.1:' + feed.server.address().port + path, { headers: { authorization: 'Bearer ' + key } })
  const at = '2026-12-23T10:00:00.000Z'
  const answer = await ask('/history?since=' + encodeURIComponent(at))
  assert.deepEqual([answer.status, await answer.json()], [200, { events: [] }])
  assert.deepEqual([(await ask('/history?since=' + at, 'wrong')).status, (await ask('/history')).status], [403, 403])
  for (const bad of ['', 'yesterday', '2026-13-40T00:00:00Z', '%E0']) assert.equal((await ask('/history?since=' + bad)).status, 400)
  assert.equal((await ask('/history?since=1970-01-01T00:00:00Z')).status, 503)
  assert.deepEqual(asked, [Date.parse(at), 0])
})

test('one odd row costs only itself', async t => {
  const { save, events, claudeChat, claudeUser, claudeRow, reply, call, result, says } = setup(t)
  claudeChat(claudeUser('Go') + claudeRow('assistant', [says('No id')], {}, { stop_reason: 'tool_use', usage: { output_tokens: 1 } }) +
    reply('m1', [call('a', 'Bash')], 'tool_use') + result('a') + reply('m2', [says('Done')], 'end_turn') +
    claudeRow('assistant', [says('Woke without an id')]) + claudeUser('No uuid', { uuid: undefined }))
  const { unreadable, unavailable } = await save()
  assert.deepEqual([unreadable, unavailable], [2, 0])
  assert.deepEqual(events().map(({ event }) => event).sort(),
    ['model.replied', 'model.replied', 'tool.finished', 'tool.started', 'turn.finished', 'turn.started', 'turn.started'])
})

test('a chat forked in the middle of a turn keeps the rest of that turn', async t => {
  const { project, save, open, claudeChat, claudeRow, reply, call, says } = setup(t)
  const at = seconds => ({ timestamp: new Date(Date.now() - 60_000 + seconds * 1000).toISOString() })
  const timed = (rows, seconds) => rows.trim().split('\n').map(row => JSON.stringify({ ...JSON.parse(row), ...at(seconds) }) + '\n').join('')
  const prompt = (text, seconds) => claudeRow('user', [{ type: 'text', text }], { origin: { kind: 'human' }, ...at(seconds) })
  const shared = prompt('Go', 0) + timed(reply('m1', [call('a', 'Bash')], 'tool_use'), 1)
  claudeChat(shared + prompt('Another way', 5))
  await new Promise(resolve => setTimeout(resolve, 10))
  claudeChat(shared + timed(claudeRow('user', [{ type: 'tool_result', tool_use_id: 'a', content: 'x' }]), 8) + timed(reply('m2', [says('Done')], 'end_turn'), 9))
  await save()
  const { events } = open(db => readUsageHistory(db, project, 0))
  assert.deepEqual(events.map(({ event, data: { turn, outcome } }) => [event, turn, outcome]), [
    ['turn.started', 1, undefined], ['model.replied', 1, undefined], ['tool.started', 1, undefined], ['turn.started', 2, undefined],
    ['tool.finished', 1, undefined], ['model.replied', 1, undefined], ['turn.finished', 1, 'completed']])
})

test('stories are kept per project and come back with the history', async t => {
  const { project, save, open, claudeChat, claudeUser, reply, says } = setup(t)
  const now = Date.now()
  saveStory(project, '# First', now - 5000)
  saveStory(project, '# Second', now + 60_000)
  saveStory(project + '-other', '# Elsewhere', now - 1000)
  claudeChat(claudeUser('Go') + reply('m1', [says('Done')], 'end_turn'))
  await save()
  const { story, events } = open(db => readUsageHistory(db, project, now - 1000))
  assert.deepEqual([story, events.map(({ event }) => event)], ['# First', ['turn.started', 'model.replied', 'turn.finished', 'story.updated']])
  assert.deepEqual(events[3].data, { at: new Date(now + 60_000).toISOString(), markdown: '# Second' })
  assert.deepEqual(open(db => [storyAt(db, project, now), storyAt(db, project, now - 6000), storyAt(db, project + '-none')]), ['# First', null, null])
})

test('a store from before stories were kept is upgraded with its history', async t => {
  const { save, events, open, project, claudeChat, claudeUser } = setup(t)
  claudeChat(claudeUser('Go'))
  await save()
  const db = new DatabaseSync(storePath())
  db.exec('DROP TABLE stories; PRAGMA user_version = 1')
  db.close()
  assert.equal(events().length, 1)
  saveStory(project, '# New')
  assert.equal(open(db => storyAt(db, project)), '# New')
})
