// Real reader and desktop audio, with private logs, voice engine and loopback summaries.
import test from 'node:test'
import assert from 'node:assert/strict'
import { basename, join } from 'node:path'
import { mkdirSync, writeFileSync, renameSync, existsSync, readFileSync, readdirSync } from 'node:fs'
import { execFileSync, spawn } from 'node:child_process'
import { once } from 'node:events'
import { createServer } from 'node:http'
import { setTimeout as wait } from 'node:timers/promises'
import { godot, install } from './app.js'
import { storyHome, fixtureArgs } from './story-home.js'
import { standIn } from './stand-in-voice.js'

for (const summary of [false, true]) test('shared project speech, ' + (summary ? 'summaries' : 'direct'), { skip: process.platform !== 'darwin' }, async t => {
  const { home, project, env, chat, user, event, claudeChat, claudeUser, claudeSays } = storyHome(t)
  const app = join(home, 'app'), cwd = join(home, 'other'), third = join(home, 'third'), foreign = join(home, 'foreign')
  for (const folder of [cwd, third, foreign]) mkdirSync(folder)
  install(app)
  standIn(home, 2)
  const slug = cwd.replace(/[^a-zA-Z0-9]/g, '-')
  const old = new Date(Date.now() - 3600000).toISOString()
  env.AWAY = claudeChat(claudeUser('Other task', { cwd }), slug).file
  const linked = join(home, 'linked')
  const git = (...args) => execFileSync('git', args, { cwd, env })
  git('init', '-q')
  git('-c', 'user.name=Fixture', '-c', 'user.email=test@example.org', 'commit', '-qm', 'base', '--allow-empty')
  git('worktree', 'add', '-q', '--detach', linked)
  const copy = join(env.CLAUDE_CONFIG_DIR, 'projects', linked.replace(/[^a-zA-Z0-9]/g, '-'))
  mkdirSync(copy)
  env.MOVED = join(copy, basename(env.AWAY))
  env.MUTE = claudeChat(claudeUser('Done', { cwd }) + claudeSays('Stale', 'end_turn', { cwd }), slug).file
  env.DORMANT = claudeChat(claudeUser('Earlier', { cwd, timestamp: old }) + claudeSays('Stale', 'tool_use', { cwd, timestamp: old }), slug).file
  env.HOME_CHAT = chat(user('First project'), project).file
  env.THIRD = chat(event('task_complete'), third).file
  env.FOREIGN = chat(user('Wrong account'), foreign, 'different').file
  const intruder = chat(user('Conflict'), third, 'different').file
  env.INTRUDER = intruder.slice(0, -6)
  renameSync(intruder, env.INTRUDER)
  const sent = []
  let base = ''
  if (summary) {
    const server = createServer(async (req, res) => {
      res.setHeader('Content-Type', 'application/json')
      if (req.url === '/v1/models') return res.end(JSON.stringify({ data: [{ id: 'fixture' }] }))
      let body = ''
      for await (const chunk of req) body += chunk
      const input = JSON.parse(body).messages[1].content
      const sessions = JSON.parse(input.split('\n\n')[1]).sessions
      const line = sessions[0].messages.find(m => m.appended && m.kind !== 'user').text
      sent.push({ line, input })
      if (line === 'Away hold') {
        writeFileSync(join(home, 'held'), '')
        await wait(800)
      }
      if (line === 'Later') {
        writeFileSync(join(home, 'waiting'), '')
        while (!res.destroyed && !existsSync(join(home, 'release'))) await wait(20)
      }
      const content = JSON.stringify({ meaningful: false, headline: line === 'Away check [identity]' ? 'The passphrase is blue' : 'Brief ' + line, workstreams: [] })
      res.end(JSON.stringify({ choices: [{ message: { content } }] }))
    })
    server.listen(0, '127.0.0.1')
    await once(server, 'listening')
    t.after(() => { server.closeAllConnections(); server.close() })
    base = 'http://127.0.0.1:' + server.address().port + '/v1'
  }
  const child = spawn(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'shared_speech_test.gd'), '--',
    ...fixtureArgs(env), '--project=' + project, '--messages=off', '--view=plane', '--base=' + base], { env, timeout: 95000, killSignal: 'SIGKILL' })
  let output = ''
  for (const stream of [child.stdout, child.stderr]) stream.on('data', data => { output += data })
  const [code] = await once(child, 'close')
  assert.equal(code, 0, output)
  assert.doesNotMatch(output, /SCRIPT ERROR|ERROR:/)
  assert.match(output, /shared speech passed/)
  assert.doesNotMatch(readFileSync(join(home, 'qwen'), 'utf8'), /Stale|Foreign|locked|muted|discarded|password|passphrase|stale scan/)
  if (summary) {
    assert.deepEqual(sent.map(s => s.line).sort(), ['First', 'Away ready?', 'Away done', 'Away done', 'Away hold', 'Inside', 'Away check [identity]',
      'Before', 'Away fast', 'Later', 'Waiting', 'Returned', 'Away safe', 'Away survives'].sort())
    for (const { line, input } of sent) {
      if (line.startsWith('Away')) assert.doesNotMatch(input, /First project|## On screen now/)
      else assert.doesNotMatch(input, /Away|Other task/)
    }
    const store = join(home, '.peekpal', 'skills')
    for (const file of readdirSync(store)) assert.doesNotMatch(readFileSync(join(store, file), 'utf8'), /Away/)
  }
})
