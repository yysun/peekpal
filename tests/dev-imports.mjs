// Reuse Godot's generated files only. Each watcher owns its running project,
// and briefly takes the checkout's idle cache by rename while restoring it.
import { createHash } from 'node:crypto'
import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, renameSync, rmSync, statSync, writeFileSync } from 'node:fs'
import { join, sep } from 'node:path'

function digest(root, engine) {
  const hash = createHash('sha256').update(JSON.stringify(engine ?? null))
  for (const path of readdirSync(root, { recursive: true, withFileTypes: true })) {
    if (path.isDirectory()) continue
    const file = join(path.parentPath, path.name)
    const data = readFileSync(file)
    // Plain scripts load from source. Named classes and editor tools can
    // affect the class registry or imported resources, so keep their bytes.
    const plain = engine && file.endsWith('.gd') && !/\bclass_name\b|@tool/.test(data.toString())
    hash.update(JSON.stringify([file.slice(root.length), plain ? null : createHash('sha256').update(data).digest('hex')]))
  }
  return hash.digest('hex')
}

export function importAssets(stage, cache, engine, runImport) {
  const key = digest(stage, engine)
  mkdirSync(cache, { recursive: true })
  const idle = join(cache, 'ready')
  const work = mkdtempSync(join(cache, 'use-'))
  const slot = join(work, 'snapshot')
  const files = join(slot, 'files')
  try {
    try { renameSync(idle, slot) } catch (error) {
      if (error.code !== 'ENOENT') throw error
    }
    const marker = join(slot, key)
    if (existsSync(marker) && existsSync(files) && readFileSync(marker, 'utf8') === digest(files)) {
      cpSync(files, stage, { recursive: true })
    } else {
      rmSync(slot, { recursive: true, force: true })
      if (!runImport()) return
      cpSync(stage, files, { recursive: true, filter: from =>
        from === stage || from.startsWith(join(stage, '.godot') + sep) || /\.(uid|import)$/.test(from) ||
        statSync(from).isDirectory() })
      writeFileSync(marker, digest(files))
    }
    try { renameSync(slot, idle) } catch (error) {
      if (!existsSync(idle)) throw error // Another watcher published first.
    }
  } finally {
    rmSync(work, { recursive: true, force: true, maxRetries: 5 })
  }
}
