// The skill ships as the folder it is, so it has to stand alone.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { accessSync, constants, cpSync, lstatSync, mkdirSync, readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome } from './story-home.js'
import { godot, install, local, source } from './skill.js'

test('the folder holds everything it needs and nothing local', () => {
  for (const file of ['SKILL.md', 'agents/openai.yaml', 'project.godot', 'main.tscn', 'common/local-update.md', 'common/rates.json',
    ...['plane', 'voyage', 'kart', 'live-type'].map(view => view + '/main.gd')]) assert.ok(readFileSync(join(source, file)).length, file)
  for (const file of ['live.sh', 'runtime.sh']) accessSync(join(source, file), constants.X_OK)
  for (const file of readdirSync(source, { recursive: true })) {
    if (local.test(file)) continue
    assert.ok(!lstatSync(join(source, file)).isSymbolicLink(), 'link: ' + file)
    assert.doesNotMatch(file, /node_modules|\.jsonl$/)
    // A resource path outside the folder would only work in this repository.
    if (/\.(gd|sh|tscn|gdshader|gdshaderinc)$/.test(file)) assert.doesNotMatch(readFileSync(join(source, file), 'utf8'), /\.\.\/|res:\/\/\.\./, file)
  }
})

test('the command line finds the skill through the project link', () => {
  assert.equal(readFileSync(join(import.meta.dirname, '../.agents/skills/peekpal/SKILL.md'), 'utf8'), readFileSync(join(source, 'SKILL.md'), 'utf8'))
})

test('every view opens, and the plane flies its stunts under a steady camera', { timeout: 90000 }, t => {
  const { home, project, env } = storyHome(t), app = join(home, 'app')
  install(app)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const run = (...args) => {
    const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, ...args], { env, encoding: 'utf8', timeout: 30000 })
    assert.equal(status, 0, stdout + stderr)
    assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
    return stdout
  }
  for (const view of ['plane', 'voyage', 'kart', 'live-type'])
    assert.match(run('--quit-after', '5', '--', '--project=' + project, '--view=' + view), new RegExp(`^view ${view}$`, 'm'))
  assert.match(run('--script', join(import.meta.dirname, 'motion_test.gd'), '--', '--project=' + project), /inside camera: true/)
})
