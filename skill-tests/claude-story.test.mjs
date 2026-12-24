// The skill and the server should tell Ollama the same about a Claude Code chat.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { appendFileSync, readFileSync, readdirSync, statSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome } from './story-home.js'
import { godot, install } from './skill.js'
import { summarizeWithOllama } from '../server/src/ollama-story.js'

for (const long of [false, true]) test('a Claude Code chat makes a story by itself' + (long ? ', also when screenshots push its prompt out' : ''), { timeout: 60000 }, async t => {
  const { home, root, env, project, claudeChat, claudeRow, claudeUser } = storyHome(t), app = join(home, 'app')
  install(app)
  writeFileSync(join(project, 'README.md'), 'A second screen for coding projects.\n')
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
  const replies = ['Wings under review', 'Wings stay steady', 'Tail comes next'].map(headline => ({ meaningful: true, headline, context: 'A second screen for coding projects.',
    workstreams: [{ quote: headline, name: 'Wings', changed: headline + '.', open: 'Complete.' }] }))
  const before = readFileSync(file), requests = [], original = globalThis.fetch
  let previous = null
  try {
    globalThis.fetch = async (_, options) => {
      requests.push(JSON.parse(options.body))
      return { ok: true, json: async () => ({ message: { content: JSON.stringify(replies[requests.length - 1]) } }) }
    }
    for (const start of [0, before.length]) {
      if (start) appendFileSync(file, later[0])
      previous = await summarizeWithOllama(project, { codexHome: root, claudeHome: env.CLAUDE_CONFIG_DIR }, { files: [file], changed: [{ path: file, offset: start }] }, previous, new AbortController().signal)
    }
  } finally { globalThis.fetch = original }
  writeFileSync(file, before)
  later.push(claudeUser('Now the tail.') + say('m3', [text('Looking at the tail.'), call('c', 'Bash')]) + queued)
  const oracle = join(home, 'oracle.json')
  writeFileSync(oracle, JSON.stringify({ file, replies, later: later.map(part => [part]), tool: result('c') }))
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'claude_story_test.gd'), '--', '--project=' + project, '--oracle=' + oracle],
    { env, encoding: 'utf8', timeout: 40000 })
  const sent = [...stdout.matchAll(/^request (.*)$/gm)].map(([, json]) => JSON.parse(json))
  const evidence = request => JSON.parse(request.messages[1].content.split('\n\n')[1])
  assert.equal(status, 0, stdout.replace(/^request.*$/gm, '') + stderr)
  assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
  assert.doesNotMatch(JSON.stringify(sent), /Private/)
  if (long) { // The server measures screenshots a little differently. The words must agree.
    const words = request => evidence(request).sessions.map(session => session.messages.map(message => message.text))
    assert.deepEqual(words(sent[0]), words(requests[0]))
  } else for (const n of [0, 1]) {
    assert.deepEqual(evidence(sent[n]), evidence(requests[n]))
    assert.deepEqual(sent[n], requests[n])
  }
  assert.ok(evidence(sent[0]).sessions[0].messages.some(message => message.kind === 'progress' && message.text === 'I will check every view.'))
  assert.ok(evidence(sent[2]).sessions[0].messages.some(message => message.text === 'Also steady the tail.' && message.appended))
  // Saved without a Codex account, as privately as any other story.
  const folder = join(home, '.peekpal/skills'), [saved] = readdirSync(folder)
  assert.equal(statSync(join(folder, saved)).mode & 0o777, 0o600)
  assert.equal(JSON.parse(readFileSync(join(folder, saved))).headline, replies[2].headline)
})

test('an answer after a thinking row, and work without a new message, belong to the story', { timeout: 60000 }, async t => {
  const { home, env, project, claudeChat, claudeRow, claudeUser } = storyHome(t), app = join(home, 'app')
  install(app)
  const row = (id, part, stop_reason) => claudeRow('assistant', [part], {}, { id, stop_reason })
  const think = id => row(id, { type: 'thinking', thinking: 'Private thought' }, 'end_turn')
  const text = (id, value, stop = 'end_turn') => row(id, { type: 'text', text: value }, stop)
  const bash = (id, tool) => row(id, { type: 'tool_use', id: tool, name: 'Bash', input: { command: 'Private input' } }, 'tool_use') +
    claudeRow('user', [{ type: 'tool_result', tool_use_id: tool, content: 'Private output' }])
  const { file } = claudeChat(claudeUser('Keep the wings steady.') + bash('m1', 'a'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const later = [[think('m2') + text('m2', 'The wings are steady.')], [claudeUser('Now the tail.') + bash('m3', 'b')],
    [think('m4'), text('m4', 'The tail is steady.')], [text('m5', 'Checking the tail once more.', 'tool_use') + bash('m5', 'c')]]
  const replies = ['Wings under review', 'Wings stay steady', 'Tail comes next', 'Tail stays steady', 'Tail gets another look'].map(headline => ({ meaningful: true, headline,
    context: 'A second screen for coding projects.', workstreams: [{ quote: headline, name: 'Wings', changed: headline + '.', open: 'Complete.' }] }))
  const oracle = join(home, 'oracle.json')
  writeFileSync(oracle, JSON.stringify({ file, replies, later, tool: bash('m5', 'd') }))
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'claude_story_test.gd'), '--', '--project=' + project, '--oracle=' + oracle],
    { env, encoding: 'utf8', timeout: 50000 })
  assert.equal(status, 0, stdout.replace(/^request.*$/gm, '') + stderr)
  assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
  const told = [...stdout.matchAll(/^request (.*)$/gm)].map(([, json]) => JSON.parse(JSON.parse(json).messages[1].content.split('\n\n')[1]).sessions[0])
  const fresh = told.map(session => session.messages.filter(message => message.appended).map(message => message.text))
  assert.deepEqual(fresh, [['Keep the wings steady.'], ['The wings are steady.'], ['Now the tail.'], ['The tail is steady.'], ['Checking the tail once more.']])
  assert.deepEqual(told.map(session => session.commands.passed), [1, 1, 1, 1, 2]) // The same turn goes on after its answer.
  assert.doesNotMatch(stdout, /Private/)
})
