import test from 'node:test'
import assert from 'node:assert/strict'
import { statSync } from 'node:fs'
import { readStoryChats } from '../src/read-story-chats.js'
import { storyHome } from '../fixtures/story-home.js'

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
