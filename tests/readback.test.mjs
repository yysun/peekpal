// Drive fresh requests through real scans, a loopback completion server and the desktop host.
import test from 'node:test'
import assert from 'node:assert/strict'
import { createServer } from 'node:http'
import { once } from 'node:events'
import { execFile, execFileSync } from 'node:child_process'
import { promisify } from 'node:util'
import { join } from 'node:path'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot } from './app.js'
import { installForTest } from './godot.js'
import { slashes } from '../app/scripts/runtime.mjs'

test('live user readbacks precede agent replies and keep raw Echo requests private', async t => {
  const { home, project, env, chat, user, claudeChat, claudeUser } = storyHome(t)
  const app = join(home, 'app')
  installForTest(app, env)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const codex = chat(user('Earlier Codex request'))
  const claude = claudeChat(claudeUser('Earlier Claude request'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const calls = []
  const server = createServer(async (req, res) => {
    if (req.url === '/v1/models') return res.end(JSON.stringify({ data: [{ id: 'fixture' }] }))
    let body = ''
    for await (const chunk of req) body += chunk
    const request = JSON.parse(body)
    calls.push(request)
    const receipt = request.response_format.json_schema.name === 'receipt'
    const input = request.messages[1].content
    const text = receipt ? JSON.parse(input).request : ''
    const echo = text === 'commit' ? 'Roger. You want to commit.'
      : text === '提交' ? '收到。你想提交。'
      : text === 'yes' ? 'Got it. You agree.'
      : text === '好' ? '好的。你同意了。'
      : input.includes('Inspect logs') ? '收到。你想检查日志。'
      : input.includes('Burst first') ? 'Roger. You want the first check.'
      : input.includes('Burst second') ? 'Roger. You want the second check.'
      : input.includes('Chinese example ') ? JSON.parse(input).request.slice('Chinese example '.length)
      : input.includes('Preload') ? '收到。你指出 PeekPal 启动时应该已经预加载了模型。'
      : input.includes('Progress report') ? '收到。已经加载了模型。'
      : input.includes('Mixed language') ? '收到。You want to inspect logs.'
      : input.includes('Would') ? 'Got it. You want to know whether simpler settings would help.'
      : 'Roger. You want the build checked without deploying.'
    const reply = receipt ? { receipt: input.includes('Invalid') ? 'I finished.' : echo }
      : { headline: input.includes('rejected') ? '' : 'Build checked', meaningful: false }
    const send = () => res.end(JSON.stringify({ choices: [{ message: { content: JSON.stringify(reply) } }] }))
    if (input.includes('Delayed') || (receipt && input.includes('Burst first'))) setTimeout(send, 350)
    else send()
  })
  server.listen(0, '127.0.0.1')
  await once(server, 'listening')
  t.after(() => { server.close(); server.closeAllConnections() })
  const result = await promisify(execFile)(godot, ['--headless', '--path', app, '--script',
    join(import.meta.dirname, 'readback_test.gd'), '--', ...fixtureArgs(env), '--project=' + slashes(project),
    '--base=http://127.0.0.1:' + server.address().port + '/v1', '--codex=' + slashes(codex.file),
    '--claude=' + slashes(claude.file), '--view=plane'], { env, timeout: 75000, killSignal: 'SIGKILL' }).catch(error => { throw Error(error.stdout + error.stderr) })
  assert.doesNotMatch(result.stdout + result.stderr, /SCRIPT ERROR|ERROR:|without deploying|do not deploy/i)
  assert.match(result.stdout, /Readback checks passed/)
  const receipts = calls.filter(c => c.response_format.json_schema.name === 'receipt')
  for (const c of receipts) {
    const prompt = c.messages[0].content
    if (prompt.includes('简体中文')) {
      assert.doesNotMatch(prompt, /Roger/)
      assert.match(prompt, /你想知道能否/)
      assert.match(prompt, /只有原文明说的限制和条件才保留/)
    } else {
      assert.match(prompt, /Roger\. You want /)
      assert.match(prompt, /You want to know whether/)
      assert.match(prompt, /only when explicitly stated/)
      if (prompt.includes('For Chinese messages')) assert.match(prompt, /你想知道能否/)
    }
    assert.deepEqual(Object.keys(c.response_format.json_schema.schema.properties), ['receipt'])
    assert.doesNotMatch(JSON.stringify(c), /Earlier|On screen now|workstreams|Hidden|Original/)
  }
  for (const source of ['Codex', 'Claude']) {
    const inputs = receipts.map(c => JSON.parse(c.messages[1].content).request).filter(s => s.startsWith(source))
    assert.equal(inputs.length, 1)
    assert.match(inputs[0], /do not deploy$/)
  }
})
