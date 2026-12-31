// A detached viewer may need a new scene or a helper long after npm evicts
// its installation. Share one immutable copy per build across all workspaces.
import { createHash, randomBytes } from 'node:crypto'
import { lstatSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, renameSync, rmdirSync,
  rmSync, unlinkSync, utimesSync, writeFileSync } from 'node:fs'
import { dirname, join } from 'node:path'

function collect(root, files, prefix = '') {
  for (const entry of readdirSync(join(root, prefix), { withFileTypes: true })) {
    if (['.godot', '.DS_Store', '.git', 'node_modules'].includes(entry.name) || /\.(uid|import)$/.test(entry.name)) continue
    const path = join(prefix, entry.name)
    if (entry.isDirectory()) collect(root, files, path)
    else if (entry.isFile()) files.set(path, readFileSync(join(root, path)))
    else throw Error('Unsupported PeekPal app entry: ' + path)
  }
}

const users = '.peekpal-viewers'
const week = 7 * 24 * 60 * 60 * 1000
const inspect = path => lstatSync(path, { throwIfNoEntry: false })

// Creating a reservation and removing its empty parent are mutually exclusive
// filesystem operations. Never recreate a missing parent on a published build.
function reserve(path, token) {
  try {
    if (!inspect(path)?.isDirectory() || !inspect(join(path, 'project.godot'))?.isFile() ||
        !inspect(join(path, users))?.isDirectory()) return false
    const now = new Date()
    utimesSync(path, now, now)
    writeFileSync(join(path, users, token), '', { flag: 'wx' })
    return true
  } catch { return false }
}

export function viewerCopy(source, root) {
  // Write exactly the bytes we hashed, even if npm replaces the source mid-launch.
  const files = new Map()
  collect(source, files)
  for (const path of ['project.godot', 'main.tscn', 'kart/kit/race.scn', 'kart/kit/race-future.scn']) {
    if (!files.has(join(path))) throw Error('Incomplete PeekPal installation. Missing ' + path)
  }
  const hash = createHash('sha256')
  for (const path of [...files.keys()].sort()) {
    const data = files.get(path)
    hash.update(JSON.stringify([path, data.length])).update(data)
  }
  const target = join(root, hash.digest('hex'))
  const token = randomBytes(16).toString('hex')
  if (reserve(target, token)) return { path: target, token }

  mkdirSync(root, { recursive: true, mode: 0o700 })
  const stage = mkdtempSync(join(root, 'build-'))
  try {
    for (const [path, data] of files) {
      mkdirSync(dirname(join(stage, path)), { recursive: true })
      writeFileSync(join(stage, path), data)
    }
    mkdirSync(join(stage, users))
    writeFileSync(join(stage, users, token), '', { flag: 'wx' })
    try { renameSync(stage, target) } catch {
      // Another workspace may have published first, or a cleaner has claimed
      // the old path and may still move it. Never take over a claimed path.
      if (reserve(target, token)) return { path: target, token }
      const alternate = join(root, randomBytes(32).toString('hex'))
      renameSync(stage, alternate)
      return { path: alternate, token }
    }
    return { path: target, token }
  } finally {
    rmSync(stage, { recursive: true, force: true, maxRetries: 5 })
  }
}

// Call only when setup failed before the OS could have started a viewer.
export function cancelReservation({ path, token }) {
  try { unlinkSync(join(path, users, token)) } catch {} // Uncertain stays protected.
}

// Each viewer replaces its own pending token with token.PID. A missing PID,
// denied probe or reused process number is never proof that a viewer exited.
function releaseExited(dir) {
  for (const file of readdirSync(dir, { withFileTypes: true })) {
    const match = /^([a-f0-9]{32})\.([1-9]\d*)$/.exec(file.name)
    if (!file.isFile() || !match) continue
    try { process.kill(Number(match[2]), 0) } catch (error) {
      if (error.code === 'ESRCH') unlinkSync(join(dir, file.name))
    }
  }
}

// The marker survives a partial recursive removal. Never recurse into the
// container itself, or trust a directory solely because it has a familiar name.
function discard(retired) {
  const marker = join(retired, '.peekpal-retired')
  if (!inspect(retired)?.isDirectory() || !inspect(marker)?.isFile()) return
  const copy = join(retired, 'copy')
  const info = inspect(copy)
  if (info && !info.isDirectory()) return
  if (info) rmSync(copy, { recursive: true })
  unlinkSync(marker)
  rmdirSync(retired)
}

// Run only after a new production window has started. Cleanup is optional.
export function cleanViewerCopies(current) {
  const root = dirname(current)
  try {
    if (!inspect(root)?.isDirectory()) return
    const others = []
    for (const entry of readdirSync(root, { withFileTypes: true })) {
      if (!entry.isDirectory()) continue
      const path = join(root, entry.name)
      if (/^retired-[a-f0-9]{64}$/.test(entry.name)) {
        try { discard(path) } catch {} // Retry a locked file next launch.
        continue
      }
      if (!/^[a-f0-9]{64}$/.test(entry.name)) continue
      const dir = join(path, users)
      const info = inspect(path)
      if (!info?.isDirectory() || !inspect(dir)?.isDirectory() || !inspect(join(path, 'project.godot'))?.isFile()) continue
      if (path === current) releaseExited(dir)
      else others.push({ path, dir, used: info.mtimeMs })
    }
    others.sort((a, b) => b.used - a.used)
    const cutoff = Date.now() - week
    for (const { path, dir, used } of others.slice(1)) {
      if (used >= cutoff) continue
      try {
        releaseExited(dir)
        if (inspect(path)?.mtimeMs !== used) continue
        const retired = join(root, 'retired-' + randomBytes(32).toString('hex'))
        rmdirSync(dir) // Only the winner can move this build. New reservations now fail.
        let created = false
        try {
          mkdirSync(retired)
          created = true
          renameSync(path, join(retired, 'copy'))
        } catch {
          // Restore the gate after a transient sharing violation.
          mkdirSync(dir)
          utimesSync(path, new Date(), new Date(used))
          if (created) rmdirSync(retired)
          continue
        }
        writeFileSync(join(retired, '.peekpal-retired'), '', { flag: 'wx' })
        discard(retired)
      } catch {} // Still in use, already retired, or inaccessible.
    }
  } catch {} // Never fail a launch because the cache could not be inspected.
}
