import assert from 'node:assert/strict'
import test from 'node:test'
import { actOf } from './autoperform.mjs'
import { BANK_SIZE, banksOf, checkBanks, checkMacro, checkMacroStep, loadLibrary } from './macros.mjs'

const names = new Set(['drop', 'reset'])
const macro = steps => ({ name: 'Test', intent: 'hit', length: 4, steps })

test('macros: the library passes; house and groove techno play 32 different moves in banks 1-2, the group ins and outs in 3-4', () => {
  const { macros, banks, errors } = loadLibrary()
  assert.deepEqual(errors, [])
  for (const genre of ['house', 'groove-techno']) {
    const all = banksOf(banks, genre), two = all.slice(0, 2)
    assert.equal(all.length, 4)
    assert.ok(two.every(bank => bank.length === BANK_SIZE))
    assert.equal(new Set(two.flat()).size, 2 * BANK_SIZE)
    assert.ok(all.flat().every(name => !name || macros.has(name)))
    const groups = all.slice(2).flat().filter(Boolean)
    assert.equal(new Set(groups).size, 20)
    assert.equal(groups.filter(n => macros.get(n).intent === 'down').length, 10)
  }
  assert.deepEqual(banksOf(banks, 'techno'), banksOf(banks, 'groove-techno'))
  assert.deepEqual(banksOf(banks, 'ambient'), banksOf(banks, 'default'))
})

test('macros: steps by role, every, end modes; the check names what is wrong', () => {
  assert.deepEqual(checkMacro(macro([{ at: 0, bind: { target: 'drums k1', source: 'ramp', to: 0.2, over: 2 } },
    { at: 0, every: 1, leave: 'one' }, { at: 2, mute: 'kick' }, { at: 4, press: 'all b1' }, { at: 1, macro: 'drop' }]), names), [])
  assert.match(checkMacro(macro([{ at: 0, mute: 'kick', solo: 'pad' }]), names).join(), /one of/)
  assert.match(checkMacro(macro([{ at: 5, mute: 'kick' }]), names).join(), /at must be bars 0-4/)
  assert.match(checkMacro(macro([{ bind: { target: 'drums k9', source: 'ramp', to: 0.2, over: 2 } }]), names).join(), /target/)
  assert.match(checkMacro(macro([{ mute: 'nobody' }]), names).join(), /names a slot/)
  assert.match(checkMacro(macro([{ press: 'all b3' }]), names).join(), /press is/)
  assert.match(checkMacro({ ...macro([{ break: 'on' }]), end: 'chain', chain: 'nope' }, names).join(), /chain: no macro 'nope'/)
  assert.match(checkMacro({ ...macro([{ break: 'on' }]), intent: 'loud' }, names).join(), /intent must be/)
  assert.match(checkMacro({ ...macro([{ break: 'on' }]), name: 'A name far too long' }, names).join(), /1-14 characters/)
  assert.match(checkBanks([Array(17).fill('drop')], names).join(), /at most 16/)
  assert.match(checkBanks([['drop', 'nope']], names).join(), /no macro 'nope'/)
  assert.deepEqual(checkBanks({ house: [['drop']], techno: 'house' }, names), [])
  assert.match(checkBanks({ house: [['nope']] }, names).join(), /house: bank 1: no macro 'nope'/)
  assert.match(checkBanks({ techno: 'jazz' }, names).join(), /'jazz' is no genre with banks/)
})

test('macros: script steps start and stop a macro; they go to SC as macro / unmacro acts', () => {
  assert.deepEqual(checkMacroStep({ bar: 4, macro: 'drop', length: 2, intensity: 0.5 }, names), [])
  assert.deepEqual(checkMacroStep({ bar: 8, stop: 'all' }, names), [])
  assert.match(checkMacroStep({ bar: 4, macro: 'nope' }, names).join(), /no macro 'nope'/)
  assert.match(checkMacroStep({ bar: 4, macro: 'drop', intensity: 2 }, names).join(), /intensity/)
  assert.deepEqual(actOf({ bar: 4, macro: 'drop', length: 2 }), { kind: 'macro', args: ['{"name":"drop","length":2}'] })
  assert.deepEqual(actOf({ bar: 8, stop: 'drop' }), { kind: 'unmacro', args: ['drop'] })
})
