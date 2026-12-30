#!/usr/bin/env node
// Launch or reuse one viewer per physical workspace and session home, on macOS and Windows x64.
// Needs Node 18 and nothing else. Never writes to the app folder.
import { spawn, spawnSync } from 'node:child_process'
import { createHash, randomUUID } from 'node:crypto'
import { closeSync, constants, existsSync, mkdirSync, openSync, readdirSync, readFileSync, realpathSync, renameSync, rmSync, writeFileSync } from 'node:fs'
import { createServer } from 'node:net'
import { homedir } from 'node:os'
import { basename, dirname, join, resolve } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { fileURLToPath } from 'node:url'
import { cache, equip, godot, slashes } from './runtime.mjs'

const windows = process.platform === 'win32'
const VIEWS = { '': '', plane: 'plane', plan: 'plane', voyage: 'voyage', kart: 'kart',
  'live-type': 'live-type', 'living-type': 'live-type', live_type: 'live-type', 'living type': 'live-type', 'live type': 'live-type' }
const fail = (message, code = 1) => { throw Object.assign(new Error(message), { code: 'PEEKPAL', exit: code }) }
const sha256 = data => createHash('sha256').update(data).digest('hex')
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
  const parts = [project, codex, claude].map(slashes)
  const dir = windows ? join(cache(), sha256(parts.join('\0').toLowerCase()).toUpperCase().slice(0, 32))
    : join(cache(), 'windows', sha256(parts.slice(0, env.CLAUDE_CONFIG_DIR ? 3 : 2).join('\0')))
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

function sources(root, folder = '', files = []) {
  for (const entry of readdirSync(join(root, folder), { withFileTypes: true })) {
    if (['.godot', '.DS_Store'].includes(entry.name)) continue
    const path = folder + entry.name
    if (entry.isDirectory()) sources(root, path + '/', files)
    else if (entry.isFile()) files.push({ path, data: readFileSync(join(root, path)) })
  }
  return files
}

// Import models and textures in the cache, once for each version of the app.
async function build(app, dir) {
  const files = sources(dirname(dirname(fileURLToPath(import.meta.url)))) // The app folder is the Godot project.
  const lines = files.map(({ path, data }) => Buffer.from(`${sha256(data)}  ./${path}\n`)).sort(Buffer.compare)
  const built = join(dir, sha256(Buffer.concat(lines)))
  if (existsSync(built)) return built
  const draft = join(dir, 'build.' + randomUUID()), log = join(dir, 'import.log')
  try {
    for (const { path, data } of files) {
      mkdirSync(dirname(join(draft, path)), { recursive: true })
      writeFileSync(join(draft, path), data)
    }
    rmSync(log, { force: true })
    const { status } = spawnSync(app, ['--headless', '--path', draft, '--log-file', log, '--import'], { stdio: 'ignore', cwd: dir })
    if (status !== 0 || !existsSync(log) || read(log).includes('ERROR:')) fail('Godot import failed. See ' + log)
    equip(draft)
    for (let tries = 0; ; tries++) {
      try { renameSync(draft, built); return built } catch (error) {
        // A virus scanner can hold new files for a moment.
        if (!['EPERM', 'EBUSY', 'EACCES'].includes(error.code) || tries >= 25) throw error
        await wait(200)
      }
    }
  } finally { rmSync(draft, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 }) }
}

function start(app, built, { project, codex, claude, history, dir, log, request }, view, ollama) {
  const messages = { 1: 'on', 0: 'off' }[process.env.PEEKPAL_SHOW_MESSAGES] || 'auto'
  const args = ['--path', built, '--log-file', log, '--', '--project=' + slashes(project), '--codex-home=' + slashes(codex),
    '--claude-home=' + slashes(claude), '--view=' + view, '--request=' + slashes(request), '--ollama=' + ollama,
    '--voice-home=' + slashes(join(homedir(), '.local/share/peekpal')), '--history-home=' + slashes(history), '--messages=' + messages]
  // Windows can refuse this while a window still has its log open.
  try { for (const file of [request, log]) rmSync(file, { force: true }) } catch { fail('Could not replace the last log. Close PeekPal for this project and retry.') }
  if (!windows) {
    // The system starts the app, so it does not belong to the terminal or agent that asked.
    if (spawnSync('/usr/bin/open', ['-n', dirname(dirname(dirname(app))), '--args', ...args], { stdio: 'inherit' }).status !== 0) fail('Could not open Godot.')
    return
  }
  Object.assign(process.env, equip(built))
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

async function main() {
  if (parseInt(process.versions.node) < 18) fail(`PeekPal needs Node 18 or later. This is ${process.version}.`)
  if (process.platform !== 'darwin' && !(windows && process.arch === 'x64')) fail('PeekPal runs on macOS and Windows x64.')
  const args = process.argv.slice(2), ollama = args.includes('--ollama') ? 'on' : 'off'
  const name = args.filter(arg => arg !== '--ollama').join(' ')
  if (!Object.hasOwn(VIEWS, name)) fail('Choose plane, voyage, kart or live-type, and optional --ollama.', 2)
  const view = VIEWS[name]
  process.umask(0o077)
  const at = places(workspace()), release = await lock(at.dir)
  try {
    const pid = running(at.log)
    if (pid) await ask(at, view, pid)
    else {
      const app = godot()
      start(app, await build(app, at.dir), at, view, ollama)
    }
    await confirm(at, view, ollama)
  } finally { release() }
}

main().catch(error => {
  console.error(error.message)
  process.exitCode = error.exit || 1
})
