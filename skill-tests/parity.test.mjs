// The skill and the server are separate, but should price and tell the same work alike.
// A failure means one of them changed. Update the other, or drop the check if they are meant to differ.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { godot, install, source } from './skill.js'
import { storyChatDigest } from '../server/src/story-prompt.js'

const server = join(import.meta.dirname, '../server')
for (const [name, theirs] of [['rates.json', 'src/rates.json'], ['local-update.md', 'prompts/local-update.md']])
  test(name + ' is the same in the skill and the server', () =>
    assert.equal(readFileSync(join(source, 'common', name), 'utf8'), readFileSync(join(server, theirs), 'utf8')))

test('both tell the model which question is still open', t => {
  const home = mkdtempSync(join(tmpdir(), 'peekpal-parity-')), app = join(home, 'app'), script = join(home, 'ask.gd')
  t.after(() => rmSync(home, { recursive: true, force: true }))
  install(app)
  const cases = [
    [['answer', 'It stays 1.5 seconds longer.\n\nShould I cut 1.5 seconds?'], 'Should I cut 1.5 seconds?'],
    [['answer', 'Done. Tests pass. **Shall I push it?**'], 'Shall I push it?'],
    [['answer', '已改成深色。要不要也改首页？'], '要不要也改首页？'],
    [['answer', 'Why was it slow? Each key read the index.'], undefined],
    [['answer', 'Shall I push it?', 'user', 'yes'], undefined],
    [['answer', 'Shall I push it?', 'progress', 'I am looking at the branch.'], undefined],
  ]
  writeFileSync(script, `extends SceneTree
func _initialize() -> void:
	for list in ${JSON.stringify(cases.map(([list]) => list))}:
		var chat = load("res://common/story_chat.gd").new()
		chat.clock(1000.0, "now")
		chat.open("t")
		chat.write("user", "Start", "event", "u")
		for i in range(0, list.size(), 2): chat.write(list[i], list[i + 1], "assistant" if list[i] != "user" else "event", str(i))
		print("> ", JSON.stringify(chat.digest(1, 1001.0, true, 9000, []).get("chat", {})))
	quit()
`)
  const { stdout, stderr } = spawnSync(godot, ['--headless', '--path', app, '--script', script], { encoding: 'utf8' })
  const skill = [...stdout.matchAll(/^> (.*)$/gm)].map(([, text]) => JSON.parse(text))
  assert.equal(skill.length, cases.length, stdout + stderr)
  cases.forEach(([list, asks], i) => {
    const entries = [{ id: 0, kind: 'user', text: 'Start' }]
    for (let n = 0; n < list.length; n += 2) entries.push({ id: n + 1, kind: list[n], text: list[n + 1] })
    const { sessions } = storyChatDigest({ sessions: [{ id: 'a', entries, appendedMessages: entries.map(({ id }) => id) }], changedSessions: ['a'] }, false)
    assert.equal(sessions[0].asks, asks)
    assert.equal(skill[i].messages.length, entries.length)
    assert.equal(skill[i].asks, asks)
  })
})
