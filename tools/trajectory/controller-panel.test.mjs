import { test } from 'node:test'
import assert from 'node:assert/strict'
import { controllerRows } from './controller-panel.mjs'

test('two equal-named LC inputs have distinct labels and only the active one is marked', () => {
  const port = { name: 'LCXL3', kind: 'lc', input: 'MIDI Out', via: 'custom' }
  const rows = controllerRows([{ ...port, id: '31' }, { ...port, id: '32', active: true }])
  assert.deepEqual(rows.map(row => row.label), ['LCXL3 · MIDI Out · 31', 'LCXL3 · MIDI Out · 32'])
  assert.deepEqual(rows.map(row => row.active), [false, true])
})
