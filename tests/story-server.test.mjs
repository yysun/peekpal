import test from 'node:test'
import assert from 'node:assert/strict'
import { createServer } from 'node:http'
import { once } from 'node:events'
import { execFile, execFileSync } from 'node:child_process'
import { promisify } from 'node:util'
import { readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot } from './app.js'
import { installForTest } from './godot.js'
import { slashes } from '../app/scripts/runtime.mjs'

test('OpenAI-compatible local headlines, API key, model checks and restart', async t => {
  const { home, project, env } = storyHome(t), app = join(home, 'app')
  installForTest(app, env)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const model = { id: 'hf:owner/model/chat.gguf', owned_by: 'magnitude', reasoning: { supported_efforts: ['none', 'low'] },
    architecture: { output_modalities: ['text'] }, supported_parameters: ['structured_outputs', 'response_format'] }
  const requests = []
  const server = createServer(async (req, res) => {
    let body = ''
    for await (const chunk of req) body += chunk
    requests.push({ path: req.url, key: req.headers.authorization, body })
    res.setHeader('Content-Type', 'application/json')
    if (requests.length === 1) return res.writeHead(401).end('{}')
    if (req.url === '/other/v1/models') return res.writeHead(307, { location: '/redirect' }).end()
    if (req.url === '/inference/v1/models') return res.end(JSON.stringify({ data: [
      requests.length === 5 ? { ...model, remote_host: 'remote' } : model,
      { id: 'private', cloud: true }, { id: 'embedding' }, { id: 'voice', architecture: { output_modalities: ['audio'] } },
      { id: 'no-schema', supported_parameters: ['tools'] }, { id: 'cloud:chat' }, { id: 'bad\nname' },
    ] }))
    const content = JSON.stringify({ meaningful: false, headline: 'Both views checked', workstreams: [] })
    res.end(JSON.stringify({ choices: [{ message: { role: 'assistant', content } }] }))
  })
  server.listen(0, '127.0.0.1')
  await once(server, 'listening')
  t.after(() => { server.close(); server.closeAllConnections() })
  const base = 'http://127.0.0.1:' + server.address().port + '/inference/v1'
  const launch = async restart => {
    const { stdout, stderr } = await promisify(execFile)(godot, ['--headless', '--path', app, '--script',
      join(import.meta.dirname, 'story_server_test.gd'), '--', ...fixtureArgs(env), '--project=' + slashes(project), '--base=' + base, '--restart=' + restart],
    { env, timeout: 25000, killSignal: 'SIGKILL' })
    assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:|fixture-key/)
  }
  await launch('no')
  const folder = join(home, '.peekpal/skills')
  for (const file of readdirSync(folder)) assert.doesNotMatch(readFileSync(join(folder, file), 'utf8'), /fixture-key/)
  await launch('yes')
  const list = '/inference/v1/models'
  assert.deepEqual(requests.map(r => r.path), [list, list, list, '/inference/v1/chat/completions', list, '/other/v1/models', list])
  assert.deepEqual(requests.map(r => r.key), [undefined, ...Array(4).fill('Bearer fixture-key'), undefined, undefined])
  const chat = JSON.parse(requests[3].body)
  assert.equal(chat.model, model.id)
  assert.equal(chat.reasoning_effort, 'none')
  assert.equal(chat.response_format.type, 'json_schema')
  assert.ok(chat.response_format.json_schema.schema.properties.headline)
  assert.match(chat.messages[1].content, /Checked both views/)
  assert.doesNotMatch(requests[3].body, /fixture-key|keep_alive|num_ctx/)
})
