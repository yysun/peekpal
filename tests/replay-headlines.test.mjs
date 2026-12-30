import test from 'node:test'
import assert from 'node:assert/strict'
import { createServer } from 'node:http'
import { once } from 'node:events'
import { execFile, execFileSync } from 'node:child_process'
import { promisify } from 'node:util'
import { readdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot } from './app.js'
import { installForTest } from './godot.js'
import { slashes } from '../app/scripts/runtime.mjs'

test('replay generates only the displayed progress, separate from the live story', async t => {
  const { home, project, env, chat, user, agent, event, claudeChat, claudeUser, claudeSays } = storyHome(t)
  const app = join(home, 'app'), held = join(home, 'held')
  installForTest(app, env)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe', timeout: 60000, killSignal: 'SIGKILL' })
  const stamp = new Date(Date.now() - 60000).toISOString()
  const tool = event('item_completed', { item: { type: 'CommandExecution', id: 'tool', exit_code: 0, aggregated_output: 'Private output' } })
  chat((user('Private prompt') + tool + agent('Private password example') + agent('Checked both\nviews.') +
    agent('Checking the build.') + event('task_complete')).replace(/"timestamp":"[^"]+"/g, '"timestamp":"' + stamp + '"'), project, 'codex-owner')
  claudeChat(claudeUser('Private Claude request') + claudeSays('Fixed the wings for codex-owner.', 'tool_use') +
    claudeSays('Testing the tail.'), project.replace(/[^a-zA-Z0-9]/g, '-'))

  const requests = []
  let release
  const server = createServer(async (req, res) => {
    let body = ''
    for await (const chunk of req) body += chunk
    requests.push({ path: req.url, key: req.headers.authorization, body })
    res.setHeader('Content-Type', 'application/json')
    if (req.url === '/v1/models') {
      release?.() // The test asks for the model list after switching back to Live.
      release = null
      return res.end(JSON.stringify({ data: [{ id: 'replay-model' }] }))
    }
    const headline = body.includes('Checked both views.') ? '两个视图已检查'
      : body.includes('Checking the build.') ? 'password=unsafe'
      : body.includes('Fixed the wings') ? '机翼已修复' : '迟到的标题'
    const content = JSON.stringify({ headline })
    const reply = () => res.end(JSON.stringify({ choices: [{ message: { role: 'assistant', content } }] }))
    if (!body.includes('Testing the tail.')) return reply()
    release = () => { if (!res.destroyed) reply() }
    writeFileSync(held, '')
  })
  server.listen(0, '127.0.0.1')
  await once(server, 'listening')
  t.after(() => { server.close(); server.closeAllConnections() })
  const { stdout, stderr } = await promisify(execFile)(godot, ['--headless', '--path', app, '--script',
    join(import.meta.dirname, 'replay_headlines_test.gd'), '--', ...fixtureArgs(env), '--project=' + slashes(project),
    '--base=http://127.0.0.1:' + server.address().port + '/v1', '--held=' + slashes(held)],
  { env, timeout: 45000, killSignal: 'SIGKILL' })
  assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:|fixture-key|Private/)
  assert.match(stdout, /replay headlines passed/)
  for (const req of requests) assert.equal(req.key, 'Bearer fixture-key')
  const chats = requests.filter(r => r.path === '/v1/chat/completions')
  const lines = ['Checked both views.', 'Checking the build.', 'Fixed the wings for [identity].', 'Testing the tail.']
  assert.equal(chats.length, lines.length)
  for (const [i, { body }] of chats.entries()) {
    const { model, messages, response_format } = JSON.parse(body)
    assert.equal(model, 'replay-model')
    assert.equal(response_format.type, 'json_schema')
    assert.deepEqual(response_format.json_schema.schema.required, ['headline'])
    assert.deepEqual(Object.keys(response_format.json_schema.schema.properties), ['headline'])
    assert.match(messages[0].content, /Simplified Chinese/)
    const evidence = JSON.parse(messages[1].content.split('\n\n')[1])
    assert.deepEqual(evidence.sessions, [{ messages: [{ kind: 'progress', appended: true, text: lines[i] }] }])
    assert.doesNotMatch(body, /Private|codex-owner|fixture-key/)
  }
  assert.ok(!readdirSync(join(home, '.peekpal', 'skills')).some(file => /^[a-f0-9]{64}\.json$/.test(file)))
})
