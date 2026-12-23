export function createStoryUpdates({ summarize, publish, onError, intervalMs = 20_000, quietMs = 2000 }) {
  let latest
  let attempted = 0
  let lastStart = -Infinity
  let timer
  let active
  let story = null
  let stopped = false

  function schedule() {
    if (stopped || timer || active || !latest || latest.sourceRevision === attempted) return
    const remaining = lastStart + intervalMs - performance.now()
    if (remaining <= 0) {
      void generate()
      return
    }
    timer = setTimeout(() => {
      timer = undefined
      schedule()
    }, remaining)
  }

  async function generate() {
    const candidate = latest
    const job = new AbortController()
    active = job
    attempted = candidate.sourceRevision
    lastStart = performance.now()
    try {
      const markdown = await summarize(candidate, story, job.signal)
      // Undefined means the model never ran, so another project's activity cannot hold up a story here.
      if (markdown === undefined) lastStart -= Math.max(0, intervalMs - quietMs)
      if (!stopped && markdown && markdown !== story) {
        story = markdown
        publish({ sourceRevision: candidate.sourceRevision, markdown })
      }
    } catch (error) {
      if (!stopped && !job.signal.aborted) onError?.(error)
    } finally {
      active = undefined
      schedule()
    }
  }

  function observe(candidate) {
    if (latest && latest.sourceRevision !== attempted) {
      const combined = new Map(latest.changed.map(change => [change.path, change]))
      for (const change of candidate.changed) {
        const earlier = combined.get(change.path)
        if (!earlier || change.offset < earlier.offset) combined.set(change.path, change)
      }
      const present = new Set(candidate.files)
      candidate = { ...candidate, changed: [...combined.values()].filter(change => present.has(change.path)) }
    }
    latest = candidate
    schedule()
  }

  function stop() {
    stopped = true
    clearTimeout(timer)
    active?.abort()
  }

  return { observe, stop }
}
