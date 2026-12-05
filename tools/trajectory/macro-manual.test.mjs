import assert from 'node:assert/strict'
import fs from 'node:fs'
import test from 'node:test'
import { MANUAL_FILE, manualMarkdown, manualOf, timeText, whoText } from './macro-manual.mjs'
import { loadLibrary } from './macros.mjs'

test('macro manual: every macro has a summary; docs/features/macro-manual.md is current', () => {
  const lib = loadLibrary(), manual = manualOf(lib)
  assert.deepEqual(Object.keys(manual).sort(), [...lib.macros.keys()].sort())
  for (const s of Object.values(manual)) {
    assert.ok(s.label && s.where && s.timing && s.shape, s.name)
    assert.ok(s.does.length > 0 && s.does.every(d => typeof d === 'string' && !d.includes('undefined')), s.name)
  }
  assert.match(manual['level-set-1'].where, /^Ride · Mode 1 · top 1/)
  assert.match(manual['kick-cut'].timing, /press it again: what it muted comes back/)
  assert.equal(fs.readFileSync(MANUAL_FILE, 'utf8'), manualMarkdown(lib), 'run npm run macro-manual')
})

test('macro manual: times and targets read as words', () => {
  assert.equal(timeText(1), '1 bar')
  assert.equal(timeText('1b'), '1 beat')
  assert.equal(timeText(0.0625), '1 16th')
  assert.equal(whoText('!low'), 'everything but kick, sub and bass')
  assert.equal(whoText('tag:hook|lead'), 'the stems tagged hook (else the leads)')
  assert.equal(whoText('kick+sub'), 'the kick and the sub')
})
