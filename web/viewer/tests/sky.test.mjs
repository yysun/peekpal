import test from 'node:test'
import assert from 'node:assert/strict'
import * as T from 'three'
import { solid, clear } from '../src/lettering.js'
import { speaker } from '../src/sky.js'
import { effects } from '../src/effects.js'
import { maneuver } from '../src/motion.js'

test('a closed letter has real front and side geometry and an open counter', (t) => {
  const ctx = {
    canvas: { width: 2048, height: 112 },
    clearRect() {},
    fillText() {},
    measureText() {
      return { width: 48 }
    },
    getImageData(x, y, w, h) {
      const data = new Uint8ClampedArray(w * h * 4)
      for (let i = 0; i < w * h; i++) {
        const r = Math.hypot((i % w) - 32, Math.floor(i / w) - 36)
        if (r < 19 && r > 9) data[i * 4 + 3] = 255
      }
      return { data }
    },
  }
  globalThis.document = { createElement: () => ({ getContext: () => ctx }) }
  t.after(() => delete globalThis.document)
  const letter = solid('O')
  const group = new T.Group()
  group.add(letter)
  letter.geometry.computeBoundingBox()
  assert.ok(letter.geometry.boundingBox.getSize(new T.Vector3()).z > 0.1)
  const hit = (x) => new T.Raycaster(new T.Vector3(x, 0, 2), new T.Vector3(0, 0, -1)).intersectObject(letter).length
  assert.equal(hit(0), 0)
  assert.ok(hit(0.24) > 0)
  let freed = false
  letter.geometry.addEventListener('dispose', () => (freed = true))
  clear(group)
  assert.ok(freed)
})

test('four cockpit dashes give way to a label and move to the next speaker', () => {
  const scene = new T.Scene(),
    camera = new T.PerspectiveCamera()
  camera.position.z = 14
  const show = speaker(scene, camera)
  const first = { plane: new T.Group(), sign: { visible: false } }
  const next = { plane: new T.Group(), sign: { visible: false } }
  next.plane.position.x = 4
  show(0.3, 1, first)
  const fan = scene.children[0]
  assert.equal(fan.children.length, 4)
  assert.ok(fan.visible)
  first.sign.visible = true
  show(0.3, 1.5, first)
  assert.equal(fan.visible, false)
  show(0.3, 2, next)
  assert.equal(fan.position.x, 4)
  show(0.3, 3, null)
  assert.equal(fan.visible, false)
})

test('repeated edits count up while questions persist independently', () => {
  const m = maneuver({ tracks: { waggle: Array(120).fill(0) }, rate: 60 }, null)
  m.asking(true)
  for (let i = 0; i < 2; i++) m.cue([1, 'codex', 'tool.finished', 'edit', 'waggle'])
  const seen = m.step(0.4)
  assert.equal(seen.label, 'edit ×2')
  assert.equal(seen.mark, '???')
  assert.equal(m.step(2).label, '')
  assert.equal(m.step(0.2).mark, '?')
})

test('audio is off until enabled, respects cooldown, pauses and stops on hide', async (t) => {
  const button = {
    setAttribute(k, v) {
      this[k] = v
    },
  }
  const playing = new Set()
  class Context {
    currentTime = 1
    resume() {}
    suspend() {}
    createBuffer(_, length) {
      return { getChannelData: () => new Float32Array(length) }
    }
    createGain() {
      return { gain: { setTargetAtTime() {} }, connect() {} }
    }
    createBufferSource() {
      return {
        playbackRate: { setTargetAtTime() {} },
        connect(node) {
          return node
        },
        start() {
          playing.add(this)
        },
        stop() {
          playing.delete(this)
        },
      }
    }
  }
  globalThis.window = { AudioContext: Context }
  globalThis.document = new EventTarget()
  globalThis.AudioContext = Context
  t.after(() => {
    delete globalThis.window
    delete globalThis.document
    delete globalThis.AudioContext
  })
  const sound = effects(button, {
    audio: { levels: { rush: 0.33 }, gaps: { rush: 1.2 }, motor: 'AAAAAA==', wind: 'AAAAAA==', rush: 'AAAAAA==' },
  })
  sound.cue('rush')
  assert.equal(playing.size, 0)
  await button.onclick()
  assert.equal(playing.size, 2)
  sound.cue('rush')
  sound.cue('rush')
  assert.equal(playing.size, 3)
  sound.pause(true)
  assert.equal(playing.size, 0)
  sound.pause(false)
  assert.equal(playing.size, 2)
  document.hidden = true
  document.dispatchEvent(new Event('visibilitychange'))
  assert.equal(playing.size, 0)
  await button.onclick()
  assert.equal(button['aria-pressed'], 'false')
})

import { layout } from '../src/layout.js'
import { wallFit, placeWall, orientWall, PASS } from '../src/path.js'
test('letters approach down the route, stay ahead when orbiting, then pass the lead', () => {
  for (const [w, h, top] of [
    [390, 844, 102],
    [1280, 800, 66],
    [844, 390, 49],
  ]) {
    const home = layout(w, h, top, h - 70)
    const fit = wallFit(home, 63, 14)
    const root = new T.Group()
    const camera = new T.PerspectiveCamera(home.fov, home.aspect, 0.1, 450)
    camera.position.set(0, home.target + home.radius * Math.sin(home.angle), home.radius * Math.cos(home.angle))
    camera.lookAt(0, home.target, 0)
    camera.updateMatrixWorld()
    placeWall(root.position, home, fit, 0, 0)
    assert.equal(root.position.z, -150)
    const start = root.position.clone().project(camera)
    placeWall(root.position, home, fit, 20, 0)
    assert.ok(Math.abs(root.position.z + 40) < 0.1)
    const ahead = root.position.clone()
    const settled = ahead.clone().project(camera)
    assert.ok(settled.y > start.y + 0.1)
    assert.ok(settled.y < 1)
    camera.position.set(home.radius, home.target, 0)
    camera.lookAt(0, home.target, 0)
    camera.updateMatrixWorld()
    orientWall(root, camera, 0, 0.02, false)
    assert.deepEqual(root.position, ahead)
    assert.ok(Math.abs(root.position.clone().project(camera).x) > 1)
    assert.ok(root.position.z + PASS > 12)
  }
})
