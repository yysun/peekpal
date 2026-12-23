import { stripVTControlCharacters } from 'node:util'

const maxEntries = 500
const maxBytes = 4 * 1024 * 1024
const day = 86_400_000
const textTypes = new Set(['Text', 'text', 'input_text', 'output_text'])
const imageTypes = new Set(['image', 'local_image', 'input_image'])

function messageText(content, attachment = false) {
  if (typeof content === 'string') return content
  if (!Array.isArray(content)) return ''
  return content.flatMap(part => {
    if (textTypes.has(part?.type) && typeof part.text === 'string') return [part.text]
    return attachment && imageTypes.has(part?.type) ? ['[Image attached]'] : []
  }).join('\n')
}

function terminalText(text) {
  // Preserve Markdown whitespace while preventing archived text from controlling the terminal.
  return stripVTControlCharacters(text).replace(/\r\n?/g, '\n')
    .replace(/[\x00-\x08\x0b-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069]/g, '')
}

export class Conversation {
  #rows = []
  #bytes = 0
  #next = 1
  #turn = 0
  #partial = false
  #identify

  constructor(identify) {
    this.#identify = identify
  }

  start() {
    this.#turn++
  }

  gap() {
    this.#partial = true
  }

  #find(key) {
    return key && this.#rows.find(row => row.turn === this.#turn && row.keys.has(key))
  }

  #write(entry, date, key, row) {
    if (!row) {
      row = { turn: this.#turn, id: this.#identify?.(key) ?? this.#next++,
        keys: new Set(), sources: new Set(), date, bytes: 0 }
      this.#rows.push(row)
    }
    if (key) row.keys.add(key)
    row.entry = { id: row.id, ...entry }
    this.#bytes -= row.bytes
    row.bytes = Buffer.byteLength(entry.text ?? '')
    this.#bytes += row.bytes
    while (this.#rows.length > maxEntries || this.#bytes > maxBytes) {
      this.#bytes -= this.#rows.shift().bytes
      this.gap()
    }
    return row
  }

  user(content, date, source, id) {
    const text = terminalText(messageText(content, true))
    if (!text.trim()) return
    const firstPart = Array.isArray(content) && content.find(part =>
      textTypes.has(part?.type) && typeof part.text === 'string' && part.text.trim())
    const firstText = firstPart ? terminalText(firstPart.text) : text
    const key = id ? `${source}:${id}` : null
    let row = this.#find(key)
    const last = this.#rows.at(-1)
    // Desktop can record the same prompt as an input message and a display item.
    if (!row && last?.turn === this.#turn && last.entry.kind === 'user' && !last.sources.has(source) &&
        (last.entry.text === text || last.firstText === firstText)) {
      row = last
    }
    const visibleText = source !== 'item' && row?.sources.has('item') ? row.entry.text : text
    row = this.#write({ kind: 'user', text: visibleText }, date, key, row)
    row.sources.add(source)
    row.firstText = firstText
  }

  assistant(content, phase, date, id) {
    const key = id ? `assistant:${id}` : null
    const row = this.#find(key)
    const kind = phase === 'commentary' ? 'progress' : phase === 'final_answer' ? 'answer' : null
    const text = terminalText(messageText(content))
    if (kind && text.trim()) {
      this.#write({ kind, text }, date, key, row)
    } else if (row) {
      this.#rows.splice(this.#rows.indexOf(row), 1)
      this.#bytes -= row.bytes
      this.gap()
    }
  }

  response(message, date, turn) {
    const metadata = message.internal_chat_message_metadata_passthrough
    if (message.type !== 'message' || metadata?.turn_id !== turn) return
    if (message.role === 'assistant' && message.status === 'completed' && Array.isArray(message.content) &&
        message.content.every(part => part?.type === 'output_text' && typeof part.text === 'string') &&
        !this.#find(`assistant:${message.id}`)) {
      this.assistant(message.content, message.phase, date, message.id)
    }
    if (message.role !== 'user' || !Array.isArray(message.content)) return
    const kinds = metadata.content_item_kinds
    const parts = metadata.content_item_metadata
    if (!Array.isArray(kinds) || !Array.isArray(parts) || kinds.length !== message.content.length ||
        parts.length !== message.content.length) return
    const authored = message.content.filter((part, i) => parts[i]?.provenance?.type === 'user' &&
      ((kinds[i] === 'user.text' && part?.type === 'input_text') || (kinds[i] === 'user.image' && part?.type === 'input_image')))
    this.user(authored, date, 'response', message.id)
  }

  tool(tool, date, id, failed = false) {
    const key = id ? `tool:${id}` : null
    if (!this.#find(key)) this.#write({ kind: 'tool', tool, failed }, date, key)
  }

  snapshot(now) {
    while (this.#rows[0]?.date < now - day) {
      this.#bytes -= this.#rows.shift().bytes
      this.gap()
    }
    return { entries: this.#rows.map(row => row.entry), earlier: this.#partial }
  }
}
