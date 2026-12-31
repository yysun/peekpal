// Show Git details only for the current flight's on-demand request.
import * as T from 'three'
import { validChanges } from '../../relay/src/schema.mjs'
import { balloon } from './models.js'
import { clear, measure, pop, solid } from './lettering.js'

export function canAsk({ run, badge }) {
  return !!run && (badge === 'LIVE' || badge === 'WAITING')
}

export function summary(data) {
  if (data && Object.keys(data).length === 0) return ['no Git here']
  if (!validChanges(data)) return ['Git unavailable']
  const { branch, worktrees, uncommitted: { files, added, deleted }, untracked } = data
  const counts = []
  if (files) counts.push(files + (files === 1 ? ' file' : ' files') + ' +' + added + ' −' + deleted)
  if (untracked) counts.push(untracked + ' new')
  return [branch + ' · ' + worktrees + (worktrees === 1 ? ' worktree' : ' worktrees'), counts.join('  ·  ') || 'all committed']
}

export function changes(sky, camera) {
  const gift = balloon(sky), words = new T.Group()
  const light = new T.DirectionalLight(0xfff6dd, 2)
  light.position.set(-4, 7, 5)
  sky.add(words, light, new T.HemisphereLight(0xfffcff, 0x98bfff, 1.9))
  gift.group.visible = false
  let tap, job, age = 0, at = new T.Vector2(), lines
  function show(rows) {
    lines = rows
    if (gift.group.visible) return
    clear(words)
    age = 0
    rows.forEach((row, index) => {
      const line = new T.Group()
      const width = measure(row)
      line.userData.width = width
      let x = -width / 2
      const header = rows.length === 2 && index === 0
      const parts = header ? [row.split(' ')[0], row.slice(row.indexOf(' '))] : row.split(/([+−]\d+)/)
      for (const part of parts) {
        if (!part) continue
        const color = header ? (part.startsWith(' ') ? 0x89f3ff : 0xffdf65)
          : part.startsWith('+') || part === 'all committed' ? 0x78ffad
          : part.startsWith('−') ? 0xff9990 : 0xffffff
        const mesh = solid(part, color, 0x182859, 800, true)
        mesh.position.x = x + mesh.userData.width / 2
        x += mesh.userData.width
        line.add(mesh)
      }
      words.add(line)
    })
  }
  async function ask(run) {
    const id = Array.from(crypto.getRandomValues(new Uint8Array(16)), b => b.toString(16).padStart(2, '0')).join('')
    job = id
    const headers = { 'X-PeekPal-Changes': run + '.' + id }
    try {
      const until = performance.now() + 11000
      while (job === id && performance.now() < until) {
        const response = await fetch('/api/flight', { headers, cache: 'no-store', redirect: 'error', signal: AbortSignal.timeout(3500) })
        if (job !== id) return
        if (response.status === 200) {
          const data = await response.json()
          if (job === id) show(summary(data))
          return
        }
        if (response.status !== 202) break
        await new Promise(resolve => setTimeout(resolve, 700))
      }
    } catch { /* Older or disconnected relay. */ }
    if (job === id) show(['Git unavailable'])
  }
  function reset() {
    job = tap = null
    gift.group.visible = false
    clear(words)
  }
  return {
    group: gift.group,
    reset,
    tap(point, ndc, run) {
      const now = performance.now()
      if (!tap || now - tap.time > 400 || point.distanceTo(tap.point) > 36) {
        tap = { time: now, point }
        return
      }
      reset()
      at.copy(ndc).clampScalar(-0.64, 0.64)
      age = 0
      gift.group.visible = true
      lines = ['Waiting for computer…']
      ask(run)
      return true
    },
    open() {
      gift.pop()
      show(lines)
    },
    step(dt) {
      gift.update(dt)
      if (!job) return
      age += dt
      if (age > (gift.group.visible || lines[0] === 'Waiting for computer…' ? 12 : 7)) return reset()
      const h = 16 * Math.tan(camera.fov * Math.PI / 360), w = h * camera.aspect
      const unit = h * 2 / innerHeight
      const object = gift.group.visible ? gift.group : words
      let x = at.x * w
      if (gift.group.visible) {
        object.scale.setScalar(Math.min(h, w) * 0.18 * pop(age))
      } else {
        const width = Math.max(...words.children.map(mesh => mesh.userData.width), 1)
        const size = Math.min(unit * T.MathUtils.clamp(innerHeight * 0.024, 15, 24), 1.84 * w / width)
        const room = w * 0.94 - size * width / 2
        x = T.MathUtils.clamp(x, -room, room)
        words.scale.setScalar(size * pop(age))
        words.children.forEach((mesh, i) => { mesh.position.y = ((words.children.length - 1) / 2 - i) * 1.22 })
      }
      object.position.set(x, at.y * h + Math.sin(age * 1.5) * h * 0.015, -16).applyMatrix4(camera.matrixWorld)
      object.quaternion.copy(camera.quaternion)
      object.updateMatrixWorld()
    },
  }
}
