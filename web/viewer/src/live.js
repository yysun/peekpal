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
  let socket, deadline, failures = 0, latest, pending
  function cancelAudio() {
    controller?.abort()
    controller = pending = latest = null
  }
  // Coalesce notices while a download is in flight. Display only socket data.
  async function pickup() {
    if (controller || !pending || !voice?.header()) return
    const { event, audio } = pending
    pending = null
    const cursor = voice.header(), request = controller = new AbortController()
    const timeout = setTimeout(() => request.abort(), 4000)
    try {
      const response = await fetch('/api/flight?events=5', {
        headers: { 'X-PeekPal-Voice': cursor }, signal: request.signal,
        cache: 'no-store', redirect: 'manual',
      })
      if (!response.ok) throw Error()
      const data = await response.json()
      if (controller !== request || !voice.header() || !data) return
      if (!packet(data)) throw Error()
      if (data.run === event.run && data.seq >= event.seq &&
          data.snapshot?.voice?.line?.id === audio && data.snapshot.story.text === event.snapshot.story.text) {
        voice.accept(data, cursor)
        if (pending && pending.event.seq <= data.seq) pending = null
      }
    } catch {
      if (controller === request) socket?.close()
    } finally {
      clearTimeout(timeout)
      if (controller === request) {
        controller = null
        pickup()
      }
    }
  }
  function retry() {
    last = null
    cancelAudio()
    voice?.accept(null)
    receive({ pilot: 0, badge: 'OFFLINE', title: 'Connection lost', detail: 'Reconnecting…' })
    timer = setTimeout(connect, Math.min(10000, 1000 * 2 ** Math.min(4, failures++)))
  }
  function connect() {
    if (document.hidden) return
    if (!document.documentElement?.hasAttribute("data-relay-stream")) return retry()
    const sound = !!voice?.header()
    let current
    try {
      const url = new URL('/api/stream?activity=3&notify=1' + (sound ? '&voice=1' : ''), location.href)
      url.protocol = url.protocol === 'https:' ? 'wss:' : 'ws:'
      socket = current = new WebSocket(url)
    } catch {
      return retry()
    }
    let received = false
    deadline = setTimeout(() => current.close(), 7000)
    current.onmessage = ({ data }) => {
      if (socket !== current) return
      let event, audio
      try {
        ;({ event, audio } = JSON.parse(data))
        if ((event !== null && !packet(event)) || !Number.isInteger(audio) || audio < 0 ||
            event?.snapshot?.voice?.line || (audio && (!sound || !event?.snapshot?.story))) throw Error()
      } catch {
        return current.close()
      }
      received = true
      failures = 0
      clearTimeout(deadline)
      deadline = setTimeout(() => current.close(), 20000)
      if (last && event?.run === last.run && (event.seq < last.seq || (quiet && event.seq === last.seq && event.snapshot))) return
      show(event)
      if (!sound) return
      if (!audio || latest?.audio !== audio || latest.event.run !== event.run ||
          latest.event.snapshot.story.text !== event.snapshot.story.text) cancelAudio()
      if (!audio) return voice.accept(event, voice.header())
      if (latest?.event.seq === event.seq) return
      latest = pending = { event, audio }
      pickup()
    }
    current.onclose = ({ code, reason }) => {
      if (current !== socket) return
      socket = null
      clearTimeout(deadline)
      if (code === 1000 && reason === 'Renew' && received) return connect()
      if (code === 1008) {
        cancelAudio()
        voice?.accept(null)
        return location.reload()
      }
      retry()
    }
  }
  function reconnect() {
    clearTimeout(timer)
    clearTimeout(deadline)
    cancelAudio()
    const previous = socket
    socket = null
    previous?.close()
    connect()
  }
  document.addEventListener('visibilitychange', reconnect)
  voice?.onChange(reconnect)
  connect()
}
