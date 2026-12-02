// Checks the auto-perform scripts (perform/<track>/<script>.json, see autoperform.mjs) against their track: the meta
// fields (sections in order, inside `bars`, every step in a section), the shape of every step, every CC a control of
// the track's @ctl tags, every press one of its buttons, on a stem track every page knob one of its @page knobs and
// every mute / solo / reset / swap a slot with a stem, every bind step a binding on a control of the track (bindings.mjs),
// Launchkey pads 36-51, LK CCs 1 / 21-28 / 31-38, keys that parse,
// velocities 0..1, and the `take` meta field of a take (perform/<track>/takes/<take>.json, checked like a script).
// A track's scripts are checked against its SuperCollider version (sc/tracks/<id>/<id>.scd). A stem track (sc/tracks/<id>/<id>.track) takes its controls from
// its stems and frame.
// usage (in tools/): node trajectory/check-perform.mjs [<track.scd | track.track> …]
//   (default: every track that has scripts)
// Exit 1 if a script fails.
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'
import { parse } from '../lcxl-layout/ctl.mjs'
import { LK_CCS, PADS, isLaunchkeyStep, keyNotes } from './autoperform.mjs'
import { trackTags } from '../stems/stem-tags.mjs'
import { checkBinding, checkRelease } from './bindings.mjs'
import { checkMacroStep, loadLibrary } from './macros.mjs'

const here = path.dirname(fileURLToPath(import.meta.url))
const repo = path.resolve(here, '..', '..')
export const PERFORM = path.join(here, 'perform')
const BASE = { k1: 12, k2: 20, k3: 28, fader: 4, b1: 36, b2: 44 }
const BUTTONS = ['b1', 'b2']

// cc → { name, button } for every control the @ctl tags name (Mode 2 = CC + 48, column 8 global on both)
export const controlsOf = src => {
  const tags = parse(src, '')
  const controls = new Map()
  const add = (cc, row, name) => controls.set(cc, { name, button: BUTTONS.includes(row) })
  for (const ctl of tags.ctls) {
    for (let col = ctl.from; col <= ctl.to; col++) {
      const head = tags.cols[`${ctl.mode}:${col}`] ?? `${ctl.mode}:${col}`
      add(BASE[ctl.row] + col + (/^B?2$/.test(ctl.mode) ? 48 : 0), ctl.row, `${head} ${ctl.name}`)
    }
  }
  for (const [row, { name }] of Object.entries(tags.global)) {
    add(BASE[row] + 8, row, `Global ${name}`)
    if (!tags.globalSame) add(BASE[row] + 56, row, `Global ${name}`)
  }
  controls.surface = surfaceOf(tags)
  return controls
}

// A stem track's LC surface (its @page tags): the slots that hold a stem, their page counts, the page knob ids
// ('1:3 p2 k1'). A hand-written track has none.
const surfaceOf = tags => {
  const stemTrack = /\(stem track\)\s*$/.test(tags.title)
  const slotOf = (mode, col) => `${mode === '16' ? 1 : 2}:${col}`
  const slots = new Map(), knobs = new Set()
  if (stemTrack) for (const ctl of tags.ctls) if (ctl.row === 'k1') slots.set(slotOf(ctl.mode, ctl.from), 1)
  for (const page of tags.pages) {
    const slot = slotOf(page.mode, page.col)
    slots.set(slot, Math.max(slots.get(slot) ?? 1, page.page))
    if (page.knob) knobs.add(`${slot} p${page.page} k${page.knob}`)
  }
  return { slots, knobs }
}
const STEM_REF = /^[A-Za-z0-9]+\/[a-z0-9-]+\.stem$/

const checkSurfaceStep = (step, at, surface) => {
  const errors = [], keys = Object.keys(step).sort().join(',')
  const slotOk = slot => surface.slots.has(slot) || errors.push(`${at}: slot '${slot}' holds no stem (stem tracks only)`)
  if (step.knob !== undefined) {
    if (!['bar,knob,value', 'bar,knob,ramp,value'].includes(keys)) errors.push(`${at}: needs bar, knob, value (ramp)`)
    if (!surface.knobs.has(step.knob)) errors.push(`${at}: knob '${step.knob}' is not a page knob of the track`)
    if (!(step.value >= 0 && step.value <= 1)) errors.push(`${at}: value must be 0..1`)
    if (step.ramp !== undefined && !(step.ramp > 0)) errors.push(`${at}: ramp must be > 0 bars`)
  } else if (step.reset !== undefined) {
    if (keys !== 'bar,page,reset') errors.push(`${at}: a reset step has bar, reset, page`)
    if (slotOk(step.reset) === true && !(Number.isInteger(step.page) && step.page >= 1 && step.page <= surface.slots.get(step.reset)))
      errors.push(`${at}: page must be 1-${surface.slots.get(step.reset)} for ${step.reset}`)
  } else if (step.swap !== undefined) {
    if (keys !== 'bar,stem,swap') errors.push(`${at}: a swap step has bar, swap, stem`)
    slotOk(step.swap)
    if (!STEM_REF.test(step.stem ?? '') || !fs.existsSync(path.join(repo, 'sc', 'stems', step.stem)))
      errors.push(`${at}: stem '${step.stem}' is not in sc/stems`)
  } else {
    const kind = step.mute !== undefined ? 'mute' : 'solo'
    if (keys !== `bar,${kind}`) errors.push(`${at}: a ${kind} step has only bar and ${kind}`)
    slotOk(step[kind])
  }
  return errors
}
let macroNamesCache = null
const macroNames = () => macroNamesCache ??= new Set(loadLibrary().macros.keys())
const isSurfaceStep = step => ['knob', 'mute', 'solo', 'reset', 'swap'].some(k => step[k] !== undefined)
// a binding's target is a knob or fader of the track's @ctl tags, or one of its page knobs
const bindTargetOf = controls => ({ cc, page }) => page !== undefined
  ? (controls.surface?.knobs ?? new Set()).has(page) : controls.has(cc) && !controls.get(cc).button

const isBar = bar => Number.isFinite(bar) && bar >= 0
const SCRIPT_FIELDS = ['track', 'steps', 'title', 'bars', 'mood', 'sections', 'take']
const TAKE_SOURCES = ['human', 'auto', 'mixed']
const SECTION_FIELDS = ['name', 'from', 'to', 'intent']
const isText = text => typeof text === 'string' && text.trim() !== ''
const hasOnly = (step, required, optional = []) => required.every(k => k in step) &&
  Object.keys(step).every(k => required.includes(k) || optional.includes(k))

const checkTake = take => {
  if (take === null || typeof take !== 'object' || Array.isArray(take)) return ['take must be an object']
  const errors = []
  if (!hasOnly(take, ['source', 'recordedAt', 'trackHash', 'cps', 'inputs'], ['script', 'events']))
    errors.push('take: needs source, recordedAt, trackHash, cps, inputs (script events)')
  if (!TAKE_SOURCES.includes(take.source)) errors.push(`take: source must be one of ${TAKE_SOURCES.join(', ')}`)
  if (!isText(take.recordedAt) || Number.isNaN(Date.parse(take.recordedAt)))
    errors.push('take: recordedAt must be an ISO time')
  if (!/^[0-9a-f]{40}$/.test(take.trackHash)) errors.push('take: trackHash must be a sha1 in hex')
  if (!(take.cps > 0)) errors.push('take: cps must be a number > 0')
  if (!Array.isArray(take.inputs) || !take.inputs.every(isText))
    errors.push('take: inputs must be a list of port names')
  if (take.script !== undefined && !isText(take.script)) errors.push('take: script must be a text')
  if (take.events !== undefined && !isText(take.events)) errors.push('take: events must be a text')
  return errors
}

const checkMeta = script => {
  const errors = []
  const unknown = Object.keys(script).filter(k => !SCRIPT_FIELDS.includes(k))
  if (unknown.length) errors.push(`unknown field ${unknown.join(', ')} (fields: ${SCRIPT_FIELDS.join(', ')})`)
  if (script.title !== undefined && !isText(script.title)) errors.push('title must be a text')
  if (script.mood !== undefined && !isText(script.mood)) errors.push('mood must be a text')
  if (script.bars !== undefined && !(script.bars > 0)) errors.push('bars must be a number > 0')
  if (script.take !== undefined) errors.push(...checkTake(script.take))
  if (script.sections === undefined) return errors
  if (!Array.isArray(script.sections)) return [...errors, 'sections is not a list']
  script.sections.forEach((section, i) => {
    const at = `section ${i + 1} (${section.name})`
    const previous = script.sections[i - 1]
    if (!hasOnly(section, ['name', 'from', 'to'], ['intent'])) errors.push(`${at}: needs name, from, to (intent)`)
    if (!isText(section.name) || section.name.trim().split(/\s+/).length > 2)
      errors.push(`${at}: name must be one or two words`)
    if (section.intent !== undefined && !isText(section.intent)) errors.push(`${at}: intent must be a text`)
    if (!isBar(section.from) || !(section.to > section.from)) errors.push(`${at}: needs 0 ≤ from < to (bars)`)
    if (previous && section.from < previous.to) errors.push(`${at}: starts before section ${i} ends (${previous.to})`)
    if (script.bars !== undefined && section.to > script.bars) errors.push(`${at}: ends after bar ${script.bars}`)
  })
  return errors
}

const checkLaunchkeyStep = (step, at) => {
  const errors = []
  if (step.keys !== undefined) {
    if (!hasOnly(step, ['bar', 'keys'], ['velocity', 'length'])) errors.push(`${at}: needs bar, keys (velocity length)`)
    if (typeof step.keys !== 'string' || !keyNotes(step.keys))
      errors.push(`${at}: keys '${step.keys}' must be note names or MIDI numbers, space-separated ('c3 e3 g3')`)
    if (step.velocity !== undefined && !(step.velocity > 0 && step.velocity <= 1)) errors.push(`${at}: velocity 0..1`)
    if (step.length !== undefined && !(step.length > 0)) errors.push(`${at}: length must be > 0 bars`)
  } else if (step.pad !== undefined) {
    if (!hasOnly(step, ['bar', 'pad'], ['velocity'])) errors.push(`${at}: needs bar, pad (velocity)`)
    if (!(Number.isInteger(step.pad) && step.pad >= PADS[0] && step.pad <= PADS[1]))
      errors.push(`${at}: pad must be a note ${PADS[0]}-${PADS[1]}`)
    if (step.velocity !== undefined && !(step.velocity > 0 && step.velocity <= 1)) errors.push(`${at}: velocity 0..1`)
  } else {
    if (!hasOnly(step, ['bar', 'lk', 'value'], ['ramp'])) errors.push(`${at}: needs bar, lk, value (ramp)`)
    if (!LK_CCS.includes(step.lk)) errors.push(`${at}: lk ${step.lk} is not the mod wheel (1) or a knob (21-28, 31-38)`)
    if (!(step.value >= 0 && step.value <= 1)) errors.push(`${at}: value must be 0..1`)
    if (step.ramp !== undefined && !(step.ramp > 0)) errors.push(`${at}: ramp must be > 0 bars`)
  }
  return errors
}

export const checkScript = (script, controls, trackId) => {
  const errors = []
  if (script.track !== trackId) errors.push(`track is '${script.track}', expected '${trackId}'`)
  if (!Array.isArray(script.steps)) return [...errors, 'steps is not a list']
  errors.push(...checkMeta(script))
  const sections = Array.isArray(script.sections) && script.sections.length ? script.sections : null
  script.steps.forEach((step, i) => {
    const at = `step ${i + 1} (bar ${step.bar})`
    const keys = Object.keys(step).sort().join(',')
    if (!isBar(step.bar)) errors.push(`${at}: bar must be a number ≥ 0`)
    else if (sections && !sections.some(s => s.from <= step.bar && step.bar < s.to))
      errors.push(`${at}: in no section`)
    if (script.bars !== undefined && step.bar + (step.ramp ?? 0) > script.bars)
      errors.push(`${at}: ends after bar ${script.bars}`)
    if (step.bind !== undefined) {
      if (keys !== 'bar,bind') errors.push(`${at}: a bind step has only bar and bind`)
      errors.push(...checkBinding(step.bind, bindTargetOf(controls)).map(e => `${at}: ${e}`))
    } else if (step.macro !== undefined || step.stop !== undefined) {
      errors.push(...checkMacroStep(step, macroNames()).map(e => `${at}: ${e}`))
    } else if (step.release !== undefined) {
      if (keys !== 'bar,release') errors.push(`${at}: a release step has only bar and release`)
      errors.push(...checkRelease(step.release).map(e => `${at}: ${e}`))
    } else if (isSurfaceStep(step)) errors.push(...checkSurfaceStep(step, at, controls.surface ?? { slots: new Map(), knobs: new Set() }))
    else if (isLaunchkeyStep(step)) errors.push(...checkLaunchkeyStep(step, at))
    else if (step.press !== undefined) {
      if (keys !== 'bar,press') errors.push(`${at}: a press step has only bar and press`)
      else if (!controls.has(step.press)) errors.push(`${at}: press ${step.press} is not a control of the track`)
      else if (!controls.get(step.press).button) errors.push(`${at}: press ${step.press} is not a button`)
    } else {
      if (!['bar,cc,value', 'bar,cc,ramp,value'].includes(keys)) errors.push(`${at}: needs bar, cc, value (ramp)`)
      else if (!controls.has(step.cc)) errors.push(`${at}: cc ${step.cc} is not a control of the track`)
      if (!(step.value >= 0 && step.value <= 1)) errors.push(`${at}: value must be 0..1`)
      if (step.ramp !== undefined && !(step.ramp > 0)) errors.push(`${at}: ramp must be > 0 bars`)
    }
  })
  return errors
}

const trackIdOf = file => path.basename(file, path.extname(file))
const jsonFiles = dir => fs.existsSync(dir)
  ? fs.readdirSync(dir).filter(f => f.endsWith('.json') && !f.endsWith('.lab.json')).sort().map(f => path.join(dir, f))
  : []
export const scriptFiles = trackId => jsonFiles(path.join(PERFORM, trackId))
const takeFiles = trackId => jsonFiles(path.join(PERFORM, trackId, 'takes'))

const stemTrackOf = trackId => {
  const file = path.join(repo, 'sc', 'tracks', trackId, trackId + '.track')
  return fs.existsSync(file) ? file : null
}
export const trackFileOf = stemTrackOf
// The SuperCollider version of a track (its .scd, else its stem track), or null
export const scTrackFileOf = trackId => {
  const file = path.join(repo, 'sc', 'tracks', trackId, trackId + '.scd')
  return fs.existsSync(file) ? file : stemTrackOf(trackId)
}
// a stem track's controls come from its stems and frame (stem-tags.mjs), an SC track's from its comments
export const tagSource = file => file.endsWith('.track') ? trackTags(file) : fs.readFileSync(file, 'utf8')

// { file: errors[] } for every script and take of the track
export const checkTrack = file => {
  const controls = controlsOf(tagSource(file))
  return Object.fromEntries([...scriptFiles(trackIdOf(file)), ...takeFiles(trackIdOf(file))].map(script => {
    try { return [script, checkScript(JSON.parse(fs.readFileSync(script, 'utf8')), controls, trackIdOf(file))] }
    catch (error) { return [script, [error.message]] }
  }))
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2).map(f => path.resolve(process.env.INIT_CWD ?? process.cwd(), f))
  const files = args.length ? args : fs.readdirSync(PERFORM, { withFileTypes: true }).filter(e => e.isDirectory())
    .map(e => e.name).sort().flatMap(id => {
      const found = [...new Set([scTrackFileOf(id), trackFileOf(id)].filter(Boolean))]
      return found.length ? found : [path.join(PERFORM, id)]
    })
  let failed = false
  for (const file of files) {
    if (!fs.existsSync(file)) {
      console.log(`${path.basename(file)}: FAIL no track file for these scripts`)
      failed = true
      continue
    }
    for (const [script, errors] of Object.entries(checkTrack(file))) {
      const name = path.relative(PERFORM, script) + (file.endsWith('.scd') ? ' (SuperCollider)' : '')
      console.log(errors.length ? `${name}: FAIL\n  ${errors.join('\n  ')}` : `${name}: ok`)
      failed ||= errors.length > 0
    }
  }
  process.exit(failed ? 1 : 0)
}
