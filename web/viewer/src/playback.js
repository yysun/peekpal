// One tap opens one output for all channels. iOS can run a Web Audio clock
// with a silent "ambient" session, so request the media route on that tap.
export function playback(note, unlock, scope = 'live') {
  // A selected channel can still be waiting for the browser to allow audio.
  const selected = new Map()
  let attempt = 0, promptTimer
  const Context = window.AudioContext || window.webkitAudioContext
  const device = globalThis.navigator
  const session = device?.audioSession
  const ios =
    /iPad|iPhone|iPod/.test(device?.userAgent) || (device?.platform === 'MacIntel' && device.maxTouchPoints > 1)
  let ctx,
    previous,
    timer,
    media,
    destination,
    paused = false
  function report(text) {
    if (!note) return
    note.textContent = text
    clearTimeout(timer)
    if (text) timer = setTimeout(() => (note.textContent = ''), 3600)
  }
  function requestMedia() {
    if (!session) return false
    try {
      previous ??= session.type
      session.type = 'playback'
      return session.type === 'playback'
    } catch {
      return false
    }
  }
  function prompt(show) {
    clearTimeout(promptTimer)
    if (unlock) unlock.hidden = !show
  }
  function release() {
    attempt++
    prompt(false)
    media?.pause()
    ctx?.suspend()?.catch(() => {})
    if (previous !== undefined) {
      try {
        session.type = previous
      } catch {}
      previous = undefined
    }
  }
  // A channel at zero keeps its switch, but requires no audio session or voice feed.
  function audible() {
    return [...selected.values()].some(channel => channel.level > 0)
  }
  function running() {
    return audible() && !document.hidden && !paused
  }
  async function resume() {
    const routed = requestMedia()
    if (!ctx) {
      ctx = new Context()
      destination = ctx.destination
      // Older WebKit has no AudioSession. Play the real mix through a media
      // element instead. Never send it to both outputs.
      if (ios && !routed && ctx.createMediaStreamDestination) {
        media = new Audio()
        media.playsInline = true
        destination = ctx.createMediaStreamDestination()
        media.srcObject = destination.stream
      }
    }
    // Both actions must start synchronously inside the tap.
    await Promise.all([ctx.resume(), media?.play()])
    if (running() && ctx.state && ctx.state !== 'running') throw Error('Playback suspended')
  }
  function close(button) {
    selected.delete(button)
    button.setAttribute('aria-pressed', 'false')
    if (!audible()) release()
  }
  async function recover() {
    if (!running()) return
    const current = ++attempt
    // Some browsers leave resume() pending indefinitely until a gesture.
    clearTimeout(promptTimer)
    promptTimer = setTimeout(() => prompt(true), 450)
    try {
      await resume()
    } catch {
      if (current === attempt) prompt(true)
      return
    }
    if (current !== attempt || !running()) return
    prompt(false)
    for (const [button, channel] of selected) {
      if (!channel.start || !channel.level) continue
      const start = channel.start
      channel.start = null
      try {
        start()
      } catch {
        close(button)
        report('Audio unavailable · Tap to retry')
      }
    }
  }
  if (unlock) unlock.onclick = recover
  document.addEventListener('visibilitychange', () => (running() ? recover() : release()))
  document.addEventListener('pointerup', (event) => {
    if (event.target?.closest?.('.audio, #resumeAudio')) return
    if (ctx?.state === 'suspended' || ctx?.state === 'interrupted' || media?.paused) recover()
  })
  return {
    report,
    close,
    get destination() {
      return destination
    },
    bind(button, change) {
      button.hidden = !Context
      if (!Context) return
      const key = 'peekpal.audio.' + scope + '.' + button.id
      const slider = scope === 'live' && document.getElementById?.(button.id + 'Volume')
      const channel = { level: 100, start: null }
      let gain
      function select(manual) {
        button.setAttribute('aria-pressed', 'true')
        selected.set(button, channel)
        channel.start = () => {
          if (slider && !gain) {
            gain = ctx.createGain()
            gain.gain.value = channel.level / 100
            gain.connect(destination)
          }
          change(ctx, manual, gain ?? destination)
        }
      }
      if (slider) {
        const levelKey = key + '.volume'
        function show() {
          slider.value = String(channel.level)
          slider.nextElementSibling.textContent = channel.level + '%'
          slider.setAttribute('aria-valuetext', channel.level + '%')
          slider.style.setProperty('--level', channel.level + '%')
        }
        try {
          const saved = window.localStorage.getItem(levelKey)
          if (/^(?:100|[1-9]?\d)$/.test(saved)) channel.level = Number(saved)
        } catch {} // A private browser may deny storage.
        show()
        slider.oninput = () => {
          const before = channel.level
          channel.level = Number(slider.value)
          show()
          try { window.localStorage.setItem(levelKey, slider.value) } catch {}
          if (gain) {
            const value = channel.level / 100
            if (selected.has(button) && before && running() && !channel.start)
              gain.gain.setTargetAtTime(value, ctx.currentTime, 0.015)
            else gain.gain.value = value
          }
          if (before === channel.level) return
          // Moving a live slider opts in. Restoring its saved value never does.
          if (!selected.has(button)) {
            if (channel.level > 0) return setEnabled(true)
            return
          }
          if (!channel.level) {
            if (!channel.start) change(null)
            select(false)
            if (!audible()) release()
          } else if (!before) return recover()
        }
      }
      try {
        if (window.localStorage.getItem(key) === '1') select(false)
      } catch {} // Storage may be blocked or unavailable for a local file.
      function setEnabled(on) {
        try {
          if (on) window.localStorage.setItem(key, '1')
          else window.localStorage.removeItem(key)
        } catch {} // The controls still work for this visit.
        if (on) select(true)
        else {
          const started = !channel.start
          close(button)
          if (started) change(null)
        }
        if (on || [...selected.values()].some(item => item.start && item.level)) return recover()
      }
      button.onclick = () => setEnabled(!selected.has(button))
    },
    restore: recover,
    pause(on) {
      if (paused === on) return
      paused = on
      if (running()) recover()
      else release()
    },
  }
}
