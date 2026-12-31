// The settings panel on the iPhone, headless.
import test from 'node:test'
import assert from 'node:assert/strict'
import { copyFileSync, cpSync } from 'node:fs'
import { spawnSync } from 'node:child_process'
import { join } from 'node:path'
import { installForTest } from './godot.js'
import { godot } from './app.js'
import { storyHome } from './story-home.js'

const phone = join(import.meta.dirname, '../experiments/iphone')

test('the iPhone sets its own sound and manages its Mac', { skip: !['darwin','win32'].includes(process.platform) }, t => {
  const { home, env } = storyHome(t), app = join(home, 'app')
  env.APPDATA = home
  installForTest(app, env)
  copyFileSync(join(phone, 'phone.gd'), join(app, 'phone.gd'))
  cpSync(join(phone, 'fonts'), join(app, 'fonts'), { recursive: true })
  copyFileSync(join(import.meta.dirname, 'phone_settings_test.gd'), join(app, 'check.gd'))
  const imported = spawnSync(godot, ['--headless', '--path', app, '--import'], { env, encoding: 'utf8', timeout: 60000 })
  assert.equal(imported.status, 0, imported.stderr)
  const run = spawnSync(godot, ['--headless', '--path', app, '--script', 'check.gd'], { env, encoding: 'utf8', timeout: 100000 })
  assert.equal(run.status, 0, run.stdout + run.stderr)
  assert.doesNotMatch(run.stderr, /SCRIPT ERROR/)
})
