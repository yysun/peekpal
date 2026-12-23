import { constants, closeSync, fstatSync, lstatSync, openSync, readSync, realpathSync } from 'node:fs'
import { basename, join, sep } from 'node:path'
import { Conversation } from './conversation.js'
import { History } from './history.js'
import { storyChatEvidence } from './story-prompt.js'

const MiB = 1024 * 1024
const day = 86_400_000
export const sessionId = /-([\da-f]{8}-(?:[\da-f]{4}-){3}[\da-f]{12})(?:_[a-z\d-]+)?\.jsonl(?:\.zst)?$/i
const decoder = new TextDecoder('utf8', { fatal: true })

export function readBytes(fd, offset, length) {
  const bytes = Buffer.alloc(length)
  let size = 0
  while (size < length) {
    const count = readSync(fd, bytes, size, length - size, offset + size)
    if (!count) break
    size += count
  }
  return bytes.subarray(0, size)
}

// A chat someone had in Codex Desktop, not a subagent, a review or another Codex app.
export function isMainChat(meta, id) {
  return meta?.id === id && meta.originator === 'Codex Desktop' && meta.source === 'vscode' &&
    meta.thread_source === 'user' && !meta.parent_thread_id
}

export function creator(meta) {
  const ids = [meta.creator_account_id, meta.creator_user_id]
  return ids.every(id => typeof id === 'string' && id) ? ids : null
}

export function owner(path, project, root, now) {
  const id = sessionId.exec(basename(path))?.[1]
  if (!id || !path.startsWith(root + sep) || realpathSync(path) !== path) return null
  const fd = openSync(path, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK)
  try {
    const stat = fstatSync(fd)
    const entry = lstatSync(path)
    if (!stat.isFile() || stat.uid !== process.getuid() || stat.nlink !== 1 ||
        stat.ino !== entry.ino || stat.dev !== entry.dev || stat.mtimeMs < now - day) return null
    const start = readBytes(fd, 0, Math.min(stat.size, 64 * 1024))
    const end = start.indexOf(10)
    if (end < 0) return null
    const { type, payload: meta } = JSON.parse(decoder.decode(start.subarray(0, end)))
    if (type !== 'session_meta' || !isMainChat(meta, id) || meta.cwd !== project || !creator(meta)) return null
    return { path, id, owner: creator(meta), stat, bodyStart: end + 1 }
  } finally {
    closeSync(fd)
  }
}

function readHistory(file, budget, label, now, changedAt) {
  const fd = openSync(file.path, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK)
  try {
    const stat = fstatSync(fd)
    if (stat.dev !== file.stat.dev || stat.ino !== file.stat.ino || stat.size < file.stat.size ||
        stat.uid !== file.stat.uid || stat.nlink !== 1) throw new Error('Session file changed')
    const offset = Math.max(file.bodyStart, file.stat.size - Math.min(8 * MiB, budget))
    const bytes = readBytes(fd, offset, file.stat.size - offset)
    const conversation = new Conversation()
    const history = new History(conversation)
    const newEvidence = { records: 0, completedTurns: 0, interruptedTurns: 0, finalAnswers: 0 }
    let priorMessages
    let start = 0
    if (offset > file.bodyStart) {
      conversation.gap()
      const newline = bytes.indexOf(10)
      start = newline < 0 ? bytes.length : newline + 1
    }
    let end
    while ((end = bytes.indexOf(10, start)) !== -1) {
      const line = bytes.subarray(start, end)
      start = end + 1
      if (line.length > 2 * MiB) {
        history.gap()
        continue
      }
      try {
        const row = JSON.parse(decoder.decode(line))
        const appended = changedAt !== undefined && offset + start > changedAt
        if (appended && !priorMessages) {
          priorMessages = new Map(conversation.snapshot(now).entries.map(entry => [entry.id, entry]))
        }
        history.consume(row)
        if (appended && row.type === 'event_msg') {
          newEvidence.records++
          const p = row.payload
          if (p?.type === 'task_complete') newEvidence.completedTurns++
          if (p?.type === 'turn_aborted') newEvidence.interruptedTurns++
          if (p?.type === 'item_completed' && p.item?.type === 'AgentMessage' &&
              p.item.phase === 'final_answer') newEvidence.finalAnswers++
        }
      } catch {
        history.gap()
      }
    }
    const entry = lstatSync(file.path)
    if (stat.ino !== entry.ino || stat.dev !== entry.dev || entry.size < file.stat.size) {
      throw new Error('Session file was replaced')
    }
    const session = history.project(label, now, null, file.owner)
    const snapshot = conversation.snapshot(now)
    const appendedMessages = priorMessages ? snapshot.entries.filter(entry => entry.text &&
      entry.text !== priorMessages.get(entry.id)?.text).map(entry => entry.id) : []
    return { consumed: bytes.length, newEvidence,
      session: session && { ...session, ...snapshot, appendedMessages } }
  } finally {
    closeSync(fd)
  }
}

export function readStoryChatSnapshot(project, codexHome, paths, changed, now = Date.now()) {
  const root = join(realpathSync(codexHome), 'sessions')
  const allowed = []
  for (const path of paths) {
    try {
      const file = owner(path, project, root, now)
      if (file) allowed.push(file)
    } catch {
      // The latest file can vanish or move to the archived directory during observation.
    }
  }
  if (new Set(allowed.map(file => JSON.stringify(file.owner))).size > 1) {
    throw new Error('Mixed Codex archive creators')
  }
  const sessions = []
  const changedPaths = new Map(changed.map(({ path, offset }) => [path, offset]))
  const changedSessions = []
  const appendedEvidence = []
  let budget = 32 * MiB
  for (const [index, file] of allowed.entries()) {
    if (budget <= 0) break
    try {
      const changedAt = changedPaths.get(file.path)
      const { consumed, session, newEvidence } = readHistory(file, budget, index + 1, now, changedAt)
      budget -= consumed
      if (!session) continue
      sessions.push({ ...session, progress: undefined, answer: undefined })
      if (changedPaths.has(file.path) && (newEvidence.records || session.appendedMessages.length)) {
        changedSessions.push(session.id)
        appendedEvidence.push({ session: session.id, ...newEvidence })
      }
    } catch {
      // Missing or replaced files cannot contribute to the story.
    }
  }
  return { sessions, loading: 0, unavailable: allowed.length - sessions.length, changedSessions, appendedEvidence }
}

export function readStoryChats(project, codexHome, paths, changed, now) {
  const snapshot = readStoryChatSnapshot(project, codexHome, paths, changed, now)
  const { changedSessions, appendedEvidence } = snapshot
  return { ...storyChatEvidence(snapshot), changedSessions, appendedEvidence }
}
