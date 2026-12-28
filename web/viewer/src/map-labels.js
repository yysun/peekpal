import * as T from 'three'

// SphereGeometry starts its first column at 90° W. Interpolate the same
// diagonal as its triangles so a marker follows the local slope.
export function elevation({ ground, heights }, lat, lon) {
  const { widthSegments: w, heightSegments: h } = ground.parameters
  const x = (((lon + 450) % 360) / 360) * w
  const y = ((90 - lat) / 180) * h
  const row = Math.min(h - 1, Math.floor(y))
  const i = row * (w + 1) + Math.floor(x)
  const u = x % 1,
    v = y - row
  const a = heights[i],
    b = heights[i + 1],
    c = heights[i + w + 1],
    d = heights[i + w + 2]
  return Math.max(0, u + v <= 1 ? a + (b - a) * u + (c - a) * v : d + (c - d) * (1 - u) + (b - d) * (1 - v))
}

function ink(name, size, weight) {
  const canvas = document.createElement('canvas')
  const ctx = canvas.getContext('2d')
  const font = weight + ' ' + size + 'px Nunito, sans-serif'
  ctx.font = font
  canvas.width = Math.ceil(ctx.measureText(name).width + size * 0.52)
  canvas.height = Math.ceil(size * 1.56)
  ctx.font = font
  ctx.lineJoin = 'round'
  ctx.textAlign = 'center'
  ctx.textBaseline = 'middle'
  ctx.lineWidth = size * 0.29
  ctx.strokeStyle = '#0c192e'
  ctx.fillStyle = 'white'
  ctx.strokeText(name, canvas.width / 2, canvas.height / 2)
  ctx.fillText(name, canvas.width / 2, canvas.height / 2)
  const map = new T.CanvasTexture(canvas)
  map.colorSpace = T.SRGBColorSpace
  return map
}

// Project onto just the land and sea triangles around the anchor. Reusing
// their coordinates lets trees, mountains and clouds occlude the lettering.
function country(globe, surface, { point: center, name, tall, dir }, radius) {
  const map = ink(name, 72, 900)
  const scale = ((radius / 220) * T.MathUtils.clamp(tall * 0.8, 1.3, 2.4)) / 52
  const size = new T.Vector2(map.image.width, map.image.height).multiplyScalar(scale)
  const reach = (Math.hypot(size.x, size.y * 3.2) / 2 + 8) ** 2
  const points = [],
    v = new T.Vector3()
  for (const mesh of [surface.ground, surface.ocean]) {
    const p = mesh.attributes.position,
      idx = mesh.index.array
    // Only scan the latitude band containing the decal, including the pole caps.
    const { widthSegments: w, heightSegments: h } = mesh.parameters
    const row = (Math.acos(dir.y) * h) / Math.PI
    const span = Math.ceil((Math.sqrt(reach) * h) / (Math.PI * radius)) + 2
    const first = Math.max(0, Math.floor(row) - span) * 6 * w
    const end = Math.min(idx.length, (Math.ceil(row) + span) * 6 * w)
    for (let i = first; i < end; i += 3) {
      if (v.fromBufferAttribute(p, idx[i]).distanceToSquared(center) > reach) continue
      for (let j = i; j < i + 3; j++) points.push(p.getX(idx[j]), p.getY(idx[j]), p.getZ(idx[j]))
    }
  }
  const geometry = new T.BufferGeometry()
  geometry.setAttribute('position', new T.Float32BufferAttribute(points, 3))
  const paint = new T.MeshBasicMaterial({
    map,
    transparent: true,
    alphaTest: 0.06,
    depthWrite: false,
    polygonOffset: true,
    polygonOffsetFactor: -1,
    polygonOffsetUnits: -1,
  })
  // Keep the long axis on the ground as in earth.gd. Bias the short axis
  // toward screen-up to keep ridges from folding a word back on itself.
  paint.onBeforeCompile = (shader) => {
    shader.uniforms.anchor = { value: center }
    shader.uniforms.extent = { value: size }
    shader.vertexShader =
      'uniform vec3 anchor; uniform vec2 extent;\n' +
      shader.vertexShader.replace(
        '#include <uv_vertex>',
        `vec3 base = (modelViewMatrix * vec4(anchor, 1.)).xyz;
      vec3 outward = normalize(mat3(modelViewMatrix) * anchor);
      float facing = clamp(dot(-normalize(base), outward), 1. / 3.2, 1.);
      vec3 across = normalize(cross(normalize(base) + vec3(0., .3 + pow(facing, 4.), 0.), outward));
      vec3 top = mix(cross(outward, across) * facing, normalize(cross(across, normalize(base))), .78);
      vec3 offset = mat3(modelViewMatrix) * (position - anchor);
      vMapUv = .5 + vec2(dot(offset, across), dot(offset, top)) / extent;`,
      )
  }
  const mesh = new T.Mesh(geometry, paint)
  mesh.layers.mask = globe.layers.mask
  globe.add(mesh)
  return { mesh, size }
}

const overlaps = (a, b) => a.x < b.right && b.x < a.right && a.y < b.bottom && b.y < a.bottom
const contains = (a, p) => a.x <= p.x && p.x < a.right && a.y <= p.y && p.y < a.bottom

// Match city_marks.gd's pursuit view. Keep previously visible captions
// ahead of similarly distant challengers to avoid flicker in dense areas.
export function placeCities(candidates, bounds, unit, taken = []) {
  const dots = [],
    cells = new Set()
  let count = 0
  candidates.sort((a, b) => a.rank - b.rank)
  for (const p of candidates) {
    const { x, y, width } = p
    const cell = Math.floor(x / (15 * unit)) + ',' + Math.floor(y / (15 * unit))
    if (cells.has(cell) || taken.some((box) => contains(box, p))) continue
    cells.add(cell)
    dots.push(p)
    if (count >= 7 || p.alpha < 0.35) continue
    const left = x + 8 * unit + width > bounds.right
    const start = left ? x - width - 8 * unit : x + 8 * unit
    const end = start + width
    if (start < bounds.x || end > bounds.right || y - 12 * unit < bounds.y || y + 12 * unit > bounds.bottom) continue
    const area = {
      x: Math.min(x, start) - 10 * unit,
      right: Math.max(x, end) + 10 * unit,
      y: y - 22 * unit,
      bottom: y + 22 * unit,
    }
    if (taken.some((box) => overlaps(box, area))) continue
    if (dots.some((d) => d.x > start - 5 * unit && d.x < end + 5 * unit && Math.abs(d.y - y) < 17 * unit)) continue
    p.side = left ? -1 : 1
    count++
    taken.push(area)
  }
  return dots
}

function cityDot() {
  const canvas = document.createElement('canvas')
  canvas.width = canvas.height = 32
  const ctx = canvas.getContext('2d')
  ctx.beginPath()
  ctx.arc(16, 16, 10, 0, Math.PI * 2)
  ctx.lineWidth = 8
  ctx.strokeStyle = '#0c192e'
  ctx.stroke()
  ctx.fillStyle = 'white'
  ctx.fill()
  const map = new T.CanvasTexture(canvas)
  map.colorSpace = T.SRGBColorSpace
  return map
}

function marker(globe, map) {
  const sprite = new T.Sprite(
    new T.SpriteMaterial({ map, sizeAttenuation: false, depthTest: false, depthWrite: false, fog: false }),
  )
  sprite.renderOrder = 2
  sprite.frustumCulled = false
  sprite.layers.mask = globe.layers.mask
  globe.add(sprite)
  return sprite
}

export function mapLabels(globe, surface, countries, places, radius) {
  for (const p of [...countries, ...places]) {
    const lift = p.tall ? 0 : 0.35
    p.point = p.dir.clone().multiplyScalar(radius + elevation(surface, p.lat, p.lon) + lift)
  }
  const eye = new T.Vector3(),
    screen = new T.Vector3(),
    inverse = new T.Quaternion()
  let ready = false,
    dot
  if (places.length)
    document.fonts.load('800 36px Nunito').then(() => {
      dot = cityDot()
      ready = true
    })
  return (camera, { width, height, top, bottom }) => {
    if (!ready) return
    inverse.copy(globe.quaternion).invert()
    eye.copy(camera.position).sub(globe.position).applyQuaternion(inverse)
    const unit = T.MathUtils.clamp(height / 1200, 0.65, 1.15)
    const pixel = 2 / (height * camera.projectionMatrix.elements[5])
    const bounds = { x: 12 * unit, y: top + 4, right: width - 12 * unit, bottom: bottom - 4 }
    const candidates = [],
      taken = []
    function project(point) {
      return screen.copy(point).applyQuaternion(globe.quaternion).add(globe.position).project(camera)
    }
    for (const c of countries) {
      if (c.decal) c.decal.mesh.visible = false
      if (c.dir.dot(eye) < radius - 3) continue
      const pos = project(c.point)
      if (pos.z < -1 || pos.z > 1 || Math.abs(pos.x) > 2 || Math.abs(pos.y) > 2) continue
      c.decal ??= country(globe, surface, c, radius)
      // Leave room for the country beneath a cluster of city markers.
      const x = ((1 + pos.x) * width) / 2,
        y = ((1 - pos.y) * height) / 2
      const half = 0.5 / (pixel * eye.distanceTo(c.point))
      const dx = half * c.decal.size.x,
        dy = half * c.decal.size.y
      const margin = Math.min(y - top, bottom - y)
      if (margin <= 0) continue
      c.decal.mesh.material.opacity = T.MathUtils.smoothstep(margin, 0, dy + 6)
      c.decal.mesh.visible = true
      taken.push({ x: x - dx, right: x + dx, y: y - dy, bottom: y + dy })
    }
    for (const p of places) {
      if (p.dot) p.dot.visible = false
      if (p.label) p.label.visible = false
      const previous = p.side
      p.side = 0
      const facing = p.dir.dot(eye) - radius
      if (facing <= 0) continue
      const pos = project(p.point)
      if (pos.z < -1 || pos.z > 1) continue
      p.x = ((1 + pos.x) * width) / 2
      p.y = ((1 - pos.y) * height) / 2
      if (!contains(bounds, p)) continue
      p.alpha = T.MathUtils.smoothstep(facing, 0, (8 * radius) / 220)
      p.rank = (eye.distanceTo(p.point) * 5 * 220) / radius - (previous ? 50 : 0)
      p.map ??= ink(p.name, 36, 700)
      p.width = (p.map.image.width * unit) / 2
      candidates.push(p)
    }
    for (const p of placeCities(candidates, bounds, unit, taken)) {
      p.dot ??= marker(globe, dot)
      p.dot.visible = true
      p.dot.position.copy(p.point)
      p.dot.scale.setScalar(10 * unit * pixel)
      if (!p.side) continue
      p.label ??= marker(globe, p.map)
      p.label.visible = true
      p.label.position.copy(p.point)
      p.label.material.opacity = p.alpha
      p.label.scale.set(p.width * pixel, (p.map.image.height * unit * pixel) / 2, 1)
      p.label.center.set(0.5 - p.side * (0.5 + (8 * unit) / p.width), 0.5)
    }
  }
}
