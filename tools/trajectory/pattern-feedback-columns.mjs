// Whole columns for pattern feedback (docs/features/pattern-feedback.md, "Whole columns"), without files, network or DOM: what a column
// is worth, how one is drawn from the stems heard so far, how one of its pads is swapped, and what that teaches.
//   stem     a pattern of the history with its slot (a pad's own sound, or new:<column>)
//   column   stems with the pad (slot) each one plays on: [{ …pattern, slot, pad }]; an own pattern sits on its own pad, a new sound on any
//   score    S = Σ a (stem) + Σ b (pair) + d (this column only), in the points of the stems' scores
//   event    lines of the history beside those of pattern-feedback-core.mjs:
//            { type: 'round', …, unit: 'column', mode: 'draw', column, patterns: [stem with pad] }
//            { type: 'swap', at, round, pad, out: id, in: stem with pad, by: 'draw' | 'claude', text }     one pad of it changed
//            { type: 'back', at, round }     the last swap taken back       { type: 'keep', at, round }     the column as it is now is good
// The stems' own scores (Elo) are only read here, never changed.
import { START, besideText, describeHits, graphOf, historyText, replay, rulesText, schemaOf, trackText } from './pattern-feedback-core.mjs'
import { describeSound, soundManual } from './pattern-feedback-sounds.mjs'

// how much a stem's own score counts in company, what full masking costs, and how far each part usually strays from that (points)
const OWN = 0.25, MASKING = -25, SPREAD = { stem: 30, pair: 15, masking: 20, column: 40 }
const SCALE = 400 / Math.log(10)
const HEAT = 10, SWEEPS = 6, SHORTLIST = 12
const sum = list => list.reduce((a, b) => a + b, 0)
const pairsOf = ids => ids.flatMap((a, i) => ids.slice(i + 1).map(b => [a, b]))
export const columnKey = ids => [...ids].sort().join('|')

// --- what may stand where ---
export const padsOf = (sounds, column) => sounds.find(s => s.column === column && s.fresh)?.pads ?? sounds.filter(s => s.column === column).map(s => s.slot)
// the stems of a column's history; same: two with the same value never share a column
export const poolOf = (events, sounds, column) => sounds.filter(s => s.column === column).flatMap(s => replay(events, s.slot).patterns.filter(p => !p.own)
  .map(({ met, settings, prompt, ...p }) => ({ ...p, slot: s.slot, same: p.sound ? describeSound(p.sound) : s.slot })))
const fits = (stem, pad) => stem.slot === pad || !!stem.sound
// null, or why no column can be drawn yet
export const missing = (pool, pads) => {
  const needed = pads.length * 2, bare = pads.filter(pad => !pool.some(p => p.slot === pad)), fresh = new Set(pool.filter(p => p.sound).map(p => p.same)).size
  if (pool.length < needed) return `Needs ${needed} stems of this column to draw from, it has ${pool.length}. Generate some on Pad first.`
  if (fresh < bare.length) return `Needs ${bare.length} new sounds for the pads without a pattern, it has ${fresh}. Generate some on Pad first.`
  return null
}

// --- masking: two stems on the same steps in the same register ---
const NOTE = { 2: 65.4, 3: 130.8, 4: 261.6, 5: 523.3 }
// where a stem mostly sounds, in octaves
const registerOf = (stem, sound) => {
  if (!stem.sound) return Math.log2(sound?.register ?? 200)
  const { osc1, osc2, tone, noise, click, filter } = stem.sound, cutoff = 30 * 600 ** filter.cutoff
  if (tone) {
    const parts = [[tone.level, 25 * 64 ** tone.pitch], [noise.level, 100 * 120 ** noise.colour], [click.level / 2, 2000]].filter(([level]) => level)
    return sum(parts.map(([level, hz]) => level * Math.log2(hz))) / sum(parts.map(([level]) => level))
  }
  const base = Math.log2((NOTE[sound?.octave] ?? 130.8)) + (osc2.level > osc1.level ? osc2 : osc1).tune / 12 + sum(stem.hits.map(h => h.note)) / stem.hits.length / 7
  return base + 0.35 * Math.max(0, Math.log2(cutoff) - base)
}
const accents = hits => {
  const steps = Array(16).fill(0)
  for (const h of hits) steps[h.step % 16] = Math.max(steps[h.step % 16], h.vel)
  const size = Math.hypot(...steps) || 1
  return steps.map(v => v / size)
}
export const maskingOf = (stems, sounds) => {
  const known = new Map(stems.map(p => [p.id, { steps: accents(p.hits), at: registerOf(p, sounds.find(s => s.slot === p.slot)) }]))
  return (a, b) => {
    const x = known.get(a), y = known.get(b)
    return x && y ? sum(x.steps.map((v, i) => v * y.steps[i])) * Math.exp(-((x.at - y.at) ** 2) / (2 * 0.6 ** 2)) : 0
  }
}

// --- the columns of the history ---
// { rounds: Map id → { round, patterns, versions, refused, kept }, wins: [[better ids, worse ids]], kept: [{ key, round, patterns }] latest first }
// A swap proves nothing by itself: Keep says that the column is better than each version since the last Keep, Back that the one before was.
export const columnHistory = (events, column) => {
  const rounds = new Map(), wins = [], kept = new Map(), ids = patterns => patterns.map(p => p.id)
  for (const e of events) {
    if (e.type === 'round' && e.unit === 'column' && e.column === column) {
      const patterns = e.patterns.map(p => ({ ...p, pad: p.pad ?? p.slot }))
      rounds.set(e.round, { round: e, patterns, versions: [], refused: [] })
      continue
    }
    const r = rounds.get(e.round)
    if (!r) continue
    if (e.type === 'swap') {
      r.versions.push(r.patterns)
      r.patterns = r.patterns.map(p => p.pad === e.pad ? e.in : p)
    }
    if (e.type === 'back' && r.versions.length) {
      const before = r.versions.pop()
      wins.push([ids(before), ids(r.patterns)])
      r.refused.push(r.patterns)
      r.patterns = before
    }
    if (e.type === 'keep') {
      const key = columnKey(ids(r.patterns))
      for (const v of r.versions.slice(r.from ?? 0)) if (columnKey(ids(v)) !== key) wins.push([ids(r.patterns), ids(v)])
      r.from = r.versions.length
      kept.delete(key)
      kept.set(key, { key, round: e.round, patterns: r.patterns })
    }
    if (r.from > r.versions.length) r.from = r.versions.length
  }
  for (const r of rounds.values()) r.kept = kept.has(columnKey(ids(r.patterns)))
  return { rounds, wins, kept: [...kept.values()].reverse() }
}

// --- learning ---
// solves m x = v
const solve = (m, v) => {
  const n = v.length, a = m.map((row, i) => [...row, v[i]])
  for (let c = 0; c < n; c++) {
    let best = c
    for (let r = c + 1; r < n; r++) if (Math.abs(a[r][c]) > Math.abs(a[best][c])) best = r
    ;[a[c], a[best]] = [a[best], a[c]]
    for (let r = c + 1; r < n; r++) {
      const f = a[r][c] / a[c][c]
      if (f) for (let k = c; k <= n; k++) a[r][k] -= f * a[c][k]
    }
  }
  const x = Array(n).fill(0)
  for (let r = n - 1; r >= 0; r--) x[r] = (a[r][n] - sum(a[r].slice(r + 1, n).map((k, i) => k * x[r + 1 + i]))) / a[r][r]
  return x
}
// The a, b and d that explain every verdict while straying as little as possible from where they start: the maximum of the
// log likelihood minus the squared distance. own: id → where a starts; masking(id, id); wins: [[better ids, worse ids, weight = 1]];
// groups: [{ ids, fits }], evidence on the sum of the group's pairs alone. → { stem(id), pair(id, id), score(ids) }
export const learn = ({ own, masking, wins = [], groups = [] }) => {
  const items = [], index = new Map()
  const at = (ids, group) => {
    const key = `${group ? 'g' : 'c'}${columnKey(ids)}`
    if (!index.has(key)) { index.set(key, items.length); items.push({ ids, group, mask: sum(pairsOf(ids).map(([a, b]) => masking(a, b))) }) }
    return index.get(key)
  }
  // one verdict: hi - lo is above 0 on a logistic scale; lo null = against nothing
  const verdicts = [...wins.map(([better, worse, weight = 1]) => ({ hi: at(better), lo: at(worse), weight, scale: SCALE })),
    ...groups.map(({ ids, fits }) => ({ hi: at(ids, true), lo: null, sign: fits ? 1 : -1, weight: 1, scale: SPREAD.pair * Math.sqrt(ids.length * (ids.length - 1) / 2) }))]
  const start = ({ ids, group, mask }) => (group ? 0 : sum(ids.map(own))) + MASKING * mask
  const shared = (x, y) => {
    const o = x.ids.filter(id => y.ids.includes(id)).length
    return (x.group || y.group ? 0 : SPREAD.stem ** 2 * o) + SPREAD.pair ** 2 * o * (o - 1) / 2 + SPREAD.masking ** 2 * x.mask * y.mask + (x === y && !x.group ? SPREAD.column ** 2 : 0)
  }
  const n = items.length, k = items.map(x => items.map(y => shared(x, y))), first = items.map(start)
  let now = [...first], pull = Array(n).fill(0)
  for (let round = 0; n && round < 30; round++) {
    const slope = Array(n).fill(0), bend = Array.from({ length: n }, () => Array(n).fill(0))
    for (const { hi, lo, sign = 1, weight, scale } of verdicts) {
      const p = 1 / (1 + Math.exp(-sign * (now[hi] - (lo === null ? 0 : now[lo])) / scale)), g = sign * weight * (1 - p) / scale, h = weight * p * (1 - p) / scale ** 2
      slope[hi] += g; bend[hi][hi] += h
      if (lo !== null) { slope[lo] -= g; bend[lo][lo] += h; bend[hi][lo] -= h; bend[lo][hi] -= h }
    }
    const moved = now.map((v, i) => v - first[i])
    pull = solve(bend.map((row, i) => k.map((_, j) => sum(row.map((w, m) => w ? w * k[m][j] : 0)) + (i === j ? 1 : 0))), bend.map((row, i) => sum(row.map((w, j) => w * moved[j])) + slope[i]))
    const next = first.map((v, i) => v + sum(k[i].map((w, j) => w * pull[j])))
    const step = Math.max(...next.map((v, i) => Math.abs(v - now[i])))
    now = next
    if (step < 0.01) break
  }
  const masked = MASKING + SPREAD.masking ** 2 * sum(items.map((x, i) => x.mask * pull[i]))
  const stem = id => own(id) + SPREAD.stem ** 2 * sum(items.map((x, i) => !x.group && x.ids.includes(id) ? pull[i] : 0))
  const pair = (a, b) => masked * masking(a, b) + SPREAD.pair ** 2 * sum(items.map((x, i) => x.ids.includes(a) && x.ids.includes(b) ? pull[i] : 0))
  const cached = f => { const seen = new Map(); return (...ids) => { const key = columnKey(ids); if (!seen.has(key)) seen.set(key, f(...ids)); return seen.get(key) } }
  const one = cached(stem), two = cached(pair)
  return { stem: one, pair: two, score: ids => sum(ids.map(id => one(id))) + sum(pairsOf(ids).map(([a, b]) => two(a, b)))
    + (index.has(`c${columnKey(ids)}`) ? SPREAD.column ** 2 * pull[index.get(`c${columnKey(ids)}`)] : 0) }
}
// what this history says about the stems of a column
export const columnModel = (events, sounds, column) => {
  const pool = poolOf(events, sounds, column), known = new Map(pool.map(p => [p.id, p])), history = columnHistory(events, column)
  const own = id => { const p = known.get(id); return p?.rounds ? OWN * (p.score - START) : 0 }
  const groups = graphOf(events).groups.filter(g => g.ids.every(id => known.has(id)))
  const { wins } = history
  return { pool, history, pads: padsOf(sounds, column), model: learn({ own, masking: maskingOf(pool, sounds), wins: wins.filter(w => w.flat().every(id => known.has(id))), groups }) }
}
export const columnScore = (model, patterns) => Math.round(START + model.score(patterns.map(p => p.id)))

// --- drawing ---
const pickBy = (list, weight, random) => {
  const values = list.map(weight), top = Math.max(...values), odds = values.map(v => Math.exp((v - top) / HEAT))
  let at = random() * sum(odds)
  const i = odds.findIndex(w => (at -= w) < 0)
  return list[i < 0 ? list.length - 1 : i]
}
// what may take a pad beside the stems that stay, with its worth there, best first
export const candidates = ({ pool, model }, pad, stay, without = []) => pool
  .filter(p => fits(p, pad) && !without.includes(p.id) && !stay.some(s => s.id === p.id || s.same === p.same))
  .map(stem => ({ stem, worth: model.stem(stem.id) + sum(stay.map(s => model.pair(stem.id, s.id))) })).sort((a, b) => b.worth - a.worth)
const drawOne = (found, random) => found.length ? pickBy(found, c => c.worth, random).stem : null
// a random column: every pad drawn anew given the others, a few times over; the better a stem fits there, the likelier
export const drawColumn = (from, { random = Math.random } = {}) => {
  const { pool, pads, history } = from, why = missing(pool, pads), on = new Map()
  if (why) throw new Error(why)
  const shuffled = list => list.map(x => [random(), x]).sort((a, b) => a[0] - b[0]).map(([, x]) => x)
  const others = pad => [...on].filter(([at]) => at !== pad).map(([, stem]) => stem)
  // first the pads that only a new sound can fill
  const own = pad => pool.some(p => p.slot === pad)
  const order = shuffled(pads).sort((a, b) => own(a) - own(b)), even = { pool, model: { stem: () => 0, pair: () => 0 } }
  for (const pad of order) on.set(pad, drawOne(candidates(own(pad) ? { ...even, pool: pool.filter(p => p.slot === pad) } : even, pad, others(pad)), random))
  for (let i = 0; i < SWEEPS; i++) for (const pad of shuffled(pads)) on.set(pad, drawOne(candidates(from, pad, others(pad)), random))
  // a new sound goes back to the pad it was heard on last: the pads have a reverb and echo of their own
  const homes = new Map()
  for (const { patterns } of history.rounds.values()) for (const p of patterns) homes.set(p.id, p.pad)
  const free = pads.filter(pad => on.get(pad).sound), moving = free.map(pad => on.get(pad))
  for (const pad of free) on.delete(pad)
  for (const stem of [...moving]) if (free.includes(homes.get(stem.id)) && !on.has(homes.get(stem.id))) { on.set(homes.get(stem.id), stem); moving.splice(moving.indexOf(stem), 1) }
  for (const pad of free) if (!on.has(pad)) on.set(pad, moving.shift())
  return pads.map(pad => toStem(on.get(pad), pad))
}
export const toStem = ({ id, name, why, hits, sound, knobs, slot }, pad) => ({ id, name, why, hits, ...sound && { sound }, ...knobs && { knobs }, slot, pad })
// what was tried on this pad beside the same others: it does not come again
export const triedOn = ({ patterns, versions, refused }, pad) => {
  const others = list => columnKey(list.filter(p => p.pad !== pad).map(p => p.id))
  return [patterns, ...versions, ...refused].filter(v => others(v) === others(patterns)).map(v => v.find(p => p.pad === pad).id)
}
export const stayOf = ({ pool }, patterns, pad) => patterns.filter(p => p.pad !== pad).map(p => pool.find(s => s.id === p.id))
export const drawSwap = (from, now, pad, { random = Math.random } = {}) => {
  const tried = triedOn(now, pad), stay = stayOf(from, now.patterns, pad)
  const stem = drawOne(candidates(from, pad, stay, tried), random)
  if (!stem) throw new Error('No other stem is left for this pad: write what you want and Claude makes one')
  return toStem(stem, pad)
}

// --- a swap with words: Claude picks one of the likeliest, or writes one ---
export const swapSound = (sounds, column, pad) => sounds.find(s => s.column === column && s.fresh) ?? sounds.find(s => s.slot === pad)
export const swapSchema = sound => {
  const { items } = schemaOf(sound).properties.patterns
  return { type: 'object', additionalProperties: false, required: ['pick', 'patterns'], properties: { pick: { type: 'string' }, patterns: { type: 'array', items } } }
}
const show = p => `${JSON.stringify(p.name)}: ${describeHits(p.hits)}${p.sound ? `\n  its sound: ${describeSound(p.sound)}` : ''}`
const swapTexts = (events, column) => {
  const rounds = new Set(events.filter(e => e.type === 'round' && e.column === column).map(e => e.round)), { patterns } = graphOf(events)
  return events.filter(e => e.type === 'swap' && e.text && rounds.has(e.round)).slice(-8).map(e => `- ${JSON.stringify(patterns.get(e.out)?.name ?? '?')} was swapped out: ${JSON.stringify(e.text)}`)
}
export const buildSwapPrompt = ({ from, now, pad, text, sounds, column, track, playing, events }) => {
  const sound = swapSound(sounds, column, pad), stay = stayOf(from, now.patterns, pad), out = now.patterns.find(p => p.pad === pad)
  const list = candidates(from, pad, stay, triedOn(now, pad)).slice(0, SHORTLIST), nameOf = p => p.sound ? '' : `${sounds.find(s => s.slot === p.slot)?.name}, `
  const told = swapTexts(events, column), history = [historyText(events, sound, sounds), told.length && `Swapped out of a column before:\n${told.join('\n')}`].filter(Boolean).join('\n\n')
  return [
    trackText(track, playing),
    `The musician plays a whole ${column} column: ${now.patterns.length} stems at the same time, one per pad. One of them has to go, and you give the one that replaces it.`,
    `These stay:\n${stay.map(p => `- ${nameOf(p)}${show(p)}`).join('\n')}`,
    `This one goes:\n- ${nameOf(out)}${show(out)}`,
    besideText(playing, padsOf(sounds, column)),
    history && `<history>\n${history}\n</history>`,
    list.length && `Stems they know that could take its place, the likeliest first:\n${list.map(({ stem }) => `- id ${JSON.stringify(stem.id)}, score ${stem.score}, ${nameOf(stem)}${show(stem)}`).join('\n')}`,
    `If you write a new one: ${sound.fresh ? `a new sound and the pattern it plays. ${sound.role}` : `a pattern for ${sound.name}. ${sound.role}`}\nRules for the pattern: ${rulesText(sound)}.${sound.fresh ? `\n\n${soundManual(sound)}` : ''}`,
    `<instruction>${text}</instruction>`,
    'The instruction says what is wrong or what they want instead. If one of the known stems does that, set pick to its id and leave patterns empty. Otherwise set pick to "" and give exactly one pattern. '
      + 'It has to work with the stems that stay: leave them room, do not hit their accents in their register, and do not repeat any of them.'
  ].filter(Boolean).join('\n\n')
}
