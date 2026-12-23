// Real `peekpal serve` + this viewer, on PeekPal's disposable fixture chats and a stand-in for Ollama.
import { spawn, spawnSync } from 'node:child_process'
import { writeFileSync } from 'node:fs'
import { join } from 'node:path'
const P = join(import.meta.dirname, '..'), wait = ms => new Promise(r => setTimeout(r, ms))
const { storyHome } = await import(P + '/fixtures/story-home.js')
const { fakeOllama } = await import(P + '/fixtures/fake-ollama.js')
const cleanup = [], t = { after: f => cleanup.push(f) }
const { project, root, env, claudeChat, claudeUser, claudeSays, claudeRow } = storyHome(t)
// Four workstreams fill the screen, the most a story can hold.
const workstreams = [
  { name: 'Live activity', changed: 'Each turn, tool and thought appears on screen while the agent works.', open: 'Show subagents too.' },
  { name: 'Stories', changed: 'A model on this Mac turns finished chats into a short story, in English or 中文.', open: 'Check the wording against the chat.' },
  { name: 'Replay', changed: 'Go back over the last hour, day or week, then return to live.', open: 'Try a full week of work.' },
  { name: 'Usage', changed: 'Tokens and estimated cost add up as each model replies.', open: 'Compare the totals with a bill.' },
]
env.PEEKPAL_OLLAMA_PORT = String((await fakeOllama(t, undefined, workstreams)).port)
env.PEEKPAL_PORT = '24533'
writeFileSync(join(project, 'README.md'), 'fixture\n'); spawnSync('git', ['init', '-q'], { cwd: project, env })
writeFileSync(join(root, 'state_5.sqlite-wal'), 'x')
const serve = () => { const c = spawn(process.execPath, [P + '/bin/peekpal.js', 'serve'], { cwd: project, env, stdio: ['ignore', 'inherit', 'inherit'] }); return c }
let server = serve(); await wait(1200)
const viewer = spawn(process.env.GODOT ?? '/Applications/Godot.app/Contents/MacOS/Godot', ['--path', import.meta.dirname, ...process.argv.slice(2), '--', '--project=' + project, '--port=24533', '--report=1', '--quit=20'], { env: { ...env, HOME: process.env.HOME }, stdio: 'inherit' })
const done = new Promise(r => viewer.on('exit', r))
await wait(3500)
const chat = claudeChat(claudeUser('Check it') + claudeSays('Agents at work · 看得见'))
await wait(2500)
chat.append(claudeUser('Again') + claudeRow('assistant', [{ type: 'tool_use', id: 'a', name: 'Bash', input: {} }], {},
  { id: 'm1', stop_reason: 'tool_use', model: 'claude-opus-5-6', usage: { output_tokens: 900, output_tokens_details: { thinking_tokens: 700 } } }))
await wait(1500)
chat.append(claudeRow('user', [{ type: 'tool_result', tool_use_id: 'a', content: 'x' }]) + claudeSays('Done'))
await wait(4000); console.log('-- stop server'); server.kill('SIGTERM')
await wait(1500); console.log('-- restart server'); server = serve()
await done; server.kill('SIGTERM'); await wait(400); cleanup.forEach(f => f())
