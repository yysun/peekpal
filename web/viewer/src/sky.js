import { wallFit, placeWall, orientWall, PASS } from './path.js'
import * as T from 'three'
import { clear, measure, pop, solid } from './lettering.js'

const palette = [0xffb86b, 0xa8d6ff, 0x80ffc7, 0xf2b8ff]
const clamp = T.MathUtils.clamp
const segmenter = typeof Intl.Segmenter === 'function' ? new Intl.Segmenter() : null
function letters(text) {
  return segmenter ? Array.from(segmenter.segment(text), (p) => p.segment) : Array.from(text)
}
function clip(text, room, size, weight = 800) {
  if (measure(text, weight) * size <= room) return text
  let result = ''
  for (const c of letters(text)) {
    if (measure(result + c + '…', weight) * size > room) break
    result += c
  }
  return result.trimEnd() + '…'
}
function fold(text, room, size, max) {
  const rows = []
  let row = ''
  for (const word of text.split(/\s+/)) {
    if (measure(row ? row + ' ' + word : word) * size <= room) {
      row += (row ? ' ' : '') + word
      continue
    }
    if (row) rows.push(row)
    row = ''
    if (rows.length >= max) break
    for (const c of letters(word)) {
      if (measure(row + c) * size > room) {
        rows.push(row)
        row = ''
      }
      if (rows.length >= max) break
      row += c
    }
  }
  if (row) rows.push(row)
  return rows.slice(0, max)
}

// Same fixed world-unit thresholds and word breaks as plane/pops.gd.
// Scale the combined block once to keep it within the phone's safe area.
export function composition(text, topics, width, height, expanded = false) {
  let rows, size
  const compact = width < 620 && height > 480
  const labelSize = compact ? 2.35 : 1.9
  for (const [tall, wide] of [
    [5.6, 46],
    [4.7, 46],
    [3.8, 50],
    [2.9, 56],
  ]) {
    size = tall
    rows = fold(text.trim().replace(/\s+/g, ' '), compact ? Math.min(38, wide) : wide, tall, 5)
    if ((compact && tall <= 3.8) || rows.length <= 2 || (rows.length === 3 && tall < 4)) break
  }
  if (expanded) {
    do {
      rows = fold(text, compact ? 38 : 56, size, Infinity)
      if (rows.length <= (compact ? 8 : 5) || size <= 1.8) break
      size -= 0.3
    } while (true)
  } else if (rows.length > 4) {
    rows.length = 4
    rows[3] = letters(rows[3]).slice(0, -2).join('').trimEnd() + '…'
  }
  const wide = Math.max(...rows.map((r) => measure(r) * size), 0)
  const labels = topics.map((name) => clip(name, compact ? 14 : 24, labelSize, 600))
  const side = labels.length ? 7.7 + Math.max(...labels.map((name) => measure(name, 600) * labelSize)) : 0
  const high = Math.max(rows.length * size * 1.12, labels.length * 3.5)
  return { rows, size, labels, wide, side, high, labelSize }
}

export function headlines(scene, camera, button) {
  const mask = new T.WebGLRenderTarget(1, 1, { samples: 4, depthBuffer: false })
  let root = new T.Group(),
    departing,
    passed = 0
  scene.add(root)
  let speakerTurn,
    kind,
    original = '',
    expanded = false,
    instant = false,
    title = '',
    topics = [],
    age = 0,
    spacing = 0,
    stamp = '',
    dirty = true,
    story = false,
    previous = [],
    ready = false,
    beam = 0
  document.fonts.load('800 56px Nunito').then(() => {
    ready = true
    dirty = true
  })
  function layout(home) {
    const w = innerWidth,
      h = innerHeight
    if (!w || !title || !ready) return
    const text = expanded ? original : title
    const key = JSON.stringify([text, expanded, topics, w, h, story, home.ceiling])
    if (key === stamp) return
    stamp = key
    clear(root)
    let { rows, size, labels, wide, side, high, labelSize } = composition(text, expanded ? [] : topics, w, h, expanded)
    root.userData = { fit: wallFit(home, wide + side, high), wide, side, high }
    root.scale.setScalar(root.userData.fit.scale)
    const left = -(wide + side) / 2
    let delay = story ? 0.15 : 0
    function place(mesh, x, y, tall, late, sweep = false, topic = false) {
      mesh.position.set(x, y, 0)
      Object.assign(mesh.userData, { tall, late: instant ? -1 : late, sweep, topic })
      root.add(mesh)
    }
    rows.forEach((line, i) => {
      let x = left
      const y = ((rows.length - 1) / 2 - i) * size * 1.12
      for (const word of line.split(' ')) {
        if (!word) continue
        const length = measure(word) * size
        place(solid(word, kind === 'user' ? 0xfff06b : kind === 'notice' ? 0xdc803b : undefined), x + length / 2, y, size, delay, story)
        x += measure(word + ' ') * size
        if (story) delay += 0.055
      }
    })
    spacing = delay
    labels.forEach((label, i) => {
      const changed = previous.length && !previous.includes(topics[i])
      const late = delay + 0.3 + i * 0.3
      const x = left + wide + 5,
        y = ((labels.length - 1) / 2 - i) * 3.5
      const star = new T.Mesh(
        new T.SphereGeometry(1, 16, 10),
        new T.MeshBasicMaterial({ color: new T.Color(palette[i]).lerp(new T.Color(0xffffff), 0.3) }),
      )
      place(star, x + 1.2, y, changed ? 0.9 : 0.5, late)
      place(
        solid(label, palette[i], 0x191f4d, 600),
        x + 2.7 + (measure(label, 600) * labelSize) / 2,
        y,
        labelSize,
        late,
        changed,
        true,
      )
    })
    root.visible = !departing
    button.classList.add('in-sky')
  }
  function release() {
    if (!departing) return
    clear(departing)
    scene.remove(departing)
    departing = null
  }
  return {
    mask: mask.texture,
    drawMask(renderer) {
      // Render just the current letters and topic dots, including the wall flying past.
      const { width, height } = renderer.domElement
      const scale = 192 / Math.min(width, height)
      mask.setSize(Math.round(width * scale), Math.round(height * scale))
      renderer.setRenderTarget(mask)
      renderer.render(departing ?? root, camera)
      renderer.setRenderTarget(null)
    },
    toggle() {
      if (!original) return false
      expanded = !expanded
      instant = dirty = true
      return true
    },
    set(text, names, isStory, turn, excerpt = '', nextKind) {
      if (kind !== nextKind || excerpt !== original || turn !== speakerTurn || text !== title || JSON.stringify(names) !== JSON.stringify(topics)) {
        if (expanded) dirty = true
        expanded = instant = false
        original = excerpt === text ? '' : excerpt
      }
      const same = title === text && story === isStory && kind === nextKind
      kind = nextKind
      if (same && JSON.stringify(names) === JSON.stringify(topics)) {
        if (turn !== undefined && turn !== speakerTurn) beam = age
        speakerTurn = turn
        return
      }
      if (!same) {
        release()
        if (story && isStory && root.children.length && age > 0.4) {
          departing = root
          passed = 0
          root = new T.Group()
          scene.add(root)
        }
        age = 0
        stamp = ''
      }
      beam = Math.max(age, 1.2)
      speakerTurn = turn
      previous = topics
      title = text
      if (!title) clear(root)
      topics = names
      story = isStory
      dirty = true
    },
    get age() {
      return age
    },
    get animating() {
      return dirty || age < Math.max(spacing + 4.4, beam + 1.4)
    },
    hit(ray) {
      if (!root.visible || !story || !root.children.length) return false
      const local = ray.clone().applyMatrix4(root.matrixWorld.clone().invert())
      const at = local.intersectPlane(new T.Plane(new T.Vector3(0, 0, 1), 0), new T.Vector3())
      const { wide, side, high } = root.userData
      if (!at || Math.abs(at.x) >= (wide + side) / 2 + 1 || Math.abs(at.y) >= high / 2 + 1) return false
      return 'headline'
    },
    step(dt, time, resize, home) {
      if (dirty || resize) {
        layout(home)
        dirty = !ready
      }
      if (departing) {
        passed += dt
        departing.position.z += PASS * dt
        if (departing.position.distanceTo(camera.position) > 24) orientWall(departing, camera, time, dt, false)
        if (departing.position.z > 12 || passed > 1) release()
        else return
      }
      if (!root.children.length) return
      root.visible = true
      const { fit, wide } = root.userData
      const first = age === 0
      age += dt
      placeWall(root.position, home, fit, age, time, story)
      orientWall(root, camera, time, dt, first)
      for (const mesh of root.children) {
        const { tall, late, sweep, topic, width } = mesh.userData
        mesh.scale.setScalar(tall * pop(age - late))
        if (sweep) {
          const span = topic ? width * tall : wide
          const start = topic ? mesh.position.x - span / 2 : -(wide + (topics.length ? root.userData.side : 0)) / 2
          const travel = (age - (topic ? late + 0.5 : beam)) / 1.3
          mesh.material.uniforms.beam.value =
            (start - 8 + travel * (span + 16) - mesh.position.x + mesh.position.y * 0.5) / tall
        }
      }
    },
  }
}

export function speaker(scene, camera) {
  const root = new T.Group()
  scene.add(root)
  for (let i = 0; i < 4; i++) {
    const dash = new T.Group()
    dash.rotation.z = 0.85 - (1.7 * i) / 3
    root.add(dash)
    for (const [r, h, z, color] of [
      [0.14, 0.72, -0.2, 0x191f4d],
      [0.09, 0.62, 0, 0xfff5dc],
    ]) {
      const stroke = new T.Mesh(new T.CapsuleGeometry(r, h - 2 * r, 4, 12), new T.MeshBasicMaterial({ color }))
      stroke.position.set(0, 0.72, z)
      stroke.scale.z = 0.3
      dash.add(stroke)
    }
  }
  let shown = 0,
    current
  return (dt, t, craft) => {
    if (!shown) current = craft
    const free = craft && craft === current && !craft.sign.visible
    shown = clamp(shown + (free ? 1 : -1) * 4 * dt, 0, 1)
    root.visible = shown > 0 && !!current?.plane.visible
    if (!root.visible) return
    root.quaternion.copy(camera.quaternion)
    root.position
      .copy(current.plane.position)
      .addScaledVector(camera.up.clone().applyQuaternion(camera.quaternion), current.plane.scale.y)
    root.scale.setScalar(shown * Math.max(0.75, root.position.distanceTo(camera.position) * 0.044))
    root.children.forEach((dash, i) =>
      dash.scale.setScalar(0.45 + 0.7 * T.MathUtils.smoothstep(Math.sin(t * 11 - (i * Math.PI) / 2), -0.2, 0.5)),
    )
  }
}

export function signs(scene, camera) {
  const root = new T.Group()
  scene.add(root)
  let key = ''
  return {
    get visible() {
      return root.visible
    },
    hide() {
      root.visible = false
    },
    step(plane, stunt, bank, orbit, top) {
      const { mark, warning, label, pulse } = stunt
      const next = [mark, warning, label].join('|')
      if (next !== key) {
        key = next
        clear(root)
        function add(text, face, edge, kind) {
          if (!text) return
          const mesh = solid(text, face, edge)
          mesh.userData.kind = kind
          root.add(mesh)
        }
        add(warning, 0xff3221, 0xfff0e8, 'warning')
        add(label, label.startsWith('edit') ? 0x9affbd : 0xffef6b, 0x293376, 'label')
        add(mark, 0xffd133, 0x562b0d, 'question')
      }
      root.visible = !!root.children.length && plane.visible
      if (!root.visible) return
      const point = plane.position.clone().applyMatrix4(camera.matrixWorldInverse)
      if (point.z >= 0) {
        root.visible = false
        return
      }
      const unit = (-point.z * 2 * Math.tan((camera.fov * Math.PI) / 360)) / innerHeight
      if (Math.abs(point.x) > innerWidth * unit * 0.56 || Math.abs(point.y) > innerHeight * unit * 0.56) {
        root.visible = false
        return
      }
      const base = Math.max(0.62 * plane.scale.y, unit * clamp(innerHeight * 0.032, 16, 24))
      let y = Math.max(1.7 * plane.scale.y, base * 1.36)
      let half = 0
      for (const mesh of root.children) {
        const kind = mesh.userData.kind
        const ratio = kind === 'question' ? 1.3 * pulse : kind === 'warning' ? 1.54 : pop(stunt.labelAge)
        const size = Math.min(base * ratio, (innerWidth * 0.55 * unit) / mesh.userData.width)
        mesh.position.y = y
        mesh.position.x = kind === 'warning' ? (measure(warning) - measure('!!!')) * size * 0.5 : 0
        mesh.scale.setScalar(size)
        const life = kind === 'warning' ? stunt.warningLife : kind === 'label' ? stunt.life : 1
        mesh.material.uniforms.fade.value = clamp(life * 2, 0, 1)
        half = Math.max(half, (size * mesh.userData.width) / 2)
        y += Math.max(base * 1.12, size * 1.12)
      }
      const edge = innerWidth * 0.48 * unit - half
      point.x = clamp(point.x, -edge, edge)
      point.y = Math.min(point.y, (innerHeight / 2 - top) * unit - y + base * 0.45)
      root.position.copy(point).applyMatrix4(camera.matrixWorld)
      root.quaternion.copy(camera.quaternion)
      root.rotateY(-0.38 * Math.sin(orbit) + 0.12)
      root.rotateZ(clamp(bank, -0.22, 0.22))
    },
  }
}
