// A detached viewer may need a new scene or a helper long after npm evicts
// its installation. Share one immutable copy per build across all workspaces.
import { createHash } from 'node:crypto'
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, renameSync, rmSync, writeFileSync } from 'node:fs'
import { createRequire } from 'node:module'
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

export function viewerCopy(source, root) {
  // Write exactly the bytes we hashed, even if npm replaces the source mid-launch.
  const files = new Map()
  collect(source, files)
  for (const path of ['project.godot', 'main.tscn', 'kart/kit/race.scn', 'kart/kit/race-future.scn']) {
    if (!files.has(join(path))) throw Error('Incomplete PeekPal installation. Missing ' + path)
  }
  // smol-toml ships a self-contained CommonJS build. Settings can still edit
  // Codex environments after npm evicts the original installation.
  if (files.has(join('scripts', 'shortcuts.mjs'))) {
    const parser = createRequire(import.meta.url).resolve('smol-toml')
    files.set(join('node_modules', 'smol-toml', 'index.js'), readFileSync(parser))
  }
  const hash = createHash('sha256')
  for (const path of [...files.keys()].sort()) {
    const data = files.get(path)
    hash.update(JSON.stringify([path, data.length])).update(data)
  }
  const target = join(root, hash.digest('hex'))
  const ready = () => existsSync(join(target, 'project.godot'))
  if (ready()) return target

  mkdirSync(root, { recursive: true, mode: 0o700 })
  const stage = mkdtempSync(join(root, 'build-'))
  try {
    for (const [path, data] of files) {
      mkdirSync(dirname(join(stage, path)), { recursive: true })
      writeFileSync(join(stage, path), data)
    }
    try { renameSync(stage, target) } catch (error) {
      // Different workspaces have independent launch locks.
      if (!ready()) throw error
    }
    return target
  } finally {
    rmSync(stage, { recursive: true, force: true, maxRetries: 5 })
  }
}
