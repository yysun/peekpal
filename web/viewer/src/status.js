// Format the current activity without assuming which desktop is publishing.
const short = (n) => n >= 999500 ? (n / 1e6).toFixed(1) + 'M' : n >= 1000 ? (n / 1000).toFixed(1) + 'k' : String(n)
const pad = (n) => String(n).padStart(2, '0')
function span(s) {
  const minutes = Math.floor(s / 60)
  if (minutes >= 60) return Math.floor(minutes / 60) + 'h ' + pad(minutes % 60) + 'm'
  return minutes ? minutes + 'm ' + pad(s % 60) + 's' : s + 's'
}

const endings = { completed: 'finished', interrupted: 'was interrupted', stopped: 'stopped early', limited: 'hit its usage limit' }

export function statusText(event, seconds = 0) {
  const { activity: a, active, asking, statusApp } = event
  if (event.badge !== 'LIVE' && event.badge !== 'DEMO') return ['PeekPal', event.detail]
  const name = statusApp === 'claude' ? 'Claude' : 'Codex'
  if (!a && !event.busy) return ['PeekPal', event.detail]
  if (asking && !active) return [name + ' is waiting for you', 'Question waiting']
  const action = a?.doing ?? (statusApp === 'claude' ? 'thinking' : 'working')
  const ending = endings[action]
  const label = name + (ending ? ' ' + ending : ' is ' + action)
  const parts = []
  if (a) parts.push(span(a.elapsed + (ending ? 0 : seconds)))
  if (ending) parts.push(a.tools + (a.tools === 1 ? ' tool' : ' tools'))
  else if (active > 1) parts.push('+' + (active - 1) + ' more')
  if (asking && action !== 'waiting for you') parts.push('Question waiting')
  if (a?.usage) {
    const { tokens, thinking, costUsd } = a.usage
    parts.push(short(tokens) + ' tokens')
    if (thinking) parts.push(short(thinking) + ' thinking')
    parts.push(costUsd === null ? 'cost unavailable' : costUsd > 0 && costUsd < 0.01 ? '< $0.01' : '≈ $' + costUsd.toFixed(2))
  }
  return [label, parts.join(' · ')]
}

// Measure when the text or viewport changes. Keep the scroll position across
// timer ticks, tool changes and repeated snapshots of the same turn.
export function activityStrip(metrics, label, detail) {
  let event, start, tick, limit = 0, offset = 0, direction = 1, wait = 0
  const reduced = matchMedia('(prefers-reduced-motion: reduce)')
  function reset() {
    metrics.scrollLeft = offset = 0
    direction = 1
    wait = 1.8
  }
  function measure() {
    limit = Math.max(0, metrics.scrollWidth - metrics.clientWidth)
    metrics.classList.toggle('clipped', limit > 0)
    if (!limit) reset()
    else offset = Math.min(offset, limit)
  }
  const observer = new ResizeObserver(measure)
  observer.observe(metrics)
  observer.observe(detail)
  metrics.addEventListener('pointerdown', () => { wait = Infinity })
  const resume = () => { if (wait === Infinity) wait = 3 }
  window.addEventListener('pointerup', resume)
  window.addEventListener('pointercancel', resume)
  function render(seconds) {
    tick = seconds
    const [title, text] = statusText(event, seconds)
    if (label.textContent !== title) label.textContent = title
    if (detail.textContent !== text) detail.textContent = text
  }
  return {
    show(next, now) {
      if (event?.activity?.turn !== next.activity?.turn || event?.statusApp !== next.statusApp) reset()
      event = next
      start = now
      render(0)
    },
    frame(now, dt) {
      if (event?.activity && !endings[event.activity.doing]) {
        const seconds = Math.max(0, Math.floor((now - start) / 1000))
        if (tick !== seconds) render(seconds)
      }
      if (!limit || reduced.matches) return
      if (wait > 0) {
        wait -= dt
        offset = metrics.scrollLeft
        return
      }
      offset = Math.min(limit, Math.max(0, offset + direction * 38 * dt))
      metrics.scrollLeft = offset
      if (offset === 0 || offset === limit) {
        direction *= -1
        wait = 1.8
      }
    },
  }
}
