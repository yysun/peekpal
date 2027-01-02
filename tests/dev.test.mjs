// Exercise private dev stages on both platforms and the native Windows watcher.
import test from 'node:test'
import { createHash } from 'node:crypto'
import assert from 'node:assert/strict'
import { spawn } from 'node:child_process'
import { once } from 'node:events'
import { appendFileSync, cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, symlinkSync, utimesSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { storyHome } from './story-home.js'
import { godot, install } from './app.js'
import { standIn } from './stand-in-voice.js'
import { importAssets } from './dev-imports.mjs'

test('dev restores only generated files and invalidates stale or incomplete imports', t => {
  const { home } = storyHome(t)
  const cache = join(home, 'dev cache')
  let imports = 0
  function launch({ script = 'pass', asset = 'abc', name = 'icon.png', engine = '4.8', settings = 'a', success = true, during } = {}) {
    const stage = mkdtempSync(join(home, 'stage-'))
    writeFileSync(join(stage, 'project.godot'), settings)
    writeFileSync(join(stage, 'main.gd'), script)
    writeFileSync(join(stage, name), asset)
    importAssets(stage, cache, engine, () => {
      imports++
      during?.()
      mkdirSync(join(stage, '.godot'))
      writeFileSync(join(stage, '.godot', 'texture'), asset)
      writeFileSync(join(stage, name + '.import'), name)
      writeFileSync(join(stage, 'main.gd.uid'), 'id')
      return success
    })
    assert.equal(readFileSync(join(stage, 'main.gd'), 'utf8'), script)
    assert.equal(readFileSync(join(stage, '.godot', 'texture'), 'utf8'), asset)
    assert.equal(readFileSync(join(stage, name + '.import'), 'utf8'), name)
    assert.equal(readFileSync(join(stage, 'main.gd.uid'), 'utf8'), 'id')
    return stage
  }
  launch({ success: false })
  const first = launch()
  launch({ script: 'print(1)' })
  assert.equal(imports, 2)
  rmSync(join(cache, 'ready', 'files', '.godot', 'texture'))
  launch()
  assert.equal(imports, 3)
  launch({ asset: 'xyz' })
  launch({ asset: 'xyz', name: 'other.png' })
  launch({ asset: 'xyz', name: 'other.png', settings: 'b' })
  launch({ asset: 'xyz', name: 'other.png', settings: 'b', engine: '4.9' })
  assert.equal(imports, 7)
  launch({ during: () => launch({ asset: 'new' }) })
  assert.equal(readFileSync(join(first, '.godot', 'texture'), 'utf8'), 'abc')
  launch({ asset: 'new' })
  assert.equal(imports, 9)
})

test('dev restarts keep the selected chat speaking mid-turn across both sources', {
  skip: process.platform !== 'darwin', timeout: 120000
}, async t => {
  const { home, project, env, chat, user, agent, event, claudeChat, claudeUser, claudeSays } = storyHome(t)
  // Save in a disposable checkout so the user's watcher never restarts.
  const repo = join(home, 'repo')
  install(join(repo, 'app'))
  for (const path of ['tests/dev.mjs', 'tests/dev-imports.mjs', 'tests/dev-window.gd', 'tools/restart.mjs'])
    cpSync(join(import.meta.dirname, '..', path), join(repo, path))
  // Operate the real padlock once in the fixture, never in the user's viewer.
  const lock = join(home, 'lock')
  appendFileSync(join(repo, 'tests/dev-window.gd'), `
func _process(delta: float) -> void:
	super._process(delta)
	var path := OS.get_environment("HOME").path_join("lock")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
		project_lock.button_pressed = true
		print("test locked")
`)
  symlinkSync(join(import.meta.dirname, '../node_modules'), join(repo, 'node_modules'))
  const other = join(home, 'Documents', 'Codex', 'No repo')
  mkdirSync(other, { recursive: true })
  const third = join(home, 'Third')
  mkdirSync(third)
  const first = chat(user('first'))
  chat(user('second'))
  standIn(home)
  const skills = join(home, '.peekpal', 'skills')
  mkdirSync(skills, { recursive: true, mode: 0o700 })
  writeFileSync(join(skills, 'settings.json'), JSON.stringify({ version: 1, play_voice: true, messages: 'off' }), { mode: 0o600 })
  const watcher = spawn(process.execPath, ['tests/dev.mjs', '--headless', '--log-file', join(home, 'dev.log'), '--project', project],
    { cwd: repo, env: { ...env, GODOT: godot } })
  const closed = once(watcher, 'close')
  let output = ''
  for (const stream of [watcher.stdout, watcher.stderr]) stream.setEncoding('utf8').on('data', s => { output += s })
  async function until(check, attempts = 150) {
    for (let i = 0; i < attempts && watcher.exitCode === null; i++) {
      assert.doesNotMatch(output, /SCRIPT ERROR|ERROR:|Could not save the development window/)
      if (check()) return
      await wait(100)
    }
    assert.fail(output)
  }
  const voice = join(home, 'kokoro')
  const spoken = () => existsSync(voice) ? readFileSync(voice, 'utf8') : ''
  async function restart() {
    output = ''
    appendFileSync(join(repo, 'app/common/host.gd'), '\n# Source save\n')
    await until(() => /^watching 1$/m.test(output))
    assert.doesNotMatch(output, /^watching 2$/m)
  }
  try {
    await until(() => /^watching 2$/m.test(output), 500)
    const codex = chat(user('no folder'), other)
    await until(() => /^following away[\s\S]*watching 1/m.test(output))
    codex.append(agent('Before the save.'))
    await until(() => spoken().includes('Before the save.'))
    await restart()
    codex.append(agent('Still working.'))
    await until(() => output.includes('floating headline') && spoken().includes('Still working.'))
    assert.equal(spoken().match(/Before the save/g)?.length, 1)
    codex.append(agent('Still working.'))
    await until(() => spoken().match(/Still working/g)?.length === 2)
    output = ''
    const claude = claudeChat(claudeUser('next', { cwd: third }), third.replace(/[^a-zA-Z0-9]/g, '-'))
    await until(() => /^following away[\s\S]*watching 1/m.test(output))
    await restart()
    // Even in a Claude-only folder the window is still bound to the original account.
    chat(user('foreign') + agent('Unrelated reply.'), third, 'another')
    claude.append(claudeSays('Finished here.', 'end_turn', { cwd: third }))
    await until(() => output.includes('floating headline') && spoken().includes('Finished here.'))
    assert.doesNotMatch(output, /watching 2|Unrelated reply|Finished here/)
    assert.doesNotMatch(spoken(), /Unrelated reply/)
    writeFileSync(lock, '')
    await until(() => output.includes('test locked'))
    await restart()
    first.append(event('task_started', { turn_id: 'elsewhere' }) + agent('Outside the lock.', 'commentary', 'elsewhere'))
    await wait(1600)
    claude.append(claudeUser('locked', { cwd: third }) + claudeSays('Inside the lock.', 'end_turn', { cwd: third }))
    await until(() => spoken().includes('Inside the lock.'))
    assert.doesNotMatch(output, /following home|watching 2/)
    assert.doesNotMatch(spoken(), /Outside the lock/)
    assert.equal(spoken().match(/^start$/gm)?.length, 1, 'one voice server across viewer restarts')
  } finally {
    watcher.kill('SIGINT')
    await closed
  }
  assert.ok(!readdirSync(home).some(name => name.startsWith('peekpal-dev-')))
})

test('Windows dev restores preferences and follows new Codex and Claude turns', {
  skip: process.platform !== 'win32', timeout: 150000
}, async t => {
  const { home, project, env, chat, user, event, claudeChat, claudeUser } = storyHome(t)
  const other = join(home, 'Another project')
  mkdirSync(other)
  // Windows can leave the last-write time unchanged while an agent holds the file open.
  const stale = Math.floor(Date.now() / 1000) - 3600
  const codex = chat(user('earlier') + event('task_complete'), other)
  const third = join(home, 'Third project')
  mkdirSync(third)
  const claude = claudeChat(claudeUser('earlier', { cwd: third }), third.replace(/[^a-zA-Z0-9]/g, '-'))
  for (const session of [codex, claude]) utimesSync(session.file, stale, stale)
  const skills = join(home, '.peekpal', 'skills')
  mkdirSync(skills, { recursive: true })
  writeFileSync(join(skills, 'view-' + 'a'.repeat(64) + '.json'), JSON.stringify({ version: 1, view: 'kart' }))
  const saved = join(home, 'Last project')
  mkdirSync(saved)
  chat(user('old') + event('task_complete'), saved)
  const key = createHash('sha256').update(JSON.stringify([saved.replaceAll('\\', '/'), ['account', 'user']])).digest('hex')
  writeFileSync(join(skills, key + '.json'), JSON.stringify({ version: 1, headline: 'Earlier work', workstreams: [] }))
  writeFileSync(join(skills, 'model-' + 'b'.repeat(64) + '.json'), JSON.stringify({ version: 1, model: 'fixture:1b', base_url: 'http://127.0.0.1:1/v1' }))
  Object.assign(env, { GODOT: godot, USERPROFILE: home, LOCALAPPDATA: home, INIT_CWD: project, npm_lifecycle_event: 'dev:godot' })
  delete env.HOME
  // On Windows child.kill cannot deliver Ctrl+C. Ask the watcher to shut
  // down through its normal SIGINT handler when the test closes stdin.
  const launch = `await import('./tests/dev.mjs')
    process.stdin.on('end', () => process.emit('SIGINT')).resume()`
  const watcher = spawn(process.execPath, ['--input-type=module', '-e', launch, 'tests/dev.mjs', '--headless', '--log-file', join(home, 'dev.log')],
    { cwd: join(import.meta.dirname, '..'), env, windowsHide: true })
  const closed = once(watcher, 'close')
  let output = ''
  for (const stream of [watcher.stdout, watcher.stderr]) stream.setEncoding('utf8').on('data', s => { output += s })
  async function until(pattern, attempts = 120) {
    for (let i = 0; i < attempts && watcher.exitCode === null; i++) {
      if (pattern.test(output)) return
      await wait(150)
    }
    assert.fail(output)
  }
  try {
    // The first launch also imports every asset on a cold runner.
    await until(/^watching 0/m, 400)
    assert.match(output, /^view kart/m)
    await until(/^restored story 0 workstreams/m)
    assert.match(output, /^following away/m)
    output = ''
    codex.append(event('task_started', { turn_id: 'next' }) + user('Codex test', 'next'))
    utimesSync(codex.file, stale, stale)
    await until(/^following away/m)
    await until(/^watching 1/m)
    assert.doesNotMatch(output, /SCRIPT ERROR|Codex test/)
    output = ''
    claude.append(claudeUser('Claude test', { cwd: third }))
    utimesSync(claude.file, stale, stale)
    await until(/^following away/m)
    await until(/^watching 1/m)
    chat(user('back'), project)
    await until(/^following home/m)
    assert.doesNotMatch(output, /SCRIPT ERROR|Codex test|Claude test/)
  } finally {
    watcher.stdin.end()
    await closed
  }
})
