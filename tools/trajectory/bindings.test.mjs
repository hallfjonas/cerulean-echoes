// The binding checks (bindings.mjs) as SuperCollider reads a binding (sc/lib/bindings.scd)
// usage (in tools/): npm test
import assert from 'node:assert/strict'
import test from 'node:test'
import { barsOf, checkBinding, checkRelease, targetOf } from './bindings.mjs'

test('bindings: targets by slot, page knob, column 8 name or CC; bars or beats', () => {
  assert.deepEqual(targetOf('1:3 k1'), { cc: 15 })
  assert.deepEqual(targetOf('2:3 level'), { cc: 55 })
  assert.deepEqual(targetOf('1:3 p2 k1'), { page: '1:3 p2 k1' })
  assert.deepEqual(targetOf('Fog'), { cc: 20 })
  assert.deepEqual(targetOf('cc 21'), { cc: 21 })
  assert.equal(targetOf('1:8 k1'), null)
  assert.equal(barsOf('3b'), 0.75)
  assert.equal(barsOf(2), 2)
})

test('bindings: a Fade and an LFO pass; wrong source, mode, field, range and target are refused', () => {
  assert.deepEqual(checkBinding({ target: '1:3 k1', source: 'ramp', to: 'default', over: '6b', curve: 'ease-out' }), [])
  assert.deepEqual(checkBinding({ target: 'fog', source: 'ramp', mode: 'add', to: -0.3, over: 2, until: 'never' }), [])
  assert.deepEqual(checkBinding({ target: 'fog', source: 'drift', depth: 0.2, rate: 2, seed: 4, quantize: 4 }), [])
  assert.deepEqual(checkBinding({ target: 'fog', source: 'ramp', to: '+0.2', over: 1 }), [])
  assert.match(checkBinding({ target: 'fog', source: 'noise' }).join(), /source must be/)
  assert.match(checkBinding({ target: 'fog', source: 'sine', mode: 'write', depth: 0.2, rate: 1 }).join(), /takes mode add/)
  assert.match(checkBinding({ target: 'fog', source: 'sine', depth: 0.2, rate: 1, to: 1 }).join(), /has no to/)
  assert.match(checkBinding({ target: 'fog', source: 'ramp', to: 2, over: 1 }).join(), /to must be/)
  assert.match(checkBinding({ target: 'fog', source: 'sine', depth: 0, rate: 1 }).join(), /depth/)
  assert.match(checkBinding({ target: 'fog', source: 'ramp', to: 1, over: 1, until: 'soon' }).join(), /until/)
  assert.match(checkBinding({ target: 'fog', source: 'ramp', to: 1, over: 1 }, () => false).join(), /not a control/)
  assert.deepEqual(checkRelease('all'), [])
  assert.deepEqual(checkRelease('1:3 p2 k1'), [])
  assert.equal(checkRelease('x').length, 1)
})
