import { spawn, spawnSync } from 'node:child_process'
import { cpSync, existsSync, mkdtempSync, readdirSync, realpathSync, rmSync, statSync } from 'node:fs'
import { homedir, tmpdir } from 'node:os'
import { join, resolve } from 'node:path'
import { port } from '../server/src/stream.js'

const app = '/Applications/Godot.app/Contents/MacOS/Godot'
const godot = process.env.GODOT ?? (existsSync(app) ? app : 'godot')
const project = realpathSync(process.cwd())
// By default this runs the skill, which reads the chats itself. It opens the view last picked in its menu.
// `--path clients/voyage` runs one of the server's viewers instead, which needs `npm run serve`.
const extra = process.argv.slice(2)
const option = name => { const at = extra.indexOf(name); return at < 0 ? undefined : extra.splice(at, 2)[1] }
const path = option('--path'), view = option('--view') ?? ''
const root = path ? resolve(path) : join(import.meta.dirname, '../skills/peekpal')
// Godot writes imported assets beside the sources, so the skill runs from a copy.
const stage = path ? null : mkdtempSync(join(tmpdir(), 'peekpal-dev-'))
if (stage) process.on('exit', () => rmSync(stage, { recursive: true, force: true }))
const home = (path, fallback) => { const dir = path || join(homedir(), fallback); return existsSync(dir) ? realpathSync(dir) : dir }
const args = path ? ['--path', root, ...extra, '--', '--project=' + project, '--port=' + port]
  : ['--path', stage, ...extra, '--', '--project=' + project, '--view=' + view,
    '--codex-home=' + home(process.env.CODEX_HOME, '.codex'), '--claude-home=' + home(process.env.CLAUDE_CONFIG_DIR, '.claude'),
    '--messages=' + ({ 1: 'on', 0: 'off' }[process.env.PEEKPAL_SHOW_MESSAGES] ?? 'auto')]
const source = /\.(gd|gdshader|gdshaderinc|tscn|scn|tres|res|godot|theme|json|svg|png|jpe?g|webp|ttf|otf|wav|ogg|mp3|glb|gltf)$/i

// Poll this small source tree so saves work even when native file events are unavailable.
function snapshot(dir = root, files = new Map()) {
  for (const entry of readdirSync(dir, { withFileTypes: true })) {
    if (entry.name.startsWith('.')) continue
    const path = join(dir, entry.name)
    if (entry.isDirectory()) snapshot(path, files)
    else if ((entry.isFile() || entry.isSymbolicLink()) && source.test(entry.name)) {
      const stat = statSync(path, { throwIfNoEntry: false })
      if (stat) files.set(path, `${stat.ino}:${stat.mtimeMs}:${stat.size}`)
    }
  }
  return files
}

let viewer, forceKill
let previous = snapshot()
let pending = false, restarting = false, stopping = false

function stopViewer() {
  if (!viewer || forceKill) return
  viewer.kill('SIGTERM')
  forceKill = setTimeout(() => viewer.kill('SIGKILL'), 2000)
}

function shutdown() {
  stopping = true
  clearInterval(watcher)
  stopViewer()
}

function fail(error) {
  console.error('[dev:godot]', error.message)
  process.exitCode = 1
  shutdown()
}

// Bring the copy up to date. The import is quick when no asset changed.
function prepare() {
  for (const name of readdirSync(stage)) if (name !== '.godot') rmSync(join(stage, name), { recursive: true, force: true })
  cpSync(root, stage, { recursive: true, filter: from => !/\/(\.godot|\.DS_Store)$/.test(from) })
  const { error, stdout, stderr } = spawnSync(godot, ['--headless', '--path', stage, '--import'], { encoding: 'utf8' })
  if (error) throw error
  const problems = (stdout + stderr).split('\n').filter(line => line.includes('ERROR:'))
  if (problems.length) console.error('[dev:godot] Import reported:\n' + problems.join('\n'))
}

function start() {
  restarting = false
  try { if (stage) prepare() } catch (error) { return fail(error) }
  viewer = spawn(godot, args, { stdio: 'inherit' })
  viewer.on('error', fail)
  viewer.once('close', (code, signal) => {
    clearTimeout(forceKill)
    forceKill = viewer = undefined
    if (stopping || pending) return
    if (restarting) start()
    else console.log(`[dev:godot] Viewer exited (${signal ?? code}). Waiting for a save.`)
  })
}

const watcher = setInterval(() => {
  let current
  try { current = snapshot() } catch (error) {
    if (error.code === 'ENOENT') return // A directory moved mid-scan.
    return fail(error)
  }
  // Wait for one quiet scan to group multi-file saves and atomic replacements.
  if (current.size !== previous.size || [...current].some(([file, stamp]) => previous.get(file) !== stamp)) {
    previous = current
    pending = true
    return
  }
  if (!pending) return
  pending = false
  console.log('[dev:godot] Files changed. Restarting viewer.')
  restarting = true
  if (viewer) stopViewer()
  else start()
}, 250)
process.on('SIGINT', shutdown)
process.on('SIGTERM', shutdown)
console.log('[dev:godot] Watching', root, '(Ctrl+C to stop)')
start()
