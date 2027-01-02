#!/usr/bin/env node
// Launch or reuse one viewer per physical workspace and session home, on macOS and Windows x64.
import { spawn, spawnSync } from 'node:child_process'
import { resolveEngine } from 'godotpal'
import { viewerCopy } from './viewer-copy.mjs'
import { closeSync, constants, existsSync, mkdirSync, openSync, readFileSync, realpathSync, renameSync, rmSync, writeFileSync } from 'node:fs'
import { createServer } from 'node:net'
import { homedir } from 'node:os'
import { basename, dirname, join, resolve } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { cache, equip, progress, slashes, windowId } from './runtime.mjs'

const windows = process.platform === 'win32'
const VIEWS = { '': '', plane: 'plane', plan: 'plane', voyage: 'voyage', kart: 'kart',
  'live-type': 'live-type', 'living-type': 'live-type', live_type: 'live-type', 'living type': 'live-type', 'live type': 'live-type' }
const fail = (message, code = 1) => { throw Object.assign(new Error(message), { code: 'PEEKPAL', exit: code }) }
const read = file => { try { return readFileSync(file, 'utf8') } catch { return '' } }

// The real path, in the letter case on disk. A home can still be missing.
function physical(path) {
  path = resolve(path)
  if (existsSync(path)) path = realpathSync.native(path)
  if (windows && !/^[A-Za-z]:\\/.test(path)) fail('Use a folder on a local drive, not ' + path)
  return path
}

function workspace() {
  const here = process.cwd(), real = physical(here)
  // Chats name the folder the agent runs in. Through a junction none would match, without a word.
  if (windows && real.toLowerCase() !== resolve(here).toLowerCase()) fail('Open the project at its physical path: ' + real)
  return windows ? real : here
}

function places(project) {
  const env = process.env
  const codex = physical(env.CODEX_HOME || join(homedir(), '.codex')), claude = physical(env.CLAUDE_CONFIG_DIR || join(homedir(), '.claude'))
  if (!existsSync(codex) && !existsSync(claude)) fail('Found neither Codex nor Claude Code data.')
  const history = join(homedir(), '.peekpal')
  const id = windowId(project, codex, claude)
  const dir = windows ? join(cache(), id) : join(cache(), 'windows', id)
  mkdirSync(dir, { recursive: true })
  return { project, codex, claude, history: windows ? physical(history) : history, dir,
    log: join(dir, windows ? 'viewer.log' : 'peekpal.log'), request: join(dir, 'view.request') }
}

// One launch at a time. A second request must find the window of the first, not open another.
// The system frees both kinds of lock when this process ends, however it ends.
async function lock(dir) {
  const until = Date.now() + 60000
  const O_EXLOCK = 0x20 // macOS. It is the same lock as flock.
  for (;;) {
    try {
      if (!windows) {
        const file = openSync(join(dir, 'launch.lock'), constants.O_RDWR | constants.O_CREAT | constants.O_NONBLOCK | O_EXLOCK, 0o600)
        return () => closeSync(file)
      }
      const server = createServer()
      await new Promise((done, failed) => server.once('error', failed).listen('\\\\.\\pipe\\peekpal-' + basename(dir), done))
      return () => server.close()
    } catch (error) {
      if (!['EAGAIN', 'EWOULDBLOCK', 'EADDRINUSE', 'EACCES'].includes(error.code)) throw error
      if (Date.now() > until) fail('PeekPal is still starting. Retry shortly.')
      await wait(200)
    }
  }
}

const alive = pid => { try { process.kill(pid, 0); return true } catch (error) { return error.code === 'EPERM' } }

// The viewer writes its process id first. Another program can have that number by now.
function running(log) {
  const pid = Number(/^viewer (\d+)\r?$/m.exec(read(log))?.[1])
  if (!pid || !alive(pid)) return 0
  const { stdout } = windows ? spawnSync(join(process.env.SystemRoot, 'System32/tasklist.exe'), ['/FI', 'PID eq ' + pid, '/FO', 'CSV', '/NH'], { encoding: 'utf8', windowsHide: true })
    : spawnSync('/bin/ps', ['-ww', '-p', String(pid), '-o', 'command='], { encoding: 'utf8' })
  return stdout?.includes(windows ? '"Godot_v4.8' : `--log-file ${log} `) ? pid : 0
}

// The viewer removes the request once it has done it.
async function ask({ request, log }, view, pid) {
  if (!windows) spawnSync('/usr/bin/osascript', ['-l', 'JavaScript', '-e',
    `ObjC.import('AppKit'); $.NSRunningApplication.runningApplicationWithProcessIdentifier(${pid}).activateWithOptions(2)`], { stdio: 'ignore', timeout: 5000 })
  // An auto-following window may be showing a different workspace.
  if (!windows && !view && [...read(log).matchAll(/^following (home|away)$/gm)].pop()?.[1] !== 'away') return
  const draft = request + '.' + process.pid
  writeFileSync(draft, view || 'focus')
  renameSync(draft, request)
  for (let i = 0; i < 100; i++) {
    if (!existsSync(request)) return
    await wait(100)
  }
  fail('The open PeekPal window did not answer. Close it and retry.')
}

function start(app, built, { project, codex, claude, history, dir, log, request }, view, ollama) {
  const messages = { 1: 'on', 0: 'off' }[process.env.PEEKPAL_SHOW_MESSAGES] || 'auto'
  const args = ['--path', built, '--log-file', log, '--', '--project=' + slashes(project), '--codex-home=' + slashes(codex),
    '--claude-home=' + slashes(claude), '--view=' + view, '--request=' + slashes(request), '--ollama=' + ollama,
    '--voice-home=' + slashes(join(homedir(), '.local/share/peekpal')), '--history-home=' + slashes(history), '--messages=' + messages,
    '--window-id=' + basename(dir), '--node=' + slashes(process.execPath)]
  // Windows can refuse this while a window still has its log open.
  try { for (const file of [request, log]) rmSync(file, { force: true }) } catch { fail('Could not replace the last log. Close PeekPal for this project and retry.') }
  if (!windows) {
    // The system starts the app, so it does not belong to the terminal or agent that asked.
    if (spawnSync('/usr/bin/open', ['-n', dirname(dirname(dirname(app))), '--args', ...args], { stdio: 'inherit' }).status !== 0) fail('Could not open Godot.')
    return
  }
  Object.assign(process.env, equip(built, dir))
  spawn(app, args, { cwd: dir, detached: true, stdio: 'ignore' }).on('error', () => {}).unref() // The wait below reports it.
}

async function confirm({ project, log }, view, ollama) {
  const last = (text, pattern) => [...text.matchAll(pattern)].pop()
  for (const until = Date.now() + 30000; Date.now() < until; await wait(200)) {
    const text = read(log)
    const pid = Number(/^viewer (\d+)\r?$/m.exec(text)?.[1])
    if (pid && !alive(pid)) fail('The viewer closed. See ' + log)
    const [, state, count] = last(text, /^(watching|mixed|unavailable) (\d+)\r?$/gm) || []
    const current = last(text, /^view (\S+)\r?$/gm)?.[1], mode = last(text, /^narrator (.+?)\r?$/gm)?.[1]
    if (!state || !current || !mode || mode === 'checking' || (view && current !== view)) continue
    if (state === 'unavailable') fail('Cannot read the Codex or Claude Code sessions. Check access to their folders and retry.')
    if (state === 'mixed' && count === '0') fail("Paused. Chats from two Codex accounts changed in this project in the last day. Archive the other account's chats, or wait a day.")
    if (state === 'mixed') console.log('Codex is paused: two accounts changed chats here in the last day. Claude Code continues.')
    if (ollama === 'on' && mode === 'off') console.error('Direct progress active. Check Ollama and select a local model beside the view picker.')
    console.log(`PeekPal watching ${project} · ${count} eligible sessions · ${current} · Ollama ${mode}`)
    return
  }
  fail(`PeekPal did not confirm the project within 30 seconds. Check permissions and ${log}, then retry.`)
}

// On Windows Godot attaches to its parent's console and keeps that window open until it exits.
// Give the intermediate Node process its own windowless console. Using detached here
// leaves Godot without a console and the Windows session inventory fails at startup.
const detached = process.env.PEEKPAL_DETACHED === '1'
delete process.env.PEEKPAL_DETACHED
function launchDetached(args) {
  return new Promise((done, failed) => {
    const child = spawn(process.execPath, [import.meta.filename, ...args], {
      env: { ...process.env, PEEKPAL_DETACHED: '1' }, windowsHide: true, stdio: ['ignore', 'pipe', 'pipe']
    })
    child.stdout.pipe(process.stdout)
    child.stderr.pipe(process.stderr)
    // Ctrl+C reaches only this console.
    process.once('SIGINT', () => { child.kill(); process.exit(130) })
    child.once('error', failed).once('exit', code => {
      process.exitCode = code ?? 1
      // The last messages normally arrive at once. Never wait longer for a pipe something else holds.
      setTimeout(() => process.exit(), 1000).unref()
      done()
    })
  })
}

async function main() {
  if (parseInt(process.versions.node) < 22) fail(`PeekPal needs Node 22 or later. This is ${process.version}.`)
  if (process.platform !== 'darwin' && !(windows && process.arch === 'x64')) fail('PeekPal runs on macOS and Windows x64.')
  const args = process.argv.slice(2), ollama = args.includes('--ollama') ? 'on' : 'off'
  const shortcut = /^--add-to-(desktop|codex|claude)$/.exec(args[0])
  if (shortcut) {
    if (args.length !== 1) fail('Usage: peekpal ' + args[0], 2)
    const { addShortcut } = await import('./shortcuts.mjs')
    console.log(addShortcut(shortcut[1], shortcut[1] === 'codex' ? workspace() : undefined))
    return
  }
  const name = args.filter(arg => arg !== '--ollama').join(' ')
  if (!Object.hasOwn(VIEWS, name)) fail('Choose plane, voyage, kart or live-type, and optional --ollama.', 2)
  if (windows && !detached) return launchDetached(args)
  const view = VIEWS[name]
  process.umask(0o077)

  // Leave a shortcut for retrying even if viewer setup fails. A shortcut error is nonfatal.
  try {
    const { addToApps } = await import('./desktop.mjs')
    const result = addToApps()
    if (result.startsWith('Created')) console.log(result)
  } catch (error) {
    console.warn('PeekPal: shortcut setup failed. ' + error.message)
  }

  const at = places(workspace()), release = await lock(at.dir)
  try {
    const pid = running(at.log)
    if (pid) await ask(at, view, pid)
    else {
      const engine = await resolveEngine(undefined, progress)
      const path = viewerCopy(dirname(import.meta.dirname), join(cache(), 'apps'))
      progress('graphics')
      start(engine, path, at, view, ollama)
    }
    await confirm(at, view, ollama)
  } finally { release() }
}

main().catch(error => {
  console.error(error.message)
  process.exitCode = error.exit || 1
})
