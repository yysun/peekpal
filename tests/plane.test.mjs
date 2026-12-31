// The plane in the packaged app, one check per subject.
import test from 'node:test'
import assert from 'node:assert/strict'
import { join } from 'node:path'
import { installed } from './godot.js'

const checks = [
  ['precomputed terrain', 'terrain.gd', /Terrain passed/],
  ['idle flight over cities', 'city_test.gd', /idle flight passed/, '--view=plane'],
  ['flight home', 'home_test.gd', /flight home passed/, '--view=plane'],
  ['headline speaker', 'speaker_test.gd', /headline speaker passed/, '--view=plane'],
  ['instruments', 'instruments_test.gd', /flight instruments passed/, '--view=plane'],
  ['engine and orchestra', 'engine_test.gd', /Engine controls passed/, '--view=plane', '--test-orchestra'],
  ['engine and jazz', 'engine_test.gd', /Engine controls passed/, '--view=plane', '--test-jazz'],
  ['stunts under a steady camera', 'motion_test.gd', /inside camera: true/],
  ['crosswind', 'crosswind_test.gd', /Crosswind passed/],
  ['clouds', 'clouds_test.gd', /Clouds passed/],
  ['questions', 'plane_questions_test.gd', /Plane questions passed/],
  ['status line', 'status_test.gd', /Status line passed/],
  ['plane status', 'plane_status_test.gd', /Plane status passed/],
]

test('the plane', { concurrency: 4, timeout: 180000 }, async t => {
  const run = installed(t)
  await Promise.all(checks.map(([name, script, passed, ...args]) => t.test(name, async t =>
    assert.match(await run(t, ['--script', join(import.meta.dirname, script)], ...args), passed))))
})
