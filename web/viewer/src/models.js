import * as T from 'three'

const sphere = new T.SphereGeometry(1, 36, 20)
const cream = 0xfff1cc,
  ink = 0x132849,
  gold = 0xffb428
const paint = (color) => new T.MeshPhongMaterial({ color, shininess: 42, specular: 0x494459 })

// Sky reflected at grazing angles gives the enamel a light edge even
// when a roll turns the shaded side of a wing toward the camera.
function enamelFinish(shader) {
  shader.fragmentShader = shader.fragmentShader.replace(
    '#include <opaque_fragment>',
    `float rim = pow(1.0 - clamp(dot(normal, normalize(vViewPosition)), 0.0, 1.0), 4.0);
    outgoingLight = mix(outgoingLight, vec3(0.58, 0.82, 1.0), 0.30 * rim);
    #include <opaque_fragment>`,
  )
}

function enamelPaint(color) {
  const material = new T.MeshPhongMaterial({ color, shininess: 80, specular: 0x636978 })
  material.onBeforeCompile = enamelFinish
  return material
}

function part(parent, geometry, material, x, y, z, w = 1, h = 1, d = 1) {
  const mesh = new T.Mesh(geometry, material)
  mesh.position.set(x, y, z)
  mesh.scale.set(w, h, d)
  parent.add(mesh)
  return mesh
}
const oval = (parent, material, ...args) => part(parent, sphere, material, ...args)

// The same colours and rules as trail_color in app/plane/plane.gd. The dashes are shorter: this trail lasts under a second.
const dash = 0.42
const asking = new T.Color().setRGB(1, 0.9, 0.22, T.SRGBColorSpace)
const stopped = new T.Color().setRGB(1, 0.04, 0.16, T.SRGBColorSpace)
export function ribbon(status, stunt, mode, clock) {
  if (status === 'asking') return { color: asking, opacity: 1, wide: true }
  if (status === 'stopped') return { color: stopped, opacity: 1, wide: true }
  if (status === 'helper') return { opacity: T.MathUtils.smoothstep(Math.sin((clock * Math.PI * 2) / dash), -0.25, 0.25) }
  if (status === 'working') return { opacity: 0.92 + 0.08 * mode.show }
  return { opacity: stunt ? 0.8 : mode.show }
}

function trail(scene) {
  const mesh = new T.BufferGeometry()
  const points = new Float32Array(42 * 6)
  const indices = [],
    colors = []
  for (let i = 0; i < 42; i++) {
    const alpha = 0.55 * (1 - i / 41) ** 1.7
    colors.push(0.9, 0.97, 1, alpha, 0.9, 0.97, 1, alpha)
    const k = i * 2
    if (i) indices.push(k - 2, k - 1, k, k, k - 1, k + 1)
  }
  mesh.setAttribute('position', new T.BufferAttribute(points, 3))
  mesh.setAttribute('color', new T.Float32BufferAttribute(colors, 4))
  mesh.setIndex(indices)
  const ribbon = new T.Mesh(
    mesh,
    new T.MeshBasicMaterial({ vertexColors: true, transparent: true, side: T.DoubleSide, depthWrite: false }),
  )
  ribbon.frustumCulled = false
  scene.add(ribbon)
  const history = []
  let sample = 0
  return (tip, dt, visible, { color, opacity, wide }, mode, paint) => {
    ribbon.visible = visible
    if (!visible) {
      history.length = 0
      return
    }
    if (!dt) return
    for (const old of history) old.z += dt * 7 * mode.speed
    sample += dt
    if (!history.length || sample >= 1 / 48) {
      tip.tint = color ?? paint
      tip.opacity = opacity
      tip.width = (wide ? 0.1 : 0.078) + 0.032 * mode.show
      history.unshift(tip)
      if (history.length > 42) history.pop()
      sample %= 1 / 48
    }
    for (let i = 0; i < 42; i++) {
      const point = history[i === 0 ? 0 : Math.min(i - 1, history.length - 1)]
      const { x, y, z } = i === 0 ? tip : point
      const color = point.tint
      const w = point.width + i * 0.0017
      const alpha = point.opacity * (1 - i / 41) ** 1.7
      for (let side = 0; side < 2; side++)
        mesh.attributes.color.setXYZW(i * 2 + side, color?.r ?? 0.9, color?.g ?? 0.97, color?.b ?? 1, alpha)
      mesh.attributes.position.setXYZ(i * 2, x - w, y, z)
      mesh.attributes.position.setXYZ(i * 2 + 1, x + w, y, z)
    }
    mesh.attributes.position.needsUpdate = true
    mesh.attributes.color.needsUpdate = true
  }
}

export function aircraft(scene, color) {
  const plane = new T.Group()
  scene.add(plane)
  const enamel = enamelPaint(color),
    ivory = enamelPaint(cream),
    black = paint(ink),
    yellow = paint(gold)
  // Wide elliptical wings, double bands and matching tailplanes.
  function wing(y, z, w, h, d) {
    const g = new T.SphereGeometry(1, 72, 32)
    const p = g.attributes.position
    for (let i = 0; i < p.count; i++) {
      const x = Math.abs(p.getX(i))
      p.setZ(i, p.getZ(i) + x * x * 0.33)
      p.setY(i, p.getY(i) + x * x * 0.87)
    }
    g.computeVertexNormals()
    const stripes = enamel.clone()
    stripes.color = enamel.color
    stripes.onBeforeCompile = (shader) => {
      enamelFinish(shader)
      shader.vertexShader =
        'varying float span;\n' +
        shader.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nspan = position.x;')
      shader.fragmentShader =
        'varying float span;\n' +
        shader.fragmentShader.replace(
          '#include <color_fragment>',
          `#include <color_fragment>
          float x=abs(span);
          if (x>.82 || (x>.70 && x<.737)) diffuseColor.rgb=vec3(1.,.88,.63);`,
        )
    }
    part(plane, g, stripes, 0, y, z, w, h, d).castShadow = true
  }
  wing(-0.1, -0.38, 2.55, 0.105, 0.59)
  wing(0.12, 1.51, 1.02, 0.065, 0.33)
  const profile = [
    [0, -1.61],
    [0.42, -1.53],
    [0.51, -1.31],
    [0.555, -0.81],
    [0.55, -0.25],
    [0.48, 0.34],
    [0.29, 1.07],
    [0.18, 1.55],
    [0.13, 1.77],
    [0, 1.87],
  ]
  const body = new T.LatheGeometry(
    profile.map(([r, z]) => new T.Vector2(r, z)),
    48,
  )
  const fuselage = part(plane, body, enamel, 0, 0, 0)
  fuselage.rotation.x = Math.PI / 2
  fuselage.castShadow = true
  function ring(z, r1, r2, width, material) {
    part(plane, new T.CylinderGeometry(r2, r1, width, 48), material, 0, 0, z).rotation.x = Math.PI / 2
  }
  ring(-1.395, 0.47, 0.539, 0.31, ivory)
  ring(-1.185, 0.54, 0.542, 0.04, black)
  ring(0.89, 0.365, 0.32, 0.16, ivory)
  const fin = oval(plane, ivory, 0, 0.5, 1.49, 0.068, 0.62, 0.37)
  fin.rotation.x = 0.39
  fin.castShadow = true
  oval(plane, enamel, 0, 0.49, 1.51, 0.079, 0.43, 0.276).rotation.x = 0.39
  oval(plane, ivory, 0, 0.445, -0.29, 0.35, 0.19, 0.64)
  oval(
    plane,
    new T.MeshPhongMaterial({ color: 0x123766, specular: 0xc5efff, shininess: 14 }),
    0,
    0.465,
    -0.29,
    0.315,
    0.33,
    0.565,
  )
  oval(plane, paint(0x8cdfff), -0.179, 0.692, -0.32, 0.039, 0.038, 0.245).rotation.z = 0.76
  const prop = new T.Group()
  plane.add(prop)
  prop.position.z = -1.64
  for (let i = 0; i < 3; i++) {
    const blade = new T.Group()
    prop.add(blade)
    blade.rotation.z = (i * 2 * Math.PI) / 3
    oval(blade, black, 0, 0.52, 0, 0.097, 0.55, 0.035)
    oval(blade, yellow, 0, 0.96, 0, 0.062, 0.12, 0.036)
  }
  oval(prop, yellow, 0, 0, 0, 0.2, 0.2, 0.3)
  part(
    prop,
    new T.CircleGeometry(1.07, 48),
    new T.MeshBasicMaterial({
      color: 0xd6f4ff,
      transparent: true,
      opacity: 0.18,
      side: T.DoubleSide,
      depthWrite: false,
    }),
    0,
    0,
    0.01,
  )
  const streams = [trail(scene), trail(scene)]
  let clock = 0
  return {
    plane,
    repaint: (tint) => enamel.color.setHex(tint),
    update(dt, mode, status = '', stunt = false) {
      clock += dt
      const look = ribbon(status, stunt, mode, clock)
      if (dt) prop.rotation.z += dt * mode.propeller
      streams.forEach((draw, i) =>
        draw(plane.localToWorld(new T.Vector3(i ? 2.42 : -2.42, 0, 0.012)), dt, plane.visible, look, mode, enamel.color),
      )
    },
  }
}

export function balloon(scene) {
  const group = new T.Group()
  scene.add(group)
  const rope = paint(0x684034)
  const panels = [paint(0xf33841), paint(0xffebbb)]
  const profile = [
    [0.28, -1.34],
    [0.45, -1.1],
    [0.76, -0.72],
    [0.98, -0.29],
    [1, 0.15],
    [0.91, 0.54],
    [0.69, 0.81],
    [0.35, 0.97],
    [0, 1.03],
  ]
  for (let i = 0; i < 12; i++) {
    const g = new T.LatheGeometry(
      profile.map(([r, h]) => new T.Vector2(r, h)),
      8,
      (i * Math.PI) / 6,
      Math.PI / 6,
    )
    const p = g.attributes.position
    for (let j = 0; j < p.count; j++) {
      const r = 1 + 0.052 * Math.sin((Math.floor(j / profile.length) * Math.PI) / 8)
      p.setXYZ(j, r * p.getX(j), p.getY(j), r * p.getZ(j))
    }
    g.computeVertexNormals()
    part(group, g, panels[i % 2], 0, 0, 0)
  }
  part(group, new T.CylinderGeometry(0.29, 0.26, 0.1, 24), paint(gold), 0, -1.34, 0)
  for (const x of [-0.17, 0.17])
    for (const z of [-0.17, 0.17]) part(group, new T.CylinderGeometry(0.016, 0.016, 0.39, 6), rope, x, -1.54, z)
  part(group, new T.BoxGeometry(0.45, 0.32, 0.45), paint(0xb86729), 0, -1.87, 0)
  part(group, new T.BoxGeometry(0.49, 0.07, 0.49), rope, 0, -1.73, 0)
  group.scale.setScalar(1.49)
  const bits = new T.InstancedMesh(new T.BoxGeometry(0.13, 0.24, 0.03), paint(0xffffff), 75)
  bits.frustumCulled = false
  bits.visible = false
  scene.add(bits)
  const bit = new T.Object3D()
  let since = 0,
    origin
  const velocities = Array.from({ length: bits.count }, (_, i) => {
    bits.setColorAt(i, new T.Color([0xff5555, 0xffd543, 0xffffff, 0x23dbbf][i % 4]))
    return new T.Vector3(Math.random() - 0.5, Math.random() - 0.25, Math.random() - 0.5).multiplyScalar(9)
  })
  return {
    group,
    pop() {
      origin = group.position.clone()
      group.visible = false
      bits.visible = true
      since = 0
    },
    update(dt) {
      if (!bits.visible) return
      since += dt
      velocities.forEach((v, i) => {
        bit.position.copy(origin).addScaledVector(v, since)
        bit.position.y -= 6 * since ** 2
        bit.rotation.set(i + since * 3, i * 4 + since * 8, since * 6)
        bit.scale.setScalar(Math.max(0, 1 - (since / 1.6) ** 2))
        bit.updateMatrix()
        bits.setMatrixAt(i, bit.matrix)
      })
      bits.instanceMatrix.needsUpdate = true
      if (since > 1.6) bits.visible = false
    },
  }
}
