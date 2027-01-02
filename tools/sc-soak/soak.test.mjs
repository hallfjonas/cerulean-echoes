// Feature tests for the soak driver's pure parts (no sclang): what a line of SC's output means, the k=v report,
// the planned events of a track, strict mode's allowlist, the time budget and the monitor's minimum.
import assert from 'node:assert/strict'
import test from 'node:test'
import { classify, fields, planTrack, rng, strictError, fitSeconds, minWindows, CONTROLS, SLOTS } from './soak.mjs'

test('server lines: failures fail, a late /n_set to an ended node and language errors warn, PartConv is known', () => {
  assert.equal(classify('FAILURE IN SERVER /s_new SynthDef not found').kind, 'fail')
  assert.equal(classify('FAILURE IN SERVER /n_set Node 1003 not found').kind, 'warn')
  assert.equal(classify('exception in real time: alloc failed').kind, 'fail')
  assert.equal(classify("Server 'ceEngine' exited with exit code 0.").kind, 'exit')
  assert.equal(classify('PartConv Error: no spareblocks, amortisation not possible! ').kind, 'known')
  assert.deepEqual(classify('late 0.622375166'), { kind: 'late', value: 0.622375166 })
  assert.equal(classify('ERROR: Message foo not understood.').kind, 'warn')
  assert.equal(classify('SOAK unresponsive the server misses its status pings').what, 'unresponsive')
  assert.equal(classify('compile done'), null)
})

test('a SOAK track line becomes numbers and names', () => {
  assert.deepEqual(fields('name=001-groove windows=204 peakPre=0.31'), { name: '001-groove', windows: 204, peakPre: 0.31 })
})

test('a plan: the same seed gives the same events, sorted, inside the time, known misfits never swapped in', () => {
  const stems = ['a/good.stem', 'b/bad.stem']
  const bad = { t: { 'b/bad.stem': 'the frame has no moodAt' } }
  const one = planTrack('t', stems, rng(5), 40, bad), two = planTrack('t', stems, rng(5), 40, bad)
  assert.deepEqual(one, two)
  assert.ok(one.every((e, i) => i === 0 || one[i - 1][0] <= e[0]))
  assert.ok(one.every(([at]) => at >= 0 && at < 40e3))
  const swaps = one.filter(e => e[1] === 'swap')
  assert.ok(swaps.length > 0 && swaps.every(([, , slot, ref]) => SLOTS.includes(slot) && ref === 'a/good.stem'))
  assert.ok(one.filter(e => e[1] === 'cc').every(([, , cc, v]) => CONTROLS.knobs.includes(cc) && v >= 0 && v <= 1))
  assert.deepEqual(one.filter(e => e[1] === 'pause' || e[1] === 'resume').map(e => e[1]), ['pause', 'resume'])
})

test('strict mode fails on language errors unless the allowlist matches', () => {
  assert.equal(strictError('ERROR: Message odd not understood.', []), true)
  assert.equal(strictError('ERROR: Message odd not understood.', [/odd/]), false)
  assert.equal(strictError('WARNING: something', []), false)
})

test('seconds per track shrink to fit a budget; the monitor minimum is 80 % of 4 per second', () => {
  assert.equal(fitSeconds(50, 6, 1320), 50)
  assert.equal(fitSeconds(300, 6, 1320), 130)
  assert.equal(fitSeconds(300, 6, null), 300)
  assert.ok(6 * (fitSeconds(300, 6, 1320) + 60) + 180 <= 1320)
  assert.equal(minWindows(50), 163)
})
