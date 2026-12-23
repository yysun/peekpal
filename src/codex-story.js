import { execFile, spawn } from 'node:child_process'
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { createInterface } from 'node:readline'
import { fileURLToPath } from 'node:url'
import { promisify } from 'node:util'
import { storyInstructions } from './story-prompt.js'

const run = promisify(execFile)
const schema = fileURLToPath(new URL('../prompts/story-output.schema.json', import.meta.url))
const evidenceTool = fileURLToPath(new URL('./story-evidence.js', import.meta.url))
const diagnosticLimit = 8192
const storyTimeout = 60_000

function drainTail(stream) {
  let tail = Buffer.alloc(0)
  stream?.on('data', chunk => {
    tail = Buffer.concat([tail, chunk.subarray(-diagnosticLimit)]).subarray(-diagnosticLimit)
  })
  return () => tail.toString('utf8')
}

function failureReason(output) {
  if (/context_length_exceeded|context window (?:limit|exceeded)|input (?:is )?too long/i.test(output)) {
    return 'Codex reported that the evidence exceeded its context limit'
  }
  if (/rate_limit_exceeded|usage_limit_reached|rate limit|usage limit/i.test(output)) {
    return 'Codex reported a rate or usage limit'
  }
  if (/401 Unauthorized|invalid_authentication|authentication (?:failed|required)/i.test(output)) {
    return 'Codex could not authenticate the story request'
  }
  if (/ECONNRESET|ETIMEDOUT|connection refused|stream disconnected/i.test(output)) {
    return 'Codex lost its connection while generating the story'
  }
  return 'Codex exited before completing the project story'
}

async function runStory(args, { cwd, env, signal, revision, loginMs }, prompt) {
  const timeout = AbortSignal.timeout(storyTimeout)
  const started = performance.now()
  const child = spawn('codex', args, { cwd, env, signal: AbortSignal.any([signal, timeout]) })
  const stdout = drainTail(child.stdout)
  const stderr = drainTail(child.stderr)
  let firstToolMs
  let lastToolMs
  let turnCompletedMs
  const pendingTools = new Map()
  const tools = []
  createInterface({ input: child.stdout }).on('line', line => {
    if (line.length > 512 * 1024) return
    let event
    try { event = JSON.parse(line) } catch { return }
    const elapsed = Math.round(performance.now() - started)
    if (event?.type === 'turn.completed') turnCompletedMs = elapsed
    const item = event?.item
    if (item?.type !== 'mcp_tool_call' || item.server !== 'peekpal_project') return
    if (event.type === 'item.started') {
      firstToolMs ??= elapsed
      pendingTools.set(item.id, elapsed)
    }
    if (event.type === 'item.completed') {
      lastToolMs = elapsed
      const begin = pendingTools.get(item.id)
      const bytes = item.result?.content?.reduce((sum, part) => sum + Buffer.byteLength(part.text ?? ''), 0)
      tools.push({ name: item.tool, ms: begin === undefined ? undefined : elapsed - begin, bytes })
      pendingTools.delete(item.id)
    }
  })
  let launchError
  child.on('error', error => { launchError = error })
  const closed = new Promise(resolve => child.once('close', (code, killedBy) => resolve({ code, killedBy })))
  child.stdin?.on('error', () => {})
  child.stdin?.end(prompt)

  const { code, killedBy } = await closed
  signal.throwIfAborted()
  console.error('PeekPal story timing ' + JSON.stringify({ revision, loginMs, firstToolMs, lastToolMs,
    turnCompletedMs, execMs: Math.round(performance.now() - started), tools }))
  if (code === 0) return
  if (timeout.aborted) throw new Error('Codex exceeded the 60-second story timeout.')
  if (launchError) throw new Error('PeekPal could not launch the Codex CLI for the project story.')
  const status = killedBy ? 'signal ' + killedBy : 'exit ' + code
  throw new Error(failureReason(stdout() + '\n' + stderr()) + ' (' + status + ').')
}

export async function summarizeWithCodex(project, root, candidate, previous, signal) {
  const env = { ...process.env }
  for (const key of ['OPENAI_API_KEY', 'CODEX_API_KEY', 'OPENAI_BASE_URL', 'CODEX_BASE_URL']) delete env[key]
  const cwd = await mkdtemp(join(tmpdir(), 'peekpal-story-'))
  try {
    let login
    const loginStarted = performance.now()
    try {
      login = await run('codex', ['login', 'status'], { cwd, env, signal, timeout: 5000, maxBuffer: 8192 })
    } catch {
      throw new Error('Codex login is unavailable. Sign in to the Codex CLI with ChatGPT.')
    }
    if (!/Logged in using ChatGPT\b/.test(login.stdout + login.stderr)) {
      throw new Error('PeekPal narration requires a Codex CLI sign-in with ChatGPT.')
    }
    const loginMs = Math.round(performance.now() - loginStarted)
    signal.throwIfAborted()
    const input = join(cwd, 'scope.json')
    await writeFile(input, JSON.stringify({ project, root, files: candidate.files, changed: candidate.changed,
      hasPrevious: Boolean(previous) }),
      { mode: 0o600 })
    let prompt = storyInstructions() +
      '\n\n## Evidence tools for this run\n\n' +
      'Call read_project_update first. It returns newly appended chat evidence and turn outcomes. ' +
      'Use the chats and the last published update to write the story. If there is no meaningful change, return null without fetching details. ' +
      'A clear chat result can be published as a reported result. Use read_project_files only if independent verification could materially change a claim ' +
      'about the working tree, a test result, or a requirement. Pass known paths directly, or omit paths if you need Git status and the document index. ' +
      'Use read_project_chat_history when an earlier message could change the interpretation. ' +
      'Use the previous update for workstreams that did not change. Return the requested Markdown in the markdown field.\n'
    if (previous) prompt += '\n## Last published update\n\n' + JSON.stringify(previous) + '\n'
    signal.throwIfAborted()
    const output = join(cwd, 'story.json')
    await runStory(['-a', 'never', 'exec', '-c', 'model_reasoning_effort="low"',
      '--sandbox', 'read-only', '--ephemeral', '--ignore-user-config', '--skip-git-repo-check', '--color', 'never',
      '--disable', 'shell_tool', '--disable', 'hooks', '--disable', 'apps', '--disable', 'plugins',
      '-c', 'web_search="disabled"',
      '-c', 'mcp_servers.peekpal_project.command=' + JSON.stringify(process.execPath),
      '-c', 'mcp_servers.peekpal_project.args=' + JSON.stringify([evidenceTool, input]),
      '-c', 'mcp_servers.peekpal_project.required=true',
      '-c', 'mcp_servers.peekpal_project.default_tools_approval_mode="auto"',
      '-c', 'mcp_servers.peekpal_project.tools.read_project_update.output_token_limit=10000',
      '-c', 'mcp_servers.peekpal_project.tools.read_project_chat_history.output_token_limit=8000',
      '-c', 'mcp_servers.peekpal_project.tools.read_project_files.output_token_limit=16000',
      '--json', '--output-schema', schema, '--output-last-message', output, '-'],
    { cwd, env, signal, revision: candidate.sourceRevision, loginMs }, prompt)
    let evidence
    try {
      evidence = JSON.parse(await readFile(join(cwd, 'evidence-read.json'), 'utf8'))
    } catch {
      throw new Error('Codex did not read the scoped project update.')
    }
    if (!evidence.changed) return null
    try {
      const { markdown } = JSON.parse(await readFile(output, 'utf8'))
      if (markdown === null) return null
      if (typeof markdown !== 'string' || !/^# .+/.test(markdown.trim()) || markdown.length > 12_000) {
        throw new Error('Invalid story')
      }
      return markdown.trim()
    } catch {
      throw new Error('Codex did not return a valid project story. The next eligible change can try again.')
    }
  } finally {
    await rm(cwd, { recursive: true, force: true })
  }
}
