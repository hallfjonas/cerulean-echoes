// stem-loudness.mjs: the scenario sets the master only where a track has one, and --start adds the track's start values
import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { masterCc, scenarioCc } from './stem-loudness.mjs'

const track = (frameText, start) => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'loudness-test-'))
  fs.writeFileSync(path.join(dir, 'f.scd'), frameText)
  return { file: path.join(dir, 't.track'), json: { frame: 'f.scd', ...(start ? { start } : {}) } }
}

test('the master: CC 12, none in a masterless frame, a frame\'s own master CC', () => {
  const plain = track('(\nchapterBars: 1,\n)\n'), none = track('(\nmasterless: true,\n)\n')
  const own = track('(\nglobal: (fog: 20, thin: 127, tension: 28, master: 14),\n)\n')
  const noMaster = track('(\nglobal: (fog: 20, thin: 12, tension: 11),\n)\n')
  assert.equal(masterCc(plain.json, plain.file), 12)
  assert.equal(masterCc(none.json, none.file), null)
  assert.equal(masterCc(own.json, own.file), 14)
  assert.equal(masterCc(noMaster.json, noMaster.file), null)
})

test('--start: the track\'s start values, the measured fader at 1', () => {
  const t = { start: { cc: { 35: 0.5, 53: 0.75 } } }
  assert.deepEqual(scenarioCc(t, null, 53, true), { 35: 0.5, 53: 1 })
  assert.deepEqual(scenarioCc(t, 12, 5, false), { 12: 1, 5: 1 })
})
