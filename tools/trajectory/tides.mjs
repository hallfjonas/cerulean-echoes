// Track Tides: five layers of what SuperCollider plays now (Tension, Energy, Drive, Groove, Funk), each 0..1, made from
// the messages of /sc/events (sc-link.mjs): the controls (ccs, cc), the notes, the beat clock, the master spectrum and
// level, the state's head line. DOM-free; tides-ui.mjs draws them (docs/features/tides.md).
export const CC = { fog: 20, thin: 28, tension: 36, master: 12, chapter: 44, brk: 52 }

export const LAYERS = [
  { id: 'tension', name: 'Tension', def: 'expectation of a change',
    formula: '0.55·Tension knob + 0.25·Thin knob + 0.2·Break on',
    water: 'The surface is drawn up and held: a standing wave shivers faster and finer; it falls when the tension goes.' },
  { id: 'energy', name: 'Energy', def: 'how hard it hits',
    formula: '0.6·master peak (−36..0 dB) + 0.4·mean of the spectrum; without sound (muted): notes per bar / 32',
    water: 'Wave height, and every beat lands as an impact that dies away within the beat.' },
  { id: 'drive', name: 'Drive', def: 'forward push of kick and bass',
    formula: '0.5·kick and bass notes per beat / 3 + 0.5·spectrum 20-135 Hz',
    water: 'A current: every beat sends a hump of water running; taller humps run faster and are narrower.' },
  { id: 'groove', name: 'Groove', def: 'how the rhythm locks and sways',
    formula: '0.6·how alike the last two bars are + 0.4·16th slots used / 8',
    water: 'One swell that sways with the bar, swung; when the rhythm loosens it breaks into unrelated ripples.' },
  { id: 'funk', name: 'Funk', def: 'off-beat looseness, syncopation',
    formula: '1.6·share of notes on the off-beat 16ths × how busy the bar is',
    water: 'Splashes and droplets on the off-beat 16ths, never on the beat.' },
]

const LOW = /(kick|bd|bass|sub)/i

// a stem track's stems are named by slot (s1_3 = Mode 1, column 3); the layout's tags name them: "16" = "Mode 1 —
// Foundation" (the mode's channel), "16:3" = "3 Hats"
export const stemNames = tags => {
  const names = {}, modeOf = {}
  for (const [key, text] of Object.entries(tags ?? {})) {
    const mode = /^\d+$/.test(key) && /Mode (\d)/.exec(text)
    if (mode) modeOf[key] = mode[1]
  }
  for (const [key, text] of Object.entries(tags ?? {})) {
    const slot = /^(\d+):(\d)$/.exec(key)
    if (slot && modeOf[slot[1]]) names[`s${modeOf[slot[1]]}_${slot[2]}`] = String(text).replace(/^\d+\s+/, '')
  }
  return names
}
const clamp = v => Math.min(1, Math.max(0, Number.isFinite(v) ? v : 0))
const mean = values => values.length ? values.reduce((a, b) => a + b, 0) / values.length : 0
const TAU = { tension: 0.5, energy: 0.2, drive: 0.35, groove: 0.8, funk: 0.6 }
const HISTORY_EVERY = 0.5
const HISTORY_KEEP = 240
const NOTES_BEATS = 8

// a 16-slot histogram of one bar of notes (weight = level), for the bar starting at beat `from`
const barSlots = (notes, from) => {
  const slots = new Array(16).fill(0)
  for (const note of notes) if (note.pos >= from && note.pos < from + 4) slots[Math.floor((note.pos - from) * 4) % 16] += note.w
  return slots
}
const cosine = (a, b) => {
  const dot = a.reduce((sum, v, i) => sum + v * b[i], 0)
  const norm = Math.sqrt(a.reduce((s, v) => s + v * v, 0) * b.reduce((s, v) => s + v * v, 0))
  return norm ? dot / norm : 0
}

// the raw layers at beat position `pos` (no smoothing); exported for the tests
export const measure = ({ ccs, notes, spectrum, peak, pos }) => {
  const cc = n => clamp(ccs[n] ?? 0)
  const recent = notes.filter(note => note.pos > pos - 4 && note.pos <= pos)
  const low = recent.filter(note => note.low)
  const lowBand = mean((spectrum ?? []).slice(0, 14))
  const bar = Math.floor(pos / 4) * 4
  const last = barSlots(notes, bar - 4), before = barSlots(notes, bar - 8)
  const busy = recent.reduce((sum, note) => sum + note.w, 0)
  const audio = clamp(0.6 * clamp(1 + 20 * Math.log10(Math.max(peak, 1e-6)) / 36) + 0.4 * mean(spectrum ?? []))
  const offBeat = recent.filter(note => Math.round(note.pos * 4) % 2 === 1).reduce((sum, note) => sum + note.w, 0)
  return {
    tension: clamp(0.55 * cc(CC.tension) + 0.25 * cc(CC.thin) + 0.2 * (cc(CC.brk) > 0.5 ? 1 : 0)),
    energy: audio > 0 ? audio : clamp(busy / 32),
    drive: clamp(0.5 * Math.min(1, low.length / 4 / 3) + 0.5 * lowBand),
    groove: clamp(0.6 * cosine(last, before) + 0.4 * Math.min(1, last.filter(v => v > 0).length / 8)),
    funk: clamp(1.6 * (busy ? offBeat / busy : 0) * Math.min(1, busy / 4)),
  }
}

export const createTides = ({ now = () => performance.now() / 1000 } = {}) => {
  let bpm = 120, clock = null, ccs = {}, spectrum = [], peak = 0, name = '', head = [], playing = false
  let notes = [], lastAt = now(), historyAt = 0, names = {}
  const peaks = new Map(), stems = new Map()
  const values = Object.fromEntries(LAYERS.map(layer => [layer.id, 0]))
  const history = []
  const position = (t = now()) => clock ? clock.bar * 4 + clock.beat + (t - clock.at) * bpm / 60 : null
  const reset = () => { clock = null; notes = []; stems.clear(); peaks.clear(); spectrum = []; peak = 0; head = [] }

  const ingest = (type, data) => {
    const t = now()
    if (type === 'layout') { bpm = data?.bpm || bpm; name = data?.name ?? name; names = stemNames(data?.tags) }
    else if (type === 'ccs') ccs = { ...data }
    else if (type === 'cc') Object.assign(ccs, data)
    else if (type === 'beat') { clock = { bar: data.bar, beat: data.beat, at: t }; playing = true }
    else if (type === 'spectrum') spectrum = data
    else if (type === 'level') peak = Number(data) || 0
    else if (type === 'state') head = Array.isArray(data?.head) ? data.head.map(String) : []
    else if (type === 'host') { playing = !!data?.track; if (!data?.track) reset() }
    else if (type === 'notes') for (const [id, instrument, , , amp] of data) {
      const stem = names[id] ?? id
      const top = Math.max(amp, (peaks.get(stem) ?? 0) * 0.995)
      peaks.set(stem, top)
      const w = top > 0 ? Math.sqrt(amp / top) : 0
      notes.push({ pos: position(t) ?? 0, low: LOW.test(stem) || LOW.test(instrument), w })
      stems.set(stem, { level: w, at: t })
    }
  }

  // advance the smoothing to now and return everything the dashboard draws
  const read = () => {
    const t = now(), dt = Math.min(0.5, Math.max(0, t - lastAt)), pos = position(t)
    lastAt = t
    if (pos !== null) notes = notes.filter(note => note.pos > pos - NOTES_BEATS)
    const raw = playing && pos !== null ? measure({ ccs, notes, spectrum, peak, pos })
      : Object.fromEntries(LAYERS.map(layer => [layer.id, 0]))
    for (const layer of LAYERS) values[layer.id] += (raw[layer.id] - values[layer.id]) * (1 - Math.exp(-dt / TAU[layer.id]))
    if (t - historyAt >= HISTORY_EVERY) {
      historyAt = t
      history.push({ ...values })
      if (history.length > HISTORY_KEEP) history.shift()
    }
    const live = [...stems].map(([stem, s]) => ({ stem, level: s.level * Math.exp(-(t - s.at) / 0.4) }))
      .filter(s => s.level > 0.02).sort((a, b) => a.stem.localeCompare(b.stem))
    return { values: { ...values }, raw, history, pos, bpm, name, head, playing, spectrum, stems: live }
  }

  return { ingest, read, reset }
}
