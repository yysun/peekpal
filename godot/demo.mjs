// Serves sample stories through PeekPal's own stream module, with the same key file as `peekpal serve`.
import { createHash, randomBytes } from 'node:crypto'
import { once } from 'node:events'
import { realpathSync, unlinkSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { spawn } from 'node:child_process'
const { createStoryFeed, host, port } = await import('../src/stream.js')
const base = (head, live, bench) => `# Agent CLI · ${head}
Agent CLI runs coding agents in your terminal, on your own machine.

### Live progress
**Changed** — ${live[0]}
**Still open** — ${live[1]}

### Coding benchmark
**Changed** — ${bench[0]}
**Still open** — ${bench[1]}

### Long chats
**Changed** — Older work is now shortened or summarized when a chat outgrows its budget.
**Still open** — Whether the summary keeps early decisions in very long chats.
`
const l1 = ['The terminal shows what the agent is doing, with a running clock.', 'Most tools finish in 4 ms, too fast to read.']
const l2 = ['Finished work now stays above the spinner until the next step begins.', 'Complete. All 202 unit tests passed.']
const b1 = ['All five coding tasks passed on the first attempt.', 'Repeat the run with the new summary on screen.']
const b2 = ['All five tasks passed again, with every finished step visible.', 'Complete for this release.']
const stories = [base('You can finally see the agent think', l1, b1), base('Finished work no longer vanishes', l2, b1), base('Finished work no longer vanishes', l2, b2)]
const project = realpathSync(import.meta.dirname) // Not the repo root, so a real serve keeps its own key.
const key = randomBytes(32).toString('hex')
const file = join(tmpdir(), `peekpal-${process.getuid()}-${createHash('sha256').update(project).digest('hex')}${port === 4321 ? '' : '-' + port}.key`)
const feed = createStoryFeed(key)
feed.server.listen(port, host); await once(feed.server, 'listening')
writeFileSync(file, key, { mode: 0o600 })
const godot = process.env.GODOT ?? '/Applications/Godot.app/Contents/MacOS/Godot'
const child = spawn(godot, ['--path', project, ...process.argv.slice(2), '--', '--project=' + project, '--port=' + port, '--note=  ·  sample stories'], { stdio: 'inherit' })
stories.forEach((markdown, i) => setTimeout(() => feed.publish({ sourceRevision: i + 1, markdown }), 1500 + i * 600))
// A sample turn, so the live line and the river have something to say.
let tool = 0, spent = { input: 40, cacheRead: 90_000, cacheWrite: 9000, output: 0, thinking: 0 }, done = 0, failed = 0
const began = Date.now(), turn = { session: 1, turn: 1, app: 'claude' }
const total = () => ({ elapsedMs: Date.now() - began, tools: { finished: done, failed }, tokens: { ...spent }, costUsd: 0.11 + spent.output * 2e-5 })
const say = (ms, event, data) => setTimeout(() => feed.publishActivity([{ event, data: event === 'git.changed' ? data() : { ...turn, ...data() } }]), ms)
const think = (ms, thinking) => say(ms, 'model.replied', () => {
  spent.output += thinking + 300; spent.thinking += thinking; spent.cacheRead += 95_000
  return { model: 'sample', tokens: { ...spent, thinking }, costUsd: 0.05, total: total() }
})
const use = (ms, kind, durationMs, ok = true) => {
  let id
  say(ms, 'tool.started', () => ({ tool: id = ++tool, kind }))
  say(ms + durationMs, 'tool.finished', () => { done++; if (!ok) failed++; return { tool: id, kind, ok, durationMs } })
}
say(1200, 'turn.started', () => ({}))
think(3000, 1840); use(3200, 'search', 300); use(3700, 'read', 250); use(4100, 'read', 250); use(4500, 'read', 250)
think(7000, 620); use(7400, 'edit', 500); use(8200, 'command', 3600, false)
think(13_500, 2310); use(14_000, 'edit', 400); use(14_800, 'command', 5200); use(20_500, 'agent', 2500)
say(24_500, 'turn.finished', () => ({ outcome: 'completed', total: total() }))
say(24_800, 'git.changed', () => ({ commits: 1, committed: { files: 2, added: 30, deleted: 4 }, uncommitted: { files: 3, added: 41, deleted: 6 }, untracked: 1 }))
child.on('exit', code => { feed.close(); unlinkSync(file); process.exit(code ?? 1) })
