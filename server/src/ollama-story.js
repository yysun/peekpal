// Write the story with a model on this Mac. The model fills in short fields. Code decides
// when to call it, keeps earlier workstreams word for word and builds the Markdown.
import { readFileSync } from 'node:fs'
import { basename, join, sep } from 'node:path'
import { readClaudeSnapshot } from './claude-chats.js'
import { readProjectOverview } from './project-evidence.js'
import { readStoryChatSnapshot } from './read-story-chats.js'
import { storyChatDigest } from './story-prompt.js'

export const model = 'gemma4:e4b'
const port = process.env.PEEKPAL_OLLAMA_PORT ?? '11434'
if (!/^[1-9][0-9]{0,4}$/.test(port) || Number(port) > 65535) {
  throw new RangeError('PEEKPAL_OLLAMA_PORT must be a decimal port from 1 to 65535')
}
const endpoint = 'http://127.0.0.1:' + port + '/api/chat'
const storyTimeout = 120_000
const maxStreams = 4
const instructions = readFileSync(new URL('../prompts/local-update.md', import.meta.url), 'utf8')

const sentence = value => line(value).replace(/([\p{L}\p{N}])$/u, '$1.')
const line = value => typeof value === 'string'
  ? value.replace(/[\p{Cc}\p{Cf}\s]+/gu, ' ').replace(/\*\*|^[#\s]+/g, '').trim() : ''

export function parseStory(markdown) {
  const story = { headline: '', context: '', streams: [] }
  for (const text of (markdown ?? '').split('\n')) {
    if (text.startsWith('### ')) story.streams.push({ name: text.slice(4), changed: '', open: '' })
    else if (text.startsWith('# ')) story.headline = text.slice(2).split(' · ').slice(1).join(' · ')
    else if (text.startsWith('**Changed** — ')) story.streams.at(-1).changed = text.slice(14)
    else if (text.startsWith('**Still open** — ')) story.streams.at(-1).open = text.slice(17)
    else if (text && !story.streams.length) story.context = text
  }
  return story
}

// A question that waits for an answer is the headline, word for word, also when the reply holds nothing new or cannot be used.
export function mergeStory(project, previous, reply, asks) {
  asks = line(asks)
  const headline = asks || line(reply?.headline).replace(/\.$/, '')
  const updates = (Array.isArray(reply?.workstreams) ? reply.workstreams : [])
    .map(({ name, changed, open }) => ({ name: line(name), changed: sentence(changed), open: sentence(open) }))
    .filter(entry => entry.name && entry.changed)
  if (reply?.meaningful !== true || !headline || !updates.length) {
    const shown = parseStory(previous)
    if (asks && shown.streams.length) return asks === shown.headline ? null
      : previous.replace(/^# .*$/m, () => '# ' + line(basename(project)) + ' · ' + asks)
    if (reply && reply.meaningful !== true) return null
    throw new Error('Ollama returned an incomplete story. The next change can try again.')
  }
  const old = parseStory(previous)
  const streams = [...old.streams]
  const touched = new Set()
  for (const update of updates) {
    const at = streams.findIndex(entry => entry.name.toLowerCase() === update.name.toLowerCase())
    if (at < 0) streams.push(update)
    else streams[at] = { ...update, name: streams[at].name }
    touched.add(update.name.toLowerCase())
  }
  while (streams.length > maxStreams) {
    const stale = streams.findIndex(entry => !touched.has(entry.name.toLowerCase()))
    streams.splice(Math.max(0, stale), 1)
  }
  const context = old.context || sentence(reply.context)
  return ['# ' + line(basename(project)) + ' · ' + headline, ...(context ? [context] : []),
    ...streams.map(entry => '\n### ' + entry.name + '\n**Changed** — ' + entry.changed +
      (entry.open ? '\n**Still open** — ' + entry.open : ''))].join('\n')
}

export function readChats(project, { codexHome, claudeHome }, { files, changed }) {
  const inClaude = path => path.startsWith(join(claudeHome, 'projects') + sep)
  const codexFiles = files.filter(path => !inClaude(path))
  const codex = codexFiles.length ? readStoryChatSnapshot(project, codexHome, codexFiles, changed)
    : { sessions: [], unavailable: 0, changedSessions: [], appendedEvidence: [] }
  const nextId = Math.max(0, ...codex.sessions.map(session => session.id)) + 1
  const claude = readClaudeSnapshot(project, claudeHome, files.filter(inClaude), changed, Date.now(), nextId)
  return {
    sessions: [...codex.sessions, ...claude.sessions].sort((a, b) => b.updatedAt.localeCompare(a.updatedAt)),
    unavailable: codex.unavailable + claude.unavailable,
    changedSessions: [...codex.changedSessions, ...claude.changedSessions],
    appendedEvidence: [...codex.appendedEvidence, ...claude.appendedEvidence],
  }
}

async function ask(content, needsContext, signal) {
  const text = { type: 'string' }
  const properties = { meaningful: { type: 'boolean' }, headline: text,
    ...(needsContext && { context: text }),
    workstreams: { type: 'array', maxItems: 2, items: { type: 'object',
      properties: { quote: text, name: text, changed: text, open: text }, required: ['quote', 'name', 'changed', 'open'] } } }
  const timeout = AbortSignal.timeout(storyTimeout)
  let response
  try {
    response = await fetch(endpoint, { method: 'POST', redirect: 'error', signal: AbortSignal.any([signal, timeout]),
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ model, stream: false, think: false, keep_alive: '1m',
        format: { type: 'object', properties, required: Object.keys(properties) },
        options: { temperature: 0, num_ctx: 16_384, num_predict: 900 },
        messages: [{ role: 'system', content: instructions }, { role: 'user', content }] }) })
    if (response.status === 404) throw new Error('Ollama does not have ' + model + '. Run: ollama pull ' + model)
    if (!response.ok) throw new Error('Ollama returned HTTP ' + response.status + '.')
    return await response.json()
  } catch (error) {
    signal.throwIfAborted()
    if (timeout.aborted) throw new Error('Ollama took longer than two minutes.')
    if (response) throw error
    throw new Error('Ollama is not reachable on 127.0.0.1:' + port + '. Start Ollama.')
  }
}

export async function summarizeWithOllama(project, homes, candidate, previous, signal) {
  const started = performance.now()
  const chats = readChats(project, homes, candidate)
  // Only new words in this project's chats are worth a model call. Tool activity alone is not.
  const spoke = chats.sessions.some(session => chats.changedSessions.includes(session.id) && session.appendedMessages.length)
  if (!spoke) return undefined
  const evidence = storyChatDigest(chats, true)
  const old = parseStory(previous)
  let prompt = '## Chats\n\n' + JSON.stringify({ sessions: evidence.sessions.filter(session => session.messages.length) })
  if (old.streams.length) {
    prompt += '\n\n## On screen now\n\n' + JSON.stringify({ headline: old.headline, workstreams: old.streams })
  }
  if (!old.context) {
    const { evidence: repo } = await readProjectOverview(project)
    prompt += '\n\n## About the project\n\nAlso write "context": one plain sentence of at most 16 words on what this project helps people do.\n\n' +
      JSON.stringify({ name: basename(project), readme: repo.projectDocuments.overview?.text })
  }
  const readMs = Math.round(performance.now() - started)
  const reply = await ask(prompt, !old.context, signal)
  console.error('PeekPal story timing ' + JSON.stringify({ revision: candidate.sourceRevision, readMs,
    totalMs: Math.round(performance.now() - started), promptTokens: reply.prompt_eval_count, outputTokens: reply.eval_count }))
  let fields
  try { fields = JSON.parse(reply.message.content) } catch {} // mergeStory reports it.
  return mergeStory(project, previous, fields, evidence.sessions.find(session => session.asks)?.asks)
}
