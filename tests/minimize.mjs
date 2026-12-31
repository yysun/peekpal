// A minimized window must stop drawing while the host goes on. This needs a real window, so npm test leaves it out.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot, install } from './app.js'
import { windowId } from '../app/scripts/runtime.mjs'

test('the viewer stops drawing while minimized and remembers its state across restarts', { timeout: 90000, skip: process.platform !== 'darwin' }, t => {
  const { home, project, env, chat, user } = storyHome(t), app = join(home, 'app')
  install(app)
  const config = join(app, 'project.godot')
  writeFileSync(config, readFileSync(config, 'utf8').replace('[display]', '[display]\nwindow/size/no_focus=true'))
  chat(user('test'))
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe', timeout: 30000 })
  const other = join(home, 'other')
  mkdirSync(join(other, 'sessions'), { recursive: true })
  for (const step of ['minimize', 'independent', 'restore', 'views']) {
    const profile = step === 'independent' ? { ...env, CODEX_HOME: other } : env
    const id = windowId(project, profile.CODEX_HOME, profile.CLAUDE_CONFIG_DIR)
    const { status, stdout, stderr } = spawnSync(godot, ['--path', app, '--script', join(import.meta.dirname, 'minimize_test.gd'), '--',
      ...fixtureArgs(profile), '--project=' + project, '--step=' + step, '--window-id=' + id], {
      env: profile, encoding: 'utf8', timeout: 40000, killSignal: 'SIGKILL' })
    t.diagnostic(stdout.match(/^draws .*$/gm)?.join(' · ') ?? 'no draws reported')
    assert.match(stdout, /^startup workspace\r?$[\s\S]*^startup graphics\r?$[\s\S]*^view /m)
    // macOS may deliver the first frame before the Dock animation suspends drawing.
    // The scene test separately requires zero draws after minimization and a usable restore.
    if (step === 'restore') assert.match(stdout, /^startup (minimized|ready)\r?$[\s\S]*^draws reopened minimized 0\r?$/m)
    else assert.match(stdout, /^startup ready\r?$/m)
    assert.equal(status, 0, step + '\n' + stdout + stderr)
    assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
    if (step === 'restore') assert.equal((stdout + stderr).match(/Could not save the window state/g)?.length, 1)
  }
})
