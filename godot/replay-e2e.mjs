// Runs without a window, so nobody's clicks or keys can reach it.
// A second visit: missed work replays once, a turn that runs throughout stays live, and going back works.
import assert from 'node:assert/strict'
import { spawn } from 'node:child_process'
import { createHash } from 'node:crypto'
import { readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
const P = join(import.meta.dirname, '..'), wait = ms => new Promise(r => setTimeout(r, ms)), port = process.env.PEEKPAL_PORT ?? '24534'
const { storyHome } = await import(P + '/fixtures/story-home.js')
const { fakeOllama } = await import(P + '/fixtures/fake-ollama.js')
const cleanup = [], t = { after: f => cleanup.push(f) }
const { home, project, env, claudeChat, claudeRow } = storyHome(t)
Object.assign(env, { PEEKPAL_OLLAMA_PORT: String((await fakeOllama(t)).port), PEEKPAL_PORT: port })
const ago = minutes => ({ timestamp: new Date(Date.now() - minutes * 60_000).toISOString() })
const user = (text, at) => claudeRow('user', [{ type: 'text', text }], { origin: { kind: 'human' }, ...at })
const reply = (id, content, stop_reason, at) => claudeRow('assistant', [content], at, { id, model: 'claude-opus-5-6', stop_reason, usage: { output_tokens: 900, output_tokens_details: { thinking_tokens: 700 } } })
const tool = (id, name) => ({ type: 'tool_use', id, name, input: {} })
const result = (id, at, is_error = false) => claudeRow('user', [{ type: 'tool_result', tool_use_id: id, is_error, content: 'x' }], at)
const says = { type: 'text', text: 'Done' }
claudeChat(user('Watched', ago(50)) + reply('w1', says, 'end_turn', ago(49)))
claudeChat(user('Missed', ago(9)) + reply('a1', tool('a', 'Bash'), 'tool_use', ago(8.9)) + result('a', ago(8.5), true) +
  reply('a2', tool('b', 'Edit'), 'tool_use', ago(8.4)) + result('b', ago(8.3)) + reply('a3', says, 'end_turn', ago(8)))
const long = claudeChat(user('Running', ago(5)) + reply('r1', tool('c', 'Bash'), 'tool_use', ago(4.9)))
const visits = join(home, 'visits.cfg'), id = createHash('sha256').update(project).digest('hex')
const last = Date.now() / 1000 - 20 * 60
writeFileSync(visits, `[visits]\n\n${id}=${last}\n`)
const server = spawn(process.execPath, [P + '/bin/peekpal.js', 'serve'], { cwd: project, env, stdio: 'inherit' })
await wait(1500)
const viewer = spawn(process.env.GODOT ?? '/Applications/Godot.app/Contents/MacOS/Godot', ['--headless', '--path', import.meta.dirname, ...process.argv.slice(2), '--',
  '--project=' + project, '--port=' + port, '--visits=' + visits, '--press=1', '--quit=50'], { env: { ...env, HOME: process.env.HOME } })
let out = ''
viewer.stdout.on('data', data => { out += data }); viewer.stderr.on('data', data => { out += data })
const done = new Promise(r => viewer.on('exit', r))
for (const end = Date.now() + 15_000; !out.includes('REPLAY') && Date.now() < end;) await wait(50)
long.append(reply('r2', tool('d', 'Read'), 'tool_use'))
for (const end = Date.now() + 50_000; out.split('\nLIVE ').length < 3 && Date.now() < end && viewer.exitCode === null;) await wait(100)
await wait(6000); viewer.kill() // Long enough for the last visit to be saved.
await done; server.kill('SIGTERM'); await wait(400)
const visit = Number(readFileSync(visits, 'utf8').split('=')[1]); cleanup.forEach(f => f())
console.log(out)
const [first, second] = out.split('LIVE ').slice(0, 2)
const names = text => [...text.matchAll(/^REPLAY \S+ (\S+)/gm)].map(match => match[1])
const missed = ['turn.started', 'model.replied', 'tool.started', 'tool.finished', 'model.replied', 'tool.started', 'tool.finished', 'model.replied', 'turn.finished']
assert.deepEqual(names(first), [...missed, 'turn.started', 'model.replied', 'tool.started'])
assert.match(first, /^ACTIVITY \S+ tool.started/m) // New work reached live during the replay, and only there.
assert.match(second, /^1$/m) // One turn is live, not a second copy of it.
// An hour back adds the watched turn and the newest work.
assert.deepEqual(names(second), ['turn.started', 'model.replied', 'turn.finished', ...names(first), 'model.replied', 'tool.started'])
assert.ok(visit > last + 60)
assert.doesNotMatch(out, /SCRIPT ERROR/)
console.log('replay check passed')
