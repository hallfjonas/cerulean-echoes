import test from 'node:test'
import assert from 'node:assert/strict'
import { howlText, micOptions } from './audience-mic.mjs'
import { MIC_GAIN_RANGE, MIC_GAIN_DEFAULT } from './mic-gain.mjs'

test('mic options: Off first, then every input', () => {
  assert.deepEqual(micOptions({ current: '', inputs: ['MacBook Air Microphone', 'Scarlett 2i2'] }), [
    { value: '', label: 'Off' },
    { value: 'MacBook Air Microphone', label: 'MacBook Air Microphone' },
    { value: 'Scarlett 2i2', label: 'Scarlett 2i2' },
  ])
})

test('mic options: a mic in use that is no longer listed stays selectable', () => {
  const options = micOptions({ current: 'Scarlett 2i2', inputs: ['MacBook Air Microphone'] })
  assert.deepEqual(options.map(option => option.value), ['', 'Scarlett 2i2', 'MacBook Air Microphone'])
})

test('mic level: the start value lies in the range', () => {
  assert.ok(MIC_GAIN_RANGE[0] <= MIC_GAIN_DEFAULT && MIC_GAIN_DEFAULT <= MIC_GAIN_RANGE[1])
})

test('howl text: where the feedback was and what the guard did', () => {
  assert.equal(howlText({ freq: 2400, notches: 2, off: false }),
    'Feedback at 2.4 kHz notched out (2 of 6 notches in use)')
  assert.match(howlText({ freq: 630, notches: 6, off: true }), /^Feedback at 630 Hz would not stop: Mon switched off/)
})
