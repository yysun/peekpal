import { lstat, readdir } from 'node:fs/promises'
import { join } from 'node:path'

const day = 86_400_000

async function list(path, options) {
  try {
    return await readdir(path, { ...options, withFileTypes: true })
  } catch (error) {
    if (error.code === 'ENOENT') return []
    throw error
  }
}

// Claude keeps main chats one level down. Deeper files belong to subagents and tools.
async function claudeEntries(root) {
  const folders = (await list(join(root, 'projects'))).filter(entry => entry.isDirectory())
  return (await Promise.all(folders.map(entry => list(join(entry.parentPath, entry.name))))).flat()
}

export async function sessionFiles({ codexHome, claudeHome }, now = Date.now()) {
  const entries = (await Promise.all([
    list(join(codexHome, 'sessions'), { recursive: true }), claudeEntries(claudeHome),
  ])).flat()
  const files = await Promise.all(entries.filter(entry => entry.isFile() && entry.name.endsWith('.jsonl'))
    .map(async entry => {
      const path = join(entry.parentPath, entry.name)
      try {
        const stat = await lstat(path)
        if (stat.isFile() && stat.uid === process.getuid() && stat.nlink === 1 && stat.mtimeMs >= now - day) {
          return { path, identity: stat.dev + ':' + stat.ino, size: stat.size, time: stat.mtimeMs }
        }
      } catch (error) {
        if (error.code !== 'ENOENT') throw error
      }
      return null
    }))
  return new Map(files.filter(Boolean).sort((a, b) => b.time - a.time || a.path.localeCompare(b.path))
    .map(file => [file.path, file]))
}
