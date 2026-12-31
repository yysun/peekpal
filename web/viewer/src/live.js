// One ordered WebSocket stream carries activity and optional live PCM.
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
  if (now?.snapshot === null) {
    // Expiry repeats the last packet's identity. A clear or another publisher must drop the story.
    const prior = previous?.snapshot
    if (prior?.ready && prior.story && previous.run === now.run && previous.seq === now.seq) {
      const story = prior.story
      return { title: story.text, story, detail: 'Last update', badge: 'WAITING', pilot: (story.app ?? prior.lead) === 'claude' ? 1 : 0 }
    }
    if (now.headline) return { title: now.headline, detail: 'Last update', badge: 'WAITING', pilot: 0 }
    return { title: 'Waiting for updates', detail: 'Waiting for updates', badge: 'WAITING', pilot: 0 }
  }
  if (!now?.snapshot)
    return { title: 'Waiting for PeekPal', detail: 'Start sharing on your computer', badge: 'OFFLINE', pilot: 0 }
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
    detail = 'Check the desktop session'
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

// Binary messages have one JSON header and a bounded window of 24 kHz PCM.
// Validate the entire frame before handing any of it to the player.
function unpack(header) {
  const frame = JSON.parse(header)
  const story = frame.event?.snapshot?.story
  if (story && frame.kind !== undefined) story.kind = frame.kind
  return frame
}

function decodeFrame(data, listening) {
  if (typeof data === 'string') {
    const { event, audio, headline } = unpack(data)
    if (audio !== 0 || (event !== null && !packet(event)) || event?.snapshot?.voice?.line) throw Error()
    if (headline !== undefined) {
      if (event?.snapshot !== null || typeof headline !== 'string' || !headline.length) throw Error()
      event.headline = headline
    }
    return event
  }
  if (!listening || !(data instanceof ArrayBuffer) || data.byteLength < 4) throw Error()
  const size = new DataView(data).getUint32(0, true)
  if (size > 70000 || size + 4 > data.byteLength) throw Error()
  const raw = new Uint8Array(data, size + 4)
  const header = new TextDecoder('utf-8', { fatal: true }).decode(new Uint8Array(data, 4, size))
  const { event, audio, first, end } = unpack(header)
  if (!packet(event) || !event.snapshot?.story || event.snapshot.voice?.state !== 'listening' ||
      event.snapshot.voice.line || !Number.isInteger(audio) || audio <= 0 || audio >= 1e9 ||
      !Number.isInteger(first) || first < 0 || first >= 1e9 || typeof end !== 'boolean' ||
      raw.length > 120000 || raw.length % 2 || (!end && raw.length % 24000)) throw Error()
  const chunks = []
  for (let i = 0; i < raw.length; i += 24000) chunks.push(raw.subarray(i, i + 24000))
  event.snapshot.voice.line = { id: audio, first, end, chunks }
  return event
}

export function watch(receive, voice) {
  let last = null, quiet = false, timer
  function show(data) {
    const same = last && data?.run === last.run
    if (same && (data.seq < last.seq || (data.seq === last.seq && (quiet || data.snapshot)))) return
    receive({ ...update(data, last), run: data?.run })
    quiet = data?.snapshot === null
    // Keep only counters across a quiet transition so the first fresh cue still plays.
    if (quiet && same && last.seq === data.seq && last.snapshot?.flight) {
      const { ready, commits, flight } = last.snapshot
      last = { ...data, snapshot: { ready, commits, flight: { cursor: flight.cursor } } }
    } else last = data
  }
  let socket, deadline, failures = 0
  function retry() {
    last = null
    voice?.accept(null)
    receive({ pilot: 0, badge: 'OFFLINE', title: 'Connection lost', detail: 'Reconnecting…' })
    timer = setTimeout(connect, Math.min(10000, 1000 * 2 ** Math.min(4, failures++)))
  }
  function connect() {
    if (document.hidden) return
    if (!document.documentElement?.hasAttribute("data-relay-stream")) return retry()
    const sound = !!voice?.cursor()
    let current
    try {
      const url = new URL('/api/stream?activity=4&notify=1' + (sound ? '&voice=2' : ''), location.href)
      url.protocol = url.protocol === 'https:' ? 'wss:' : 'ws:'
      socket = current = new WebSocket(url)
      current.binaryType = 'arraybuffer'
    } catch {
      return retry()
    }
    let received = false
    deadline = setTimeout(() => current.close(), 7000)
    current.onmessage = ({ data }) => {
      if (socket !== current) return
      let event
      try {
        event = decodeFrame(data, sound)
      } catch {
        return current.close()
      }
      received = true
      failures = 0
      clearTimeout(deadline)
      deadline = setTimeout(() => current.close(), 20000)
      if (last && event?.run === last.run && (event.seq < last.seq || (quiet && event.seq === last.seq && event.snapshot))) return
      show(event)
      if (sound) voice.accept(event)
    }
    current.onclose = ({ code, reason }) => {
      if (current !== socket) return
      socket = null
      clearTimeout(deadline)
      if (code === 1000 && reason === 'Renew' && received) return connect()
      if (code === 1008) {
        voice?.accept(null)
        return location.reload()
      }
      retry()
    }
  }
  function reconnect() {
    clearTimeout(timer)
    clearTimeout(deadline)
    const previous = socket
    socket = null
    previous?.close()
    connect()
  }
  document.addEventListener('visibilitychange', reconnect)
  voice?.onChange(reconnect)
  connect()
}
