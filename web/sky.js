import * as T from 'three'
import { clear, measure, pop, solid } from './lettering.js'

const palette = [0xffb86b, 0xa8d6ff, 0x80ffc7, 0xf2b8ff]
const clamp = T.MathUtils.clamp
const segmenter = typeof Intl.Segmenter === 'function' ? new Intl.Segmenter() : null
function letters(text) {
  return segmenter ? Array.from(segmenter.segment(text), (p) => p.segment) : Array.from(text)
}
function clip(text, room, size) {
  if (measure(text) * size <= room) return text
  let result = ''
  for (const c of letters(text)) {
    if (measure(result + c + '…') * size > room) break
    result += c
  }
  return result.trimEnd() + '…'
}
function fold(text, room, size, max) {
  const rows = []
  let row = ''
  for (const word of text.split(/\s+/)) {
    if (measure(row + ' ' + word) * size <= room) {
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

// Size and wrap before building any geometry. The button above the canvas
// stays available for keyboard navigation, screen readers and the full text.
export function headlines(scene, camera, button) {
  const root = new T.Group()
  scene.add(root)
  let speakerTurn,
    title = '',
    topics = [],
    age = 0,
    spacing = 0,
    span = 0,
    stamp = '',
    dirty = true,
    story = false
  let previous = [],
    ready = false
  document.fonts.load('1000 56px Nunito').then(() => {
    ready = true
    dirty = true
  })
  function layout() {
    const w = button.clientWidth,
      h = innerHeight
    if (!w || !title || !ready) return
    const key = JSON.stringify([title, topics, w, h])
    if (key === stamp) return
    stamp = key
    clear(root)
    const beside = w >= 800 && h > 600 && topics.length > 0
    const room = w * 0.935
    const namesize = clamp(Math.min(w * 0.035, h * 0.027), h < 521 ? 11 : 13, 26)
    const side = beside ? Math.min(room * 0.3, Math.max(...topics.map((n) => measure(n) + 1.8)) * namesize) : 0
    const gutter = beside ? Math.min(w * 0.045, 52) : 0
    const wide = Math.min(room - side - gutter, 1600)
    const maxLines = h <= 420 ? 2 : h <= 650 ? 2 : 3
    const minSize = h < 521 ? 15 : 18
    let size = Math.max(minSize, Math.min(w * (story ? 0.085 : 0.092), h * (story ? 0.073 : 0.083), 90))
    let rows
    const text = title.trim().replace(/\s+/g, ' ')
    for (;;) {
      rows = fold(text, Math.min(wide, 31 * size), size, maxLines + 1)
      if (rows.length <= maxLines || size <= minSize) break
      size = Math.max(minSize, size * 0.9)
    }
    if (rows.length > 1 && rows.length <= maxLines) {
      // Avoid leaving one short word alone on the last line.
      let high = Math.min(wide, 31 * size),
        low = high / rows.length
      for (let i = 0; i < 6; i++) {
        const mid = (low + high) / 2
        const balanced = fold(text, mid, size, maxLines + 1)
        if (balanced.length <= rows.length) {
          rows = balanced
          high = mid
        } else low = mid
      }
    }
    if (rows.length > maxLines) {
      rows.length = maxLines
      rows[maxLines - 1] = clip(rows[maxLines - 1] + '…', wide, size)
    }
    const titleWidth = Math.max(0, ...rows.map((line) => measure(line) * size))
    span = titleWidth
    const titleHeight = rows.length * size * 1.12
    let cols = topics.length
    if (!beside && topics.length > 2 && topics.reduce((n, t) => n + (measure(t) + 1.7) * namesize, 0) > room) cols = 2
    const rowHeight = namesize * (beside ? 1.52 : 1.42)
    const topicHeight = topics.length ? (beside ? topics.length : Math.ceil(topics.length / cols)) * rowHeight : 0
    const block = beside ? Math.max(topicHeight, titleHeight) : titleHeight + topicHeight
    button.style.height = Math.ceil(block + size * 0.13) + 'px'
    let delay = story ? 0.12 : 0
    const center = (root.userData.center = -(side + gutter) / 2)
    function place(mesh, x, y, scale, late, sweep = false) {
      mesh.position.set(x, y, 0)
      Object.assign(mesh.userData, { scale, late, sweep })
      root.add(mesh)
    }
    rows.forEach((line, i) => {
      let x = center - (beside ? titleWidth : measure(line) * size) / 2
      const y = ((rows.length - 1) / 2 - i) * size * 1.12 + (beside ? 0 : topicHeight / 2)
      for (const word of line.split(' ')) {
        if (!word) continue
        const length = measure(word) * size
        place(solid(word), x + length / 2, y, size, delay, story)
        x += length + measure(' ') * size
        if (story) delay += 0.055
      }
    })
    spacing = delay
    topics.forEach((name, i) => {
      const s = namesize,
        changed = previous.length && !previous.includes(name)
      const cell = beside ? side : room / cols
      const label = clip(name, cell - s * 1.45, s)
      const length = measure(label) * s
      const x = beside
        ? center + titleWidth / 2 + gutter
        : ((i % cols) - (cols - 1) / 2) * cell - (length + s * 0.95) / 2
      const y = beside
        ? ((topics.length - 1) / 2 - i) * rowHeight
        : block / 2 - titleHeight - (Math.floor(i / cols) + 0.5) * rowHeight
      const late = delay + 0.3 + i * 0.3
      const star = new T.Mesh(
        new T.SphereGeometry(0.5, 12, 8),
        new T.MeshBasicMaterial({ color: new T.Color(palette[i]).lerp(new T.Color(0xffffff), 0.32) }),
      )
      place(star, x + s * 0.24, y, s * (changed ? 0.84 : 0.55), late)
      place(solid(label, palette[i]), x + s * 0.95 + length / 2, y, s, late, changed)
    })
    button.classList.add('in-sky')
    root.userData.area = null
  }
  return {
    set(text, names, isStory, turn) {
      if (title === text && JSON.stringify(names) === JSON.stringify(topics) && story === isStory) {
        if (turn !== undefined && turn !== speakerTurn) age = 0
        speakerTurn = turn
        return
      }
      speakerTurn = turn
      previous = topics
      title = text
      topics = names
      story = isStory
      age = 0
      dirty = true
    },
    get age() {
      return age
    },
    get animating() {
      return dirty || age < spacing + 2.7
    },
    step(dt, time, resize, orbit) {
      if (dirty || resize) {
        layout()
        dirty = !ready
      }
      if (!root.children.length) return
      age += dt
      if (resize || !root.userData.area) root.userData.area = button.getBoundingClientRect()
      const area = root.userData.area
      const depth = 48 + 6 * Math.exp(-age * 1.6)
      const unit = (2 * depth * Math.tan((camera.fov * Math.PI) / 360)) / innerHeight
      root.position
        .set(
          (area.left + area.width / 2 - innerWidth / 2 + Math.sin(time * 0.37) * Math.min(7, area.width * 0.01)) * unit,
          (innerHeight / 2 - area.top - area.height / 2 + Math.sin(time * 0.6) * 2) * unit,
          -depth,
        )
        .applyMatrix4(camera.matrixWorld)
      root.quaternion.copy(camera.quaternion)
      root.rotateY(0.035 * Math.sin(time * 0.38) - 0.14 * Math.sin(orbit))
      root.rotateZ(Math.sin(time * 0.45) * 0.014)
      root.scale.setScalar((unit * 48) / depth)
      for (const mesh of root.children) {
        const { scale, late, sweep } = mesh.userData
        mesh.scale.setScalar(scale * pop(age - late))
        if (sweep) {
          const pos = mesh.material.uniforms.beam
          const offset = late > spacing ? late + 0.5 : 1.2
          const topic = late > spacing
          const center = topic ? mesh.position.x : root.userData.center
          pos.value =
            ((age - offset) / 1.3 - 0.5) * ((topic ? mesh.userData.width : span / scale) + 4) -
            (mesh.position.x - center) / scale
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
