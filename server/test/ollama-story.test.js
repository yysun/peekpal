import test from 'node:test'
import assert from 'node:assert/strict'
import { statSync } from 'node:fs'
import { setTimeout as wait } from 'node:timers/promises'
import { fakeOllama } from '../fixtures/fake-ollama.js'
import { storyHome } from '../fixtures/story-home.js'
import { readClaudeSnapshot } from '../src/claude-chats.js'
import { sessionFiles } from '../src/session-files.js'
import { createStoryUpdates } from '../src/story-updates.js'

let respond
const fake = await fakeOllama({ after: test.after }, (...args) => respond(...args))
process.env.PEEKPAL_OLLAMA_PORT = String(fake.port)
const { mergeStory, model, parseStory, summarizeWithOllama } = await import('../src/ollama-story.js')
const signal = new AbortController().signal

test('Claude chats keep typed prompts and replies for the project, and drop everything injected', t => {
  const { project, claudeHome, claudeChat, claudeRow, claudeUser, claudeSays } = storyHome(t)
  const tool = (id, name, is_error) =>
    claudeRow('assistant', [{ type: 'tool_use', id, name, input: { command: 'Private command' } }], {}, { stop_reason: 'tool_use' }) +
    claudeRow('user', [{ type: 'tool_result', tool_use_id: id, is_error, content: 'Private tool output' }])
  const { file } = claudeChat(
    claudeUser('Outside request', { cwd: project + '-outside' }) + claudeSays('Outside reply') +
    claudeUser('<system-reminder>Private reminder</system-reminder>Fix the login', { cwd: project + '/src' }) +
    claudeRow('assistant', [{ type: 'thinking', thinking: 'Private thinking' }], {}, { stop_reason: 'tool_use' }) +
    claudeSays('Looking into it', 'tool_use') + tool('a', 'Bash', true) + tool('b', 'Edit', false) +
    claudeRow('user', '<task-notification>Private notice</task-notification>', { origin: { kind: 'task-notification' } }) +
    claudeRow('user', 'Private peer', { origin: { kind: 'peer' }, isMeta: true }) +
    claudeRow('user', 'Private summary', { isCompactSummary: true }) +
    claudeSays('Private subagent', 'end_turn', { isSidechain: true }) +
    // The folder drifts with cd, but this turn started inside the project.
    claudeSays('Login works again', 'end_turn', { cwd: '/tmp' }))
  const { sessions: [session], changedSessions } = readClaudeSnapshot(project, claudeHome, [file], [{ path: file, offset: 0 }])
  assert.deepEqual(session.entries.map(({ kind, text }) => [kind, text]),
    [['user', 'Fix the login'], ['progress', 'Looking into it'], ['answer', 'Login works again']])
  assert.deepEqual([session.state, session.commands, session.edits], ['ended', { passed: 0, failed: 1 }, { passed: 1, failed: 0 }])
  assert.deepEqual(changedSessions, [1])
  assert.doesNotMatch(JSON.stringify(session), /Private|Outside/)
})

test('a turn stays in the story after screenshots push its opening prompt far back', t => {
  const { project, claudeHome, claudeChat, claudeRow, claudeUser, claudeSays } = storyHome(t)
  const screenshots = claudeRow('user', [{ type: 'tool_result', tool_use_id: 'a', content: 'x'.repeat(1024 * 1024) }]).repeat(13)
  const read = cwd => {
    const { file, append } = claudeChat(claudeUser('Earlier request') + claudeSays('Earlier reply') +
      claudeUser('Paint the ship', { cwd }) + screenshots)
    const { size } = statSync(file)
    // The folder has drifted into the project, which must not let another project's turn in.
    append(claudeSays('The ship flies', 'tool_use'))
    return readClaudeSnapshot(project, claudeHome, [file], [{ path: file, offset: size }])
  }
  const { sessions: [session], changedSessions } = read(project)
  assert.deepEqual(session.entries.map(({ kind, text }) => [kind, text]), [['user', 'Paint the ship'], ['progress', 'The ship flies']])
  assert.equal(session.appendedMessages.length, 1)
  assert.deepEqual(changedSessions, [1])
  assert.deepEqual(read('/tmp').sessions, [])
})

test('session discovery finds main Claude chats beside Codex ones and works without either', async t => {
  const { root, claudeHome, chat, user, claudeChat, claudeUser } = storyHome(t)
  const codex = chat(user('Codex')).file
  const claude = claudeChat(claudeUser('Claude')).file
  claudeChat(claudeUser('Subagent'), '-project/parent/subagents')
  const homes = { codexHome: root, claudeHome }
  assert.deepEqual([...(await sessionFiles(homes)).keys()].sort(), [codex, claude].sort())
  assert.equal((await sessionFiles({ codexHome: root + '-none', claudeHome: claudeHome + '-none' })).size, 0)
})

test('only new words in this project reach the model; both apps feed one story', async t => {
  const { root, project, claudeHome, chat, user, agent, event, claudeChat, claudeRow, claudeUser, claudeSays } = storyHome(t)
  const homes = { codexHome: root, claudeHome }
  const codex = chat(user('Codex request') + agent('Codex result', 'final_answer') + event('task_complete')).file
  const claude = claudeChat(claudeUser('Claude request') + claudeSays('Claude result'))
  const elsewhere = claudeChat(claudeUser('Elsewhere', { cwd: '/tmp' }) + claudeSays('Elsewhere', 'end_turn', { cwd: '/tmp' })).file
  const files = [codex, claude.file, elsewhere]
  const before = fake.calls.length
  respond = () => { throw new Error('The model must not run') }
  assert.equal(await summarizeWithOllama(project, homes, { files, changed: [{ path: elsewhere, offset: 0 }] }, null, signal), undefined)
  const offset = statSync(claude.file).size
  claude.append(claudeRow('user', [{ type: 'tool_result', tool_use_id: 'x', content: 'Tool only' }]))
  assert.equal(await summarizeWithOllama(project, homes, { files, changed: [{ path: claude.file, offset }] }, null, signal), undefined)
  assert.equal(fake.calls.length, before)

  respond = () => ({ story: { meaningful: true, headline: 'Both work', context: 'It helps',
    workstreams: [{ name: 'Login', changed: 'Login works', open: 'Complete.' }] } })
  const changed = [{ path: codex, offset: 0 }, { path: claude.file, offset: 0 }]
  assert.equal(await summarizeWithOllama(project, homes, { files, changed }, null, signal),
    '# project · Both work\nIt helps.\n\n### Login\n**Changed** — Login works.\n**Still open** — Complete.')
  const call = fake.calls.at(-1)
  assert.equal(call.model, model)
  assert.match(call.messages[1].content, /Codex result/)
  assert.match(call.messages[1].content, /Claude result/)
  assert.doesNotMatch(call.messages[1].content, /Elsewhere/)

  respond = () => ({ story: { meaningful: false, headline: 'x', workstreams: [] } })
  assert.equal(await summarizeWithOllama(project, homes, { files, changed }, null, signal), null)
  respond = () => ({ raw: '{"meaningful": tr' })
  await assert.rejects(summarizeWithOllama(project, homes, { files, changed }, null, signal), /incomplete story/)
  respond = () => ({ status: 404 })
  await assert.rejects(summarizeWithOllama(project, homes, { files, changed }, null, signal), /ollama pull/)
})

test('an update rewrites only its own workstream, keeps order and drops the stalest past four', () => {
  const reply = (...names) => ({ meaningful: true, headline: 'Now ' + names.at(-1) + '.', context: 'Ignored later',
    workstreams: names.map(name => ({ name, changed: '# **' + name + '**\nchanged', open: '' })) })
  let story = mergeStory('/x/demo', null, reply('One', 'Two'))
  story = mergeStory('/x/demo', story, reply('Three', 'Four'))
  const untouched = parseStory(story).streams[1]
  story = mergeStory('/x/demo', story, { ...reply('one'), context: 'Different', workstreams: [{ name: 'one', changed: 'New', open: 'Check it' }] })
  assert.deepEqual(parseStory(story).streams.map(entry => entry.name), ['One', 'Two', 'Three', 'Four'])
  assert.deepEqual(parseStory(story).streams[1], untouched)
  assert.equal(parseStory(story).context, 'Ignored later.')
  assert.equal(parseStory(story).streams[0].open, 'Check it.')
  story = mergeStory('/x/demo', story, reply('One', 'Five'))
  assert.deepEqual(parseStory(story).streams.map(entry => entry.name), ['One', 'Three', 'Four', 'Five'])
  assert.equal(parseStory(story).streams[0].changed, 'One changed.')
  assert.match(mergeStory('/x/demo', story, reply('One'), 'Shall I push it?'), /^# demo · Shall I push it\?$/m)
  for (const bad of [undefined, { meaningful: true, workstreams: [] }])
    assert.equal(parseStory(mergeStory('/x/demo', story, bad, 'Is it done?')).headline, 'Is it done?')
  const asked = mergeStory('/x/demo', story, { meaningful: false }, 'Shall I push it?')
  assert.deepEqual(parseStory(asked), { ...parseStory(story), headline: 'Shall I push it?' })
  assert.equal(mergeStory('/x/demo', asked, { meaningful: false }, 'Shall I push it?'), null)
  assert.throws(() => mergeStory('/x/demo', story, { meaningful: true, headline: '', workstreams: [] }), /incomplete/)
})

test('activity that never reached the model does not delay the next story', async t => {
  const starts = []
  const updates = createStoryUpdates({ intervalMs: 5000, quietMs: 20, publish: story => starts.push(story),
    summarize: async ({ sourceRevision }) => sourceRevision === 1 ? undefined : '# demo · Prompt' })
  t.after(() => updates.stop())
  updates.observe({ sourceRevision: 1, files: ['a'], changed: [{ path: 'a', offset: 0 }] })
  await wait(5)
  updates.observe({ sourceRevision: 2, files: ['b'], changed: [{ path: 'b', offset: 0 }] })
  await wait(200)
  assert.deepEqual(starts, [{ sourceRevision: 2, markdown: '# demo · Prompt' }])
})
