// Check both generated viewers and the public demo's flight controls.
import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { activity, agents, formation } from '../src/demo.js'
import { statusText } from '../src/status.js'

test('sample updates hand the lead to both sources and loop after a commit', () => {
  const fleet = formation()
  const first = fleet.current()
  const events = [first, ...activity.map(() => fleet.next())]
  assert.equal(events.at(-1).pilot, first.pilot)
  assert.equal(events.filter((event) => event.commit).length, 1)
  assert.deepEqual(new Set(events.map((event) => event.statusApp)), new Set(['codex', 'claude']))
  for (const { slots, pilot } of events) {
    assert.equal(slots[0], pilot)
    assert.deepEqual([...slots].sort(), [0, 1, 2])
  }
})

test('sample activity uses the live labels, ticking elapsed time and final tool counts', () => {
  const fleet = formation()
  const labels = ['Codex is working', 'Claude is editing', 'Codex is reading', 'Codex stopped early', 'Claude is waiting for you', 'Codex finished', 'Claude finished', 'Codex finished']
  for (const label of labels) {
    const event = fleet.current()
    assert.equal(event.badge, 'DEMO')
    assert.equal(event.statusApp, agents[event.slots[0]].app)
    const [agent, text] = statusText(event)
    assert.equal(agent, label)
    assert.match(text, /tokens · .+ thinking · ≈ \$/)
    assert.deepEqual(statusText({ ...event, badge: 'LIVE' }), [label, text])
    assert.equal(event.asking, label === 'Claude is waiting for you')
    if (event.asking) assert.equal(event.trail, 'asking')
    if (label === 'Codex stopped early') assert.equal(event.trail, 'stopped')
    if (['completed', 'stopped'].includes(event.activity.doing)) {
      assert.match(text, / tools · /)
      assert.equal(statusText(event, 3)[1], text)
    } else {
      assert.notEqual(statusText(event, 3)[1], text)
    }
    fleet.next()
  }
})

for (const [file, live] of [
  ['relay/public/plane.html', true],
  ['dist/pages/index.html', false],
]) {
  test(file + ' keeps the activity fixed while only the figures scroll', () => {
    const html = readFileSync(new URL('../../' + file, import.meta.url), 'utf8')
    const row = html.split('<div class="byline">')[1].split('</div>')[0]
    assert.match(row, /id="agent"><\/span><i><\/i>\s*<span id="metrics"><span id="detail"><\/span><\/span>/)
    assert.match(html, /#metrics\s*\{[^}]*overflow-x:auto/)
    assert.match(html, /\.banner \.byline\s*\{[^}]*justify-content:flex-start/)
  })
  test(file + ' opens the available audio controls from a single speaker in the bottom bar', () => {
    const html = readFileSync(new URL('../../' + file, import.meta.url), 'utf8')
    const header = html.split('<header>')[1].split('</header>')[0]
    assert.ok(!header.includes('audioPanel'))
    const footer = html.split('<footer>')[1].split('</footer>')[0]
    assert.match(footer, /id="audioToggle".*aria-expanded="false" aria-controls="audioPanel"/)
    assert.ok(footer.includes('id="audioPanel" class="audio" hidden'))
    const group = footer.split('role="group" aria-label="Audio controls">')[1].split('</div>')[0]
    const buttons = (text) => [...text.matchAll(/<button id="([^"]+)"/g)].map((match) => match[1])
    const audio = live ? ['sound', 'music', 'voice'] : ['sound', 'music']
    assert.deepEqual(buttons(group), audio)
    const sliders = [...group.matchAll(/<input type="range" id="(\w+)Volume" min="0" max="100" value="0" aria-label="(\w+) volume">/g)]
    assert.deepEqual(sliders.map(m => [m[1], m[2]]), live ? [['sound', 'Effects'], ['music', 'Music'], ['voice', 'Voice']] : [])
    assert.equal(group.match(/aria-pressed="false"/g).length, audio.length)
    assert.deepEqual(buttons(footer), ['play', 'next', 'show', 'reset', 'audioToggle', ...audio])
  })
}

for (const [id, agent] of agents.entries()) {
  test(
    'choosing ' + agent.app + ' plane ' + id + ' preserves the formation and advances to a different task',
    () => {
      const fleet = formation()
      const selected = fleet.select(id)
      assert.equal(selected.slots[0], id)
      assert.deepEqual(fleet.select(id), selected)
      const next = fleet.next()
      assert.notEqual(next.pilot, id)
      assert.equal(next.pilot, activity[id + 1].pilot)
      assert.deepEqual([...selected.slots].sort(), [0, 1, 2])
    },
  )
}
