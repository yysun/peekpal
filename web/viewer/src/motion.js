// These tracks come from Godot's Stunts.pose and Crosswind.step, sampled at build time.
export function sample(data, move, age) {
  const track = data.tracks[move]
  const frame = Math.min(track.length / 6 - 1, Math.max(0, age * data.rate))
  const start = Math.floor(frame) * 6
  const end = Math.min(start + 6, track.length - 6)
  const result = []
  for (let i = 0; i < 6; i++)
    result.push((track[start + i] + (track[end + i] - track[start + i]) * (frame % 1)) / 10000)
  return result
}

export function shuffle(data) {
  const moves = Object.keys(data.tracks).filter((key) => key !== 'wind' && key !== 'waggle')
  let remaining = [],
    last
  return {
    reset() {
      remaining = []
      return moves.length
    },
    draw(chain = 0) {
      if (!remaining.length) remaining = [...moves]
      const candidates = remaining.filter((key) => key !== last || remaining.length === 1)
      const group = chain === 2 ? data.twists : data.finishes
      const preferred = chain >= 2 ? candidates.filter((key) => group.includes(key)) : []
      const pool = preferred.length ? preferred : candidates
      last = pool[Math.floor(Math.random() * pool.length)]
      remaining.splice(remaining.indexOf(last), 1)
      return last
    },
  }
}

export function maneuver(data, deck) {
  let move = '',
    pending = '',
    age = 0,
    cooldown = 0,
    wind = null,
    side = 1,
    spin = 0
  let requested = false,
    combo = 0,
    question = null,
    label = '',
    life = 0,
    labelAge = 0,
    edits = 0
  const colors = []
  function color(kind) {
    const last = colors.at(-1)
    if (last?.kind === kind) last.left = Math.min(28, last.left + 7)
    else colors.push({ kind, left: 14 })
    if (colors.length > 6) colors.shift()
  }
  function tell(text, seconds = 1.8) {
    edits = text === 'edit' ? (life > 0 ? edits : 0) + 1 : 0
    label = edits > 1 ? 'edit ×' + edits : text
    labelAge = 0
    life = seconds
  }
  function start(name) {
    move = name
    age = 0
    combo = 0
  }
  function cue([, , event, kind, action]) {
    if (event === 'turn.started') {
      pending = ''
      requested = false
      combo = 0
    }
    if (event === 'turn.started' || event === 'user.followup') {
      color('start')
      tell('go!', 2.8)
    }
    if (event === 'tool.finished' && action !== 'wind') {
      color(kind)
      if (kind === 'edit') tell('edit')
    }
    if (event === 'model.replied' && kind === 'thought') color('thought')
    if (event === 'question.asked') question = 0
    if (event === 'question.cleared') question = null
    if (action === 'spin') spin = 1.6
    else if (action === 'wind') {
      if (wind === null) {
        wind = -data.delay
        side = Math.random() < 0.5 ? -1 : 1
      }
    } else if (action && action !== move && pending !== 'loop' && (!pending || action === 'loop')) pending = action
  }
  function step(dt, group = false) {
    let join = false
    cooldown = Math.max(0, cooldown - dt)
    spin = Math.max(0, spin - dt * 0.5)
    life -= dt
    labelAge += dt
    if (!move && !group && wind === null) {
      if (requested && pending !== 'loop') {
        const chain = combo + 1
        requested = false
        start(deck.draw(chain))
        combo = chain
        join = combo === 3
        tell(move.replaceAll('_', ' ') + (combo > 1 ? ' ×' + combo : '!'), 2.8)
      } else if (pending && (!cooldown || requested)) {
        const chain = requested ? combo : 0
        start(pending)
        combo = chain
        pending = ''
      }
    }
    age += dt
    const pose = move ? sample(data, move, age) : [0, 0, 0, 0, 0, 0]
    const playing = move
    if (move && age * data.rate >= data.tracks[move].length / 6 - 1) {
      move = ''
      cooldown = data.cooldown
      if (!requested) combo = 0
    }
    let warning = '',
      warningLife = 0,
      gust = false
    if (wind !== null) {
      gust = wind < 0 && wind + dt >= 0
      wind += dt
      const beat = wind + data.warning
      warningLife = 1.4 - beat
      if (beat >= 0.035 && beat < 1.4) warning = beat < 0.21 ? '!' : beat < 0.385 ? '!!' : '!!!'
      if (wind >= data.gust) wind = null
      else if (wind >= 0) {
        const gust = sample(data, 'wind', wind)
        for (let i = 0; i < 6; i++) pose[i] += gust[i] * ([0, 4, 5].includes(i) ? side : 1)
      }
    }
    if (spin) {
      const t = Math.min(1, spin)
      pose[1] -= 3 * Math.sin(t * Math.PI)
      pose[5] += 4 * Math.PI * t * t * (3 - 2 * t)
    }
    const trail = colors[0]
    if (trail && (trail.left -= dt * 10 * (1 + 0.5 * (colors.length - 1))) <= 0) colors.shift()
    if (question !== null) question += dt
    const mark = question === null ? '' : question < 0.175 || question >= 1.25 ? '?' : question < 0.35 ? '??' : '???'
    const pulse = question >= 1.25 ? 1 + 0.12 * Math.sin(((question - 1.25) * Math.PI * 2) / 1.6) : 1
    return {
      pose,
      move: playing,
      age,
      join,
      trail: trail?.kind,
      warning,
      warningLife,
      mark,
      label: life > 0 ? label : '',
      life,
      labelAge,
      pulse,
      gust,
      manual: !!playing && age === dt && combo > 0 ? combo : 0,
      progress:
        playing && playing !== 'waggle' ? Math.min(1, (age * data.rate) / (data.tracks[playing].length / 6 - 1)) : 0,
      text: [mark, warning || (life > 0 ? label : '')].filter(Boolean).join('\n'),
    }
  }
  return {
    cue,
    step,
    asking(open) {
      question = open ? (question ?? 0) : null
    },
    tap() {
      requested = true
    },
    get free() {
      return !this.busy && !requested && !pending
    },
    group(name, lead = false) {
      start(name)
      if (lead) tell(name.replaceAll('_', ' ') + '!', 2.8)
      requested = false
    },
    get busy() {
      return !!move || wind !== null || spin > 0
    },
    get spinning() {
      return spin > 0
    },
  }
}
