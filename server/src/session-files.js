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
  return inspect(entries.filter(entry => entry.name.endsWith('.jsonl')), now - day)
}

// Everything still on disk. Codex compresses older chats and moves archived ones to another folder.
export async function allSessionFiles({ codexHome, claudeHome }) {
  const [current, archived, claude] = await Promise.all([
    list(join(codexHome, 'sessions'), { recursive: true }),
    list(join(codexHome, 'archived_sessions'), { recursive: true }), claudeEntries(claudeHome),
  ])
  const codex = [...current, ...archived].filter(entry => /\.jsonl(?:\.zst)?$/.test(entry.name))
  return { codex: await inspect(codex), claude: await inspect(claude.filter(entry => entry.name.endsWith('.jsonl'))) }
}

async function inspect(entries, since = 0) {
  const files = await Promise.all(entries.filter(entry => entry.isFile())
    .map(async entry => {
      const path = join(entry.parentPath, entry.name)
      try {
        const stat = await lstat(path)
        if (stat.isFile() && stat.uid === process.getuid() && stat.nlink === 1 && stat.mtimeMs >= since) {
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
