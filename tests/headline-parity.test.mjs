// One on-disk chat, automatic project switch and playback contract for both readers.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawn } from 'node:child_process'
import { once } from 'node:events'
import { mkdirSync, readFileSync } from 'node:fs'
import { createServer } from 'node:http'
import { join } from 'node:path'
import { createInterface } from 'node:readline'
import { godot, install } from './app.js'
import { signature, storyHome, fixtureArgs } from './story-home.js'
import { standIn } from './stand-in-voice.js'

const words = ['Checking the wings', '检查尾翼', 'Both wings hold', 'Tail fixed']
const limit = 4 * 1024 * 1024
const text = text => ({ type: 'text', text })
const thinking = (thinking, tag) => ({ type: 'thinking', thinking, signature: signature(tag) })

// Keep the opening row legal but make the first burst exceed one row budget.
function opening(row) {
  return row.replace('IMAGE', 'A'.repeat(limit + 1 - Buffer.byteLength(row) + 5))
}

function log(kind, home, cwd) {
  const { chat, event, agent, claudeChat, claudeRow } = home
  if (kind === 'claude') {
    const file = claudeChat('', cwd.replace(/[^a-zA-Z0-9]/g, '-'))
    const user = content => claudeRow('user', content, { cwd, origin: { kind: 'human' } })
    const say = (id, parts, stop_reason = 'end_turn') => claudeRow('assistant', parts, { cwd }, { id, stop_reason })
    return {
      start: () => file.append(opening(user([text('Check this'), { type: 'image', source: { data: 'IMAGE' } }])) +
        say('work', [thinking('Private reasoning', 'thinking'), thinking(words[0], 'narration'),
          text(words[1]), text(' '), { type: 'tool_use', name: 'Read', id: 'call', input: { file_path: 'Private file' } }], 'tool_use') +
        say('answer', [text(words[2])])),
      next: () => file.append(user('And the tail') + say('last', [text(' ')])),
      finish() {
        const answer = say('last', [text(words[3])])
        file.append(answer + answer)
      }
    }
  }
  const file = chat(event('task_complete'), cwd)
  const complete = () => event('task_complete')
  return {
    start: () => file.append(event('task_started') + opening(event('user_message', { message: 'Check this', images: ['IMAGE'] })) +
      event('item_completed', { item: { type: 'Reasoning', id: 'hidden', content: 'Private reasoning' } }) +
      agent(words[0]) + agent(words[1]) + agent(words[2], 'final_answer') + complete()),
    next: () => file.append(event('task_started') + event('user_message', { message: 'And the tail' })),
    finish() {
      const answer = agent(words[3], 'final_answer')
      file.append(answer + answer + complete())
    }
  }
}

for (const summary of [false, true]) for (const kind of ['claude', 'codex']) {
  test(kind + ' image turn to ' + (summary ? 'generated' : 'direct') + ' spoken headlines', { skip: process.platform !== 'darwin' }, async t => {
    const fixture = storyHome(t), { home, project, env } = fixture
    const app = join(home, 'app'), other = join(home, 'other')
    mkdirSync(other)
    install(app)
    standIn(home, 1)
    const chat = log(kind, fixture, other)
    const requests = []
    let base = ''
    if (summary) {
      const server = createServer(async (req, res) => {
        res.setHeader('Content-Type', 'application/json')
        if (req.url === '/v1/models') return res.end(JSON.stringify({ data: [{ id: 'fixture' }] }))
        let body = ''
        for await (const chunk of req) body += chunk
        requests.push(body)
        const content = JSON.stringify({ meaningful: false, headline: 'News ' + requests.length, workstreams: [] })
        res.end(JSON.stringify({ choices: [{ message: { content } }] }))
      })
      server.listen(0, '127.0.0.1')
      await once(server, 'listening')
      t.after(() => { server.close(); server.closeAllConnections() })
      base = 'http://127.0.0.1:' + server.address().port + '/v1'
    }
    const child = spawn(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'headline_parity_test.gd'), '--',
      ...fixtureArgs(env), '--project=' + project, '--messages=off', '--view=plane', '--base=' + base, '--kind=' + kind],
    { env, timeout: 45000, killSignal: 'SIGKILL' })
    const closed = once(child, 'close')
    let output = ''
    child.stderr.on('data', chunk => { output += chunk })
    const played = []
    for await (const line of createInterface({ input: child.stdout })) {
      output += line + '\n'
      if (line === 'start fixture') chat.start()
      if (line === 'next fixture') chat.next()
      if (line === 'finish fixture') chat.finish()
      if (line.startsWith('played ')) played.push(line.slice(7))
    }
    assert.equal((await closed)[0], 0, output)
    assert.doesNotMatch(output, /SCRIPT ERROR|ERROR:|Private/)
    const expected = summary ? words.map((_, i) => 'News ' + (i + 1)) : words
    assert.deepEqual(played, expected)
    assert.deepEqual(readFileSync(join(home, 'qwen'), 'utf8').trim().split('\n').filter(line => line !== 'start')
      .map(line => line.replace(/^(en|zh) /, '')), expected)
    assert.doesNotMatch(requests.join(''), /Private|AAAAA/)
    assert.deepEqual(requests.map(body => JSON.parse(JSON.parse(body).messages[1].content.split('\n\n')[1]).sessions[0].messages
      .filter(m => m.appended && m.kind !== 'user').map(m => m.text)), summary ? words.map(w => [w]) : [])
  })
}
