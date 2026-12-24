import { spawn } from 'node:child_process'
import { existsSync, readdirSync, realpathSync, statSync } from 'node:fs'
import { join, resolve } from 'node:path'
import { port } from '../server/src/stream.js'

const app = '/Applications/Godot.app/Contents/MacOS/Godot'
const godot = process.env.GODOT ?? (existsSync(app) ? app : 'godot')
const project = realpathSync(process.cwd())
// `--path clients/voyage` runs and watches another viewer. Living Type is the default.
const extra = process.argv.slice(2), at = extra.indexOf('--path')
const root = at < 0 ? join(import.meta.dirname, 'living-type') : resolve(extra.splice(at, 2)[1])
const args = ['--path', root, ...extra, '--', '--project=' + project, '--port=' + port]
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

function start() {
  restarting = false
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
