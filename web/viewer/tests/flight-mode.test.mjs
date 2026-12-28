// Exercise the targets baked into all three browser builds, including a show
// started while the live feed is quiet.
import test from 'node:test'
import assert from 'node:assert/strict'
import * as T from 'three'
import { bursts, modes } from '../modes.mjs'
import { flightMode, airflow } from '../src/flight-mode.js'
import { aircraft, ribbon } from '../src/models.js'

test('free flight blends from the current speed and freezes during pause', () => {
  for (const working of [true, false]) {
    const step = flightMode(modes)
    const base = { ...step(2, working, false) }
    assert.equal(base.speed, working ? 1 : 0.15)
    assert.equal(base.fov, working ? 2 : 0)
    const halfway = { ...step(0.75, working, true) }
    assert.equal(halfway.speed, (1.5 + base.speed) / 2)
    assert.deepEqual(step(0, working, true), halfway)
    const show = { ...step(0.75, working, true) }
    assert.ok(Math.abs(show.speed - 1.5) < 1e-6)
    assert.equal(show.fov, 5)
    for (const key of ['propeller', 'engine', 'wind']) assert.ok(show[key] > base[key])
    assert.ok(step(1, working, false).speed > base.speed)
    assert.deepEqual(step(1, working, false), base)
    const interrupted = { ...step(0.4, working, true) }
    assert.deepEqual(step(0, working, false), interrupted)
  }
})

test('airflow follows the nose through rolls and lead changes without catching taps', () => {
  const wind = airflow(bursts)
  const lead = new T.Group(), next = new T.Group()
  wind(lead, 0.1, false, false)
  const lines = lead.children[0]
  assert.equal(lines.visible, false)
  wind(lead, 0.16, true, false)
  assert.equal(lines.count, 4)
  assert.equal(lines.material.opacity, 0.12)
  const matrix = new T.Matrix4()
  lines.getMatrixAt(0, matrix)
  const start = matrix.elements[14]
  assert.ok(start + lines.position.z < -1.64) // Ahead of the propeller.
  wind(lead, 0.16, true, false)
  lines.getMatrixAt(0, matrix)
  assert.ok(matrix.elements[14] > start)
  next.rotation.set(0.7, 1.1, 2.3)
  next.position.set(3, 2, -1)
  wind(next, 0.25, true, true)
  assert.equal(lead.children.length, 0)
  assert.equal(lines.parent, next)
  assert.equal(lines.count, 8)
  assert.equal(lines.material.opacity, 0.30)
  assert.ok(lines.getWorldPosition(new T.Vector3()).distanceTo(next.localToWorld(new T.Vector3(0, 0, -4.5))) < 1e-6)
  let nearWing = false
  for (let i = 0; i < lines.count; i++) {
    lines.getMatrixAt(i, matrix)
    const { x, y } = new T.Vector3().setFromMatrixPosition(matrix)
    assert.ok(Math.hypot(x, y) > 0.85)
    if (Math.abs(x) < 2.35 && Math.abs(y) < 1) nearWing = true
  }
  assert.ok(nearWing)
  // Aim directly through a visible streak, as a tap from the side would.
  lines.getMatrixAt(0, matrix)
  const center = lines.localToWorld(new T.Vector3().setFromMatrixPosition(matrix))
  const side = new T.Vector3(1, 0, 0).applyQuaternion(next.quaternion)
  const ray = new T.Raycaster(center.addScaledVector(side, 2), side.negate())
  assert.deepEqual(ray.intersectObject(lines), [])
})

test('the show leaves longer, brighter ribbons', () => {
  const trails = modes.map((mode) => {
    const formation = new T.Scene()
    const ship = aircraft(formation, 0x1162fa)
    for (let i = 0; i < 60; i++) ship.update(1 / 60, mode, 'working')
    const strip = formation.children.find((part) => part.geometry?.attributes.color).geometry
    return [strip.attributes.position.getZ(78), strip.attributes.color.getW(4)]
  })
  for (const i of [0, 1]) assert.ok(trails[0][i] <= trails[1][i] && trails[1][i] < trails[2][i])
})

test('the trail has one look for each status, and none at idle', () => {
  const [idle, , show] = modes
  assert.equal(ribbon('', false, idle, 0).opacity, 0)
  assert.ok(ribbon('', true, idle, 0).opacity > 0)
  assert.ok(ribbon('working', false, idle, 0).opacity < ribbon('working', false, show, 0).opacity)
  // No color of its own means the plane's.
  for (const status of ['', 'working', 'helper']) assert.equal(ribbon(status, true, show, 0).color, undefined)
  assert.notDeepEqual(ribbon('asking', false, idle, 0).color, ribbon('stopped', false, idle, 0).color)
  const dashes = Array.from({ length: 60 }, (_, i) => ribbon('helper', false, idle, i / 60).opacity)
  assert.ok(Math.min(...dashes) === 0 && Math.max(...dashes) === 1)
})

test('work and show launches fade out, with no replay on handoff, pause or return to work', () => {
  const lead = new T.Group()
  const wind = airflow(bursts)
  const run = (dt, work, show = false) => {
    wind(lead, dt, work, show)
    const lines = lead.children[0]
    return lines.visible ? lines.material.opacity : 0
  }
  assert.ok(run(0.08, true) < 0.12)
  assert.equal(run(0.2, true), 0.12)
  assert.equal(run(0, true), 0.12)
  assert.ok(run(0.4, true) < 0.12)
  assert.equal(run(0.12, true), 0)
  run(0.2, false)
  assert.equal(run(0.2, true), 0)
  // Deliberately starting a show wins even during the work cooldown.
  assert.equal(run(0.3, true, true), 0.3)
  assert.equal(run(0.91, true, true), 0)
  assert.equal(run(10, true, true), 0)
  assert.equal(run(0.2, true), 0)
  assert.equal(run(10, true), 0)
})

test('only selected descents pulse, once each, without queuing a missed cue', () => {
  for (const hz of [30, 60]) {
    const dt = 1 / hz
    const lead = new T.Group()
    const wind = airflow(bursts)
    function fly(move, seconds) {
      let frames = 0
      for (let i = 1; i <= seconds * hz; i++) {
        wind(lead, dt, false, false, { move, age: i * dt })
        if (lead.children[0].visible) frames++
      }
      return frames / hz
    }
    assert.equal(fly('barrel', 3), 0)
    assert.ok(Math.abs(fly('loop', 4) - 0.7) <= dt + 1e-6)
    assert.equal(fly('spiral_dive', 4), 0)
    // A second descent starts right before the cooldown expires.
    assert.equal(fly('outside_loop', 4), 0)
    for (const [move, seconds] of [['spiral_dive', 1.2], ['hammerhead', 0.8], ['outside_loop', 0.7],
      ['double_loop', 0.7], ['twisted_loop', 0.7]]) {
      assert.ok(Math.abs(fly(move, 5) - seconds) <= dt + 1e-6, move)
      assert.equal(fly('', 8), 0)
    }
  }
})
