import * as T from 'three'
import { contours } from 'd3-contour'

// Trace the browser's shaped glyphs (including fallback fonts) on the device.
// Nothing is drawn as a sprite. The contours form the caps and walls of a mesh.
const em = 56
let brush
function context(weight = 800) {
  if (!brush) {
    const paper = document.createElement('canvas')
    paper.width = 2048
    paper.height = em * 2
    brush = paper.getContext('2d', { willReadFrequently: true })
    brush.fillStyle = 'white'
  }
  brush.font = weight + ' ' + em + 'px "Avenir Next","Helvetica Neue",Nunito,system-ui,sans-serif'
  return brush
}
export function measure(text, weight) {
  return context(weight).measureText(text).width / em
}

function simplify(points) {
  // Discard sub-pixel deviations along otherwise straight edges.
  const path = []
  function segment(a, b) {
    const [x, y] = points[a],
      dx = points[b][0] - x,
      dy = points[b][1] - y
    let best = 0.32 * Math.hypot(dx, dy),
      cut
    for (let i = a + 1; i < b; i++) {
      const distance = Math.abs((points[i][0] - x) * dy - (points[i][1] - y) * dx)
      if (distance > best) {
        best = distance
        cut = i
      }
    }
    if (cut !== undefined) {
      segment(a, cut)
      segment(cut, b)
    } else path.push(new T.Vector2((x - 8) / em, 1 - y / em))
  }
  const end = points.length - 1,
    mid = Math.floor(end / 2)
  segment(0, mid)
  segment(mid, end)
  return path
}

export function solid(letters, face = 0xfff5dc, edge = 0x191f4d, weight = 800, rim = false) {
  const ctx = context(weight)
  const width = measure(letters, weight)
  const w = Math.min(ctx.canvas.width, Math.ceil(width * em) + 24),
    h = ctx.canvas.height
  ctx.clearRect(0, 0, w, h)
  ctx.fillText(letters, 8, em)
  const pixels = ctx.getImageData(0, 0, w, h).data
  const alpha = new Uint8Array(w * h)
  for (let i = 0; i < alpha.length; i++) alpha[i] = pixels[i * 4 + 3]
  const shapes = []
  for (const [outside, ...holes] of contours().size([w, h]).contour(alpha, 127.5).coordinates) {
    const ring = simplify(outside)
    if (ring.length < 3) continue
    const shape = new T.Shape(ring)
    for (const hole of holes) {
      const inner = simplify(hole)
      if (inner.length >= 3) shape.holes.push(new T.Path(inner))
    }
    shapes.push(shape)
  }
  // A narrow dark bevel keeps the small Git figures legible against snow and clouds.
  const geo = new T.ExtrudeGeometry(shapes, {
    depth: 0.3, bevelEnabled: rim, bevelSize: 0.052, bevelThickness: 0.08, bevelSegments: 1,
  })
  geo.translate(-width / 2, -0.34, -0.15)
  const material = new T.ShaderMaterial({
    uniforms: {
      face: { value: new T.Color(face) },
      edge: { value: new T.Color(edge) },
      beam: { value: -100 },
      fade: { value: 1 },
    },
    vertexShader: `
      varying float front,along,back;
      void main(){
        vec3 p=position;
        front=step(.8,normal.z);
        back=.5-p.z/.30;

        along=p.x-p.y*.5;
        gl_Position=projectionMatrix*modelViewMatrix*vec4(p,1.);
      }`,
    fragmentShader: `
      varying float front,along,back;
      uniform vec3 face,edge;
      uniform float beam,fade;
      void main(){
        if(fract(52.9829189*fract(dot(floor(gl_FragCoord.xy),vec2(.06711056,.00583715))))>=fade)discard;
        vec3 c=mix(edge,face,front);
        float d=along-beam;
        c=mix(c,vec3(1.15,.58,.04)*mix(.7,1.,front),.95*exp(-d*d/.34));
        c=mix(c,vec3(1.,.97,.88)*mix(.9,1.3,front),exp(-d*d/.018));
        gl_FragColor=vec4(c,1.);
        #include <colorspace_fragment>
      }`,
  })
  const mesh = new T.Mesh(geo, material)
  mesh.userData.width = width
  return mesh
}

export function clear(group) {
  group.traverse((node) => {
    if (node.isMesh) {
      node.geometry.dispose()
      node.material.dispose()
    }
  })
  group.clear()
}

export function pop(age) {
  const t = T.MathUtils.clamp(age / 0.55, 0, 1) - 1
  return Math.max(0.001, 1 + 2.70158 * t * t * t + 1.70158 * t * t)
}
