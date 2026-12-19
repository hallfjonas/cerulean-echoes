// Feature test: the sound check report skips a sound with a missing UGen and only warns about stereo low end.
import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'
import { soundsLine } from './sounds-report.mjs'

const repo = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '..')

test('sound check report: a missing UGen is a skip and a stereo warning is a warning, neither fails', () => {
  const out = 'OK kick909\nSKIP verbX: UGen NHHall is not installed\nWARN subSine: stereo low end: OffsetOut writes\n'
  const [status, detail] = soundsLine(out, 0)
  assert.equal(status, 'ok')
  assert.match(detail, /verbX/)
  assert.match(detail, /1 warnings/)
})

test('sound check report: a sound outside the library format fails, an empty run fails', () => {
  assert.equal(soundsLine('OK a\nFAIL b: missing key hpf\n', 1)[0], 'FAIL')
  assert.equal(soundsLine('', 1)[0], 'FAIL')
})

test('sound check: ~ce.checkSound reports missing UGens and stereo low end (code present in sounds.scd)', () => {
  const src = fs.readFileSync(path.join(repo, 'sc', 'lib', 'sounds.scd'), 'utf8')
  assert.match(src, /~ce\.missingUGens/)
  assert.match(src, /~ce\.soundWarnings/)
  assert.match(src, /below ~120 Hz/)
})
