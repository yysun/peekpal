// Run a Godot viewer and restart it when its sources are saved.
import { spawn } from 'node:child_process'
import { readdirSync, statSync } from 'node:fs'
import { join } from 'node:path'

const source = /\.(gd|gdshader|gdshaderinc|tscn|scn|tres|res|godot|theme|json|svg|png|jpe?g|webp|ttf|otf|wav|ogg|mp3|glb|gltf)$/i

// Poll this small source tree so saves work even when native file events are unavailable.
function snapshot(dir, files = new Map()) {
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

export function restartOnSave({ label, root, program, args, prepare = () => {}, onStart = () => {}, onExit = () => {} }) {
  let viewer, forceKill
  let previous = snapshot(root)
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
    onExit()
    console.error(label, error.message)
    process.exitCode = 1
    shutdown()
  }

  function start() {
    restarting = false
    try { prepare() } catch (error) { return fail(error) }
    viewer = spawn(program, args, { stdio: 'inherit' })
    viewer.on('error', fail)
    onStart(viewer.pid)
    viewer.once('close', (code, signal) => {
      onExit()
      clearTimeout(forceKill)
      forceKill = viewer = undefined
      if (stopping || pending) return
      if (restarting) start()
      else console.log(`${label} Viewer exited (${signal ?? code}). Waiting for a save.`)
    })
  }

  const watcher = setInterval(() => {
    let current
    try { current = snapshot(root) } catch (error) {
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
    console.log(label, 'Files changed. Restarting viewer.')
    restarting = true
    if (viewer) stopViewer()
    else start()
  }, 250)
  process.on('SIGINT', shutdown)
  process.on('SIGTERM', shutdown)
  console.log(label, 'Watching', root, '(Ctrl+C to stop)')
  start()
}
