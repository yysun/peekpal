import test from 'node:test'
import assert from 'node:assert/strict'
import { playback } from '../src/playback.js'

function environment(t) {
  const ctx = { resume() {}, suspend() {} }
  globalThis.document = new EventTarget()
  globalThis.window = { AudioContext: class { constructor() { return ctx } } }
  t.after(() => {
    delete globalThis.window
    delete globalThis.document
  })
  return { ctx }
}

test('a user tap requests media playback and three controls share it until the last is off', async (t) => {
  const { ctx } = environment(t)
  const session = { type: 'ambient' }
  const prior = Object.getOwnPropertyDescriptor(globalThis, 'navigator')
  Object.defineProperty(globalThis, 'navigator', { value: { audioSession: session }, configurable: true })
  t.after(() => {
    if (prior) Object.defineProperty(globalThis, 'navigator', prior)
    else delete globalThis.navigator
  })
  let contexts = 0
  window.AudioContext = class {
    constructor() {
      contexts++
      assert.equal(session.type, 'playback')
      return ctx
    }
  }
  ctx.resume = () => {
    ctx.state = 'running'
  }
  ctx.suspend = () => {
    ctx.state = 'suspended'
  }
  const output = playback()
  assert.equal(session.type, 'ambient')
  for (const key of ['music', 'effects', 'voice']) assert.equal(await output.open(key), ctx)
  assert.equal(contexts, 1)
  output.close('music')
  output.close('effects')
  assert.equal(session.type, 'playback')
  assert.equal(ctx.state, 'running')
  document.hidden = true
  document.dispatchEvent(new Event('visibilitychange'))
  assert.equal(ctx.state, 'suspended')
  assert.equal(session.type, 'ambient')
  document.hidden = false
  document.dispatchEvent(new Event('visibilitychange'))
  assert.equal(ctx.state, 'running')
  output.close('voice')
  assert.equal(session.type, 'ambient')
  assert.equal(ctx.state, 'suspended')
})

test('older iPhone WebKit sends the shared mix to one media element on tap', async (t) => {
  const { ctx } = environment(t)
  const prior = Object.getOwnPropertyDescriptor(globalThis, 'navigator')
  Object.defineProperty(globalThis, 'navigator', { value: { userAgent: 'iPhone' }, configurable: true })
  t.after(() => {
    if (prior) Object.defineProperty(globalThis, 'navigator', prior)
    else delete globalThis.navigator
    delete globalThis.Audio
  })
  const sink = { stream: {} }
  ctx.destination = {}
  ctx.createMediaStreamDestination = () => sink
  let element
  globalThis.Audio = class {
    constructor() {
      assert.equal(element, undefined)
      element = this
    }
    play() {
      this.paused = false
    }
    pause() {
      this.paused = true
    }
  }
  const output = playback()
  const start = output.open('effects')
  assert.equal(element.paused, false)
  await start
  await output.open('music')
  assert.equal(output.destination, sink)
  assert.equal(element.srcObject, sink.stream)
  output.close('music')
  assert.equal(element.paused, false)
  output.close('effects')
  assert.equal(element.paused, true)
})
