import * as T from 'three'
import { mapLabels } from './map-labels.js'

const { LAND, LAKES, PEAKS, GROUND, cities } = MAP_DATA
const rad = Math.PI / 180
const R = 154
const cruise = 13
const up = new T.Vector3(0, 1, 0)
const random = () => T.MathUtils.seededRandom()
const { sin, cos, abs, max } = Math
function spot(lat, lon) {
  const a = lat * rad,
    b = lon * rad
  return new T.Vector3(cos(a) * sin(b), sin(a), cos(a) * cos(b))
}

// Rasterize PeekPal’s outlines once. A small blur gives the coast a shallow shelf.
function coastline() {
  const canvas = document.createElement('canvas')
  canvas.width = 1440
  canvas.height = 720
  const c = canvas.getContext('2d')
  c.fillRect(0, 0, 1440, 720)
  for (const [shapes, paint] of [
    [LAND, 'white'],
    [LAKES, 'black'],
  ]) {
    c.fillStyle = paint
    for (const row of shapes) {
      for (const offset of [180, -180]) {
        c.beginPath()
        for (let i = 0; i < row.length; i += 2) c.lineTo((row[i] + offset) * 4, (90 - row[i + 1]) * 4)
        c.fill()
      }
    }
  }
  c.filter = 'blur(2px)'
  c.drawImage(canvas, 0, 0)
  const pixels = c.getImageData(0, 0, 1440, 720).data
  return (lat, lon) =>
    pixels[4 * (Math.min(719, Math.round((90 - lat) * 4)) * 1440 + (Math.round((lon + 180) * 4) % 1440))] / 255
}

function instance(root, geometry, paint, matrices) {
  const mesh = new T.InstancedMesh(geometry, paint, matrices.length)
  matrices.forEach((m, i) => mesh.setMatrixAt(i, m))
  root.add(mesh)
  return mesh
}

function terrain(root) {
  const coast = coastline()
  const peaks = PEAKS.map(([x, y, h, r]) => [spot(y, x), h, cos(r * rad)])
  const palette = {
    meadow: 0x8ccc56,
    jungle: 0x35ad67,
    sand: 0xffcf83,
    dry: 0xb2c66a,
    pine: 0x3caa65,
    beach: 0xffdf94,
    rock: 0x847a79,
    snow: 0xfeffff,
  }
  const globe = new T.SphereGeometry(1, 480, 240)
  const p = globe.attributes.position
  const trees = [],
    heights = [],
    colorHeights = [],
    tones = []
  const v = new T.Vector3(),
    object = new T.Object3D()
  for (let i = 0; i < p.count; i++) {
    v.fromBufferAttribute(p, i)
    const lat = Math.asin(v.y) / rad,
      lon = Math.atan2(v.x, v.z) / rad
    const land = coast(lat, lon)
    let h = (land - 0.45) * 3
    let surface = h
    let tone = 'beach'
    if (land > 0.45) {
      const noise = 0.45 * sin(v.x * 91) * cos(v.y * 109) + 0.28 * sin(v.z * 45) + random() * 0.51
      let peak = 0
      for (const [axis, size, edge] of peaks) {
        const dot = axis.dot(v)
        if (dot > edge) peak = max(peak, size * T.MathUtils.smoothstep(dot, edge, 1))
      }
      // Keep full relief for snow, rock and tree placement, as in earth.gd.
      const relief = h * peak * (0.75 + noise * 0.34)
      h *= 0.74 + noise * 0.44
      surface = h + relief * 0.75
      h += relief
      const ground = GROUND.find(([x, y, w, r]) => ((lon - x) / w) ** 2 + ((lat - y) / r) ** 2 < 1 + noise * 0.12)
      tone =
        h > 4.4 || abs(lat) > 69
          ? 'snow'
          : h > 3
            ? 'rock'
            : h < 0.64
              ? 'beach'
              : (ground?.[4] ?? (noise > 0.52 ? 'pine' : 'meadow'))
      if (lat > 13 && lat < 68 && abs(lon - 9) < 48 && h > 0.98 && h < 2.65 && tone !== 'sand' && random() < 0.33) {
        object.quaternion.setFromUnitVectors(up, v)
        object.scale.setScalar(0.5 + random() * 0.74)
        object.position.copy(v).multiplyScalar(R + surface + 0.52 * object.scale.x)
        object.updateMatrix()
        trees.push(object.matrix.clone())
      }
    }
    heights.push(surface)
    colorHeights.push(h)
    tones.push(tone)
    v.multiplyScalar(R + surface)
    p.setXYZ(i, v.x, v.y, v.z)
  }
  const faces = [],
    colors = [],
    color = new T.Color()
  const idx = globe.index.array
  for (let i = 0; i < idx.length; i += 3) {
    const a = idx[i],
      b = idx[i + 1],
      c = idx[i + 2]
    const hi = max(heights[a], heights[b], heights[c])
    if (hi < 0) continue
    const mid = (colorHeights[a] + colorHeights[b] + colorHeights[c]) / 3
    const kind = mid < 0.74 ? 'beach' : mid > 4.1 ? 'snow' : tones[a]
    color.setHex(palette[kind]).multiplyScalar(0.91 + random() * 0.17)
    for (const k of [a, b, c]) {
      faces.push(p.getX(k), p.getY(k), p.getZ(k))
      colors.push(color.r, color.g, color.b)
    }
  }
  const g = new T.BufferGeometry()
  g.setAttribute('position', new T.Float32BufferAttribute(faces, 3))
  g.setAttribute('color', new T.Float32BufferAttribute(colors, 3))
  g.computeVertexNormals()
  const land = new T.Mesh(g, new T.MeshLambertMaterial({ vertexColors: true }))
  land.receiveShadow = true
  root.add(land)
  const forest = instance(root, new T.ConeGeometry(0.45, 1.65, 7), new T.MeshLambertMaterial({ color: 0x117750 }), trees)
  forest.receiveShadow = true
  const ocean = new T.SphereGeometry(R, 240, 120)
  const seaColors = []
  for (let i = 0; i < ocean.attributes.position.count; i++) {
    v.fromBufferAttribute(ocean.attributes.position, i).normalize()
    const shore = coast(Math.asin(v.y) / rad, Math.atan2(v.x, v.z) / rad)
    color.setHex(0x0777c8).lerp(new T.Color(0x2de2dc), Math.min(1, shore * 2 + 0.1 + random() * 0.07))
    seaColors.push(color.r, color.g, color.b)
  }
  ocean.setAttribute('color', new T.Float32BufferAttribute(seaColors, 3))
  const water = new T.MeshPhongMaterial({ vertexColors: true, shininess: 32, specular: 0x9edffe })
  const time = { value: 0 }
  water.onBeforeCompile = (shader) => {
    shader.uniforms.clock = time
    shader.vertexShader =
      'varying vec3 surface;\n' +
      shader.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nsurface = position;')
    shader.fragmentShader =
      `varying vec3 surface;
      uniform float clock;
      // Port of plane/sea.gdshader. Keep each flash anchored to the globe,
      // widen it to a pixel nearby and fade it out before it can shimmer.
      float glints(vec3 q) {
        float pixel = length(fwidth(q));
        if (pixel >= 0.2) return 0.0;
        vec3 cell = floor(q);
        vec3 r = fract(sin(vec3(dot(cell, vec3(127.1, 311.7, 74.7)),
          dot(cell, vec3(269.5, 183.3, 246.1)), dot(cell, vec3(113.5, 271.9, 124.6)))) * 43758.5453);
        float size = 0.14 + pixel;
        float spot = 1.0 - smoothstep(0.0, size, distance(fract(q), 0.25 + 0.5 * r));
        float flash = max(sin(clock * (0.6 + r.x) + r.y * 6.2831853), 0.0);
        return spot * (0.14 / size) * pow(flash, 6.0) * (1.0 - smoothstep(0.08, 0.2, pixel));
      }
      ` +
      shader.fragmentShader
        .replace(
          '#include <color_fragment>',
          `#include <color_fragment>
          float swell = sin(surface.y*3.5+sin(surface.x*1.5)+clock) * sin(surface.x*1.6+surface.z*1.7-clock*.7);
          diffuseColor.rgb += vec3(.09,.18,.22)*smoothstep(.78,1.,swell);`,
        )
        .replace(
          '#include <opaque_fragment>',
          `// Reuse the sun contribution after shadow filtering so shaded water stays dark.
          float sun = reflectedLight.directDiffuse.b / max(diffuseColor.b, 0.001);
          outgoingLight += vec3(1.0, 0.95, 0.82) * 2.5 * smoothstep(0.1, 0.36, sun) * glints(normalize(surface) * 70.0);
          #include <opaque_fragment>`,
        )
  }
  const sea = new T.Mesh(ocean, water)
  sea.receiveShadow = true
  root.add(sea)
  return { time, ground: globe, ocean, heights }
}

function clouds(root, headlineMask) {
  const banks = []
  const profiles = []
  const puff = new T.Object3D()
  let low = 0
  for (let i = 0; i < 86; i++) {
    const dir = spot(10 + random() * 61, -38 + random() * 94)
    // Scale the desktop's 13–21 band to this globe's cruise height. Keep the seeded layout.
    const high = i % 7 === 0
    const level = random()
    let height = high ? 32 + level * 9 : 4.6 + level * 1.9
    if (!high && ++low % 4 === 0) height = cruise * (13 + level * 8) / 19
    const scale = (1.05 + random() * 1.25) * (high ? 1.45 : 1)
    puff.quaternion.setFromUnitVectors(up, dir)
    for (const [x, y, r] of [
      [-1.6, 0, 0.54],
      [-0.9, 0.17, 0.84],
      [0, 0.48, 1.1],
      [0.9, 0.16, 0.75],
      [1.54, 0, 0.49],
      [0.2, 0, 0.9],
    ]) {
      puff.position
        .set(x, y, random() - 0.5)
        .applyQuaternion(puff.quaternion)
        .multiplyScalar(scale)
        .addScaledVector(dir, R + height)
      puff.scale.set(1, 0.71, 1).multiplyScalar(r * scale)
      puff.updateMatrix()
      banks.push(puff.matrix.clone())
      profiles.push(y, 0.71 * r)
    }
  }
  const geometry = new T.SphereGeometry(1, 12, 8)
  geometry.setAttribute('profile', new T.InstancedBufferAttribute(new Float32Array(profiles), 2))
  const material = new T.MeshLambertMaterial({ color: 0xf5faff, emissive: 0x586c94, transparent: true })
  material.onBeforeCompile = (shader) => {
    shader.uniforms.headlineMask = { value: headlineMask }
    const varyings = 'varying float bankHeight; varying vec4 cloudClip;\n'
    shader.vertexShader =
      varyings + 'attribute vec2 profile;\n' +
      shader.vertexShader.replace(
        '#include <project_vertex>',
        `#include <project_vertex>
        cloudClip = gl_Position;
        bankHeight = profile.x + position.y * profile.y;`,
      )
    shader.fragmentShader =
      varyings + 'uniform sampler2D headlineMask;\n' +
      shader.fragmentShader.replace(
        '#include <opaque_fragment>',
        `// Half direct light, half continuous shading across the bank, as in Plane.
        #if NUM_DIR_LIGHTS > 0
          float facing = dot(normal, directionalLights[0].direction);
          float soft = .69 * mix(smoothstep(-.65, 1.23, bankHeight), smoothstep(-.55, 1., facing), .25);
          outgoingLight += .5 * (soft - max(facing, 0.)) * directionalLights[0].color * BRDF_Lambert(diffuseColor.rgb);
        #endif
        vec2 uv = .5 + .5 * cloudClip.xy / cloudClip.w;
        vec2 pixel = 1. / vec2(textureSize(headlineMask, 0));
        float ink = texture(headlineMask, uv).a;
        ink += texture(headlineMask, uv + vec2(pixel.x, 0.)).a;
        ink += texture(headlineMask, uv - vec2(pixel.x, 0.)).a;
        ink += texture(headlineMask, uv + vec2(0., pixel.y)).a;
        ink += texture(headlineMask, uv - vec2(0., pixel.y)).a;
        diffuseColor.a *= 1. - smoothstep(0., .9, ink);
        #include <opaque_fragment>`,
      )
  }
  instance(root, geometry, material, banks).castShadow = true
}

export function world(scene, headlineMask) {
  T.MathUtils.seededRandom(113)
  const globe = new T.Group()
  globe.position.y = -R - cruise
  scene.add(globe)
  const surface = terrain(globe)
  clouds(globe, headlineMask)
  // Orient a clockwise small circle around the Mediterranean under a fixed chase camera.
  const center = spot(39, 9),
    start = spot(40, -1.3)
  const back = new T.Vector3().crossVectors(center, start).normalize()
  const right = new T.Vector3().crossVectors(start, back)
  const initial = new T.Quaternion().setFromRotationMatrix(new T.Matrix4().makeBasis(right, start, back)).invert()
  const axis = center.applyQuaternion(initial)
  const places = cities.map(([name, lat, lon, major]) => ({ name, lat, lon, major, dir: spot(lat, lon) }))
  const countries = MAP_DATA.NAMES.map(([name, lon, lat, tall]) => ({ name, lat, lon, tall, dir: spot(lat, lon) }))
  const labels = mapLabels(globe, surface, countries, places, R)
  return (t, updateLocation, camera, viewport) => {
    surface.time.value = t
    globe.quaternion.setFromAxisAngle(axis, t * 0.061).multiply(initial)
    if (camera) labels(camera, viewport)
    if (!updateLocation) return
    const here = up.clone().applyQuaternion(globe.quaternion.clone().invert())
    const { name: city } = places.reduce((a, b) => (a.dir.dot(here) > b.dir.dot(here) ? a : b))
    const lat = Math.asin(here.y) / rad,
      lon = Math.atan2(here.x, here.z) / rad
    return {
      city,
      coords: abs(lat).toFixed(1) + (lat > 0 ? '° N' : '° S') + '  ' + abs(lon).toFixed(1) + (lon > 0 ? '° E' : '° W'),
    }
  }
}
