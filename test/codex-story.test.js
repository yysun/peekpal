import test from 'node:test'
import assert from 'node:assert/strict'
import { statSync } from 'node:fs'
import { summarizeWithCodex } from '../src/codex-story.js'
import { readStoryChats } from '../src/read-story-chats.js'
import { storyHome } from '../fixtures/story-home.js'

test('Codex story requires the scoped update, allows older context and drains large output', async t => {
  const { root, project, env, chat, user, agent, event } = storyHome(t)
  const overrides = { ...env, PEEKPAL_TEST_NARRATION: 'large-output' }
  const previous = Object.fromEntries(Object.keys(overrides).map(key => [key, process.env[key]]))
  t.after(() => {
    for (const [key, value] of Object.entries(previous)) {
      if (value === undefined) delete process.env[key]
      else process.env[key] = value
    }
  })
  Object.assign(process.env, overrides)
  const signal = new AbortController().signal
  const first = chat(user('Synthetic result') + agent('Done', 'final_answer') + event('task_complete')).file
  assert.equal(await summarizeWithCodex(project, root, { files: [first], changed: [{ path: first, offset: 0 }] }, null, signal),
    '# PeekPal · Story delivered')
  const long = chat(user('Synthetic context-limit fixture')).file
  await assert.rejects(summarizeWithCodex(project, root, { files: [long], changed: [{ path: long, offset: 0 }] }, null, signal), error => {
    assert.match(error.message, /exceeded its context limit \(exit 7\)/)
    assert.doesNotMatch(error.message, /Private synthetic evidence|context-limit fixture/)
    return true
  })
  process.env.PEEKPAL_TEST_NARRATION = 'no-update'
  await assert.rejects(summarizeWithCodex(project, root, { files: [first], changed: [{ path: first, offset: 0 }] }, null, signal),
    /did not read the scoped project update/)

  process.env.PEEKPAL_TEST_NARRATION = 'older-context'
  const earlier = chat(user('Preserve the original decision') + event('task_complete'))
  for (let i = 0; i < 15; i++) {
    const turn_id = `prior-${i}`
    earlier.append(event('task_started', { turn_id }) + user('Intermediate question', turn_id) +
      agent('Intermediate answer', 'final_answer', turn_id) + event('task_complete', { turn_id }))
  }
  const offset = statSync(earlier.file).size
  earlier.append(event('task_started', { turn_id: 'current' }) + user('What did we decide?', 'current') +
    agent('Decision confirmed', 'final_answer', 'current') + event('task_complete', { turn_id: 'current' }))
  assert.equal(await summarizeWithCodex(project, root, { files: [earlier.file], changed: [{ path: earlier.file, offset }] },
    '# PeekPal · Previous story', signal), '# PeekPal · Earlier decision recovered')
})

test('chat evidence uses only local Desktop logs for the exact project and one creator', t => {
  const { root, project, chat, user, agent, event } = storyHome(t)
  const matching = chat(user('In scope') + agent('Project answer', 'final_answer') + event('task_complete'))
  const other = chat(user('Outside project'), project + '-outside').file
  const before = readStoryChats(project, root, [other, matching.file], [{ path: other, offset: 0 }])
  assert.equal(before.sessions.length, 1)
  assert.deepEqual(before.changedSessions, [])
  assert.match(JSON.stringify(before), /Project answer/)
  assert.doesNotMatch(JSON.stringify(before), /Outside project/)
  const baseline = statSync(matching.file).size
  matching.append(event('task_started', { turn_id: 'next' }) +
    user('Follow-up', 'next') + agent('Routine update', 'commentary', 'next'))
  const after = readStoryChats(project, root, [matching.file], [{ path: matching.file, offset: baseline }])
  assert.deepEqual(after.appendedEvidence, [{ session: 1, records: 3, completedTurns: 0, interruptedTurns: 0, finalAnswers: 0 }])
  assert.match(JSON.stringify(after), /Project answer/)
  const differentOwner = chat(user('Different account'), project, 'other-account').file
  assert.throws(() => readStoryChats(project, root, [matching.file, differentOwner], []), /Mixed Codex archive creators/)
})
