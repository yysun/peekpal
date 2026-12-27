// Compose the formation in the default chase view. Convert screen positions
// back to 3D once on resize, so orbit, zoom and stunts still move freely.
export function layout(width, height, top, bottom) {
  const aspect = width / height
  const spread = Math.min(1, aspect / 1.45)
  const narrow = Math.max(0, Math.min(1, (1.35 - aspect) / 0.85))
  const fov = 64
  const field = 2 * Math.tan((fov * Math.PI) / 360)
  const radius = 9.8 / Math.min(1, Math.sqrt(spread), aspect * 1.4)
  const angle = Math.atan2(2.4, 23.2)
  const cos = Math.cos(angle),
    sin = Math.sin(angle)
  const first = Math.max(0.385, top / height + 0.065)
  const lead = Math.min(0.62 - narrow * 0.045, bottom / height - 0.14)
  const offset = (lead - 0.5) * field
  const target = (radius * offset) / (cos - sin * offset)
  const positions = [[0, 0, 0]]
  function wing(x, y, distance) {
    const depth = radius + distance
    const up = (0.5 - y) * field * depth
    positions.push([
      x * Math.min(aspect, 1.65) * field * depth,
      target - distance * sin + up * cos,
      -distance * cos - up * sin,
    ])
  }
  for (const [x, fraction, depth] of [
    [0.213, 0.59, 6.8],
    [0.355, 0.23, 14],
    [0.157, 0.09, 21],
  ]) {
    const y = first + (lead - first) * fraction
    for (const side of [-1, 1]) wing(side * x, y, depth)
  }
  wing(0, first + (lead - first) * 0.35, 26)
  return {
    ceiling: Math.min(0.77, 1 - (2 * (top + 8)) / height),
    aspect,
    spread,
    fov,
    radius,
    angle,
    target,
    positions,
    wingScale: 1 + (spread - 1) * 0.65,
  }
}
