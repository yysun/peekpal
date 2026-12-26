// A question an agent leaves open goes to Ollama word for word.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawnSync } from 'node:child_process'
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { godot, install } from './app.js'

test('the model is told which question is still open', t => {
  const home = mkdtempSync(join(tmpdir(), 'peekpal-question-')), app = join(home, 'app'), script = join(home, 'ask.gd')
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
  const results = [...stdout.matchAll(/^> (.*)$/gm)].map(([, text]) => JSON.parse(text))
  assert.equal(results.length, cases.length, stdout + stderr)
  cases.forEach(([list, asks], i) => {
    assert.equal(results[i].messages.length, 1 + list.length / 2)
    assert.equal(results[i].asks, asks)
  })
})
