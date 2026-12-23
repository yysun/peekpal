import { lstat, readdir } from 'node:fs/promises'
import { join } from 'node:path'

const day = 86_400_000

export async function sessionFiles(root, now = Date.now()) {
  let entries
  try {
    entries = await readdir(join(root, 'sessions'), { recursive: true, withFileTypes: true })
  } catch (error) {
    if (error.code === 'ENOENT') return new Map()
    throw error
  }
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
