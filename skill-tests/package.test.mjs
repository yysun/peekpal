// The skill ships as the folder it is, so it has to stand alone.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { cpSync, lstatSync, mkdirSync, readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome } from './story-home.js'
import { godot, install, local, source } from './skill.js'

test('the folder holds everything it needs and nothing local', () => {
  for (const file of ['SKILL.md', 'scripts/live.mjs', 'scripts/runtime.mjs', 'agents/openai.yaml', 'project.godot', 'main.tscn', 'common/local-update.md', 'common/rates.json',
    ...['plane', 'voyage', 'kart', 'live-type'].map(view => view + '/main.gd')]) assert.ok(readFileSync(join(source, file)).length, file)
  for (const file of readdirSync(source, { recursive: true })) {
    if (local.test(file)) continue
    assert.ok(!lstatSync(join(source, file)).isSymbolicLink(), 'link: ' + file)
    assert.doesNotMatch(file, /node_modules|\.jsonl$/)
    // A resource path outside the folder would only work in this repository.
    if (/\.(gd|mjs|tscn|gdshader|gdshaderinc)$/.test(file)) assert.doesNotMatch(readFileSync(join(source, file), 'utf8'), /\.\.\/|res:\/\/\.\./, file)
  }
})

test('the command line finds the skill through the project link', () => {
  assert.equal(readFileSync(join(import.meta.dirname, '../.agents/skills/peekpal/SKILL.md'), 'utf8'), readFileSync(join(source, 'SKILL.md'), 'utf8'))
})

test('every view opens, and the plane flies its stunts under a steady camera', { timeout: 90000 }, t => {
  const { home, project, env } = storyHome(t), app = join(home, 'app')
  install(app)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const runWith = (env, ...args) => {
    const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, ...args], { env, encoding: 'utf8', timeout: 30000 })
    assert.equal(status, 0, stdout + stderr)
    assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
    return stdout
  }
  const run = (...args) => runWith(env, ...args)
  for (const view of ['plane', 'voyage', 'kart', 'live-type'])
    assert.match(run('--quit-after', '5', '--', '--project=' + project, '--view=' + view), new RegExp(`^view ${view}$`, 'm'))
  assert.match(run('--script', join(import.meta.dirname, 'city_test.gd'), '--', '--project=' + project, '--view=plane'), /idle flight passed/)
  assert.match(run('--script', join(import.meta.dirname, 'home_test.gd'), '--', '--project=' + project, '--view=plane'), /flight home passed/)
  assert.match(run('--script', join(import.meta.dirname, 'headline_test.gd'), '--', '--project=' + project), /ordered headlines passed/)
  // Each controls run ends muted. Give the next score a fresh settings file.
  for (const style of ['--test-orchestra', '--test-jazz']) {
    const fresh = storyHome(t)
    assert.match(runWith(fresh.env, '--script', join(import.meta.dirname, 'engine_test.gd'), '--', '--project=' + fresh.project, '--view=plane', style), /Engine controls passed/)
  }
  assert.match(run('--script', join(import.meta.dirname, 'motion_test.gd'), '--', '--project=' + project), /inside camera: true/)
})

test('npx installs the skill alone and runs its launcher from the project folder', { skip: process.platform === 'win32' }, t => {
  const { home, project, env } = storyHome(t), repo = join(import.meta.dirname, '..'), below = join(project, 'below')
  mkdirSync(below)
  const npm = (cwd, ...args) => spawnSync('npm', args, { cwd, env: { ...env, npm_config_cache: join(home, 'npm'), npm_config_offline: 'true', npm_config_update_notifier: 'false' }, encoding: 'utf8' })
  const [{ filename, files }] = JSON.parse(npm(repo, 'pack', '--json', '--pack-destination', home).stdout)
  for (const { path } of files) assert.match(path, /^(skills\/peekpal\/|package\.json$|README|LICENSE)/)
  for (const file of readdirSync(source, { recursive: true })) {
    if (local.test(file) || lstatSync(join(source, file)).isDirectory()) continue
    assert.ok(files.some(({ path }) => path === 'skills/peekpal/' + file), file)
  }
  // A wrong view stops the launcher before it opens anything.
  const { status, stderr } = npm(below, 'exec', '--yes', '--package=' + join(home, filename), '--', 'peekpal', 'nonsense')
  assert.match(stderr, /Choose plane, voyage, kart or live-type/)
  assert.equal(status, 2)
})
