// Keep live idle gain separate from narration ducking and the crossfade between recordings.
import { playback } from './playback.js'

async function fingerprint(bytes) {
  const hash = await crypto.subtle.digest('SHA-256', bytes)
  return Array.from(new Uint8Array(hash), b => b.toString(16).padStart(2, '0')).join('')
}

// Keep one MP3 per slot. Compare the bytes with this build's score so a new
// viewer can reuse unchanged tracks without contacting the relay.
export async function fetchTrack({ hash }, index) {
  const path = '/music/' + index
  let cache
  if (hash && globalThis.crypto?.subtle) {
    try {
      cache = await window.caches?.open('peekpal-live-music')
      const saved = await cache?.match(path)
      if (saved) {
        const bytes = await saved.arrayBuffer()
        if ((await fingerprint(bytes)) === hash) return bytes
      }
    } catch {} // Storage may be blocked. Keep playback available.
  }
  const r = await fetch(path, { cache: 'no-store', redirect: 'error' })
  if (!r.ok) throw Error()
  const bytes = await r.arrayBuffer()
  if (cache) {
    if ((await fingerprint(bytes)) !== hash) throw Error('Unexpected music content')
    try {
      await cache.put(path, new Response(bytes, { headers: { 'Content-Type': 'audio/mpeg' } }))
    } catch {} // Quota failures must not interrupt playback.
  }
  return bytes
}

// As in plane/music_fade.gd, use elapsed milliseconds even when the tab
// draws fewer frames or the audio clock is suspended.
export function idleMusic() {
  let idleSince = null, risingSince = 0, risingFrom = 1, known = false
  function ramp(from, to, ms) {
    return from + (to - from) * Math.min(1, Math.max(0, ms / 5000))
  }
  function factor(now) {
    if (idleSince !== null) {
      const elapsed = now - idleSince
      if (elapsed >= 300000) return ramp(0.5, 0.05, elapsed - 300000)
      if (elapsed >= 120000) return ramp(1, 0.5, elapsed - 120000)
    }
    return ramp(risingFrom, 1, now - risingSince)
  }
  return {
    factor,
    update(event, now) {
      // A question can keep a plane visible after its task has finished.
      if (!known && event.badge === 'WAITING') idleSince ??= now
      if (event.badge !== 'LIVE') return
      known = true
      if (!event.active) idleSince ??= now
      else if (idleSince !== null) {
        risingFrom = factor(now)
        risingSince = now
        idleSince = null
      }
    },
  }
}

// Match Plane's rotating sets. Fetch recordings only on demand.
// All loops share one clock so a change of activity keeps the same playback position.
export function soundtrack(button, score, read, output = playback()) {
  const order = Array.from({ length: score.length / 3 }, (_, i) => i)
  for (let i = order.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1))
    ;[order[i], order[j]] = [order[j], order[i]]
  }
  let ctx,
    master,
    enabled = false,
    paused = false,
    ducked = false,
    mood = 0,
    manual = false,
    current = -1,
    pending = -1,
    remaining = [],
    last = 0
  const playing = new Map(),
    buffers = new Map()
  const active = () => enabled && !paused && !document.hidden
  const fade = (a, b) => ((a === 3 || b === 3) && a !== 0 && b !== 0 ? 0.46875 : 1.875)
  const index = () => order[0] * 3 + (manual ? 2 : mood)
  function level() {
    if (master) master.gain.setTargetAtTime(active() ? (ducked ? 0.16 : 0.64) : 0, ctx.currentTime, 0.08)
  }
  function load(i) {
    if (!buffers.has(i))
      buffers.set(
        i,
        read(score[i], i)
          .then((bytes) => ctx.decodeAudioData(bytes))
          .catch((e) => {
            buffers.delete(i)
            throw e
          }),
      )
    return buffers.get(i)
  }
  function clear() {
    for (const { source } of playing.values()) source.stop()
    playing.clear()
    current = pending = -1
  }
  async function change(i) {
    pending = i
    try {
      const buffer = await load(i)
      if (!active() || i !== index() || pending !== i) return
      const now = ctx.currentTime
      if (!playing.has(i)) {
        const source = ctx.createBufferSource(),
          gain = ctx.createGain()
        source.loop = true
        source.buffer = buffer
        gain.gain.value = 0
        source.connect(gain).connect(master)
        source.start(now, now % buffer.duration)
        playing.set(i, { source, gain, power: 0 })
      }
      const duration = current < 0 ? 0.24 : fade(current, i)
      for (const [key, p] of playing) {
        p.from = p.power
        p.start = now
        p.fade = duration
        p.to = key === i ? 1 : 0
      }
      current = i
      remaining[i] ??= buffer.duration
      last = now
      button.title = score[i].title
      output.report('♪ ' + button.title)
    } catch {
      if (i === pending) {
        enabled = false
        sync()
        output.close(button)
        button.title = 'Music unavailable · Tap to retry'
        output.report(button.title)
      }
    } finally {
      if (pending === i) pending = -1
    }
  }
  function sync() {
    level()
    if (!active()) {
      clear()
      button.title = 'Music'
      return
    }
    change(index())
  }
  document.addEventListener('visibilitychange', sync)
  output.bind(button, (context, _manual, destination) => {
    enabled = !!context
    if (enabled) {
      ctx = context
      if (!master) {
        master = ctx.createGain()
        master.connect(destination)
      }
    }
    sync()
  })
  return {
    pause(on) {
      if (paused !== on) {
        paused = on
        sync()
      }
    },
    duck(on) {
      ducked = on
      level()
    },
    follow(count, show, idleScale = 1) {
      mood = Math.min(count, 2)
      manual = show
      if (!active()) return
      const now = ctx.currentTime
      if (order.length > 1 && !manual && current === index()) {
        remaining[current] -= now - last
        const incoming = order[1] * 3 + mood
        if (remaining[current] < 5 && !buffers.has(incoming)) load(incoming).catch(() => {})
        if (remaining[current] <= fade(current, incoming)) {
          order.push(order.shift())
          remaining = []
          for (const i of buffers.keys()) if (i !== incoming) buffers.delete(i)
        }
      }
      last = now
      if (index() !== current && index() !== pending) change(index())
      if (index() === current) pending = -1
      for (const [key, p] of playing) {
        const x = Math.min(1, (now - p.start) / p.fade)
        const weight = 0.5 - 0.5 * Math.cos(Math.PI * x)
        p.power = (1 - weight) * p.from + weight * p.to
        if (x === 1 && !p.to) {
          p.source.stop()
          playing.delete(key)
        }
      }
      // Match music.gd. The shared synth parts reinforce each other during fades.
      const moon = playing.get(6)?.power ?? 0
      const orbit = playing.get(7)?.power ?? 0
      const nova = playing.get(8)?.power ?? 0
      const power = 1 + 2 * (0.55 * Math.sqrt(moon * orbit) + 0.44 * Math.sqrt(moon * nova) + 0.84 * Math.sqrt(orbit * nova))
      const scale = manual ? 1 : idleScale
      for (const [key, p] of playing) p.gain.gain.value = scale * score[key].gain * Math.sqrt(p.power / power)
    },
  }
}
