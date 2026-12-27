// New sounds for pattern feedback (docs/features/pattern-feedback.md), without files, network or DOM. A sound is a setting of the
// Sample Designer's machine (sc/lab/samples/machine.scd) in one of its two set-ups, never code:
//   sound    { <block id>: { type, <knob>: 0..1, …, level: 0..1 }, … }   level 0 = the block is off; an osc's tune is in semitones
// The blocks and knobs are those of sc/lab/samples/blocks.json (the test compares them).
const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v))
const round = v => Math.round(v * 100) / 100

export const KINDS = {
  osc: { knobs: ['tune', 'fold', 'detune'], types: ['Saw', 'Square', 'Triangle', 'Sine'] },
  tone: { knobs: ['pitch', 'bend', 'bendTime'], types: ['Sine', 'Triangle', 'Square', 'Saw'] },
  noise: { knobs: ['colour', 'decay', 'width'], types: ['White', 'Pink', 'Metal'] },
  click: { knobs: ['tone', 'length', 'repeat'], types: ['Pulse', 'Noise'] },
  filter: { knobs: ['cutoff', 'resonance', 'envAmount'], types: ['Low-pass', 'High-pass', 'Band-pass'] },
  env: { knobs: ['attack', 'decay', 'sustain'], types: ['One-shot', 'Gate'] },
  lfo: { knobs: ['rate', 'pitch', 'cutoff'], types: ['Sine', 'Triangle', 'Square', 'Random', 'Envelope'] },
  chorus: { knobs: ['rate', 'depth', 'width'], types: ['Chorus', 'Flanger'] },
  drive: { knobs: ['amount', 'tone', 'bias'], types: ['Soft', 'Fold', 'Crush'] }
}
export const SETUPS = {
  synth: { osc1: 'osc', osc2: 'osc', filter: 'filter', env: 'env', lfo: 'lfo', chorus: 'chorus', drive: 'drive' },
  drum: { tone: 'tone', noise: 'noise', click: 'click', env: 'env', filter: 'filter', drive: 'drive' }
}
const SOURCES = ['osc', 'tone', 'noise', 'click']
// intervals that stay in tune with any chord: octaves and the fifth
const TUNES = [-24, -12, 0, 7, 12, 19, 24]
// what a knob may do in a stem: the filter and the envelope are always on (Brightness moves the filter), nothing drifts out of
// tune, no note swells for longer than it lasts or rings into the next bar
const LIMITS = {
  filter: { level: [1, 1], cutoff: [0.2, 1], resonance: [0, 0.75] },
  env: { level: [0.9, 0.9], attack: [0, 0.5], decay: [0.2, 0.8] },
  lfo: { pitch: [0, 0.2] },
  drive: { amount: [0, 0.8] }
}
const lowest = { bass: 0, tops: 0.45 }   // the drum's Tone stays above the kick

// what the model sent, held to the machine; null when there is no sound in it
export const cleanSound = (raw, { setup, column }) => {
  if (!raw || typeof raw !== 'object') return null
  const blocks = SETUPS[setup], sound = {}
  for (const [id, kind] of Object.entries(blocks)) {
    const { knobs, types } = KINDS[kind], from = raw[id] ?? {}, limit = LIMITS[kind] ?? {}
    const value = key => round(clamp(Number(from[key]) || 0, ...limit[key] ?? [0, 1]))
    sound[id] = { type: types.includes(from.type) ? from.type : types[0], ...Object.fromEntries(knobs.map(key => [key, value(key)])), level: value('level') }
    if (sound[id].level < 0.05) sound[id].level = 0
    if (kind === 'osc') sound[id].tune = TUNES.reduce((best, n) => Math.abs(n - (Number(from.tune) || 0)) < Math.abs(best - (Number(from.tune) || 0)) ? n : best)
    if (kind === 'tone') sound[id].pitch = Math.max(sound[id].pitch, lowest[column] ?? 0)
  }
  const sources = Object.keys(blocks).filter(id => SOURCES.includes(blocks[id])), loudest = sources.reduce((a, b) => sound[b].level > sound[a].level ? b : a)
  if (!sound[loudest].level) return null
  sound[loudest].level = Math.max(sound[loudest].level, 0.5)
  if (setup === 'synth') {
    // one oscillator is on the note or above it, else a bass is only felt
    const on = sources.filter(id => sound[id].level)
    if (on.every(id => sound[id].tune < 0)) sound[loudest].tune = 0
  }
  // a bass without its low end is no bass
  if (column === 'bass') sound.filter.type = 'Low-pass'
  return sound
}

// the machine's parameters (sc/lib/feedback-sounds.scd)
const param = (id, key) => id + key[0].toUpperCase() + key.slice(1)
export const soundParams = (sound, setup) => Object.fromEntries(Object.entries(SETUPS[setup]).flatMap(([id, kind]) => {
  const block = sound[id]
  return [...KINDS[kind].knobs.map(key => [param(id, key), kind === 'osc' && key === 'tune' ? Math.round((0.5 + block.tune / 48) * 1e4) / 1e4 : block[key]]),
    [param(id, 'level'), block.level], [param(id, 'on'), block.level > 0 ? 1 : 0], [param(id, 'type'), KINDS[kind].types.indexOf(block.type)]]
}))

const kindOf = id => SETUPS.synth[id] ?? SETUPS.drum[id]
// every setting, for the model's history
export const describeSound = sound => Object.entries(sound).filter(([, block]) => block.level).map(([id, block]) =>
  `${id} ${block.type} ${[...KINDS[kindOf(id)].knobs, ...['filter', 'env'].includes(id) ? [] : ['level']].map(key => `${key} ${block[key]}`).join(' ')}`).join('; ')
// one line for a card: "Saw + Square −12, low-pass, soft drive"
export const soundLine = sound => {
  const on = Object.entries(sound).filter(([, block]) => block.level), of = (...kinds) => on.filter(([id]) => kinds.includes(kindOf(id)))
  const tuned = tune => tune ? ` ${tune > 0 ? '+' : '−'}${Math.abs(tune)}` : ''
  const name = ([id, block]) => ({ osc: () => block.type + tuned(block.tune), tone: () => `${block.type} drum`, noise: () => `${block.type} noise`, click: () => 'Click' })[kindOf(id)]()
  return [of(...SOURCES).map(name).join(' + '), sound.filter.type.toLowerCase(), ...of('drive', 'chorus').map(([id, block]) => id === 'drive' ? `${block.type.toLowerCase()} drive` : block.type.toLowerCase()),
    ...of('lfo').map(() => 'LFO')].join(', ')
}

export const soundSchema = setup => {
  const block = kind => ({ type: 'object', additionalProperties: false, required: ['type', ...KINDS[kind].knobs, 'level'], properties: { type: { type: 'string', enum: KINDS[kind].types },
    ...Object.fromEntries([...KINDS[kind].knobs, 'level'].map(key => [key, { type: 'number' }])) } })
  const blocks = SETUPS[setup]
  return { type: 'object', additionalProperties: false, required: Object.keys(blocks), properties: Object.fromEntries(Object.entries(blocks).map(([id, kind]) => [id, block(kind)])) }
}

// --- the column's knobs: where they belong when a new sound plays ---
const KNOB_LIMITS = { space: 0.7, echo: 0.6, complexity: 1 }
// only the column's own knobs; what the model left out is left out (then the knob stays where it starts)
export const cleanKnobs = (raw, { jobs = [] }) => Object.fromEntries(jobs.filter(job => Number.isFinite(raw?.[job])).map(job => [job, round(clamp(raw[job], 0, KNOB_LIMITS[job]))]))
export const describeKnobs = knobs => Object.entries(knobs).map(([job, v]) => `${job} ${round(v)}`).join(', ')
export const knobsSchema = ({ jobs = [] }) => ({ type: 'object', additionalProperties: false, required: jobs, properties: Object.fromEntries(jobs.map(job => [job, { type: 'number' }])) })
const KNOB_MANUAL = {
  space: 'space: reverb, 0 dry to 0.7 far away; short dry hits often need 0.15 to 0.4, long or washy ones less',
  echo: 'echo: 0 none to 0.6; sparse and short stems gain from 0.15 to 0.4, busy ones and basses need little or none',
  complexity: 'complexity: which of its hits play, the ones with from up to this value'
}
export const knobsManual = ({ jobs = [], complexity }) => jobs.length ? `\n\nknobs: where the column's knobs stand, 0 to 1, when this stem sounds its best. They are set when the musician presses its pad.\n`
  + jobs.map(job => `- ${KNOB_MANUAL[job]}${job === 'complexity' ? `; usually ${complexity}` : ''}`).join('\n') + '\nThe player sets Brightness itself, by measuring the sound.' : ''

const MANUAL = {
  osc: 'an oscillator on the played note. tune in semitones: -24, -12, 0, 7, 12, 19 or 24. fold: clean to many overtones. detune: 0 to 30 cents between two voices',
  tone: 'a drum oscillator with a pitch of its own: 25 Hz x 64^pitch (0.5 = 200 Hz, 0.7 = 460 Hz, 0.9 = 1 kHz). bend: a pitch drop at the start, 48 semitones x bend, lasting 5 ms x 80^bendTime',
  noise: 'noise through a band-pass at 100 Hz x 120^colour (0.8 = 4.6 kHz, 0.95 = 9.4 kHz), its own decay 5 ms x 200^decay, width from narrow and pitched to airy. Metal = six square waves as in a drum machine\'s hats',
  click: 'a short burst at the start, tone dull to bright, length 0.5 to 20 ms, repeat 0 to 1 = one to four bursts as in a clap',
  filter: 'always on. Cutoff 30 Hz x 600^cutoff (0.35 = 280 Hz, 0.5 = 730 Hz, 0.75 = 3.6 kHz). resonance. envAmount: opens with each note by up to 6 octaves x envAmount',
  env: 'the volume of each note. attack 1 ms x 2000^attack, decay 10 ms x 400^decay (0.35 = 80 ms, 0.5 = 200 ms, 0.7 = 660 ms), sustain. One-shot falls by itself, Gate holds as long as the hit\'s len',
  lfo: 'moves the filter (cutoff, up to 4 octaves) or the pitch, at 0.1 Hz x 200^rate; level = its depth. Envelope = one fall per note',
  chorus: 'widens; level = mix',
  drive: 'amount, tone (dark to bright), bias; level = mix. Soft warms, Fold and Crush are harsh'
}
export const soundManual = ({ setup, column }) => {
  const kinds = Object.entries(SETUPS[setup]), ids = kind => kinds.filter(([, k]) => k === kind).map(([id]) => id).join(', ')
  return `Each stem has a sound of its own, played by this machine: ${kinds.map(([id]) => id).join(', ')}, in this order. Every knob runs from 0 to 1. A block with level 0 is off, so leave out what the sound does not need.\n`
    + [...new Set(kinds.map(([, kind]) => kind))].map(kind => `- ${ids(kind)}: ${MANUAL[kind]}. Types: ${KINDS[kind].types.join(', ')}.`).join('\n')
    + `\nThe player makes all sounds equally loud, so do not try to win by level. A 16th lasts about 110 ms: a slow attack needs long hits.`
    + (column === 'bass' ? ' Keep the filter low-pass, and at least one oscillator at tune 0.' : '')
    + ' The name says what the stem is.'
}
