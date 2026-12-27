import * as T from 'three'

// Coordinates in the moving flight frame, where the route runs down -Z.
// The home camera is the unrotated chase view. Only it constrains the wall.
export const HOLD = 40,
  FAR = 150,
  HIGH = 11.8,
  PASS = 55
export function wallFit(home, width, height) {
  const tangent = Math.tan((home.fov * Math.PI) / 360)
  const depth = home.radius + HOLD * Math.cos(home.angle) - (HIGH - home.target) * Math.sin(home.angle)
  // A portrait viewport may be narrower than even a single Godot line.
  const scale = Math.min(1, (1.82 * depth * tangent * home.aspect) / width, (0.5 * depth * tangent) / height)
  return { scale, tangent, halfWidth: width * scale * 0.5, halfHeight: height * scale * 0.5 }
}
export function placeWall(position, home, fit, age, time, story = true) {
  const distance = HOLD + (story ? (FAR - HOLD) * Math.exp(-age) : 0)
  const c = Math.cos(home.angle),
    s = Math.sin(home.angle)
  const y = HIGH + 0.7 * Math.sin(time * 0.6)
  const depth = home.radius + distance * c - (y - home.target) * s
  const room = Math.max(0, depth * fit.tangent * home.aspect * 0.93 - fit.halfWidth)
  const top = depth * fit.tangent * home.ceiling - fit.halfHeight
  const excess = Math.max(0, (y - home.target) * c + distance * s - top)
  position.set(T.MathUtils.clamp(0.8 * Math.sin(time * 0.37), -room, room), y - excess * c, -distance - excess * s)
}

const face = new T.Object3D()
export function orientWall(group, camera, time, dt, first) {
  face.position.copy(group.position)
  face.lookAt(camera.position)
  face.rotateZ(0.025 * Math.sin(time * 0.45))
  group.quaternion.slerp(face.quaternion, first ? 1 : 1 - Math.exp(-6 * dt))
}
