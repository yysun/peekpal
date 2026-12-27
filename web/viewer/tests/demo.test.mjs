import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { Script } from 'node:vm'
import { activity, agents, formation } from '../src/demo.js'

test('sample updates hand the lead to both sources and loop after a commit', () => {
  const fleet = formation()
  const first = fleet.current()
  const events = [first, ...activity.map(() => fleet.next())]
  assert.equal(events.at(-1).pilot, first.pilot)
  assert.equal(events.filter((event) => event.commit).length, 1)
  assert.deepEqual(new Set(events.map((event) => agents[event.pilot].name)), new Set(['Codex', 'Claude Code']))
  for (const { slots, pilot } of events) {
    assert.equal(slots[0], pilot)
    assert.deepEqual([...slots].sort(), [0, 1, 2])
  }
})

for (const [id, agent] of agents.entries()) {
  test(
    'choosing ' + agent.name + ' plane ' + id + ' preserves the formation and advances to a different task',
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

test('the delivered HTML embeds the renderer, font, map and licenses without external resources', () => {
  const html = readFileSync(new URL('../../dist/offline/PeekPal.html', import.meta.url), 'utf8')
  assert.ok(Buffer.byteLength(html) < 2_000_000)
  assert.match(html, /default-src 'none'/)
  assert.match(html, /data:font\/woff2;base64,[a-z0-9+/]{5000}/i)
  assert.match(html, /three\.js authors/)
  assert.match(html, /The Nunito Project Authors/)
  assert.match(html, /Valencia/)
  assert.doesNotMatch(html, /\bMAP_DATA\b|FONT_DATA|\/\* FLIGHT \*\//)
  const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/gi)]
  assert.equal(scripts.length, 1)
  new Script(scripts[0][1])
  assert.doesNotMatch(html.replace(scripts[0][0], ''), /<(?:script|img|link|iframe|source)\b/i)
})
