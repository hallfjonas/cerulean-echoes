import { test } from 'node:test'
import assert from 'node:assert/strict'
import { controllerRows, mountControllerRig } from './controller-panel.mjs'

test('two equal-named LC inputs have distinct labels and only the active one is marked', () => {
  const port = { name: 'LCXL3', kind: 'lc', input: 'MIDI Out', via: 'custom' }
  const rows = controllerRows([{ ...port, id: '31' }, { ...port, id: '32', active: true }])
  assert.deepEqual(rows.map(row => row.label), ['LCXL3 · MIDI Out · 31', 'LCXL3 · MIDI Out · 32'])
  assert.deepEqual(rows.map(row => row.active), [false, true])
})

test('the Drums assignment is sent to the player and restored independently of a track', async () => {
  const values = new Map()
  const storage = { getItem: key => values.get(key), setItem: (key, value) => values.set(key, value) }
  const sent = []
  const request = async (path, { body }) => { sent.push([path, JSON.parse(body)]); return { ok: true } }
  const status = { textContent: '' }
  const rig = mountControllerRig(status, () => {}, { storage, request })
  await rig.choose('32')
  assert.equal(rig.drums, '32')
  const restored = mountControllerRig(status, () => {}, { storage, request })
  assert.equal(restored.drums, '32')
  await Promise.resolve()
  await restored.choose('')
  assert.deepEqual(sent, [['sc/controller-rig', { drums: '32' }], ['sc/controller-rig', { drums: '32' }],
    ['sc/controller-rig', { drums: '' }]])
  assert.equal(restored.drums, '')
})
