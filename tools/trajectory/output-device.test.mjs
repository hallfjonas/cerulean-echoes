import test from 'node:test'
import assert from 'node:assert/strict'
import { outputOptions } from './output-device.mjs'

test('output options: the system default first, then every output', () => {
  assert.deepEqual(outputOptions({ current: '', outputs: ['MacBook Pro Speakers', 'BlackHole 2ch'] }), [
    { value: '', label: 'System default' },
    { value: 'MacBook Pro Speakers', label: 'MacBook Pro Speakers' },
    { value: 'BlackHole 2ch', label: 'BlackHole 2ch' },
  ])
})

test('output options: an output in use that is no longer listed stays selectable', () => {
  const options = outputOptions({ current: 'USB DAC', outputs: ['MacBook Pro Speakers'] })
  assert.deepEqual(options.map(option => option.value), ['', 'USB DAC', 'MacBook Pro Speakers'])
})
