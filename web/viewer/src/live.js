// One ordered activity stream for push and HTTP recovery.
import { packet } from '../../relay/src/schema.mjs'

const activities = {
  read: 'Reading files',
  edit: 'Editing files',
  search: 'Searching code',
  command: 'Running commands',
  web: 'Searching the web',
  agent: 'Coordinating agents',
  tool: 'Using tools',
}

// The last 32 cues repeat across snapshots. Only consume the suffix after
// the previous cursor. Opening a tab starts from the current roster.
export function update(now, previous) {
  if (now?.snapshot === null)
    return { title: 'Waiting for updates', detail: 'Waiting for updates', badge: 'WAITING', pilot: 0 }
  if (!now?.snapshot)
    return { title: 'Waiting for Mac', detail: 'Start sharing on your Mac', badge: 'OFFLINE', pilot: 0 }
  const s = now.snapshot
  const before = previous?.run === now.run ? previous.snapshot : null
  const data = s.flight
  const fresh = !before?.ready || !before.flight || !s.ready
  const count = !fresh && data ? Math.max(0, data.cursor - before.flight.cursor) : 0
  // After a long time in the background some rows are gone, so what still runs is read again.
  const missed = !!data && count > data.recent.length
  const cues = count ? data.recent.slice(-count) : []
  const crew = data?.crew.slice() ?? []
  // A Mac on the earlier build can still show active work, without inventing stunts.
  if (!data) {
    for (const app of [s.lead, s.lead === 'claude' ? 'codex' : 'claude']) {
      for (let i = 0; i < Math.max(s[app].active, s[app].questions) && crew.length < 8; i++)
        crew.push([-(crew.length + 1), app, i < s[app].questions])
    }
  }
  const question = crew.find((row) => row[2])
  const key = question?.[1] ?? (s[s.lead].active ? s.lead : (crew[0]?.[1] ?? s.lead))
  const story = s.ready ? s.story : null
  const pilot = (story?.app ?? key) === 'codex' ? 0 : 1
  const active = s.codex.active + s.claude.active
  const tools = s.codex.tools + s.claude.tools
  const asking = !!question
  let title = 'Standing by',
    detail = 'Waiting for activity'
  if (!s.ready) {
    title = 'Reader paused'
    detail = 'Check the Mac session'
  } else if (asking) {
    title = 'Question waiting'
    detail = 'Reply in the chat'
  } else if (active) {
    title = key === s.lead && s[key].tools ? activities[s.kind] : 'Working'
    detail =
      active + ' active ' + (active === 1 ? 'task' : 'tasks') + ' · ' + tools + (tools === 1 ? ' tool' : ' tools')
  }
  if (story && asking) {
    const waiting = key === 'codex' ? 'Codex' : 'Claude Code'
    detail = story.app && story.app !== key ? waiting + ' has a question' : 'Question waiting'
  } else if (story && !active) detail = 'Standing by'
  return {
    pilot,
    activity: s.activity,
    active,
    asking,
    // With no work left, the open question matters more than the last result.
    statusApp: asking && !active ? key : (s.activity?.app ?? key),
    title: story?.text ?? title,
    story,
    detail,
    crew,
    cues,
    fresh,
    // Null while the cues tell it all.
    recent: fresh || missed ? (data?.recent ?? []) : null,
    busy: active > 0 || asking,
    badge: s.ready ? 'LIVE' : 'PAUSED',
    commit: !!before && s.commits > before.commits,
  }
}

export function watch(receive, voice) {
  let last = null,
    quiet = false,
    timer,
    controller
  function show(data) {
    const same = last && data?.run === last.run
    if (same && (data.seq < last.seq || (data.seq === last.seq && (quiet || data.snapshot)))) return
    receive(update(data, last))
    quiet = data?.snapshot === null
    // Keep only counters across a quiet transition so the first fresh cue still plays.
    if (quiet && same && last.seq === data.seq && last.snapshot?.flight) {
      const { ready, commits, flight } = last.snapshot
      last = { ...data, snapshot: { ready, commits, flight: { cursor: flight.cursor } } }
    } else last = data
  }
  // Sites can still use the HTTP feed when its gateway cannot upgrade.
  // A new socket always sends the current snapshot before incremental updates.
  let socket,
    deadline,
    failures = 0
  const push = document.documentElement?.hasAttribute('data-relay-stream')
  function connect() {
    if (document.hidden) return
    // Audio needs a per-viewer cursor. While listening, request events and
    // sound together instead of opening a second stream alongside the socket.
    if (voice?.header() || !push || typeof WebSocket === 'undefined') return poll()
    let current
    try {
      const url = new URL('/api/stream?activity=3', location.href)
      url.protocol = url.protocol === 'https:' ? 'wss:' : 'ws:'
      socket = current = new WebSocket(url)
    } catch {
      return poll()
    }
    let received = false
    deadline = setTimeout(() => current.close(), 6000)
    current.onmessage = ({ data }) => {
      if (socket !== current) return
      let value
      try {
        value = JSON.parse(data)
      } catch {
        return current.close()
      }
      if (value !== null && !packet(value)) return current.close()
      received = true
      failures = 0
      clearTimeout(deadline)
      // A suspended network can leave TCP open long after the Mac disappears.
      deadline = setTimeout(() => current.close(), 20000)
      show(value)
    }
    current.onclose = ({ code }) => {
      if (current !== socket) return
      socket = null
      clearTimeout(deadline)
      if (code === 1008) return location.reload()
      if (code === 1000 && received) return connect()
      last = null
      receive({ pilot: 0, badge: 'OFFLINE', title: 'Connection lost', detail: 'Reconnecting…' })
      if (!received && ++failures >= 2) return poll()
      timer = setTimeout(connect, 1200)
    }
  }
  async function poll() {
    const current = (controller = new AbortController())
    const deadline = setTimeout(() => current.abort(), 3500)
    const cursor = voice?.header()
    try {
      const response = await fetch(cursor ? '/api/flight?events=5&activity=3' : '/api/flight?events=4&activity=3', {
        headers: cursor ? { 'X-PeekPal-Voice': cursor } : {},
        cache: 'no-store',
        signal: current.signal,
        redirect: 'manual',
      })
      if (response.type === 'opaqueredirect' || [401, 403].includes(response.status)) {
        if (controller === current) {
          voice?.accept(null)
          last = null
          receive({ pilot: 0, badge: 'OFFLINE', title: 'Sign in again', detail: 'Reload this page to reconnect' })
        }
        return
      }
      if (!response.ok) throw Error()
      const data = await response.json()
      if (data !== null && !packet(data)) throw Error()
      if (controller === current && !(last && data?.run === last.run && data.seq < last.seq)) {
        show(data)
        if (cursor) voice.accept(data, cursor)
      }
    } catch {
      if (controller === current) {
        voice?.accept(null)
        last = null
        receive({ pilot: 0, badge: 'OFFLINE', title: 'Connection lost', detail: 'Retrying · Reload to sign in' })
      }
    } finally {
      clearTimeout(deadline)
      if (controller === current) {
        // Retry the upgrade periodically if a proxy was temporarily unavailable.
        if (!cursor && push && failures >= 2 && ++failures >= 20) {
          failures = 0
          timer = setTimeout(connect, 1000)
        } else timer = setTimeout(poll, last ? (cursor ? 320 : 650) : 2000)
      }
    }
  }
  function reconnect() {
    clearTimeout(timer)
    clearTimeout(deadline)
    const previous = socket
    socket = null
    previous?.close()
    controller?.abort()
    controller = null
    if (!document.hidden) connect()
  }
  document.addEventListener('visibilitychange', reconnect)
  voice?.onChange(reconnect)
  if (!document.hidden) connect()
}
