// Keep the latest turn's displayable facts and identify completed operations.
import { createHash } from 'node:crypto'

const unsafe = [
  /[\p{Cc}\p{Cf}]/u,
  /[\x60\\/]|\w:[\\/]|(?:^|\s)~|(?:^|\s)\.[\w-]+|(?:^|\s)\S+\.(?:md|jsonl?|[cm]?[jt]sx?|py|swift|txt|env|sh|sql|html|css)\b/i,
  /-----BEGIN|bearer\b|sk-[\w-]{8}|password|api[ _-]?key|secret|(?:access[ _-]?)?token\s*[:=]|authorization|cookie|[\w.+-]+@[\w.-]+/i,
  /["“”‘«»「」『』]|(?<!\p{L})['’]|['’](?!\p{L})|(?:^|\s)>/u,
  /(?:you (?:asked|said)|user|prompt|command|output)\s*[:：]|(?:^|\s)(?:sudo|npm|npx|git|node|curl|bash|ssh|python3?)\s|\$\s/i,
]

function plainText(text) {
  if (Array.isArray(text)) {
    if (!text.every(p => ['Text', 'text', 'output_text'].includes(p?.type) && typeof p.text === 'string')) return null
    text = text.map(p => p.text).join('\n')
  }
  if (typeof text !== 'string') return null
  return text.trim().replace(/[\n\t]+/g, ' ')
}

const digest = text => createHash('sha256').update(text).digest('hex')
const operations = () => ({ passed: 0, failed: 0 })
const hasId = value => typeof value === 'string' && value.length > 0 && value.length <= 256

export class History {
  #turn
  #state
  #changed = 0
  #tokens
  #gap = false
  #messages = new Map()
  #calls = new Map()
  #completed = new Map()
  #commands
  #edits
  #files
  #paths = new Set()
  #echoes = new Set()
  #conversation

  constructor(conversation) {
    this.#conversation = conversation
  }

  // Compare exact short echoes without retaining prompts or command output.
  #exclude(text) {
    if (typeof text !== 'string') return
    const value = plainText(text)
    if (value && value.length <= 1800 && this.#echoes.size < 4096) this.#echoes.add(digest(value))
  }

  #excerpt(item) {
    if (item.role !== undefined && item.role !== 'assistant') return null
    const value = plainText(item.content)
    if (!value || value.length > 1800 || unsafe.some(pattern => pattern.test(value))) return null
    return value
  }

  gap() {
    this.#gap = true
    this.#messages.clear()
    this.#conversation?.gap()
  }

  #record(id, kind, ok, date) {
    if (this.#completed.has(id)) return false
    this.#completed.set(id, { kind, ok })
    this.#calls.delete(id)
    const counters = kind === 'command' ? this.#commands : this.#edits
    counters[ok ? 'passed' : 'failed']++
    this.#conversation?.tool(kind, date, id, !ok)
    return true
  }

  #excludePatch(item) {
    this.#exclude(item.stdout)
    this.#exclude(item.stderr)
    const changes = item.changes
    if (!changes || typeof changes !== 'object' || Array.isArray(changes)) return
    for (const [path, change] of Object.entries(changes)) {
      this.#exclude(path)
      this.#exclude(change?.move_path)
      this.#exclude(change?.content)
      this.#exclude(change?.unified_diff)
    }
  }

  #fileChange(item, date) {
    const { id, status, changes } = item
    const ok = status === 'completed'
    if (!ok && status !== 'failed') return false
    const recorded = this.#record(id, 'edit', ok, date)
    const outcome = this.#completed.get(id)
    // A paired patch can arrive first. Its outcome stands, but the structured
    // item can still supply the file counts for that same successful edit.
    if (!ok || outcome.kind !== 'edit' || !outcome.ok || outcome.filesCounted) return recorded
    if (!changes || typeof changes !== 'object' || Array.isArray(changes)) return recorded
    let counted = false
    for (const [path, change] of Object.entries(changes)) {
      if (!path.trim()) continue
      switch (change?.type) {
        case 'add': this.#files.added++; break
        case 'update': this.#files.updated++; break
        case 'delete': this.#files.deleted++; break
        default: continue
      }
      this.#paths.add(digest(path))
      counted = true
    }
    if (counted) outcome.filesCounted = true
    return recorded || counted
  }

  #item(item, date) {
    if (!hasId(item?.id)) return false
    if (item.type === 'FileChange') return this.#fileChange(item, date)
    if (item.type === 'UserMessage' && (item.role === undefined || item.role === 'user')) {
      this.#conversation?.user(item.content, date, 'item', item.id)
    }
    if (item.type === 'AgentMessage') {
      const phase = item.phase
      this.#conversation?.assistant(item.role === undefined || item.role === 'assistant' ? item.content : null,
        phase, date, item.id)
      // A revised item must never leave the earlier claim in its old slot.
      for (const [previous, record] of this.#messages) {
        if (previous !== phase && record.id === item.id) this.#messages.delete(previous)
      }
      if (phase !== 'commentary' && phase !== 'final_answer') {
        this.gap()
        return true
      }
      const text = this.#excerpt(item)
      const last = this.#messages.get(phase)
      if (last?.id === item.id && last.text === text) return false
      this.#messages.set(phase, { id: item.id, text })
      return true
    }
    if (item.type === 'CommandExecution' && Number.isInteger(item.exit_code)) {
      const ok = item.exit_code === 0
      if (item.status === (ok ? 'completed' : 'failed')) return this.#record(item.id, 'command', ok, date)
    }
    if (item.type === 'WebSearch' || (item.type === 'Extension' && item.kind === 'web.search')) {
      this.#conversation?.tool('web', date, item.id, item.status === 'failed')
    }
    if (['completed', 'failed'].includes(item.status)) {
      if (item.type === 'McpToolCall' || item.type === 'DynamicToolCall') {
        this.#conversation?.tool('tool', date, item.id, item.status === 'failed')
      } else if (item.type === 'CollabAgentToolCall') {
        this.#conversation?.tool('agent', date, item.id, item.status === 'failed')
      }
    }
    return false
  }

  consume(row) {
    const p = row?.payload
    const date = Date.parse(row?.timestamp)
    if (!p || !Number.isFinite(date)) return
    if (row.type === 'response_item' && this.#state === 'active' && date >= this.#changed) {
      this.#conversation?.response(p, date, this.#turn)
    }
    if (row.type !== 'event_msg') return
    if (p.type === 'token_count') {
      const count = p.info?.total_token_usage?.total_tokens
      if (Number.isSafeInteger(count) && count >= 0) this.#tokens = count
      return
    }
    if (this.#state === 'active' && (!p.turn_id || p.turn_id === this.#turn)) {
      if (p.type === 'user_message') {
        this.#exclude(p.message)
        if (date >= this.#changed) this.#conversation?.user(p.message, date, 'event', p.id)
      }
      if (p.type === 'web_search_end' && date >= this.#changed && hasId(p.call_id)) {
        this.#conversation?.tool('web', date, p.call_id)
      }
      if (p.item?.type === 'UserMessage') this.#exclude(plainText(p.item.content))
      if (p.item?.type === 'FileChange') this.#excludePatch(p.item)
      if (p.item?.type === 'CommandExecution' || p.type === 'exec_command_begin' || p.type === 'exec_command_end') {
        const command = p.item ?? p
        this.#exclude(Array.isArray(command.command) ? command.command.join(' ') : command.command)
        for (const key of ['output', 'stdout', 'stderr', 'aggregated_output']) this.#exclude(command[key])
      }
      if (p.item?.type === 'McpToolCall') this.#exclude(p.item.output)
    }
    if (!hasId(p.turn_id) || date < this.#changed) return
    if (p.type === 'task_started') {
      if (p.turn_id === this.#turn) return
      this.#turn = p.turn_id
      this.#state = 'active'
      this.#conversation?.start()
      this.#messages.clear()
      this.#echoes.clear()
      this.#calls.clear()
      this.#completed.clear()
      this.#commands = operations()
      this.#edits = operations()
      this.#files = { added: 0, updated: 0, deleted: 0 }
      this.#paths.clear()
      this.#gap = false
    } else {
      if (this.#state !== 'active' || p.turn_id !== this.#turn) return
      if (p.type === 'task_complete') this.#state = 'ended'
      else if (p.type === 'turn_aborted') this.#state = 'interrupted'
      else if (p.type === 'item_completed') {
        if (!this.#item(p.item, date)) return
      } else if (['exec_command_begin', 'exec_command_end', 'patch_apply_begin', 'patch_apply_end'].includes(p.type)) {
        if (!hasId(p.call_id) || this.#completed.has(p.call_id)) return
        const kind = p.type.startsWith('exec') ? 'command' : 'edit'
        if (p.type.endsWith('_begin')) {
          if (this.#calls.has(p.call_id)) return
          this.#calls.set(p.call_id, kind)
        } else {
          if (this.#calls.get(p.call_id) !== kind) return
          if (kind === 'command' ? !Number.isInteger(p.exit_code) : typeof p.success !== 'boolean') return
          this.#record(p.call_id, kind, kind === 'command' ? p.exit_code === 0 : p.success, date)
        }
      } else return
    }
    this.#changed = date
  }

  project(id, now, indexTokens, creators) {
    const age = now - this.#changed
    if (!this.#turn || age > 86_400_000 || age < 0) return null
    const state = this.#state === 'active' && (age > 30_000 || this.#gap) ? 'unknown' : this.#state
    const progress = this.#messages.get('commentary')
    const answer = this.#messages.get('final_answer')
    const withheld = []
    const display = (field, message) => {
      if (!message) return null
      const text = message.text
      if (text && this.#echoes.size < 4096 && !this.#echoes.has(digest(text)) &&
          !creators.some(value => text.includes(value))) return text
      withheld.push(field)
      return null
    }
    return {
      id, state, updatedAt: new Date(this.#changed).toISOString(),
      progress: display('progress', progress),
      answer: state === 'ended' ? display('answer', answer) : null,
      withheld, partial: this.#gap,
      commands: { ...this.#commands }, edits: { ...this.#edits },
      files: { ...this.#files, distinct: this.#paths.size },
      tokens: Math.max(indexTokens ?? 0, this.#tokens ?? 0) || null,
    }
  }
}
