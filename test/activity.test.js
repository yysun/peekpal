import test from 'node:test'
import assert from 'node:assert/strict'
import { appendFileSync, copyFileSync, renameSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { createActivity } from '../src/activity.js'
import { sessionFiles } from '../src/session-files.js'
import { storyHome } from '../fixtures/story-home.js'

function setup(t) {
  const fixture = storyHome(t)
  const homes = { codexHome: fixture.root, claudeHome: fixture.claudeHome }
  const activity = createActivity(fixture.project, homes, Date.now() - 5)
  const all = []
  async function scan() {
    const { events, finished } = activity.scan(await sessionFiles(homes))
    all.push(...events)
    return { events, finished, names: events.map(({ event }) => event) }
  }
  // Claude writes one row per content block and repeats the usage on each.
  const reply = (id, content, stop_reason, usage = {}, model = 'claude-opus-5-6', fields) => content.map(part =>
    fixture.claudeRow('assistant', [part], fields, { id, model, stop_reason, usage: { input_tokens: 0, output_tokens: 0, ...usage } })).join('')
  const call = (id, name) => ({ type: 'tool_use', id, name, input: { command: 'private-command' } })
  const result = (id, is_error = false) => fixture.claudeRow('user', [{ type: 'tool_result', tool_use_id: id, is_error, content: 'private-output' }])
  const says = text => ({ type: 'text', text })
  return { ...fixture, activity, all, scan, reply, call, result, says }
}

test('a Claude turn reports running tools, counts each reply once, and totals its cost', async t => {
  const { activity, all, scan, reply, call, result, says, claudeChat, claudeUser } = setup(t)
  await scan()
  const usage = { input_tokens: 1000, cache_read_input_tokens: 100_000, cache_creation_input_tokens: 2000,
    cache_creation: { ephemeral_1h_input_tokens: 2000 }, output_tokens: 500, output_tokens_details: { thinking_tokens: 300 } }
  const chat = claudeChat(claudeUser('private-prompt') +
    reply('m1', [{ type: 'thinking', thinking: 'private-thought' }, call('a', 'Bash'), call('b', 'mcp__private-server__x')], 'tool_use', usage))
  const first = await scan()
  assert.deepEqual(first.names, ['turn.started', 'model.replied', 'tool.started', 'tool.started'])
  assert.equal(first.finished, false)
  const tokens = { input: 1000, cacheRead: 100_000, cacheWrite: 2000, output: 500, thinking: 300 }
  const { data } = first.events[1]
  assert.deepEqual([data.model, data.tokens, data.costUsd], ['claude-opus-5-6', tokens, 0.05])
  const [live] = activity.active()
  assert.deepEqual(live.running, [{ tool: 1, kind: 'command' }, { tool: 2, kind: 'tool' }])
  assert.deepEqual([live.app, live.model, live.total.tokens], ['claude', 'claude-opus-5-6', tokens])

  chat.append(result('a') + result('b', true) + result('b', true))
  const second = await scan()
  assert.deepEqual(second.events.map(({ event, data: { tool, kind, ok } }) => [event, tool, kind, ok]),
    [['tool.finished', 1, 'command', true], ['tool.finished', 2, 'tool', false]])
  chat.append(reply('m2', [{ type: 'thinking', thinking: '' }, says('private-reply')], 'end_turn', { output_tokens: 1000, output_tokens_details: { thinking_tokens: 0 } }))
  const third = await scan()
  assert.deepEqual(third.names, ['model.replied', 'turn.finished'])
  assert.equal(third.finished, true)
  const end = third.events[1].data
  assert.equal(end.outcome, 'completed')
  assert.deepEqual([end.total.tools, end.total.tokens.output, end.total.costUsd], [{ finished: 2, failed: 1 }, 1500, 0.07])
  assert.deepEqual(activity.active(), [])
  assert.doesNotMatch(JSON.stringify(all), /private|mcp|Bash|project/)
})

test('Claude wakes again without a prompt, stops on interruption, and hides an unpriced total', async t => {
  const { scan, reply, says, call, claudeChat, claudeUser, claudeRow } = setup(t)
  const chat = claudeChat(claudeUser('Go') + reply('m1', [says('Done')], 'end_turn'))
  await scan()
  chat.append(claudeRow('user', '<task-notification>x</task-notification>', { origin: { kind: 'task-notification' } }) +
    reply('m2', [call('a', 'Edit')], 'tool_use', { output_tokens: 10 }, 'claude-future-1'))
  const woke = await scan()
  assert.deepEqual(woke.names, ['turn.started', 'model.replied', 'tool.started'])
  assert.equal(woke.events[1].data.costUsd, null)
  // Older Claude Code versions do not record thinking tokens.
  assert.equal(woke.events[1].data.total.tokens.thinking, null)
  chat.append(claudeUser('[Request interrupted by user]'))
  const { events } = await scan()
  assert.deepEqual([events[0].data.outcome, events[0].data.total.costUsd], ['interrupted', null])
  chat.append(claudeUser('One') + claudeUser('Two'))
  assert.deepEqual((await scan()).events.map(({ event, data }) => [event, data.outcome]),
    [['turn.started', undefined], ['turn.finished', 'unknown'], ['turn.started', undefined]])
})

test('a slash command starts a turn only once Claude replies', async t => {
  const { home, scan, reply, call, claudeChat, claudeUser } = setup(t)
  await scan()
  const chat = claudeChat(claudeUser('<command-message>x</command-message>\n<command-name>/private</command-name>'))
  assert.deepEqual((await scan()).names, [])
  chat.append(reply('m1', [call('a', 'Bash')], 'tool_use'))
  assert.deepEqual((await scan()).names, ['turn.started', 'model.replied', 'tool.started'])
  claudeChat(claudeUser('<command-name>/x</command-name>', { cwd: home }) + reply('m2', [call('b', 'Bash')], 'tool_use'))
  assert.deepEqual((await scan()).names, [])
})

test('an oversized line is skipped without losing the rows around it', async t => {
  const { scan, reply, call, result, claudeChat, claudeUser, claudeRow } = setup(t)
  await scan()
  const chat = claudeChat(claudeUser('Go') + reply('m1', [call('a', 'Bash')], 'tool_use'))
  const huge = claudeRow('user', 'x'.repeat(20 * 1024 * 1024))
  chat.append(huge.slice(0, 9 * 1024 * 1024))
  assert.deepEqual((await scan()).names, ['turn.started', 'model.replied', 'tool.started'])
  chat.append(huge.slice(9 * 1024 * 1024) + result('a'))
  assert.deepEqual((await scan()).names, ['tool.finished'])
})

test('a turn that began before the reading window is never shown with partial totals', async t => {
  const { activity, scan, reply, call, result, says, claudeChat, claudeUser, claudeRow } = setup(t)
  const filler = claudeRow('system', 'x'.repeat(5 * 1024 * 1024))
  const chat = claudeChat(claudeUser('Go') + reply('m1', [call('a', 'Bash')], 'tool_use'))
  for (let i = 0; i < 14; i++) chat.append(filler)
  chat.append(result('a') + reply('m2', [says('Done')], 'end_turn'))
  assert.deepEqual((await scan()).names, [])
  assert.deepEqual(activity.active(), [])
  chat.append(claudeUser('Next'))
  assert.deepEqual((await scan()).names, ['turn.started'])
})

test('a replaced chat closes its open turn and repeats nothing', async t => {
  const { scan, reply, call, claudeChat, claudeUser } = setup(t)
  await scan()
  const chat = claudeChat(claudeUser('Go') + reply('m1', [call('a', 'Bash')], 'tool_use'))
  const [{ data: { session } }] = (await scan()).events
  await new Promise(resolve => setTimeout(resolve, 5))
  copyFileSync(chat.file, chat.file + '.new')
  appendFileSync(chat.file + '.new', reply('m2', [call('b', 'Read')], 'tool_use'))
  renameSync(chat.file + '.new', chat.file)
  const { events } = await scan()
  assert.deepEqual(events.map(({ event }) => event), ['turn.finished', 'model.replied', 'tool.started'])
  assert.ok(events.every(({ data }) => data.session === session))
  assert.equal(events[0].data.outcome, 'unknown')
})

test('other projects, subagents, malformed rows and old history stay silent', async t => {
  const { home, project, claudeHome, activity, scan, reply, call, says, claudeChat, claudeUser, claudeRow, chat, user, event } = setup(t)
  await scan()
  claudeChat(claudeUser('Elsewhere', { cwd: home }) + reply('m1', [call('a', 'Bash')], 'tool_use'))
  chat(user('Elsewhere') + event('task_complete'), home)
  const own = claudeChat(claudeRow('assistant', [call('s', 'Bash')], { isSidechain: true }))
  const old = { timestamp: new Date(Date.now() - 3_600_000).toISOString() }
  const resumed = claudeChat(claudeUser('Old', old) + reply('m0', [says('Old')], 'end_turn', {}, undefined, old))
  copyFileSync(resumed.file, join(claudeHome, 'projects', '-project', 'copy.jsonl'))
  assert.deepEqual((await scan()).events, [])
  assert.deepEqual(activity.active(), [])

  // A row can arrive in pieces, and one bad row must not hide or repeat the others.
  const row = reply('m3', [call('c', 'Read')], 'tool_use')
  own.append(claudeUser('Now') + 'not json\n' + claudeRow('assistant', null, {}, { usage: 1, id: 7 }) + row.slice(0, 40))
  assert.deepEqual((await scan()).names, ['turn.started'])
  own.append(row.slice(40))
  assert.deepEqual((await scan()).names, ['model.replied', 'tool.started'])
  assert.deepEqual((await scan()).names, [])
  writeFileSync(own.file, claudeUser('Rewritten', { cwd: join(project, 'src') }))
  // The rewrite removed the open turn, so it closes before the new one starts.
  assert.deepEqual((await scan()).names, ['turn.finished', 'turn.started'])
})

test('an active turn older than the server is known but not replayed', async t => {
  const { root, claudeHome, project, reply, call, result, claudeChat, claudeUser } = setup(t)
  const chat = claudeChat(claudeUser('Before') + reply('m1', [call('a', 'Bash')], 'tool_use', { output_tokens: 100 }))
  const homes = { codexHome: root, claudeHome }
  const later = createActivity(project, homes, Date.now() + 1)
  assert.deepEqual(later.scan(await sessionFiles(homes)).events, [])
  assert.equal(later.active()[0].total.tokens.output, 100)
  assert.deepEqual(later.active(Date.now() + 16 * 60_000), [])
  await new Promise(resolve => setTimeout(resolve, 5))
  chat.append(result('a'))
  assert.deepEqual(later.scan(await sessionFiles(homes)).events.map(({ event }) => event), ['tool.finished'])
})

test('a Codex turn reports finished tools and prices each changed token total once', async t => {
  const { all, scan, chat, user, event } = setup(t)
  await scan()
  const context = JSON.stringify({ timestamp: new Date().toISOString(), type: 'turn_context', payload: { model: 'gpt-6.2-sol' } }) + '\n'
  const count = (total, last) => event('token_count', { turn_id: undefined, info: { total_token_usage: { total_tokens: total }, last_token_usage: last } })
  const item = (id, type, fields) => event('item_completed', { started_at_ms: 1000, completed_at_ms: 1250, item: { id, type, ...fields } })
  const one = count(1100, { input_tokens: 1000, cached_input_tokens: 800, cache_write_input_tokens: 0, output_tokens: 100, reasoning_output_tokens: 60 })
  const work = chat(user('private-prompt') + context + one + one +
    item('a', 'CommandExecution', { status: 'failed', exit_code: 1, command: ['private-command'] }) +
    item('a', 'CommandExecution', { status: 'failed', exit_code: 1 }) +
    item('b', 'Extension', { kind: 'web.search', query: 'private-query' }) + item('c', 'Reasoning'))
  const { events } = await scan()
  assert.deepEqual(events.map(({ event }) => event), ['turn.started', 'model.replied', 'tool.finished', 'tool.finished'])
  assert.deepEqual(events[1].data.tokens, { input: 200, cacheRead: 800, cacheWrite: 0, output: 100, thinking: 60 })
  assert.equal(events[1].data.costUsd, 0.00148)
  assert.deepEqual(events.slice(2).map(({ data: { kind, ok, durationMs } }) => [kind, ok, durationMs]), [['command', false, 250], ['web', true, 250]])
  work.append(event('task_complete', { last_agent_message: 'private-reply' }))
  const end = await scan()
  assert.deepEqual([end.names, end.events[0].data.total.tools], [['turn.finished'], { finished: 2, failed: 1 }])
  assert.doesNotMatch(JSON.stringify(all), /private/)

  // The story reader refuses mixed accounts, so activity does too.
  chat(user('Different account'), undefined, 'other-account')
  appendFileSync(work.file, event('task_started', { turn_id: 'next' }))
  assert.deepEqual((await scan()).events, [])
})

test('Codex follow-ups emit one text-free cue each and keep the running turn', async t => {
  const { scan, chat, event, user, activity } = setup(t)
  await scan()
  const item = (id,text) => event('item_completed',{item:{type:'UserMessage',id,content:[{type:'Text',text}]}})
  const log = chat(item('one','private start') + user('private start'))
  const [start] = (await scan()).events
  assert.equal(start.event,'turn.started')
  log.append(item('two','private extra') + item('two','private extra') + user('private extra'))
  const follow = await scan()
  assert.deepEqual(follow.names,['user.followup'])
  const {at,...data} = follow.events[0].data
  assert.deepEqual(data,{session:start.data.session,turn:start.data.turn,app:'codex'})
  assert.equal(activity.active().length,1)
  log.append(user('private third') + item('three','private third') + event('task_complete'))
  assert.deepEqual((await scan()).names,['user.followup','turn.finished'])
  log.append(event('task_started',{turn_id:'next'})+user('private opening','next'))
  assert.deepEqual((await scan()).names,['turn.started'])
})
