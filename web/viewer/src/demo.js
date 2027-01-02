export const agents = [
  { app: 'codex', color: 0x1162fa, task: 'Testing flight controls' },
  { app: 'claude', color: 0xff5a12, task: 'Drawing coastlines' },
  { app: 'codex', color: 0x1162fa, task: 'Tuning the camera' },
]

// Sample the same activity fields as the live viewer, without a relay.
export const activity = [
  { pilot: 0, doing: 'working', elapsed: 23, usage: { tokens: 12400, thinking: 820, costUsd: 0.12 } },
  { pilot: 1, doing: 'editing', elapsed: 48, usage: { tokens: 18600, thinking: 1450, costUsd: 0.23 } },
  { pilot: 2, doing: 'reading', elapsed: 17, usage: { tokens: 5600, thinking: 310, costUsd: 0.06 } },
  { pilot: 0, title: 'npm test failed', doing: 'stopped', elapsed: 32, tools: 6, usage: { tokens: 14200, thinking: 900, costUsd: 0.14 } },
  { pilot: 1, title: 'Show island names?', doing: 'waiting for you', elapsed: 60, usage: { tokens: 21200, thinking: 1600, costUsd: 0.27 } },
  { pilot: 0, title: 'Flight tests passed', elapsed: 47, tools: 8, usage: { tokens: 15900, thinking: 930, costUsd: 0.16 } },
  { pilot: 1, title: 'Map updated', elapsed: 72, tools: 12, usage: { tokens: 24100, thinking: 1820, costUsd: 0.31 }, commit: true },
  { pilot: 2, title: 'Camera ready', elapsed: 41, tools: 5, usage: { tokens: 8700, thinking: 480, costUsd: 0.09 } },
]

export function formation() {
  const order = agents.map((_, i) => i)
  let index = 0
  function focus(event) {
    const previous = order.indexOf(event.pilot)
    order[previous] = order[0]
    order[0] = event.pilot
    const { pilot, title, commit, ...line } = event
    const { app, task } = agents[pilot]
    const asking = line.doing === 'waiting for you'
    const stopped = line.doing === 'stopped'
    return {
      slots: [...order], pilot, title: title ?? task, commit,
      badge: 'DEMO', statusApp: app, asking,
      trail: asking ? 'asking' : stopped ? 'stopped' : line.doing ? 'working' : '',
      active: !line.doing ? 0 : agents.length - Number(asking || stopped),
      activity: { app, turn: pilot + 1, doing: 'completed', ...line },
    }
  }
  return {
    current: () => focus(activity[index]),
    next() {
      index = (index + 1) % activity.length
      return focus(activity[index])
    },
    select(pilot) {
      index = activity.findIndex((event) => event.pilot === pilot)
      return focus(activity[index])
    },
  }
}
