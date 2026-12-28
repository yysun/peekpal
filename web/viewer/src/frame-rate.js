// Keep deadlines on the display clock so fractional intervals (144 Hz, for
// example) carry forward. Never replay missed frames after a suspended tab.
export function frameRate(start) {
  let lastActivity = start
  let next = start
  let idle = false
  return {
    wake(now) {
      lastActivity = now
    },
    due(now, active) {
      if (active) lastActivity = now
      const resting = now - lastActivity >= 30000
      if (idle && !resting) next = now
      idle = resting
      // Allow for sub-millisecond rounding of animation timestamps.
      if (now + 0.5 < next) return false
      const step = 1000 / (idle ? 30 : 60)
      if (now - next >= step) next = now
      next += step
      return true
    },
  }
}
