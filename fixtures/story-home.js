import { randomUUID } from 'node:crypto'
import { appendFileSync, mkdirSync, mkdtempSync, realpathSync, rmSync, writeFileSync } from 'node:fs'
import { delimiter, join } from 'node:path'
import { tmpdir } from 'node:os'
import { fileURLToPath } from 'node:url'

export function storyHome(t) {
  const home = realpathSync(mkdtempSync(join(tmpdir(), 'peekpal-story-test-')))
  t.after(() => rmSync(home, { recursive: true, force: true }))
  const root = join(home, '.codex')
  const project = join(home, 'project')
  const folder = join(root, 'sessions', ...new Date().toISOString().slice(0, 10).split('-'))
  mkdirSync(folder, { recursive: true })
  mkdirSync(project)
  const shim = join(home, 'codex')
  writeFileSync(shim, '#!/bin/sh\nexec "$PEEKPAL_TEST_NODE" "$PEEKPAL_TEST_CODEX" "$@"\n', { mode: 0o700 })
  const env = {
    HOME: home, CODEX_HOME: root, TMPDIR: home, PATH: home + delimiter + process.env.PATH,
    PEEKPAL_TEST_NODE: process.execPath, PEEKPAL_TEST_CODEX: fileURLToPath(new URL('./fake-codex.js', import.meta.url)),
    PEEKPAL_TEST_EXEC_CALLS: join(home, 'exec-calls'), PEEKPAL_TEST_RESULT_LOG: join(home, 'exec-results'),
  }
  const event = (type, data = {}) => JSON.stringify({ timestamp: new Date().toISOString(),
    type: 'event_msg', payload: { type, turn_id: 'test-turn', ...data } }) + '\n'
  const user = (message, turn = 'test-turn') => event('user_message', { message, turn_id: turn })
  const agent = (content, phase = 'commentary', turn = 'test-turn') => event('item_completed', {
    turn_id: turn,
    item: { type: 'AgentMessage', id: randomUUID(), phase, content },
  })
  function chat(body, cwd = project, owner = 'account') {
    const id = randomUUID()
    const file = join(folder, 'rollout-test-' + id + '.jsonl')
    const header = { type: 'session_meta', payload: { id, cwd, source: 'vscode', originator: 'Codex Desktop',
      thread_source: 'user', creator_user_id: 'user', creator_account_id: owner } }
    writeFileSync(file, JSON.stringify(header) + '\n' + event('task_started') + body)
    return { file, append: lines => appendFileSync(file, lines) }
  }
  return { home, root, project, env, chat, user, agent, event }
}
