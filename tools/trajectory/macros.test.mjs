import assert from 'node:assert/strict'
import test from 'node:test'
import { actOf } from './autoperform.mjs'
import { BANK_SIZE, HOLD_BUTTONS, LFO_BUTTON, SWAP_BUTTON, banksOf, pagesOf, checkBanks, checkMacro, checkMacroStep, loadLibrary } from './macros.mjs'

const names = new Set(['drop', 'reset'])
const macro = steps => ({ name: 'Test', intent: 'hit', function: 'peak', length: 4, steps })

test('macros: the library passes; three named pages of two banks hold no macro twice but Reset over Swap on each, a LvlSet per mode on page 1', () => {
  const { macros, banks, errors } = loadLibrary()
  assert.deepEqual(errors, [])
  assert.deepEqual(pagesOf(banks, 'house').map(p => p.name), ['Ride', 'Build & drop', 'Break & return'])
  const all = banksOf(banks, 'house')
  assert.equal(all.length, 6)
  assert.ok(all.every(bank => bank.length === BANK_SIZE && bank.every(name => !name || HOLD_BUTTONS.includes(name) || macros.has(name))))
  assert.ok(all.every(bank => bank[BANK_SIZE - 1] === SWAP_BUTTON))
  assert.ok(all.every(bank => bank[BANK_SIZE / 2 - 1] === 'reset'))
  const banked = all.flat().filter(name => name && !HOLD_BUTTONS.includes(name) && name !== 'reset')
  assert.equal(new Set(banked).size, banked.length)
  assert.deepEqual([all[0][0], all[1][0]].map(n => macros.get(n).set), ['mode:1', 'mode:2'])
  for (const genre of ['groove-techno', 'techno', 'ambient', 'polka']) assert.deepEqual(banksOf(banks, genre), all)
})

test('macros: the LFO button sits top left of Build & drop and Break & return in Mode 1, and nowhere else', () => {
  const { banks } = loadLibrary()
  const all = banksOf(banks, 'house')
  assert.deepEqual(all.map(bank => bank.indexOf(LFO_BUTTON)), [-1, -1, 0, -1, 0, -1])
})

test('macros: a page guide names macros that sit on that page', () => {
  const names = new Set(['drop', 'build-up'])
  const page = (extra) => [{ name: 'P', banks: [['drop', null], ['build-up']], ...extra }]
  assert.deepEqual(checkBanks({ default: page({ about: 'text', try: [{ when: 'now', macros: ['drop'] }] }) }, names), [])
  assert.match(checkBanks({ default: page({ try: [{ when: 'now', macros: ['reset'] }] }) }, names)[0], /'reset' is not on this page/)
  assert.match(checkBanks({ default: page({ try: [{ when: 'now', macros: [] }] }) }, names)[0], /try 1/)
  assert.match(checkBanks({ default: page({ about: 3 }) }, names)[0], /about is a text/)
})

test('macros: each colour is one area of its bank; a Set sits top left, the Pats beside, all Cuts side by side in one bottom row', () => {
  const { macros, banks } = loadLibrary()
  const intentOf = name => !name ? 'empty' : HOLD_BUTTONS.includes(name) ? name : macros.get(name).intent
  for (const bank of banksOf(banks, 'default')) {
    const intents = bank.map(intentOf)
    for (const intent of new Set(intents)) {
      const first = intents.indexOf(intent), seen = new Set([first]), todo = [first]
      while (todo.length) {
        const b = todo.pop(), sides = [b - 8, b + 8, b % 8 ? b - 1 : -1, b % 8 < 7 ? b + 1 : -1]
        for (const n of sides) if (n >= 0 && n < BANK_SIZE && intents[n] === intent && !seen.has(n)) seen.add(n) && todo.push(n)
      }
      assert.equal(seen.size, intents.filter(x => x === intent).length, `${bank[0]}: ${intent} is split`)
    }
    const set = bank.findIndex(name => macros.get(name)?.set)
    if (set >= 0) {
      assert.equal(set, 0)
      assert.ok(bank.slice(3, 6).every(name => macros.get(name).steps[0].press?.endsWith(' b1')))
    }
  }
  const cuts = banksOf(banks, 'default').map(bank => bank.flatMap((name, i) => name?.endsWith('-cut') ? [i] : []))
    .filter(places => places.length)
  assert.equal(cuts.length, 1, 'the Cuts are in one bank')
  assert.ok(cuts[0][0] >= 8 && cuts[0].every((place, i) => place === cuts[0][0] + i), 'side by side in the bottom row')
  assert.ok([...macros.keys()].every(name => !name.endsWith('-hit')))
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
  const call = { name: 'Call', intent: 'pattern', function: 'groove', length: 8, steps: [] }
  assert.deepEqual(checkMacro({ ...call, call: { groups: ['lead', 'texture', 'sub+bass'], turn: 2 } }, names), [])
  assert.match(checkMacro({ ...call, call: { groups: ['lead', 'a', 'b', 'c'], turn: 2 } }, names).join(), /call.groups/)
  assert.match(checkMacro({ ...call, call: { groups: ['nobody'], turn: 2 } }, names).join(), /call.groups/)
  assert.match(checkMacro({ ...call, call: { groups: ['lead'], turn: 0 } }, names).join(), /call.turn/)
  assert.deepEqual(checkMacro({ ...macro([{ at: 0, every: 1, leave: 'one' }]), pick: 'order' }, names), [])
  assert.match(checkMacro({ ...macro([{ mute: 'kick' }]), pick: 'some' }, names).join(), /pick is order or together/)
  assert.match(checkMacro({ ...call, call: { groups: ['lead'], turn: 2 }, pick: 'together' }, names).join(), /pick is not for/)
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
  assert.deepEqual(checkMacroStep({ bar: 4, macro: 'drop', every: 4, groups: [['1:6'], ['1:7', '2:5']] }, names), [])
  assert.match(checkMacroStep({ bar: 4, macro: 'drop', groups: [['lead']] }, names).join(), /groups/)
  assert.deepEqual(actOf({ bar: 4, macro: 'drop', groups: [['1:6']] }).args, ['{"name":"drop","groups":[["1:6"]]}'])
  assert.deepEqual(actOf({ bar: 4, macro: 'drop', length: 2 }), { kind: 'macro', args: ['{"name":"drop","length":2}'] })
  assert.deepEqual(actOf({ bar: 8, stop: 'drop' }), { kind: 'unmacro', args: ['drop'] })
  assert.deepEqual(checkMacroStep({ bar: 4, macro: 'drop', cue: 2, fade: true, groups: [['1:3', '1:1']] }, names), [])
  assert.match(checkMacroStep({ bar: 4, macro: 'drop', cue: 0 }, names).join(), /cue/)
  assert.match(checkMacroStep({ bar: 4, macro: 'drop', fade: 'yes' }, names).join(), /fade/)
  assert.deepEqual(actOf({ bar: 4, macro: 'drop', cue: 2, fade: true }).args, ['{"name":"drop","cue":2,"fade":true}'])
})
