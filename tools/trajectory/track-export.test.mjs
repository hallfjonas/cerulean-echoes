import { test } from 'node:test'
import assert from 'node:assert/strict'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { exportTrack, exportedTrack } from './track-export.mjs'

const makeRepo = () => {
  const repo = fs.mkdtempSync(path.join(os.tmpdir(), 'track-export-'))
  const dir = path.join(repo, 'sc', 'tracks', '009-house')
  fs.mkdirSync(dir, { recursive: true })
  const source = { format: 1, name: '009-house', about: 'House.', tempo: 124, genre: 'house',
    frame: '009-house-frame.scd', chapters: ['Vamp'], slots: { '1:1': 'kick909/a.stem', '1:2': 'sdNoise/b.stem' } }
  fs.writeFileSync(path.join(dir, '009-house.track'), JSON.stringify(source))
  fs.writeFileSync(path.join(dir, '009-house-frame.scd'), '(chordAt: { })')
  return { repo, sourceFile: path.join(dir, '009-house.track'), source }
}
const snapshot = { slots: { '1:1': 'kick909/c.stem' }, start: { cc: { 5: 0.8 }, press: {}, mute: ['1:2'], solo: [] } }

test('the exported track carries the stems on the slots and only the non-empty start parts', () => {
  const { source } = makeRepo()
  const track = exportedTrack(source, snapshot, '009-house-4')
  assert.deepEqual(track.slots, { '1:1': 'kick909/c.stem' })
  assert.deepEqual(track.start, { cc: { 5: 0.8 }, mute: ['1:2'] })
  assert.equal(track.frame, '009-house-4-frame.scd')
  assert.equal(track.tempo, 124)
})

test('a new name writes a folder with the track and a copy of the frame', () => {
  const { repo, sourceFile } = makeRepo()
  const result = exportTrack({ repo, sourceFile, snapshot, name: '009-house-4' })
  assert.equal(result.replaced, false)
  const written = JSON.parse(fs.readFileSync(result.file, 'utf8'))
  assert.equal(written.name, '009-house-4')
  assert.equal(fs.readFileSync(path.join(path.dirname(result.file), '009-house-4-frame.scd'), 'utf8'), '(chordAt: { })')
})

test('Save as track writes the texture settings with the rest of the start state', () => {
  const { repo, sourceFile } = makeRepo()
  const lkPads = { 36: { 5: 0.7, 8: 0 }, 40: { 8: 0.3, 10: 0.45 } }
  const parameters = { 'wind.pan': 0.2, 'wind.destination': 0.5 }
  const edited = { ...snapshot, start: { ...snapshot.start, lkPads, parameters } }
  const { file } = exportTrack({ repo, sourceFile, snapshot: edited, name: '009-house-4' })
  const { start } = JSON.parse(fs.readFileSync(file, 'utf8'))
  assert.deepEqual(start.lkPads, lkPads)
  assert.deepEqual(start.parameters, parameters)
  assert.equal(JSON.parse(fs.readFileSync(sourceFile, 'utf8')).start, undefined)
})

test('an existing name needs overwrite, and overwriting the source keeps its frame', () => {
  const { repo, sourceFile } = makeRepo()
  assert.throws(() => exportTrack({ repo, sourceFile, snapshot, name: '009-house' }), { status: 409 })
  const result = exportTrack({ repo, sourceFile, snapshot, name: '009-house', overwrite: true })
  assert.equal(result.replaced, true)
  assert.equal(JSON.parse(fs.readFileSync(sourceFile, 'utf8')).start.mute[0], '1:2')
  assert.equal(fs.existsSync(path.join(path.dirname(sourceFile), '009-house-frame.scd')), true)
})

test('a bad name, no state or a track that is not a stem track is refused', () => {
  const { repo, sourceFile } = makeRepo()
  assert.throws(() => exportTrack({ repo, sourceFile, snapshot, name: 'House 4' }), { status: 400 })
  assert.throws(() => exportTrack({ repo, sourceFile, snapshot: null, name: '009-house-4' }), { status: 409 })
  const notStem = sourceFile.replace('.track', '.scd')
  assert.throws(() => exportTrack({ repo, sourceFile: notStem, snapshot, name: '009-house-4' }), { status: 409 })
})

test('the performance instrument saves as an instrument with its frame and variation state', () => {
  const { repo, sourceFile, source } = makeRepo()
  const instrument = sourceFile.replace('.track', '.instrument')
  fs.writeFileSync(instrument, JSON.stringify({ ...source, performanceLayout: true, columns: [{ name: 'bass' }] }))
  const start = {
    parameters: { 'slot.1:4.volume': 0.25 },
    instrument: { playing: [], sequences: { 'slot.1:4': { selected: 1 } } }
  }
  const { file } = exportTrack({ repo, sourceFile: instrument, snapshot: { start }, name: '009-house-4' })
  assert.equal(path.extname(file), '.instrument')
  const saved = JSON.parse(fs.readFileSync(file, 'utf8'))
  assert.deepEqual(saved.columns, [{ name: 'bass' }])
  assert.deepEqual(saved.start, start)
  assert.ok(fs.existsSync(path.join(path.dirname(file), saved.frame)))
})
