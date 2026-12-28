// Run Godot checks side by side on one installed copy of the app. Each gets its own home, so no check sees another's settings.
import assert from 'node:assert/strict'
import { execFileSync, spawn } from 'node:child_process'
import { once } from 'node:events'
import { join } from 'node:path'
import { godot, install } from './app.js'
import { storyHome } from './story-home.js'

export function installed(t) {
  const { home, env } = storyHome(t), app = join(home, 'app')
  install(app)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  return async (t, options, ...args) => {
    const { project, env } = storyHome(t)
    const child = spawn(godot, ['--headless', '--path', app, ...options, '--', '--project=' + project, ...args], { env, timeout: 60000, killSignal: 'SIGKILL' })
    let output = ''
    for (const stream of [child.stdout, child.stderr]) stream.setEncoding('utf8').on('data', text => { output += text })
    const [status] = await once(child, 'close')
    assert.equal(status, 0, output)
    assert.doesNotMatch(output, /SCRIPT ERROR|ERROR:/)
    return output
  }
}
