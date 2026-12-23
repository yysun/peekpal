// Print where turns, time, tokens and estimated cost went. All totals come from saved facts.
import { existsSync } from 'node:fs'
import { homedir } from 'node:os'
import { dirname, join, sep } from 'node:path'
import { estimateCost, multiplier } from './pricing.js'
import { savedEvents } from './usage-store.js'

// The repository a folder is in today. A folder that is gone can still sit inside one.
function projectOf(folder) {
  for (let path = folder; path !== dirname(path); path = dirname(path)) {
    if (existsSync(join(path, '.git'))) return path
  }
  return folder
}

function weekOf(at) {
  const day = new Date(at)
  day.setDate(day.getDate() - (day.getDay() + 6) % 7)
  return [day.getFullYear(), day.getMonth() + 1, day.getDate()].map(part => String(part).padStart(2, '0')).join('-')
}

const nothing = () => ({ turns: 0, ms: 0, replies: 0, tools: 0, failed: 0, tokens: 0, costUsd: 0, unpriced: 0 })

function group(map, key, usage) {
  const total = map.get(key) ?? map.set(key, nothing()).get(key)
  for (const field of Object.keys(total)) total[field] += usage[field] ?? 0
}

export function summarize(events) {
  const projects = new Map()
  const weeks = new Map()
  const models = new Map()
  const roots = new Map()
  let silent = 0
  let turn

  function close() {
    if (!turn) return
    if (!turn.usage.replies) silent++
    turn.usage.ms = Math.max(0, turn.last - turn.at)
    if (!roots.has(turn.folder)) roots.set(turn.folder, projectOf(turn.folder))
    group(projects, roots.get(turn.folder), turn.usage)
    group(weeks, weekOf(turn.at), turn.usage)
    turn = null
  }

  for (const { app, turn: id, event, at, facts } of events) {
    const key = app + ':' + id
    if (turn?.key !== key) {
      close()
      // Its events are sorted by time, so a turn opens with its start.
      if (event !== 'turn.started') continue
      turn = { key, at, last: at, folder: facts.folder, usage: { ...nothing(), turns: 1 } }
    }
    turn.last = at
    if (event === 'tool.finished') {
      turn.usage.tools++
      if (!facts.ok) turn.usage.failed++
    }
    if (event === 'model.replied') {
      const { model, tokens, longWrites, ...rates } = facts
      const costUsd = estimateCost(model, tokens, { longWrites, multiplier: multiplier(rates) })
      const reply = { replies: 1, tokens: tokens.input + tokens.cacheRead + tokens.cacheWrite + tokens.output,
        costUsd: costUsd ?? 0, unpriced: costUsd === null ? 1 : 0 }
      for (const field of Object.keys(reply)) turn.usage[field] += reply[field]
      group(models, model ?? 'unknown model', reply)
    }
  }
  close()
  return { projects, weeks, models, silent }
}

const whole = value => value.toLocaleString('en-US')
const time = ms => ms < 3_600_000 ? Math.round(ms / 60_000) + 'm' : (ms / 3_600_000).toFixed(1) + 'h'
const tokens = value => value >= 1e9 ? (value / 1e9).toFixed(2) + 'B' : value >= 1e6 ? (value / 1e6).toFixed(1) + 'M'
  : value >= 1e3 ? (value / 1e3).toFixed(1) + 'k' : String(value)

// A plus sign marks a sum that leaves out replies without a known price.
function money({ costUsd, unpriced, replies }) {
  if (unpriced && unpriced === replies) return 'no price'
  return '$' + costUsd.toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 }) + (unpriced ? '+' : '')
}

function table(head, rows) {
  const all = [head, ...rows]
  const widths = head.map((_, i) => Math.max(...all.map(row => row[i].length)))
  return all.map(row => row.map((cell, i) => i ? cell.padStart(widths[i]) : cell.padEnd(widths[i])).join('  ')).join('\n')
}

export function usageReport(db) {
  const { projects, weeks, models, silent } = summarize(savedEvents(db))
  if (!projects.size) return 'No activity saved yet.\n'
  const home = homedir()
  const short = path => path === home || path.startsWith(home + sep) ? '~' + path.slice(home.length) : path
  const byCost = map => [...map].sort((a, b) => b[1].costUsd - a[1].costUsd || b[1].tokens - a[1].tokens)
  const usage = (name, map) => table([name, 'Turns', 'Time', 'Tools', 'Failed', 'Tokens', 'Est. cost'], map.map(([key, t]) =>
    [short(key), whole(t.turns), time(t.ms), whole(t.tools), whole(t.failed), tokens(t.tokens), money(t)]))
  const notes = ['Costs are estimates at today\'s public API prices, not a bill. Subagents are not included. Tokens include cached input.',
    'Time adds up turns from start to end, including waiting for you, and turns can overlap.']
  if ([...models.values()].some(model => model.unpriced)) notes.push('+ leaves out replies from models without a known price.')
  if (silent) notes.push(whole(silent) + ' turns have no token data. If this grows quickly, a chat format may have changed.')
  return [
    usage('Project', byCost(projects)),
    usage('Week from', [...weeks].sort((a, b) => b[0].localeCompare(a[0]))),
    table(['Model', 'Replies', 'Tokens', 'Est. cost'], byCost(models).map(([model, t]) =>
      [model, whole(t.replies), tokens(t.tokens), money(t)])),
    notes.join('\n'),
  ].join('\n\n') + '\n'
}
