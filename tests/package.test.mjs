// The packaged app must work outside the checkout.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import { lstatSync, mkdirSync, readdirSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { storyHome } from './story-home.js'
import { local, source } from './app.js'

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

test('npx installs only the app and runs its launcher from the project folder', { skip: process.platform === 'win32' }, t => {
  const { home, project, env } = storyHome(t), repo = join(import.meta.dirname, '..'), below = join(project, 'below')
  mkdirSync(below)
  const run = (cwd, command, ...args) => spawnSync(command, args, { cwd, env: { ...env, npm_config_prefer_offline: 'true', npm_config_update_notifier: 'false' }, encoding: 'utf8' })
  const [{ filename, files }] = JSON.parse(run(repo, 'npm', 'pack', '--json', '--pack-destination', home).stdout)
  for (const { path } of files) {
    assert.match(path, /^(app\/|package\.json$|README|LICENSE)/)
    assert.doesNotMatch(path, /SKILL\.md$|agents\/openai\.yaml$/)
    assert.doesNotMatch(path, /^app\/scripts\/splash\./)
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
