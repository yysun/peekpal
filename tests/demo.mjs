// Interactive two-story Plane demo on a disposable project.
import assert from 'node:assert/strict'
import { execFileSync, spawn } from 'node:child_process'
import { once } from 'node:events'
import { copyFileSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { godot, install } from './app.js'
import { storyHome, fixtureArgs } from './story-home.js'
import { equip, slashes } from '../app/scripts/runtime.mjs'

// Replay the eight operations from the original Godot E2E through the real session reader.
function sampleStories({ project, claudeChat, claudeUser, claudeRow, claudeSays }) {
  const session = claudeChat(claudeUser('Earlier work') + claudeSays('Done'), project.replace(/[^a-zA-Z0-9]/g, '-'))
  const steps = [
    ['Grep', 1840], ['Read'], ['Read'], ['Edit', 620],
    ['Bash', 0, true], ['Edit', 2310], ['Bash'], ['Agent']
  ]
  return async until => {
    await until(/^Demo start$/m)
    session.append(claudeUser('Finish colours and replay'))

    for (const [i, [name, thinking = 0, failed = false]] of steps.entries()) {
      const id = 'tool-' + i
      await wait(210)
      session.append(claudeRow('assistant', [{ type: 'tool_use', id, name, input: {} }], {}, {
        id: 'reply-' + i, model: 'claude-opus-5-6', stop_reason: 'tool_use',
        usage: { input_tokens: 40, cache_read_input_tokens: 95000, output_tokens: thinking + 300,
          output_tokens_details: { thinking_tokens: thinking } }
      }))
      await wait(name === 'Bash' ? 500 : 200)
      session.append(claudeRow('user', [{ type: 'tool_result', tool_use_id: id, is_error: failed, content: 'sample' }]))
      if (failed) await wait(700)
    }
    await wait(250)
    session.append(claudeSays('Colours and replay are ready.'))
  }
}

// Give the viewer a real Git diff for the sample replay and colour changes.
function writeReplays(project, updated) {
  const colours = ['orange', 'blue', 'mint', 'pink', 'gold', 'violet']
  for (const [i, colour] of colours.entries()) {
    const frames = Array.from({ length: updated ? 18 + i : 5 + i }, (_, tick) =>
      JSON.stringify({ tick, colour: updated ? colour : 'grey' }))
    writeFileSync(join(project, `replay-${i}.jsonl`), frames.join('\n') + '\n')
  }
}

async function run() {
  const cleanup = []
  const fixture = storyHome({ after: fn => cleanup.push(fn) })
  const { home, project, env } = fixture
  const app = join(home, 'app'), log = join(home, 'viewer.log')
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
    writeReplays(project, false)
    git('add', 'replay-*.jsonl')
    git('commit', '-qm', 'Start')
    const play = sampleStories(fixture)
    viewer = spawn(godot, ['--path', app, '--log-file', log,
      '--', ...fixtureArgs(env), '--project=' + slashes(project), '--view=plane'], { env })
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
    writeReplays(project, true)
    git('commit', '-qm', 'Colour the replay frames', '--', 'replay-*.jsonl')
    const [code] = await closed
    assert.equal(code, 0, output())
    if (!output().includes('Demo end')) return // Window closed early.
    assert.match(output(), /tool\.finished failed[\s\S]*tool\.finished/)
    assert.match(output(), /turn.finished[\s\S]*It works\. Committed! · 成功啦！[\s\S]*floating headline/)
    assert.match(output(), /git\.changed[\s\S]*It works\. Committed! · 成功啦！/)
    assert.match(output(), /git\.changed[\s\S]*Commit celebration[\s\S]*completed loop/)
    assert.equal(output().match(/^tool\.finished/gm)?.length, 8)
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
