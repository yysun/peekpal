// Run Godot checks side by side on one installed copy of the app. Each gets its own home, so no check sees another's settings.
import { appendFileSync, statSync } from 'node:fs'
import { equip, slashes } from '../app/scripts/runtime.mjs'
import assert from 'node:assert/strict'
import { execFileSync, spawn } from 'node:child_process'
import { once } from 'node:events'
import { join } from 'node:path'
import { godot, install } from './app.js'
import { storyHome, fixtureArgs } from './story-home.js'

// Don't rotate the live viewer's log when several headless tests run at once.
export function installForTest(app, env) {
  install(app)
  if (process.platform === 'win32')
    appendFileSync(join(app, 'project.godot'), '\n[debug]\nfile_logging/enable_file_logging=false\n')
  if (env) configureHome(app, env)
}

// Use the launcher's scanner and path conventions even for a shared install.
export function configureHome(app, env) {
  if (process.platform !== 'win32') return
  Object.assign(env, equip(app))
  for (const key of ['HOME', 'CODEX_HOME', 'CLAUDE_CONFIG_DIR']) if (env[key]) env[key] = slashes(env[key])
  env.USERPROFILE = env.HOME
}

// Check ownership and ACLs on Windows, where mode bits don't describe privacy.
export function assertPrivate(env, path) {
  const stat = statSync(path)
  if (process.platform === 'win32') {
    execFileSync(env.PEEKPAL_INVENTORY, [stat.isDirectory() ? 'directory' : 'file', Buffer.from(slashes(path)).toString('base64')], { env, windowsHide: true })
  } else assert.equal(stat.mode & 0o777, stat.isDirectory() ? 0o700 : 0o600)
}

// Only tests that leave the app tree unchanged can share this import. Direct
// node --test runs still work without a parent runner or an existing cache.
export function prepareApp(home, env) {
  const app = join(home, 'app')
  installForTest(app, env)
  execFileSync(godot, ['--headless', '--path', app, '--import'], {
    env, stdio: 'pipe', timeout: 90000, killSignal: 'SIGKILL'
  })
  return app
}

export function importedApp(home, env) {
  const app = process.env.PEEKPAL_TEST_IMPORTED_APP
  if (!app) return prepareApp(home, env)
  configureHome(app, env)
  return app
}

export function installed(t) {
  const { home, env } = storyHome(t)
  const app = importedApp(home, env)
  return async (t, options, ...args) => {
    const { project, env } = storyHome(t)
    configureHome(app, env)
    const child = spawn(godot, ['--headless', '--path', app, ...options, '--', ...fixtureArgs(env), '--project=' + slashes(project), ...args], { env, timeout: 60000, killSignal: 'SIGKILL' })
    let output = ''
    for (const stream of [child.stdout, child.stderr]) stream.setEncoding('utf8').on('data', text => { output += text })
    const [status] = await once(child, 'close')
    assert.equal(status, 0, output)
    assert.doesNotMatch(output, /SCRIPT ERROR|ERROR:/)
    return output
  }
}
