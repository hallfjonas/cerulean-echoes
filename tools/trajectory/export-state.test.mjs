import { test } from 'node:test'
import assert from 'node:assert/strict'
import { nextTrackName, exportOutcome } from './export-state.mjs'

test('the suggested name counts up past the names that exist', () => {
  assert.equal(nextTrackName('009-house', ['009-house']), '009-house-2')
  assert.equal(nextTrackName('009-house-2', ['009-house', '009-house-2', '009-house-3']), '009-house-4')
})

test('a taken name asks for the overwrite approval, any other refusal is an error', () => {
  assert.deepEqual(exportOutcome(409, { error: '009-house-2 exists' }, '009-house-2'), { needsOverwrite: '009-house-2' })
  assert.deepEqual(exportOutcome(200, { name: '009-house-2', replaced: true }, 'x'), { saved: 'Saved as 009-house-2 (replaced)' })
  assert.deepEqual(exportOutcome(409, { error: 'Nothing to export: pause or stop the track first' }, 'x'),
    { error: 'Nothing to export: pause or stop the track first' })
})
