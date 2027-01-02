import { randomUUID } from 'node:crypto'
import { appendFileSync, mkdirSync, mkdtempSync, realpathSync, rmSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { tmpdir } from 'node:os'

// Pass the same absolute directories as the launcher, isolated from the user's profile.
export function fixtureArgs(env, history = join(env.TMPDIR, '.peekpal')) {
  return [
    '--codex-home=' + (env.CODEX_HOME || join(env.TMPDIR, '.codex')),
    '--claude-home=' + (env.CLAUDE_CONFIG_DIR || join(env.TMPDIR, '.claude')),
    '--history-home=' + history,
    '--voice-home=' + join(env.TMPDIR, '.local/share/peekpal'),
  ].map(arg => arg.replaceAll('\\', '/'))
}

export function storyHome(t) {
  const home = realpathSync.native(mkdtempSync(join(tmpdir(), 'peekpal-story-test-')))
  t.after(() => rmSync(home, { recursive: true, force: true }))
  const root = join(home, '.codex')
  const project = join(home, 'project')
  const folder = join(root, 'sessions', ...new Date().toISOString().slice(0, 10).split('-'))
  mkdirSync(folder, { recursive: true })
  mkdirSync(project)
  mkdirSync(join(home, '.claude', 'projects'), { recursive: true })
  const env = {
    ...process.platform === 'win32' ? process.env : { PATH: process.env.PATH }, // Programs there need more of it.
    HOME: home, CODEX_HOME: root, CLAUDE_CONFIG_DIR: join(home, '.claude'), TMPDIR: home,
  }
  const event = (type, data = {}) => JSON.stringify({ timestamp: new Date().toISOString(),
    type: 'event_msg', payload: { type, turn_id: 'test-turn', ...data } }) + '\n'
  const user = (message, turn = 'test-turn') => event('user_message', { message, turn_id: turn })
  const agent = (content, phase = 'commentary', turn = 'test-turn') => event('item_completed', {
    turn_id: turn,
    item: { type: 'AgentMessage', id: randomUUID(), phase, content },
  })
  function chat(body, cwd = project, owner = 'account', fields = {}) {
    const id = randomUUID()
    const file = join(folder, 'rollout-test-' + id + '.jsonl')
    const header = { type: 'session_meta', payload: { id, cwd, source: 'vscode', originator: 'Codex Desktop',
      thread_source: 'user', creator_user_id: 'user', creator_account_id: owner, ...fields } }
    // The body was stamped before this call. A later start would put its messages out of order.
    const { timestamp } = JSON.parse(body.split('\n')[0])
    const started = JSON.stringify({ ...JSON.parse(event('task_started')), timestamp }) + '\n'
    writeFileSync(file, JSON.stringify(header) + '\n' + started + body)
    return { file, append: lines => appendFileSync(file, lines) }
  }
  // Claude Code writes one row per content block and keeps the working folder on each row.
  const claudeHome = join(home, '.claude')
  const claudeRow = (type, content, fields = {}, message = {}) => JSON.stringify({ type, uuid: randomUUID(),
    timestamp: new Date().toISOString(), cwd: project, isSidechain: false,
    message: { role: type, content, ...message }, ...fields }) + '\n'
  const claudeUser = (text, fields) => claudeRow('user', [{ type: 'text', text }], { origin: { kind: 'human' }, ...fields })
  const claudeSays = (text, stop_reason = 'end_turn', fields) =>
    claudeRow('assistant', [{ type: 'text', text }], fields, { stop_reason })
  function claudeChat(body, folder = '-project') {
    const parent = join(claudeHome, 'projects', folder)
    mkdirSync(parent, { recursive: true })
    const file = join(parent, randomUUID() + '.jsonl')
    writeFileSync(file, body)
    return { file, append: lines => appendFileSync(file, lines) }
  }
  return { home, root, project, env, chat, user, agent, event, claudeHome, claudeChat, claudeRow, claudeUser, claudeSays }
}

// The start of a signature as Claude Code writes it, with its label.
export const signature = label => Buffer.concat([Buffer.from([8, 4, 18, 189, 6, 10, 16, 8, 36, 24, 2, 56, 1, 66, label.length]), Buffer.from(label), Buffer.alloc(60, 7)]).toString('base64')
