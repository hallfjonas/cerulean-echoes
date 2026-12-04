import assert from 'node:assert/strict'
import test from 'node:test'
import { actOf } from './autoperform.mjs'
import { BANK_SIZE, SWAP_BUTTON, banksOf, pagesOf, checkBanks, checkMacro, checkMacroStep, loadLibrary } from './macros.mjs'

const names = new Set(['drop', 'reset'])
const macro = steps => ({ name: 'Test', intent: 'hit', function: 'peak', length: 4, steps })

test('macros: the library passes; three named pages of two banks hold no macro twice, each ends on Swap, the group Sets on page 1', () => {
  const { macros, banks, errors } = loadLibrary()
  assert.deepEqual(errors, [])
  assert.deepEqual(pagesOf(banks, 'house').map(p => p.name), ['Ride', 'Build & drop', 'Break & return'])
  const all = banksOf(banks, 'house')
  assert.equal(all.length, 6)
  assert.ok(all.every(bank => bank.length === BANK_SIZE && bank.every(name => !name || name === SWAP_BUTTON || macros.has(name))))
  assert.ok(all.every(bank => bank[BANK_SIZE - 1] === SWAP_BUTTON))
  const banked = all.flat().filter(name => name && name !== SWAP_BUTTON)
  assert.equal(new Set(banked).size, banked.length)
  const sets = [...all[0].slice(0, 3), ...all[1].slice(0, 3)].map(n => macros.get(n).set)
  assert.deepEqual(sets, ['kick+sub', 'bass', 'drums', 'harmony', 'lead', 'texture'])
  for (const genre of ['groove-techno', 'techno', 'ambient', 'polka']) assert.deepEqual(banksOf(banks, genre), all)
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
  assert.match(checkMacro({ ...macro([{ break: 'on' }]), function: 'party' }, names).join(), /function must be/)
  assert.deepEqual(checkMacro(macro([{ mute: 'tag:riser,noise|texture' }, { unmute: '!low' }, { solo: 'energy:4+' },
    { press: 'mode:2 b1' }, { bind: { target: '!low k2', source: 'sine', depth: 0.2, rate: 2, spread: 1, stagger: '1b' } },
    { bind: { target: 'all level', source: 'duck', depth: 0.3, rate: '1b' } },
    { bind: { target: 'drums level', source: 'gate', depth: 1, rate: '0.5b' } }]), names), [])
  assert.match(checkMacro(macro([{ mute: 'tag:' }]), names).join(), /names a slot/)
  assert.deepEqual(checkMacro(macro([{ mute: 'kick+sub' }, { solo: 'energy:4+' }, { unmute: 'energy:4++kick' }]), names), [])
  assert.deepEqual(checkMacro({ name: 'DrmSet', intent: 'set', function: 'level', set: 'drums', length: 1, steps: [] }, names), [])
  assert.match(checkMacro({ name: 'DrmSet', intent: 'set', function: 'level', set: 'drums', length: 1,
    steps: [{ mute: 'kick' }] }, names).join(), /no steps/)
  assert.deepEqual(checkBanks({ house: [{ name: 'Ride', banks: [['drop'], ['reset']] }] }, names), [])
  assert.match(checkBanks({ house: [{ name: 'Ride', banks: [['drop']] }] }, names).join(), /page 1/)
  assert.match(checkMacro(macro([{ bind: { target: 'all k1', source: 'sine', depth: 0.2, rate: 2, spread: 2 } }]), names).join(), /spread/)
  assert.match(checkMacro({ ...macro([{ break: 'on' }]), name: 'Toolong' }, names).join(), /1-6 characters/)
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
