// Read recent Claude Code turns for one project. Only what the person typed and what Claude
// said back is kept. Tool payloads, thinking, notifications and subagents are skipped.
import { closeSync, constants, fstatSync, existsSync, lstatSync, openSync, realpathSync } from 'node:fs'
import { dirname, join, resolve, sep } from 'node:path'
import { Conversation } from './conversation.js'
import { readBytes } from './read-story-chats.js'

const MiB = 1024 * 1024
const day = 86_400_000
export const editTools = new Set(['Edit', 'Write', 'MultiEdit', 'NotebookEdit'])
const injected = /<(system-reminder|local-command-[a-z]+|ide_[a-z]+)>[\s\S]*?<\/\1>/g

// Normal subfolders belong to the project. A nested Git worktree has
// its own checkout and its own conversations, even under .claude/worktrees.
export function inWorkspace(project, cwd) {
  if (cwd === project) return true
  if (typeof cwd !== 'string' || !cwd.startsWith(project + sep) || resolve(cwd) !== cwd) return false
  for (let dir = cwd; dir !== project; dir = dirname(dir)) {
    if (existsSync(join(dir, '.git'))) return false
  }
  return true
}

export function typed(row) {
  const { content } = row.message
  if (Array.isArray(content) && content.some(part => part?.type === 'tool_result')) return null
  const text = (typeof content === 'string' ? content
    : (content ?? []).filter(part => part?.type === 'text').map(part => part.text).join('\n'))
    .replace(injected, '').replace(/<\/?pasted_content[^>]*>/g, '').trim()
  if (text.startsWith('[Request interrupted')) return { interrupted: true }
  // Older records have no origin, so anything that opens with a tag is not treated as typed.
  if (row.isMeta || row.isCompactSummary || (row.origin && row.origin.kind !== 'human') || !text || text.startsWith('<')) return null
  return { text }
}

// Screenshots can push the prompt that opened a long turn out of the part that is read.
// Without it nobody can tell which project the turn belongs to, so look further back for it.
function openingPrompt(fd, end) {
  const limit = Math.max(0, end - 64 * MiB)
  let rest = Buffer.alloc(0)
  while (end > limit) {
    const from = Math.max(limit, end - 4 * MiB)
    const bytes = Buffer.concat([readBytes(fd, from, end - from), rest])
    end = from
    let stop = bytes.length
    while (stop > 0) {
      const newline = bytes.lastIndexOf(10, stop - 1)
      if (newline < 0 && from > 0) break
      const line = bytes.subarray(newline + 1, stop)
      stop = Math.max(newline, 0)
      if (line.length > 2 * MiB || !line.includes('"user"')) continue
      try {
        const row = JSON.parse(line.toString('utf8'))
        if (row?.type === 'user' && !row.isSidechain && row.message &&
            Number.isFinite(Date.parse(row.timestamp)) && typed(row)?.text) return row
      } catch {}
    }
    rest = bytes.subarray(0, stop)
  }
  return null
}

function readSession(path, project, budget, changedAt, now) {
  const fd = openSync(path, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK)
  try {
    const stat = fstatSync(fd)
    if (!stat.isFile() || stat.uid !== process.getuid() || stat.nlink !== 1 || stat.mtimeMs < now - day) return null
    const offset = Math.max(0, stat.size - Math.min(8 * MiB, budget))
    const bytes = readBytes(fd, offset, stat.size - offset)
    const conversation = new Conversation()
    const calls = new Map()
    const appended = { records: 0, completedTurns: 0, interruptedTurns: 0, finalAnswers: 0 }
    const operations = () => ({ passed: 0, failed: 0 })
    let commands = operations()
    let edits = operations()
    let inProject = false
    let state
    let updated = 0
    let worded // The last reply with text of its own.
    let before
    let start = offset ? bytes.indexOf(10) + 1 : 0
    if (offset) conversation.gap()
    function begin(row, text) {
      // Claude's folder moves with every `cd`, so a turn belongs to the folder it started in.
      inProject = inWorkspace(project, row.cwd)
      if (!inProject) return
      conversation.start()
      conversation.user(text, Date.parse(row.timestamp), 'event', row.uuid)
      state = 'active'
      commands = operations()
      edits = operations()
    }
    const opening = offset ? openingPrompt(fd, offset + start) : null
    if (opening) begin(opening, typed(opening).text)
    let end
    while ((end = bytes.indexOf(10, start)) !== -1) {
      const line = bytes.subarray(start, end)
      start = end + 1
      if (line.length > 2 * MiB) continue
      let row
      try { row = JSON.parse(line.toString('utf8')) } catch { continue }
      if ((row?.type !== 'user' && row?.type !== 'assistant') || row.isSidechain || !row.message) continue
      const date = Date.parse(row.timestamp)
      if (!Number.isFinite(date)) continue
      const fresh = changedAt !== undefined && offset + start > changedAt
      if (fresh) before ??= new Map(conversation.snapshot(now).entries.map(entry => [entry.id, entry.text]))
      const prompt = row.type === 'user' ? typed(row) : null
      if (prompt?.text) begin(row, prompt.text)
      if (!inProject) continue
      updated = Math.max(updated, date)
      if (fresh) appended.records++
      if (prompt?.interrupted) {
        state = 'interrupted'
        if (fresh) appended.interruptedTurns++
      }
      for (const part of Array.isArray(row.message.content) ? row.message.content : []) {
        if (row.type === 'assistant' && part?.type === 'text') {
          const final = row.message.stop_reason === 'end_turn'
          if (typeof part.text === 'string' && part.text.trim()) worded = row.message.id
          conversation.assistant(part.text, final ? 'final_answer' : 'commentary', date, row.uuid)
          if (final) {
            state = 'ended'
            if (fresh) { appended.finalAnswers++; appended.completedTurns++ }
          }
        } else if (part?.type === 'tool_use') {
          // Claude's app shows this sentence above the step list, so it is a message too. Text in the same reply comes first.
          const intro = String(part.name).endsWith('__update_plan') && part.input?.intro
          if (typeof intro === 'string' && intro.trim() && (!row.message.id || worded !== row.message.id)) conversation.assistant(intro, 'commentary', date, 'intro:' + part.id)
          calls.set(part.id, part.name === 'Bash' ? commands : editTools.has(part.name) ? edits : null)
        } else if (part?.type === 'tool_result') {
          const counter = calls.get(part.tool_use_id)
          if (counter) counter[part.is_error ? 'failed' : 'passed']++
          calls.delete(part.tool_use_id)
        }
      }
    }
    if (!updated || updated < now - day) return { consumed: bytes.length }
    const { entries, earlier } = conversation.snapshot(now)
    return { consumed: bytes.length, appended, session: {
      state: state === 'active' && now - updated > 30_000 ? 'unknown' : state,
      updatedAt: new Date(updated).toISOString(), commands, edits, entries, earlier,
      appendedMessages: before ? entries.filter(entry => entry.text && entry.text !== before.get(entry.id)).map(entry => entry.id) : [],
    } }
  } finally {
    closeSync(fd)
  }
}

export function readClaudeSnapshot(project, claudeHome, paths, changed, now = Date.now(), firstId = 1) {
  const snapshot = { sessions: [], loading: 0, unavailable: 0, changedSessions: [], appendedEvidence: [] }
  if (!paths.length) return snapshot
  const root = join(realpathSync(claudeHome), 'projects') + sep
  const offsets = new Map(changed.map(({ path, offset }) => [path, offset]))
  let budget = 32 * MiB
  for (const path of paths) {
    if (budget <= 0) break
    try {
      if (!path.startsWith(root) || realpathSync(path) !== path || !lstatSync(path).isFile()) continue
      const result = readSession(path, project, budget, offsets.get(path), now)
      budget -= result?.consumed ?? 0
      if (!result?.session) continue
      const id = firstId + snapshot.sessions.length
      snapshot.sessions.push({ id, ...result.session })
      if (result.session.appendedMessages.length) {
        snapshot.changedSessions.push(id)
        snapshot.appendedEvidence.push({ session: id, ...result.appended })
      }
    } catch {
      // A session can be moved or deleted while it is being read.
      snapshot.unavailable++
    }
  }
  return snapshot
}
