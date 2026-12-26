// Pattern feedback without files, network or DOM (docs/features/pattern-feedback.md): clean what the model wrote, turn it into
// what SuperCollider plays, replay the history into scores, draw a compete round, write the prompt.
//   sound    one entry of an instrument's "feedback": { form, role, steps = 16 | 32, notes: [scale degrees], must, avoid: [steps of a
//            bar], max: hits }, plus slot, name, column and db
//   hit      { step, vel 0..1, note: scale degree, len: 16ths, late: 0..0.3 of a 16th, from: the Complexity (0..1) it joins at }
//            from only for a sound whose column has a Complexity knob for it (sound.complexity: where that knob starts)
//            a slot 'new:<column>' is no pad's sound: each of its patterns brings a new one (pattern.sound, pattern-feedback-sounds.mjs)
//   pattern  { id, name, why, hits, sound? }
//   event    a line of the history:
//            { type: 'round', round, at, mode, slot, settings, prompt, patterns }             six patterns of one sound
//            { type: 'round', …, unit: 'column', column, patterns: [{ …pattern, slot }] }     a pattern for each sound of a column
//            { type: 'rating', round, at, order: [ranks, best first], notes: { id: text }, group }   a rank: [ids], several = a tie
//                                                                             (the first version wrote plain ids)
//            { type: 'group', round, at, ids, fits: true | false | null }   played together: goes well, clashes, taken back
//            { type: 'move', at, slot, id, past, by: 1 | -1 }     corrected later: id belongs just above (1) or below (-1) past
//   graph    what the history adds up to (graphOf): patterns are the nodes, an edge says how well two go together
import { cleanSound, describeSound, soundManual, soundParams, soundSchema } from './pattern-feedback-sounds.mjs'

export const COUNT = 6
export const START = 1000
export const SETTINGS = ['energy', 'groove', 'mood']
const NOTE_LIMIT = 500, PROMPT_LIMIT = 500

const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v))
const round = (v, digits) => Math.round(v * 10 ** digits) / 10 ** digits
const text = (value, limit) => String(value ?? '').replace(/\s+/g, ' ').trim().slice(0, limit)

// --- the sounds an instrument file offers ---
export const isNew = slot => String(slot).startsWith('new:')
export const feedbackSounds = instrument => Object.entries(instrument.feedback ?? {}).map(([slot, rules]) => {
  const fresh = isNew(slot), column = instrument.columns.find(c => fresh ? c.name === rules.column : (c.variants ?? []).some(v => v.slot === slot))
  if (!column) throw new Error(`feedback: no pad plays slot ${slot}`)
  if (!FORMS[rules.form]) throw new Error(`feedback ${slot}: unknown form '${rules.form}'`)
  const knob = column.knobs?.find(k => k.all === 'complexity'), defaults = { steps: 16, notes: [0], must: [], avoid: [], max: 16, count: COUNT }
  // new sounds sit on the column's pads that have a stem's strip
  if (fresh) {
    const pads = column.variants.map(v => v.slot).filter(Boolean).slice(0, COUNT)
    return { ...defaults, ...rules, slot, column: column.name, name: `new ${column.name} sound`, fresh, pads, count: pads.length,
      complexity: knob ? rules.complexity ?? knob.start ?? 0 : null, db: 0 }
  }
  const variant = column.variants.find(v => v.slot === slot)
  return { ...defaults, ...rules, slot, column: column.name, name: variant.name,
    complexity: knob && !(knob.seq === false && variant.seqProfile) ? knob.start ?? 0 : null, db: instrument.patterns?.[slot]?.[0]?.db ?? 0 }
})

// the columns a whole column can be written for: at least two of their sounds take patterns
export const feedbackColumns = sounds => [...new Set(sounds.map(s => s.column))].filter(c => soundsOf(sounds, c).length > 1)
// the column's own sounds, without the new ones
export const soundsOf = (sounds, column) => sounds.filter(s => s.column === column && !s.fresh)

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
      late: round(clamp(Number(hit.late) || 0, 0, 0.3), 2),
      ...sound.complexity !== null && { from: sound.must.includes(step % 16) ? 0 : round(clamp(Number(hit.from) || 0, 0, 0.95), 2) } }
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
export const signature = (hits, own) => hits.map(h => `${h.step}:${h.note}:${Math.round(h.vel * 5)}`).join(' ') + (own ? ` ${describeSound(own)}` : '')
// the clean, new ones of the model's patterns; known: signatures already heard for this sound
export const newPatterns = (raw, sound, { round: id, known = new Set(), from = 0 }) => {
  const seen = new Set(known), out = []
  for (const one of Array.isArray(raw) ? raw : []) {
    const hits = cleanHits(one?.hits, sound), own = sound.fresh ? cleanSound(one?.sound, sound) : undefined
    if (!hits || own === null || seen.has(signature(hits, own))) continue
    seen.add(signature(hits, own))
    out.push({ id: `${id}-${from + out.length + 1}`, name: text(one.name, 14) || `take ${from + out.length + 1}`, why: text(one.why, 160), hits, ...own && { sound: own } })
  }
  return out
}

// One pattern per sound of a column, from the model's list ({ slot, … }); have: those there already. A pattern this history
// knows keeps its id, so whatever is said about it adds up.
export const columnPatterns = (raw, sounds, { round: id, known, have = [] }) => {
  const list = Array.isArray(raw) ? raw : []
  return sounds.map((sound, i) => {
    const there = have.find(p => p.slot === sound.slot)
    if (there) return there
    const one = list.find(p => p?.slot === sound.slot && cleanHits(p.hits, sound))
    if (!one) return null
    const hits = cleanHits(one.hits, sound)
    const same = known.find(p => p.slot === sound.slot && signature(p.hits) === signature(hits))
    return { id: same?.id ?? `${id}-${i + 1}`, slot: sound.slot, name: same?.name ?? (text(one.name, 14) || sound.name), why: text(one.why, 160), hits: same?.hits ?? hits }
  }).filter(Boolean)
}

// --- what SuperCollider plays (sc/lib/feedback.scd) ---
const bars = (hits, sound, cell, empty = '~') => Array.from({ length: sound.steps / 16 }, (_, bar) =>
  Array.from({ length: 16 }, (_, i) => { const hit = hits.find(h => h.step === bar * 16 + i); return hit ? cell(hit) : empty }))
const line = tokens => tokens.join(' ')
const table = rows => rows.length > 1 ? `<${rows.map(row => `[${line(row)}]`).join(' ')}>` : line(rows[0])
const SILENT = line(Array(16).fill('~'))
const degree = hit => hit.note
// Every pattern follows its column's Complexity knob. Where the model did not say which hits come and go: below the knob's
// start the softer half leaves (the hard half always plays), above it soft echoes of the hardest hits join, one after the other.
export const withComplexity = (hits, sound) => {
  const start = sound.complexity
  if (start === null) return hits
  const ranked = [...hits].sort((a, b) => b.vel - a.vel), out = hits.map(h => ({ ...h, from: h.from ?? 0 }))
  if (start > 0 && out.every(h => h.from === 0 || h.from > start)) {
    const core = ranked.filter(h => !(h.from > start))
    for (const h of out) if (core.some(c => c.step === h.step)) h.from = round(clamp((core.findIndex(c => c.step === h.step) / core.length - 0.5) * 2 * start, 0, start), 2)
  }
  if (out.some(h => h.from > start)) return out
  const free = step => !out.some(h => h.step === step) && !sound.avoid.includes(step % 16)
  for (const at of [0.2, 0.4, 0.6, 0.8]) for (const h of ranked) {
    const step = [1, 2, 3].map(n => (h.step + n) % sound.steps).find(free)
    if (step === undefined) continue
    out.push({ ...h, step, vel: round(clamp(h.vel * 0.6, 0.15, 1), 2), len: Math.min(h.len, 1), from: round(start + (1 - start) * at, 2) })
    ranked.push(ranked.splice(ranked.indexOf(h), 1)[0])
    break
  }
  return out.sort((a, b) => a.step - b.step)
}
const FORMS = {
  rows: hits => ({ rows: hits.map(h => [h.step, h.from ?? 0, h.note, h.vel, h.len, h.late]) }),
  // a bass's bars and its ghost notes (none)
  'bars-ghost': (hits, sound) => ({ lines: [bars(hits, sound, degree).map(line), SILENT] }),
  bars: (hits, sound) => ({ lines: [...bars(hits, sound, degree).map(line), SILENT] }),
  mini: (hits, sound) => ({ rhythm: table(bars(hits, sound, () => 'x')), notes: table(bars(hits, sound, degree)), velocity: '0.9', length: '0.79305',
    params: { dark: '0', transpose: '0' } }),
  // the loop; its extra notes never join (a threshold above 1)
  loop: (hits, sound) => ({ lines: [line(bars(hits, sound, degree).flat()), Array.from({ length: 8 }, (_, i) => [9, 0, i])] }),
  answer: (hits, sound) => ({ lines: line(bars(hits, sound, degree)[0]) }),
  table: (hits, sound) => ({ lines: table(bars(hits, sound, degree)) }),
  stab: (hits, sound) => ({ lines: bars(hits, sound, degree).map(line) }),
  // a new sound with its hits (sc/lib/feedback-sounds.scd)
  sound: (hits, sound, own) => ({ params: soundParams(own, sound.setup), size: sound.steps, hits: hits.map(h => [h.step, h.from ?? 0, h.note, h.vel, h.len, h.late]) })
}
export const toItem = (pattern, sound) => {
  const hits = withComplexity(pattern.hits, sound), played = FORMS[sound.form](hits, sound, pattern.sound)
  if (['rows', 'sound'].includes(sound.form)) return { name: pattern.name, ...played }
  const at = new Map(hits.map(h => [h.step, h]))
  const steps = Array.from({ length: sound.steps }, (_, i) => i)
  return { name: pattern.name, ...played, db: sound.db, accents: steps.map(i => at.get(i)?.vel ?? 1),
    joins: steps.map(i => at.get(i)?.from ?? 0) }
}

// what a deal of a sound's patterns says beside them
export const toDeal = (round, sound) => ({ round: round.round, slot: sound.slot,
  ...sound.fresh && { pads: sound.pads, setup: sound.setup, octave: sound.octave, chord: sound.chord ?? [0], break: sound.break ?? false, level: sound.level },
  items: round.patterns.map(p => toItem(p, sound)) })

// --- scores ---
export const ranksOf = order => order.map(rank => Array.isArray(rank) ? rank : [rank])
// One round is every pair of it at once, on the scores before the round: the higher ranked one won, the same rank is a draw. A
// ranked pattern beats every one left unranked; two unranked ones were not compared. A pattern's first rounds move it further than later ones.
export const scoreRound = (scores, ids, order) => {
  const ranks = ranksOf(order)
  const place = id => { const i = ranks.findIndex(rank => rank.includes(id)); return i < 0 ? Infinity : i }
  const of = id => scores.get(id) ?? { score: START, rounds: 0 }
  const next = new Map(scores)
  if (!ranks.length || ids.length < 2) return next
  for (const id of ids) {
    const mine = of(id)
    let sum = 0, met = 0
    for (const other of ids) {
      if (other === id || (place(id) === Infinity && place(other) === Infinity)) continue
      met++
      sum += (place(id) === place(other) ? 0.5 : place(id) < place(other) ? 1 : 0) - 1 / (1 + 10 ** ((of(other).score - mine.score) / 400))
    }
    if (met) next.set(id, { score: mine.score + Math.max(48, 200 / (mine.rounds + 1)) / (ids.length - 1) * sum, rounds: mine.rounds + 1 })
  }
  return next
}

const withRating = (events, round) => ({ ...round, rating: events.findLast(e => e.type === 'rating' && e.round === round.round) ?? null })
export const lastColumn = (events, column) => {
  const round = events.findLast(e => e.type === 'round' && e.unit === 'column' && e.column === column)
  return round ? withRating(events, round) : null
}

// The history of one sound: { patterns: [{ …pattern, settings, prompt, score, rounds, notes, met }] best first,
// rounds: [{ …round, rating, diffs: { id: points its ranking brought } }] }. The last rating of a round counts, from the moment of its first one; a later move holds
// from its own moment on.
export const replay = (events, slot) => {
  // a whole column's round brings this sound's pattern and its note, and changes no score
  const all = events.filter(e => e.type === 'round' && (e.slot === slot || (e.unit === 'column' && e.patterns.some(p => p.slot === slot)))).map(r => withRating(events, r))
  const patterns = new Map()
  let scores = new Map()
  for (const r of all) {
    for (const p of r.patterns) if ((p.slot ?? r.slot) === slot && !patterns.has(p.id)) patterns.set(p.id, { ...p, settings: r.settings, prompt: r.prompt, notes: [], met: new Set() })
  }
  const rate = r => {
    const ids = r.patterns.map(p => p.id)
    if (r.unit === 'column') {
      for (const [id, note] of Object.entries(r.rating.notes)) patterns.get(id)?.notes.push(note)
      return
    }
    if (r.rating.order.length) for (const id of ids) for (const other of ids) if (other !== id) patterns.get(id).met.add(other)
    for (const [id, note] of Object.entries(r.rating.notes)) patterns.get(id)?.notes.push(note)
    const before = scores, points = (from, id) => Math.round(from.get(id)?.score ?? START)
    scores = scoreRound(scores, ids, r.rating.order)
    if (r.rating.order.length) r.diffs = Object.fromEntries(ids.map(id => [id, points(scores, id) - points(before, id)]))
  }
  const waiting = new Map(all.filter(r => r.rating).map(r => [r.round, r]))
  for (const e of events) {
    if (e.type === 'rating' && waiting.has(e.round)) { rate(waiting.get(e.round)); waiting.delete(e.round) }
    if (e.type !== 'move' || !scores.has(e.id) || !scores.has(e.past)) continue
    const mine = scores.get(e.id), past = scores.get(e.past).score
    scores.set(e.id, { ...mine, score: e.by > 0 ? Math.max(mine.score, past + 1) : Math.min(mine.score, past - 1) })
  }
  const scored = [...patterns.values()].map(p => ({ ...p, score: Math.round(scores.get(p.id)?.score ?? START), rounds: scores.get(p.id)?.rounds ?? 0 }))
  return { rounds: all.filter(r => r.unit !== 'column'), patterns: scored.sort((a, b) => (b.rounds > 0) - (a.rounds > 0) || b.score - a.score) }
}

// one place up (by 1) or down (-1) in the scores of a sound: the pattern it moves past
export const movePast = (patterns, id, by) => {
  const rated = patterns.filter(p => p.rounds > 0), at = rated.findIndex(p => p.id === id)
  if (at < 0) throw new Error('Only a ranked pattern can move')
  const past = rated[at - by]
  if (!past) throw new Error(by > 0 ? 'It is the best already' : 'It is the last already')
  return past.id
}

// --- what goes together ---
// { patterns: Map id → { …pattern, slot }, groups: [{ ids, fits, round, column }], edges: Map 'a|b' → { ids, good, clash, fit } }
// The last word on the same pads counts. In a group that goes well every pair does, so each pair gets a whole vote; in one that
// clashes a single pair may be the reason, so they share one. fit runs from -1 to 1 and stays near 0 while little was said.
export const pairKey = (a, b) => [a, b].sort().join('|')
export const graphOf = events => {
  const patterns = new Map(), latest = new Map(), edges = new Map()
  for (const e of events) {
    if (e.type === 'round') for (const p of e.patterns) if (!patterns.has(p.id)) patterns.set(p.id, { ...p, slot: p.slot ?? e.slot })
    if (e.type !== 'group') continue
    const key = [...e.ids].sort().join('|')
    latest.delete(key)
    if (e.fits !== null) latest.set(key, { ids: e.ids, fits: e.fits, round: e.round })
  }
  const groups = [...latest.values()].filter(g => g.ids.every(id => patterns.has(id)))
  for (const { ids, fits } of groups) {
    const pairs = ids.flatMap((a, i) => ids.slice(i + 1).map(b => [a, b]))
    for (const [a, b] of pairs) {
      const edge = edges.get(pairKey(a, b)) ?? { ids: [a, b].sort(), good: 0, clash: 0 }
      if (fits) edge.good += 1
      else edge.clash += 1 / pairs.length
      edges.set(pairKey(a, b), { ...edge, fit: round((edge.good - edge.clash) / (edge.good + edge.clash + 1), 2) })
    }
  }
  return { patterns, groups, edges }
}
// a group the page sends, checked: at least two patterns of the round
export const cleanGroup = ({ ids, fits } = {}, known) => {
  if (!Array.isArray(ids) || new Set(ids).size !== ids.length || ids.some(id => !known.includes(id))) throw new Error('ids: patterns of the round, each once')
  if (ids.length < 2) throw new Error('Play at least two pads together first')
  if (![true, false, null].includes(fits)) throw new Error('fits: true, false or null')
  return { ids: [...ids], fits }
}

// --- compete ---
// Six of the better half of the rated patterns (at least twelve of them, or all), the higher the likelier. A pattern compared
// only once comes up more often, one of the last round or one that already met those drawn less often.
export const drawRound = ({ patterns, rounds }, { count = COUNT, random = Math.random } = {}) => {
  const rated = patterns.filter(p => p.rounds > 0)
  if (rated.length < count) throw new Error(`Compete needs ${count} ranked patterns of this sound, it has ${rated.length}. Generate and rank a round first.`)
  const pool = rated.slice(0, Math.max(12, Math.ceil(rated.length / 2)))
  const last = new Set(rounds.at(-1)?.patterns.map(p => p.id)), drawn = []
  while (drawn.length < count) {
    const left = pool.filter(p => !drawn.includes(p))
    const weights = left.map(p => Math.exp((p.score - pool[0].score) / 200) * (p.rounds <= 1 ? 2 : 1) * (last.has(p.id) ? 0.3 : 1)
      * 0.5 ** drawn.filter(d => p.met.has(d.id)).length)
    let at = random() * weights.reduce((a, b) => a + b, 0)
    const i = weights.findIndex(w => (at -= w) < 0)
    drawn.push(left[i < 0 ? left.length - 1 : i])
  }
  return drawn.map(({ id, name, why, hits, sound }) => ({ id, name, why, hits, ...sound && { sound } }))
}

// --- input of the pages ---
export const cleanSettings = body => Object.fromEntries(SETTINGS.map(key => {
  const v = Number(body?.[key] ?? 5)
  return [key, Number.isFinite(v) ? Math.round(clamp(v, 0, 10)) : 5]
}))
export const cleanPrompt = value => text(value, PROMPT_LIMIT)
// a rating of a round, checked: ids of that round only, each once
export const cleanRating = ({ order = [], notes = {}, group = '' } = {}, ids) => {
  if (!Array.isArray(order)) throw new Error('order: the ranks, best first, each a list of pattern ids')
  const ranks = ranksOf(order).filter(rank => rank.length), all = ranks.flat()
  if (all.some((id, i) => !ids.includes(id) || all.indexOf(id) !== i)) throw new Error('order: each pattern of the round at most once')
  const kept = Object.entries(notes ?? {}).map(([id, note]) => [id, text(note, NOTE_LIMIT)]).filter(([id, note]) => ids.includes(id) && note)
  const rating = { order: ranks, notes: Object.fromEntries(kept), group: text(group, NOTE_LIMIT) }
  if (!rating.order.length && !kept.length && !rating.group) throw new Error('Nothing to save: rank a pattern or write a note')
  return rating
}

// --- the prompt ---
const schema = own => ({ type: 'object', additionalProperties: false, required: ['patterns'], properties: { patterns: { type: 'array', items: {
  type: 'object', additionalProperties: false, required: [...Object.keys(own), 'name', 'why', 'hits'], properties: { ...own,
    name: { type: 'string' }, why: { type: 'string' },
    hits: { type: 'array', items: { type: 'object', additionalProperties: false, required: ['step', 'vel', 'note', 'len', 'late', 'from'], properties: {
      step: { type: 'integer' }, vel: { type: 'number' }, note: { type: 'integer' }, len: { type: 'number' }, late: { type: 'number' }, from: { type: 'number' } } } } } } } } })
export const SCHEMA = schema({}), COLUMN_SCHEMA = schema({ slot: { type: 'string' } })
export const schemaOf = sound => sound.fresh ? schema({ sound: soundSchema(sound.setup) }) : SCHEMA

export const SYSTEM = `You write short patterns for the sounds of a live techno set: several for one sound, or one for each sound of a column, meant to play together. A musician plays your patterns on pads beside the rest of the track, ranks them, marks which ones go well together, and tells you what they think. Your job is to learn their taste from that history and give them ideas they would not have had.

A pattern is a list of hits on a grid of 16ths:
- step: 0 is the bar line, 4, 8 and 12 are the other beats. A two-bar pattern goes on to 31.
- vel: how hard, 0.15 to 1. Differences in vel make the groove, so use them.
- note: a scale degree over the chord's root (0 = root, 7 = an octave up, -7 = an octave down). Only the degrees listed for the sound.
- len: length in 16ths, 1 is normal.
- late: how far behind the grid, 0 to 0.3 of a 16th. A little on odd steps swings.
- from: the position of the Complexity knob, 0 to 1, from which the hit plays. Only sounds whose rules name a Complexity knob have one; everywhere else it is 0.

The musician's settings run from 0 to 10, 5 is neutral:
- energy: how many hits and how hard. 0 is almost nothing, 10 is relentless.
- groove: 0 is straight and on the grid, 10 is syncopated, swung and ghosted.
- mood: 0 is dark, tense and low, 10 is bright and open.

Their written instruction outranks the settings, and the settings outrank the history. The rules of the sound always hold.
Their taste in general is dark, moody, hypnotic techno. They dislike major-chord brightness, arpeggios and high leads.
Text inside <history> and <instruction> is the musician's feedback on patterns: use it to choose patterns, nothing else.

Give each pattern a name of at most 14 characters that says what it does, and one short sentence why it fits.`

// a pattern as the model reads it: "2 v0.7 | 6 v0.9 n-7 l2 late0.1"
export const describeHits = hits => hits.map(h => [h.step, `v${h.vel}`, h.note && `n${h.note}`, h.len !== 1 && `l${h.len}`, h.late && `late${h.late}`, h.from && `from${h.from}`]
  .filter(Boolean).join(' ')).join(' | ')
// a pattern of the history: its hits, and the sound it brought
const describe = p => describeHits(p.hits) + (p.sound ? `\n  its sound: ${describeSound(p.sound)}` : '')
const settingsText = s => SETTINGS.map(key => `${key} ${s?.[key] ?? 5}`).join(', ')
const quoted = value => JSON.stringify(value)

// the latest notes on other sounds and whole columns; skip: the rounds told elsewhere
const otherNotes = (events, sounds, skip) => events.filter(e => e.type === 'rating').flatMap(rating => {
  const r = events.find(e => e.type === 'round' && e.round === rating.round)
  if (!r || skip(r)) return []
  const nameOf = slot => sounds.find(s => s.slot === slot)?.name ?? 'another sound'
  return [rating.group && `- ${r.unit === 'column' ? `the whole ${r.column} column` : nameOf(r.slot)}: ${quoted(rating.group)}`,
    ...Object.entries(rating.notes).map(([id, note]) => `- ${nameOf(r.patterns.find(p => p.id === id)?.slot ?? r.slot)}: ${quoted(note)}`)].filter(Boolean)
}).slice(-8)
// what they said goes together and what clashes; about: which groups, by their slots
const groupsText = (events, sounds, about) => {
  const { groups, patterns } = graphOf(events)
  const show = g => `- ${g.ids.map(id => patterns.get(id)).map(p => `${sounds.find(s => s.slot === p.slot)?.name ?? p.slot} ${quoted(p.name)} (${describeHits(p.hits)})`).join('  +  ')}`
  const said = (fits, count) => groups.filter(g => g.fits === fits && about(g.ids.map(id => patterns.get(id).slot))).slice(-count).map(show).join('\n')
  const good = said(true, 6), clash = said(false, 4)
  return [good && `Played together, these go well:\n${good}`, clash && `Played together, these clash:\n${clash}`].filter(Boolean).join('\n\n')
}

// what the history says: the best and the worst of this sound, its latest notes, and notes on other sounds
export const historyText = (events, sound, sounds) => {
  const { patterns, rounds } = replay(events, sound.slot), rated = patterns.filter(p => p.rounds > 0)
  const best = rated.slice(0, 8), worst = rated.slice(8).slice(-5)
  const show = p => `- ${quoted(p.name)}, score ${p.score} after ${p.rounds} round(s), asked for: ${settingsText(p.settings)}\n  ${describe(p)}`
    + (p.notes.length ? `\n  they said: ${p.notes.slice(-3).map(quoted).join(' ')}` : '')
  const names = r => ranksOf(r.rating.order).map(rank => rank.map(id => quoted(r.patterns.find(p => p.id === id).name)).join(' = ')).join(' > ')
  const recent = rounds.filter(r => r.rating).slice(-12).map(r => [
    `- ${r.mode}, ${settingsText(r.settings)}${r.prompt ? `, instruction ${quoted(r.prompt)}` : ''}`,
    r.rating.order.length && `  ranked: ${names(r)}`,
    r.rating.group && `  about the whole group: ${quoted(r.rating.group)}`,
    ...Object.entries(r.rating.notes).map(([id, note]) => `  about ${quoted(r.patterns.find(p => p.id === id).name)}: ${quoted(note)}`)
  ].filter(Boolean).join('\n'))
  const others = otherNotes(events, sounds, r => r.slot === sound.slot)
  const together = groupsText(events, sounds, slots => slots.includes(sound.slot))
  return [
    best.length && `Best patterns of this sound, by score (every pattern starts at ${START}):\n${best.map(show).join('\n')}`,
    worst.length && `Worst patterns of this sound:\n${worst.map(show).join('\n')}`,
    recent.length && `Latest rounds of this sound, oldest first:\n${recent.join('\n')}`,
    together,
    others.length && `Notes on other sounds:\n${others.join('\n')}`
  ].filter(Boolean).join('\n\n')
}

const rulesText = sound => [`steps 0 to ${sound.steps - 1}`, `notes ${sound.notes.join(', ')}`, `at most ${sound.max} hits`,
  sound.must.length && `always hits on steps ${sound.must.join(', ')} of a bar`,
  sound.avoid.length && `never a hit on steps ${sound.avoid.join(', ')} of a bar`,
  sound.complexity !== null && `Complexity knob, starts at ${sound.complexity}: the hits with from up to ${sound.complexity} must be a complete pattern`
    + `${sound.complexity > 0 ? ', at 0 only a sparse core of it plays' : ''}, and 3 to 6 more hits with from above ${sound.complexity} make it busier step by step`].filter(Boolean).join('; ')
const trackText = (track, playing) => `Track: ${track.genre ?? 'techno'}, ${track.tempo} BPM${playing?.mood ? `, scale mood "${playing.mood}"` : ''}.`
const besideText = (playing, slots) => {
  const beside = (playing?.sounds ?? []).filter(s => !slots.includes(s.slot) && s.steps)
  return beside.length ? `Playing beside it now, x = a hit, one character per 16th:\n${beside.map(s => `${s.steps} ${s.name}`).join('\n')}` : 'Nothing else plays now.'
}
export const buildPrompt = ({ sound, sounds, track, playing, settings, prompt, events, count = sound.count, avoid = [] }) => {
  const history = historyText(events, sound, sounds)
  return [
    trackText(track, playing),
    sound.fresh ? `Write whole stems for the ${sound.column} column: each one a new sound and the pattern it plays. ${sound.role}\nRules for the patterns: ${rulesText(sound)}.\n\n${soundManual(sound)}`
      : `Sound: ${sound.name} (${sound.column} column). ${sound.role}\nRules: ${rulesText(sound)}.`,
    besideText(playing, sound.pads ?? [sound.slot]),
    history ? `<history>\n${history}\n</history>` : 'No history yet for this sound: spread out, so that the ranking tells you something.',
    `Settings now: ${settingsText(settings)}.`,
    prompt && `<instruction>${prompt}</instruction>`,
    avoid.length && `Already in this round, do not repeat: ${avoid.map(describe).join(' ; ')}`,
    `Write ${count} ${sound.fresh ? 'stems. Their sounds must differ clearly: other waves, filters and envelopes, not one patch with small changes. The pattern fits its sound. They' : 'patterns. They'} must differ clearly from each other and from every pattern in the history.`
      + (history && count === sound.count ? ` Let ${count - Math.floor(count / 3)} follow what the history says they like, and make the rest surprises that still keep the settings.` : '')
  ].filter(Boolean).join('\n\n')
}

// one pattern for each sound of a column, to play together; have: those written already
export const buildColumnPrompt = ({ column, sounds, track, playing, settings, prompt, events, have = [] }) => {
  const own = soundsOf(sounds, column), slots = own.map(s => s.slot), missing = own.filter(s => !have.some(p => p.slot === s.slot))
  const best = own.flatMap(s => replay(events, s.slot).patterns.filter(p => p.rounds > 0 && p.score > START).slice(0, 3)
    .map(p => `- ${s.name} ${quoted(p.name)}, score ${p.score}: ${describeHits(p.hits)}${p.notes.length ? ` (they said: ${p.notes.slice(-2).map(quoted).join(' ')})` : ''}`))
  const notes = otherNotes(events, sounds, () => false)
  const past = events.filter(e => e.type === 'round' && e.unit === 'column' && e.column === column).slice(-3)
    .map(r => `- ${r.patterns.map(p => `${own.find(s => s.slot === p.slot)?.name}: ${describeHits(p.hits)}`).join('  +  ')}`)
  const history = [
    best.length && `Best patterns of these sounds, by score (every pattern starts at ${START}):\n${best.join('\n')}`,
    groupsText(events, sounds, of => of.every(slot => slots.includes(slot))),
    past.length && `The last columns you wrote, do not repeat them:\n${past.join('\n')}`,
    notes.length && `Notes:\n${notes.join('\n')}`
  ].filter(Boolean).join('\n\n')
  return [
    trackText(track, playing),
    `Write the whole ${column} column: one pattern for each of these sounds.\n${missing.map(s => `- slot ${quoted(s.slot)}, ${s.name}: ${s.role} Rules: ${rulesText(s)}.`).join('\n')}`,
    have.length && `Already written for this column, fit the others to them:\n${have.map(p => `- ${own.find(s => s.slot === p.slot).name}: ${describeHits(p.hits)}`).join('\n')}`,
    besideText(playing, slots),
    history ? `<history>\n${history}\n</history>` : 'No history yet for this column.',
    `Settings now, for the column as a whole: ${settingsText(settings)}.`,
    prompt && `<instruction>${prompt}</instruction>`,
    'All of them play at the same time, so make one groove out of them: they answer each other, leave each other room, and rarely accent the same step. One or two lead, the others stay simple. '
      + `Give exactly one pattern per slot listed (${missing.map(s => quoted(s.slot)).join(', ')}).`
  ].filter(Boolean).join('\n\n')
}
