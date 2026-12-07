// Checks the macro library (sc/macros/*.macro and banks.json, docs/features/macros.md) as SuperCollider reads it
// (sc/lib/macros.scd): fields, steps, binding targets by role, chains and banks. CLI: npm run check-macros
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { barsOf, checkBinding } from './bindings.mjs'

export const MACRO_DIR = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '..', 'sc', 'macros')
// a hit step's sample: a file under sc/samples
const SAMPLE_DIR = path.join(MACRO_DIR, '..', 'samples')
// what a macro does to the energy: its colour on the LC and in the view (sc/lib/macros.scd macroIntents)
export const INTENTS = ['rise', 'hit', 'peak', 'pattern', 'in', 'set', 'out', 'calm', 'colour', 'reset']
// what a macro does in the music; a scene reads it (docs/features/macros.md, The file)
export const FUNCTIONS = ['up', 'down', 'level', 'tension', 'break', 'peak', 'groove', 'reset']
const FIELDS = ['name', 'intent', 'function', 'set', 'call', 'phases', 'pick', 'intensity', 'length', 'steps', 'end', 'returnOver',
  'chain', 'open', 'quantize', 'about']
// a macro whose stems are picked on the LC (sc/lib/macros.scd macroPickSteps): one after another, or all together
export const PICKS = ['order', 'together']
// a Call macro's groups (sc/lib/macros.scd macroCallPlan): up to three, each a word that names slots
export const CALL_GROUPS = 3
const STEPS = ['bind', 'mute', 'unmute', 'solo', 'unsolo', 'break', 'chapter', 'press', 'hold', 'enter', 'leave', 'reset',
  'release', 'macro', 'hit']
const ROLES = ['kick', 'sub', 'bass', 'perc', 'hats', 'clap', 'keys', 'chords', 'pad', 'lead', 'texture', 'fx']
const GROUPS = ['low', 'drums', 'harmony', 'lead', 'texture']
export const BANK_SIZE = 16
// the bank button that swaps a stem (held, see sc/lib/lcxl3-surface.scd): a name in banks.json, no macro file
export const SWAP_BUTTON = 'swap'
// the bank button that latches an LFO onto a control when held (sc/lib/lcxl3-surface.scd): a name in banks.json, no macro file
export const LFO_BUTTON = 'lfo'
// the held buttons: surface actions, not recipes
export const HOLD_BUTTONS = [SWAP_BUTTON, LFO_BUTTON]

// a word that names slots (sc/lib/macros.scd macroSlots): a slot ('1:3'), 'all', a role, a role group, a stem tag
// ('tag:riser,noise'), an energy ('energy:4+'), a mode ('mode:2'), all but some ('!low'), or the first that names any
// ('tag:hook|lead'), several together ('sub+bass')
export const isSlots = word => {
  if (word.includes('|')) return word.split('|').every(isSlots)
  const parts = word.split(/\+(?=[^+])/)
  if (parts.length > 1) return parts.every(isSlots)
  if (word.startsWith('!')) return isSlots(word.slice(1))
  return /^[12]:[1-7]$/.test(word) || word === 'all' || ROLES.includes(word) || GROUPS.includes(word) ||
    /^tag:[a-z0-9-]+(,[a-z0-9-]+)*$/.test(word) || /^energy:[1-5][+-]?$/.test(word) || /^mode:[12]$/.test(word)
}
// a binding target by role ('drums k1') as a slot target the binding check reads; anything else stays
const bySlot = target => {
  const [word, row, ...rest] = String(target ?? '').trim().toLowerCase().split(/\s+/)
  return !rest.length && isSlots(word) && ['k1', 'k2', 'k3', 'level'].includes(row) ? `1:1 ${row}` : target
}

const checkStep = (step, i, length, names) => {
  const at = `step ${i + 1}`, errors = []
  const kinds = STEPS.filter(k => step?.[k] !== undefined)
  if (kinds.length !== 1) return [`${at}: has one of ${STEPS.join(', ')}`]
  const [kind] = kinds, value = step[kind]
  const unknown = Object.keys(step).filter(k => !['at', 'every', kind].includes(k))
  if (unknown.length) errors.push(`${at}: no ${unknown.join(', ')}`)
  const bar = step.at === undefined ? 0 : barsOf(step.at)
  if (!(bar >= 0 && bar <= length)) errors.push(`${at}: at must be bars 0-${length}`)
  if (step.every !== undefined && !(barsOf(step.every) > 0)) errors.push(`${at}: every must be bars > 0`)
  const word = String(value).toLowerCase()
  if (kind === 'bind') {
    if (value === null || typeof value !== 'object') errors.push(`${at}: bind is a binding`)
    else {
      const { spread, stagger, ...binding } = value
      errors.push(...checkBinding({ ...binding, target: bySlot(binding.target) }).map(e => `${at}: ${e}`))
      if (spread !== undefined && !(typeof spread === 'number' && spread >= 0 && spread <= 1)) errors.push(`${at}: spread is 0..1`)
      if (stagger !== undefined && !(barsOf(stagger) >= 0)) errors.push(`${at}: stagger must be bars ≥ 0`)
    }
  } else if (['mute', 'unmute', 'solo', 'unsolo'].includes(kind)) {
    if (!isSlots(word)) errors.push(`${at}: ${kind} names a slot, 'all', a role or a group`)
  } else if (kind === 'break') {
    if (!['on', 'off'].includes(word)) errors.push(`${at}: break is 'on' or 'off'`)
  } else if (kind === 'chapter') {
    if (word !== 'next') errors.push(`${at}: chapter is 'next'`)
  } else if (kind === 'press' || kind === 'hold') {
    const [who, button, ...rest] = word.split(/\s+/)
    if (rest.length || !isSlots(who) || !['b1', 'b2'].includes(button)) errors.push(`${at}: ${kind} is '<slots> b1' or '<slots> b2'`)
  } else if (['enter', 'leave'].includes(kind)) {
    if (word !== 'one') errors.push(`${at}: ${kind} is 'one'`)
  } else if (kind === 'reset') {
    if (word !== 'all') errors.push(`${at}: reset is 'all'`)
  } else if (kind === 'release') {
    if (word !== 'all' && checkBinding({ target: bySlot(word), source: 'sine', depth: 0.1, rate: 1 }).length)
      errors.push(`${at}: release is 'all' or a target`)
  } else if (kind === 'hit') {
    const { sample, gain, room, ...rest } = value ?? {}
    if (Object.keys(rest).length || typeof sample !== 'string') errors.push(`${at}: hit is { sample, gain, room }`)
    else if (!fs.existsSync(path.join(SAMPLE_DIR, sample))) errors.push(`${at}: no sample sc/samples/${sample}`)
    if (gain !== undefined && !(typeof gain === 'number' && gain >= 0 && gain <= 2)) errors.push(`${at}: gain is 0..2`)
    if (room !== undefined && !(typeof room === 'number' && room >= 0 && room <= 1)) errors.push(`${at}: room is 0..1`)
  } else if (kind === 'macro' && !names.has(word)) errors.push(`${at}: no macro '${value}'`)
  return errors
}

// A macro's problems; names = the library's macro names (for chains and macro steps)
export const checkMacro = (macro, names = new Set()) => {
  if (macro === null || typeof macro !== 'object' || Array.isArray(macro)) return ['a macro is an object']
  const errors = []
  const unknown = Object.keys(macro).filter(k => !FIELDS.includes(k))
  if (unknown.length) errors.push(`no field ${unknown.join(', ')} (fields: ${FIELDS.join(', ')})`)
  if (typeof macro.name !== 'string' || !macro.name || macro.name.length > 6) errors.push('name: 1-6 characters (the screen)')
  if (!INTENTS.includes(macro.intent)) errors.push(`intent must be ${INTENTS.join(', ')}`)
  if (!FUNCTIONS.includes(macro.function)) errors.push(`function must be ${FUNCTIONS.join(', ')}`)
  const length = barsOf(macro.length)
  if (!(length > 0)) errors.push('length must be bars > 0')
  if (macro.end !== undefined && !['stay', 'return', 'chain'].includes(macro.end)) errors.push("end is 'stay', 'return' or 'chain'")
  if (macro.end === 'chain' && !names.has(macro.chain)) errors.push(`chain: no macro '${macro.chain}'`)
  if (macro.chain !== undefined && macro.end !== 'chain') errors.push("chain needs end 'chain'")
  if (macro.returnOver !== undefined && !(barsOf(macro.returnOver) >= 0)) errors.push('returnOver must be bars ≥ 0')
  if (macro.open !== undefined && typeof macro.open !== 'boolean') errors.push('open is true or false')
  if (macro.quantize !== undefined && !(barsOf(macro.quantize) > 0)) errors.push('quantize must be bars > 0')
  if (macro.intensity !== undefined && !(typeof macro.intensity === 'number' && macro.intensity >= 0 && macro.intensity <= 1)) {
    errors.push('intensity is 0..1 (the default intensity)')
  }
  if (macro.phases !== undefined) {
    if (macro.phases !== true) errors.push('phases is true')
    if (macro.call !== undefined || macro.set !== undefined) errors.push('phases is not for a Set or Call macro')
    if (!(macro.steps ?? []).some(st => st?.bind)) errors.push('phases needs a bind step (its rows play on the picked stems)')
  }
  if (macro.pick !== undefined) {
    if (!PICKS.includes(macro.pick)) errors.push(`pick is ${PICKS.join(' or ')}`)
    if (macro.call !== undefined || macro.set !== undefined || macro.phases !== undefined) {
      errors.push('pick is not for a Set, Call or phased macro')
    }
  }
  if (macro.set !== undefined) {
    if (!isSlots(String(macro.set).toLowerCase())) errors.push("set names the group's slots ('drums', 'sub+bass')")
    if (!Array.isArray(macro.steps) || macro.steps.length) errors.push('a Set macro has no steps (steps: [])')
    return errors
  }
  if (macro.call !== undefined) {
    const { groups, turn, ...rest } = macro.call ?? {}
    if (Object.keys(rest).length) errors.push('call has groups and turn')
    if (!Array.isArray(groups) || !groups.length || groups.length > CALL_GROUPS ||
      !groups.every(word => typeof word === 'string' && isSlots(word.toLowerCase()))) {
      errors.push(`call.groups: 1-${CALL_GROUPS} words that name slots ('lead', 'texture', 'sub+bass')`)
    }
    if (!(barsOf(turn) > 0)) errors.push('call.turn must be bars > 0')
    if (!Array.isArray(macro.steps)) errors.push('steps is a list (a Call macro may have none)')
    else macro.steps.forEach((step, i) => errors.push(...checkStep(step, i, length, names)))
    return errors
  }
  if (!Array.isArray(macro.steps) || !macro.steps.length) return [...errors, 'steps is a list of at least one step']
  macro.steps.forEach((step, i) => errors.push(...checkStep(step, i, length, names)))
  return errors
}

// a page's guide for the manual: `about` (a text) and `try` ([{ when, macros: [names on this page] }])
const checkPageGuide = (page, names, where) => {
  const here = new Set(page.banks.flat().filter(name => name && names.has(name)))
  if (page.about !== undefined && typeof page.about !== 'string') return [`${where}about is a text`]
  if (page.try === undefined) return []
  if (!Array.isArray(page.try)) return [`${where}try is a list of { when, macros }`]
  return page.try.flatMap((row, r) => typeof row?.when !== 'string' || !Array.isArray(row.macros) || !row.macros.length
    ? [`${where}try ${r + 1}: { when: text, macros: [names] }`]
    : row.macros.filter(name => !here.has(name)).map(name => `${where}try ${r + 1}: '${name}' is not on this page`))
}
// a page: { name, about?, try?, banks: [the Mode 1 bank, the Mode 2 bank] }; a plain bank stands for itself
export const flatBanks = list => list.flatMap(x => Array.isArray(x) ? [x] : x?.banks ?? [])
const checkBankList = (list, names, where = '') => {
  if (!Array.isArray(list) || !list.length) return [`${where}a list of banks or pages`]
  const pageErrors = list.flatMap((x, p) => Array.isArray(x) ? [] : typeof x?.name !== 'string' || !x.name ||
    !Array.isArray(x.banks) || x.banks.length !== 2 ? [`${where}page ${p + 1}: { name, banks: [Mode 1 bank, Mode 2 bank] }`]
    : checkPageGuide(x, names, `${where}page ${p + 1}: `))
  const banks = flatBanks(list)
  return pageErrors.concat(banks.flatMap((bank, b) => !Array.isArray(bank) || bank.length > BANK_SIZE
    ? [`${where}bank ${b + 1}: a list of at most ${BANK_SIZE} macro names`]
    : bank.flatMap(name => name === null || name === '' || HOLD_BUTTONS.includes(name) || names.has(name) ? [] : [`${where}bank ${b + 1}: no macro '${name}'`])))
}
// banks.json: a genre → its banks (lists of up to 16 names) or another genre's name; "default" for the genres it does
// not name. A plain list of banks serves every genre.
export const checkBanks = (sets, names) => {
  if (Array.isArray(sets)) return checkBankList(sets, names)
  if (sets === null || typeof sets !== 'object' || !Object.keys(sets).length) return ['banks maps a genre to its banks']
  return Object.entries(sets).flatMap(([genre, v]) => typeof v === 'string'
    ? (Array.isArray(sets[v]) ? [] : [`${genre}: '${v}' is no genre with banks`])
    : checkBankList(v, names, `${genre}: `))
}
// the banks or pages a genre plays (as SuperCollider picks them, sc/lib/macros.scd macroLoad)
export const pagesOf = (sets, genre = 'default', seen = new Set()) => {
  if (Array.isArray(sets)) return sets
  const v = sets?.[genre]
  if (typeof v === 'string' && !seen.has(genre)) return pagesOf(sets, v, seen.add(genre))
  if (v === undefined && genre !== 'default') return pagesOf(sets, 'default', seen)
  return Array.isArray(v) ? v : []
}
// the banks a genre plays, in order: a page gives its Mode 1 bank, then its Mode 2 bank
export const banksOf = (sets, genre) => flatBanks(pagesOf(sets, genre))

// the library: { macros: Map(name → macro), banks, errors: ['<file>: …'] }
export const loadLibrary = (dir = MACRO_DIR) => {
  const macros = new Map(), errors = []
  const files = fs.existsSync(dir) ? fs.readdirSync(dir).filter(f => f.endsWith('.macro')).sort() : []
  for (const file of files) {
    try { macros.set(path.basename(file, '.macro'), JSON.parse(fs.readFileSync(path.join(dir, file), 'utf8'))) } catch (error) {
      errors.push(`${file}: not JSON (${error.message})`)
    }
  }
  const names = new Set(macros.keys())
  for (const held of HOLD_BUTTONS) {
    if (names.has(held)) errors.push(`${held}.macro: '${held}' is the name of a held button in banks.json`)
  }
  for (const [name, macro] of macros) errors.push(...checkMacro(macro, names).map(e => `${name}.macro: ${e}`))
  let banks = []
  const banksFile = path.join(dir, 'banks.json')
  if (fs.existsSync(banksFile)) {
    try { banks = JSON.parse(fs.readFileSync(banksFile, 'utf8')) } catch (error) { errors.push(`banks.json: not JSON (${error.message})`) }
    errors.push(...checkBanks(banks, names).map(e => `banks.json: ${e}`))
  }
  return { macros, banks, errors }
}

// a script step { bar, macro, length?, intensity?, every?, groups?, cue?, fade? } or { bar, stop }; length 'open': until
// stopped; groups: a Call macro's groups, a phased macro's phases or a pick (lists of slots, '1:3'); cue: bars, the start's
// quantize; fade: true, Peel's stems fade out one after another
export const checkMacroStep = (step, names) => {
  const errors = []
  if (step.macro !== undefined) {
    const extra = Object.keys(step).filter(k => !['bar', 'macro', 'length', 'intensity', 'every', 'groups', 'cue', 'fade',
      'arm', 'glide', 'levels'].includes(k))
    if (extra.length) {
      errors.push(`a macro step has bar, macro (length, intensity, every, groups, cue, fade, arm, glide, levels), not ${extra.join(', ')}`)
    }
    if (step.arm !== undefined && step.arm !== true) errors.push('arm is true (a Set armed by its first press)')
    if (step.glide !== undefined && !(barsOf(step.glide) >= 0)) errors.push('glide must be bars >= 0')
    if (step.levels !== undefined && !(step.levels && typeof step.levels === 'object' && !Array.isArray(step.levels) &&
      Object.entries(step.levels).every(([slot, v]) => /^[12]:[1-7]$/.test(slot) && v >= 0 && v <= 1))) {
      errors.push("levels: slot ('1:3') → level 0..1")
    }
    if (step.groups !== undefined && !(Array.isArray(step.groups) && step.groups.length <= CALL_GROUPS &&
      step.groups.every(g => Array.isArray(g) && g.every(slot => /^[12]:[1-7]$/.test(slot))))) {
      errors.push(`groups: up to ${CALL_GROUPS} lists of slots ('1:3')`)
    }
    if (!names.has(step.macro)) errors.push(`no macro '${step.macro}' in sc/macros`)
    if (step.length !== undefined && step.length !== 'open' && !(barsOf(step.length) > 0)) errors.push("length must be bars > 0 or 'open'")
    if (step.every !== undefined && !(barsOf(step.every) > 0)) errors.push('every must be bars > 0')
    if (step.cue !== undefined && !(barsOf(step.cue) > 0)) errors.push('cue must be bars > 0')
    if (step.fade !== undefined && typeof step.fade !== 'boolean') errors.push('fade is true or false')
    if (step.intensity !== undefined && !(step.intensity >= 0 && step.intensity <= 1)) errors.push('intensity must be 0..1')
  } else {
    if (Object.keys(step).sort().join(',') !== 'bar,stop') errors.push('a stop step has only bar and stop')
    if (step.stop !== 'all' && !names.has(step.stop)) errors.push(`stop: no macro '${step.stop}' in sc/macros ('all': every one)`)
  }
  return errors
}

if (process.argv[1] && fileURLToPath(import.meta.url) === path.resolve(process.argv[1])) {
  const { macros, banks, errors } = loadLibrary()
  for (const e of errors) console.log(`✗ ${e}`)
  const sets = Array.isArray(banks) ? 1 : Object.values(banks).filter(Array.isArray).length
  console.log(`${macros.size} macros, ${sets} bank set(s): ${errors.length ? `${errors.length} problem(s)` : 'ok'}`)
  process.exit(errors.length ? 1 : 0)
}
