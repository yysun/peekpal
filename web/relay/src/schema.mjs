// Shared by the browser and Worker. Reject all unrecognized fields, including nested ones.
export const lifetime = 15000
const keys = (value, names) =>
  value &&
  typeof value === 'object' &&
  !Array.isArray(value) &&
  Object.keys(value).length === names.split(' ').length &&
  names.split(' ').every((k) => Object.hasOwn(value, k))
const count = (n) => Number.isSafeInteger(n) && n >= 0 && n < 1e9
const totals = (value) => {
  const fields = 'active failed questions tools'
  if (!keys(value, fields) && !keys(value, fields + ' events')) return false
  if (!fields.split(' ').every((k) => count(value[k])) || value.failed > value.tools) return false
  if (!Object.hasOwn(value, 'events')) return true
  return (
    keys(value.events, 'starts ends asks clears launches replies followups edits') &&
    Object.values(value.events).every(count) &&
    value.events.edits <= value.tools - value.failed
  )
}

const pilot = (row) => Array.isArray(row) && count(row[0]) && row[0] > 0 && ['codex', 'claude'].includes(row[1])
const kinds = ['command', 'read', 'edit', 'search', 'web', 'agent', 'tool']
function cue(row) {
  if (!pilot(row) || row.length !== 5) return false
  const [, , event, kind, action] = row
  switch (event) {
    case 'turn.started':
      return kind === '' && action === 'waggle'
    case 'turn.finished':
      return (
        ['completed', 'interrupted', 'stopped'].includes(kind) &&
        (kind === 'completed' ? ['', 'loop'].includes(action) : action === (kind === 'stopped' ? 'spin' : ''))
      )
    case 'tool.started':
      return kinds.includes(kind) && action === ''
    case 'tool.finished':
      return (
        kinds.includes(kind) &&
        // Up to 5.1.0 the third command looped.
        (action === 'wind' ||
          (kind === 'command' ? ['', 'barrel', 'loop'].includes(action) : action === (kind === 'edit' ? 'waggle' : '')))
      )
    case 'model.replied':
      return ['', 'thought'].includes(kind) && action === ''
    case 'question.asked':
    case 'question.cleared':
    case 'user.followup':
      return kind === '' && action === ''
    default:
      return false
  }
}
function flightData(value) {
  return (
    keys(value, 'cursor crew recent') &&
    count(value.cursor) &&
    Array.isArray(value.crew) &&
    value.crew.length <= 8 &&
    value.crew.every((row) => pilot(row) && row.length === 3 && typeof row[2] === 'boolean') &&
    new Set(value.crew.map((row) => row[0])).size === value.crew.length &&
    Array.isArray(value.recent) &&
    value.recent.length <= Math.min(value.cursor, 32) &&
    value.recent.every(cue)
  )
}

function story(value, crew) {
  const names = 'text points' + (value?.kind !== undefined ? ' kind' : '') + (value?.original !== undefined ? ' original' : '') + (value?.app !== undefined ? ' app' : '') + (value?.turn !== undefined ? ' turn' : '')
  return (
    keys(value, names) &&
    (value.kind === undefined || ['user', 'notice'].includes(value.kind)) &&
    (value.app === undefined || ['codex', 'claude'].includes(value.app)) &&
    (value.turn === undefined ||
      crew.some(([turn, app]) => turn === value.turn && (!value.app || value.app === app))) &&
    (value.original === undefined || (typeof value.original === 'string' && value.original.length > 0 &&
      Array.from(value.original).length <= 300 && !/[\u0000-\u001f\u007f]/.test(value.original))) &&
    typeof value.text === 'string' &&
    value.text.length > 0 &&
    Array.isArray(value.points) &&
    value.points.length <= 4 &&
    value.points.every((point) => keys(point, 'name') && typeof point.name === 'string' && point.name.length > 0)
  )
}

// The two Godot voice engines emit 24 kHz, mono, signed 16-bit PCM.
function voice(value, hasStory) {
  if (!keys(value, 'state') && !keys(value, 'state line')) return false
  if (!['ready', 'listening', 'off', 'system', 'muted'].includes(value.state)) return false
  if (!Object.hasOwn(value, 'line')) return true
  const line = value.line
  return (
    hasStory &&
    value.state === 'listening' &&
    keys(line, 'id first chunks end') &&
    count(line.id) &&
    line.id > 0 &&
    count(line.first) &&
    typeof line.end === 'boolean' &&
    Array.isArray(line.chunks) &&
    line.chunks.length <= 5 &&
    line.chunks.every((chunk, i) => {
      if (
        typeof chunk !== 'string' ||
        !chunk.length ||
        chunk.length > 32000 ||
        chunk.length % 4 ||
        !/^[A-Za-z0-9+/]+={0,2}$/.test(chunk)
      )
        return false
      const bytes = (chunk.length * 3) / 4 - (chunk.endsWith('==') ? 2 : chunk.endsWith('=') ? 1 : 0)
      return bytes % 2 === 0 && (bytes === 24000 || (line.end && i === line.chunks.length - 1))
    })
  )
}

const doing = ['working', 'thinking', 'running a command', 'editing', 'reading', 'searching',
  'on the web', 'working with a helper', 'using a tool', 'waiting for you']
const endings = ['completed', 'interrupted', 'stopped', 'limited']
// Pages opened before these words existed reject them. The Mac does the same for older relays.
const older = { 'waiting for you': 'using a tool', limited: 'stopped' }
const olderActivity = (line) => ({ ...line, doing: older[line.doing] ?? line.doing })
// Version 1 has the status line, 2 its newer words and 3 the loop at the end of a turn.
export function forPage(snapshot, wants) {
  if (!snapshot || wants === '4') return snapshot
  if (snapshot.story?.original !== undefined || snapshot.story?.kind !== undefined) {
    const { original, kind, ...story } = snapshot.story
    snapshot = { ...snapshot, story }
  }
  if (wants === '3') return snapshot
  const { activity, ...copy } = snapshot
  if (activity && wants === '2') copy.activity = activity
  if (activity && wants === '1') copy.activity = olderActivity(activity)
  const looped = (row) => row[2] === 'turn.finished' && row[4] === 'loop'
  if (copy.flight)
    copy.flight = { ...copy.flight, recent: copy.flight.recent.map((row) => (looped(row) ? [...row.slice(0, 4), ''] : row)) }
  return copy
}
function activityLine(line, crew) {
  const ended = endings.includes(line?.doing)
  const fields = 'app turn doing elapsed' + (ended ? ' tools' : '')
  if (!keys(line, fields) && !keys(line, fields + ' usage')) return false
  if (!pilot([line.turn, line.app]) || !count(line.elapsed)) return false
  if (ended ? !count(line.tools) : !doing.includes(line.doing) ||
    !crew.some(([turn, app]) => turn === line.turn && app === line.app)) return false
  if (!Object.hasOwn(line, 'usage')) return true
  const u = line.usage
  return keys(u, 'tokens thinking costUsd') &&
    [u.tokens, u.thinking].every(n => Number.isSafeInteger(n) && n >= 0) &&
    (u.costUsd === null || (Number.isFinite(u.costUsd) && u.costUsd >= 0 && u.costUsd <= 1e6))
}

export function valid(s) {
  if (!s || typeof s !== 'object') return false
  let fields = 'claude codex commits kind lead ready'
  if (Object.hasOwn(s, 'flight')) {
    if (!flightData(s.flight)) return false
    fields += ' flight'
    if (Object.hasOwn(s, 'activity')) {
      if (!s.ready || !activityLine(s.activity, s.flight.crew)) return false
      fields += ' activity'
    }
    if (Object.hasOwn(s, 'story')) {
      if (!s.ready || !story(s.story, s.flight.crew)) return false
      fields += ' story'
    }
  }
  // A status-only publisher can omit the roster. Sound always requires
  // a matching live story and therefore a validated flight.
  if (Object.hasOwn(s, 'voice')) {
    if (!s.ready || !voice(s.voice, !!s.story)) return false
    fields += ' voice'
  }
  return (
    keys(s, fields) &&
    typeof s.ready === 'boolean' &&
    ['codex', 'claude'].includes(s.lead) &&
    count(s.commits) &&
    kinds.includes(s.kind) &&
    totals(s.codex) &&
    totals(s.claude)
  )
}

export function packet(value) {
  return (
    keys(value, 'run seq snapshot') &&
    typeof value.run === 'string' &&
    /^[0-9a-f]{32}$/.test(value.run) &&
    count(value.seq) &&
    (value.snapshot === null || valid(value.snapshot))
  )
}

// A one-shot reply is separate from the shared activity snapshot.
export function validChanges(data) {
  return keys(data, 'branch worktrees uncommitted untracked') &&
    typeof data.branch === 'string' && Array.from(data.branch).length <= 20 &&
    /^[^\s\x00-\x1f\x7f]+$/u.test(data.branch) && !data.branch.startsWith('/') &&
    count(data.worktrees) && data.worktrees > 0 && count(data.untracked) &&
    keys(data.uncommitted, 'files added deleted') && Object.values(data.uncommitted).every(count)
}
