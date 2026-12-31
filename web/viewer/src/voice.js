import { playback } from './playback.js'
// The Mac sends the same live mono PCM as the phone. Keep only scheduled
// sources. Losing the beginning of a line means waiting for the next one.
export function narration(button, note, duck, output = playback(note)) {
  let ctx,
    destination,
    enabled = false,
    paused = false,
    fresh = true,
    run,
    id = 0,
    title,
    finished = false,
    size = 0,
    next = 0,
    end = 0,
    skipped = false,
    status = ''
  const sources = new Set()
  let changed
  const active = () => enabled && !paused && !document.hidden
  function tell(text) {
    if (status === text) return
    status = text
    button.title = text || 'Spoken headlines'
    output.report(text)
  }
  function speaking(on) {
    button.classList.toggle('speaking', on)
    duck(on)
  }
  function stop() {
    for (const source of sources) {
      source.onended = null
      source.stop()
    }
    sources.clear()
    speaking(false)
    end = 0
    skipped = true
  }
  function reset() {
    stop()
    fresh = true
    id = next = 0
    tell(active() ? 'Connecting to live voice…' : '')
  }
  function schedule(bytes) {
    const buf = ctx.createBuffer(1, bytes.length / 2, 24000)
    const pcm = buf.getChannelData(0)
    for (let i = 0; i < pcm.length; i++)
      pcm[i] = (((bytes[i * 2] | (bytes[i * 2 + 1] << 8)) << 16) >> 16) / 32768
    const source = ctx.createBufferSource()
    source.buffer = buf
    source.connect(destination)
    source.onended = () => {
      sources.delete(source)
      if (!sources.size) speaking(false)
    }
    sources.add(source)
    if (sources.size === 1) speaking(true)
    end = Math.max(end, ctx.currentTime + (end ? 0.025 : 0.45))
    source.start(end)
    end += buf.duration
  }
  document.addEventListener('visibilitychange', reset)
  output.bind(button, (context, _manual, target) => {
    destination = target
    enabled = !!context
    ctx = context
    reset()
    changed?.()
  })
  return {
    onChange(fn) {
      changed = fn
    },
    pause(on) {
      if (paused === on) return
      paused = on
      reset()
      if (enabled) changed?.()
    },
    cursor() {
      return active() ? id + '.' + next : null
    },
    accept(data) {
      if (!active()) return
      const voice = data?.snapshot === null ? { state: 'listening' } : data?.snapshot?.voice
      if (!voice) {
        stop()
        fresh = true
        id = next = 0
        tell('Waiting for live voice')
        return
      }
      if (run !== data.run) {
        run = data.run
        stop()
        fresh = true
        id = next = 0
      }
      const line = voice.line
      tell(
        {
          off: 'Voice unavailable on the computer',
          system: 'Choose Qwen or Kokoro on the computer',
          muted: 'Voice muted by the publisher',
          ready: 'Connecting to live voice…',
          listening: 'Listening for the next headline',
        }[voice.state],
      )
      const initial = fresh
      fresh = false
      if (!line) {
        if (!skipped) stop()
        return
      }
      if (line.id < id) return
      if (id !== line.id) {
        stop()
        id = line.id
        title = data.snapshot.story?.text
        finished = false
        size = 0
        next = 0
        skipped = initial
      }
      if (line.first > next || data.snapshot.story?.text !== title) stop()
      if (finished) return
      for (let i = 0; i < line.chunks.length; i++) {
        if (line.first + i < next) continue
        // Count only new PCM, including after a planned socket renewal.
        size += line.chunks[i].byteLength
        if (size > 8 * 1024 * 1024) return stop()
        if (!skipped) schedule(line.chunks[i])
        next = line.first + i + 1
      }
      finished = line.end
    },
  }
}
