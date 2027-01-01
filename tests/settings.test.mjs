// The settings screen in the packaged viewer, and what comes back after a restart.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { chmodSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot } from './app.js'
import { assertPrivate, installForTest } from './godot.js'
import { slashes } from '../app/scripts/runtime.mjs'

test('settings work in every view, last for all projects and survive a damaged file', { timeout: 90000 }, t => {
  const { home, project, env } = storyHome(t), app = join(home, 'app'), folder = join(home, '.peekpal/skills'), file = join(folder, 'settings.json')
  installForTest(app, env)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const launch = (step, workspace = project, ...more) => {
    const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'settings_test.gd'), '--',
      ...fixtureArgs(env), '--project=' + slashes(workspace), '--view=plane', '--step=' + step, ...more], { env, encoding: 'utf8', timeout: 30000 })
    assert.equal(status, 0, stdout + stderr)
    assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
    return stdout.match(/^(start|end|not saved|fixed|language|voice).*$/gm).join(' · ')
  }
  const fresh = 'start 40 100 100 false zone ', changed = '60 80 90 false city Montreal, Canada'
  assert.equal(launch('read'), fresh)
  assert.throws(() => readdirSync(folder), 'nothing is saved without a change')
  assert.equal(launch('use'), fresh + ' · end ' + changed)
  assert.deepEqual(JSON.parse(readFileSync(file)), { version: 1, main: 60, music: 80, effects: 90, muted: false, play_voice: true, home: 'city', city: 'Montreal, Canada', messages: 'on', labels: false, events: true, headline_language: 'zh' })
  assertPrivate(env, file)
  const other = join(home, 'elsewhere')
  mkdirSync(other)
  assert.equal(launch('read', other), 'start ' + changed)
  assert.match(launch('language', other), /language zh$/)
  // What the launch asks for wins, and the screen shows that.
  assert.match(launch('fixed', project, '--messages=on'), /fixed true true true true true false$/)
  assert.match(launch('fixed', project, '--messages=off'), /fixed false false true true false false$/)
  // Old Automatic settings can retain a city that the user deselected.
  writeFileSync(file, '{"version":1,"home":"auto","city":"Montreal, Canada"}')
  assert.equal(launch('read'), fresh + 'Montreal, Canada')
  // In 4.2.0 a Mac voice that was turned off and on again could still be silent. It must not start to read after an update.
  for (const muted of [false, true]) {
    writeFileSync(file, JSON.stringify({ version: 1, voice_muted: muted }))
    assert.match(launch('voice'), /voice off$/)
    assert.deepEqual(JSON.parse(readFileSync(file)), { version: 1, voice_muted: muted })
  }
  writeFileSync(file, '{"version":1,"voice_muted":true,"play_voice":true}')
  assert.match(launch('voice'), /voice on$/)
  writeFileSync(file, '{"version":1,"speaker":"qwen","qwen_fast":"true"}')
  assert.match(launch('fast'), /voice fast on$/)
  assert.equal(JSON.parse(readFileSync(file)).qwen_fast, true)
  assert.match(launch('restore-fast', other), /voice fast reset$/)
  assert.deepEqual(JSON.parse(readFileSync(file)), { version: 1 })
  // Existing CosyVoice users keep both explicit Shanghai and the old implicit Mandarin choice.
  for (const dialect of ['shanghai', undefined]) {
    writeFileSync(file, JSON.stringify({version:1, speaker:'cosyvoice3', cosyvoice3_zh:dialect}))
    assert.ok(launch('dialect').endsWith('voice cosyvoice ' + (dialect || 'mandarin')))
  }
  // Each bad value falls back alone.
  writeFileSync(file, '{"version":1,"main":"loud","music":30,"effects":900,"muted":3,"home":"city","city":"Atlantis","headline_language":"klingon","later":true}')
  assert.match(launch('language'), /language auto$/)
  assert.equal(launch('read'), 'start 40 30 100 false city ')
  writeFileSync(file, '{broken')
  assert.equal(launch('read'), fresh)
  assert.equal(launch('reset'), fresh + ' · end 40 100 100 false zone ')
  assert.deepEqual(JSON.parse(readFileSync(file)), { version: 1 })
  // A folder open to others is not trusted, so nothing is written there.
  if (process.platform !== 'win32') {
    chmodSync(folder, 0o755)
    assert.equal(launch('unsaved'), fresh + ' · not saved')
    assert.deepEqual(JSON.parse(readFileSync(file)), { version: 1 })
  }
})
