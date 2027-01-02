// Share one Plane renderer across sample and private live builds.
import { installDemo, watchLive } from './pages.js'
import * as T from 'three'
import { headlines, signs, speaker } from './sky.js'
import { effects } from './effects.js'
import { layout } from './layout.js'
import { airflow, flightMode } from './flight-mode.js'
import { frameRate } from './frame-rate.js'
import { world } from './world.js'
import { aircraft, balloon } from './models.js'
import { maneuver, shuffle } from './motion.js'
import { playback } from './playback.js'
import { narration } from './voice.js'
import { fetchTrack, idleMusic, soundtrack } from './music.js'
import { canAsk, changes } from './changes.js'
import { watch } from './live.js'
import { activityStrip } from './status.js'
import { agents, formation } from './demo.js'

const $ = (id) => document.getElementById(id)
const canvas = document.querySelector('canvas')
const context = canvas.getContext('webgl2', { antialias: true, alpha: true })
if (!HOSTED) {
  watchLive()
  installDemo()
}
if (context) start()
else {
  document.querySelector('footer').hidden = true
  document.querySelector('.banner').hidden = true
  document.querySelector('.tools').hidden = true
  $('notice').textContent = 'This flight needs WebGL 2. Enable hardware acceleration or try a different browser.'
}

function start() {
  const renderer = new T.WebGLRenderer({ canvas, context, alpha: true, antialias: true })
  const scene = new T.Scene(),
    camera = new T.PerspectiveCamera(48, 1, 0.1, 450)
  scene.fog = new T.FogExp2(0x87c9ff, 0.0095)
  const ambient = new T.HemisphereLight(0xfffcff, 0x98bfff, 1.91)
  const sun = new T.DirectionalLight(0xffefd2, 2.18)
  // The globe moves under the formation. Keep one shadow map around the
  // flight path, shared by the backdrop and aircraft passes.
  const groundLayer = 1
  ambient.layers.enable(groundLayer)
  sun.layers.enable(groundLayer)
  sun.target.position.z = -16
  sun.position.set(-6, 9, 3).multiplyScalar(8).add(sun.target.position)
  scene.add(ambient, sun, sun.target)
  renderer.shadowMap.enabled = true
  renderer.shadowMap.type = T.PCFShadowMap
  renderer.shadowMap.autoUpdate = false
  sun.castShadow = true
  sun.shadow.camera.layers.enable(groundLayer)
  Object.assign(sun.shadow.camera, { left: -64, right: 64, top: 64, bottom: -64, far: 200 })
  sun.shadow.mapSize.set(1024, 1024)
  sun.shadow.intensity = 0.86
  sun.shadow.radius = 1.25
  const sky = new T.Scene()
  const words = headlines(scene, camera, HOSTED ? $('headline') : $('title'))
  const talking = speaker(sky, camera)
  const output = playback($('audioNote'), $('resumeAudio'), HOSTED ? 'live' : 'demo')
  const sound = effects($('sound'), STUNTS, output)
  const idle = HOSTED ? idleMusic() : null
  const music = soundtrack(
    $('music'),
    SCORE,
    HOSTED ? fetchTrack : async (track) => Uint8Array.from(atob(track.data), (c) => c.charCodeAt(0)).buffer,
    output,
  )
  if (!HOSTED) music.follow(1, false)
  const voice = HOSTED
    ? narration(
        $('voice'),
        $('audioNote'),
        (on) => {
          sound.duck(on)
          music.duck(on)
        },
        output,
      )
    : null
  // Clouds and terrain form the backdrop. The aircraft and route lettering
  // still share a depth buffer, so a plane can cross in front of a word.
  const backdrop = new T.Group()
  scene.add(backdrop)
  const travel = world(backdrop, words.mask)
  const wind = airflow(AIRFLOW_BURSTS)
  const profile = flightMode(FLIGHT_MODES)
  backdrop.traverse((part) => part.layers.set(groundLayer))
  const fleet = HOSTED ? null : formation()
  const deck = HOSTED ? shuffle(STUNTS) : null
  function spawn(color) {
    return {
      ...aircraft(scene, color, camera.position),
      roll: Infinity,
      cruise: new T.Vector3(),
      sign: signs(sky, camera),
      turn: null,
      motion: HOSTED ? maneuver(STUNTS, deck) : null,
    }
  }
  const planes = (HOSTED ? agents.slice(0, 1) : agents).map(({ color }) => spawn(color))
  let remaining = 0,
    showing = false
  const commit = balloon(scene)
  const gift = HOSTED ? changes(sky, camera) : null
  const dialog = document.querySelector('dialog')
  const banner = document.querySelector('.banner')
  const dock = document.querySelector('nav')
  const strip = activityStrip($('metrics'), $('agent'), $('detail'))
  const toggle = $('audioToggle')
  const panel = $('audioPanel')
  function openAudio(open) {
    panel.hidden = !open
    toggle.setAttribute('aria-expanded', String(open))
  }
  toggle.onclick = () => openAudio(panel.hidden)
  function dismissAudio(e) {
    if (!panel.hidden && !panel.contains(e.target) && !toggle.contains(e.target)) openAudio(false)
  }
  document.addEventListener('pointerdown', dismissAudio)
  document.addEventListener('focusin', dismissAudio)
  let framing, positions, bannerBottom, mapBounds
  let t = 0,
    age = 0,
    locationDue = 0,
    paused = false,
    state,
    airshow = 0,
    balloonAge = 0
  let yaw = 0,
    pitch = 0,
    zoom = 1,
    width = 1,
    resized = true
  const { sin, cos, PI } = Math
  function resize() {
    const w = canvas.clientWidth,
      h = canvas.clientHeight
    if (!w || !h) return
    const top = (bannerBottom = banner.getBoundingClientRect().bottom)
    const bottom = dock.getBoundingClientRect().top
    mapBounds = { width: w, height: h, top, bottom }
    resized = true
    framing = layout(w, h, top, bottom)
    positions = framing.positions.map((xyz) => new T.Vector3(...xyz))
    width = framing.spread
    camera.aspect = framing.aspect
    camera.fov = framing.fov
    camera.updateProjectionMatrix()
    // The CSS viewport owns sizing, including mobile browser toolbar changes.
    renderer.setPixelRatio(Math.min(devicePixelRatio, 1.8, 2050 / Math.max(w, h)))
    renderer.setSize(w, h, false)
  }
  const observer = new ResizeObserver(resize)
  for (const element of [canvas, banner, dock]) observer.observe(element)
  addEventListener('resize', resize)
  resize()

  const rate = frameRate(performance.now())
  const wake = () => rate.wake(performance.now())
  document.addEventListener('pointerdown', wake)
  document.addEventListener('keydown', wake)
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden) wake()
  })

  let shown = ''
  function showStory(story) {
    const key = JSON.stringify([state.run, story ?? null])
    if (key === shown) return
    shown = key
    if (story) wake()
    const names = story?.points.map((point) => point.name) ?? []
    const text = story?.text ?? ''
    banner.classList.toggle('story', !!story)
    banner.classList.toggle('long', text.length > 62)
    $('headline').dataset.kind = story?.kind ?? ''
    $('headline').disabled = !story
    $('topics').replaceChildren(
      ...names.map((name) => {
        const node = document.createElement('span')
        node.textContent = name
        return node
      }),
    )
    if ($('audioNote').textContent === unavailable) output.report('')
  }

  const unavailable = 'Original message unavailable'
  function toggleStory() {
    if (!words.toggle()) output.report(unavailable)
  }

  function display(event) {
    state = event
    age = 0
    if (HOSTED) showStory(event.story)
    else busy = event.active > 0
    const title = event.title
    words.set(title, event.story?.points.map((p) => p.name) ?? [], !!event.story || !HOSTED, event.story?.turn, event.story?.original, event.story?.kind)
    if ($('title').textContent !== title) $('title').textContent = title
    strip.show(event, HOSTED ? performance.now() : t * 1000)
    const color = agents[event.statusApp === 'claude' ? 1 : 0].color
    $('dot').style.setProperty('--paint', '#' + color.toString(16).padStart(6, '0'))
    if (event.commit) {
      sound.cue('commit')
      commit.group.visible = true
      balloonAge = 0
    }
  }
  let busy = false,
    flightTime = 0
  if (HOSTED) {
    $('headline').onclick = toggleStory
    const badge = document.querySelector('.badge')
    commit.group.visible = false
    $('next').hidden = true
    display({ pilot: 0, slots: [0], title: 'Connecting…', detail: 'Checking for activity' })
    watch((event) => {
      badge.textContent = event.badge
      badge.dataset.live = event.badge === 'LIVE'
      busy = !!event.busy
      idle.update(event, performance.now())
      if (event.badge !== 'LIVE') commit.group.visible = false
      if (event.run !== state.run || !canAsk(event)) gift.reset()
      const crew = event.crew ?? []
      const cues = event.cues ?? []
      const live = new Set(crew.map((row) => row[0]))
      if (event.commit || cues.length) wake()
      if (cues.some((row) => ['turn.started', 'user.followup'].includes(row[2]))) sound.cue('message')
      if (event.fresh || !event.crew)
        for (const plane of planes) {
          plane.turn = null
          plane.motion = maneuver(STUNTS, deck)
        }
      // Keep a turn's plane through position changes. On standby keep the last
      // pilot so a final gust, spin or milestone can finish.
      if (!crew.length) {
        const last = cues.at(-1)
        const id = last?.[0] ?? planes[state.slots[0]].turn
        crew.push([id, last?.[1] ?? (event.pilot ? 'claude' : 'codex'), false])
      }
      const slots = []
      for (const [turn, app, asking] of crew) {
        let id = planes.findIndex((p, i) => !slots.includes(i) && p.turn === turn)
        // Leave a plane that still ends its turn alone while there is room for another.
        const spare = (ending) =>
          planes.findIndex(
            (p, i) => !slots.includes(i) && !crew.some((row) => row[0] === p.turn) && (ending || !p.motion.ending),
          )
        if (id < 0) id = spare(false)
        if (id < 0 && planes.length >= positions.length) id = spare(true)
        const color = agents[app === 'codex' ? 0 : 1].color
        if (id < 0) id = planes.push(spawn(color)) - 1
        const craft = planes[id]
        if (craft.turn !== turn) {
          craft.turn = turn
          craft.motion = maneuver(STUNTS, deck)
          if (!craft.plane.visible || !state.slots.includes(id)) craft.cruise.copy(positions[slots.length])
        }
        craft.repaint(color)
        slots.push(id)
        for (const cue of cues) if (cue[0] === turn) craft.motion.cue(cue, slots[0] === id)
        craft.motion.turn(live.has(turn))
        if (event.recent) {
          const { activity, recent } = event
          craft.motion.recall(
            recent.filter((row) => row[0] === turn),
            activity?.turn === turn ? activity.doing : '',
          )
        }
        craft.motion.asking(asking)
      }
      for (const [id, craft] of planes.entries()) {
        if (slots.includes(id)) continue
        const end = cues.find((c) => c[0] === craft.turn && c[2] === 'turn.finished')
        if (end) craft.motion.cue(end)
        craft.motion.turn(false)
        craft.motion.asking(false) // A stop clears the question with the turn.
        if (craft.motion.ending && slots.length < positions.length) {
          slots.push(id)
          continue
        }
        craft.turn = null
        craft.plane.visible = false
        craft.sign.hide()
        craft.update(0)
      }
      display({ ...event, slots })
      if (!busy && !event.activity) {
        $('dot').style.setProperty('--paint', event.badge === 'LIVE' ? '#67e2ad' : '#8aa3c0')
      }
    }, voice)
  } else display(fleet.current())
  output.restore()
  const pauseIcon = $('play').querySelector('path')
  const bars = pauseIcon.getAttribute('d')
  function pause(value) {
    paused = value
    output.pause(value)
    sound.pause(value)
    music.pause(value)
    voice?.pause(value)
    pauseIcon.setAttribute('d', paused ? 'M6 4 19 12 6 20Z' : bars)
    $('play').setAttribute('aria-label', paused ? 'Play' : 'Pause')
    $('play').title = (paused ? 'Play' : 'Pause') + ' (Space)'
  }
  $('play').onclick = () => pause(!paused)
  $('next').onclick = () => {
    if (HOSTED) return
    display(fleet.next())
    pause(false)
  }
  $('show').onclick = () => {
    pause(false)
    if (HOSTED) {
      showing = !showing
      remaining = showing ? deck.reset() : 0
      airshow = 0
      $('show').setAttribute('aria-pressed', String(showing))
      return
    }
    sound.cue('whoosh')
    airshow = 3.4
    $('show').setAttribute('aria-pressed', 'true')
    state.slots.forEach((id, i) => (planes[id].roll = -i * 0.28))
  }
  $('reset').onclick = () => {
    yaw = pitch = 0
    zoom = 1
  }
  $('help').onclick = () => dialog.showModal()
  dialog.querySelector('button').onclick = () => dialog.close()
  $('full').hidden = !document.fullscreenEnabled
  $('full').onclick = async () => {
    if (document.fullscreenElement) await document.exitFullscreen()
    else await document.documentElement.requestFullscreen()
  }
  addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && !panel.hidden) {
      openAudio(false)
      toggle.focus()
      return
    }
    if (
      dialog.open ||
      e.target.matches?.('.audio input') ||
      (e.key === ' ' && e.target.closest?.('.audio button, #audioToggle, #resumeAudio')) ||
      (!HOSTED && ($('destination').open || (e.target === $('watch') && e.key === ' '))) ||
      (HOSTED && e.target === $('headline') && e.key === ' ') ||
      e.ctrlKey ||
      e.metaKey ||
      e.altKey ||
      e.repeat
    )
      return
    const key = { ' ': 'play', n: 'next', a: 'show', r: 'reset' }[e.key.toLowerCase()]
    if (key) {
      e.preventDefault()
      $(key).click()
    }
  })

  const ray = new T.Raycaster()
  function pick(e) {
    const rect = canvas.getBoundingClientRect()
    ray.setFromCamera(
      new T.Vector2(((e.clientX - rect.left) / rect.width) * 2 - 1, 1 - ((e.clientY - rect.top) / rect.height) * 2),
      camera,
    )
    if (gift?.group.visible && ray.intersectObject(gift.group).length) return 'changes'
    const targets = planes.map((craft) => craft.plane).filter((plane) => plane.visible)
    if (commit.group.visible) targets.push(commit.group)
    let hit = ray.intersectObjects(targets)[0]?.object
    if (!hit) return (HOSTED && words.hit(ray.ray)) || -1
    while (hit.parent !== scene) hit = hit.parent
    return hit === commit.group ? 'balloon' : planes.findIndex((craft) => craft.plane === hit)
  }
  let pressedStory, dragged = false,
    start
  const fingers = new Map()
  const point = (e) => new T.Vector2(e.clientX, e.clientY)
  const distance = () => [...fingers.values()][0].distanceTo([...fingers.values()][1])
  const changeZoom = (ratio) => (zoom = T.MathUtils.clamp(zoom * ratio, 0.58, 2.45))
  canvas.onwheel = (e) => {
    e.preventDefault()
    wake()
    changeZoom(Math.exp(e.deltaY * 0.001))
  }
  canvas.onpointerdown = (e) => {
    canvas.setPointerCapture(e.pointerId)
    pressedStory = HOSTED && pick(e) === 'headline' ? shown : null
    start = point(e)
    fingers.set(e.pointerId, start)
    dragged = fingers.size > 1
  }
  canvas.onpointermove = (e) => {
    if (!fingers.has(e.pointerId)) {
      canvas.style.cursor = pick(e) === -1 ? 'grab' : 'pointer'
      return
    }
    const p = point(e),
      last = fingers.get(e.pointerId)
    const span = fingers.size === 2 ? distance() : 0
    fingers.set(e.pointerId, p)
    if (span) changeZoom(span / Math.max(1, distance()))
    else if (fingers.size === 1) {
      if (start.distanceTo(p) > 5) dragged = true
      if (dragged) {
        yaw -= (p.x - last.x) * 0.008
        pitch = T.MathUtils.clamp(pitch + (p.y - last.y) * 0.006, -0.31, 0.9)
      }
    }
  }
  canvas.onpointercancel = (e) => fingers.delete(e.pointerId)
  canvas.onpointerup = (e) => {
    fingers.delete(e.pointerId)
    if (dragged) return
    if (pressedStory) {
      if (pressedStory === shown && start.distanceTo(point(e)) <= 5) toggleStory()
      return
    }
    const id = pick(e)
    if (id === -1) {
      if (HOSTED && canAsk(state)) {
        const rect = canvas.getBoundingClientRect()
        const ndc = new T.Vector2(2 * (e.clientX - rect.left) / rect.width - 1, 1 - 2 * (e.clientY - rect.top) / rect.height)
        if (gift.tap(point(e), ndc, state.run)) pause(false)
      }
      return
    }
    if (id === 'changes') {
      sound.cue('pop')
      return gift.open()
    }
    if (id === 'headline') return // The press started outside this story.
    pause(false)
    if (id === 'balloon') {
      sound.cue('pop')
      commit.pop()
      balloonAge = 0
    } else {
      if (HOSTED) planes[id].motion.tap()
      else {
        sound.cue('whoosh')
        display(fleet.select(id))
        planes[id].roll = 0
      }
    }
  }

  let last = performance.now(),
    az = 0,
    el = 0,
    range = 1
  function frame(now) {
    requestAnimationFrame(frame)
    // Repeated relay snapshots and automatic demo steps are not user input.
    if (!rate.due(now, (HOSTED && busy) || showing || airshow > 0 || fingers.size)) return
    const delta = T.MathUtils.clamp((now - last) / 1000, 0, 0.06)
    last = now
    const dt = paused || dialog.open ? 0 : delta
    strip.frame(HOSTED ? now : t * 1000, HOSTED ? delta : dt)
    // Keep live sound following work while the help dialog holds the scene.
    if (HOSTED) music.follow(busy ? (state.crew?.length ?? 0) : 0, showing, idle.factor(now))
    if (
      !dt &&
      !resized &&
      !words.animating &&
      Math.abs(yaw - az) + Math.abs(pitch - el) + Math.abs(zoom - range) < 0.0001
    )
      return
    t += dt
    age += dt
    if (!HOSTED && age > 8) display(fleet.next())
    // Keep the show active through the last move, including its trail and sound.
    const ready = HOSTED && showing && state.slots.every((id) => !planes[id].motion.busy)
    if (ready && !remaining) {
      showing = false
      airshow = 0
      $('show').setAttribute('aria-pressed', 'false')
    } else if (ready) {
      airshow -= dt
      if (airshow <= 0) {
        const name = deck.draw(0, true)
        for (const id of state.slots) planes[id].motion.group(name, id === state.slots[0])
        remaining--
        airshow = STUNTS.gap
      }
    } else if (!HOSTED && airshow > 0) {
      airshow -= dt
      if (airshow <= 0) $('show').setAttribute('aria-pressed', 'false')
    }
    const inShow = HOSTED ? showing : airshow > 0
    const mode = profile(dt, busy, inShow)
    if (!HOSTED) {
      music.follow(1, airshow > 0)
      sound.fly(mode, airshow > 0 ? 1 - airshow / 3.4 : 0)
    }
    flightTime += dt * mode.speed
    if (camera.fov !== framing.fov + mode.fov) {
      camera.fov = framing.fov + mode.fov
      camera.updateProjectionMatrix()
    }
    const ease = 1 - Math.exp(-delta * 6)
    az += (yaw - az) * ease
    el += (pitch - el) * ease
    range += (zoom - range) * ease
    const radius = framing.radius * range
    const angle = framing.angle + el
    camera.position.set(sin(az) * cos(angle), sin(angle), cos(az) * cos(angle)).multiplyScalar(radius)
    camera.position.y += framing.target
    camera.lookAt(0, framing.target, 0)
    camera.rotateZ(0.014 * sin(t * 0.99))
    camera.updateMatrixWorld()
    const location = travel(flightTime, t >= locationDue, camera, mapBounds)
    if (location) {
      const { city, coords } = location
      $('city').textContent = 'Near ' + city
      $('coords').textContent = coords
      locationDue = t + 0.25
    }
    state.slots.forEach((id, slot) => {
      const craft = planes[id],
        plane = craft.plane
      const goal = positions[slot].clone()
      if (slot) {
        goal.y += sin(t * 0.72 + id) * 0.28
        goal.z += cos(t * 0.47 + id) * 0.69
      }
      goal.y += sin(t * 1.5 + id) * 0.1
      if (resized) craft.cruise.copy(goal)
      const turn = goal.x - craft.cruise.x
      // The incoming leader arcs above the departing plane during a handoff.
      if (slot === 0) goal.y += 3.6 * Math.sin(Math.min(1, Math.abs(turn) / Math.abs(positions[1].x)) * PI)
      craft.cruise.lerp(goal, 1 - Math.exp(-dt * 1.65))
      plane.position.copy(craft.cruise)
      craft.roll += dt
      plane.scale.setScalar(slot ? framing.wingScale : 1)
      const stunt = HOSTED ? craft.motion.step(dt, remaining > 0) : null
      if (stunt?.join) {
        const distance = (other) => other.plane.position.distanceToSquared(plane.position)
        const free = state.slots.map((n) => planes[n]).filter((p) => p !== craft && p.motion.free)
        free.sort((a, b) => distance(a) - distance(b))
        for (const partner of free.slice(0, 2)) partner.motion.group(stunt.move)
      }
      const pose = stunt?.pose
      if (HOSTED) {
        plane.visible = true
        plane.position.x += pose[0]
        plane.position.y += pose[1]
        plane.position.z += pose[2]
        if (stunt.gust) sound.cue('rush')
        if (stunt.manual) sound.cue('whoosh', Math.pow(2, Math.min(6, stunt.manual - 1) / 6))
        if (slot === 0) sound.fly(mode, stunt.progress)
        craft.sign.step(plane, stunt, 0.12 * sin(t * 0.99 + id) - turn * 0.073, az, bannerBottom)
      }
      const progress = T.MathUtils.smoothstep(craft.roll, 0, 2.34)
      plane.rotation.set(
        0.045 + 0.037 * cos(t * 1.1 + id) + (pose?.[3] ?? 0),
        -0.125 + 0.105 * sin(t * 0.69 + id) - turn * 0.07 + (pose?.[4] ?? 0),
        0.12 * sin(t * 0.99 + id) - turn * 0.073 + (pose?.[5] ?? 0) + progress * PI * 2,
        'YXZ',
      )
      if (slot === 0) wind(plane, dt, busy, inShow, stunt)
      const move = HOSTED ? stunt.move : craft.roll >= 0 && craft.roll < 2.34 ? 'barrel' : ''
      const age = move && move !== 'waggle' ? (HOSTED ? stunt.age : craft.roll) : null
      craft.update(dt, mode, HOSTED ? stunt.status : slot === 0 ? state.trail : state.active ? 'working' : '', inShow || !!move, age)
    })
    balloonAge += dt
    if (!HOSTED && balloonAge > 20 && !commit.group.visible) {
      balloonAge = 0
      commit.group.visible = true
    }
    if (HOSTED && balloonAge > 18) commit.group.visible = false
    commit.group.position.set(
      -Math.min(7.6, (5.4 * camera.aspect) / Math.sqrt(width)),
      0.04 + 0.37 * sin(t * 0.75),
      -1.16 - 0.49 * cos(balloonAge * 0.32),
    )
    commit.group.rotation.set(0.03 * sin(t), t * 0.23, 0.08 * cos(t * 0.51))
    commit.group.scale.setScalar(1.43 * Math.max(0.53, width))
    commit.update(dt)
    gift?.step(dt)
    words.step(delta, t, resized, framing)
    words.drawMask(renderer)
    const speaking = HOSTED ? state.story?.turn : state.pilot
    const multiple = HOSTED ? state.crew?.length > 1 : state.slots.length > 1
    const show = multiple && words.age < 6 && range < 1.5 && speaking != null
    talking(dt, t, show ? (HOSTED ? planes.find((p) => p.turn === speaking) : planes[speaking]) : null)
    camera.layers.set(groundLayer)
    renderer.shadowMap.needsUpdate = true
    renderer.render(scene, camera)
    camera.layers.set(0)
    renderer.autoClear = false
    renderer.clearDepth()
    renderer.render(scene, camera)
    renderer.clearDepth()
    renderer.render(sky, camera)
    renderer.autoClear = true
    $('notice').hidden = true
    resized = false
  }
  requestAnimationFrame(frame)
}
