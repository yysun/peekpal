// Exercise project selection and desktop scope in disposable homes.
import { equip, slashes } from '../app/scripts/runtime.mjs'
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { appendFileSync, copyFileSync, mkdirSync, readFileSync, symlinkSync, utimesSync, writeFileSync } from 'node:fs'
import { basename, join } from 'node:path'
import { godot, install } from './app.js'
import { configureHome } from './godot.js'
import { storyHome, fixtureArgs } from './story-home.js'

test('Auto follows only fresh eligible turns across agents, and the window lock holds', { timeout: 240000 }, t => {
  const { home, project, env, chat, user, claudeChat, claudeUser } = storyHome(t)
  const app = join(home, 'app')
  install(app)
  configureHome(app, env)
  env.APPDATA = env.LOCALAPPDATA = home
  const folder = name => { const path = join(home, name); mkdirSync(path); return path }
  const second = folder('Another project'), shared = folder('Shared'), mixed = folder('Mixed')
  const git = (...args) => execFileSync(env.PEEKPAL_GIT || '/usr/bin/git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.org', ...args],
    { env, cwd: project, stdio: 'pipe' })
  git('init', '-q')
  git('commit', '--allow-empty', '-qm', 'Start')
  const checkout = join(home, 'Linked worktree')
  git('worktree', 'add', '--detach', checkout)
  git('clone', '--local', project, second)
  mkdirSync(join(checkout, 'part'))
  for (const [name, worktree] of [['tools.git', 'odd-name'], ['hidden/.bare', 'hidden/odd-too']]) {
    const bare = join(home, name)
    git('clone', '--bare', project, bare)
    git('-C', bare, 'worktree', 'add', '--detach', join(home, worktree))
  }
  const linked = chat(user('linked task'), checkout)
  // Windows only supports physical local project folders.
  const alias = process.platform === 'win32' ? shared : join(home, 'alias')
  if (alias !== shared) symlinkSync(shared, alias)
  const opened = chat(user('first'))
  const other = chat(user('earlier'), alias, 'account', { originator: 'codex-tui', source: 'vscode' })
  const conflict = chat(user('one'), mixed)
  chat(user('two'), mixed, 'other')
  const old = chat(user('old'), folder('Archived copy'))
  utimesSync(old.file, 10, 10)
  const missing = chat(user('missing'), join(home, 'removed'))
  const sub = chat(user('child'), folder('Child'))
  writeFileSync(sub.file, readFileSync(sub.file, 'utf8').replace('"thread_source":"user"', '"thread_source":"agent"'))
  const claude = (cwd, options = {}) => claudeChat(claudeUser('private', { cwd, ...options }), cwd.replace(/[^a-zA-Z0-9]/g, '-'))
  const claudeFile = claude(second), atRoot = claude(project)
  claude(shared)
  const foreign = chat(user('different identity'), folder('Foreign'), 'foreign')
  const side = claude(folder('Sidechain'), { isSidechain: true })
  const wrong = claudeChat(claudeUser('wrong folder', { cwd: folder('Mismatch') }), 'different')
  // Its chat is there before Git creates the folder.
  const later = claude(join(home, 'Later worktree'))
  const logs = { LATER: later, FIRST: opened, OTHER: other, MIXED: conflict, CLAUDE: claudeFile, LINKED: linked,
    AT_ROOT: atRoot, FOREIGN: foreign, CHILD: sub, WRONG: wrong, MISSING: missing, OLD: old, SIDE: side }
  for (const [key, log] of Object.entries(logs)) env[key] = slashes(log.file)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe', timeout: 45000 })
  const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'projects_test.gd'), '--',
    ...fixtureArgs(env), '--project=' + slashes(project), '--messages=off', '--view=kart', '--ollama=on'],
  { env, encoding: 'utf8', timeout: 180000 })
  assert.equal(status, 0, stdout + stderr)
  assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
  assert.match(stdout, /project switching passed/)
})

for (const kind of ['codex', 'claude']) test('Unlocked cross-project planes with ' + kind, { timeout: 120000 }, t => {
  const { home, project, env, chat, user, claudeChat, claudeUser, claudeHome } = storyHome(t)
  const app = join(home, 'app')
  install(app)
  const folder = name => { const path = join(home, name); mkdirSync(path); return path }
  const checkout = (cwd, name) => {
    const git = (...args) => execFileSync('git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.org', ...args],
      { cwd, env, stdio: 'pipe' })
    git('init', '-q')
    git('commit', '--allow-empty', '-qm', 'Start')
    const path = join(home, name)
    git('worktree', 'add', '--detach', path)
    return path
  }
  const other = folder('other')
  const copy = checkout(other, 'scratch-1')
  const claude = cwd => claudeChat(claudeUser('private', { cwd }), cwd.replace(/[^a-zA-Z0-9]/g, '-'))
  const local = checkout(project, 'scratch-2')
  env.NESTED = slashes(join(local, 'lib'))
  mkdirSync(env.NESTED)
  chat(user('first'), local)
  claude(project)
  const third = kind === 'claude' ? chat(user('extra'), folder('third')).file : ''
  const outside = kind === 'codex' ? chat(user('private'), copy) : claude(other)
  const mixed = folder('mixed')
  chat(user('conflict'), mixed)
  chat(user('conflict'), mixed, 'different')
  if (kind === 'claude') {
    const dir = join(claudeHome, 'projects', copy.replace(/[^a-zA-Z0-9]/g, '-'))
    mkdirSync(dir)
    const moved = join(dir, basename(outside.file))
    copyFileSync(outside.file, moved)
    appendFileSync(moved, claudeUser('moved', { cwd: copy }))
    outside.file = moved
    env.FRESH = slashes(claudeChat('', other.replace(/[^a-zA-Z0-9]/g, '-')).file)
  } else {
    appendFileSync(outside.file, JSON.stringify({ type: 'ignored', content: 'x'.repeat(2300000) }) + '\n')
  }
  chat(user('foreign'), folder('foreign'), 'different')
  chat(user('missing'), join(home, 'missing'))
  claudeChat(claudeUser('wrong', { cwd: other }), 'mismatch')
  Object.assign(env, equip(app), { KIND: kind, MIXED: slashes(mixed), THIRD: slashes(third), CHAT: slashes(outside.file), SECOND: slashes(other),
    USERPROFILE: home, APPDATA: home, LOCALAPPDATA: home })
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, timeout: 45000 })
  const mode = env.PEEKPAL_FLIGHT_CAPTURE ? ['--resolution', '960x600'] : ['--headless']
  const { status, stdout, stderr } = spawnSync(godot, [...mode, '--path', app, '--script', join(import.meta.dirname, 'cross_project_test.gd'), '--',
    ...fixtureArgs(env), '--project=' + slashes(project), '--messages=off', '--view=plane'],
  { env, encoding: 'utf8', timeout: 65000 })
  assert.equal(status, 0, stdout + stderr)
  assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
  assert.match(stdout, /cross-project flights passed/)
})
