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
    // Some moves tell what happened in a turn, so only an airshow plays them for fun.
    draw(chain = 0, show = false) {
      const fits = (key) => key !== last && (show || !data.signals.includes(key))
      if (!remaining.some(fits)) remaining = [...moves]
      const candidates = remaining.filter(fits)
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
    word = '',
    count = 0
  // How the turn stands colours the trail. Cues carry no tool id, so its running tools are kept by kind.
  let working = false,
    halted = 0,
    running = []
  function tell(text, seconds = 1.8) {
    word = ''
    label = text
    labelAge = 0
    life = seconds
  }
  // The same word again counts up. "go!" and the name of a stunt stay for their full time.
  function tool(kind) {
    if (life > 0 && !word) return
    count = life > 0 && word === kind ? count + 1 : 1
    tell(count > 1 ? kind + ' ×' + count : kind)
    word = kind
  }
  // The tools at work, by kind, since a cue carries no id. A reply comes after all of them.
  function follow(event, kind) {
    if (event === 'tool.started') running.push(kind)
    if (event === 'tool.finished' && running.includes(kind)) running.splice(running.indexOf(kind), 1)
    if (['turn.started', 'turn.finished', 'model.replied'].includes(event)) running = []
  }
  function start(name) {
    move = name
    age = 0
    combo = 0
  }
  // Fewer words around the planes you do not follow.
  function cue([, , event, kind, action], lead = true) {
    if (event === 'turn.started') {
      pending = ''
      requested = false
      combo = 0
    }
    if (event === 'turn.started' || event === 'user.followup') {
      tell('go!', 2.8)
    }
    if (event === 'tool.finished' && action !== 'wind') {
      if (lead || kind === 'command' || kind === 'agent') tool(kind === 'agent' ? 'helper' : kind)
    }
    follow(event, kind)
    if (event === 'turn.started') halted = 0
    if (event === 'question.asked') question = 0
    if (event === 'question.cleared') question = null
    if (action === 'spin') {
      spin = 1.6
      halted = 5
    }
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
    halted = Math.max(0, halted - dt)
    if (question !== null) question += dt
    const mark = question === null ? '' : question < 0.175 || question >= 1.25 ? '?' : question < 0.35 ? '??' : '???'
    const pulse = question >= 1.25 ? 1 + 0.12 * Math.sin(((question - 1.25) * Math.PI * 2) / 1.6) : 1
    return {
      pose,
      move: playing,
      age,
      join,
      status:
        question !== null ? 'asking' : halted ? 'stopped' : !working ? '' : running[0] === 'agent' ? 'helper' : 'working',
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
    turn(live) {
      working = live
    },
    // A page that opens late reads what still runs from the rows it gets, without playing them.
    recall(rows, doing) {
      running = []
      for (const [, , event, kind] of rows) follow(event, kind)
      if (!rows.length && doing === 'working with a helper') running = ['agent']
    },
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
    // Tumbling, still red or in the loop of a turn that is done.
    get ending() {
      return spin > 0 || halted > 0 || pending === 'loop' || move === 'loop'
    },
  }
}
