// The water of the Tides page: a damped wave equation on a height field (DOM-free, tides-ui.mjs draws it). Each layer
// pushes its own band of depth, the waves spread from there into the whole body, and the damping brings the water
// slowly to rest when nothing pushes it. Coordinates: x across (world units, the front row sees 0..1), z depth 0
// (front) .. 1 (horizon). docs/features/tides.md
const TAU = 2 * Math.PI
export const STEP = 1 / 100
// wave speed² in cells per step: below the grid's limit (0.5) so viscosity up to 0.25 - SPEED / 2 stays stable
const EDGE = 12, EASE = 1.2, SPEED = 0.35, MAX_VISCOSITY = 0.07

export const createWater = ({ far = 2.2, perspective = 1.2, nx = 264, random = Math.random } = {}) => {
  const nz = Math.round(nx * perspective / far), size = nx * nz, left = 0.5 - far / 2
  let cur = new Float32Array(size), prev = new Float32Array(size), next = new Float32Array(size)
  const edges = new Float32Array(size)
  for (let k = 0; k < nz; k++) for (let i = 0; i < nx; i++) {
    const edge = Math.min(i, nx - 1 - i, nz - 1 - k)
    edges[k * nx + i] = edge >= EDGE ? 1 : 0.9 + 0.1 * edge / EDGE
  }
  let damping = 1, viscosity = 0
  // seconds until a wave left alone has shrunk to 1 %
  const setDamping = seconds => { damping = Math.exp(Math.log(0.01) * STEP / seconds) }
  // 0 = water, 1 = thick: the velocity diffuses, so small ripples die first and the waves round off
  const setViscosity = amount => { viscosity = MAX_VISCOSITY * Math.min(1, Math.max(0, amount)) }
  setDamping(7)
  const gx = x => (x - left) / far * (nx - 1), gz = z => z * (nz - 1)
  const amps = {}, particles = []
  let phaseTension = 0, lastSixteenth = null, carry = 0

  const bump = (x, z, radius, amp) => {
    const ci = gx(x), ck = gz(z), r = radius / far * (nx - 1), reach = Math.ceil(r * 2.5)
    for (let k = Math.max(1, Math.round(ck) - reach); k <= Math.min(nz - 2, Math.round(ck) + reach); k++)
      for (let i = Math.max(1, Math.round(ci) - reach); i <= Math.min(nx - 2, Math.round(ci) + reach); i++) {
        const h = amp * Math.exp(-(((i - ci) ** 2 + (k - ck) ** 2) / (r * r)))
        cur[k * nx + i] += h; prev[k * nx + i] += h
      }
  }
  const line = (z, width, amp) => {
    const ck = gz(z), r = width * (nz - 1), reach = Math.ceil(r * 2.5)
    for (let k = Math.max(1, Math.round(ck) - reach); k <= Math.min(nz - 2, Math.round(ck) + reach); k++) {
      const h = amp * Math.exp(-(((k - ck) / r) ** 2))
      for (let i = 1; i < nx - 1; i++) { cur[k * nx + i] += h; prev[k * nx + i] += h }
    }
  }
  const visibleX = z => 0.5 + (random() - 0.5) * (1 + perspective * z) * 0.9

  // one 16th of the beat clock: the layers that hit on the beat or on the off-beats
  const sixteenth = (n, bands) => {
    for (const band of bands) {
      const a = amps[band.id] ?? 0
      if (a < 0.01) continue
      const z = () => band.centre + (random() - 0.5) * band.width * 0.8
      if (band.id === 'energy' && n % 4 === 0)
        for (let j = 0; j < 3; j++) bump(visibleX(band.centre), z(), 0.07, 0.35 * a)
      if (band.id === 'drive' && n % 4 === 0) line(Math.min(1, band.centre + band.width / 2), 0.012, 0.3 * a)
      if (band.id === 'funk' && n % 2 === 1 && random() < 0.85 * a) {
        const x = visibleX(band.centre), at = z()
        bump(x, at, 0.012, 0.9 * a)
        for (let j = 0; j < 3; j++) particles.push({ x: x + (random() - 0.5) * 0.02, z: at, y: 0,
          vy: (0.25 + 0.35 * random()) * (0.5 + a), vx: (random() - 0.5) * 0.12 })
      }
    }
  }

  const step = (bands, pos) => {
    const ease = 1 - Math.exp(-STEP / EASE)
    for (const band of bands) amps[band.id] = (amps[band.id] ?? 0) + (band.v - (amps[band.id] ?? 0)) * ease
    for (const id of Object.keys(amps)) if (!bands.some(band => band.id === id)) amps[id] *= Math.exp(-STEP / EASE)
    if (pos === null) lastSixteenth = null
    else {
      const now = Math.floor(pos * 4)
      if (lastSixteenth !== null && now > lastSixteenth && now - lastSixteenth <= 4)
        for (let n = lastSixteenth + 1; n <= now; n++) sixteenth(n, bands)
      if (lastSixteenth === null || now > lastSixteenth || lastSixteenth - now > 4) lastSixteenth = now
    }
    const tension = bands.find(band => band.id === 'tension'), groove = bands.find(band => band.id === 'groove')
    const at = amps.tension ?? 0, ag = amps.groove ?? 0
    phaseTension += TAU * (0.6 + 2.4 * at) * STEP
    const swing = pos === null ? 0 : grooveSwing(pos, ag)
    for (let k = 1; k < nz - 1; k++) {
      const z = k / (nz - 1)
      const wt = tension && at > 0.01
        ? at * 0.0016 * Math.exp(-(((z - tension.centre) / (tension.width * 0.5)) ** 2)) : 0
      const wg = groove && ag > 0.01 && pos !== null
        ? ag * 0.0012 * Math.exp(-(((z - groove.centre) / (groove.width * 0.5)) ** 2)) : 0
      if (!wt && !wg) continue
      const st = Math.sin(phaseTension), kt = 3 + 9 * at
      for (let i = 1; i < nx - 1; i++) {
        const x = left + i / (nx - 1) * far
        cur[k * nx + i] += wt * Math.sin(TAU * kt * x) * st + wg * Math.sin(TAU * (1.1 * x - swing))
      }
    }
    for (let k = 1; k < nz - 1; k++) for (let i = 1; i < nx - 1; i++) {
      const j = k * nx + i, around = cur[j - 1] + cur[j + 1] + cur[j - nx] + cur[j + nx]
      const flow = viscosity && viscosity * (around - 4 * cur[j]
        - (prev[j - 1] + prev[j + 1] + prev[j - nx] + prev[j + nx] - 4 * prev[j]))
      next[j] = (2 * cur[j] - prev[j] + SPEED * (around - 4 * cur[j]) + flow) * damping * edges[j]
    }
    const old = prev; prev = cur; cur = next; next = old
    for (const p of particles) { p.vy -= 2.2 * STEP; p.y += p.vy * STEP; p.x += p.vx * STEP }
    for (let j = particles.length - 1; j >= 0; j--) if (particles[j].y < 0) particles.splice(j, 1)
  }

  // advance by `seconds` in fixed steps, so the water moves at the same speed at any frame rate
  const advance = (seconds, bands, pos) => {
    carry = Math.min(carry + seconds, STEP * 8)
    while (carry >= STEP) { step(bands, pos); carry -= STEP }
  }

  const height = (x, z) => {
    const fi = Math.min(nx - 1.001, Math.max(0, gx(x))), fk = Math.min(nz - 1.001, Math.max(0, gz(z)))
    const i = Math.floor(fi), k = Math.floor(fk), u = fi - i, v = fk - k, j = k * nx + i
    return (cur[j] * (1 - u) + cur[j + 1] * u) * (1 - v) + (cur[j + nx] * (1 - u) + cur[j + nx + 1] * u) * v
  }
  const cell = far / (nx - 1)
  const slope = (x, z) => [(height(x + cell, z) - height(x - cell, z)) / (2 * cell),
    (height(x, z + 1 / (nz - 1)) - height(x, z - 1 / (nz - 1))) / (2 * cell)]
  const energy = () => cur.reduce((sum, h) => sum + h * h, 0) / size

  return { advance, height, slope, energy, particles, setDamping, setViscosity }
}

// the groove swell's phase: one sway per two beats, the off-beat half delayed by the swing
const grooveSwing = (pos, v) => {
  const sw = 0.5 + 0.17 * v, u = ((pos % 1) + 1) % 1
  return (Math.floor(pos) + (u < sw ? 0.5 * u / sw : 0.5 + 0.5 * (u - sw) / (1 - sw))) / 2
}
