// A minimized window must stop drawing while the host goes on. This needs a real window, so npm test leaves it out.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot, install } from './app.js'

test('a minimized window draws nothing and comes back', { timeout: 60000, skip: process.platform !== 'darwin' }, t => {
  const { home, project, env, chat, user } = storyHome(t), app = join(home, 'app')
  install(app)
  const config = join(app, 'project.godot')
  writeFileSync(config, readFileSync(config, 'utf8').replace('[display]', '[display]\nwindow/size/no_focus=true'))
  chat(user('test'))
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe', timeout: 30000 })
  const { status, stdout, stderr } = spawnSync(godot, ['--path', app, '--script', join(import.meta.dirname, 'minimize_test.gd'), '--',
    ...fixtureArgs(env), '--project=' + project], { env, encoding: 'utf8', timeout: 40000 })
  t.diagnostic(stdout.match(/^draws .*$/gm)?.join(' · ') ?? 'no draws reported')
  assert.equal(status, 0, stdout + stderr)
  assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
})
