import test from 'node:test'
import assert from 'node:assert/strict'
import * as T from 'three'
import { aircraft } from '../src/models.js'
import { agents } from '../src/demo.js'

// Exercise the actual Three.js shader chunks. A missing insertion point in
// onBeforeCompile otherwise silently drops an effect during an upgrade.
function compile(mesh) {
  const shader = { ...T.ShaderLib[mesh.material.isMeshLambertMaterial ? 'lambert' : 'phong'], uniforms: {} }
  mesh.material.onBeforeCompile(shader)
  return shader
}

test('reassigning an aircraft keeps stripes, rim light and the moving shadow together', () => {
  const ship = aircraft(new T.Scene(), agents[0].color)
  const body = ship.plane.children.find((part) => part.geometry?.type === 'LatheGeometry')
  const wing = ship.plane.children.find((part) => part.scale.x > 2)
  assert.match(compile(wing).fragmentShader, /abs\(span\)/)
  const glass = ship.plane.children.find((part) => part.material?.color?.getHex() === 0x19335c)
  assert.ok(glass.material.shininess > body.material.shininess)
  for (const part of [body, wing, glass]) {
    assert.match(compile(part).fragmentShader, /directLight.direction = mat3\(viewMatrix\)/)
  }
  assert.notEqual(wing.material.customProgramCacheKey(), body.material.customProgramCacheKey())
  for (const { color } of agents) {
    ship.repaint(color)
    for (const part of [body, wing]) {
      assert.equal(part.material.color.getHex(), color)
      assert.ok(part.castShadow)
      assert.match(compile(part).fragmentShader, /outgoingLight.*rim/)
    }
  }
  ship.plane.traverse((part) => {
    if (part.material?.transparent) assert.equal(part.castShadow, false)
  })
})

test('clouds cast onto land and water and glints follow the flight clock', async (t) => {
  globalThis.MAP_DATA = { LAND: [], LAKES: [], PEAKS: [], GROUND: [], NAMES: [], cities: [] }
  const ctx = { fillRect() {}, drawImage() {}, getImageData: () => ({ data: new Uint8Array(1440 * 720 * 4) }) }
  globalThis.document = { createElement: () => ({ getContext: () => ctx }) }
  t.after(() => {
    delete globalThis.MAP_DATA
    delete globalThis.document
  })
  const { world } = await import('../src/world.js')
  const scene = new T.Scene()
  const mask = new T.Texture()
  const travel = world(scene, mask)
  const meshes = scene.children[0].children
  const banks = meshes.find((mesh) => mesh.isInstancedMesh && mesh.geometry.type === 'SphereGeometry')
  assert.ok(banks.castShadow)
  const cloud = compile(banks)
  assert.equal(cloud.uniforms.headlineMask.value, mask)
  assert.match(cloud.fragmentShader, /diffuseColor.a \*=.*ink/)
  assert.match(cloud.vertexShader, /bankHeight = profile.x/)
  assert.equal(banks.geometry.attributes.profile.count, banks.count)
  // The last puff of each bank is at base height, within a small lateral offset.
  const levels = { low: 0, cruise: 0, high: 0 }
  const matrix = new T.Matrix4()
  for (let i = 5; i < banks.count; i += 6) {
    banks.getMatrixAt(i, matrix)
    const h = new T.Vector3().setFromMatrixPosition(matrix).length() - 154
    if (h >= 4.59 && h < 6.52) levels.low++
    else if (h >= 13 * 13 / 19 - .01 && h < 13 * 21 / 19 + .02) levels.cruise++
    else if (h >= 31.99 && h < 41.02) levels.high++
  }
  assert.deepEqual(levels, { low: 55, cruise: 18, high: 13 })
  assert.ok(meshes.some((mesh) => mesh.geometry.type === 'BufferGeometry' && mesh.receiveShadow))
  const sea = meshes.find((mesh) => mesh.material.isMeshPhongMaterial)
  assert.ok(sea.receiveShadow)
  const shader = compile(sea)
  assert.doesNotMatch(shader.fragmentShader, /directLight.direction = mat3|headlineMask/)
  assert.match(shader.fragmentShader, /outgoingLight.*glints\(/)
  travel(4, false)
  assert.equal(shader.uniforms.clock.value, 4)
})
