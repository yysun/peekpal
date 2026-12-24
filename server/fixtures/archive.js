// Disposable Codex-shaped files for both reader tests and CLI checks.
import { DatabaseSync } from 'node:sqlite'
import { mkdtempSync, mkdirSync, realpathSync, rmSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { tmpdir } from 'node:os'
import { randomUUID } from 'node:crypto'

export function fixture(t) {
  const home = realpathSync(mkdtempSync(join(tmpdir(), 'peekpal-test-')))
  const root = join(home, '.codex')
  const project = join(home, 'app')
  mkdirSync(project)
  mkdirSync(join(root, 'sessions'), { recursive: true })
  const index = join(root, 'state_5.sqlite')
  const db = new DatabaseSync(index)
  t.after(() => {
    db.close()
    rmSync(home, { recursive: true, force: true })
  })
  db.exec('CREATE TABLE threads(id,rollout_path,cwd,recency_at,creator_account_id,creator_user_id,' +
    'originator,source,thread_source,archived,attached_thread_parent_id,tokens_used);' +
    'CREATE TABLE thread_spawn_edges(child_thread_id)')
  const now = Date.now()
  const time = new Date(now).toISOString()
  const event = (type, data = {}, timestamp = time) => JSON.stringify({
    type: 'event_msg', timestamp, payload: { type, turn_id: 'first', ...data },
  }) + '\n'
  const item = data => event('item_completed', { item: data })
  const message = (content, phase = 'commentary', id = 'a') => item({ id, type: 'AgentMessage', phase, content })
  function session(body = '', cwd = project) {
    const id = randomUUID()
    const file = join(root, 'sessions', 'rollout-' + id + '_sample-chat.jsonl')
    db.prepare("INSERT INTO threads VALUES (?,?,?,?,'account','owner','Codex Desktop','vscode','user',0,NULL,11)")
      .run(id, file, cwd, Math.floor(now / 1000))
    const header = JSON.stringify({ type: 'session_meta', payload: { id, cwd, originator: 'Codex Desktop' } }) + '\n'
    writeFileSync(file, header + event('task_started') + body)
    return { id, file, header }
  }
  return { home, root, project, db, index, now, event, item, message, session }
}
