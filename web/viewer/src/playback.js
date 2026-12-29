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
  function running() {
    return selected.size > 0 && !document.hidden && !paused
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
    const channel = selected.get(button)
    selected.delete(button)
    channel?.show()
    if (!selected.size) release()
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
      if (!channel.start) continue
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
      const levelKey = key + '.volume'
      const channel = { start: null, show }
      // Only selected channels have a visible level. Keep the last positive
      // value for icon unmute, even when the slider itself turns audio off.
      let level = 100, gain
      function show() {
        const on = selected.has(button)
        button.setAttribute('aria-pressed', String(on))
        if (!slider) return
        const value = on ? level : 0
        slider.value = String(value)
        slider.nextElementSibling.textContent = value + '%'
        slider.setAttribute('aria-valuetext', value + '%')
        slider.style.setProperty('--level', value + '%')
      }
      function select(manual) {
        selected.set(button, channel)
        show()
        channel.start = () => {
          if (slider && !gain) {
            gain = ctx.createGain()
            gain.connect(destination)
          }
          if (gain) gain.gain.value = level / 100
          change(ctx, manual, gain ?? destination)
        }
      }
      let restore = false
      try {
        const saved = slider ? window.localStorage.getItem(levelKey) : null
        if (/^(?:100|[1-9]\d?)$/.test(saved)) level = Number(saved)
        // Older viewers could store a selected channel at zero. Keep it silent.
        restore = saved !== '0' && window.localStorage.getItem(key) === '1'
      } catch {} // Storage may be blocked or unavailable for a local file.
      if (restore) select(false)
      else show()
      if (slider) {
        slider.oninput = () => {
          const value = Number(slider.value)
          const on = selected.has(button)
          if (!value) return on ? setEnabled(false) : undefined
          level = value
          if (!on) return setEnabled(true)
          show()
          try { window.localStorage.setItem(levelKey, slider.value) } catch {}
          if (gain && running() && !channel.start)
            gain.gain.setTargetAtTime(level / 100, ctx.currentTime, 0.015)
          else if (gain) gain.gain.value = level / 100
        }
      }
      function setEnabled(on) {
        try {
          if (on && slider) window.localStorage.setItem(levelKey, String(level))
          if (on) window.localStorage.setItem(key, '1')
          else window.localStorage.removeItem(key)
        } catch {} // The controls still work for this visit.
        if (on) select(true)
        else {
          const started = !channel.start
          close(button)
          if (started) change(null)
        }
        if (on || [...selected.values()].some(item => item.start)) return recover()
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
