// Direct-log version of Plane's live sequence. Reuse its disposable home,
// Godot process, timings and with/without narration runs. No HTTP fixtures.
import assert from 'node:assert/strict'

export async function checkSession({ chat, event, agent, user, launch, until, show, stories, wait, work, output }) {
  const session = chat(user('private prompt'))
  const closed = launch('--session=' + session.file)
  const events = () => output().match(/^(?:turn\.\w+|user\.followup|tool\.finished(?: failed)?|floating headline)$/gm) ?? []
  const expect = async expected => {
    await until(() => events().length >= expected.length, 15, expected.at(-1))
    assert.deepEqual(events(), expected)
  }
  const expected = ['turn.started']
  await expect(expected)
  const extra = event('item_completed',{item:{type:'UserMessage',id:'extra',content:[{type:'Text',text:'private prompt two'}]}})
  session.append(extra + extra + user('private prompt two'))
  expected.push('user.followup')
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
  if (show) await wait(2500)
  for (const [i, [name, , before, takes, failed]] of work.entries()) {
    if (name !== 'Bash' && name !== 'Edit') continue
    if (show) await wait(before + takes)
    const item = { type: name === 'Bash' ? 'CommandExecution' : 'FileChange', id: String(i),
      status: failed ? 'failed' : 'completed', ...(name === 'Bash' ? { exit_code: failed ? 1 : 0 } : {}) }
    const result = event('item_completed', { item })
    session.append(result + result)
    expected.push(failed ? 'tool.finished failed' : 'tool.finished')
    await expect(expected)
    if (failed) {
      await progress('The replay check failed. I’ll fix the timing and run it again.')
      if (show) await wait(2500)
    }
  }
  session.append(agent([{ type: 'Text', text: 'private final' }], 'final_answer'))
  if (show) await wait(2000)
  session.append(event('task_complete'))
  expected.push('turn.finished')
  await expect(expected)
  assert.doesNotMatch(output(), /^headline cleared$/m)
  session.append(event('task_started', { turn_id: 'next' }) + event('task_complete', { turn_id: 'next' }))
  await expect([...expected, 'turn.started', 'turn.finished'])
  await wait(300)
  assert.equal(output().match(/^headline cleared$/gm)?.length ?? 0, stories ? 1 : 0)
  assert.doesNotMatch(output(), /SCRIPT ERROR|ERROR:|private prompt|private final|replay controls/)
  if (show) await closed
}
