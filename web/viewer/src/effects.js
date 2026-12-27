import { playback } from './playback.js'
// Only the five short live cues and the two Godot engine loops are included.
export function effects(button, { audio }, output = playback()) {
  let context,
    enabled = false,
    paused = false,
    master,
    ducked = false,
    motor,
    wind
  const buffers = {},
    since = {},
    playing = new Map()
  function stop() {
    for (const source of playing.values()) source.stop()
    playing.clear()
  }
  function start(name, level, pitch, loop = false) {
    if (!buffers[name]) {
      const pcm = atob(audio[name])
      const buffer = context.createBuffer(1, pcm.length / 2, loop ? audio.rate : 22050)
      const samples = buffer.getChannelData(0)
      for (let i = 0; i < samples.length; i++) {
        const value = pcm.charCodeAt(i * 2) + 256 * pcm.charCodeAt(i * 2 + 1)
        samples[i] = (value >= 32768 ? value - 65536 : value) / 32768
      }
      buffers[name] = buffer
    }
    const source = context.createBufferSource(),
      gain = context.createGain()
    source.buffer = buffers[name]
    source.loop = loop
    source.playbackRate.value = pitch
    gain.gain.value = level
    source.connect(gain).connect(master)
    playing.get(name)?.stop()
    playing.set(name, source)
    source.onended = () => {
      if (playing.get(name) === source) playing.delete(name)
    }
    source.start()
    return (volume, rate) => {
      gain.gain.setTargetAtTime(volume, context.currentTime, 0.08)
      source.playbackRate.setTargetAtTime(rate, context.currentTime, 0.1)
    }
  }
  function active() {
    return enabled && !paused && !document.hidden
  }
  function sync() {
    stop()
    if (active()) {
      motor = start('motor', 0, 0.85, true)
      wind = start('wind', 0, 0.8, true)
    }
  }
  document.addEventListener('visibilitychange', sync)
  button.hidden = !output.supported
  button.onclick = async () => {
    try {
      if (!enabled) {
        context = await output.open(button)
        if (!master) {
          master = context.createGain()
          master.gain.value = ducked ? 0.3 : 1
          master.connect(output.destination)
        }
      }
      enabled = !enabled
      sync()
      if (active() && audio.message) start('message', audio.levels.message, 1)
      if (!enabled) output.close(button)
    } catch {
      enabled = false
      stop()
      output.close(button)
      button.title = 'Sound unavailable'
    }
    button.setAttribute('aria-pressed', String(enabled))
  }
  return {
    duck(on) {
      ducked = on
      master?.gain.setTargetAtTime(on ? 0.3 : 1, context.currentTime, 0.1)
    },
    cue(name, pitch = 1) {
      if (!active() || context.currentTime - (since[name] ?? -Infinity) < (audio.gaps[name] ?? 0)) return
      since[name] = context.currentTime
      start(name, audio.levels[name], pitch)
    },
    pause(on) {
      paused = on
      sync()
    },
    fly(busy, t) {
      if (!active()) return
      const speed = busy ? 1 : 0.25,
        rush = Math.sin(Math.PI * t) ** 2
      const boost = Math.min(1, t / 0.14, Math.max(0, (0.88 - t) / 0.64))
      motor(0.14 * (0.13 + 0.27 * speed + 0.13 * boost), 0.65 + 0.52 * (speed + 0.6 * boost))
      wind(0.28 * (0.035 * speed + 0.32 * rush), 0.8 + 0.3 * speed + 0.4 * rush)
    },
  }
}
