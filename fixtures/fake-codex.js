// A fake Codex CLI that uses the same stdio evidence tools as the real CLI.
import { spawn } from 'node:child_process'
import { once } from 'node:events'
import { createInterface } from 'node:readline'
import { appendFileSync, readFileSync, writeFileSync } from 'node:fs'
import assert from 'node:assert/strict'

const args = process.argv.slice(2)

function write(stream, text) {
  return new Promise((resolve, reject) => {
    stream.write(text, error => error ? reject(error) : resolve())
  })
}

async function readEvidence(mode) {
  const config = key => {
    const prefix = 'mcp_servers.peekpal_project.' + key + '='
    return JSON.parse(args.find(arg => arg.startsWith(prefix)).slice(prefix.length))
  }
  const child = spawn(config('command'), config('args'), { stdio: ['pipe', 'pipe', 'inherit'] })
  const closed = once(child, 'close')
  const lines = createInterface({ input: child.stdout })[Symbol.asyncIterator]()
  let id = 0
  async function request(method, params) {
    const requestId = ++id
    child.stdin.write(JSON.stringify({ jsonrpc: '2.0', id: requestId, method, params }) + '\n')
    const { value, done } = await lines.next()
    assert.equal(done, false)
    const response = JSON.parse(value)
    assert.equal(response.id, requestId)
    assert.ok(response.result, JSON.stringify(response.error))
    return response.result
  }
  async function read(name, args = {}) {
    const item = { id: 'tool-' + id, type: 'mcp_tool_call', server: 'peekpal_project', tool: name }
    console.log(JSON.stringify({ type: 'item.started', item }))
    const result = await request('tools/call', { name, arguments: args })
    console.log(JSON.stringify({ type: 'item.completed', item: { ...item, result } }))
    assert.ok(!result.isError, JSON.stringify(result))
    return JSON.parse(result.content[0].text)
  }
  try {
    await request('initialize', { protocolVersion: '2025-06-18' })
    const { tools } = await request('tools/list')
    assert.deepEqual(tools.map(tool => tool.name), ['read_project_update', 'read_project_chat_history', 'read_project_files'])
    if (mode === 'no-update') return { update: {} }
    const update = await read('read_project_update')
    for (const key of ['workingTree', 'stagedChanges', 'unstagedChanges', 'projectDocuments', 'stagedDiff', 'unstagedDiff']) {
      assert.equal(update[key], undefined, 'The first read must contain only chat evidence')
    }
    if (mode === 'older-context') {
      const [session] = update.changedSessions
      const history = await read('read_project_chat_history', { session, query: 'original decision' })
      assert.match(history.messages[0].text, /Preserve the original decision/)
      await assert.rejects(read('read_project_files', { paths: ['../unrelated.md'] }), /Read the project update first/)
    }
    const verify = !mode && update.sessions.some(session => session.messages.some(entry =>
      entry.kind === 'user' && entry.text === 'Verify the working copy'))
    let repository
    if (verify) {
      repository = await read('read_project_files', { paths: ['README.md'] })
      const index = await read('read_project_files')
      assert.ok(index.workingTree.some(line => line.includes('README.md')))
      assert.ok(index.stagedChanges.some(entry => entry.path === 'README.md'))
      assert.ok(index.unstagedChanges.some(entry => entry.path === 'README.md'))
      assert.ok(index.projectDocuments.paths.includes('README.md'))
    }
    return { update, repository }
  } finally {
    child.stdin.end()
    await closed
  }
}

if (args[0] === 'login') {
  console.log('Logged in using ChatGPT')
} else if (args.includes('exec')) {
  if (process.env.PEEKPAL_TEST_EXEC_CALLS) appendFileSync(process.env.PEEKPAL_TEST_EXEC_CALLS, 'exec\n')
  const prompt = readFileSync(0, 'utf8')
  assert.match(prompt, /Call read_project_update first/)
  assert.doesNotMatch(prompt, /New chat result|Synthetic context-limit fixture|PeekPal fixture documentation/)
  const mode = process.env.PEEKPAL_TEST_NARRATION
  const { update: chats, repository } = await readEvidence(mode)
  const chatText = JSON.stringify(chats)
  const path = args[args.indexOf('--output-last-message') + 1]
  if (mode === 'large-output') {
    await write(process.stderr, 'Private synthetic evidence\n' + 's'.repeat(200 * 1024))
    await write(process.stdout, 'o'.repeat(200 * 1024))
    if (chatText.includes('Synthetic context-limit fixture')) {
      await write(process.stdout, '\n{"type":"error","message":"context_length_exceeded"}\n')
      process.exitCode = 7
    } else {
      writeFileSync(path, JSON.stringify({ markdown: '# PeekPal · Story delivered' }))
    }
  } else if (mode === 'no-update') {
    writeFileSync(path, JSON.stringify({ markdown: '# PeekPal · Missing repository evidence' }))
  } else if (mode === 'older-context') {
    assert.doesNotMatch(chatText, /Preserve the original decision/)
    writeFileSync(path, JSON.stringify({ markdown: '# PeekPal · Earlier decision recovered' }))
  } else {
    assert.doesNotMatch(chatText, /Outside project|Private tool output|Private reasoning/)
    if (repository) {
      assert.match(repository.stagedDiff.text, /PeekPal fixture documentation/)
      assert.match(repository.unstagedDiff.text, /New working copy note/)
      assert.ok(repository.files.entries.some(entry => entry.text.includes('New working copy note')))
    }
    const changed = new Set(chats.appendedEvidence.filter(entry => entry.completedTurns || entry.finalAnswers)
      .map(entry => entry.session))
    const finished = chats.sessions.find(session => changed.has(session.session) && session.state === 'ended')
    const result = finished?.messages.findLast(entry => entry.kind === 'answer')?.text
    writeFileSync(path, JSON.stringify({ markdown: result ? '# PeekPal · ' + result : null }))
    if (process.env.PEEKPAL_TEST_RESULT_LOG) appendFileSync(process.env.PEEKPAL_TEST_RESULT_LOG, result ? 'story\n' : 'skip\n')
  }
  if (!process.exitCode) console.log(JSON.stringify({ type: 'turn.completed' }))
} else {
  throw new Error('Unexpected fake Codex invocation: ' + args[0])
}
