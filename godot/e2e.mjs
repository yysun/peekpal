// The real server and a viewer on disposable chats, with two stories and a stand-in for Ollama. Story 1 was saved
// before the last visit. Story 2 is written while the viewer runs, then has to survive a server restart.
// By default it checks itself without a window, so nobody's clicks or keys can reach it. `--show` plays it at a speed you can follow.
import assert from 'node:assert/strict'
import { spawn, spawnSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { readFileSync, writeFileSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { fakeOllama } from '../fixtures/fake-ollama.js'
import { storyHome } from '../fixtures/story-home.js'
import { saveStory } from '../src/usage-store.js'

const show = process.argv.includes('--show')
const options = process.argv.slice(2).filter(option => option !== '--show')
// `--path godot-space` runs the other viewer.
const at = options.indexOf('--path'), root = at < 0 ? import.meta.dirname : resolve(options.splice(at, 2)[1])
const direct = root === resolve(import.meta.dirname, '../godot-views/plane')
if (direct) {
  const staged = spawnSync('/bin/bash', [join(root, '../../godot-common/stage.sh'), root], { stdio: 'inherit' })
  assert.equal(staged.status, 0)
}
const port = Number(process.env.PEEKPAL_PORT ?? 24533)
const cli = join(import.meta.dirname, '../bin/peekpal.js')
const wait = ms => new Promise(resolve => setTimeout(resolve, ms))

// Together they explain PeekPal: you can see agents work, and understand it at a glance. The open lines are its real limits.
const STORY_1 = `# project · Agents at work · 看得见
PeekPal turns what Claude and Codex are doing into a picture you can follow.

### Live activity
**Changed** — See each step as it happens: thinking, reading, editing, running commands.
**Still open** — Subagents are not shown.

### Stories
**Changed** — A local model says in plain words what each agent changed.
**Still open** — A small model can misread a chat.`
const ANSWER = 'Colours and replay are ready.'
const STORY_2 = { meaningful: true, headline: 'Follow it at a glance', workstreams: [
  { name: 'Colours', changed: 'Violet is thinking, red is a failure. Time, tokens and cost stay on top.', open: 'Costs are estimates from list prices.' },
  { name: 'Replay', changed: 'Watch the last hour, day or week again.', open: 'Git changes are not replayed.' },
] }
const TITLES = [STORY_1.split('\n')[0], '# project · ' + STORY_2.headline]
const NONE = '# No story was saved from this time'

// Tool, thinking tokens, milliseconds before it starts, milliseconds it takes, whether it failed.
// The whole turn takes about 6 seconds. With the pause before it, story 1 has just been written and read when story 2 comes.
const WORK = [['Grep', 1840, 600, 200], ['Read', 0, 100, 150], ['Read', 0, 100, 150], ['Edit', 620, 500, 300],
  ['Bash', 0, 200, 900, true], ['Edit', 2310, 500, 300], ['Bash', 0, 200, 900], ['Agent', 0, 200, 500]]
const MISSED = [['Bash', 700, 600, 2400, true], ['Edit', 700, 600, 600]]
const names = steps => ['turn.started', ...steps.flatMap(() => ['model.replied', 'tool.started', 'tool.finished']), 'model.replied', 'turn.finished']

async function run(stories, port) {
  const cleanup = [], fixture = storyHome({ after: f => cleanup.push(f) })
  const { home, project, env, claudeChat, claudeRow, claudeUser } = fixture
  let server, viewer, out = ''
  // One turn as [milliseconds since the last row, row at that time].
  let ids = 0
  const turn = (prompt, steps, answer) => {
    const reply = (content, stop_reason, thinking) => fields => claudeRow('assistant', [content], fields, { id: 'm' + ++ids, model: 'claude-opus-5-6', stop_reason,
      usage: { input_tokens: 40, cache_read_input_tokens: 95_000, output_tokens: thinking + 300, output_tokens_details: { thinking_tokens: thinking } } })
    return [[0, fields => claudeUser(prompt, fields)], ...steps.flatMap(([name, thinking, before, takes, is_error = false]) => {
      const id = 't' + ++ids
      return [[before, reply({ type: 'tool_use', id, name, input: {} }, 'tool_use', thinking)],
        [takes, fields => claudeRow('user', [{ type: 'tool_result', tool_use_id: id, is_error, content: 'x' }], fields)]]
    }), [400, reply({ type: 'text', text: answer }, 'end_turn', 0)]]
  }
  const written = (rows, start, speed) => rows.map(([gap, row]) => row({ timestamp: new Date(start += gap / speed).toISOString() })).join('')
  const ago = minutes => Date.now() - minutes * 60_000
  const git = (...args) => assert.equal(spawnSync('git', ['-c', 'user.name=t', '-c', 'user.email=t@localhost', ...args], { cwd: project, env }).status, 0)
  const serve = () => { server = spawn(process.execPath, ['--no-warnings', cli, 'serve'], { cwd: project, env, stdio: ['ignore', 'ignore', 'inherit'] }) }
  const until = async (done, seconds, what) => {
    for (const end = Date.now() + seconds * 1000; !done(); await wait(50)) assert.ok(Date.now() < end && viewer.exitCode === null, `no ${what}\n${out}`)
  }
  function launch(...args) {
    viewer = spawn(process.env.GODOT ?? '/Applications/Godot.app/Contents/MacOS/Godot', [...show ? [] : ['--headless'], '--path', root, ...options, '--',
      '--project=' + project, ...args], { env: { ...env, HOME: process.env.HOME } })
    const closed = new Promise(resolve => viewer.on('close', resolve))
    for (const stream of [viewer.stdout, viewer.stderr]) stream.on('data', data => { out += data; if (show) process.stdout.write(data) })
    return closed
  }
  try {
    if (direct) {
      const { checkSession } = await import('../godot-views/plane/e2e.mjs')
      return await checkSession({ ...fixture, launch, until, show, stories, wait, work: WORK, output: () => out })
    }
    const ollama = await fakeOllama({ after: f => cleanup.push(f) }, body =>
      ({ story: stories && body.messages[1].content.includes(ANSWER) ? STORY_2 : { meaningful: false, headline: '', workstreams: [] } }))
    Object.assign(env, { PEEKPAL_OLLAMA_PORT: String(ollama.port), PEEKPAL_PORT: String(port) })
    writeFileSync(join(project, 'README.md'), 'fixture\n'); git('init', '-q'); git('add', '.'); git('commit', '-qm', 'Start')
    claudeChat(written(turn('Watched', [], 'Done'), ago(80), 1))
    const chat = claudeChat(written(turn('Missed', MISSED, 'Done'), ago(9), 0.1))
    if (!show) claudeChat(written(turn('Running', WORK, '').slice(0, 2), ago(5), 1)) // Never finishes.
    process.env.PEEKPAL_HOME = join(home, '.peekpal') // Both runs share this process, so set it right before saving.
    if (stories) saveStory(project, STORY_1, ago(100))
    // A last visit 90 minutes ago makes the viewer replay what it missed. Showing starts live instead.
    const visits = join(home, 'visits.cfg'), id = createHash('sha256').update(project).digest('hex')
    const last = Math.floor(ago(90) / 1000), visit = () => Number(readFileSync(visits, 'utf8').split('=')[1])
    if (!show) writeFileSync(visits, `[visits]\n\n${id}=${last}.0\n`)
    serve(); await wait(1500)
    const closed = launch('--port=' + port, '--visits=' + visits, ...show ? ['--note=  ·  sample stories'] : ['--press=1', '--longest=7'])

    const work = turn('Finish colours and replay', WORK, ANSWER)
    const commit = () => { writeFileSync(join(project, 'replay.js'), 'done\n'); git('add', '.'); git('commit', '-qm', 'Replay'); writeFileSync(join(project, 'README.md'), 'fixture\nmore\n') }
    if (show) {
      await until(() => out.includes('CONNECTED'), 15, 'connection'); await wait(3000)
      for (const [i, [gap, row]] of work.entries()) {
        await wait(gap); if (viewer.exitCode !== null) return
        if (i === work.length - 1) commit()
        // A prompt would use up a model call, and the next one could only come 20 seconds later. So Claude wakes up by itself.
        chat.append(i ? row() : claudeRow('user', '<task-notification>x</task-notification>', { origin: { kind: 'task-notification' } }))
      }
      return await closed
    }
    // The whole turn lands at once, while the viewer is busy with the past.
    await until(() => out.includes('REPLAY'), 20, 'replay')
    commit(); const live = claudeChat(written(work, Date.now() - 500, 50))
    // A busy Mac can drop a file notification. The server's own 15-second fallback would come after this replay, so write again.
    const nudge = setInterval(() => out.includes('ACTIVITY') ? clearInterval(nudge) : live.append('{}\n'), 1000)
    cleanup.unshift(() => clearInterval(nudge))
    await until(() => out.split('\nLIVE ').length > 2, 60, 'second return to live')
    await until(() => visit() > last + 60, 15, 'saved visit')
    const before = out.length, restarted = () => out.slice(before)
    server.kill('SIGTERM'); await until(() => restarted().includes('DISCONNECTED'), 10, 'disconnect')
    serve(); await until(() => /^CONNECTED/m.test(restarted()), 20, 'reconnect'); await wait(1000)

    const all = (text, pattern) => [...text.matchAll(pattern)].map(match => match[1])
    const [first, second] = out.split('\nLIVE '), replayed = text => all(text, /^REPLAY \S+ (\S+)/gm), running = names(WORK).slice(0, 3)
    // The first replay has everything since the last visit. New work reached live meanwhile, and only there.
    assert.deepEqual(replayed(first), [...names([]), ...names(MISSED), ...running])
    // Git polls independently. A commit can arrive before the chat file notification.
    const activity = all(first, /^ACTIVITY \S+ (\S+)/gm)
    assert.equal(activity.filter(name => name === 'git.changed').length, 1)
    assert.deepEqual(activity.filter(name => name !== 'git.changed'), names(WORK))
    assert.match(second, /^1$/m) // One turn is live, not a second copy of it.
    // An hour back leaves out the oldest turn and adds the newest work. It must not rush to its end.
    assert.deepEqual(replayed(second), [...names(MISSED), ...running, ...names(WORK), ...stories ? ['story.updated'] : []])
    const times = all(second, /^REPLAY (\S+)/gm).map(Number)
    assert.ok(times.at(-1) - times[0] > 1.5)
    assert.deepEqual(all(out, /^PAST (.*)/gm), stories ? [TITLES[0], ...TITLES] : [NONE, NONE])
    // Live shows its own story again, or nothing. It never keeps the note from the past.
    assert.deepEqual(all(out, /^NOW (.*)/gm), Array(2).fill(stories ? TITLES[1] : ''))
    // The saved story, the new one, and the new one again after the restart.
    assert.deepEqual(all(out, /^STORY \S+ (.*)/gm), stories ? [...TITLES, TITLES[1]] : [])
    assert.doesNotMatch(out, /SCRIPT ERROR/)
  } catch (error) {
    console.error(out); throw error
  } finally {
    for (const child of [viewer, server]) if (child?.exitCode === null && child.signalCode === null) { child.kill(); await new Promise(resolve => child.on('exit', resolve)) }
    cleanup.forEach(f => f())
  }
}

if (show) process.on('SIGINT', () => {}) // The viewer gets it too. Clean up once it has closed.
if (show) await run(true, port)
else {
  // Once with stories and once, as after an upgrade, without any.
  // Let both finish, so a failure in one never leaves the other's viewer open.
  const failed = (await Promise.allSettled([run(true, port), run(false, port + 1)])).find(result => result.reason)
  if (failed) throw failed.reason
  console.log('viewer check passed')
}
