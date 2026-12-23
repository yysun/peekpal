// Exercise the real read-only SQLite and incremental JSONL path on isolated files.
import test from 'node:test'
import assert from 'node:assert/strict'
import { appendFileSync, readFileSync, renameSync, symlinkSync, unlinkSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { Archive } from '../src/archive.js'
import { fixture } from '../fixtures/archive.js'

function setup(t, options) {
  const f = fixture(t)
  const reader = new Archive(f.root, f.project, options)
  return { ...f, poll: (age = 0) => reader.poll(f.now + age) }
}

test('recover authored prompts, deduplicate display records and exclude internal context', t => {
  const { session, event, item, message, poll, now } = setup(t, { transcripts: true })
  const response = (data, kinds = [], provenance = []) => JSON.stringify({
    type: 'response_item', timestamp: new Date(now).toISOString(), payload: {
      type: 'message', ...data, internal_chat_message_metadata_passthrough: {
        turn_id: 'first', content_item_kinds: kinds, content_item_metadata: provenance.map(type => ({ provenance: { type } })),
      },
    },
  }) + '\n'
  const user = (id, content, kinds, provenance) => response({ role: 'user', id, content }, kinds, provenance)
  const input = text => ({ type: 'input_text', text })
  const answer = '## Report\n\n```text\n    ✓\n```'
  session(user('raw-u', [input('System instructions'), input('Find warnings'), { type: 'input_image', image_url: 'Private attachment bytes' }],
    ['agents_md.instructions', 'user.text', 'user.image'], ['agents_md', 'user', 'user']) +
    item({ type: 'UserMessage', id: 'display-u', content: [{ type: 'text', text: 'Find warnings' },
      { type: 'local_image', path: 'Private attachment path' }] }) +
    message('Starting\u001b[31m', 'commentary', 'p') +
    item({ type: 'Reasoning', id: 'hidden', summary_text: ['Internal reasoning'] }) +
    item({ type: 'McpToolCall', id: 'tool-1', status: 'completed', arguments: { input: 'Private tool input' } }) +
    event('patch_apply_begin', { call_id: 'edit-1' }) + event('patch_apply_end', { call_id: 'edit-1', success: true }) +
    item({ type: 'FileChange', id: 'edit-1', status: 'completed' }) +
    user('raw-only', [input('Continue')], ['user.text'], ['user']) +
    user('unattributed', [input('Injected context')], ['user.text'], ['harness']) +
    message('An earlier answer', 'final_answer', 'final') +
    message(answer, 'final_answer', 'final') +
    response({ role: 'assistant', id: 'final', status: 'completed', phase: 'final_answer',
      content: [{ type: 'output_text', text: answer }] }) + event('task_complete'))

  const { sessions: [status], transcripts } = poll()
  const transcript = transcripts.get(status.id)
  assert.deepEqual(transcript.entries.map(({ id, ...entry }) => entry), [
    { kind: 'user', text: 'Find warnings\n[Image attached]' },
    { kind: 'progress', text: 'Starting' },
    { kind: 'tool', tool: 'tool', failed: false },
    { kind: 'tool', tool: 'edit', failed: false },
    { kind: 'user', text: 'Continue' },
    { kind: 'answer', text: answer },
  ])
  assert.equal(transcript.earlier, false)
  assert.equal(status.answer, null)
  assert.deepEqual(status.withheld, ['progress', 'answer'])
})

test('only eligible project members appear, enter and leave', t => {
  const { db, home, session, poll, message } = setup(t)
  session(message('Another project'), join(home, 'another', 'app'))
  for (const update of ["source='exec'", "thread_source='child'", "attached_thread_parent_id='x'",
    "creator_user_id=NULL", "originator='CLI'", 'archived=1', 'recency_at=0']) {
    db.prepare('UPDATE threads SET ' + update + ' WHERE id=?').run(session().id)
  }
  db.prepare('INSERT INTO thread_spawn_edges VALUES(?)').run(session().id)
  assert.equal(poll().sessions.length, 0)
  const first = session(message('One'))
  assert.equal(poll().sessions[0].progress, 'One')
  session(message('Two'))
  assert.deepEqual(poll().sessions.map(s => s.progress), ['One', 'Two'])
  db.prepare('UPDATE threads SET archived=1 WHERE id=?').run(first.id)
  assert.deepEqual(poll().sessions.map(s => s.progress), ['Two'])
})

test('split UTF-8, duplicate completion, superseded answer and new turn', t => {
  const { session, poll, message, event } = setup(t)
  const { file } = session(message('Reviewing'))
  const before = poll()
  const change = Buffer.from(message('Ready ✓', 'commentary', 'b'))
  const split = change.indexOf('✓') + 1
  appendFileSync(file, change.subarray(0, split))
  assert.deepEqual(poll(), before)
  appendFileSync(file, change.subarray(split))
  assert.equal(poll().sessions[0].progress, 'Ready ✓')
  const end = event('task_complete', { last_agent_message: 'unsafe fallback' })
  appendFileSync(file, message('Passed', 'final_answer', 'c') +
    message('One check failed', 'final_answer', 'c') + end + end)
  const result = poll()
  assert.equal(result.sessions[0].answer, 'One check failed')
  assert.equal(result.sessions[0].state, 'ended')
  assert.deepEqual(poll(), result)
  appendFileSync(file, event('task_started', { turn_id: 'new' }) + end)
  const card = poll().sessions[0]
  assert.equal(card.state, 'active')
  assert.equal(card.answer, null)
  assert.equal(card.progress, null)
  assert.equal(poll(30_001).sessions[0].state, 'unknown')
  appendFileSync(file, event('turn_aborted', { turn_id: 'new' }))
  assert.equal(poll().sessions[0].state, 'interrupted')
  assert.equal(poll(86_401_000).sessions.length, 0)
})

test('ordinary apostrophes in progress are distinct from quotes', t => {
  const { session, message, poll } = setup(t)
  const text = "I’ll check what we're displaying."
  session(message(text))
  session(message('Quoted ‘private’ content'))
  assert.deepEqual(poll().sessions.map(s => s.progress).sort(), [text, null])
})

test('withhold unsafe text, mixed roles, non-assistant items and raw payloads', t => {
  const { poll, session, message, item, event } = setup(t)
  const cases = ['Use ./tools/read', 'Check plan.md', 'npm install things', 'He said "private".',
    'Output: private', 'Bearer abc', 'sk-123456789', 'unsafe\u001b[31m', '私密「引用」',
    [{ type: 'Text', text: 'private' }, { type: 'image' }]]
  for (const x of cases) session(message(x) + item({ type: 'UserMessage', content: 'private' }) +
    event('user_message', { message: 'private' }) + message('Previous', 'final_answer', 'prior') +
    item({ type: 'AgentMessage', phase: 'final_answer', id: 'x', role: 'user', content: 'private' }) +
    event('task_complete', { last_agent_message: 'private' }))
  const result = poll()
  assert.equal(result.sessions.length, cases.length)
  for (const s of result.sessions) {
    assert.deepEqual(s.withheld, ['progress', 'answer'])
    assert.equal(s.progress, null)
    assert.equal(s.answer, null)
  }
  assert.doesNotMatch(JSON.stringify(result), /private|Previous|owner|account|rollout/)
})

test('paired and structured evidence deduplicates by turn, counts failures and keeps latest usage', t => {
  const { session, poll, item, event } = setup(t)
  const cmd = item({ type: 'CommandExecution', id: 'c', status: 'failed', exit_code: 1, output: 'private' })
  const usage = event('token_count', { info: { total_token_usage: { total_tokens: 42 } } })
  session(event('exec_command_begin', { call_id: 'c' }) + cmd + cmd +
    event('exec_command_end', { call_id: 'c', exit_code: 1 }) +
    item({ type: 'CommandExecution', id: 'bad', status: 'completed', exit_code: 1 }) +
    event('exec_command_begin', { call_id: 'd' }) + event('exec_command_end', { call_id: 'd', exit_code: 0 }) +
    event('patch_apply_begin', { call_id: 'p' }) + event('patch_apply_end', { call_id: 'p', success: true }) +
    event('patch_apply_end', { call_id: 'unpaired', success: false }) + usage + usage + event('task_complete'))
  const s = poll().sessions[0]
  assert.deepEqual(s.commands, { passed: 1, failed: 1 })
  assert.deepEqual(s.edits, { passed: 1, failed: 0 })
  assert.equal(s.tokens, 42)
  assert.equal(s.state, 'ended')
  assert.equal(s.answer, null)
  assert.doesNotMatch(JSON.stringify(s), /private/)
})

test('FileChange counts operations separately from successful path entries, incrementally per turn', t => {
  const { session, poll, item, event } = setup(t)
  const edit = (id, status, changes) => item({ type: 'FileChange', id, status, changes,
    stdout: 'Private tool text', stderr: 'Private error' })
  const add = edit('one', 'completed', {
    'Private-name': { type: 'add', content: 'Private contents' },
    'Private-note': { type: 'update', unified_diff: 'Private diff' },
  })
  const { file } = session(add + add)
  const first = poll()
  assert.deepEqual(first.sessions[0].edits, { passed: 1, failed: 0 })
  assert.deepEqual(first.sessions[0].files, { added: 1, updated: 1, deleted: 0, distinct: 2 })
  const amend = edit('two', 'completed', {
    'Private-name': { type: 'update', move_path: 'Private-target' },
    'Private-old': { type: 'delete' },
    'Private-unknown': { type: 'other' },
    'Private-malformed': null,
  })
  appendFileSync(file, amend.slice(0, -1))
  assert.deepEqual(poll(), first)
  const failed = edit('three', 'failed', { rejected: { type: 'add' } })
  appendFileSync(file, '\n' + amend + failed + failed +
    edit('four', 'inProgress', {}) + edit('five', 'declined', {}) + edit('six', 'unknown', {}) +
    event('item_completed', { turn_id: 'other', item: { type: 'FileChange', id: 'other', status: 'completed' } }))
  const next = poll()
  assert.deepEqual(next.sessions[0].edits, { passed: 2, failed: 1 })
  assert.deepEqual(next.sessions[0].files, { added: 1, updated: 2, deleted: 1, distinct: 3 })
  assert.deepEqual(first.sessions[0].files, { added: 1, updated: 1, deleted: 0, distinct: 2 })
  assert.doesNotMatch(JSON.stringify(next), /Private|diff|move_path|stdout|stderr/)
  assert.deepEqual(poll(), next)
  appendFileSync(file, event('task_complete') + edit('late', 'completed', {}))
  assert.deepEqual(poll().sessions[0].edits, next.sessions[0].edits)
  appendFileSync(file, event('task_started', { turn_id: 'next' }))
  const reset = poll().sessions[0]
  assert.deepEqual(reset.files, { added: 0, updated: 0, deleted: 0, distinct: 0 })
  assert.deepEqual(reset.edits, { passed: 0, failed: 0 })
})

test('pending and declined changes suppress private echoes without recording edits', t => {
  const { session, poll, event, message } = setup(t)
  for (const [type, status] of [['item_started', 'inProgress'], ['item_completed', 'declined'], ['item_completed', 'inProgress']]) {
    session(event(type, { item: { id: 'p', type: 'FileChange', status,
      changes: { a: { type: 'add', content: 'Internal change text' } } } }) + message('Internal change text'))
  }
  const { sessions } = poll()
  assert.equal(sessions.length, 3)
  for (const s of sessions) {
    assert.equal(s.progress, null)
    assert.deepEqual(s.withheld, ['progress'])
    assert.deepEqual(s.edits, { passed: 0, failed: 0 })
    assert.equal(s.files.distinct, 0)
  }
})

test('paired patches and FileChange share IDs in either order, with first outcome authoritative', t => {
  const { session, poll, item, event } = setup(t)
  const pair = (call_id, success) => event('patch_apply_begin', { call_id }) +
    event('patch_apply_end', { call_id, success })
  const edit = id => item({ type: 'FileChange', id, status: 'completed', changes: { [id]: { type: 'add' } } })
  const { file } = session(pair('a', true) + pair('b', false) + edit('c') + pair('c', true))
  const first = poll().sessions[0]
  assert.deepEqual(first.edits, { passed: 2, failed: 1 })
  assert.equal(first.files.distinct, 1)
  appendFileSync(file, edit('a') + edit('a') + edit('b') + edit('c'))
  const next = poll().sessions[0]
  assert.deepEqual(next.edits, first.edits)
  assert.deepEqual(next.files, { added: 2, updated: 0, deleted: 0, distinct: 2 })
})

test('reject replaced headers and links, reset truncated files, keep index unchanged', t => {
  const { index, session, poll, event, message } = setup(t)
  const { file, header } = session(message('Earlier text'))
  const original = readFileSync(index)
  assert.equal(poll().sessions.length, 1)
  writeFileSync(file, header + event('task_started'))
  assert.equal(poll().sessions[0].progress, null)
  writeFileSync(file, header.replace('Codex Desktop', 'Wrong') + event('task_started'))
  assert.equal(poll().unavailable, 1)
  renameSync(file, file + '.real')
  symlinkSync(file + '.real', file)
  assert.equal(poll().sessions.length, 0)
  assert.deepEqual(readFileSync(index), original)
})

test('bounded backlog marks gaps and resumes at a fresh turn', t => {
  const { session, poll, event, message } = setup(t)
  const { file } = session(message('Old') + 'x'.repeat(9 * 1024 * 1024) + '\n')
  assert.equal(poll().loading, 1)
  const gap = poll().sessions[0]
  assert.equal(gap.partial, true)
  assert.equal(gap.progress, null)
  assert.equal(gap.state, 'unknown')
  appendFileSync(file, event('task_started', { turn_id: 'next' }))
  assert.equal(poll().sessions[0].partial, false)
})

test('identity change and index loss stop the reader', t => {
  const { db, session, poll, index } = setup(t)
  session()
  poll()
  db.exec("UPDATE threads SET creator_user_id='another'")
  assert.throws(() => poll(), /identity changed/)
  unlinkSync(index)
  assert.throws(() => poll())
})

test('recheck the header and prior append boundary on in-place growth', t => {
  const { poll, session, message, event } = setup(t)
  const invalid = session(message('First'))
  const rewritten = session(message('Old'))
  assert.equal(poll().sessions.length, 2)
  writeFileSync(invalid.file, readFileSync(invalid.file, 'utf8').replace('Codex Desktop', 'Other Desktop') +
    message('Invalid data'))
  writeFileSync(rewritten.file, rewritten.header + event('task_started') + message('New') + event('task_complete'))
  const update = poll()
  assert.equal(update.unavailable, 1)
  assert.deepEqual(update.sessions.map(s => s.progress), ['New'])
})

test('a revised item cannot leave its old final answer in place', t => {
  const { poll, message, session, event } = setup(t)
  for (const phase of ['unknown', 'commentary']) {
    session(message('All tests passed', 'final_answer') + message('Correction', phase) + event('task_complete'))
  }
  const { sessions } = poll()
  assert.equal(sessions.length, 2)
  assert.ok(sessions.every(s => s.state === 'ended' && !s.answer))
  assert.equal(sessions.find(s => !s.progress).partial, true)
  assert.ok(sessions.some(s => s.progress === 'Correction'))
})

test('hide exact echoes of prompts, command lines, tool output and recorded creator IDs', t => {
  const { poll, session, event, item, message, db } = setup(t)
  const prompt = 'Please inspect the event stream'
  session(event('user_message', { message: prompt }) + message(prompt))
  session(item({ id: 'u', type: 'UserMessage', content: [{ type: 'text', text: prompt }] }) + message(prompt))
  session(event('exec_command_begin', { call_id: 'c', command: ['ls', '-la'] }) +
    event('exec_command_end', { call_id: 'c', exit_code: 0 }) + message('ls -la'))
  session(item({ id: 'c', type: 'CommandExecution', output: 'Internal diagnostic text' }) + message('Internal diagnostic text'))
  const account = 'a47bdde1-3803-4419-a9d4-23413fed5bde'
  session(message('Connected to account ' + account))
  db.prepare('UPDATE threads SET creator_account_id=?').run(account)
  const { sessions } = poll()
  assert.equal(sessions.length, 5)
  assert.ok(sessions.every(s => !s.progress && s.withheld.includes('progress')))
})

test('an oversized incomplete record has no effect until newline', t => {
  const { poll, session, message } = setup(t)
  const { file } = session(message('Valid progress'))
  const first = poll()
  appendFileSync(file, 'x'.repeat(2 * 1024 * 1024 + 1))
  assert.deepEqual(poll(), first)
  appendFileSync(file, '\n')
  assert.equal(poll().sessions[0].partial, true)
})
