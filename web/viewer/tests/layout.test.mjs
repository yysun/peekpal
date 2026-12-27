import test from 'node:test'
import assert from 'node:assert/strict'
import { PerspectiveCamera, Vector3 } from 'three'
import { layout } from '../src/layout.js'

// The measured banner bottom and dock top are the limits of the flight area.
for (const [width, height, top, bottom] of [
  [320, 568, 115, 502],
  [390, 844, 170, 736],
  [568, 320, 50, 264],
  [844, 390, 66, 313],
  [768, 1024, 175, 940],
  [980, 550, 136, 484],
  [1366, 768, 195, 691],
  [2560, 1080, 270, 996],
]) {
  test('default formation clears the controls at ' + width + ' × ' + height, () => {
    const { aspect, fov, angle, target, radius, positions, wingScale } = layout(width, height, top, bottom)
    const camera = new PerspectiveCamera(fov, aspect, 0.1, 450)
    camera.position.set(0, target + radius * Math.sin(angle), radius * Math.cos(angle))
    camera.lookAt(0, target, 0)
    camera.updateMatrixWorld()
    assert.equal(positions.length, 8)
    const centers = []
    for (const [slot, xyz] of positions.entries()) {
      const center = new Vector3(...xyz).project(camera)
      const pixel = new Vector3(((center.x + 1) * width) / 2, ((1 - center.y) * height) / 2, 0)
      for (const previous of centers) assert.ok(previous.distanceTo(pixel) > 30)
      centers.push(pixel)
      const scale = slot ? wingScale : 1
      for (const x of [-2.55, 2.55])
        for (const y of [-1.1, 1.4]) {
          const point = new Vector3(...xyz).add(new Vector3(x * scale, y * scale, 0)).project(camera)
          assert.ok(Math.abs(point.x) < 1)
          const screenY = ((1 - point.y) * height) / 2
          assert.ok(screenY > top && screenY < bottom)
        }
    }
  })
}
