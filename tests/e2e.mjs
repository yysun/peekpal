// Run the distributed viewer on fresh session logs and a real Git commit per view.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawn } from 'node:child_process'
import { once } from 'node:events'
import { writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { godot, install } from './app.js'
import { storyHome, fixtureArgs } from './story-home.js'
import { equip, slashes } from '../app/scripts/runtime.mjs'

for (const view of ['plane', 'voyage', 'kart', 'live-type']) {
  test(view + ' handles a failed command, retry, commit and completion', { timeout: 90000 }, async t => {
    const cleanup = []
    const { home, project, env, chat, user, agent, event } = storyHome({ after: fn => cleanup.push(fn) })
    const app = join(home, 'app')
    const git = (...args) => execFileSync('git', ['-c', 'user.name=Demo', '-c', 'user.email=demo@localhost', ...args], { cwd: project, env })
    let viewer, closed, output = ''
    t.after(async () => {
      if (viewer?.exitCode === null) viewer.kill('SIGKILL')
      try { await closed } finally { cleanup.forEach(fn => fn()) }
    })
    install(app)
    Object.assign(env, equip(app))
    for (const name of ['CODEX_HOME', 'CLAUDE_CONFIG_DIR']) env[name] = slashes(env[name])
    execFileSync(godot, ['--headless', '--path', app, '--import'], { env, timeout: 60000, stdio: 'pipe' })
    git('init', '-q')
    git('commit', '--allow-empty', '-qm', 'Start')
    const session = chat(user('Fix the failing replay test.'))
    viewer = spawn(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'e2e.gd'),
      '--', ...fixtureArgs(env), '--project=' + slashes(project), '--view=' + view], { env, timeout: 45000, killSignal: 'SIGKILL' })
    closed = once(viewer, 'close')
    for (const stream of [viewer.stdout, viewer.stderr]) stream.on('data', chunk => { output += chunk })
    async function until(pattern) {
      const end = Date.now() + 15000
      while (!pattern.test(output)) {
        assert.ok(viewer.exitCode === null && viewer.signalCode === null && Date.now() < end,
          view + ' missing ' + pattern + '\n' + output)
        await wait(50)
      }
    }
    await until(/^active 1$/m)
    assert.match(output, new RegExp('^view ' + view + '$', 'm'))
    assert.match(output, /^narrator off$/m)
    assert.match(output, /^watching 1$/m)
    const command = (id, exit_code) => event('item_completed', { item: { id, type: 'CommandExecution', command: 'npm test', exit_code } })
    session.append(agent('Checking why replay skips the first turn.') + command('check', 1))
    await until(/^tool\.finished failed$/m)
    session.append(agent('Including the first turn and rerunning the test.') + command('retry', 0))
    await until(/tool\.finished failed[\s\S]*^tool\.finished$/m)
    writeFileSync(join(project, 'replay.js'), '// Include the first turn.\n')
    git('add', 'replay.js')
    git('commit', '-qm', 'Include the first turn')
    await until(/^commit observed$/m)
    session.append(agent('Replay now includes the first turn. The test passes.') + event('task_complete'))
    const [code, signal] = await closed
    assert.equal(code, 0, (signal ?? '') + '\n' + output)
    assert.match(output, /turn\.finished\r?\nactive 0/)
    assert.match(output, /^view completed$/m)
    assert.doesNotMatch(output, /SCRIPT ERROR|ERROR:/)
  })
}
