import { playback } from './playback.js'
// The Mac sends the same live mono PCM as the phone. Keep only scheduled
// sources. Losing the beginning of a line means waiting for the next one.
export function narration(button, note, duck, output = playback(note)) {
  let ctx,
    gain,
    enabled = false,
    paused = false,
    fresh = true,
    run,
    id = 0,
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
    tell(active() ? 'Connecting to Mac voice…' : '')
  }
  function schedule(chunk) {
    const bytes = atob(chunk)
    const buf = ctx.createBuffer(1, bytes.length / 2, 24000)
    const pcm = buf.getChannelData(0)
    for (let i = 0; i < pcm.length; i++)
      pcm[i] = (((bytes.charCodeAt(i * 2) | (bytes.charCodeAt(i * 2 + 1) << 8)) << 16) >> 16) / 32768
    const source = ctx.createBufferSource()
    source.buffer = buf
    source.connect(gain)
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
  output.bind(button, (context) => {
    enabled = !!context
    if (enabled) {
      ctx = context
      if (!gain) {
        gain = ctx.createGain()
        gain.connect(output.destination)
      }
    }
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
    header() {
      return active() ? id + '.' + next : null
    },
    accept(data, request) {
      if (!active() || (data && !request)) return
      const voice = data?.snapshot?.voice
      if (!voice) {
        stop()
        fresh = true
        id = next = 0
        tell('Waiting for Mac voice')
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
          off: 'Turn on Read aloud on the Mac',
          system: 'Choose Kokoro or Qwen on the Mac',
          muted: 'Unmute phone voice on the Mac',
          ready: 'Connecting to Mac voice…',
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
        next = 0
        skipped = initial
      }
      if (line.first > next) stop()
      gain.gain.value = voice.volume / 100
      for (let i = 0; i < line.chunks.length; i++) {
        if (line.first + i < next) continue
        if (!skipped) schedule(line.chunks[i])
        next = line.first + i + 1
      }
    },
  }
}
