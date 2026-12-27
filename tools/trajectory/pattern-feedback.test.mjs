// Pattern feedback (pattern-feedback-core.mjs, pattern-feedback.mjs): what the model may send, the scores, the compete draw, the history
// file and the routes, with a stand-in for Claude and SuperCollider.
import { test } from 'node:test'
import assert from 'node:assert/strict'
import fs from 'fs'
import http from 'http'
import os from 'os'
import path from 'path'
import { find } from './catalogue.mjs'
import { bestBrightness, gainFor, listenAll, readWav } from './pattern-feedback-master.mjs'
import { START, buildPrompt, cleanHits, cleanRating, drawRound, feedbackColumns, feedbackSounds, graphOf, newPatterns, pairKey, replay, scoreRound, toDeal, toItem } from './pattern-feedback-core.mjs'
import { candidates, columnHistory, columnModel, drawColumn, learn, maskingOf, padsOf } from './pattern-feedback-columns.mjs'
import { KINDS, SETUPS, cleanSound, soundLine, soundParams } from './pattern-feedback-sounds.mjs'
import { askClaude, createPatternFeedback, readEvents } from './pattern-feedback.mjs'
import { addUsage, costTotals, usageOf } from './pattern-feedback-cost.mjs'
import { costText, countText, diffText, moveRank, padNote, sayGroup, tieRank, toggleRank } from './pattern-feedback-ui.mjs'

const TRACK = '021-launchpad-awakening'
const instrument = JSON.parse(fs.readFileSync(find(TRACK).path, 'utf8'))
const sounds = feedbackSounds(instrument), sound = slot => sounds.find(s => s.slot === slot)
const hit = (step, vel = 0.7, note = 0) => ({ step, vel, note, len: 1, late: 0 })
const six = seed => Array.from({ length: 6 }, (_, i) => ({ name: `p${seed}-${i}`, why: 'because', hits: [hit(2 + i, 0.9), hit(10, 0.3 + i / 10), hit((seed % 5) + 9, 0.5)] }))
const ids = ['a', 'b', 'c', 'd', 'e', 'f']
const tmp = () => fs.mkdtempSync(path.join(os.tmpdir(), 'ce-feedback-'))

test('hits are held to the rules of the sound', () => {
  assert.deepEqual(cleanHits([hit(1), hit(4, 0.2)], sound('1:1')).map(h => h.step), [0, 1, 4, 8, 12], 'the kick keeps its four')
  assert.deepEqual(cleanHits([hit(0), hit(3), hit(99), hit(5, 0)], sound('1:2')).map(h => h.step), [3], 'the ghost stays off the kick')
  assert.deepEqual(cleanHits([hit(19, 0.7, 5)], sound('b:5')).map(h => [h.step, h.note]), [[19, 0]], 'a bass plays the root only')
  assert.equal(cleanHits([hit(4)], sound('b:5')), null)
  assert.equal(cleanHits('no list', sound('1:6')), null)
})
test('patterns heard before and doubles are left out', () => {
  const raw = six(1), first = newPatterns([...raw, raw[0]], sound('1:6'), { round: 'r1' })
  assert.equal(first.length, 6)
  assert.equal(new Set(first.map(p => p.id)).size, 6)
})
test('every sound gets its patterns in the form its stem reads', () => {
  for (const s of sounds.filter(x => !x.fresh)) {
    const step = s.steps > 16 ? 23 : 7
    const item = toItem({ name: 'x', hits: cleanHits([hit(7), hit(step, 1)], s) }, s)
    if (s.form === 'rows') { assert.ok(item.rows.every(row => row.length === 6)); continue }
    assert.equal(item.accents.length, s.steps)
    // the pattern is whole where the Complexity knob starts, more joins above, and a bass is sparser below
    const heard = at => item.accents.map((_, i) => i).filter(i => (step === i || i === 7 || item.joins[i] > 0) && item.joins[i] <= at).length
    if (s.complexity === null) assert.ok(item.joins.every(from => from === 0))
    else { assert.ok(item.joins[7] <= s.complexity && heard(1) > heard(s.complexity)) }
    const written = JSON.stringify(item.lines ?? item.notes)
    assert.ok(written.includes('0') && written.includes('~'), s.slot)
  }
})

// tools/sc-test/feedback-items.json: what SuperCollider's own check deals onto the pads (run.scd), per sound two patterns and the
// steps they play. Written anew with CE_WRITE_FIXTURE=1.
test('the SuperCollider check deals what this code sends', () => {
  const file = new URL('../sc-test/feedback-items.json', import.meta.url)
  const rounds = sounds.filter(s => !s.fresh).map(s => {
    const patterns = [[1, 6, 11, 14, 22, 27], [3, 9, 10, 15, 18, 25]].map((steps, i) => ({ name: `take ${i}`, hits: cleanHits(steps.map((step, j) => hit(step, 0.9 - j / 10, s.notes.at(-1 - i) ?? 0)), s) }))
    return { round: 'r1', slot: s.slot, form: s.form, items: patterns.map(p => toItem(p, s)), steps: patterns.map(p => p.hits.map(h => h.step)) }
  })
  if (process.env.CE_WRITE_FIXTURE) fs.writeFileSync(file, `[\n${rounds.map(r => JSON.stringify(r)).join(',\n')}\n]\n`)
  assert.deepEqual(JSON.parse(fs.readFileSync(file, 'utf8')), rounds)
})

test('a round moves the winner up, the last down, and the points stay in the round', () => {
  const next = scoreRound(new Map(), ids, ids), scores = ids.map(id => next.get(id).score)
  assert.deepEqual([...scores].sort((a, b) => b - a), scores)
  assert.equal(Math.round(scores[0]), 1100)
  assert.ok(Math.abs(scores.reduce((a, b) => a + b, 0) - 6 * START) < 1e-6)
})
test('beating strong patterns counts more than beating weak ones', () => {
  const start = others => new Map(ids.map(id => [id, { score: id === 'a' ? 1000 : others, rounds: 4 }]))
  const gain = others => scoreRound(start(others), ids, ids).get('a').score - 1000
  assert.ok(gain(1200) > 2 * gain(800))
})
test('unranked patterns lose to ranked ones and are not compared with each other', () => {
  const next = scoreRound(new Map(), ids, ['c'])
  assert.ok(next.get('c').score > START)
  assert.equal(next.get('a').score, next.get('b').score)
  assert.equal(scoreRound(new Map(), ids, []).size, 0)
})
test('a tie is a draw: equal scores from equal scores, and the weaker one gains on the stronger', () => {
  const next = scoreRound(new Map(), ids, [['a', 'b'], ['c'], ['d', 'e', 'f']])
  assert.equal(next.get('a').score, next.get('b').score)
  assert.ok(next.get('b').score > next.get('c').score && next.get('c').score > next.get('d').score)
  const uneven = scoreRound(new Map([['a', { score: 1200, rounds: 5 }], ['b', { score: 1000, rounds: 5 }]]), ['a', 'b'], [['a', 'b']])
  assert.ok(uneven.get('a').score < 1200 && uneven.get('b').score > 1000)
  assert.throws(() => cleanRating({ order: [['a', 'b'], ['a']] }, ids))
})
const history = (count, slot = '1:6') => Array.from({ length: count }, (_, n) => {
  const patterns = newPatterns(six(n), sound(slot), { round: `${slot}-${n}` })
  return [{ type: 'round', round: `${slot}-${n}`, slot, mode: 'generate', settings: { energy: 5, groove: 5, mood: 3 }, prompt: 'more space', patterns },
    { type: 'rating', round: `${slot}-${n}`, order: patterns.map(p => p.id), notes: { [patterns[0].id]: 'love the gap' }, group: 'too busy' }]
}).flat()
test('the last rating of a round counts, notes alone change no score', () => {
  const [round, rating] = history(1), last = round.patterns.at(-1).id
  assert.equal(replay([round, rating, { ...rating, order: [last] }], '1:6').patterns[0].id, last)
  assert.ok(replay([round, { ...rating, order: [] }], '1:6').patterns.every(p => p.score === START && p.rounds === 0))
  assert.equal(replay([round, rating], 's:1').patterns.length, 0)
})
test('compete draws six different ones from the better half, the best most often', () => {
  assert.throws(() => drawRound(replay([], '1:6')), /needs 6/)
  const past = replay(history(5), '1:6'), rank = new Map(past.patterns.map((p, i) => [p.id, i])), seen = new Map()
  for (let n = 0; n < 300; n++) {
    const drawn = drawRound(past)
    assert.equal(new Set(drawn.map(p => p.id)).size, 6)
    for (const p of drawn) { assert.ok(rank.get(p.id) < 15); seen.set(p.id, (seen.get(p.id) ?? 0) + 1) }
  }
  const count = i => seen.get(past.patterns[i].id) ?? 0
  assert.ok(count(0) + count(1) > count(13) + count(14))
})
test('the prompt carries the settings, the instruction, what plays and the feedback', () => {
  const text = buildPrompt({ sound: sound('1:6'), sounds, track: instrument, settings: { energy: 8, groove: 2, mood: 1 }, prompt: 'leave the 4 empty',
    playing: { mood: 'Tight', sounds: [{ slot: '1:1', name: 'kick', steps: 'x...x...x...x...' }] }, events: [...history(2), ...history(1, 's:2')] })
  for (const part of ['energy 8, groove 2, mood 1', 'leave the 4 empty', 'x...x...x...x... kick', 'love the gap', 'shaker: "too busy"', '134 BPM']) assert.ok(text.includes(part), part)
})
test('a rating names only patterns of its round', () => {
  assert.throws(() => cleanRating({ order: ['x'] }, ids))
  assert.throws(() => cleanRating({ order: ['a', 'a'] }, ids))
  assert.throws(() => cleanRating({}, ids), /Nothing to save/)
  assert.deepEqual(cleanRating({ order: ['b'], notes: { a: ' too  busy ', x: 'no' } }, ids), { order: [['b']], notes: { a: 'too busy' }, group: '' })
})
test('rank boxes and pads', () => {
  assert.deepEqual(toggleRank(toggleRank(toggleRank([], 'a'), 'b'), 'a'), [['b']])
  // a tie: a new one joins the last rank; taking one out leaves the other
  assert.deepEqual(tieRank([['a']], 'b'), [['a', 'b']])
  // + and -: into a tie, out of it again, nothing beyond the ends
  const up = moveRank([['a'], ['b'], ['c']], 'b', 1)
  assert.deepEqual(up, [['a', 'b'], ['c']])
  assert.deepEqual(moveRank(up, 'b', 1), [['b'], ['a'], ['c']])
  assert.deepEqual(moveRank(up, 'b', -1), [['a'], ['b'], ['c']])
  assert.deepEqual(moveRank([['a'], ['b']], 'b', -1), [['a'], ['b']])
  assert.deepEqual(tieRank([], 'a'), [])
  assert.deepEqual(toggleRank([['a', 'b'], ['c']], 'a'), [['b'], ['c']])
  assert.equal(padNote(2, 0), 82)
  assert.equal(padNote(2, 5), 32)
  assert.equal(sayGroup(['a', 'c'], [{ ids: ['c', 'a'], fits: true }]), true)
  assert.equal(sayGroup(['a', 'b'], [{ ids: ['c', 'a'], fits: true }]), null)
})

const serve = async (options, use) => {
  const dir = tmp(), dealt = [], moves = []
  const sc = { loadedTrack: () => TRACK, feedbackSounds: async () => ({ sounds: [] }), dealFeedback: async round => { dealt.push(round) }, feedbackKnobs: async () => [], sendFeedback (...move) { moves.push(move) }, ...options.sc }
  let clock = 1
  const feedback = createPatternFeedback({ find, getSc: () => sc, dir: () => dir, now: () => clock += 1000, ...options })
  const server = http.createServer((q, r) => feedback.handle(q, r, new URL(q.url, 'http://localhost'), () => options.own ?? true))
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve))
  const call = async (name, body) => {
    const response = await fetch(`http://127.0.0.1:${server.address().port}/feedback/${name}`, body && { method: 'POST', body: JSON.stringify(body) })
    return { status: response.status, ...await response.json() }
  }
  try { await use({ call, dealt, moves, file: path.join(dir, TRACK + '.jsonl') }) } finally { server.close(); fs.rmSync(dir, { recursive: true }) }
}
test('generate, rank, compete: every round is kept and goes on the pads', async () => {
  let n = 0
  const prompts = []
  await serve({ ask: async prompt => { prompts.push(prompt); return { patterns: six(n++) } } }, async ({ call, dealt, file }) => {
    const track = TRACK, slot = '1:6'
    assert.equal((await call('compete', { track, slot })).status, 409)
    const first = await call('generate', { track, slot, energy: 7, prompt: 'dry' })
    assert.equal(first.round.patterns.length, 6)
    assert.equal(dealt[0].items.length, 6)
    const order = first.round.patterns.map(p => p.id).reverse()
    const rated = await call('rate', { track, round: first.round.round, order, notes: { [order[0]]: 'yes, this one' } })
    assert.equal(rated.patterns[0].id, order[0])
    assert.equal(rated.ready, true)
    // what the round changed, best first
    assert.equal(rated.diffs[order[0]], rated.patterns[0].score - START)
    assert.ok(rated.diffs[order.at(-1)] < 0)
    assert.deepEqual([38, -12, 0].map(diffText), ['+38', '−12', '±0'])
    // corrected later: one place down and up again, and the ends stay the ends
    const top = async by => { const moved = await call('move', { track, slot, id: order[0], by }); return moved.patterns?.findIndex(p => p.id === order[0]) }
    assert.equal(await top(-1), 1)
    assert.equal(await top(-1), 2)
    assert.equal(await top(1), 1)
    assert.equal(await top(1), 0)
    assert.equal((await call('move', { track, slot, id: order[0], by: 1 })).status, 409)
    await call('generate', { track, slot })
    assert.ok(prompts.at(-1).includes('yes, this one'), 'the next prompt carries the feedback')
    const drawn = await call('compete', { track, slot })
    assert.equal(drawn.round.mode, 'compete')
    assert.ok(drawn.round.patterns.every(p => order.includes(p.id)))
    assert.deepEqual(readEvents(file).map(e => e.type), ['round', 'rating', 'move', 'move', 'move', 'move', 'round', 'round'])
    // a line cut off by a crash costs only itself
    fs.appendFileSync(file, '{"type":"rou')
    await call('rate', { track, round: drawn.round.round, order: [order[0]] })
    assert.equal(readEvents(file).length, 9)
  })
})
test('groups build the graph: good and clashing pairs, the last word on the same pads counts', () => {
  const round = { type: 'round', round: 'g', slot: '1:6', patterns: ids.map(id => ({ id, hits: [hit(1)] })) }, said = (list, fits) => ({ type: 'group', round: 'g', ids: list, fits })
  const { edges, groups } = graphOf([round, said(['a', 'b', 'c'], true), said(ids, false)])
  assert.ok(edges.get(pairKey('a', 'b')).fit > 0 && edges.get(pairKey('a', 'e')).fit < 0)
  assert.equal(groups.length, 2)
  assert.equal(graphOf([round, said(['a', 'b'], true), said(['b', 'a'], null)]).groups.length, 0)
})
test('missing patterns are asked for once more; a stopped track gets none, another site neither', async () => {
  let asked = 0
  await serve({ ask: async () => ({ patterns: asked++ ? six(2) : six(1).slice(0, 4) }) }, async ({ call }) => {
    assert.equal((await call('generate', { track: TRACK, slot: '1:6' })).round.patterns.length, 6)
    assert.equal(asked, 2)
  })
  await serve({ sc: { loadedTrack: () => null } }, async ({ call }) => assert.match((await call('generate', { track: TRACK, slot: '1:6' })).error, /Press Play/))
  await serve({ own: false }, async ({ call }) => assert.equal((await call('state?track=' + TRACK)).status, 403))
})
test('Claude Code is asked without tools; its errors are told in plain words', async () => {
  const dir = tmp(), bin = path.join(dir, 'claude')
  const fake = body => fs.writeFileSync(bin, `#!/usr/bin/env node\nlet text = ''; process.stdin.on('data', c => text += c).on('end', () => { ${body} })\n`, { mode: 0o755 })
  try {
    fake(`const a = process.argv; console.log(JSON.stringify({ is_error: false, structured_output: { patterns: [], text, tools: a[a.indexOf('--tools') + 1] } }))`)
    assert.deepEqual(await askClaude('hello', { bin }), { patterns: [], text: 'hello', tools: '' })
    fake(`console.log(JSON.stringify({ is_error: true, result: 'Not logged in' })); process.exitCode = 1`)
    await assert.rejects(askClaude('x', { bin }), /not signed in/)
    fake(`setTimeout(() => {}, 20000)`)
    await assert.rejects(askClaude('x', { bin, timeout: 300 }), /no answer/)
    await assert.rejects(askClaude('x', { bin: null }), /not installed/)
  } finally { fs.rmSync(dir, { recursive: true }) }
})

// --- new sounds: the pads bring a sound each ---
const patch = (more = {}) => ({ osc1: { type: 'Saw', tune: 0, fold: 0, detune: 0.2, level: 0.8 }, osc2: { type: 'Square', tune: -12, fold: 0, detune: 0, level: 0.5 },
  filter: { type: 'Low-pass', cutoff: 0.45, resonance: 0.3, envAmount: 0.4, level: 1 }, env: { type: 'Gate', attack: 0, decay: 0.4, sustain: 0.3, level: 1 },
  lfo: { type: 'Sine', rate: 0, pitch: 0, cutoff: 0, level: 0 }, chorus: { type: 'Chorus', rate: 0, depth: 0, width: 0, level: 0 },
  drive: { type: 'Soft', amount: 0.3, tone: 0.5, bias: 0, level: 0.3 }, ...more })
const drumPatch = (more = {}) => ({ tone: { type: 'Sine', pitch: 0.7, bend: 0.1, bendTime: 0.1, level: 0.6 }, noise: { type: 'White', colour: 0.9, decay: 0.4, width: 0.7, level: 0.5 },
  click: { type: 'Noise', tone: 0.8, length: 0.2, repeat: 0, level: 0 }, env: { type: 'One-shot', attack: 0, decay: 0.4, sustain: 0, level: 1 },
  filter: { type: 'High-pass', cutoff: 0.5, resonance: 0.1, envAmount: 0, level: 1 }, drive: { type: 'Soft', amount: 0, tone: 0.5, bias: 0, level: 0 }, ...more })
const patchOf = (s, cutoff) => s.setup === 'drum' ? drumPatch({ noise: { type: 'White', colour: cutoff, decay: 0.4, width: 0.7, level: 0.5 } }) : patch({ filter: { type: 'Low-pass', cutoff, resonance: 0.3, envAmount: 0.4, level: 1 } })
const fresh = sounds.filter(s => s.fresh)

test('the machine described to Claude is the Sample Designer\'s', () => {
  const lib = JSON.parse(fs.readFileSync(new URL('../../sc/lab/samples/blocks.json', import.meta.url), 'utf8'))
  for (const [kind, { knobs, types }] of Object.entries(KINDS)) assert.deepEqual([knobs, types], [lib.kinds[kind].knobs.map(k => k.key), lib.kinds[kind].types], kind)
  for (const [setup, blocks] of Object.entries(SETUPS)) assert.deepEqual(blocks, Object.fromEntries(lib.setups[setup].blocks.map(b => [b.id, b.kind])))
})
test('a new sound is held to what the machine and the column can take', () => {
  const bass = { setup: 'synth', column: 'bass' }
  assert.equal(cleanSound(null, bass), null)
  assert.equal(cleanSound(patch({ osc1: { level: 0 }, osc2: { level: 0 } }), bass), null, 'no source, no sound')
  const odd = cleanSound(patch({ osc1: { type: 'Organ', tune: -10, level: 9 }, filter: { type: 'High-pass', cutoff: 0, resonance: 1, level: 0 } }), bass)
  assert.deepEqual([odd.osc1.type, odd.osc1.tune, odd.osc1.level], ['Saw', 0, 1], 'one oscillator plays the note')
  assert.deepEqual([odd.filter.type, odd.filter.cutoff, odd.filter.resonance, odd.filter.level], ['Low-pass', 0.2, 0.75, 1])
  for (const [setup, raw] of [['synth', patch()], ['drum', drumPatch()]]) {
    const params = soundParams(cleanSound(raw, { setup }), setup)
    assert.ok(Object.values(params).every(Number.isFinite), setup)
  }
  assert.equal(soundLine(cleanSound(patch(), bass)), 'Saw + Square −12, low-pass, soft drive')
})
test('new sounds sit on the column\'s pads with a strip, and stay out of the whole columns', () => {
  assert.deepEqual(fresh.map(s => [s.column, s.count]), [['tops', 6], ['bass', 6], ['melody', 6], ['harmony', 4]])
  assert.ok(!feedbackColumns(sounds).some(c => !sounds.some(s => s.column === c && !s.fresh)))
})
test('a track with new sounds of its own goes on with the history of the track they came from', async () => {
  // 022-a: its bass pads are stems of 021's history
  const made = find('022-a-basalt-wire'), instrument = JSON.parse(fs.readFileSync(made.path, 'utf8'))
  const pads = instrument.columns.find(c => c.name === 'bass').variants, ids = pads.map(v => v.made.id)
  assert.ok(feedbackColumns(feedbackSounds(instrument)).includes('bass'))
  const sc = { loadedTrack: () => made.id, feedbackSounds: async () => ({ sounds: [], guests: pads.map(v => ({ slot: v.slot, id: v.made.id })) }) }
  const own = i => ({ osc1: { type: 'Saw', tune: 0, level: 0.8 }, filter: { type: 'Low-pass', cutoff: 0.3 + 0.02 * i }, env: { type: 'One-shot', decay: 0.4 } })
  await serve({ sc, ask: async () => ({ patterns: six(1).map((p, i) => ({ ...p, sound: own(i) })) }) }, async ({ call, file }) => {
    const patterns = pads.map((v, i) => ({ id: v.made.id, name: v.name, why: '', hits: [{ step: 1, vel: 1, note: 0, len: 1, late: 0, from: 0 }], sound: cleanSound(own(i + 10), sound('new:bass')) }))
    fs.writeFileSync(file, JSON.stringify({ type: 'round', round: 'r1', mode: 'generate', slot: 'new:bass', patterns }) + '\n')
    const next = await call('generate', { track: made.id, slot: 'new:bass', only: [1] })
    assert.deepEqual(next.round.patterns.map((p, i) => p.id === ids[i]), [true, false, true, true, true, true], next.error)
    assert.ok(!next.round.patterns.some(p => p.own))
  })
})
// tools/sc-test/feedback-sounds.json: the deals run.scd plays, one per column (CE_WRITE_FIXTURE=1 writes it anew)
test('the SuperCollider check deals the new sounds this code sends', () => {
  const file = new URL('../sc-test/feedback-sounds.json', import.meta.url)
  const deals = fresh.map(s => toDeal({ round: 'n1', patterns: [[1, 6, 11, 22], [3, 9, 18, 27]].map((steps, i) => ({ name: `stem ${i}`,
    hits: cleanHits(steps.map((step, j) => ({ ...hit(step, 0.9 - j / 10, s.notes.at(i) ?? 0), from: j === 3 ? 0.9 : 0 })), s), sound: cleanSound(patchOf(s, 0.4 + i / 10), s) })) }, s))
  if (process.env.CE_WRITE_FIXTURE) fs.writeFileSync(file, `[\n${deals.map(d => JSON.stringify(d)).join(',\n')}\n]\n`)
  assert.deepEqual(JSON.parse(fs.readFileSync(file, 'utf8')), JSON.parse(JSON.stringify(deals)))
})
test('generate and compete with new sounds: a sound each, kept in the history and told to Claude', async () => {
  const asked = [], s = sound('new:bass')
  const ask = async (prompt, { schema }) => { asked.push({ prompt, schema }); return { patterns: six(asked.length).map((p, i) => ({ ...p, sound: patchOf(s, 0.3 + i / 20 + asked.length / 100) })) } }
  await serve({ ask }, async ({ call, dealt }) => {
    const first = await call('generate', { track: TRACK, slot: 'new:bass', prompt: 'rubber' })
    assert.equal(first.status, 200, first.error)
    assert.equal(first.round.patterns.length, 6)
    assert.ok(first.round.patterns.every(p => p.uses.startsWith('Saw')))
    assert.deepEqual(dealt[0].pads, ['1:4', 'b:5', 'b:6', 'b:7', 'b:8', 'f:4'])
    assert.equal(new Set(dealt[0].items.map(i => i.params.filterCutoff)).size, 6)
    assert.ok(asked[0].schema.properties.patterns.items.required.includes('sound') && asked[0].prompt.includes('rubber'))
    const ids = first.round.patterns.map(p => p.id)
    assert.equal((await call('rate', { track: TRACK, round: first.round.round, order: ids, notes: { [ids[0]]: 'fat' } })).ready, true)
    await call('generate', { track: TRACK, slot: 'new:bass' })
    assert.ok(asked[1].prompt.includes('its sound: osc1 Saw') && asked[1].prompt.includes('fat'))
    const drawn = await call('compete', { track: TRACK, slot: 'new:bass' })
    assert.ok(drawn.round.patterns.every(p => p.sound && ids.includes(p.id)))
    assert.equal((await call(`state?track=${TRACK}&slot=b:5`)).patterns.length, 0, 'the column\'s own sounds have their own list')
  })
})
// Claude Code 2.1.358's answer, the parts about usage
const answered = (output, usd, costBasis = 'list') => ({ is_error: false, total_cost_usd: usd, usage: { input_tokens: 1, output_tokens: 1 },
  modelUsage: { 'claude-opus-5-6': { inputTokens: 1200, outputTokens: output, cacheReadInputTokens: 500, cacheCreationInputTokens: 300, costUSD: usd, costBasis } } })
test('what a request used is read from Claude Code\'s answer, also from one that failed', async () => {
  assert.deepEqual(usageOf(answered(2500, 0.0564)), { model: 'claude-opus-5-6', input: 1200, cacheRead: 500, cacheWrite: 300, output: 2500, usd: 0.0564 })
  assert.equal(usageOf(answered(2500, 0.05, 'unknown')).usd, null)
  assert.equal(usageOf({ result: 'x' }), null)
  const dir = tmp(), bin = path.join(dir, 'claude'), spent = []
  const fake = body => fs.writeFileSync(bin, `#!/usr/bin/env node\nprocess.stdin.resume().on('end', () => { ${body} })\n`, { mode: 0o755 })
  try {
    fake(`console.log(${JSON.stringify(JSON.stringify({ ...answered(40, 0.01), is_error: true, result: 'overloaded' }))})`)
    await assert.rejects(askClaude('x', { bin, spent: u => spent.push(u) }), /overloaded/)
    fake(`setTimeout(() => {}, 20000)`)
    await assert.rejects(askClaude('x', { bin, timeout: 300, spent: u => spent.push(u) }), /no answer/)
    assert.deepEqual(spent.map(u => u?.output ?? null), [40, null])
  } finally { fs.rmSync(dir, { recursive: true }) }
})
test('every round keeps its cost, a failed one too; the totals add them up', async () => {
  const answers = [six(1).slice(0, 4), six(2), [], []]
  const ask = async (prompt, { spent }) => { spent(usageOf(answered(1000, 0.03))); return { patterns: answers.shift() } }
  await serve({ ask }, async ({ call, file }) => {
    const body = { track: TRACK, slot: '1:6' }, first = await call('generate', body)
    assert.deepEqual([first.round.cost.requests, first.round.cost.output, first.round.cost.usd], [2, 2000, 0.06])
    assert.equal(first.cost.all.rounds, 1)
    assert.equal((await call('generate', body)).status, 502)
    const { cost, round } = await call(`state?track=${TRACK}&slot=1:6`)
    assert.deepEqual([cost.all.rounds, cost.all.failed, cost.all.usd, cost.today.usd], [2, 1, 0.12, 0.12])
    assert.equal(round.cost.usd, 0.06)
    assert.deepEqual(readEvents(file).map(e => e.type), ['cost', 'round', 'cost'])
  })
  const at = (...date) => ({ type: 'cost', at: new Date(...date).toISOString(), ok: true, ...addUsage([usageOf(answered(10, 1))]) })
  const totals = costTotals([at(2026, 10, 30), at(2026, 11, 1), at(2026, 11, 26), at(2025, 11, 26)], new Date(2026, 11, 26, 23).getTime())
  assert.deepEqual([totals.today.usd, totals.month.usd, totals.all.usd], [1, 2, 4])
})
test('costs in words', () => {
  assert.deepEqual([830, 8400, 9990, 12345, 1.2e6].map(countText), ['830', '8.4k', '10k', '12k', '1.2M'])
  const cost = addUsage([usageOf(answered(2500, 0.0564)), null])
  assert.equal(costText({ mode: 'generate', cost }), 'Cost: about $0.06, 2.0k tokens in, 2.5k out (not all known)')
  assert.match(costText({ mode: 'generate', cost: addUsage([null]) }), /price unknown/)
  assert.match(costText({ mode: 'compete', cost: null }), /none/)
  assert.match(costText({ mode: 'generate', cost: null }), /not recorded/)
})

// --- whole columns ---
const newBass = sound('new:bass'), pads = padsOf(sounds, 'bass')
// a history of rated new basses and a pattern of an own sound
const bassStem = (id, step, cutoff) => ({ id, name: id, why: '', hits: cleanHits([hit(step, 0.9), hit(step + 5, 0.5), hit(step + 18, 0.7)], newBass), sound: cleanSound(patchOf(newBass, cutoff), newBass) })
const bassEvents = (rounds = 3) => [...Array.from({ length: rounds }, (_, r) => {
  const patterns = Array.from({ length: 6 }, (_, i) => bassStem(`n${r}-${i}`, 1 + (r * 6 + i) % 12, 0.21 + (r * 6 + i) / 40))
  return [{ type: 'round', round: `n${r}`, at: '', mode: 'generate', slot: 'new:bass', settings: {}, prompt: '', patterns },
    { type: 'rating', round: `n${r}`, at: '', order: patterns.map(p => [p.id]), notes: {}, group: '' }]
}).flat(), { type: 'round', round: 'o', at: '', mode: 'generate', slot: 'b:5', settings: {}, prompt: '', patterns: [{ id: 'o-1', name: 'own', why: '', hits: [hit(2), hit(6)] }, { id: 'o-2', name: 'own2', why: '', hits: [hit(3), hit(7)] }] }]
const seeded = seed => () => { seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 }

test('a drawn column fills every pad, never holds a stem twice, and an own pattern sits on its own pad', () => {
  const from = columnModel(bassEvents(), sounds, 'bass'), random = seeded(1)
  for (let i = 0; i < 40; i++) {
    const column = drawColumn(from, { random })
    assert.deepEqual(column.map(p => p.pad), pads)
    assert.equal(new Set(column.map(p => p.id)).size, 6)
    assert.equal(new Set(column.map(p => p.sound ? soundLine(p.sound) + p.sound.filter.cutoff : p.slot)).size, 6, 'no sound twice')
    assert.ok(column.every(p => p.sound || p.slot === p.pad))
  }
  assert.throws(() => drawColumn(columnModel([], sounds, 'bass')), /Needs 12 stems/)
  // harmony: two of its four pads have no pattern of their own
  assert.deepEqual([padsOf(sounds, 'low').length, padsOf(sounds, 'harmony').length], [3, 4])
})
test('every verdict on a column teaches about its stems, its pairs and other columns that share them', () => {
  const none = () => 0, a = ['a', 'b', 'c'], b = ['d', 'e', 'f'], half = ['a', 'b', 'x']
  const plain = learn({ own: none, masking: none })
  assert.equal(plain.score(a), 0)
  const once = learn({ own: none, masking: none, wins: [[a, b]] })
  assert.ok(once.score(a) > once.score(half) && once.score(half) > 0 && once.score(b) < 0)
  assert.ok(Math.abs(once.score(a) + once.score(b)) < 0.1)
  assert.ok(once.pair('a', 'b') > 0 && once.pair('a', 'x') === 0)
  const often = learn({ own: none, masking: none, wins: [[a, b], [a, b], [a, b]] })
  assert.ok(often.score(a) > once.score(a) && often.score(a) < 3 * once.score(a), 'the third time says less')
  // one pad apart: only that stem and its pairs move
  const swap = learn({ own: none, masking: none, wins: [[a, half]] })
  assert.ok(swap.stem('c') > 0 && swap.stem('x') < 0 && Math.abs(swap.stem('a')) < 0.01)
  const said = learn({ own: none, masking: none, groups: [{ ids: ['a', 'b'], fits: true }, { ids: ['c', 'd'], fits: false }] })
  assert.ok(said.pair('a', 'b') > 0 && said.pair('c', 'd') < 0 && said.stem('a') === 0)
  // a stem's own score counts a quarter
  assert.equal(learn({ own: id => id === 'a' ? 25 : 0, masking: none }).score(a), 25)
})
test('two stems on the same steps in the same register mask each other', () => {
  const stems = [bassStem('low', 2, 0.25), bassStem('same', 2, 0.27), bassStem('bright', 2, 0.95), bassStem('else', 5, 0.25)], masking = maskingOf(stems, sounds)
  assert.ok(masking('low', 'same') > 0.95)
  assert.ok(masking('low', 'bright') < masking('low', 'same') / 2)
  assert.ok(masking('low', 'else') < 0.3)
})
test('draw, swap, back, keep: a swap changes one pad, Keep and Back are what teaches', async () => {
  const asked = []
  let answer
  const ask = async (prompt, { schema, spent }) => { asked.push({ prompt, schema }); spent(usageOf(answered(100, 0.01))); return answer }
  await serve({ ask, random: seeded(4) }, async ({ call, dealt, file }) => {
    const track = TRACK, column = 'bass', history = () => columnHistory(readEvents(file), column)
    assert.match((await call('draw', { track, column })).error, /Needs 12 stems/)
    fs.writeFileSync(file, bassEvents().map(e => JSON.stringify(e)).join('\n') + '\n')
    const first = await call('draw', { track, column }), round = first.round.round, pad = pads[2]
    assert.equal(first.status, 200, first.error)
    assert.deepEqual([dealt[0].play, dealt[0].items.map(i => i.slot)], [true, pads])
    assert.equal(dealt[0].new.setup, 'synth')
    const on = state => state.round.patterns.map(p => p.id), at = 2
    const second = await call('swap', { track, round, pad })
    assert.equal(second.status, 200, second.error)
    assert.deepEqual(on(second).map((id, i) => id === on(first)[i]), [true, true, false, true, true, true])
    assert.deepEqual([dealt[1].item.slot, asked.length, second.canBack], [pad, 0, true])
    assert.equal(history().wins.length, 0, 'a swap alone says nothing')
    const back = await call('back', { track, round })
    assert.deepEqual(on(back), on(first))
    assert.deepEqual(history().wins, [[on(first), on(second)]])
    // with words: Claude picks a known one, which must not be on another pad already
    const free = readEvents(file).filter(e => e.slot === 'new:bass').flatMap(e => e.patterns).find(p => !on(first).includes(p.id) && p.id !== on(second)[at])
    answer = { pick: free.id, patterns: [] }
    const third = await call('swap', { track, round, pad, text: 'too muddy' })
    assert.equal(third.round.patterns[at].id, free.id, third.error)
    assert.ok(asked[0].prompt.includes('too muddy') && asked[0].prompt.includes('These stay') && asked[0].prompt.includes(`id "${free.id}"`))
    assert.ok(!asked[0].prompt.includes(`id "${on(first)[0]}"`), 'what plays already is not offered')
    // or writes one, which joins the stems of the column; the sound of another pad is refused
    const other = third.round.patterns.find(p => p.sound && p.pad !== pad)
    answer = { pick: other.id, patterns: [{ name: 'copy', why: '', hits: [hit(9)], sound: other.sound }] }
    assert.equal((await call('swap', { track, round, pad, text: 'x' })).status, 502)
    answer = { pick: '', patterns: [{ name: 'fresh one', why: '', hits: [hit(9), hit(13)], sound: patchOf(newBass, 0.9) }] }
    const fourth = await call('swap', { track, round, pad, text: 'brighter' })
    assert.equal(fourth.round.patterns[at].name, 'fresh one', fourth.error)
    assert.equal(fourth.round.cost.requests, 4)
    const kept = await call('keep', { track, round })
    assert.equal(kept.kept, true)
    assert.deepEqual(kept.columnsKept.map(c => c.names), [fourth.round.patterns.map(p => p.name)])
    assert.equal(history().wins.length, 3)
    assert.ok(kept.score > fourth.score)
    assert.ok((await call(`state?track=${track}&slot=new:bass`)).patterns.some(p => p.name === 'fresh one'))
    // notes and groups on it, also about a stem that came by a swap
    assert.equal((await call('group', { track, round, ids: on(fourth).slice(1, 3), fits: true })).groups.length, 1)
    assert.equal((await call('rate', { track, round, group: 'good one' })).rating.group, 'good one')
    assert.equal((await call('compete', { track, column })).status, 400)
    // shown again as it is now
    await call('show', { track, column })
    assert.deepEqual(dealt.at(-1).items[at].name, 'fresh one')
  })
})
test('the more verdicts, the better the drawn columns', () => {
  // a listener who likes three stems and dislikes masking
  const events = bassEvents(4).map(e => e.type === 'rating' ? { ...e, order: [] , notes: { x: '' } } : e), liked = ['n0-1', 'n1-2', 'n2-3'], random = seeded(9)
  const likes = column => column.filter(p => liked.includes(p.id)).length, mean = () => { const from = columnModel(events, sounds, 'bass'); let n = 0; for (let i = 0; i < 40; i++) n += likes(drawColumn(from, { random })); return n / 40 }
  const before = mean()
  for (let i = 0; i < 25; i++) {
    const from = columnModel(events, sounds, 'bass'), patterns = drawColumn(from, { random }), pad = patterns.find(p => !liked.includes(p.id) && p.sound).pad
    const stay = patterns.filter(p => p.pad !== pad), better = candidates(from, pad, stay.map(p => from.pool.find(s => s.id === p.id))).find(c => liked.includes(c.stem.id))
    if (!better) continue
    events.push({ type: 'round', round: `c${i}`, mode: 'draw', unit: 'column', column: 'bass', patterns }, { type: 'swap', round: `c${i}`, pad, out: patterns.find(p => p.pad === pad).id, in: { ...better.stem, pad } }, { type: 'keep', round: `c${i}` })
  }
  assert.ok(mean() > before + 0.5, `${before} -> ${mean()}`)
})

// --- mastering and knobs ---
// a WAV of floats, one stereo pair per stem: sine(stem, setting) → [Hz, amplitude]
const writeWav = (file, stems, settings, seconds, sine) => {
  const rate = 48000, channels = stems * 2, frames = Math.round(settings * seconds * rate), data = new Float32Array(frames * channels)
  for (let n = 0; n < frames; n++) for (let i = 0; i < stems; i++) {
    const [hz, amp] = sine(i, Math.min(settings - 1, Math.floor(n / rate / seconds)))
    data[n * channels + 2 * i] = data[n * channels + 2 * i + 1] = amp * Math.sin(2 * Math.PI * hz * n / rate)
  }
  const head = Buffer.alloc(44)
  head.write('RIFF'); head.writeUInt32LE(36 + data.byteLength, 4); head.write('WAVEfmt ', 8); head.writeUInt32LE(16, 16); head.writeUInt16LE(3, 20)
  head.writeUInt16LE(channels, 22); head.writeUInt32LE(rate, 24); head.writeUInt32LE(rate * channels * 4, 28); head.writeUInt16LE(channels * 4, 32); head.writeUInt16LE(32, 34)
  head.write('data', 36); head.writeUInt32LE(data.byteLength, 40)
  fs.writeFileSync(file, Buffer.concat([head, Buffer.from(data.buffer)]))
}
test('mastering: a dull sound gets more Brightness, a fitting one stays, loud and quiet ones end up equal', () => {
  const dir = tmp(), file = path.join(dir, 'a.wav')
  try {
    // Brightness 0, 0.5, 1 and the start (0.5): stem 0 goes from 60 Hz up an octave and a half per step, stem 1 sits at 200 Hz, ten times quieter
    writeWav(file, 2, 4, 0.5, (stem, n) => stem ? [200, 0.05] : [60 * 2 ** (1.5 * [0, 1, 2, 1][n]), 0.5])
    const heard = listenAll(readWav(file), { start: [0.5, 0.5], settings: [0, 0.5, 1], seconds: 0.5 })
    assert.ok(Math.abs(heard[1].settings[1].tone - 200) < 15)
    const [low, fits] = heard.map(h => bestBrightness(h, [250, 330]))
    assert.ok(low > 0.6 && low < 0.8, String(low))
    assert.equal(bestBrightness(heard[1], [150, 330]), 0.5)
    assert.ok(fits >= 0 && fits <= 1)
    const [a, b] = heard.map(h => gainFor(h, 0.5, -22))
    assert.ok(Math.abs((b - a) - 20) < 2, `${a} ${b}`)
  } finally { fs.rmSync(dir, { recursive: true }) }
})
test('new sounds: mastered once, dealt with their level and knobs, and the knobs the user turned win', async () => {
  const rendered = [], turned = []
  let n = 0
  const own = i => ({ osc1: { type: 'Saw', tune: 0, level: 0.8 }, filter: { type: 'Low-pass', cutoff: 0.3 + 0.05 * i }, env: { type: 'One-shot', decay: 0.4 } })
  const sc = {
    feedbackKnobs: async () => turned.splice(0),
    renderFeedback: async request => {
      rendered.push(request)
      writeWav(request.file, request.items.length, 3, 0.4, i => [100 + 40 * i, 0.3])
      return { start: request.items.map(() => 0.5), settings: [0, 1], seconds: 0.4 }
    }
  }
  const ask = async () => { const from = n++; return { patterns: six(from).map((p, i) => ({ ...p, sound: own(i), knobs: { echo: 0.9, complexity: 0.5, space: 0.4 } })) } }
  await serve({ sc, ask }, async ({ call, dealt, file }) => {
    const track = TRACK, slot = 'new:bass'
    const first = await call('generate', { track, slot }), ids = first.round.patterns.map(p => p.id)
    assert.equal(rendered.length, 1)
    assert.equal(rendered[0].items.length, ids.length)
    for (const item of dealt[0].items) {
      assert.ok(Number.isFinite(item.gain) && item.knobs.brightness >= 0 && item.knobs.brightness <= 1)
      // bass has no Space knob, and an echo has its limit
      assert.deepEqual([item.knobs.echo, item.knobs.complexity, 'space' in item.knobs], [0.6, 0.5, false])
    }
    assert.ok(!fs.existsSync(rendered[0].file))
    turned.push({ id: ids[1], knobs: { brightness: 0.9, echo: 0.1, complexity: 0.2 } }, { id: 'unknown', knobs: {} })
    await call('rate', { track, round: first.round.round, order: ids, notes: {} })
    assert.equal(fs.readFileSync(file, 'utf8').split('\n').filter(row => row.includes('"type":"knobs"')).length, 1)
    const again = await call('show', { track, slot })
    assert.deepEqual(dealt[1].items[1].knobs, { brightness: 0.9, echo: 0.1, complexity: 0.2 })
    assert.equal(again.round.patterns[1].set.brightness, 0.9)
    // heard before: not rendered again
    assert.equal(rendered.length, 1)
  })
  // no render: the stems still get onto the pads, without a level
  await serve({ ask, sc: { renderFeedback: async () => { throw new Error('no scsynth') } } }, async ({ call, dealt }) => {
    const round = await call('generate', { track: TRACK, slot: 'new:bass' })
    assert.equal(round.notDealt, undefined)
    assert.equal(dealt[0].items[0].gain, undefined)
  })
})

test('only the picked pads get new stems; what stays is ranked with them and keeps its score', async () => {
  let n = 0
  const asked = [], own = i => ({ osc1: { type: 'Saw', tune: 0, level: 0.8 }, filter: { type: 'Low-pass', cutoff: 0.1 + 0.02 * i }, env: { type: 'One-shot', decay: 0.4 } })
  const ask = async prompt => { asked.push(prompt); return { patterns: six(n).map(p => ({ ...p, sound: own(n++) })) } }
  const guests = [], sc = { feedbackSounds: async () => ({ sounds: [], guests }) }
  await serve({ sc, ask }, async ({ call, dealt }) => {
    const track = TRACK, slot = 'new:bass', pads = sound(slot).pads
    // nothing generated yet: the column's own sounds stay and are ranked
    const first = await call('generate', { track, slot, only: [1, 3] }), patterns = first.round.patterns
    assert.deepEqual(patterns.map(p => !!p.own), [true, false, true, false, true, true])
    assert.equal(patterns[0].id, `own:${pads[0]}`)
    assert.deepEqual([dealt[0].only, dealt[0].items[0], !!dealt[0].items[1].params], [[1, 3], { name: patterns[0].name, own: true }, true])
    assert.match(asked[0], /Write 2 stems/)
    assert.ok(asked[0].includes(`These stay on the other pads`) && asked[0].includes(patterns[0].name))
    const ranked = await call('rate', { track, round: first.round.round, order: patterns.map(p => p.id), notes: {} })
    assert.equal(ranked.patterns.length, 6)
    assert.ok(ranked.patterns.find(p => p.own).score > START)
    // the next one: a stem that stays keeps its id and score
    guests.push({ slot: pads[1], id: patterns[1].id }, { slot: pads[3], id: patterns[3].id })
    const score = ranked.patterns.find(p => p.id === patterns[1].id).score, second = await call('generate', { track, slot, only: [3] })
    assert.equal(second.round.patterns[1].id, patterns[1].id)
    assert.notEqual(second.round.patterns[3].id, patterns[3].id)
    assert.equal(second.patterns.find(p => p.id === patterns[1].id).score, score)
    assert.equal(second.round.patterns.length, 6)
    // on the pads again: all of it
    await call('show', { track, slot })
    assert.equal(dealt.at(-1).only, undefined)
    // own sounds are never drawn
    assert.match((await call('compete', { track, slot })).error, /has 2/)
    assert.match((await call('generate', { track, slot, only: [9] })).error, /pads/)
    // six patterns of one sound: the others stay too, once there are six
    assert.match((await call('generate', { track, slot: '1:6', only: [0] })).error, /first/)
    const six1 = await call('generate', { track, slot: '1:6' }), six2 = await call('generate', { track, slot: '1:6', only: [0, 5] })
    assert.deepEqual(six2.round.patterns.map((p, i) => p.id === six1.round.patterns[i].id), [false, true, true, true, true, false])
  })
})

test('marked pads in several columns: a request and a round each, one that fails leaves the others', async () => {
  let n = 0, broken = ''
  const asked = []
  const ask = async (prompt, { schema }) => {
    asked.push(prompt)
    if (broken && prompt.includes(`stems for the ${broken} column`)) throw new Error('no answer')
    const blocks = schema.properties.patterns.items.properties.sound.properties
    return { patterns: six(n).map(p => ({ ...p, sound: { ...blocks.osc1 ? { osc1: { type: 'Saw', level: 0.8 } } : { noise: { type: 'White', level: 0.8, decay: 0.3 } },
      filter: { type: 'Low-pass', level: 1, cutoff: 0.2 + 0.02 * n++ }, env: { type: 'One-shot', level: 1, decay: 0.4 } } })) }
  }
  await serve({ ask, sc: { feedbackSounds: async () => ({ sounds: [], guests: [] }) } }, async ({ call, dealt }) => {
    const track = TRACK, columns = [{ slot: 'new:tops', only: [0, 2] }, { slot: 'new:bass', only: [1] }]
    const made = await call('generate', { track, slot: 'new:bass', columns })
    assert.deepEqual([made.slot, made.made, made.failed], ['new:bass', ['tops', 'bass'], undefined])
    assert.deepEqual(dealt.map(d => [d.slot, d.only]), [['new:tops', [0, 2]], ['new:bass', [1]]])
    assert.notEqual(dealt[0].round, dealt[1].round)
    assert.match(asked[0], /bass column gets new stems/)
    // each column has its own ranking
    await call('rate', { track, round: made.round.round, order: [made.round.patterns[1].id], notes: {} })
    const tops = await call(`state?track=${track}&slot=new:tops`)
    assert.ok(tops.round.patterns.length === 6 && tops.patterns.every(p => p.rounds === 0))
    assert.equal((await call('generate', { track, columns: [columns[0], columns[0]] })).status, 400)
    // compete for marked pads: ranked stems that are not on the pads, the others stay
    const stem = made.round.patterns[1], drawn = await call('compete', { track, slot: 'new:bass', columns: [{ slot: 'new:bass', only: [4] }, { slot: 'new:tops', only: [0] }] })
    assert.deepEqual([drawn.made, drawn.failed.map(f => f.column), drawn.round.patterns.map(p => !!p.own)], [['bass'], ['tops'], [true, true, true, true, false, true]])
    assert.equal(drawn.round.patterns[4].id, stem.id)
    assert.deepEqual(dealt.at(-1).only, [4])
    broken = 'tops'
    const half = await call('generate', { track, slot: 'new:tops', columns })
    assert.deepEqual([half.slot, half.made, half.failed], ['new:bass', ['bass'], [{ column: 'tops', error: 'no answer' }]])
    assert.equal((await call('generate', { track, columns: [columns[0]] })).error, 'no answer')
  })
})
