// One Codex log, row by row, through the real viewer. Once with commentary and once without.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawn, execFileSync } from 'node:child_process'
import { join } from 'node:path'
import { setTimeout as wait } from 'node:timers/promises'
import { storyHome, fixtureArgs } from './story-home.js'
import { godot } from './app.js'
import { installForTest } from './godot.js'
import { slashes } from '../app/scripts/runtime.mjs'

// Tool, and whether it failed.
const WORK = [['Edit'], ['Bash', true], ['Edit'], ['Bash']]

for (const stories of [true, false]) test('a log plays once, ' + (stories ? 'with' : 'without') + ' commentary', { timeout: 60000 }, async t => {
  let viewer, closed
  t.after(async () => { viewer?.kill(); await closed })
  const { home, project, env, chat, event, agent, user } = storyHome(t), app = join(home, 'app')
  installForTest(app, env)
  if (process.platform === 'win32') execFileSync(godot, ['--headless', '--path', app, '--import'], { env, stdio: 'pipe', timeout: 60000 })
  let out = ''
  const output = () => out
  const session = chat(user('private prompt'))
  // Windows scans the isolated home and validates ownership through inventory.exe.
  const args = process.platform === 'win32' ? [] : ['--session=' + session.file]
  viewer = spawn(godot, ['--headless', '--path', app, '--', ...fixtureArgs(env), '--project=' + slashes(project), ...args], { env })
  closed = new Promise(resolve => viewer.on('close', resolve))

  for (const stream of [viewer.stdout, viewer.stderr]) stream.on('data', data => { out += data })
  const until = async (done, seconds, what) => {
    for (const end = Date.now() + seconds * 1000; !done(); await wait(50)) assert.ok(Date.now() < end && viewer.exitCode === null, `no ${what}\n${out}`)
  }
  const events = () => output().match(/^(?:turn\.\w+|user\.followup|tool\.finished(?: failed)?|floating headline)$/gm) ?? []
  const expect = async expected => {
    await until(() => events().length >= expected.length, 15, expected.at(-1))
    assert.deepEqual(events(), expected)
  }
  const expected = ['turn.started']
  await expect(expected)
  const extra = event('item_completed',{item:{type:'UserMessage',id:'extra',content:[{type:'Text',text:'private prompt two'}]}})
  session.append(extra + extra + user('private prompt two'))
  expected.push('user.followup', 'floating headline') // On shows the deduplicated original once, above the flight.
  await expect(expected)
  const progress = async text => {
    if (!stories) return
    const row = agent([{ type: 'Text', text }])
    session.append('malformed\n' + row.slice(0, -1))
    await wait(350)
    assert.deepEqual(events(), expected)
    session.append('\n' + row + JSON.stringify({ type: 'response_item', payload: JSON.parse(row).payload.item }) + '\n')
    expected.push('floating headline')
    await expect(expected)
  }
  await progress('I’m checking the replay controls and the colours for failed commands.')
  for (const [i, [name, failed]] of WORK.entries()) {
    const item = { type: name === 'Bash' ? 'CommandExecution' : 'FileChange', id: String(i),
      status: failed ? 'failed' : 'completed', ...(name === 'Bash' ? { exit_code: failed ? 1 : 0 } : {}) }
    const result = event('item_completed', { item })
    session.append(result + result)
    expected.push(failed ? 'tool.finished failed' : 'tool.finished')
    await expect(expected)
    if (failed) {
      await progress('The replay check failed. I’ll fix the timing and run it again.')
    }
  }
  session.append(agent([{ type: 'Text', text: 'The replay works now.' }], 'final_answer'))
  session.append(event('task_complete'))
  expected.push('turn.finished', 'floating headline') // The answer, once the message before it has been read.
  await expect(expected)
  assert.doesNotMatch(output(), /^headline cleared$/m)
  session.append(event('task_started', { turn_id: 'next' }) + event('task_complete', { turn_id: 'next' }))
  await expect([...expected, 'turn.started', 'turn.finished'])
  await wait(300)
  assert.equal(output().match(/^headline cleared$/gm)?.length ?? 0, 0)
  assert.doesNotMatch(output(), /SCRIPT ERROR|ERROR:|private prompt|replay works|replay controls/)
})
