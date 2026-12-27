// One tap opens one output for all channels. iOS can run a Web Audio clock
// with a silent "ambient" session, so request the media route on that tap.
export function playback(note) {
  const users = new Set()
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
  function release() {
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
    return users.size > 0 && !document.hidden && !paused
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
  function recover() {
    if (running()) resume().catch(() => report('Tap to resume audio'))
  }
  document.addEventListener('visibilitychange', () => (running() ? recover() : release()))
  document.addEventListener('pointerup', () => {
    if (ctx?.state === 'suspended' || ctx?.state === 'interrupted' || media?.paused) recover()
  })
  return {
    supported: !!Context,
    report,
    get destination() {
      return destination
    },
    async open(button) {
      users.add(button)
      try {
        await resume()
        if (!running()) release()
        return ctx
      } catch (error) {
        users.delete(button)
        if (!users.size) release()
        report('Audio paused by browser · Tap to retry')
        throw error
      }
    },
    close(button) {
      users.delete(button)
      if (!users.size) release()
    },
    pause(on) {
      if (paused === on) return
      paused = on
      if (running()) recover()
      else release()
    },
  }
}
