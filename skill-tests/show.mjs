// Show the skill in a window with a made-up session: a failed command, a retry and a commit.
// It ends with an error if a step does not reach the view.
import assert from 'node:assert/strict'
import { execFileSync, spawn } from 'node:child_process'
import { once } from 'node:events'
import { readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { godot, install } from './skill.js'
import { storyHome } from './story-home.js'
import { equip, slashes } from '../skills/peekpal/scripts/runtime.mjs'

const views = ['plane', 'voyage', 'kart', 'live-type']
const args = process.argv.slice(2)
if (args.length > 1 || (args.length && !views.includes(args[0]))) {
  console.error('Expected one view: ' + views.join(', '))
  process.exit(1)
}

async function run(view) {
  const cleanup = []
  const { home, project, env, chat, user, agent, event } = storyHome({ after: fn => cleanup.push(fn) })
  const app = join(home, 'skill'), log = join(home, 'viewer.log')
  const git = (...args) => execFileSync('git', ['-c', 'user.name=Demo', '-c', 'user.email=demo@localhost', ...args], { cwd: project, env })
  let viewer, closed, stopped = false
  const output = () => { try { return readFileSync(log, 'utf8') } catch { return '' } }
  const stop = () => { stopped = true; viewer.kill() }
  try {
    install(app)
    Object.assign(env, equip(app))
    for (const name of ['CODEX_HOME', 'CLAUDE_CONFIG_DIR']) env[name] = slashes(env[name])
    execFileSync(godot, ['--headless', '--path', app, '--import'], { env, timeout: 60000 })
    git('init', '-q')
    git('commit', '--allow-empty', '-qm', 'Start')
    const session = chat(user('Fix the failing replay test.'))
    viewer = spawn(godot, ['--path', app, '--log-file', log,
      '--', '--project=' + slashes(project), '--view=' + view], { env })
    closed = once(viewer, 'close')
    process.once('SIGINT', stop)
    process.once('SIGTERM', stop)
    for (const stream of [viewer.stdout, viewer.stderr]) stream.on('data', data => process.stdout.write(data))
    async function until(pattern) {
      const end = Date.now() + 15000
      while (!pattern.test(output())) {
        assert.ok(viewer.exitCode === null && viewer.signalCode === null && Date.now() < end, view + ': missing ' + pattern + '\n' + output())
        await wait(50)
      }
    }
    await until(/^active 1$/m)
    assert.match(output(), new RegExp('^view ' + view + '$', 'm'))
    assert.match(output(), /^narrator off$/m)
    assert.match(output(), /^watching 1$/m)
    const command = (id, exit_code) => event('item_completed', { item: { id, type: 'CommandExecution', command: 'npm test', exit_code } })
    session.append(agent('Checking why replay skips the first turn.'))
    await wait(3000)
    session.append(command('check', 1))
    await until(/^tool.finished failed$/m)
    await wait(2500)
    session.append(agent('The first turn starts right at the cutoff. I’ll include it and rerun the test.'))
    await wait(3000)
    session.append(command('retry', 0))
    await until(/tool.finished failed[\s\S]*^tool.finished$/m)
    writeFileSync(join(project, 'replay.js'), '// Include the first turn.\n')
    git('add', 'replay.js')
    git('commit', '-qm', 'Include the first turn')
    await until(/^git.changed$/m)
    session.append(agent('Replay now includes the first turn. The test passes.') + event('task_complete'))
    await until(/turn.finished\nactive 0/m)
    await closed
    assert.doesNotMatch(output(), /SCRIPT ERROR|ERROR:/)
  } catch (error) {
    // Closing the demo's window or pressing Ctrl+C early is not a failure.
    if (!(stopped || viewer?.exitCode === 0) || !error.message.startsWith(view + ': missing ')) throw error
  } finally {
    process.off('SIGINT', stop)
    process.off('SIGTERM', stop)
    if (viewer) stop()
    try { await closed } finally { cleanup.forEach(fn => fn()) }
  }
}

await run(args[0] ?? 'plane')
