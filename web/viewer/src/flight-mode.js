// Only the route clock changes speed. Stunts, music and input use real seconds.
import * as T from 'three'

export function flightMode([idle, work, show]) {
  let target = idle
  const now = { ...idle }
  const from = { ...idle }
  let elapsed = 0, duration = 0
  return (dt, working, showing) => {
    const next = showing ? show : working ? work : idle
    if (next !== target) {
      Object.assign(from, now)
      elapsed = 0
      duration = target === show ? 2 : 1.5
      target = next
    }
    if (elapsed < duration) {
      elapsed += dt
      const weight = T.MathUtils.smoothstep(elapsed, 0, duration)
      for (const key in now) now[key] = T.MathUtils.lerp(from[key], target[key], weight)
    }
    return now
  }
}

// Match plane/airflow.gd. The lead owns one batch, even during a handoff.
// Streaks travel along local +Z from ahead of the propeller to behind the tail.
export function airflow(bursts) {
  const total = bursts.show.count
  const ink = new T.MeshBasicMaterial({ transparent: true, depthWrite: false, fog: false })
  const lines = new T.InstancedMesh(new T.BoxGeometry(0.032, 0.032, 1.9), ink, total)
  lines.position.z = -4.5
  lines.frustumCulled = false
  lines.raycast = () => {} // Air cannot receive a tap meant for a plane or the sky.
  const lanes = Array.from({ length: total }, (_, i) => {
    const angle = i * 2.4
    const radius = 1.25 + ((i * 7) % 13) * 0.15
    return new T.Vector2(Math.cos(angle) * radius, Math.sin(angle) * radius * 0.72)
  })
  const matrix = new T.Matrix4()
  let phase = 0, age = 0, duration = 0, cooldown = 0
  let wasWorking = false, wasShowing = false, effect = bursts.work
  return (lead, dt, working, showing, stunt) => {
    if (lines.parent !== lead) lead.add(lines)
    if (dt > 0) {
      cooldown = Math.max(0, cooldown - dt)
      const startingWork = working && !showing && !wasWorking && !wasShowing
      if ((wasShowing && !showing) || (effect === bursts.work && !working)) duration = 0
      let seconds = 0
      if (showing && !wasShowing) seconds = bursts.show.seconds
      else if (cooldown < 0.00001) {
        if (startingWork) seconds = bursts.work.seconds
        else if (stunt) {
          // Only cross the cue once. Never queue a burst for after the descent.
          const cue = bursts.descents[stunt.move]
          if (cue && stunt.age >= cue[0] && stunt.age - dt < cue[0]) seconds = cue[1]
        }
      }
      wasWorking = working
      wasShowing = showing
      if (seconds) {
        effect = startingWork ? bursts.work : bursts.show
        age = 0
        duration = seconds
        cooldown = bursts.cooldown
      }
      age = Math.min(duration, age + dt)
    }
    const t = duration ? age / duration : 1
    const pulse = T.MathUtils.smoothstep(t, 0, 0.2) * (1 - T.MathUtils.smoothstep(t, 0.6, 1))
    lines.visible = pulse > 0.0001
    if (!lines.visible) return
    ink.opacity = effect.opacity * pulse
    lines.count = effect.count
    phase = (phase + dt * (effect === bursts.work ? 1.64 : 2.4)) % 1
    for (let i = 0; i < lines.count; i++) {
      const age = (phase + i * 0.137) % 1
      const size = T.MathUtils.smoothstep(age, 0, 0.25) * (1 - T.MathUtils.smoothstep(age, 0.55, 1))
      matrix.makeScale(size, size, size).setPosition(lanes[i].x, lanes[i].y, age * 9)
      lines.setMatrixAt(i, matrix)
    }
    lines.instanceMatrix.needsUpdate = true
  }
}
