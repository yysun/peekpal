import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync, spawnSync } from 'node:child_process'
import { mkdirSync, readFileSync, symlinkSync, utimesSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { godot, install } from './app.js'
import { storyHome } from './story-home.js'

test('Auto follows only fresh eligible turns across agents, and the window lock holds', { timeout: 60000, skip: process.platform === 'win32' }, t => {
  const { home, project, env, chat, user, claudeChat, claudeUser } = storyHome(t)
  const app = join(home, 'app')
  install(app)
  const folder = name => { const path = join(home, name); mkdirSync(path); return path }
  const second = folder('Another project'), shared = folder('Shared'), mixed = folder('Mixed')
  const git = (...args) => execFileSync('/usr/bin/git', ['-c', 'user.name=Test', '-c', 'user.email=test@example.org', ...args],
    { env, cwd: project, stdio: 'pipe' })
  git('init', '-q')
  git('commit', '--allow-empty', '-qm', 'Start')
  const checkout = join(home, 'Linked worktree')
  git('worktree', 'add', '--detach', checkout)
  git('clone', '--local', project, second)
  git('worktree', 'add', '--detach', join(home, 'Own worktree'))
  for (const path of ['project/nested', 'Linked worktree/nested', 'Linked worktree/only here', 'Pretender']) mkdirSync(join(home, path))
  // Copy the pointer of a real worktree into an unrelated folder.
  writeFileSync(join(home, 'Pretender/.git'), readFileSync(join(checkout, '.git')))
  const linked = chat(user('linked task'), checkout)
  const alias = join(home, 'alias')
  symlinkSync(shared, alias)
  const opened = chat(user('first'))
  const other = chat(user('earlier'), alias)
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
  Object.assign(env, { FIRST: opened.file, OTHER: other.file, MIXED: conflict.file, CLAUDE: claudeFile.file,
    LINKED: linked.file, AT_ROOT: atRoot.file, FOREIGN: foreign.file, CHILD: sub.file, WRONG: wrong.file, MISSING: missing.file, OLD: old.file, SIDE: side.file })
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe' })
  const { status, stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'projects_test.gd'), '--',
    '--project=' + project, '--messages=off', '--view=kart'],
  { env, encoding: 'utf8', timeout: 40000 })
  assert.equal(status, 0, stdout + stderr)
  assert.doesNotMatch(stdout + stderr, /SCRIPT ERROR|ERROR:/)
  assert.match(stdout, /project switching passed/)
})
