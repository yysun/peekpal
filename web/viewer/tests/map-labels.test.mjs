import test from 'node:test'
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { elevation, placeCities } from '../src/map-labels.js'

const bounds = { x: 10, y: 80, right: 390, bottom: 720 }
const city = (x, y, rank, alpha = 1) => ({ x, y, width: 55, rank, alpha })

test('keep the nearer city in a crowded cell and respect the caption limit', () => {
  const near = city(90, 120, 1)
  const sameCell = city(94, 124, 20)
  const rest = Array.from({ length: 8 }, (_, i) => city(100, 180 + 50 * i, 2 + i))
  const dots = placeCities([sameCell, ...rest, near], bounds, 1)
  assert.equal(dots[0], near)
  assert.equal(dots.length, 9)
  assert.equal(dots.filter((p) => p.side).length, 7)
})

test('allow dots without text at the horizon and dock, and keep country names clear', () => {
  const far = city(100, 200, 5, 0.2)
  const low = city(100, 714, 3)
  const edge = city(380, 300, 1)
  const blocked = city(80, 340, 4)
  const covered = city(127, 341, 2)
  const dots = placeCities([far, low, edge, blocked, covered], bounds, 1, [{ x: 120, right: 200, y: 335, bottom: 350 }])
  assert.deepEqual(dots, [edge, low, blocked, far])
  assert.equal(edge.side, -1)
  assert.deepEqual(
    dots.filter((p) => p.side),
    [edge],
  )
})

test('place markers on both triangles of the terrain and wrap the 90° W seam', () => {
  const surface = {
    ground: { parameters: { widthSegments: 4, heightSegments: 2 } },
    heights: [0, 0, 0, 0, 0, 0, 2, 0, -2, 0, 0, 8, 0, -2, 0],
  }
  assert.equal(elevation(surface, -22.5, -67.5), 0.5)
  assert.equal(elevation(surface, -67.5, -22.5), 4.5)
  assert.equal(elevation(surface, -45, -180), 0)
  assert.equal(elevation(surface, 0, -90), elevation(surface, 0, 270))
})

for (const file of ['dist/offline/PeekPal.html', 'dist/pages/index.html', 'relay/public/plane.html']) {
  test(file + ' includes the native country anchors and city names', () => {
    const html = readFileSync(new URL('../../' + file, import.meta.url), 'utf8')
    for (const name of ['United Kingdom', 'Morocco', 'New Zealand', 'Valencia', 'Tripoli', 'Andorra'])
      assert.ok(html.includes(name), name)
  })
}
