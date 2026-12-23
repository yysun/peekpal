// A single read-only Codex Desktop reader per foreground server. Verify the
// index on both sides of each pass so revoked membership can't publish a turn.
import { constants, openSync, closeSync, readSync, fstatSync, lstatSync, realpathSync } from 'node:fs'
import { join, basename } from 'node:path'
import { createHash } from 'node:crypto'
import { DatabaseSync } from 'node:sqlite'
import { Conversation } from './conversation.js'
import { History } from './history.js'

const MiB = 1024 * 1024
const desktop = "originator='Codex Desktop' AND source='vscode'"
const fileId = s => [s.dev, s.ino, s.birthtimeMs].join(':')
const decoder = new TextDecoder('utf8', { fatal: true })

function check(path) {
  const s = lstatSync(path)
  if (s.uid !== process.getuid() || !s.isFile() || s.nlink !== 1 || realpathSync(path) !== path) {
    throw new Error('Unsafe archive file')
  }
  return s
}

function readFile(path, fn) {
  const stamp = check(path)
  const fd = openSync(path, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK)
  try {
    if (fileId(fstatSync(fd)) !== fileId(stamp)) throw new Error('File changed')
    const result = fn(fd, stamp)
    const end = check(path)
    if (fileId(end) !== fileId(stamp) || end.size < stamp.size) throw new Error('File replaced')
    return result
  } finally {
    closeSync(fd)
  }
}

function inventory(root, project, now) {
  const path = join(root, 'state_5.sqlite')
  const identity = readFile(path, (fd, stamp) => {
    const header = Buffer.alloc(20)
    if (readSync(fd, header) !== 20) throw new Error('Missing index header')
    // Do not let a read-only open create missing WAL sidecars.
    if (header[18] === 2 || header[19] === 2) {
      check(path + '-wal')
      check(path + '-shm')
    }
    return fileId(stamp)
  })
  const db = new DatabaseSync(path, { readOnly: true, allowExtension: false })
  try {
    db.exec('PRAGMA query_only=ON; PRAGMA trusted_schema=OFF; PRAGMA temp_store=MEMORY; BEGIN')
    const creators = db.prepare('SELECT DISTINCT creator_account_id, creator_user_id FROM threads WHERE ' +
      desktop + " AND creator_account_id<>'' AND creator_user_id<>'' LIMIT 2").all()
    if (creators.length !== 1 || fileId(check(path)) !== identity) throw new Error('Ambiguous archive')
    const { creator_account_id: account, creator_user_id: user } = creators[0]
    const seconds = Math.floor(now / 1000)
    const tokens = db.prepare('PRAGMA table_info(threads)').all().some(c => c.name === 'tokens_used')
      ? 'tokens_used' : 'NULL'
    const rows = db.prepare('SELECT id, rollout_path AS path, ' + tokens + ' AS tokens FROM threads t WHERE ' +
      desktop + " AND thread_source='user' AND archived=0 AND attached_thread_parent_id IS NULL " +
      'AND NOT EXISTS (SELECT 1 FROM thread_spawn_edges s WHERE s.child_thread_id=t.id) ' +
      'AND creator_account_id=? AND creator_user_id=? AND cwd=? AND recency_at BETWEEN ? AND ? ' +
      'ORDER BY recency_at DESC, id').all(account, user, project, seconds - 86400, seconds)
    return { scope: JSON.stringify([identity, account, user]), creators: [account, user], rows }
  } finally {
    db.close()
  }
}

function fingerprint(bytes, start) {
  return { start, length: bytes.length, hash: createHash('sha256').update(bytes).digest('hex') }
}

function unchanged(fd, sample) {
  const data = Buffer.alloc(sample.length)
  return readSync(fd, data, 0, sample.length, sample.start) === sample.length &&
    fingerprint(data, sample.start).hash === sample.hash
}

// Hold bytes across reads until the newline, including split UTF-8. Reject
// oversized headers and skip oversized body records without growing memory.
class Cursor {
  offset = 0
  #header
  #edge
  #skip = false
  #fragment = Buffer.alloc(0)

  constructor(id, path, stamp, label, transcripts) {
    this.id = id
    this.path = path
    this.stamp = stamp
    this.label = label
    this.conversation = transcripts ? new Conversation() : null
    this.history = new History(this.conversation)
  }

  matches(path, s) {
    return path === this.path && fileId(s) === fileId(this.stamp) && (s.size > this.stamp.size ||
      (s.size === this.stamp.size && s.mtimeMs === this.stamp.mtimeMs))
  }

  // Size alone cannot distinguish an append from an in-place rewrite.
  get checkBytes() {
    return this.#header ? this.#header.length + this.#edge.length : 0
  }

  verifyAppend(fd) {
    return this.#header && unchanged(fd, this.#header) && unchanged(fd, this.#edge)
  }

  #line(bytes, project) {
    let row
    try {
      row = JSON.parse(decoder.decode(bytes))
    } catch {
      if (!this.#header) throw new Error('Bad header')
      this.history.gap()
      return
    }
    if (!this.#header) {
      const p = row?.payload
      if (row?.type !== 'session_meta' || p?.id !== this.id || p.originator !== 'Codex Desktop' ||
          p.cwd !== project) throw new Error('Unverified history')
      this.#header = fingerprint(Buffer.concat([bytes, Buffer.from([10])]), 0)
    } else {
      if (row?.type === 'session_meta') throw new Error('Unexpected header')
      this.history.consume(row)
    }
  }

  read(fd, limit, project) {
    const chunk = Buffer.alloc(Math.min(256 * 1024, limit))
    while (limit > 0) {
      const n = readSync(fd, chunk, 0, Math.min(chunk.length, limit), this.offset)
      if (!n) throw new Error('Short read')
      this.offset += n
      limit -= n
      const bytes = chunk.subarray(0, n)
      if (!limit) {
        const edge = bytes.subarray(-4096)
        this.#edge = fingerprint(edge, this.offset - edge.length)
      }
      let from = 0
      while (from < n) {
        const end = bytes.indexOf(10, from)
        const part = bytes.subarray(from, end < 0 ? n : end)
        if (this.#fragment.length + part.length > 2 * MiB) {
          if (!this.#header) throw new Error('Large header')
          this.#skip = true
        }
        if (!this.#skip) {
          if (end < 0) this.#fragment = Buffer.concat([this.#fragment, part])
          else this.#line(this.#fragment.length ? Buffer.concat([this.#fragment, part]) : part, project)
        }
        if (end < 0) break
        if (this.#skip) this.history.gap()
        this.#fragment = Buffer.alloc(0)
        this.#skip = false
        from = end + 1
      }
    }
  }
}

export class Archive {
  #scope
  #creators
  #next = 1
  #cache = new Map()

  constructor(root, project, { transcripts = false } = {}) {
    this.root = realpathSync(root)
    this.project = realpathSync(project)
    this.transcripts = transcripts
  }

  #inventory(now) {
    const { scope, creators, rows } = inventory(this.root, this.project, now)
    this.#scope ??= scope
    if (scope !== this.#scope) throw new Error('Archive identity changed')
    this.#creators = creators
    return new Map(rows.map(row => [row.id, row]))
  }

  poll(now = Date.now()) {
    const start = this.#inventory(now)
    let budget = 32 * MiB
    const next = new Map()
    const deferred = new Set()
    for (const [id, row] of start) {
      try {
        const path = row.path
        if (!/^[\da-f]{8}-(?:[\da-f]{4}-){3}[\da-f]{12}$/i.test(id) ||
            !path.startsWith(join(this.root, 'sessions') + '/') ||
            !new RegExp('-' + id + '(?:_[A-Za-z0-9-]+)?\\.jsonl$').test(basename(path))) continue
        readFile(path, (fd, stamp) => {
          let c = this.#cache.get(id)
          let allowance = Math.min(budget, 8 * MiB)
          if (!c?.matches(path, stamp)) c = undefined
          if (c && stamp.size > c.stamp.size) {
            if (c.checkBytes > allowance) {
              deferred.add(id)
              next.set(id, c)
              return
            }
            allowance -= c.checkBytes
            budget -= c.checkBytes
            if (!c.verifyAppend(fd)) c = undefined
          }
          c ??= new Cursor(id, path, stamp, this.#next++, this.transcripts)
          c.stamp = stamp
          const bytes = Math.min(stamp.size - c.offset, allowance)
          budget -= bytes
          if (bytes) c.read(fd, bytes, this.project)
          next.set(id, c)
        })
      } catch {
        // One missing, replaced or unreadable history must not revive old text.
        next.delete(id)
      }
    }
    const finish = this.#inventory(now)
    this.#cache.clear()
    const sessions = []
    const transcripts = new Map()
    let loading = 0
    for (const [id, c] of next) {
      const row = finish.get(id)
      if (row?.path !== c.path) continue
      this.#cache.set(id, c)
      if (deferred.has(id) || c.offset < c.stamp.size) {
        loading++
        continue
      }
      const entry = c.history.project(c.label, now, row.tokens, this.#creators)
      if (entry) {
        sessions.push(entry)
        if (c.conversation) transcripts.set(c.label, c.conversation.snapshot(now))
      }
    }
    sessions.sort((a, b) => a.id - b.id)
    const result = { sessions, loading, unavailable: finish.size - loading - sessions.length }
    if (this.transcripts) result.transcripts = transcripts
    return result
  }
}
