// Exercise the targets baked into all three browser builds, including a show
// started while the live feed is quiet.
import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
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
    for (const key of ['propeller', 'engine', 'show']) assert.ok(show[key] > base[key])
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

test('the show leaves longer, wider ribbons', () => {
  const trails = modes.map((mode) => {
    const formation = new T.Scene()
    const ship = aircraft(formation, 0x1162fa)
    for (let i = 0; i < 60; i++) ship.update(1 / 60, mode, 'working', mode.show > 0)
    const strip = formation.children.find((part) => part.geometry?.attributes.color).geometry
    const { position } = strip.attributes
    const vertex = (i) => new T.Vector3().fromBufferAttribute(position, i)
    return [position.getZ(strip.drawRange.count / 3), vertex(0).distanceTo(vertex(1))]
  })
  for (const i of [0, 1]) assert.ok(trails[0][i] <= trails[1][i] && trails[1][i] < trails[2][i])
})

test('the trail has one look for each status, and none at idle', () => {
  assert.equal(ribbon('', false).opacity, 0)
  assert.equal(ribbon('', true).opacity, 1)
  assert.equal(ribbon('working', false).opacity, 1)
  assert.equal(ribbon('working', true).opacity, 1)
  // No color of its own means the plane's.
  for (const status of ['', 'working', 'helper']) assert.equal(ribbon(status, true).color, undefined)
  assert.notDeepEqual(ribbon('asking', false).color, ribbon('stopped', false).color)
})

test('each plane uses all 12 native stunt colors once per shuffle, without a repeat at the join', (t) => {
  const source = readFileSync(new URL('../../../app/plane/plane.gd', import.meta.url), 'utf8')
  const palette = source.match(/const STUNT_COLORS := \[([^\]]+)\]/)[1]
  const native = [...palette.matchAll(/Color\("([0-9a-f]{6})"\)/gi)].map((m) => parseInt(m[1], 16))
  assert.equal(native.length, 12)
  assert.equal(new Set(native).size, 12)

  const planes = [0x1162fa, 0xff6600].map((paint) => {
    const scene = new T.Scene()
    const ship = aircraft(scene, paint)
    const strip = scene.children.find((part) => part.geometry?.attributes.color)
    return { ship, strip }
  })
  // Force the first draw after each refill toward the previous shuffle's last color.
  let pick = 0
  t.mock.method(Math, 'random', () => pick)
  for (let cycle = 0; cycle < 3; cycle++) {
    pick = cycle % 2 ? 0.999 : 0
    const used = planes.map(() => new Set())
    for (let i = 0; i < 12; i++) {
      planes.forEach((plane, index) => {
        plane.ship.update(1 / 60, modes[1], 'working', true, 0)
        const color = new T.Color().fromBufferAttribute(plane.strip.geometry.attributes.color, 0).getHex()
        assert.notEqual(color, plane.last)
        plane.last = color
        used[index].add(color)
        plane.ship.update(1 / 60, modes[1], 'working', true, 1)
        if (i % 2) plane.ship.update(1 / 60, modes[1], 'working')
      })
    }
    for (const colors of used) assert.deepEqual(colors, new Set(native))
  }
})

test('each stunt changes both wings together without masking status colors', () => {
  const scene = new T.Scene()
  const paint = 0x1162fa
  const ship = aircraft(scene, paint)
  const strips = scene.children.filter((part) => part.geometry?.attributes.color)
  function wings(age, status = 'working', performing = true) {
    ship.update(1 / 60, modes[1], status, performing, age)
    const colors = strips.map((part) => new T.Color().fromBufferAttribute(part.geometry.attributes.color, 0).getHex())
    assert.equal(colors.length, 2)
    assert.equal(colors[0], colors[1])
    return colors[0]
  }
  const first = wings(0)
  assert.notEqual(first, paint)
  assert.equal(wings(0.5), first)
  assert.equal(wings(0.6, 'helper'), paint)
  assert.equal(wings(0.7, 'asking'), ribbon('asking', false).color.getHex())
  assert.equal(wings(0.8, 'stopped'), ribbon('stopped', false).color.getHex())
  assert.equal(wings(1), first)
  const next = wings(0.01)
  assert.notEqual(next, first)
  assert.notEqual(next, paint)
  assert.equal(wings(null), paint) // Between airshow moves or during a waggle.
  assert.equal(wings(null, 'working', false), paint)
  assert.notEqual(wings(0.02, ''), next)
})

test('trails stay bright through cruise and turns, then clear at idle', () => {
  for (const fps of [30, 60]) {
    const scene = new T.Scene()
    const ship = aircraft(scene, 0x1162fa)
    const strips = scene.children.filter((part) => part.geometry?.attributes.color)
    const step = flightMode(modes)
    const dt = 1 / fps
    const opacity = () => strips[0].geometry.attributes.color.getW(0)
    for (let i = 0; i < fps; i++) ship.update(dt, step(dt, true, false), 'working')
    assert.equal(opacity(), 1)
    ship.plane.rotation.z = 0.12 + 2 * Math.PI
    for (let i = 0; i < fps; i++) ship.update(dt, step(dt, true, false), 'working')
    assert.equal(opacity(), 1)
    for (const angle of [-0.6, 0.6]) {
      ship.plane.rotation.z = angle
      ship.update(dt, modes[1], 'working')
      assert.equal(opacity(), 1)
    }
    ship.plane.rotation.z = 0
    ship.update(dt, modes[1], 'working')
    assert.equal(opacity(), 1)
    ship.update(0, modes[1], 'working')
    assert.ok(strips.every((strip) => strip.geometry.drawRange.count > 0))
    ship.update(dt, step(dt, false, false))
    assert.ok(strips.every((strip) => !strip.visible && strip.geometry.drawRange.count === 0))
    ship.update(dt, modes[1], 'working')
    assert.ok(strips.every((strip) => strip.geometry.drawRange.count === 0))
  }
})

test('both show trails spread and fade at idle without bridging to new work', () => {
  for (const fps of [30, 60]) {
    const scene = new T.Scene()
    const ship = aircraft(scene, 0x1162fa)
    const strips = scene.children.filter((part) => part.geometry?.attributes.color)
    const width = ({ position }, i = 0) => new T.Vector3().fromBufferAttribute(position, i)
      .distanceTo(new T.Vector3().fromBufferAttribute(position, i + 1))
    for (const restart of [true, false]) {
      for (let i = 0; i < fps; i++) ship.update(1 / fps, modes[2], '', true)
      const initial = width(strips[0].geometry.attributes)
      for (let i = 0; i < fps; i++) ship.update(1 / fps, modes[0])
      for (const { geometry: { attributes } } of strips) {
        assert.ok(width(attributes, 16) > 2 * initial)
        assert.ok(Math.abs(attributes.color.getW(0) - 0.25) < 0.01)
        assert.ok(attributes.position.getZ(0) < 0.1)
      }
      if (restart) ship.update(1 / fps, modes[1], 'working')
      else ship.update(1.01, modes[0])
      assert.ok(strips.every((strip) => strip.geometry.drawRange.count === 0))
    }
  }
})

test('a solo roll keeps both arcs to the finish, then settles back to cruise', () => {
  for (const fps of [30, 60]) {
    const scene = new T.Scene()
    const ship = aircraft(scene, 0x1162fa)
    const strips = scene.children.filter((part) => part.geometry?.attributes.color)
    for (let i = 0; i < 2.5 * fps; i++) {
      ship.plane.rotation.z = 2 * Math.PI * T.MathUtils.smoothstep(i / fps, 0, 2.5)
      ship.update(1 / fps, modes[1], 'working', true)
    }
    for (const { geometry } of strips) {
      const end = geometry.drawRange.count / 3
      assert.ok(geometry.attributes.position.getZ(end) > 16)
      assert.ok(geometry.attributes.color.getW(end) > 0.1)
    }
    const reach = () => strips[0].geometry.attributes.position.getZ(strips[0].geometry.drawRange.count / 3)
    ship.update(1 / fps, modes[1], 'working')
    assert.ok(reach() > 16)
    for (let i = 0; i < fps; i++) ship.update(1 / fps, modes[1], 'working')
    assert.ok(reach() < 7.2)
  }
})

test('both wings taper, fade and show distinct helper gaps at a glance', () => {
  for (const fps of [30, 60]) {
    const scene = new T.Scene()
    const ship = aircraft(scene, 0x1162fa)
    const strips = scene.children.filter((part) => part.geometry?.attributes.color)
    assert.equal(strips.length, 2)
    for (const status of ['working', 'helper', 'asking', 'stopped']) {
      for (let i = 0; i < fps * 2; i++) ship.update(1 / fps, modes[1], status)
      for (const { geometry, material } of strips) {
        const { position, color } = geometry.attributes
        const last = geometry.drawRange.count / 3
        const vertex = (i) => new T.Vector3().fromBufferAttribute(position, i)
        const width = (i) => vertex(i).distanceTo(vertex(i + 1))
        assert.ok(width(0) > 2 * width(last))
        assert.ok(position.getZ(last) > 6.5 && position.getZ(last) < 7.2)
        assert.equal(color.getW(0), 1)
        assert.ok(color.getW(last) < 0.01)
        if (status === 'working') {
          for (let i = 0; i <= last && position.getZ(i) <= 3.3; i += 2) assert.equal(color.getW(i), 1)
        }
        const edge = material.alphaMap.image.data
        assert.ok(edge[1] === 0 && edge[129] === 255 && edge.at(-3) === 0)
        let gaps = 0
        for (let i = 2; i <= last; i += 2)
          if (color.getW(i - 2) < 0.05 && color.getW(i) >= 0.05) gaps++
        assert.ok(status === 'helper' ? gaps >= 2 : gaps === 0)
      }
    }
    ship.plane.visible = false
    ship.update(0)
    for (const strip of strips) assert.equal(strip.geometry.drawRange.count, 0)
  }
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
