// The model picked in the menu survives a restart, for this project only.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { mkdirSync, readdirSync, statSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome } from './story-home.js'
import { godot, install } from './skill.js'

test('the last model picked comes back after a restart', { timeout: 90000 }, t => {
  const { home, project, env } = storyHome(t), app = join(home, 'app'), folder = join(home, '.peekpal/skills')
  install(app)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const both = 'gemma4:e4b,other:1b'
  const launch = (args, workspace = project) => {
    const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'choice_test.gd'), '--',
      '--project=' + workspace, ...args], { env, encoding: 'utf8', timeout: 15000 })
    assert.equal(status, 0, stdout + stderr)
    assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
    return stdout.match(/^(started|message|picked) .*$/gm).join(' · ')
  }
  assert.equal(launch(['--has=' + both]), 'started none')
  assert.throws(() => readdirSync(folder), 'nothing is saved without a pick')
  assert.equal(launch(['--has=' + both, '--pick=other:1b']), 'started none · picked other:1b menu other:1b')
  const [file] = readdirSync(folder)
  assert.equal(statSync(join(folder, file)).mode & 0o777, 0o600)
  assert.equal(launch(['--has=' + both]), 'started other:1b')
  // An explicit --ollama asks for the default, for that window only.
  assert.equal(launch(['--has=' + both, '--ollama=on']), 'started gemma4:e4b')
  // Ollama can be stopped, or the model gone or no longer local. The choice waits.
  assert.equal(launch(['--has=']), 'started none')
  assert.equal(launch(['--has=gemma4:e4b']), 'started none')
  // The next message looks again.
  assert.equal(launch(['--has=', '--later=' + both]), 'started none · message other:1b')
  assert.equal(launch(['--has=', '--later=gemma4:e4b']), 'started none · message none')
  assert.equal(launch(['--has=' + both, '--remote=on']), 'started none')
  const other = join(home, 'elsewhere')
  mkdirSync(other)
  assert.equal(launch(['--has=' + both], other), 'started none')
  assert.equal(launch(['--has=' + both]), 'started other:1b')
  // Turning it off is a choice too, even while the launch still looks for the model.
  assert.equal(launch(['--has=' + both, '--early=off']), 'started none')
  assert.equal(launch(['--has=' + both]), 'started none')
  assert.equal(launch(['--has=', '--later=' + both]), 'started none · message none')
  writeFileSync(join(folder, file), '{broken')
  assert.equal(launch(['--has=' + both]), 'started none')
})
