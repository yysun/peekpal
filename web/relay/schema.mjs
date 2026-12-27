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
      return ['completed', 'interrupted', 'stopped'].includes(kind) && action === (kind === 'stopped' ? 'spin' : '')
    case 'tool.started':
      return kinds.includes(kind) && action === ''
    case 'tool.finished':
      return (
        kinds.includes(kind) &&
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
  const names = 'text points' + (value?.app !== undefined ? ' app' : '') + (value?.turn !== undefined ? ' turn' : '')
  return (
    keys(value, names) &&
    (value.app === undefined || ['codex', 'claude'].includes(value.app)) &&
    (value.turn === undefined ||
      crew.some(([turn, app]) => turn === value.turn && (!value.app || value.app === app))) &&
    typeof value.text === 'string' &&
    value.text.length > 0 &&
    Array.isArray(value.points) &&
    value.points.length <= 4 &&
    value.points.every((point) => keys(point, 'name') && typeof point.name === 'string' && point.name.length > 0)
  )
}

export function valid(s) {
  return (
    (keys(s, 'claude codex commits kind lead ready') ||
      (flightData(s?.flight) &&
        (keys(s, 'claude codex commits kind lead ready flight') ||
          (keys(s, 'claude codex commits kind lead ready flight story') &&
            s.ready &&
            story(s.story, s.flight.crew))))) &&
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
