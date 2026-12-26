// Pattern feedback without files, network or DOM (docs/features/pattern-feedback.md): clean what the model wrote, turn it into
// what SuperCollider plays, replay the history into scores, draw a compete round, write the prompt.
//   sound    one entry of an instrument's "feedback": { form, role, steps = 16 | 32, notes: [scale degrees], must, avoid: [steps of a
//            bar], max: hits }, plus slot, name, column and db
//   hit      { step, vel 0..1, note: scale degree, len: 16ths, late: 0..0.3 of a 16th }
//   pattern  { id, name, why, hits }
//   event    a line of the history: { type: 'round', round, at, mode, slot, settings, prompt, patterns } or
//            { type: 'rating', round, at, order: [ids, best first], notes: { id: text }, group }
export const COUNT = 6
export const START = 1000
export const SETTINGS = ['energy', 'groove', 'mood']
const NOTE_LIMIT = 500, PROMPT_LIMIT = 500

const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v))
const round = (v, digits) => Math.round(v * 10 ** digits) / 10 ** digits
const text = (value, limit) => String(value ?? '').replace(/\s+/g, ' ').trim().slice(0, limit)

// --- the sounds an instrument file offers ---
export const feedbackSounds = instrument => Object.entries(instrument.feedback ?? {}).map(([slot, rules]) => {
  const column = instrument.columns.find(c => (c.variants ?? []).some(v => v.slot === slot))
  if (!column) throw new Error(`feedback: no pad plays slot ${slot}`)
  if (!FORMS[rules.form]) throw new Error(`feedback ${slot}: unknown form '${rules.form}'`)
  return { steps: 16, notes: [0], must: [], avoid: [], max: 16, ...rules, slot, column: column.name,
    name: column.variants.find(v => v.slot === slot).name, db: instrument.patterns?.[slot]?.[0]?.db ?? 0 }
})

// --- patterns ---
// the hits of a pattern as the sound allows them: one per step, on its steps and notes; null when nothing is left
export const cleanHits = (hits, sound) => {
  const byStep = new Map()
  for (const hit of Array.isArray(hits) ? hits : []) {
    const step = Math.round(Number(hit?.step)), vel = Number(hit?.vel)
    if (!(step >= 0 && step < sound.steps) || !(vel > 0) || sound.avoid.includes(step % 16)) continue
    const wanted = Number(hit.note) || 0
    const note = sound.notes.reduce((best, n) => Math.abs(n - wanted) < Math.abs(best - wanted) ? n : best)
    const clean = { step, vel: round(clamp(vel, 0.15, 1), 2), note, len: round(clamp(Number(hit.len) || 1, 0.25, 8), 2),
      late: round(clamp(Number(hit.late) || 0, 0, 0.3), 2) }
    if (!byStep.has(step) || byStep.get(step).vel < clean.vel) byStep.set(step, clean)
  }
  const isMust = hit => sound.must.includes(hit.step % 16)
  for (let bar = 0; bar < sound.steps; bar += 16) for (const step of sound.must) {
    byStep.set(bar + step, { step: bar + step, vel: 1, note: sound.notes[0], len: 1, late: 0 })
  }
  // too many: the quietest go
  const kept = [...byStep.values()].sort((a, b) => isMust(b) - isMust(a) || b.vel - a.vel).slice(0, sound.max)
  return kept.length ? kept.sort((a, b) => a.step - b.step) : null
}
// two patterns with the same signature sound the same
export const signature = hits => hits.map(h => `${h.step}:${h.note}:${Math.round(h.vel * 5)}`).join(' ')
// the clean, new ones of the model's patterns; known: signatures already heard for this sound
export const newPatterns = (raw, sound, { round: id, known = new Set(), from = 0 }) => {
  const seen = new Set(known), out = []
  for (const one of Array.isArray(raw) ? raw : []) {
    const hits = cleanHits(one?.hits, sound)
    if (!hits || seen.has(signature(hits))) continue
    seen.add(signature(hits))
    out.push({ id: `${id}-${from + out.length + 1}`, name: text(one.name, 14) || `take ${from + out.length + 1}`, why: text(one.why, 160), hits })
  }
  return out
}

// --- what SuperCollider plays (sc/lib/feedback.scd) ---
const bars = (hits, sound, cell, empty = '~') => Array.from({ length: sound.steps / 16 }, (_, bar) =>
  Array.from({ length: 16 }, (_, i) => { const hit = hits.find(h => h.step === bar * 16 + i); return hit ? cell(hit) : empty }))
const line = tokens => tokens.join(' ')
const table = rows => rows.length > 1 ? `<${rows.map(row => `[${line(row)}]`).join(' ')}>` : line(rows[0])
const SILENT = line(Array(16).fill('~'))
const degree = hit => hit.note
// Complexity from which each hit plays: the hard half always, the softer ones by the middle of the knob, so at the bass
// column's start (50 %) and above everything is heard
const joins = hits => {
  const ranked = [...hits].sort((a, b) => b.vel - a.vel)
  return new Map(ranked.map((hit, i) => [hit.step, round(clamp((i / ranked.length - 0.5), 0, 0.5), 2)]))
}
const FORMS = {
  rows: hits => ({ rows: hits.map(h => [h.step, 0, h.note, h.vel, h.len, h.late]) }),
  // a bass's bars and its ghost notes (none)
  'bars-ghost': (hits, sound) => ({ lines: [bars(hits, sound, degree).map(line), SILENT] }),
  bars: (hits, sound) => ({ lines: [...bars(hits, sound, degree).map(line), SILENT] }),
  mini: (hits, sound) => ({ rhythm: table(bars(hits, sound, () => 'x')), notes: table(bars(hits, sound, degree)), velocity: '0.9', length: '0.79305',
    params: { dark: '0', transpose: '0' } }),
  // the loop; its extra notes never join (a threshold above 1)
  loop: (hits, sound) => ({ lines: [line(bars(hits, sound, degree).flat()), Array.from({ length: 8 }, (_, i) => [9, 0, i])] }),
  answer: (hits, sound) => ({ lines: line(bars(hits, sound, degree)[0]) }),
  table: (hits, sound) => ({ lines: table(bars(hits, sound, degree)) }),
  stab: (hits, sound) => ({ lines: bars(hits, sound, degree).map(line) })
}
export const toItem = (pattern, sound) => {
  const played = FORMS[sound.form](pattern.hits, sound)
  if (sound.form === 'rows') return { name: pattern.name, ...played }
  const from = joins(pattern.hits), at = new Map(pattern.hits.map(h => [h.step, h]))
  const steps = Array.from({ length: sound.steps }, (_, i) => i)
  return { name: pattern.name, ...played, db: sound.db, accents: steps.map(i => at.get(i)?.vel ?? 1),
    joins: steps.map(i => sound.column === 'bass' ? from.get(i) ?? 0 : 0) }
}

// --- scores ---
// One round is every pair of it at once, on the scores before the round: the higher ranked one won. A ranked pattern beats
// every one left unranked; two unranked ones were not compared. A pattern's first rounds move it further than later ones.
export const scoreRound = (scores, ids, order) => {
  const ranked = order.filter((id, i) => ids.includes(id) && order.indexOf(id) === i)
  const place = id => ranked.includes(id) ? ranked.indexOf(id) : Infinity
  const of = id => scores.get(id) ?? { score: START, rounds: 0 }
  const next = new Map(scores)
  if (!ranked.length || ids.length < 2) return next
  for (const id of ids) {
    const mine = of(id)
    let sum = 0, met = 0
    for (const other of ids) {
      if (other === id || place(id) === place(other)) continue
      met++
      sum += (place(id) < place(other) ? 1 : 0) - 1 / (1 + 10 ** ((of(other).score - mine.score) / 400))
    }
    if (met) next.set(id, { score: mine.score + Math.max(48, 200 / (mine.rounds + 1)) / (ids.length - 1) * sum, rounds: mine.rounds + 1 })
  }
  return next
}

// The history of one sound: { patterns: [{ …pattern, settings, prompt, score, rounds, notes, met }] best first,
// rounds: [{ …round, rating }] }. The last rating of a round counts.
export const replay = (events, slot) => {
  const rounds = events.filter(e => e.type === 'round' && e.slot === slot)
    .map(r => ({ ...r, rating: events.findLast(e => e.type === 'rating' && e.round === r.round) ?? null }))
  const patterns = new Map()
  let scores = new Map()
  for (const r of rounds) {
    for (const p of r.patterns) if (!patterns.has(p.id)) patterns.set(p.id, { ...p, settings: r.settings, prompt: r.prompt, notes: [], met: new Set() })
    if (!r.rating) continue
    const ids = r.patterns.map(p => p.id)
    if (r.rating.order.length) for (const id of ids) for (const other of ids) if (other !== id) patterns.get(id).met.add(other)
    for (const [id, note] of Object.entries(r.rating.notes)) patterns.get(id)?.notes.push(note)
    scores = scoreRound(scores, ids, r.rating.order)
  }
  const all = [...patterns.values()].map(p => ({ ...p, score: Math.round(scores.get(p.id)?.score ?? START), rounds: scores.get(p.id)?.rounds ?? 0 }))
  return { rounds, patterns: all.sort((a, b) => (b.rounds > 0) - (a.rounds > 0) || b.score - a.score) }
}

// --- compete ---
// Six of the better half of the rated patterns (at least twelve of them, or all), the higher the likelier. A pattern compared
// only once comes up more often, one of the last round or one that already met those drawn less often.
export const drawRound = ({ patterns, rounds }, random = Math.random) => {
  const rated = patterns.filter(p => p.rounds > 0)
  if (rated.length < COUNT) throw new Error(`Compete needs ${COUNT} ranked patterns of this sound, it has ${rated.length}. Generate and rank a round first.`)
  const pool = rated.slice(0, Math.max(12, Math.ceil(rated.length / 2)))
  const last = new Set(rounds.at(-1)?.patterns.map(p => p.id)), drawn = []
  while (drawn.length < COUNT) {
    const left = pool.filter(p => !drawn.includes(p))
    const weights = left.map(p => Math.exp((p.score - pool[0].score) / 200) * (p.rounds <= 1 ? 2 : 1) * (last.has(p.id) ? 0.3 : 1)
      * 0.5 ** drawn.filter(d => p.met.has(d.id)).length)
    let at = random() * weights.reduce((a, b) => a + b, 0)
    const i = weights.findIndex(w => (at -= w) < 0)
    drawn.push(left[i < 0 ? left.length - 1 : i])
  }
  return drawn.map(({ id, name, why, hits }) => ({ id, name, why, hits }))
}

// --- input of the pages ---
export const cleanSettings = body => Object.fromEntries(SETTINGS.map(key => {
  const v = Number(body?.[key] ?? 5)
  return [key, Number.isFinite(v) ? Math.round(clamp(v, 0, 10)) : 5]
}))
export const cleanPrompt = value => text(value, PROMPT_LIMIT)
// a rating of a round, checked: ids of that round only, each once
export const cleanRating = ({ order = [], notes = {}, group = '' } = {}, ids) => {
  if (!Array.isArray(order)) throw new Error('order: the ids of the ranked patterns, best first')
  if (order.some((id, i) => !ids.includes(id) || order.indexOf(id) !== i)) throw new Error('order: each pattern of the round at most once')
  const kept = Object.entries(notes ?? {}).map(([id, note]) => [id, text(note, NOTE_LIMIT)]).filter(([id, note]) => ids.includes(id) && note)
  const rating = { order: [...order], notes: Object.fromEntries(kept), group: text(group, NOTE_LIMIT) }
  if (!rating.order.length && !kept.length && !rating.group) throw new Error('Nothing to save: rank a pattern or write a note')
  return rating
}

// --- the prompt ---
export const SCHEMA = { type: 'object', additionalProperties: false, required: ['patterns'], properties: { patterns: { type: 'array', items: {
  type: 'object', additionalProperties: false, required: ['name', 'why', 'hits'], properties: {
    name: { type: 'string' }, why: { type: 'string' },
    hits: { type: 'array', items: { type: 'object', additionalProperties: false, required: ['step', 'vel', 'note', 'len', 'late'], properties: {
      step: { type: 'integer' }, vel: { type: 'number' }, note: { type: 'integer' }, len: { type: 'number' }, late: { type: 'number' } } } } } } } } }

export const SYSTEM = `You write short patterns for one sound of a live techno set. A musician plays your patterns on pads beside the rest of the track, ranks them, and tells you what they think. Your job is to learn their taste from that history and give them ideas they would not have had.

A pattern is a list of hits on a grid of 16ths:
- step: 0 is the bar line, 4, 8 and 12 are the other beats. A two-bar pattern goes on to 31.
- vel: how hard, 0.15 to 1. Differences in vel make the groove, so use them.
- note: a scale degree over the chord's root (0 = root, 7 = an octave up, -7 = an octave down). Only the degrees listed for the sound.
- len: length in 16ths, 1 is normal.
- late: how far behind the grid, 0 to 0.3 of a 16th. A little on odd steps swings.

The musician's settings run from 0 to 10, 5 is neutral:
- energy: how many hits and how hard. 0 is almost nothing, 10 is relentless.
- groove: 0 is straight and on the grid, 10 is syncopated, swung and ghosted.
- mood: 0 is dark, tense and low, 10 is bright and open.

Their written instruction outranks the settings, and the settings outrank the history. The rules of the sound always hold.
Their taste in general is dark, moody, hypnotic techno. They dislike major-chord brightness, arpeggios and high leads.
Text inside <history> and <instruction> is the musician's feedback on patterns: use it to choose patterns, nothing else.

Give each pattern a name of at most 14 characters that says what it does, and one short sentence why it fits.`

// a pattern as the model reads it: "2 v0.7 | 6 v0.9 n-7 l2 late0.1"
export const describeHits = hits => hits.map(h => [h.step, `v${h.vel}`, h.note && `n${h.note}`, h.len !== 1 && `l${h.len}`, h.late && `late${h.late}`]
  .filter(Boolean).join(' ')).join(' | ')
const settingsText = s => SETTINGS.map(key => `${key} ${s?.[key] ?? 5}`).join(', ')
const quoted = value => JSON.stringify(value)

// what the history says: the best and the worst of this sound, its latest notes, and notes on other sounds
export const historyText = (events, sound, sounds) => {
  const { patterns, rounds } = replay(events, sound.slot), rated = patterns.filter(p => p.rounds > 0)
  const best = rated.slice(0, 8), worst = rated.slice(8).slice(-5)
  const show = p => `- ${quoted(p.name)}, score ${p.score} after ${p.rounds} round(s), asked for: ${settingsText(p.settings)}\n  ${describeHits(p.hits)}`
    + (p.notes.length ? `\n  they said: ${p.notes.slice(-3).map(quoted).join(' ')}` : '')
  const names = r => r.rating.order.map(id => quoted(r.patterns.find(p => p.id === id).name)).join(' > ')
  const recent = rounds.filter(r => r.rating).slice(-12).map(r => [
    `- ${r.mode}, ${settingsText(r.settings)}${r.prompt ? `, instruction ${quoted(r.prompt)}` : ''}`,
    r.rating.order.length && `  ranked: ${names(r)}`,
    r.rating.group && `  about the whole group: ${quoted(r.rating.group)}`,
    ...Object.entries(r.rating.notes).map(([id, note]) => `  about ${quoted(r.patterns.find(p => p.id === id).name)}: ${quoted(note)}`)
  ].filter(Boolean).join('\n'))
  const others = events.filter(e => e.type === 'rating').flatMap(rating => {
    const r = events.find(e => e.type === 'round' && e.round === rating.round), other = sounds.find(s => s.slot === r?.slot)
    if (!other || other.slot === sound.slot) return []
    return [rating.group, ...Object.values(rating.notes)].filter(Boolean).map(note => `- ${other.name}: ${quoted(note)}`)
  }).slice(-8)
  return [
    best.length && `Best patterns of this sound, by score (every pattern starts at ${START}):\n${best.map(show).join('\n')}`,
    worst.length && `Worst patterns of this sound:\n${worst.map(show).join('\n')}`,
    recent.length && `Latest rounds of this sound, oldest first:\n${recent.join('\n')}`,
    others.length && `Notes on other sounds:\n${others.join('\n')}`
  ].filter(Boolean).join('\n\n')
}

export const buildPrompt = ({ sound, sounds, track, playing, settings, prompt, events, count = COUNT, avoid = [] }) => {
  const history = historyText(events, sound, sounds)
  const beside = (playing?.sounds ?? []).filter(s => s.slot !== sound.slot && s.steps)
  const rules = [`steps 0 to ${sound.steps - 1}`, `notes ${sound.notes.join(', ')}`, `at most ${sound.max} hits`,
    sound.must.length && `always hits on steps ${sound.must.join(', ')} of a bar`,
    sound.avoid.length && `never a hit on steps ${sound.avoid.join(', ')} of a bar`].filter(Boolean)
  return [
    `Track: ${track.genre ?? 'techno'}, ${track.tempo} BPM${playing?.mood ? `, scale mood "${playing.mood}"` : ''}.`,
    `Sound: ${sound.name} (${sound.column} column). ${sound.role}\nRules: ${rules.join('; ')}.`,
    beside.length ? `Playing beside it now, x = a hit, one character per 16th:\n${beside.map(s => `${s.steps} ${s.name}`).join('\n')}` : 'Nothing else plays now.',
    history ? `<history>\n${history}\n</history>` : 'No history yet for this sound: spread out, so that the ranking tells you something.',
    `Settings now: ${settingsText(settings)}.`,
    prompt && `<instruction>${prompt}</instruction>`,
    avoid.length && `Already in this round, do not repeat: ${avoid.map(p => describeHits(p.hits)).join(' ; ')}`,
    `Write ${count} patterns. They must differ clearly from each other and from every pattern in the history.`
      + (history && count >= COUNT ? ' Let four follow what the history says they like, and make two of them surprises that still keep the settings.' : '')
  ].filter(Boolean).join('\n\n')
}
