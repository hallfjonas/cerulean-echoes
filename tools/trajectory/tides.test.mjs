import { test } from 'node:test'
import assert from 'node:assert/strict'
import { createTides, measure, stemNames, CC, LAYERS } from './tides.mjs'
import { replayOf } from './recording.mjs'
import { createWater } from './tides-water.mjs'

const fourOnTheFloor = (bars, extra = []) => {
  const notes = []
  for (let beat = 0; beat < bars * 4; beat++) {
    notes.push({ pos: beat, low: true, w: 1 })
    for (const sixteenth of extra) notes.push({ pos: beat + sixteenth / 4, low: false, w: 1 })
  }
  return notes
}
const silent = { ccs: {}, notes: [], spectrum: [], peak: 0, pos: 16 }

test('measure: silence is all zero, every layer stays in 0..1', () => {
  const quiet = measure(silent)
  for (const layer of LAYERS) assert.equal(quiet[layer.id], 0, layer.id)
  const loud = measure({ ccs: { [CC.tension]: 1, [CC.thin]: 1, [CC.brk]: 1 }, notes: fourOnTheFloor(4, [1, 2, 3]),
    spectrum: new Array(48).fill(1), peak: 1, pos: 16 })
  for (const layer of LAYERS) assert.ok(loud[layer.id] >= 0 && loud[layer.id] <= 1, layer.id)
})

test('measure: the Tension knob raises Tension, a louder master raises Energy', () => {
  assert.ok(measure({ ...silent, ccs: { [CC.tension]: 1 } }).tension > measure(silent).tension)
  assert.ok(measure({ ...silent, peak: 1 }).energy > measure({ ...silent, peak: 0.05 }).energy)
})

test('measure: a steady beat grooves, off-beat 16ths make it funky', () => {
  const straight = measure({ ...silent, notes: fourOnTheFloor(4, [2]) })
  const offbeat = measure({ ...silent, notes: fourOnTheFloor(4, [1, 3]) })
  assert.ok(straight.groove > 0.5, `groove ${straight.groove}`)
  assert.ok(offbeat.funk > straight.funk, `funk ${offbeat.funk} vs ${straight.funk}`)
  assert.ok(straight.drive > 0, 'kick notes drive')
})

test('createTides: follows the beat clock and notes, eases to its values, resets on stop', () => {
  let t = 0
  const tides = createTides({ now: () => t })
  tides.ingest('layout', { name: 'x', bpm: 120 })
  tides.ingest('host', { track: 'x' })
  tides.ingest('ccs', { [CC.tension]: 1 })
  for (let beat = 0; beat < 16; beat++) {
    t = beat / 2
    tides.ingest('beat', { bar: Math.floor(beat / 4), beat: beat % 4 })
    tides.ingest('notes', [['kick', 'kick', 0, 0.5, 0.8, 0.2, 0]])
    tides.read()
  }
  const frame = tides.read()
  assert.equal(frame.name, 'x')
  assert.ok(frame.values.tension > 0.4, `tension ${frame.values.tension}`)
  assert.ok(frame.values.drive > 0, 'drive from the kick')
  assert.ok(frame.history.length > 0)
  tides.ingest('host', { track: null })
  assert.equal(tides.read().pos, null)
})

test('replayOf: a recording replays its script, its take, or the take saved with it', () => {
  const takes = [{ name: '2026-11-28-220506-human', recordedAt: '2026-11-28T21:05:06.394Z' }]
  assert.equal(replayOf({ script: 'warehouse', startedAt: '2026-11-26T15:17:42Z' }, takes), 'warehouse')
  assert.equal(replayOf({ take: 'abc', startedAt: '2026-11-26T15:17:42Z' }, takes), 'takes/abc')
  assert.equal(replayOf({ startedAt: '2026-11-28T21:05:06.100Z' }, takes), 'takes/2026-11-28-220506-human')
  assert.equal(replayOf({ startedAt: '2026-11-28T22:00:00Z' }, takes), null)
})

test('stemNames: slots of a stem track get their column names from the layout tags', () => {
  const names = stemNames({ 16: 'Mode 1 — Foundation', 2: 'Mode 2 — Colour', '16:1': '1 Kick', '2:3': '3 Pad', '16:1.k1': 'x' })
  assert.deepEqual(names, { s1_1: 'Kick', s2_3: 'Pad' })
})

test('measure: without sound, Energy comes from the notes', () => {
  assert.ok(measure({ ...silent, notes: fourOnTheFloor(4, [1, 2, 3]) }).energy > 0.4)
})

const seeded = (seed = 1) => () => (seed = (seed * 16807) % 2147483647) / 2147483647
const allBands = v => ['funk', 'groove', 'drive', 'tension', 'energy']
  .map((id, i) => ({ id, v, centre: (i + 0.5) / 5, width: 0.2 }))
const play = (water, seconds, bands, fps = 60) => {
  let pos = 0
  for (let f = 0; f < seconds * fps; f++) { water.advance(1 / fps, bands, pos); pos += 2 / fps }
}

test('water: flat without a push, waves while the layers play, at rest again after they stop', () => {
  const water = createWater({ nx: 88, random: seeded() })
  play(water, 2, allBands(0))
  assert.equal(water.energy(), 0)
  play(water, 4, allBands(1))
  const playing = water.energy()
  assert.ok(playing > 0, 'the layers make waves')
  for (let f = 0; f < 12 * 60; f++) water.advance(1 / 60, [], null)
  assert.ok(water.energy() < playing * 0.01, `at rest: ${water.energy()} vs ${playing}`)
})

test('water: moves at about the same speed at any frame rate', () => {
  const at30 = createWater({ nx: 88, random: seeded(7) }), at60 = createWater({ nx: 88, random: seeded(7) })
  play(at30, 3, allBands(0.8), 30)
  play(at60, 3, allBands(0.8), 60)
  assert.ok(Math.abs(at30.energy() - at60.energy()) < at60.energy() * 0.25)
})

const roughness = water => {
  let sum = 0, count = 0
  for (let z = 0.05; z < 0.95; z += 0.05) for (let x = 0.05; x < 0.95; x += 0.02) {
    const [hx, hz] = water.slope(x, z)
    sum += Math.hypot(hx, hz); count++
  }
  return sum / count
}

test('water: Damping sets how soon it rests, Viscosity rounds the waves off and stays stable', () => {
  const settle = seconds => {
    const water = createWater({ nx: 88, random: seeded(3) })
    water.setDamping(seconds)
    play(water, 4, allBands(1))
    const playing = water.energy()
    let frames = 0
    while (water.energy() > playing * 0.01 && frames < 60 * 60) { water.advance(1 / 60, [], null); frames++ }
    return frames / 60
  }
  assert.ok(settle(2) < settle(10), 'less damping time, sooner at rest')
  const thin = createWater({ nx: 88, random: seeded(5) }), thick = createWater({ nx: 88, random: seeded(5) })
  thick.setViscosity(1)
  play(thin, 4, allBands(1))
  play(thick, 4, allBands(1))
  assert.ok(Number.isFinite(thick.energy()), 'stable at full viscosity')
  assert.ok(roughness(thick) < roughness(thin), `thick ${roughness(thick)} vs thin ${roughness(thin)}`)
})
