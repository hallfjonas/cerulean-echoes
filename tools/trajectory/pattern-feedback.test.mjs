// Pattern feedback (pattern-feedback-core.mjs, pattern-feedback.mjs): what the model may send, the scores, the compete draw, the history
// file and the routes, with a stand-in for Claude and SuperCollider.
import { test } from 'node:test'
import assert from 'node:assert/strict'
import fs from 'fs'
import http from 'http'
import os from 'os'
import path from 'path'
import { find } from './catalogue.mjs'
import { START, buildPrompt, cleanHits, cleanRating, drawRound, feedbackSounds, newPatterns, replay, scoreRound, toItem } from './pattern-feedback-core.mjs'
import { askClaude, createPatternFeedback, readEvents } from './pattern-feedback.mjs'
import { padNote, toggleRank } from './pattern-feedback-ui.mjs'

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
  for (const s of sounds) {
    const step = s.steps > 16 ? 23 : 7
    const item = toItem({ name: 'x', hits: cleanHits([hit(7), hit(step, 1)], s) }, s)
    if (s.form === 'rows') { assert.ok(item.rows.every(row => row.length === 6)); continue }
    assert.equal(item.accents.length, s.steps)
    assert.ok(item.joins.every(from => from <= 0.5), 'all of it plays from half Complexity on')
    const written = JSON.stringify(item.lines ?? item.notes)
    assert.ok(written.includes('0') && written.includes('~'), s.slot)
  }
})

// tools/sc-test/feedback-items.json: what SuperCollider's own check deals onto the pads (run.scd), per sound two patterns and the
// steps they play. Written anew with CE_WRITE_FIXTURE=1.
test('the SuperCollider check deals what this code sends', () => {
  const file = new URL('../sc-test/feedback-items.json', import.meta.url)
  const rounds = sounds.map(s => {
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
  assert.deepEqual(cleanRating({ order: ['b'], notes: { a: ' too  busy ', x: 'no' } }, ids), { order: ['b'], notes: { a: 'too busy' }, group: '' })
})
test('rank boxes and pads', () => {
  assert.deepEqual(toggleRank(toggleRank(toggleRank([], 'a'), 'b'), 'a'), ['b'])
  assert.equal(padNote(2, 0), 82)
  assert.equal(padNote(2, 5), 32)
})

const serve = async (options, use) => {
  const dir = tmp(), dealt = []
  const sc = { loadedTrack: () => TRACK, feedbackSounds: async () => ({ sounds: [] }), dealFeedback: async round => { dealt.push(round) }, stopFeedback () {}, ...options.sc }
  let clock = 1
  const feedback = createPatternFeedback({ find, getSc: () => sc, dir: () => dir, now: () => clock += 1000, ...options })
  const server = http.createServer((q, r) => feedback.handle(q, r, new URL(q.url, 'http://localhost'), () => options.own ?? true))
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve))
  const call = async (name, body) => {
    const response = await fetch(`http://127.0.0.1:${server.address().port}/feedback/${name}`, body && { method: 'POST', body: JSON.stringify(body) })
    return { status: response.status, ...await response.json() }
  }
  try { await use({ call, dealt, file: path.join(dir, TRACK + '.jsonl') }) } finally { server.close(); fs.rmSync(dir, { recursive: true }) }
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
    await call('generate', { track, slot })
    assert.ok(prompts.at(-1).includes('yes, this one'), 'the next prompt carries the feedback')
    const drawn = await call('compete', { track, slot })
    assert.equal(drawn.round.mode, 'compete')
    assert.ok(drawn.round.patterns.every(p => order.includes(p.id)))
    assert.deepEqual(readEvents(file).map(e => e.type), ['round', 'rating', 'round', 'round'])
    // a line cut off by a crash costs only itself
    fs.appendFileSync(file, '{"type":"rou')
    await call('rate', { track, round: drawn.round.round, order: [order[0]] })
    assert.equal(readEvents(file).length, 5)
  })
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
