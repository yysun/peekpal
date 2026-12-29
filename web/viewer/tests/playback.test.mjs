// Exercise browser activation, channel preferences and shared media routing.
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

function control(id) {
  return { id, setAttribute(key, value) { this[key] = value } }
}

function storage() {
  const data = new Map()
  window.localStorage = {
    getItem: key => data.get(key) ?? null,
    setItem: (key, value) => data.set(key, value),
    removeItem: key => data.delete(key),
  }
  return data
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
  const buttons = ['music', 'sound', 'voice'].map(control)
  for (const button of buttons) {
    output.bind(button, (context) => { if (context) assert.equal(context, ctx) })
    await button.onclick()
  }
  assert.equal(contexts, 1)
  await buttons[0].onclick()
  await buttons[1].onclick()
  assert.equal(session.type, 'playback')
  assert.equal(ctx.state, 'running')
  document.hidden = true
  document.dispatchEvent(new Event('visibilitychange'))
  assert.equal(ctx.state, 'suspended')
  assert.equal(session.type, 'ambient')
  document.hidden = false
  document.dispatchEvent(new Event('visibilitychange'))
  assert.equal(ctx.state, 'running')
  await buttons[2].onclick()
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
  const sound = control('sound'), music = control('music')
  const targets = []
  document.getElementById = slider
  ctx.createGain = () => ({ gain: {}, connect(target) { targets.push(target) } })
  output.bind(sound, () => {})
  output.bind(music, () => {})
  const start = sound.onclick()
  assert.equal(element.paused, false)
  await start
  await music.onclick()
  assert.equal(output.destination, sink)
  assert.deepEqual(targets, [sink, sink])
  assert.equal(element.srcObject, sink.stream)
  await music.onclick()
  assert.equal(element.paused, false)
  await sound.onclick()
  assert.equal(element.paused, true)
})

test('only explicit selections persist across reload, with separate demo and live settings', async (t) => {
  environment(t)
  const saved = storage()
  function visit(scope) {
    const output = playback(null, null, scope)
    const started = []
    const buttons = ['sound', 'music', 'voice'].map(control)
    for (const b of buttons) output.bind(b, (ctx, manual) => { if (ctx) started.push([b.id, manual]) })
    return { output, buttons, started }
  }
  const first = visit()
  await first.output.restore()
  assert.deepEqual(first.started, [])
  for (const b of first.buttons) await b.onclick()
  await first.buttons[1].onclick()
  first.output.pause(true)
  assert.deepEqual([...saved], [['peekpal.audio.live.sound', '1'], ['peekpal.audio.live.voice', '1']])
  const next = visit()
  await next.output.restore()
  assert.deepEqual(next.started, [['sound', false], ['voice', false]])
  const demo = visit('demo')
  await demo.output.restore()
  assert.deepEqual(demo.started, [])
  await next.buttons[0].onclick()
  await next.buttons[2].onclick()
  assert.equal(saved.size, 0)
})

for (const blocked of ['rejected', 'pending']) {
  test('one tap starts all selected channels after ' + blocked + ' autoplay without reviving a muted channel', async (t) => {
    const { ctx } = environment(t)
    const saved = storage()
    const unlock = { hidden: true }
    const output = playback(null, unlock)
    const started = []
    const buttons = ['sound', 'music', 'voice'].map(control)
    for (const b of buttons) {
      saved.set('peekpal.audio.live.' + b.id, '1')
      output.bind(b, context => { if (context) started.push(b.id) })
    }
    let resolve
    ctx.state = 'suspended'
    ctx.resume = () => blocked === 'pending' ? new Promise(done => { resolve = done }) : Promise.reject(Error())
    const restore = output.restore()
    if (blocked === 'pending') await new Promise(done => setTimeout(done, 510))
    else await restore
    assert.equal(unlock.hidden, false)
    assert.deepEqual(started, [])
    ctx.resume = () => Promise.reject(Error())
    await buttons[1].onclick()
    ctx.resume = () => { ctx.state = 'running' }
    await unlock.onclick()
    resolve?.()
    await restore
    assert.equal(unlock.hidden, true)
    assert.deepEqual(started, ['sound', 'voice'])
    assert.equal(saved.size, 2)
  })
}

test('blocked storage keeps the controls working for this tab', async (t) => {
  environment(t)
  Object.defineProperty(window, 'localStorage', { get() { throw Error('denied') } })
  const b = control('sound'), output = playback()
  const states = []
  output.bind(b, ctx => states.push(!!ctx))
  await output.restore()
  await b.onclick()
  await b.onclick()
  assert.deepEqual(states, [true, false])
})

function slider(id) {
  return { ...control(id), style: { setProperty() {} }, nextElementSibling: {} }
}

test('a saved zero waits through restore, blocked autoplay and pauses until explicitly raised', async (t) => {
  const { ctx } = environment(t)
  const data = storage()
  data.set('peekpal.audio.live.voice', '1')
  data.set('peekpal.audio.live.voice.volume', '0')
  const voice = control('voice'), level = slider('voiceVolume'), unlock = { hidden: true }
  document.getElementById = () => level
  const output = playback(null, unlock)
  let attempts = 0, started = 0
  ctx.resume = () => { if (++attempts === 1) throw Error('blocked') }
  ctx.createGain = () => ({ gain: {}, connect() {} })
  output.bind(voice, (context, manual, target) => {
    if (context) started = target.gain.value
  })
  await output.restore()
  assert.equal(voice['aria-pressed'], 'false')
  assert.equal(level.value, '0')
  assert.equal(attempts, 0)
  level.value = '40'
  await level.oninput()
  assert.equal(unlock.hidden, false)
  level.value = '0'
  await level.oninput()
  assert.equal(unlock.hidden, true)
  assert.equal(voice['aria-pressed'], 'false')
  assert.equal(data.has('peekpal.audio.live.voice'), false)
  await unlock.onclick()
  assert.equal(attempts, 1)
  output.pause(true)
  level.value = '20'
  await level.oninput()
  assert.equal(attempts, 1)
  output.pause(false)
  await new Promise(resolve => setImmediate(resolve))
  assert.equal(started, 0.2)
  assert.equal(data.get('peekpal.audio.live.voice.volume'), '20')
  await voice.onclick()
  assert.equal(data.get('peekpal.audio.live.voice.volume'), '20')
  await voice.onclick()
  assert.equal(started, 0.2)
})

test('muted levels stay off on restore until the listener moves that slider above zero', async (t) => {
  const { ctx } = environment(t)
  ctx.createGain = () => ({ gain: {}, connect() {} })
  const data = storage()
  for (const id of ['music', 'sound', 'voice']) {
    const key = 'peekpal.audio.live.' + id
    data.set(key + '.volume', '75')
    const button = control(id), level = slider(id + 'Volume')
    document.getElementById = () => level
    const output = playback()
    const starts = []
    output.bind(button, (context, manual, target) => {
      if (context) starts.push([manual, target.gain.value])
    })
    await output.restore()
    assert.equal(level.value, '0')
    await level.oninput()
    level.value = '0'
    await level.oninput()
    assert.deepEqual(starts, [])
    assert.equal(data.has(key), false)
    level.value = '1'
    await level.oninput()
    assert.equal(button['aria-pressed'], 'true')
    assert.equal(data.get(key), '1')
    assert.deepEqual(starts, [[true, 0.01]])
    await button.onclick()
    assert.equal(data.has(key), false)
    assert.equal(data.get(key + '.volume'), '1')
    level.value = '100'
    await level.oninput()
    assert.deepEqual(starts, [[true, 0.01], [true, 1]])
    assert.equal(button['aria-pressed'], 'true')
    assert.equal(level['aria-valuetext'], '100%')
    level.value = '0'
    await level.oninput()
    assert.equal(button['aria-pressed'], 'false')
    assert.equal(level.nextElementSibling.textContent, '0%')
    assert.equal(level['aria-valuetext'], '0%')
    assert.equal(data.has(key), false)
    await button.onclick()
    assert.equal(level.value, '100')
    await button.onclick()
    assert.equal(level.value, '0')
  }
})

test('invalid or blocked storage keeps defaults silent and allows slider activation', async (t) => {
  const { ctx } = environment(t)
  ctx.createGain = () => ({ gain: {}, connect() {} })
  const data = storage()
  for (const bad of ['101', '-1', '20x', '', null]) {
    if (bad === null) delete window.localStorage
    else data.set('peekpal.audio.live.music.volume', bad)
    const button = control('music'), level = slider('musicVolume')
    document.getElementById = () => level
    const output = playback()
    let starts = 0
    output.bind(button, context => { if (context) starts++ })
    assert.equal(level.value, '0')
    await output.restore()
    assert.equal(starts, 0)
    level.value = '37'
    await level.oninput()
    assert.equal(level['aria-valuetext'], '37%')
    assert.equal(level.nextElementSibling.textContent, '37%')
    await output.restore()
    assert.equal(starts, 1)
    assert.equal(button['aria-pressed'], 'true')
    await button.onclick()
    assert.equal(data.has('peekpal.audio.live.music'), false)
  }
})

test('the old On at zero and Off at full volume both reload silently and unmute by icon', async t => {
  const { ctx } = environment(t)
  ctx.createGain = () => ({ gain: {}, connect() {} })
  const data = storage()
  data.set('peekpal.audio.live.music', '1')
  data.set('peekpal.audio.live.music.volume', '0')
  data.set('peekpal.audio.live.voice.volume', '100')
  data.set('peekpal.audio.live.sound.volume', '34')
  for (const [id, amount] of [['music', 100], ['voice', 100], ['sound', 34]]) {
    const key = 'peekpal.audio.live.' + id
    const output = playback(), button = control(id), level = slider(id + 'Volume')
    document.getElementById = () => level
    const starts = []
    output.bind(button, (context, manual, gain) => {
      if (context) starts.push(gain.gain.value)
    })
    await output.restore()
    assert.deepEqual(starts, [])
    assert.equal(button['aria-pressed'], 'false')
    assert.equal(level.value, '0')
    await button.onclick()
    assert.deepEqual(starts, [amount / 100])
    assert.equal(button['aria-pressed'], 'true')
    assert.equal(level.value, String(amount))
    assert.equal(data.get(key + '.volume'), String(amount))
    await button.onclick()
    assert.equal(level.value, '0')
    assert.equal(button['aria-pressed'], 'false')
  }
})

test('a failed start returns both the icon and slider to off', async t => {
  const { ctx } = environment(t)
  ctx.createGain = () => ({ gain: {}, connect() {} })
  const output = playback(), button = control('music'), level = slider('musicVolume')
  document.getElementById = () => level
  output.bind(button, () => { throw Error('unavailable') })
  level.value = '60'
  await level.oninput()
  assert.equal(button['aria-pressed'], 'false')
  assert.equal(level.value, '0')
  assert.equal(level['aria-valuetext'], '0%')
})
