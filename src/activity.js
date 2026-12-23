// Turn new chat rows into live activity: turns, tool kinds, token counts and estimated cost.
// Only fixed words, model names and numbers leave this file. Never pass on text, names or paths.
import { closeSync, constants, fstatSync, openSync, realpathSync } from 'node:fs'
import { join, sep } from 'node:path'
import { editTools, typed } from './claude-chats.js'
import { estimateCost } from './pricing.js'
import { owner, readBytes } from './read-story-chats.js'

const MiB = 1024 * 1024
const minute = 60_000
const command = /^\s*<(?:command-message|command-name|bash-input)>/
const claudeKinds = { Bash: 'command', Read: 'read', Grep: 'search', Glob: 'search', ToolSearch: 'search',
  WebFetch: 'web', WebSearch: 'web', Agent: 'agent', Task: 'agent' }
const codexKinds = { CommandExecution: 'command', FileChange: 'edit', ImageView: 'read', WebSearch: 'web',
  McpToolCall: 'tool', DynamicToolCall: 'tool', CollabAgentToolCall: 'agent' }

const number = value => Number.isSafeInteger(value) && value >= 0 ? value : 0
const modelName = value => typeof value === 'string' && /^[a-z\d][a-z\d._:-]{0,63}$/i.test(value) ? value : null
const cost = value => value === null ? null : Math.round(value * 1e6) / 1e6
const noTokens = () => ({ input: 0, cacheRead: 0, cacheWrite: 0, output: 0, thinking: 0 })

// One chat file: where reading stopped, and the turn it is in.
class Chat {
  offset
  skip
  turn = null
  latest = 0

  constructor(app, file, cutoff, context) {
    this.app = app
    this.identity = file.identity
    this.cutoff = cutoff
    this.context = context
    // Older rows only supply the turn in progress. A turn that began before this window is not reported.
    this.offset = Math.max(0, file.size - 64 * MiB)
    this.skip = this.offset > 0
  }

  emit(event, date, data) {
    if (date < this.cutoff) return
    const { session, turn } = this.turn
    this.context.events.push({ event, data: { session, turn, app: this.app, at: new Date(date).toISOString(), ...data } })
  }

  total(date) {
    const { startedAt, finished, failed, tokens, costUsd } = this.turn
    return { elapsedMs: Math.max(0, date - startedAt), tools: { finished, failed }, tokens: { ...tokens }, costUsd: cost(costUsd) }
  }

  start(date) {
    this.end('unknown', date)
    this.session ??= ++this.context.sessions
    this.turn = { session: this.session, turn: ++this.context.turns, startedAt: date, updatedAt: date, model: null,
      tools: 0, finished: 0, failed: 0, running: new Map(), seen: new Set(), tokens: noTokens(), costUsd: 0 }
    this.emit('turn.started', date, {})
  }

  end(outcome, date) {
    if (!this.turn) return
    this.emit('turn.finished', date, { outcome, total: this.total(date) })
    if (date >= this.cutoff) this.context.finished = true
    this.turn = null
  }

  // A chat can repeat a row. Each tool or reply counts once per turn.
  first(id) {
    if (typeof id !== 'string' || !id || this.turn.seen.has(id)) return false
    this.turn.seen.add(id)
    return true
  }

  toolStarted(id, kind, date) {
    if (!this.first(id)) return
    const tool = ++this.turn.tools
    this.turn.running.set(id, { tool, kind, date })
    this.emit('tool.started', date, { tool, kind })
  }

  toolFinished({ tool, kind, ok, durationMs }, date) {
    this.turn.finished++
    if (!ok) this.turn.failed++
    this.emit('tool.finished', date, { tool, kind, ok, durationMs })
  }

  replied(model, tokens, options, date) {
    const { turn } = this
    const costUsd = estimateCost(model, tokens, options)
    turn.model = model
    // An unknown count makes the total unknown. Zero would be wrong.
    for (const key of Object.keys(turn.tokens)) {
      turn.tokens[key] = turn.tokens[key] === null || tokens[key] === null ? null : turn.tokens[key] + tokens[key]
    }
    turn.costUsd = costUsd === null || turn.costUsd === null ? null : turn.costUsd + costUsd
    this.emit('model.replied', date, { model, tokens, costUsd: cost(costUsd), total: this.total(date) })
  }

  read(file) {
    const fd = openSync(file.path, constants.O_RDONLY | constants.O_NOFOLLOW | constants.O_NONBLOCK)
    try {
      const stat = fstatSync(fd)
      if (!stat.isFile() || stat.uid !== process.getuid() || stat.nlink !== 1 ||
          stat.dev + ':' + stat.ino !== this.identity) return
      // Stop at the listed size. Reading past it would make the next listing look like a rewrite.
      const size = Math.min(stat.size, file.size)
      while (this.offset < size) {
        const bytes = readBytes(fd, this.offset, Math.min(8 * MiB, size - this.offset))
        let start = 0
        let end
        while ((end = bytes.indexOf(10, start)) !== -1) {
          if (!this.skip) this.row(bytes.subarray(start, end))
          this.skip = false
          start = end + 1
        }
        if (start) this.offset += start
        else if (bytes.length === 8 * MiB) {
          this.offset += bytes.length
          this.skip = true
        } else break
      }
    } finally {
      closeSync(fd)
    }
  }

  row(line) {
    let row
    try { row = JSON.parse(line.toString('utf8')) } catch { return }
    const date = Date.parse(row?.timestamp)
    if (!Number.isFinite(date)) return
    // One malformed row must not stop the chat or make its earlier rows repeat.
    this.latest = Math.max(this.latest, date)
    try { this.consume(row, date) } catch { return }
    if (this.turn) this.turn.updatedAt = Math.max(this.turn.updatedAt, date)
  }
}

class ClaudeChat extends Chat {
  #inProject = false
  #lastReply

  #place({ cwd }) {
    const { project } = this.context
    this.#inProject = cwd === project || Boolean(cwd?.startsWith(project + sep))
  }

  // A command such as /model never gets a reply, so it sets the project without starting a turn.
  #isCommand({ isMeta, origin, message: { content } }) {
    if (isMeta || (origin && origin.kind !== 'human')) return false
    return command.test(typeof content === 'string' ? content : content?.find?.(part => part?.type === 'text')?.text ?? '')
  }

  consume(row, date) {
    const { message } = row
    if ((row.type !== 'user' && row.type !== 'assistant') || row.isSidechain || !message) return
    if (row.type === 'user') {
      const prompt = typed(row)
      if (prompt?.text) {
        this.end('unknown', date)
        this.#place(row)
        if (this.#inProject) this.start(date)
      } else if (prompt?.interrupted) this.end('interrupted', date)
      else if (!this.turn && this.#isCommand(row)) this.#place(row)
      else if (this.turn && Array.isArray(message.content)) {
        for (const part of message.content) {
          const call = part?.type === 'tool_result' && this.turn.running.get(part.tool_use_id)
          if (!call) continue
          this.turn.running.delete(part.tool_use_id)
          this.toolFinished({ ...call, ok: !part.is_error, durationMs: Math.max(0, date - call.date) }, date)
        }
      }
      return
    }
    if (!this.#inProject) return
    if (!this.turn) {
      // One reply spans several rows. Only a new reply means Claude woke up again.
      if (message.id === this.#lastReply) return
      this.start(date)
    }
    this.#lastReply = message.id
    const { usage } = message
    if (usage && message.model !== '<synthetic>' && this.first(message.id)) {
      const tokens = { input: number(usage.input_tokens), cacheRead: number(usage.cache_read_input_tokens),
        cacheWrite: number(usage.cache_creation_input_tokens), output: number(usage.output_tokens),
        thinking: usage.output_tokens_details ? number(usage.output_tokens_details.thinking_tokens) : null }
      this.replied(modelName(message.model), tokens, {
        longWrites: Math.min(tokens.cacheWrite, number(usage.cache_creation?.ephemeral_1h_input_tokens)),
        multiplier: (usage.speed === 'fast' ? 2 : 1) * (usage.inference_geo === 'us' ? 1.1 : 1),
      }, date)
    }
    for (const part of Array.isArray(message.content) ? message.content : []) {
      if (part?.type !== 'tool_use') continue
      const kind = editTools.has(part.name) ? 'edit' : Object.hasOwn(claudeKinds, part.name) ? claudeKinds[part.name] : 'tool'
      this.toolStarted(part.id, kind, date)
    }
    if (message.stop_reason && !['tool_use', 'pause_turn'].includes(message.stop_reason)) {
      this.end(message.stop_reason === 'end_turn' ? 'completed' : 'stopped', date)
    }
  }
}

class CodexChat extends Chat {
  #id
  #model = null
  #counted

  consume({ type, payload }, date) {
    if (type === 'turn_context') this.#model = modelName(payload?.model)
    if (type !== 'event_msg' || !payload) return
    if (payload.type === 'task_started') {
      if (this.turn && payload.turn_id === this.#id) return
      this.#id = payload.turn_id
      this.start(date)
    }
    if (payload.type === 'token_count') this.#usage(payload.info, date)
    if (!this.turn || payload.turn_id !== this.#id) return
    if (payload.type === 'task_complete') this.end('completed', date)
    else if (payload.type === 'turn_aborted') this.end('interrupted', date)
    else if (payload.type === 'item_completed') this.#item(payload, date)
  }

  // Totals are cumulative and sometimes repeated. A changed total marks one new reply.
  #usage(info, date) {
    const total = info?.total_token_usage?.total_tokens
    const last = info?.last_token_usage
    if (!last || total === this.#counted) return
    this.#counted = total
    if (!this.turn) return
    const cacheRead = number(last.cached_input_tokens)
    const cacheWrite = number(last.cache_write_input_tokens)
    this.replied(this.#model, { input: Math.max(0, number(last.input_tokens) - cacheRead - cacheWrite), cacheRead,
      cacheWrite, output: number(last.output_tokens), thinking: number(last.reasoning_output_tokens) }, {}, date)
  }

  #item({ item, started_at_ms: from, completed_at_ms: to }, date) {
    const kind = item?.type === 'Extension' ? (item.kind === 'web.search' ? 'web' : 'tool')
      : Object.hasOwn(codexKinds, item?.type ?? '') ? codexKinds[item.type] : null
    if (!kind || !this.first(item.id)) return
    const ok = !['failed', 'declined'].includes(item.status) && !item.exit_code
    this.toolFinished({ tool: ++this.turn.tools, kind, ok,
      durationMs: number(from) && number(to) >= from ? to - from : null }, date)
  }
}

export function createActivity(project, { codexHome, claudeHome }, startedAt = Date.now()) {
  const context = { project, events: [], finished: false, sessions: 0, turns: 0 }
  const chats = new Map()
  const owners = new Map()
  let previousScan = startedAt

  function home(path, folder) {
    try { return join(realpathSync(path), folder) } catch { return null }
  }

  function codexOwner(file, root, now) {
    const key = file.identity + ':' + file.size
    let known = owners.get(file.path)
    // A header can still be incomplete, so a rejected file is checked again once it grows.
    if (!known || known.identity !== file.identity || (!known.owner && known.key !== key)) {
      let result = null
      try { result = owner(file.path, project, root, now)?.owner ?? null } catch {}
      known = { identity: file.identity, key, owner: result && JSON.stringify(result) }
      owners.set(file.path, known)
    }
    return known.owner
  }

  function scan(files, now = Date.now()) {
    const codexRoot = home(codexHome, 'sessions')
    const claudeRoot = home(claudeHome, 'projects')
    const codex = codexRoot ? [...files.values()].filter(file => file.path.startsWith(codexRoot + sep) &&
      codexOwner(file, codexRoot, now)) : []
    // The story reader refuses mixed accounts too. Claude chats are unaffected.
    const mixed = new Set(codex.map(file => owners.get(file.path).owner)).size > 1
    const eligible = new Map(mixed ? [] : codex.map(file => [file.path, CodexChat]))
    for (const path of files.keys()) if (claudeRoot && path.startsWith(claudeRoot + sep)) eligible.set(path, ClaudeChat)
    for (const path of chats.keys()) if (!eligible.has(path)) chats.delete(path)
    for (const path of owners.keys()) if (!files.has(path)) owners.delete(path)

    for (const [path, Type] of eligible) {
      const file = files.get(path)
      let chat = chats.get(path)
      if (!chat || chat.identity !== file.identity || file.size < chat.offset) {
        if (now - file.time > 10 * minute) continue
        const replaced = chat
        // After a rewrite, only rows later than the last one read are news.
        const cutoff = Math.max(startedAt, replaced?.latest ? replaced.latest + 1 : previousScan - 30_000)
        replaced?.end('unknown', now)
        chat = new Type(Type === CodexChat ? 'codex' : 'claude', file, cutoff, context)
        chat.session = replaced?.session
        chats.set(path, chat)
      }
      if (file.size === chat.offset) continue
      try {
        if (realpathSync(path) === path) chat.read(file)
      } catch {
        // A chat can be moved or deleted while it is being read.
      }
    }
    previousScan = now
    const { events, finished } = context
    context.events = []
    context.finished = false
    return { events, finished }
  }

  function active(now = Date.now()) {
    return [...chats.values()].filter(({ turn }) => turn && now - turn.updatedAt < 15 * minute).map(chat => {
      const { session, turn, startedAt, model, running } = chat.turn
      return { session, turn, app: chat.app, startedAt: new Date(startedAt).toISOString(), model,
        running: [...running.values()].map(({ tool, kind }) => ({ tool, kind })), total: chat.total(now) }
    })
  }

  return { scan, active }
}
