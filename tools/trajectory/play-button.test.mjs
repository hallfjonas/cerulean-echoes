import { test } from 'node:test'
import assert from 'node:assert/strict'
import { playAction } from './play-button.mjs'

test('the loaded track: Play, then Pause and Resume', () => {
  assert.equal(playAction({ transport: 'stopped', playingId: null, picked: 'a' }), 'play')
  assert.equal(playAction({ transport: 'playing', playingId: 'a', picked: 'a' }), 'pause')
  assert.equal(playAction({ transport: 'paused', playingId: 'a', picked: 'a' }), 'resume')
})

test('another track picked: Play loads it, whether the old one plays or is paused', () => {
  for (const transport of ['playing', 'paused']) assert.equal(playAction({ transport, playingId: 'a', picked: 'b' }), 'play')
})

test('a page without a picker keeps Pause and Resume', () => {
  assert.equal(playAction({ transport: 'playing', playingId: 'a', picked: '' }), 'pause')
  assert.equal(playAction({ transport: 'paused', playingId: 'a', picked: '' }), 'resume')
})
