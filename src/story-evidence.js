// Stdio evidence tools launched by Codex for one story run. The live server
// passes only file names and project scope. Transcript text stays in this process.
import { readFileSync, writeFileSync } from 'node:fs'
import { basename, dirname, join } from 'node:path'
import { createInterface } from 'node:readline'
import { readStoryChatSnapshot } from './read-story-chats.js'
import { storyChatDigest, storyChatHistory } from './story-prompt.js'
import { readProjectFiles, readProjectOverview } from './project-evidence.js'

const scopeFile = process.argv[2]
const input = JSON.parse(readFileSync(scopeFile, 'utf8'))
const receipt = join(dirname(scopeFile), 'evidence-read.json')
const scope = { projectName: basename(input.project), workspace: input.project }
const tools = [
  { name: 'read_project_update', description: 'Read the latest scoped chat messages and turn outcomes that triggered this update.',
    properties: {}, required: [] },
  { name: 'read_project_chat_history', description: 'Read older or longer messages in a numbered session. Use before to page back or query to find a topic.',
    properties: { session: { type: 'integer', minimum: 1 }, before: { type: 'integer', minimum: 1 },
      query: { type: 'string', minLength: 1, maxLength: 120 } }, required: ['session'] },
  { name: 'read_project_files', description: 'Verify a claim using Git or project docs. Supply up to three project-relative paths for patches and file excerpts. Omit paths for Git status, diff statistics, and a document index.',
    properties: { paths: { type: 'array', minItems: 1, maxItems: 3, items: { type: 'string' } } }, required: [] },
].map(({ name, description, properties, required }) => ({
  name, description, inputSchema: { type: 'object', properties, required, additionalProperties: false },
  annotations: { readOnlyHint: true, openWorldHint: false },
}))
const versions = new Set(['2025-03-26', '2025-06-18', '2025-11-25'])
let chatSnapshot
let repo
let update

function validArguments(name, args) {
  if (!args || typeof args !== 'object' || Array.isArray(args)) return false
  const tool = tools.find(entry => entry.name === name)
  if (!tool || Object.keys(args).some(key => !Object.hasOwn(tool.inputSchema.properties, key))) return false
  if (name === 'read_project_update') return true
  if (name === 'read_project_chat_history') {
    return Number.isSafeInteger(args.session) && args.session > 0 &&
      (args.before === undefined || (Number.isSafeInteger(args.before) && args.before > 0)) &&
      (args.query === undefined || (typeof args.query === 'string' && args.query.length > 0 && args.query.length <= 120))
  }
  return args.paths === undefined || (Array.isArray(args.paths) && args.paths.length > 0 && args.paths.length <= 3 &&
    args.paths.every(path => typeof path === 'string' && path.length > 0 && !path.startsWith('/') && !path.split('/').includes('..')))
}

function readUpdate() {
  if (update) return update
  chatSnapshot = readStoryChatSnapshot(input.project, input.root, input.files, input.changed)
  const changed = chatSnapshot.changedSessions.length > 0
  const data = storyChatDigest(chatSnapshot, input.hasPrevious || !changed)
  writeFileSync(receipt, JSON.stringify({ changed }), { mode: 0o600 })
  update = data
  return update
}

for await (const line of createInterface({ input: process.stdin })) {
  let message
  try {
    if (line.length > 16 * 1024) continue
    message = JSON.parse(line)
  } catch {
    continue
  }
  if (message?.jsonrpc !== '2.0' || message.id === undefined || typeof message.method !== 'string') continue
  const { id, method, params } = message
  function reply(fields) {
    process.stdout.write(JSON.stringify({ jsonrpc: '2.0', id, ...fields }) + '\n')
  }
  if (method === 'initialize') {
    const requested = params?.protocolVersion
    reply({ result: { protocolVersion: versions.has(requested) ? requested : '2025-06-18',
      capabilities: { tools: {} }, serverInfo: { name: 'peekpal_project', version: '0.0.0' } } })
  } else if (method === 'ping') {
    reply({ result: {} })
  } else if (method === 'tools/list') {
    reply({ result: { tools } })
  } else if (method === 'tools/call') {
    const name = params?.name
    const args = params?.arguments ?? {}
    if (!validArguments(name, args) || (name !== 'read_project_update' && !update?.changedSessions.length)) {
      reply({ error: { code: -32602, message: 'Read the project update first and use a session number or project-relative paths.' } })
      continue
    }
    try {
      let data
      if (name === 'read_project_update') data = readUpdate()
      else if (name === 'read_project_chat_history') data = storyChatHistory(chatSnapshot, args)
      else {
        repo ??= await readProjectOverview(input.project)
        if (args.paths?.some(path => !repo.paths.has(path))) {
          reply({ error: { code: -32602, message: 'Request paths from Git changes or the project document index.' } })
          continue
        }
        data = args.paths ? await readProjectFiles(input.project, [...new Set(args.paths)]) : repo.evidence
      }
      reply({ result: { content: [{ type: 'text', text: JSON.stringify({ ...scope, ...data }) }] } })
    } catch {
      reply({ result: { isError: true, content: [{ type: 'text', text: 'Project evidence is unavailable.' }] } })
    }
  } else {
    reply({ error: { code: -32601, message: 'Method not supported.' } })
  }
}
