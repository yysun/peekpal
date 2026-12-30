import test from 'node:test'
import { createHash } from 'node:crypto'
import assert from 'node:assert/strict'
import { spawn } from 'node:child_process'
import { once } from 'node:events'
import { mkdirSync, utimesSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { storyHome } from './story-home.js'
import { godot } from './app.js'

test('Windows dev restores preferences and follows new Codex and Claude turns', {
  skip: process.platform !== 'win32', timeout: 150000
}, async t => {
  const { home, project, env, chat, user, event, claudeChat, claudeUser } = storyHome(t)
  const other = join(home, 'Another project')
  mkdirSync(other)
  // Windows can leave the last-write time unchanged while an agent holds the file open.
  const stale = Math.floor(Date.now() / 1000) - 3600
  const codex = chat(user('earlier') + event('task_complete'), other)
  const third = join(home, 'Third project')
  mkdirSync(third)
  const claude = claudeChat(claudeUser('earlier', { cwd: third }), third.replace(/[^a-zA-Z0-9]/g, '-'))
  for (const session of [codex, claude]) utimesSync(session.file, stale, stale)
  const skills = join(home, '.peekpal', 'skills')
  mkdirSync(skills, { recursive: true })
  writeFileSync(join(skills, 'view-' + 'a'.repeat(64) + '.json'), JSON.stringify({ version: 1, view: 'kart' }))
  const saved = join(home, 'Last project')
  mkdirSync(saved)
  chat(user('old') + event('task_complete'), saved)
  const key = createHash('sha256').update(JSON.stringify([saved.replaceAll('\\', '/'), ['account', 'user']])).digest('hex')
  writeFileSync(join(skills, key + '.json'), JSON.stringify({ version: 1, headline: 'Earlier work', workstreams: [] }))
  writeFileSync(join(skills, 'model-' + 'b'.repeat(64) + '.json'), JSON.stringify({ version: 1, model: 'fixture:1b', base_url: 'http://127.0.0.1:1/v1' }))
  Object.assign(env, { GODOT: godot, USERPROFILE: home, INIT_CWD: project, npm_lifecycle_event: 'dev:godot' })
  delete env.HOME
  delete env.PEEKPAL_HOME
  // On Windows child.kill cannot deliver Ctrl+C. Ask the watcher to shut
  // down through its normal SIGINT handler when the test closes stdin.
  const launch = `await import('./tests/dev.mjs')
    process.stdin.on('end', () => process.emit('SIGINT')).resume()`
  const watcher = spawn(process.execPath, ['--input-type=module', '-e', launch, 'tests/dev.mjs', '--headless', '--log-file', join(home, 'dev.log')],
    { cwd: join(import.meta.dirname, '..'), env, windowsHide: true })
  const closed = once(watcher, 'close')
  let output = ''
  for (const stream of [watcher.stdout, watcher.stderr]) stream.setEncoding('utf8').on('data', s => { output += s })
  async function until(pattern, attempts = 120) {
    for (let i = 0; i < attempts && watcher.exitCode === null; i++) {
      if (pattern.test(output)) return
      await wait(150)
    }
    assert.fail(output)
  }
  try {
    // The first launch also imports every asset on a cold runner.
    await until(/^watching 0/m, 400)
    assert.match(output, /^view kart/m)
    await until(/^restored story 0 workstreams/m)
    assert.match(output, /^following away/m)
    output = ''
    codex.append(event('task_started', { turn_id: 'next' }) + user('Codex test', 'next'))
    utimesSync(codex.file, stale, stale)
    await until(/^following away/m)
    await until(/^watching 1/m)
    assert.doesNotMatch(output, /SCRIPT ERROR|Codex test/)
    output = ''
    claude.append(claudeUser('Claude test', { cwd: third }))
    utimesSync(claude.file, stale, stale)
    await until(/^following away/m)
    await until(/^watching 1/m)
    chat(user('back'), project)
    await until(/^following home/m)
    assert.doesNotMatch(output, /SCRIPT ERROR|Codex test|Claude test/)
  } finally {
    watcher.stdin.end()
    await closed
  }
})
