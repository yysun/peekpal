export const agents = [
  { name: 'Codex', color: 0x1162fa, task: 'Testing flight controls', detail: 'Checking turns and climbs' },
  { name: 'Claude Code', color: 0xff5a12, task: 'Drawing coastlines', detail: 'Adding islands to the map' },
  { name: 'Codex', color: 0x1162fa, task: 'Tuning the camera', detail: 'Smoothing the chase view' },
]

// Each entry follows one plane. Both sources use the same handoff and effects.
export const activity = [
  { pilot: 0 },
  { pilot: 1 },
  { pilot: 2 },
  { pilot: 0, title: 'Flight tests passed', detail: '24 of 24 checks passed' },
  { pilot: 1, title: 'Map updated', detail: '3 files changed · 1 commit', commit: true },
  { pilot: 2, title: 'Camera ready', detail: 'Chase view tests passed' },
]

export function formation() {
  const order = agents.map((_, i) => i)
  let index = 0
  function focus(event) {
    const previous = order.indexOf(event.pilot)
    order[previous] = order[0]
    order[0] = event.pilot
    return { slots: [...order], ...event }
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
