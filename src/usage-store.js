// The private history of what the chats did: ids, folders, model names, fixed kinds and numbers.
// Never save text, commands or tool names here. Totals and costs are worked out when read.
import { createHash } from 'node:crypto'
import { closeSync, constants, fstatSync, lstatSync, mkdirSync, openSync, realpathSync } from 'node:fs'
import { homedir } from 'node:os'
import { basename, join, resolve, sep } from 'node:path'
import { DatabaseSync } from 'node:sqlite'
import { constants as zlib, zstdDecompressSync } from 'node:zlib'
import { readHistory, rebuildEvents } from './activity.js'
import { creator, isMainChat, readBytes, sessionId } from './read-story-chats.js'
import { allSessionFiles } from './session-files.js'

const MiB = 1024 * 1024
const version = 1
const schema = `
  CREATE TABLE files (path TEXT PRIMARY KEY, identity TEXT NOT NULL, size INTEGER NOT NULL, time REAL NOT NULL,
    state TEXT NOT NULL, folder TEXT, owner TEXT, unreadable INTEGER NOT NULL) STRICT;
  CREATE TABLE events (id INTEGER PRIMARY KEY, app TEXT NOT NULL, chat TEXT NOT NULL, turn TEXT NOT NULL,
    event TEXT NOT NULL, at INTEGER NOT NULL, source TEXT NOT NULL, facts TEXT NOT NULL,
    UNIQUE (app, event, source)) STRICT;
  CREATE INDEX events_by_turn ON events (app, turn, at);
  PRAGMA user_version = ${version};`

export function storePath() {
  return join(resolve(process.env.PEEKPAL_HOME || join(homedir(), '.peekpal')), 'usage.sqlite')
}

export function openStore({ write = false } = {}) {
  const path = storePath()
  if (write) {
    mkdirSync(resolve(path, '..'), { recursive: true, mode: 0o700 })
    closeSync(openSync(path, constants.O_RDWR | constants.O_CREAT | constants.O_NOFOLLOW, 0o600))
  }
  const stat = lstatSync(path)
  if (!stat.isFile() || stat.uid !== process.getuid() || stat.nlink !== 1 || (stat.mode & 0o077)) {
    throw new Error('The usage store must be a private file owned by you')
  }
  // Not opened read-only: a reader must be able to clean up after an export that was killed.
  const db = new DatabaseSync(path)
  try {
    db.exec('PRAGMA busy_timeout = 10000')
    if (!write) db.exec('PRAGMA query_only = ON')
    if (write) {
      transaction(db, () => {
        if (db.prepare('PRAGMA user_version').get().user_version === 0) db.exec(schema)
      })
    }
    if (db.prepare('PRAGMA user_version').get().user_version !== version) {
      throw new Error('The usage store was made by another PeekPal version')
    }
    return db
  } catch (error) {
    db.close()
    throw error
  }
}

function transaction(db, work) {
  db.exec('BEGIN IMMEDIATE')
  try {
    work()
    db.exec('COMMIT')
  } catch (error) {
    db.exec('ROLLBACK')
    throw error
  }
}

// Read only as far as the listed size, so a chat that is still growing is picked up again next time.
function readFile(file, limit = file.size) {
  if (realpathSync(file.path) !== file.path) throw new Error('Chat file moved')
  const fd = openSync(file.path, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK)
  try {
    const stat = fstatSync(fd)
    if (!stat.isFile() || stat.uid !== process.getuid() || stat.nlink !== 1 || stat.size < file.size ||
        stat.dev + ':' + stat.ino !== file.identity) throw new Error('Chat file changed')
    const size = Math.min(limit, file.size)
    const bytes = readBytes(fd, 0, size)
    if (bytes.length !== size) throw new Error('Chat file changed')
    if (!file.path.endsWith('.zst')) return bytes
    if (size < file.size) return zstdDecompressSync(bytes, { finishFlush: zlib.ZSTD_e_flush })
    const unpacked = zstdDecompressSync(bytes)
    // Node unpacks a cut-off file without complaint. A whole chat ends with a complete row.
    if (unpacked.at(-1) !== 10) throw new Error('Chat file is incomplete')
    return unpacked
  } finally {
    closeSync(fd)
  }
}

function* lines(bytes) {
  let start = 0
  let end
  while ((end = bytes.indexOf(10, start)) !== -1) {
    yield bytes.subarray(start, end)
    start = end + 1
  }
}

// Which chat this is, and whether it may be saved. The account is kept only as a hash.
function describeCodex(file) {
  const id = sessionId.exec(basename(file.path))?.[1]
  const [first] = lines(readFile(file, MiB))
  if (!id || !first) return { state: 'other' }
  const { type, payload: meta } = JSON.parse(first.toString('utf8'))
  if (type !== 'session_meta' || !isMainChat(meta, id) || typeof meta.cwd !== 'string') return { state: 'other' }
  const ids = creator(meta)
  if (!ids) return { state: 'refused' }
  return { state: 'read', folder: meta.cwd, owner: createHash('sha256').update(JSON.stringify(ids)).digest('hex') }
}

export async function exportUsage(homes) {
  const listed = await allSessionFiles(homes)
  const db = openStore({ write: true })
  const result = { read: 0, added: 0, unreadable: 0, unavailable: 0, refused: 0, mixed: 0 }
  try {
    const known = db.prepare('SELECT * FROM files WHERE path = ?')
    const remember = db.prepare('INSERT OR REPLACE INTO files VALUES (?, ?, ?, ?, ?, ?, ?, ?)')
    const add = db.prepare('INSERT OR IGNORE INTO events (app, chat, turn, event, at, source, facts) VALUES (?, ?, ?, ?, ?, ?, ?)')
    const save = (file, { state, folder = null, owner = null }, unreadable = 0) =>
      remember.run(file.path, file.identity, file.size, file.time, state, folder, owner, unreadable)
    const waiting = []
    const owners = new Map()
    const other = []

    for (const [app, files] of Object.entries(listed)) {
      for (const file of files.values()) {
        const row = known.get(file.path)
        const same = row && row.identity === file.identity && row.size === file.size && row.time === file.time
        let about = same ? row : { state: 'read' }
        if (!same && app === 'codex') {
          try {
            about = describeCodex(file)
          } catch {
            result.unavailable++
            continue
          }
        }
        if (about.state === 'refused') result.refused++
        if (about.owner) owners.set(about.folder, (owners.get(about.folder) ?? new Set()).add(about.owner))
        if (same) continue
        if (about.state === 'read') waiting.push({ app, file, about })
        else other.push({ file, about })
      }
    }
    if (other.length) transaction(db, () => { for (const { file, about } of other) save(file, about) })

    // Oldest first, so a copied chat normally follows its original.
    for (const { app, file, about } of waiting.sort((a, b) => a.file.time - b.file.time)) {
      // As in live activity, two Codex accounts in one folder are refused.
      if (owners.get(about.folder)?.size > 1) {
        result.mixed++
        continue
      }
      try {
        const { facts, unreadable } = readHistory(app, about.folder, lines(readFile(file)))
        const chat = app === 'codex' ? sessionId.exec(basename(file.path))[1] : basename(file.path, '.jsonl')
        let added = 0
        transaction(db, () => {
          for (const fact of facts) {
            added += Number(add.run(app, chat, fact.turn, fact.event, fact.at, fact.source, JSON.stringify(fact.facts)).changes)
          }
          save(file, about, unreadable)
        })
        result.read++
        result.added += added
        result.unreadable += unreadable
      } catch (error) {
        // A chat can move or disappear while it is read. A broken store must stop the export.
        if (error.code === 'ERR_SQLITE_ERROR' && !/constraint/i.test(error.message)) throw error
        result.unavailable++
      }
    }
    return result
  } finally {
    db.close()
  }
}

const parsed = row => ({ ...row, facts: JSON.parse(row.facts) })

export function* savedEvents(db) {
  for (const row of db.prepare('SELECT * FROM events ORDER BY app, turn, at, id').iterate()) yield parsed(row)
}

export const historyLimit = 50_000

// Live rules decide the project: Claude turns may start in a subfolder, Codex chats may not.
export function readUsageHistory(db, project, since) {
  const rows = db.prepare(`
    SELECT e.* FROM events s JOIN events e ON e.app = s.app AND e.turn = s.turn
    WHERE s.event = 'turn.started'
      AND (s.facts ->> 'folder' = $project
        OR (s.app = 'claude' AND substr(s.facts ->> 'folder', 1, length($prefix)) = $prefix))
      AND EXISTS (SELECT 1 FROM events r WHERE r.app = s.app AND r.turn = s.turn AND r.at > $since)
    ORDER BY e.at, e.id`).all({ $project: project, $prefix: project + sep, $since: since }).map(parsed)
  const events = rebuildEvents(rows, since)
  const skipped = Math.max(0, events.length - historyLimit)
  return { skipped, events: events.slice(skipped) }
}
