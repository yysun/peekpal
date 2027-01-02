import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'node:child_process'
import { copyFileSync, existsSync, linkSync, mkdirSync, readFileSync, rmSync, symlinkSync, writeFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { parse } from 'smol-toml'
import { source, godot } from './app.js'
import { configureHome } from './godot.js'
import { storyHome, fixtureArgs } from './story-home.js'
import { slashes } from '../app/scripts/runtime.mjs'
import { viewerCopy } from '../app/scripts/viewer-copy.mjs'
import { addToApps, addToDesktop, desktopFolder, macShortcut } from '../app/scripts/desktop.mjs'

const command = 'npx --yes "github:yysun/peekpal#semver:*"'
function fixture(t) {
  const { home, project, env } = storyHome(t)
  const cwd = join(project, "Jo's 测试 $(folder)")
  mkdirSync(cwd)
  const desktop = join(home, 'Desktop')
  mkdirSync(desktop)
  const run = (...args) => execFileSync(process.execPath, [join(source, 'scripts/live.mjs'), ...args], {
    cwd, env, windowsHide: true, stdio: 'pipe', encoding: 'utf8', timeout: 10000
  })
  return { home, project, cwd, env, desktop, run }
}

test('Codex CLI adds one Run action at the worktree root without starting a viewer', t => {
  const { project, cwd, run } = fixture(t)
  execFileSync('git', ['init', '-q'], { cwd: project, windowsHide: true })
  const file = join(project, '.codex/environments/environment.toml')
  assert.throws(() => run('--add-to-codex', 'extra'), /Usage/)
  assert.ok(!existsSync(file))
  assert.match(run('--add-to-codex'), /Added/)
  const first = readFileSync(file, 'utf8')
  const doc = parse(first)
  assert.equal(doc.name, 'project')
  assert.equal(doc.setup.script, '')
  assert.deepEqual(doc.actions.map(a => ({ ...a })), [{ name: 'PeekPal', icon: 'run', command }])
  assert.match(run('--add-to-codex'), /already configured/)
  assert.equal(readFileSync(file, 'utf8'), first)
  assert.ok(!existsSync(join(cwd, '.codex')))
})

test('Codex preserves a custom environment and refuses conflicts, links and ambiguous files', t => {
  const { cwd, run } = fixture(t)
  const dir = join(cwd, '.codex/environments')
  mkdirSync(dir, { recursive: true })
  const file = join(dir, 'local.toml')
  const original = '# custom\r\n[setup]\r\nscript = "npm ci"\r\n[[actions]]\r\nname = "Test"\r\ncommand = "npm test"'
  writeFileSync(file, original)
  const install = () => run('--add-to-codex')
  install()
  const updated = readFileSync(file, 'utf8')
  assert.ok(updated.startsWith(original + '\r\n'))
  assert.deepEqual(parse(updated).actions.map(a => a.name), ['Test', 'PeekPal'])
  for (const input of [original.replace('Test', 'PeekPal'), '[broken', 'actions = []']) {
    writeFileSync(file, input)
    assert.throws(install)
    assert.equal(readFileSync(file, 'utf8'), input)
  }
  writeFileSync(file, original)
  linkSync(file, join(cwd, 'other'))
  assert.throws(install, /unlinked/)
  writeFileSync(join(dir, 'second.toml'), '')
  assert.throws(install, /Multiple Codex environments/)
  assert.equal(readFileSync(file, 'utf8'), original)
})

test('Claude installs a personal manual skill once and preserves custom commands and skills', t => {
  const { home, env, run } = fixture(t)
  const config = env.CLAUDE_CONFIG_DIR = join(home, 'Claude config')
  const file = join(config, 'skills/peekpal/SKILL.md')
  const install = () => run('--add-to-claude')
  assert.throws(() => run('--add-to-claude', 'extra'), /Usage/)
  assert.ok(!existsSync(config))
  assert.match(install(), /Installed/)
  const first = readFileSync(file, 'utf8')
  assert.match(first, /^---\nname: peekpal\n/)
  assert.match(first, /^disable-model-invocation: true$/m)
  assert.ok(first.includes(command))
  assert.match(install(), /already installed/)
  assert.equal(readFileSync(file, 'utf8'), first)
  writeFileSync(file, 'custom')
  assert.throws(install, /different .* skill/)
  assert.equal(readFileSync(file, 'utf8'), 'custom')
  mkdirSync(join(config, 'commands'))
  writeFileSync(join(config, 'commands/peekpal.md'), 'custom command')
  assert.throws(install, /command already exists/)
})

test('neither installer follows linked config subdirectories', t => {
  const { cwd, env, run, desktop } = fixture(t)
  symlinkSync(desktop, join(cwd, '.codex'), 'junction')
  symlinkSync(desktop, join(env.CLAUDE_CONFIG_DIR, 'skills'), 'junction')
  for (const target of ['claude', 'codex']) assert.throws(() => run('--add-to-' + target), /without links/)
})

// Read the launch properties through the same Windows interface that opens a .lnk.
// Paths in the binary file can be stored with environment substitutions.
function windowsLink(file, env = {}) {
  const powershell = join(process.env.SystemRoot, 'System32/WindowsPowerShell/v1.0/powershell.exe')
  return script => execFileSync(powershell, ['-NoProfile', '-NonInteractive', '-Command', `
    $ErrorActionPreference = 'Stop'
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
    $link = (New-Object -ComObject WScript.Shell).CreateShortcut($env:TEST_LINK)
    ${script}
  `], { windowsHide: true, timeout: 20000, stdio: 'pipe', encoding: 'utf8', env: {
    ...process.env, TEST_LINK: file, ...env
  } }).trim()
}

test('automatic app shortcut is per user, repeatable and independent of the desktop', t => {
  const { home, desktop, cwd } = fixture(t)
  const windows = process.platform === 'win32'
  const apps = join(cwd, windows ? 'Programs' : 'Applications')
  if (windows) mkdirSync(apps)
  const file = join(apps, windows ? 'PeekPal.lnk' : 'PeekPal.app')
  const install = () => addToApps({ apps, base: home })
  assert.match(install(), /Created.*Next time/s)
  assert.match(install(), /Already installed/)
  assert.ok(!existsSync(join(desktop, windows ? 'PeekPal.lnk' : 'PeekPal.app')))
  if (windows) {
    const link = readFileSync(file)
    assert.equal(link.readUInt32LE(), 76)
    assert.ok(link.includes(Buffer.from(command.slice(4), 'utf16le')))
    const copy = join(home, 'inspect.lnk')
    copyFileSync(file, copy)
    const read = windowsLink(copy)
    assert.equal(read('$link.WorkingDirectory').toLowerCase(), desktopFolder(home).toLowerCase())
    assert.equal(read('$link.TargetPath').toLowerCase(), process.execPath.toLowerCase())
  } else {
    const script = readFileSync(join(file, 'Contents/MacOS/PeekPal'), 'utf8')
    assert.ok(script.includes(desktopFolder(home)))
    assert.ok(script.includes(command))
  }
  rmSync(file, { recursive: true })
  assert.match(install(), /Created/)
  rmSync(file, { recursive: true })
  writeFileSync(file, 'mine')
  assert.throws(install)
  assert.equal(readFileSync(file, 'utf8'), 'mine')
})

test('desktop shortcut uses a stable folder and leaves other desktop items alone', t => {
  const { home, desktop, run } = fixture(t)
  const file = join(desktop, process.platform === 'win32' ? 'PeekPal.lnk' : 'PeekPal.app')
  const install = () => addToDesktop({ desktop, base: home })
  assert.throws(() => run('--add-to-desktop', 'extra'), /Usage/)
  writeFileSync(file, 'mine')
  assert.throws(install)
  assert.equal(readFileSync(file, 'utf8'), 'mine')
  const folder = join(home, 'other')
  mkdirSync(folder)
  const add = () => addToDesktop({ desktop: folder, base: home })
  assert.match(add(), /Created/)
  assert.match(add(), /Already installed/)
  if (process.platform === 'win32') {
    const link = readFileSync(join(folder, 'PeekPal.lnk'))
    assert.equal(link.readUInt32LE(), 76)
    assert.ok(link.includes(Buffer.from(command.slice(4), 'utf16le')))
  }
})

test('Windows replaces the shortcut that ran a native launcher', { skip: process.platform !== 'win32' }, t => {
  const { home, desktop } = fixture(t)
  const folder = desktopFolder(home)
  mkdirSync(folder, { recursive: true })
  const native = join(folder, 'PeekPal-' + 'a'.repeat(64) + '.exe')
  writeFileSync(native, '')
  const link = windowsLink(join(desktop, 'PeekPal.lnk'), { TEST_FOLDER: folder, TEST_NATIVE: native })
  link(`
    $link.TargetPath = $env:TEST_NATIVE
    $link.WorkingDirectory = $env:TEST_FOLDER
    $link.Description = 'Open PeekPal'
    $link.Save()
  `)
  assert.match(addToDesktop({ desktop, base: home }), /Updated/)
  assert.match(addToDesktop({ desktop, base: home }), /Already installed/)
  assert.ok(!existsSync(native))
  assert.equal(link('$link.TargetPath').toLowerCase(), process.execPath.toLowerCase())
  link(`$link.Arguments = 'mine'; $link.Save()`)
  assert.throws(() => addToDesktop({ desktop, base: home }), /different item/)
})

test('desktop CLI starts outside the project and keeps that folder out of Codex', { skip: process.platform !== 'darwin' }, t => {
  const { home, run, env } = fixture(t)
  assert.match(run('--add-to-desktop'), /Created/)
  assert.match(run('--add-to-desktop'), /Already installed/)
  const folder = desktopFolder(join(home, 'Library', 'Application Support'))
  assert.throws(() => execFileSync(process.execPath, [join(source, 'scripts/live.mjs'), '--add-to-codex'],
    { cwd: folder, env, stdio: 'pipe' }), /Start a task/)
  assert.ok(!existsSync(join(folder, '.codex')))
})

test('Finder opens the latest release in the neutral folder even with shell characters', { skip: process.platform !== 'darwin' }, t => {
  const { home, cwd, desktop, env } = fixture(t)
  const folder = desktopFolder(cwd)
  mkdirSync(folder, { recursive: true })
  writeFileSync(join(cwd, 'npx'), '#!/bin/sh\npwd\nprintf "%s\\n" "$@"\n', { mode: 0o755 })
  macShortcut(desktop, folder, cwd)
  const contents = join(home, 'Desktop/PeekPal.app/Contents')
  const output = execFileSync(join(contents, 'MacOS/PeekPal'), { env, encoding: 'utf8' })
  assert.equal(output, folder + '\n--yes\ngithub:yysun/peekpal#semver:*\n')
  assert.equal(readFileSync(join(contents, 'Resources/peekpal.icns')).toString('ascii', 0, 4), 'icns')
})

test('Settings runs the cached installers for the selected folder and session home', t => {
  const { home, env, cwd, desktop } = fixture(t)
  const app = viewerCopy(source, join(home, 'cache'))
  configureHome(app, env)
  execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe', timeout: 30000 })
  const output = execFileSync(godot, ['--headless', '--path', app, '--script', join(import.meta.dirname, 'settings_test.gd'), '--',
    ...fixtureArgs(env), '--node=' + slashes(process.execPath), '--project=' + slashes(cwd), '--step=shortcuts'], {
    env, encoding: 'utf8', timeout: 30000
  })
  assert.match(output, /codex result Added/)
  assert.match(output, /claude result Installed/)
  assert.match(output, /codex result PeekPal is already configured/)
  assert.ok(existsSync(join(cwd, '.codex/environments/environment.toml')))
  assert.ok(existsSync(join(env.CLAUDE_CONFIG_DIR, 'skills/peekpal/SKILL.md')))
  if (process.platform === 'darwin') assert.ok(existsSync(join(desktop, 'PeekPal.app')))
})
