import test from 'node:test'
import assert from 'node:assert/strict'
import * as T from 'three'
import { aircraft } from '../src/models.js'
import { agents } from '../src/demo.js'

// Exercise the actual Three.js shader chunks. A missing insertion point in
// onBeforeCompile otherwise silently drops an effect during an upgrade.
function phong(mesh) {
  const shader = { ...T.ShaderLib.phong, uniforms: {} }
  mesh.material.onBeforeCompile(shader)
  return shader
}

test('reassigning an aircraft keeps stripes, rim light and the moving shadow together', () => {
  const ship = aircraft(new T.Scene(), agents[0].color)
  const body = ship.plane.children.find((part) => part.geometry?.type === 'LatheGeometry')
  const wing = ship.plane.children.find((part) => part.scale.x > 2)
  assert.match(phong(wing).fragmentShader, /abs\(span\)/)
  assert.notEqual(wing.material.customProgramCacheKey(), body.material.customProgramCacheKey())
  for (const { color } of agents) {
    ship.repaint(color)
    for (const part of [body, wing]) {
      assert.equal(part.material.color.getHex(), color)
      assert.ok(part.castShadow)
      assert.match(phong(part).fragmentShader, /outgoingLight.*rim/)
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
  const travel = world(scene)
  const meshes = scene.children[0].children
  assert.ok(meshes.some((mesh) => mesh.isInstancedMesh && mesh.geometry.type === 'SphereGeometry' && mesh.castShadow))
  assert.ok(meshes.some((mesh) => mesh.geometry.type === 'BufferGeometry' && mesh.receiveShadow))
  const sea = meshes.find((mesh) => mesh.material.isMeshPhongMaterial)
  assert.ok(sea.receiveShadow)
  const shader = phong(sea)
  assert.match(shader.fragmentShader, /outgoingLight.*glints\(/)
  travel(4, false)
  assert.equal(shader.uniforms.clock.value, 4)
})
