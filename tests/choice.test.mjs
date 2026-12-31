// The model and the view picked in their menus survive a restart. They apply in every project.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { mkdirSync, readdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot } from './app.js'
import { assertPrivate, installForTest } from './godot.js'
import { slashes } from '../app/scripts/runtime.mjs'

test('the last model picked comes back after a restart', { timeout: 90000 }, t => {
  const { home, project, env } = storyHome(t), app = join(home, 'app'), folder = join(home, '.peekpal/skills')
  installForTest(app, env)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const both = 'gemma4:e4b,other:1b'
  const launch = (args, workspace = project) => {
    const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'choice_test.gd'), '--',
      ...fixtureArgs(env), '--project=' + slashes(workspace), ...args], { env, encoding: 'utf8', timeout: 15000 })
    assert.equal(status, 0, stdout + stderr)
    assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
    return stdout.match(/^(started|message|picked|matrix) .*$/gm).join(' · ')
  }
  assert.equal(launch(['--has=' + both]), 'started none')
  assert.throws(() => readdirSync(folder), 'nothing is saved without a pick')
  assert.equal(launch(['--has=' + both, '--pick=other:1b']), 'started none · picked other:1b menu other:1b')
  const [file] = readdirSync(folder)
  assertPrivate(env, join(folder, file))
  assert.equal(launch(['--has=' + both]), 'started other:1b')
  assert.equal(launch(['--has=' + both, '--matrix=on']), 'started other:1b · matrix passed')
  // An explicit --ollama asks for the default, for that window only.
  assert.equal(launch(['--has=' + both, '--ollama=on']), 'started gemma4:e4b')
  // A failed preload leaves the selection available for a later retry.
  assert.equal(launch(['--has=']), 'started other:1b')
  assert.equal(launch(['--has=gemma4:e4b']), 'started other:1b')
  assert.equal(launch(['--has=', '--later=' + both]), 'started other:1b · message sent')
  assert.equal(launch(['--has=', '--later=gemma4:e4b']), 'started other:1b · message skipped')
  assert.equal(launch(['--has=' + both, '--later=' + both, '--remote=on']), 'started other:1b · message skipped')
  const other = join(home, 'elsewhere')
  mkdirSync(other)
  assert.equal(launch(['--has=' + both], other), 'started other:1b')
  assert.equal(launch(['--has=' + both]), 'started other:1b')
  // Both menus use the same project selection. Remote models never become choices.
  assert.equal(launch(['--settings=on', '--has=' + both, '--pick=Agent messages']), 'started other:1b · picked none menu Agent messages')
  assert.equal(launch(['--has=' + both], other), 'started none')
  assert.equal(launch(['--settings=on', '--has=' + both, '--remote=on', '--pick=gemma4:e4b']), 'started none · picked none menu Agent messages')
  assert.equal(launch(['--settings=on', '--has=' + both, '--pick=gemma4:e4b']), 'started none · picked gemma4:e4b menu gemma4:e4b')
  assert.equal(launch(['--has=']), 'started gemma4:e4b')
  // Turning it off during validation cancels the preload.
  assert.equal(launch(['--has=' + both, '--early=off']), 'started none')
  assert.equal(launch(['--has=' + both]), 'started none')
  assert.equal(launch(['--has=', '--later=' + both]), 'started none · message skipped')
  writeFileSync(join(folder, file), '{broken')
  assert.equal(launch(['--has=' + both]), 'started none')
})

test('the view last picked in the menu opens after a restart', { timeout: 60000 }, t => {
  const { home, project, env } = storyHome(t), app = join(home, 'app'), folder = join(home, '.peekpal/skills')
  installForTest(app, env)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const launch = (args, workspace = project) => {
    const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'choice_test.gd'), '--',
      ...fixtureArgs(env), '--project=' + slashes(workspace), ...args], { env, encoding: 'utf8', timeout: 15000 })
    assert.equal(status, 0, stdout + stderr)
    assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
    return [...stdout.matchAll(/^view (.*)$/gm)].map(([, view]) => view).join(' ')
  }
  assert.equal(launch(['--view=']), 'plane')
  assert.throws(() => readdirSync(folder), 'nothing is saved without a pick')
  assert.equal(launch(['--view=', '--show=voyage']), 'plane voyage')
  const [file] = readdirSync(folder)
  assertPrivate(env, join(folder, file))
  assert.equal(launch([]), 'voyage')
  // A view asked for by name is for that window only.
  assert.equal(launch(['--view=kart']), 'kart')
  assert.equal(launch(['--view=']), 'voyage')
  const other = join(home, 'elsewhere')
  mkdirSync(other)
  assert.equal(launch([], other), 'voyage')
  writeFileSync(join(folder, file), '{"version":1,"view":"gone"}')
  assert.equal(launch([]), 'plane')
})

test('the first plane has the color of the agent that worked last', { timeout: 60000 }, t => {
  const { home, project, env } = storyHome(t), app = join(home, 'app')
  installForTest(app, env)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const launch = (args, workspace = project) => {
    const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'choice_test.gd'), '--',
      ...fixtureArgs(env), '--project=' + slashes(workspace), '--view=plane', ...args], { env, encoding: 'utf8', timeout: 15000 })
    assert.equal(status, 0, stdout + stderr)
    assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
    return [...stdout.matchAll(/^(?:first|lead) (.*)$/gm)].map(([, agent]) => agent).join(' ')
  }
  assert.equal(launch(['--works=claude']), 'codex')
  assert.equal(launch([]), 'claude')
  assert.equal(launch(['--works=codex']), 'claude')
  assert.equal(launch([]), 'codex')
  assert.equal(launch(['--says=claude']), 'codex codex')
  assert.equal(launch([]), 'codex')
  assert.equal(launch(['--works=claude', '--says=codex']), 'codex codex')
  assert.equal(launch([]), 'claude')
  launch(['--works=claude'])
  // Another project has its own.
  const other = join(home, 'elsewhere')
  mkdirSync(other)
  assert.equal(launch([], other), 'codex')
  const folder = join(home, '.peekpal/skills')
  for (const file of readdirSync(folder)) if (file.startsWith('agent-')) writeFileSync(join(folder, file), '{"version":1,"agent":"gone"}')
  assert.equal(launch([]), 'codex')
})
