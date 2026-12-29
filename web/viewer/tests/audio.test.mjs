// Observe playback through the Web Audio nodes without speakers or network access.
import test from 'node:test'
import assert from 'node:assert/strict'
import { createHash } from 'node:crypto'
import { readFileSync } from 'node:fs'
import { sendUpdate } from '../../relay/src/worker.mjs'
import { narration } from '../src/voice.js'
import { effects } from '../src/effects.js'
import { update, watch } from '../src/live.js'
import { fetchTrack, idleMusic, soundtrack } from '../src/music.js'
import { playback } from '../src/playback.js'

function environment(t) {
  const sources = []
  const button = {
    classList: { toggle() {} },
    setAttribute(k, v) {
      this[k] = v
    },
  }
  const ctx = {
    destination: {},
    currentTime: 0,
    resume() {},
    suspend() {},
    decodeAudioData() {
      return { duration: 30 }
    },
    createBuffer(_, size, rate) {
      const pcm = new Float32Array(size)
      return { duration: size / rate, getChannelData: () => pcm }
    },
    createGain() {
      return {
        gain: { value: 0, setTargetAtTime(value) { this.value = value } },
        connect(output) { this.output = output },
      }
    },
    createBufferSource() {
      return {
        playbackRate: { setTargetAtTime() {} },
        connect(node) {
          this.node = node
          return node
        },
        start(time) {
          this.time = time
          sources.push(this)
        },
        stop() {
          this.stopped = true
        },
      }
    },
  }
  globalThis.document = new EventTarget()
  globalThis.window = {
    AudioContext: (globalThis.AudioContext = class {
      constructor() {
        return ctx
      }
    }),
  }
  t.after(() => {
    delete globalThis.window
    delete globalThis.document
    delete globalThis.AudioContext
  })
  return { ctx, sources, button }
}

test('voice starts at a new line, schedules overlapping frames once and drops gaps, replacements and replays', async (t) => {
  const { button, sources, ctx } = environment(t)
  const voice = narration(button, {}, () => {})
  const pcm = Buffer.alloc(24000, 255)
  const send = (id, first = 0, chunks = [pcm]) =>
    voice.accept(
      {
        run: 'A',
        snapshot: { voice: { state: 'listening', line: id ? { id, first, chunks } : undefined } },
      },
    )
  assert.equal(voice.cursor(), null)
  await button.onclick()
  send(1)
  assert.equal(sources.length, 0)
  send(2, 0, [pcm, pcm])
  send(2, 1, [pcm, pcm])
  assert.equal(voice.cursor(), '2.3')
  assert.equal(sources.length, 3)
  assert.equal(sources[0].node, ctx.destination)
  assert.equal(sources[0].buffer.getChannelData(0)[0], -1 / 32768)
  assert.equal(sources[2].time, sources[0].time + 1)
  send(3, 0)
  assert.ok(sources[2].stopped)
  send(3, 2)
  assert.ok(sources[3].stopped)
  send(4)
  voice.pause(true)
  assert.ok(sources[4].stopped)
  assert.equal(voice.cursor(), null)
  voice.pause(false)
  send(4)
  assert.equal(sources.length, 5)
  send(5)
  voice.accept(null)
  assert.ok(sources[5].stopped)
  send(5)
  assert.equal(sources.length, 6)
  await button.onclick()
  assert.equal(voice.cursor(), null)
})

const hash = bytes => createHash('sha256').update(bytes).digest('hex')

test('the live viewer identifies each track by the MP3 bytes served by the relay', () => {
  const root = new URL('../../relay/public/', import.meta.url)
  const html = readFileSync(new URL('plane.html', root), 'utf8')
  for (let i = 0; i < 21; i++) {
    assert.ok(html.includes(hash(readFileSync(new URL('music/' + i + '.mp3', root)))), 'track ' + i)
  }
})

function musicStorage(t) {
  const saved = new Map(), requests = []
  const tracks = ['first', 'second']
  const cache = {
    match: async path => saved.get(path)?.clone(),
    put: async (path, response) => saved.set(path, response),
  }
  window.caches = { open: async () => cache }
  const fetch = t.mock.method(globalThis, 'fetch', async (path, options) => {
    assert.equal(options.cache, 'no-store')
    assert.equal(options.redirect, 'error')
    requests.push(path)
    return new Response(tracks[Number(path.split('/').pop())])
  })
  const load = async i => Buffer.from(await fetchTrack({ hash: hash(tracks[i]) }, i)).toString()
  return { cache, saved, requests, tracks, load, fetch }
}

test('music survives a reload and only a changed recording is replaced', async t => {
  environment(t)
  const { saved, requests, tracks, load } = musicStorage(t)
  assert.equal(await load(0), 'first')
  assert.equal(await load(1), 'second')
  requests.length = 0
  assert.equal(await load(0), 'first')
  assert.equal(await load(1), 'second')
  assert.deepEqual(requests, [])
  tracks[1] = 'replacement'
  assert.equal(await load(0), 'first')
  assert.equal(await load(1), 'replacement')
  assert.equal(await load(1), 'replacement')
  assert.deepEqual(requests, ['/music/1'])
  assert.equal(saved.size, 2)
  saved.set('/music/0', new Response('damaged'))
  assert.equal(await load(0), 'first')
  assert.deepEqual(requests, ['/music/1', '/music/0'])
})

test('failed or mismatched responses do not overwrite music and unavailable storage does not block playback', async t => {
  environment(t)
  const { cache, saved, tracks, load, fetch } = musicStorage(t)
  await load(0)
  tracks[0] = 'new'
  fetch.mock.mockImplementationOnce(async () => new Response(null, { status: 401 }))
  await assert.rejects(load(0))
  fetch.mock.mockImplementationOnce(async () => new Response('login page'))
  await assert.rejects(load(0))
  assert.equal(await saved.get('/music/0').clone().text(), 'first')
  cache.put = async () => { throw Error('quota exceeded') }
  assert.equal(await load(0), 'new')
  Object.defineProperty(window, 'caches', { get() { throw Error('blocked') } })
  assert.equal(await load(1), 'second')
})

test('updating music preserves the live Voice choice and the current speech cursor', async t => {
  const { button } = environment(t)
  const { tracks, load } = musicStorage(t)
  const saved = new Map()
  window.localStorage = {
    getItem: key => saved.get(key), setItem: (key, value) => saved.set(key, value), removeItem: key => saved.delete(key),
  }
  button.id = 'voice'
  const voice = narration(button, null, () => {})
  await button.onclick()
  await load(0)
  const output = playback()
  const next = narration({ ...button }, null, () => {}, output)
  await output.restore()
  assert.equal(next.cursor(), '0.0')
  next.accept({ run: 'a', snapshot: { voice: { state: 'listening', line: { id: 7, first: 0, chunks: [Uint8Array.of(1, 2)] } } } })
  tracks[0] = 'updated'
  await load(0)
  assert.equal(next.cursor(), '7.1')
  assert.equal(saved.get('peekpal.audio.live.voice'), '1')
  assert.equal(voice.cursor(), '0.0')
})

test('live music follows active turns independently of questions, speech, shows and tab visibility', async t => {
  const { button, sources, ctx } = environment(t)
  const score = ['Idle', 'Working', 'Airshow'].map(title => ({ title, gain: 1 }))
  const music = soundtrack(button, score, async () => new ArrayBuffer(0))
  const fresh = idleMusic(), waiting = update({ run: 'a'.repeat(32), snapshot: null })
  fresh.update(waiting, 0)
  assert.equal(fresh.factor(125000), 0.5)
  assert.ok(Math.abs(fresh.factor(305000) - 0.05) < 1e-6)
  fresh.update({ badge: 'LIVE', active: 1 }, 306000)
  fresh.update(waiting, 307000)
  assert.equal(fresh.factor(620000), 1)
  const idle = idleMusic()
  let count
  function send(now, codex, claude, questions = 0, ready = true) {
    const stats = (active, questions = 0) => ({ active, questions, tools: 0 })
    const event = update(codex === null ? null : { run: 'a'.repeat(32), snapshot: {
      ready, lead: 'codex', codex: stats(codex, questions), claude: stats(claude),
    } })
    idle.update(event, now)
    count = event.busy ? event.crew.length : 0
  }
  async function check(now, expected, show = false, master = 0.64) {
    const follow = () => music.follow(count, show, idle.factor(now))
    follow()
    await new Promise(resolve => setImmediate(resolve))
    ctx.currentTime += 2 // Settle the track crossfade independently of idle time.
    follow()
    const live = sources.filter(source => !source.stopped)
    assert.equal(live.length, 1)
    assert.ok(Math.abs(live[0].node.gain.value - expected) < 1e-6, 'music at ' + now)
    assert.equal(live[0].node.output.gain.value, master)
  }

  send(0, 1, 1)
  await button.onclick()
  await check(0, 1)
  send(1000, 0, 1)
  send(2000, 0, 0, 0, false) // A paused reader cannot finish a task.
  await check(350000, 1)
  send(400000, 0, 0)
  send(500000, 0, 0, 1) // A question can keep a plane in the air.
  await check(520000, 1)
  await check(522500, 0.75)
  await check(525000, 0.5)
  send(540000, null)
  send(600000, 0, 0)
  await check(700000, 0.5)
  await check(702500, 0.275)
  await check(705000, 0.05)
  music.duck(true)
  await check(706000, 0.05, false, 0.16)
  music.duck(false)
  await check(707000, 1, true)
  await check(708000, 0.05)
  music.pause(true)
  assert.ok(sources.every(source => source.stopped))
  music.pause(false)
  await check(709000, 0.05)
  document.hidden = true
  document.dispatchEvent(new Event('visibilitychange'))
  assert.ok(sources.every(source => source.stopped))
  document.hidden = false
  document.dispatchEvent(new Event('visibilitychange'))
  await check(710000, 0.05)
  send(720000, 1, 0)
  send(721000, null)
  send(722000, 1, 0)
  await check(722500, 0.525)
  await check(725000, 1)
  send(730000, 0, 0)
  send(852500, 0, 1)
  await check(852500, 0.75)
  send(852501, 0, 0)
  await check(855000, 0.875)
  await check(857500, 1)
  await button.onclick()
  assert.ok(sources.every(source => source.stopped))
})

test('synth fades compensate for shared parts and stay continuous on interruption', async (t) => {
  const { button, sources, ctx } = environment(t)
  // Swap Retro Synth into slot zero, then leave it there.
  t.mock.method(Math, 'random', () => 0.99).mock.mockImplementationOnce(() => 0, 4)
  const score = Array.from({ length: 21 }, (_, i) => ({ title: String(i), gain: 0.75 }))
  const music = soundtrack(button, score, async () => new ArrayBuffer(0))
  const tick = () => new Promise((resolve) => setImmediate(resolve))
  const check = (index, power) => assert.ok(Math.abs(sources[index].node.gain.value - 0.75 * Math.sqrt(power)) < 1e-6)
  music.follow(1, false)
  await button.onclick()
  await tick()
  assert.equal(button.title, '7')
  ctx.currentTime = 1
  music.follow(2, false)
  await tick()
  ctx.currentTime += 1.875 / 2
  music.follow(2, false)
  check(0, 0.5 / 1.84)
  check(1, 0.5 / 1.84)
  music.follow(0, false)
  await tick()
  music.follow(0, false)
  check(0, 0.5 / 1.84)
  check(1, 0.5 / 1.84)
  ctx.currentTime += 1.875
  music.follow(0, false)
  check(2, 1)
  assert.ok(sources[0].stopped && sources[1].stopped)
})

for (const [genre, first] of [['Bossa Nova', 12], ['Impressionist', 15], ['Lo-Fi Hip-Hop', 18]]) {
  test(`${genre} fetches on tap and crosses between idle, work and airshow`, async (t) => {
    const { button, sources, ctx } = environment(t)
    t.mock.method(Math, 'random', () => 0.99).mock.mockImplementationOnce(() => 0, 6 - first / 3)
    const gets = []
    const original = globalThis.fetch
    globalThis.fetch = async (path) => {
      gets.push(path)
      return { ok: true, arrayBuffer: async () => new ArrayBuffer(0) }
    }
    t.after(() => (globalThis.fetch = original))
    const music = soundtrack(
      button,
      Array.from({ length: 21 }, (_, i) => ({ title: String(i), gain: 0.75 })),
      fetchTrack,
    )
    const tick = () => new Promise((resolve) => setImmediate(resolve))
    music.follow(0, false)
    assert.equal(gets.length, 0)
    await button.onclick()
    await tick()
    const idle = Number(button.title)
    assert.equal(idle, first)
    ctx.currentTime = 2
    music.follow(1, false)
    await tick()
    assert.equal(Number(button.title), idle + 1)
    ctx.currentTime = 4
    music.follow(1, true)
    await tick()
    assert.equal(Number(button.title), idle + 2)
    ctx.currentTime = 6
    music.follow(2, false)
    assert.deepEqual(gets, [first, first + 1, first + 2].map(i => '/music/' + i))
    assert.equal(sources[2].node.gain.value, 0.75)
    assert.ok(sources[0].stopped)
    document.hidden = true
    document.dispatchEvent(new Event('visibilitychange'))
    assert.ok(sources.every((s) => s.stopped))
  })
}

test('live levels combine with idle and speech gains without restarting any channel', async (t) => {
  const { ctx, button, sources } = environment(t)
  const output = playback(), levels = {}
  document.getElementById = id => levels[id] = { ...button, style: { setProperty() {} }, nextElementSibling: {} }
  function set(id, value) {
    const slider = levels[id + 'Volume']
    slider.value = String(value)
    return slider.oninput()
  }
  const m = { ...button, id: 'music' }, s = { ...button, id: 'sound' }, v = { ...button, id: 'voice' }
  const music = soundtrack(m, Array(3).fill({ title: 'Sample', gain: 1 }), async () => new ArrayBuffer(0), output)
  const sound = effects(s, { audio: { motor: 'AAA=', wind: 'AAA=', rate: 22050 } }, output)
  const voice = narration(v, null, on => { music.duck(on); sound.duck(on) }, output)
  const line = id => voice.accept({ run: 'A', snapshot: { voice: { state: 'listening',
    line: { id, first: 0, chunks: [Uint8Array.of(0, 0)] } } } })
  await set('music', 45)
  assert.equal(m['aria-pressed'], 'true')
  assert.equal(voice.cursor(), null)
  await new Promise(resolve => setImmediate(resolve))
  ctx.currentTime = 1
  music.follow(0, false, 0.05)
  await set('sound', 90)
  assert.equal(voice.cursor(), null)
  await set('voice', 80)
  line(1)
  line(2)
  const [track, motor, wind, speech] = sources
  const mix = [track.node.output.output, motor.node.output.output, speech.node]
  assert.equal(wind.node.output.output, mix[1])
  for (const gain of mix) assert.equal(gain.output, ctx.destination)
  assert.equal(track.node.gain.value, 0.05)
  assert.equal(track.node.output.gain.value, 0.16)
  assert.equal(motor.node.output.gain.value, 0.3)
  assert.deepEqual(mix.map(g => g.gain.value), [0.45, 0.9, 0.8])
  await set('voice', 85)
  await set('sound', 30)
  await set('music', 60)
  assert.deepEqual(mix.map(g => g.gain.value), [0.6, 0.3, 0.85])
  assert.equal(voice.cursor(), '2.1')
  assert.equal(sources.length, 4)
  assert.ok(sources.every(source => !source.stopped))
  await set('voice', 0)
  assert.equal(voice.cursor(), null)
  assert.ok(speech.stopped)
  assert.equal(track.node.output.gain.value, 0.64)
  assert.equal(motor.node.output.gain.value, 1)
  await set('voice', 70)
  line(3)
  assert.equal(sources.length, 4)
  line(4)
  assert.equal(sources[4].node.gain.value, 0.7)
  await set('music', 0)
  assert.ok(track.stopped)
  assert.ok(!motor.stopped && !sources[4].stopped)
})

test('binary speech survives planned renewal and zero drops late frames until fresh speech', async (t) => {
  const { button, sources } = environment(t)
  const level = { ...button, style: { setProperty() {} }, nextElementSibling: {} }
  document.getElementById = () => level
  const sockets = [], before = globalThis.WebSocket
  globalThis.location = { href: 'https://example.test/' }
  document.documentElement = { hasAttribute: () => true }
  globalThis.WebSocket = class {
    constructor(url) { this.url = url.href; sockets.push(this) }
    close() { this.closed = true }
  }
  t.after(() => { globalThis.WebSocket = before; delete globalThis.location })
  const publish = (seq, id, chunks = ['AQI='], end = true, socket = sockets.at(-1)) => {
    const totals = { active: 0, failed: 0, questions: 0, tools: 0 }
    const event = { run: 'a'.repeat(32), seq, snapshot: {
      ready: true, lead: 'codex', kind: 'command', commits: 0, codex: totals, claude: totals,
      flight: { crew: [], recent: [], cursor: 0 }, story: { text: 'New', points: [] },
      voice: { state: 'listening' },
    } }
    socket.delivery ??= { notify: true, binary: true }
    sendUpdate({ send: data => socket.onmessage({ data }) }, socket.delivery, {
      event, line: id ? { id, first: 0, chunks, end } : undefined,
    })
  }
  const get = t.mock.method(globalThis, 'fetch', () => assert.fail('unexpected speech request'))
  const voice = narration(button, null, () => {})
  await button.onclick()
  watch(() => {}, voice)
  try {
    const full = Buffer.alloc(24000, 1).toString('base64')
    publish(1)
    publish(2, 1, [full], false)
    assert.equal(sources.length, 1)
    sockets[0].onclose({ code: 1000, reason: 'Renew' })
    publish(3, 1, [full, 'AQI='])
    assert.equal(sources.length, 2)
    assert.equal(sources[1].buffer.getChannelData(0)[0], 513 / 32768)
    level.value = '0'
    await level.oninput()
    assert.ok(sources.every(source => source.stopped))
    assert.doesNotMatch(sockets.at(-1).url, /voice=/)
    publish(4, 2, ['AQI='], true, sockets[1])
    level.value = '40'
    await level.oninput()
    assert.match(sockets.at(-1).url, /voice=2/)
    publish(4, 2)
    assert.equal(sources.length, 2)
    publish(5, 3)
    assert.equal(sources.length, 3)
    assert.equal(get.mock.callCount(), 0)
  } finally {
    document.hidden = true
    document.dispatchEvent(new Event('visibilitychange'))
  }
})

test('a completed or oversized line cannot queue more PCM, and a fresh line still plays', async t => {
  const { button, sources } = environment(t)
  const voice = narration(button, null, () => {})
  const pcm = Buffer.alloc(24000)
  const send = (id, first, chunks, end) => voice.accept({
    run: 'A', snapshot: { voice: { state: 'listening', line: { id, first, chunks, end } } },
  })
  await button.onclick()
  voice.accept({ run: 'A', snapshot: { voice: { state: 'ready' } } })
  send(1, 0, [pcm], true)
  send(1, 1, [pcm], true)
  assert.equal(sources.length, 1)
  for (let i = 0; i < 349; i++) {
    send(2, i, [pcm], false)
    send(2, i, [pcm], false)
  }
  assert.equal(sources.length, 350)
  assert.ok(!sources.at(-1).stopped)
  send(2, 349, [pcm], false)
  assert.ok(sources.every(s => s.stopped))
  send(2, 350, [pcm], true)
  assert.equal(sources.length, 350)
  send(3, 0, [pcm], true)
  assert.equal(sources.length, 351)
  assert.ok(!sources.at(-1).stopped)
  await button.onclick()
})
