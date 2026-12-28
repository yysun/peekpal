// The packaged app must work outside the checkout.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { lstatSync, mkdirSync, readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome } from './story-home.js'
import { godot, install, local, source } from './app.js'

test('the folder holds everything it needs and nothing local', () => {
  for (const file of ['scripts/live.mjs', 'scripts/runtime.mjs', 'project.godot', 'main.tscn', 'icon.png', 'icon-macos.png', 'splash.png', 'common/local-update.md', 'common/rates.json',
    ...['plane', 'voyage', 'kart', 'live-type'].map(view => view + '/main.gd')]) assert.ok(readFileSync(join(source, file)).length, file)
  for (const file of readdirSync(source, { recursive: true })) {
    if (local.test(file)) continue
    assert.ok(!lstatSync(join(source, file)).isSymbolicLink(), 'link: ' + file)
    assert.doesNotMatch(file, /node_modules|\.jsonl$/)
    // A resource path outside the folder would only work in this repository.
    if (/\.(gd|mjs|tscn|gdshader|gdshaderinc)$/.test(file)) assert.doesNotMatch(readFileSync(join(source, file), 'utf8'), /\.\.\/|res:\/\/\.\./, file)
  }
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
  assert.match(run('--script', join(import.meta.dirname, 'speaker_test.gd'), '--', '--project=' + project, '--view=plane'), /headline speaker passed/)
  assert.match(run('--script', join(import.meta.dirname, 'instruments_test.gd'), '--', '--project=' + project, '--view=plane'), /flight instruments passed/)
  assert.match(run('--script', join(import.meta.dirname, 'headline_test.gd'), '--', '--project=' + project), /ordered headlines passed/)
  // Each controls run ends muted. Give the next score a fresh settings file.
  for (const style of ['--test-orchestra', '--test-jazz']) {
    const fresh = storyHome(t)
    assert.match(runWith(fresh.env, '--script', join(import.meta.dirname, 'engine_test.gd'), '--', '--project=' + fresh.project, '--view=plane', style), /Engine controls passed/)
  }
  assert.match(run('--script', join(import.meta.dirname, 'motion_test.gd'), '--', '--project=' + project), /inside camera: true/)
  assert.match(run('--script', join(import.meta.dirname, 'crosswind_test.gd'), '--', '--project=' + project), /Crosswind passed/)
  assert.match(run('--script', join(import.meta.dirname, 'clouds_test.gd'), '--', '--project=' + project), /Clouds passed/)
  assert.match(run('--script', join(import.meta.dirname, 'plane_questions_test.gd'), '--', '--project=' + project), /Plane questions passed/)
  assert.match(run('--script', join(import.meta.dirname, 'status_test.gd'), '--', '--project=' + project), /Status line passed/)
  assert.match(run('--script', join(import.meta.dirname, 'plane_status_test.gd'), '--', '--project=' + project), /Plane status passed/)
})

test('npx installs only the app and runs its launcher from the project folder', { skip: process.platform === 'win32' }, t => {
  const { home, project, env } = storyHome(t), repo = join(import.meta.dirname, '..'), below = join(project, 'below')
  mkdirSync(below)
  const run = (cwd, command, ...args) => spawnSync(command, args, { cwd, env: { ...env, npm_config_cache: join(home, 'npm'), npm_config_offline: 'true', npm_config_update_notifier: 'false' }, encoding: 'utf8' })
  const [{ filename, files }] = JSON.parse(run(repo, 'npm', 'pack', '--json', '--pack-destination', home).stdout)
  for (const { path } of files) {
    assert.match(path, /^(app\/|package\.json$|README|LICENSE)/)
    assert.doesNotMatch(path, /SKILL\.md$|agents\/openai\.yaml$/)
    assert.ok(!local.test(path), path)
  }
  for (const file of readdirSync(source, { recursive: true })) {
    if (local.test(file) || lstatSync(join(source, file)).isDirectory()) continue
    assert.ok(files.some(({ path }) => path === 'app/' + file), file)
  }
  // A wrong view stops the launcher before it opens anything.
  const { status, stderr } = run(below, 'npx', '--yes', 'file:' + join(home, filename), 'nonsense')
  assert.match(stderr, /Choose plane, voyage, kart or live-type/)
  assert.equal(status, 2)
})
