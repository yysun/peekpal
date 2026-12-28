import test from 'node:test'
import assert from 'node:assert/strict'
import { frameRate } from '../src/frame-rate.js'

function frames(rate, hz, start, active) {
  let count = 0
  for (let i = 0; i < hz * 10; i++) {
    const timestamp = start + Math.round((i * 10000) / hz) / 10
    if (rate.due(timestamp, active)) count++
  }
  return count
}

test('draw at display speed up to 60 FPS during work and 30 FPS after quiet flight', () => {
  for (const hz of [30, 60, 90, 120, 144, 165, 240]) {
    const rate = frameRate(0)
    assert.equal(frames(rate, hz, 0, true), 10 * Math.min(hz, 60))
    assert.equal(frames(rate, hz, 40000, false), 300)
    assert.equal(frames(rate, hz, 50000, true), 10 * Math.min(hz, 60))
  }
})

test('30 seconds since the last activity, then work or controls wake the very next frame', () => {
  const rate = frameRate(0)
  assert.ok(rate.due(50000, true))
  assert.ok(rate.due(79980, false))
  assert.ok(rate.due(80000, false))
  assert.equal(rate.due(80008, false), false)
  rate.wake(80009)
  assert.ok(rate.due(80016, false))
  assert.equal(rate.due(80025, false), false)
  assert.ok(rate.due(80033, false))
  assert.ok(rate.due(110010, false))
  assert.equal(rate.due(110018, false), false)
  assert.ok(rate.due(110026, true))
})

test('a long pause never creates a backlog of frames', () => {
  const rate = frameRate(0)
  assert.ok(rate.due(0, true))
  assert.ok(rate.due(90000, false))
  for (const now of [90004, 90012, 90028]) assert.equal(rate.due(now, false), false)
  assert.ok(rate.due(90033.3, false))
})
