// Exercise the packaged skill against a disposable Codex Desktop session.
import assert from 'node:assert/strict'
import { execFileSync, spawn } from 'node:child_process'
import { once } from 'node:events'
import { writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { godot, install } from '../skill-tests/skill.js'
import { storyHome } from '../skill-tests/story-home.js'

const views = ['plane', 'voyage', 'kart', 'live-type']
const args = process.argv.slice(2)
const show = args[0] === '--show'
if (show) args.shift()
if (args.length > 1 || (args.length && !views.includes(args[0]))) {
  console.error('Expected one view: ' + views.join(', '))
  process.exit(1)
}

async function run(view) {
  const cleanup = []
  const { home, project, env, chat, user, agent, event } = storyHome({ after: fn => cleanup.push(fn) })
  const app = join(home, 'skill')
  const git = (...args) => execFileSync('git', ['-c', 'user.name=Demo', '-c', 'user.email=demo@localhost', ...args], { cwd: project, env })
  let viewer, closed, stopped = false, out = ''
  const stop = () => { stopped = true; viewer.kill() }
  try {
    install(app)
    execFileSync(godot, ['--headless', '--path', app, '--import'], { env, timeout: 60000 })
    git('init', '-q')
    git('commit', '--allow-empty', '-qm', 'Start')
    const session = chat(user('Fix the failing replay test.'))
    viewer = spawn(godot, [...show ? [] : ['--headless'], '--path', app, '--log-file', join(home, 'viewer.log'),
      '--', '--project=' + project, '--view=' + view, '--prompt-cue=on'], { env })
    closed = once(viewer, 'close')
    process.once('SIGINT', stop)
    process.once('SIGTERM', stop)
    for (const stream of [viewer.stdout, viewer.stderr]) stream.on('data', data => {
      out += data
      if (show) process.stdout.write(data)
    })
    async function until(pattern) {
      const end = Date.now() + 15000
      while (!pattern.test(out)) {
        assert.ok(viewer.exitCode === null && viewer.signalCode === null && Date.now() < end, view + ': missing ' + pattern + '\n' + out)
        await wait(50)
      }
    }
    await until(/^active 1$/m)
    assert.match(out, new RegExp('^view ' + view + '$', 'm'))
    assert.match(out, /^narrator off$/m)
    assert.match(out, /^watching 1$/m)
    const command = (id, exit_code) => event('item_completed', { item: { id, type: 'CommandExecution', command: 'npm test', exit_code } })
    session.append(agent('Checking why replay skips the first turn.'))
    if (show) await wait(3000)
    session.append(command('check', 1))
    await until(/^tool.finished failed$/m)
    if (show) await wait(2500)
    session.append(agent('The first turn starts right at the cutoff. I’ll include it and rerun the test.'))
    if (show) await wait(3000)
    session.append(command('retry', 0))
    await until(/tool.finished failed[\s\S]*^tool.finished$/m)
    writeFileSync(join(project, 'replay.js'), '// Include the first turn.\n')
    git('add', 'replay.js')
    git('commit', '-qm', 'Include the first turn')
    await until(/^git.changed$/m)
    session.append(agent('Replay now includes the first turn. The test passes.') + event('task_complete'))
    await until(/turn.finished\nactive 0/m)
    if (show) await closed
    assert.doesNotMatch(out, /SCRIPT ERROR|ERROR:/)
  } catch (error) {
    // Closing the demo's window or pressing Ctrl+C early is not a failure.
    if (!show || !(stopped || viewer?.exitCode === 0) || !error.message.startsWith(view + ': missing ')) throw error
  } finally {
    process.off('SIGINT', stop)
    process.off('SIGTERM', stop)
    if (viewer) stop()
    try { await closed } finally { cleanup.forEach(fn => fn()) }
  }
}

for (const view of args.length ? args : show ? ['plane'] : views) {
  await run(view)
  if (!show) console.log(view + ' passed')
}
