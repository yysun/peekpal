// Interactive two-story Plane demo on a disposable project.
import assert from 'node:assert/strict'
import { execFileSync, spawn } from 'node:child_process'
import { once } from 'node:events'
import { copyFileSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { godot, install } from './skill.js'
import { storyHome } from './story-home.js'
import { equip, slashes } from '../skills/peekpal/scripts/runtime.mjs'

// Replay the eight operations from the original Godot E2E through the real session reader.
function sampleStories({ project, claudeChat, claudeUser, claudeRow, claudeSays }) {
  const session = claudeChat(claudeUser('Earlier work') + claudeSays('Done'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const steps = [
    ['Grep', 1840], ['Read'], ['Read'], ['Edit', 620],
    ['Bash', 0, true], ['Edit', 2310], ['Bash'], ['Agent']
  ]
  return async until => {
    await wait(4500)
    session.append(claudeUser('Finish colours and replay'))
    await until(/^active 1$/m)
    for (const [i, [name, thinking = 0, failed = false]] of steps.entries()) {
      const id = 'tool-' + i
      await wait(1000)
      session.append(claudeRow('assistant', [{ type: 'tool_use', id, name, input: {} }], {}, {
        id: 'reply-' + i, model: 'claude-opus-5-6', stop_reason: 'tool_use',
        usage: { input_tokens: 40, cache_read_input_tokens: 95000, output_tokens: thinking + 300,
          output_tokens_details: { thinking_tokens: thinking } }
      }))
      await wait(name === 'Bash' ? 2000 : 1000)
      session.append(claudeRow('user', [{ type: 'tool_result', tool_use_id: id, is_error: failed, content: 'sample' }]))
    }
    await until(/tool.finished failed[\s\S]*tool.finished/)
    await wait(1000)
    session.append(claudeSays('Colours and replay are ready.'))
  }
}

async function run() {
  const cleanup = []
  const fixture = storyHome({ after: fn => cleanup.push(fn) })
  const { home, project, env } = fixture
  const app = join(home, 'skill'), log = join(home, 'viewer.log')
  const git = (...args) => execFileSync('git', ['-c', 'user.name=Demo', '-c', 'user.email=demo@localhost', ...args], { cwd: project, env })
  let viewer, closed, stopped = false
  const output = () => { try { return readFileSync(log, 'utf8') } catch { return '' } }
  const stop = () => { stopped = true; viewer.kill() }
  try {
    install(app)
    copyFileSync(join(import.meta.dirname, 'demo.gd'), join(app, 'demo.gd'))
    const scene = join(app, 'main.tscn')
    writeFileSync(scene, readFileSync(scene, 'utf8').replace('common/host.gd', 'demo.gd'))
    Object.assign(env, equip(app))
    for (const name of ['CODEX_HOME', 'CLAUDE_CONFIG_DIR']) env[name] = slashes(env[name])
    execFileSync(godot, ['--headless', '--path', app, '--import'], { env, timeout: 60000 })
    git('init', '-q')
    git('commit', '--allow-empty', '-qm', 'Start')
    const play = sampleStories(fixture)
    viewer = spawn(godot, ['--path', app, '--log-file', log,
      '--', '--project=' + slashes(project), '--view=plane'], { env })
    closed = once(viewer, 'close')
    process.once('SIGINT', stop)
    process.once('SIGTERM', stop)
    for (const stream of [viewer.stdout, viewer.stderr]) stream.on('data', data => process.stdout.write(data))
    async function until(pattern) {
      const end = Date.now() + 15000
      while (!pattern.test(output())) {
        assert.ok(viewer.exitCode === null && viewer.signalCode === null && Date.now() < end, 'Demo missing ' + pattern + '\n' + output())
        await wait(50)
      }
    }
    await until(/Agents at work · 看得见[\s\S]*floating headline/)
    await play(until)
    await until(/turn.finished[\s\S]*Follow it at a glance[\s\S]*floating headline/)
    writeFileSync(join(project, 'replay.js'), '// Colours and replay are ready.\n')
    git('add', 'replay.js')
    git('commit', '-qm', 'Replay')
    await until(/^git.changed$/m)
    assert.equal(output().match(/^tool\.finished/gm)?.length, 8)
    await closed
    assert.doesNotMatch(output(), /SCRIPT ERROR|ERROR:/)
  } catch (error) {
    // Closing the demo's window or pressing Ctrl+C early is not a failure.
    if (!(stopped || viewer?.exitCode === 0) || !error.message.startsWith('Demo missing ')) throw error
  } finally {
    process.off('SIGINT', stop)
    process.off('SIGTERM', stop)
    if (viewer) stop()
    try { await closed } finally { cleanup.forEach(fn => fn()) }
  }
}

await run()
