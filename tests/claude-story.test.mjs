// What Ollama is told about a Claude Code chat.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { signature, storyHome, fixtureArgs } from './story-home.js'
import { godot } from './app.js'
import { assertPrivate, installForTest } from './godot.js'
import { slashes } from '../app/scripts/runtime.mjs'
import { requests as recorded } from './expected.js'

for (const long of [false, true]) test('a Claude Code chat makes a story by itself' + (long ? ', also when screenshots push its prompt out' : ''), { timeout: 60000 }, async t => {
  const { home, env, project, claudeChat, claudeRow, claudeUser } = storyHome(t), app = join(home, 'app')
  installForTest(app, env)
  // After 30 seconds, story evidence reports an active chat as unknown.
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  writeFileSync(join(project, 'README.md'), 'Private README marker.\n')
  const say = (id, parts, stop_reason = 'tool_use', fields) => parts.map(part => claudeRow('assistant', [part], fields, { id, stop_reason })).join('')
  const text = value => ({ type: 'text', text: value })
  const call = (id, name) => ({ type: 'tool_use', id, name, input: { command: 'Private input' } })
  const result = (id, is_error = false, content = 'Private output') => claudeRow('user', [{ type: 'tool_result', tool_use_id: id, is_error, content }])
  const plan = (id, intro) => ({ type: 'tool_use', id, name: 'mcp__ccd_turn__update_plan', input: { intro, items: [{ content: 'Private step', status: 'in_progress' }] } })
  const shots = long ? Array.from({ length: 10 }, (_, n) => result('shot' + n, false, 'x'.repeat(1024 * 1024))).join('') : ''
  const { file } = claudeChat(claudeUser('Private work elsewhere', { cwd: home }) + say('e', [text('Private words elsewhere')], 'end_turn', { cwd: home }) +
    claudeUser('Keep the wings steady.') + shots + say('m1', [{ type: 'thinking', thinking: 'Private thought' }, text('Checking the wings.'), call('a', 'Bash'), call('b', 'Edit'), plan('p1', 'Private, as this reply has text')]) +
    result('a') + result('b', true) + say('m1b', [plan('p2', 'I will check every view.')]) + claudeRow('assistant', [text('Private helper')], { isSidechain: true }), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const later = [say('m2', [text('The wings stay steady in every view.')], 'end_turn')]
  const queued = JSON.stringify({ type: 'attachment', uuid: 'q', timestamp: new Date().toISOString(), cwd: project, isSidechain: false,
    attachment: { type: 'queued_command', prompt: 'Also steady the tail.', commandMode: 'prompt', origin: { kind: 'human' } } }) + '\n'
  const replies = ['Wings under review', 'Wings stay steady', 'Tail comes next'].map(headline => ({ meaningful: true, headline,
    workstreams: [{ quote: headline, name: 'Wings', changed: headline + '.', open: 'Complete.' }] }))
  const before = readFileSync(file, 'utf8')
  const requests = recorded('claude', [before, before + later[0]])
  later.push(claudeUser('Now the tail.') + say('m3', [text('Looking at the tail.'), call('c', 'Bash')]) + queued)
  const oracle = join(home, 'oracle.json')
  writeFileSync(oracle, JSON.stringify({ file, replies, originals: ['I will check every view.', 'The wings stay steady in every view.', 'Looking at the tail.'], later: later.map(part => [part]), tool: result('c') }))
  const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'claude_story_test.gd'), '--', ...fixtureArgs(env), '--project=' + slashes(project), '--oracle=' + oracle],
    { env, encoding: 'utf8', timeout: 40000 })
  const sent = [...stdout.matchAll(/^request (.*)$/gm)].map(([, json]) => JSON.parse(json))
  const evidence = request => JSON.parse(request.messages[1].content.split('\n\n')[1])
  assert.equal(status, 0, stdout.replace(/^request.*$/gm, '') + stderr)
  assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
  assert.doesNotMatch(JSON.stringify(sent), /Private/)
  if (long) { // Older messages fall outside what is read. The words must agree.
    const words = request => evidence(request).sessions.map(session => session.messages.map(message => message.text))
    assert.deepEqual(words(sent[0]), words(requests[0]))
  } else for (const n of [0, 1]) {
    assert.deepEqual(evidence(sent[n]), evidence(requests[n]))
    assert.deepEqual(sent[n], requests[n])
  }
  assert.ok(evidence(sent[0]).sessions[0].messages.some(message => message.kind === 'progress' && message.text === 'I will check every view.'))
  assert.ok(evidence(sent[2]).sessions[0].messages.every(message => message.text !== 'Also steady the tail.')) // Follow-up came after this progress message.
  // Saved without a Codex account, as privately as any other story.
  const folder = join(home, '.peekpal/skills'), [saved] = readdirSync(folder).filter(name => !/^(model|view|agent)-/.test(name)) // The last agent is saved beside it.
  assertPrivate(env, join(folder, saved))
  const story = JSON.parse(readFileSync(join(folder, saved)))
  assert.equal(story.headline, replies[2].headline)
  assert.deepEqual(Object.keys(story).sort(), ['headline', 'version', 'workstreams'])
})

for (const slash of [false, true]) test(slash
  ? 'a Claude Code session starting with a slash command produces progress and answer headlines'
  : 'an answer after a thinking row, and work without a new message, belong to the story', { timeout: 60000 }, async t => {
  const { home, env, project, claudeChat, claudeRow, claudeUser } = storyHome(t), app = join(home, 'app')
  installForTest(app, env)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const row = (id, part, stop_reason) => claudeRow('assistant', [part], {}, { id, stop_reason })
  const think = id => row(id, { type: 'thinking', thinking: 'Private thought' }, 'end_turn')
  const text = (id, value, stop = 'end_turn') => row(id, { type: 'text', text: value }, stop)
  const bash = (id, tool) => row(id, { type: 'tool_use', id: tool, name: 'Bash', input: { command: 'Private input' } }, 'tool_use') +
    claudeRow('user', [{ type: 'tool_result', tool_use_id: tool, content: 'Private output' }])
  const start = slash
    ? claudeRow('user', '<command-message>review</command-message><command-name>/review</command-name><command-args>Private args</command-args>', { origin: { kind: 'human' } }) +
      claudeUser('Private skill instructions', { isMeta: true })
    : claudeUser('Keep the wings steady.')
  const { file } = claudeChat(start + text('m1', 'Checking the wings.', 'tool_use') + bash('m1', 'a'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const later = [[think('m2') + text('m2', 'The wings are steady.')], [claudeUser('Now the tail.') + bash('m3', 'b'), think('m4'), text('m4', 'The tail is steady.')], [row('m5', { type: 'thinking', thinking: 'Private reasoning', signature: signature('thinking') }, 'tool_use') + row('m5', { type: 'thinking', thinking: 'Checking the tail once more.', signature: signature('narration') }, 'tool_use') + bash('m5', 'c')]]
  const replies = ['Wings under review', 'Wings stay steady', 'Tail stays steady', 'Tail gets another look'].map(headline => ({ meaningful: true, headline,
    workstreams: [{ quote: headline, name: 'Wings', changed: headline + '.', open: 'Complete.' }] }))
  const oracle = join(home, 'oracle.json')
  writeFileSync(oracle, JSON.stringify({ file, replies, originals: ['Checking the wings.', 'The wings are steady.', 'The tail is steady.', 'Checking the tail once more.'], later, tool: bash('m5', 'd') }))
  const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'claude_story_test.gd'), '--', ...fixtureArgs(env), '--project=' + slashes(project), '--oracle=' + oracle],
    { env, encoding: 'utf8', timeout: 50000 })
  assert.equal(status, 0, stdout.replace(/^request.*$/gm, '') + stderr)
  assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
  const told = [...stdout.matchAll(/^request (.*)$/gm)].map(([, json]) => JSON.parse(JSON.parse(json).messages[1].content.split('\n\n')[1]).sessions[0])
  const fresh = told.map(session => session.messages.filter(message => message.appended).map(message => message.text))
  assert.deepEqual(fresh, [slash ? ['Checking the wings.'] : ['Keep the wings steady.', 'Checking the wings.'], ['The wings are steady.'], ['The tail is steady.'], ['Checking the tail once more.']])
  assert.ok(told[2].messages.some(m => m.kind === 'user' && m.text === 'Now the tail.' && !m.appended))
  assert.deepEqual(told.map(session => session.commands.passed), [1, 1, 1, 2]) // The same turn goes on after its answer.
  assert.doesNotMatch(stdout, /Private/)
})
