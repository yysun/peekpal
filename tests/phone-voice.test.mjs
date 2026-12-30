// Headlines read on a paired iPhone. Both ends run here, headless and without Wi-Fi.
import test from 'node:test'
import assert from 'node:assert/strict'
import { copyFileSync, cpSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { spawnSync } from 'node:child_process'
import { createServer } from 'node:net'
import { join } from 'node:path'
import { install, godot } from './app.js'
import { storyHome, fixtureArgs } from './story-home.js'
import { standIn } from './stand-in-voice.js'

const phone = join(import.meta.dirname, '../experiments/iphone')

for (const mode of ['background', 'current', 'legacy']) test(mode === 'background' ? 'a paired phone automatically listens across repeated exits unless disabled or muted' : mode === 'legacy' ? 'an older phone build gets headlines and no voice' : 'the iPhone reads what it shows, and stops with the Mac', { skip: process.platform !== 'darwin' }, async t => {
  const { home, env } = storyHome(t), app = join(home, 'app')
  install(app); standIn(home)
  copyFileSync(join(phone, 'phone.gd'), join(app, 'phone.gd'))
  cpSync(join(phone, 'fonts'), join(app, 'fonts'), { recursive: true })
  if (mode === 'background') {
    mkdirSync(join(app, 'listening'))
    for (const name of ['message', 'commit', ...readdirSync(join(app, 'plane')).filter(f => f.endsWith('.ogg')).map(f => f.slice(0, -4))]) writeFileSync(join(app, 'listening', name + '.m4a'), name)
  }
  if (mode === 'legacy') writeFileSync(join(app, 'phone.gd'), readFileSync(join(app, 'phone.gd'), 'utf8').replace('Link.LOCAL_PATH', 'Link.AUDIO_PATH'))
  copyFileSync(join(import.meta.dirname, 'phone_voice_test.gd'), join(app, 'check.gd'))
  const port = await new Promise(done => { const free = createServer().listen(0, '127.0.0.1', () => { const { port } = free.address(); free.close(() => done(port)) }) })
  writeFileSync(join(app, 'common/iphone/link.gd'), readFileSync(join(app, 'common/iphone/link.gd'), 'utf8').replace('47631', port))
  const imported = spawnSync(godot, ['--headless', '--path', app, '--import'], { env, encoding: 'utf8', timeout: 60000 })
  assert.equal(imported.status, 0, imported.stderr)
  const run = spawnSync(godot, ['--headless', '--path', app, '--script', 'check.gd', '--', ...fixtureArgs(env)], { env: { ...env, TEST_UID: String(process.getuid()), PHONE_MODE: mode }, encoding: 'utf8', timeout: 120000 })
  assert.equal(run.status, 0, run.stdout + run.stderr)
  assert.doesNotMatch(run.stderr, /SCRIPT ERROR/)
  t.diagnostic(run.stdout.split('\n').filter(line => /after|Waiting/.test(line)).join(' · '))
})
