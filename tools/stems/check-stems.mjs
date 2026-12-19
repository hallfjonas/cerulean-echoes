// Checks the stem library (sc/stems/<sample>/*.stem) and the stem tracks (sc/tracks/<id>/<id>.track): schema, file
// name = sample + control labels, referenced sample / code / add-on / parent / stems exist, label rules, one stem per
// role / displayName / displayVersion; format 2: layers, kits, amounts, envelopes and held chords.
// Format and rules: docs/features/stems.md.
// usage (in tools/): node stems/check-stems.mjs [<file.stem|file.track> …]   (no files: the whole library)
// Exit 1 if a file has an error.
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

export const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..')

export const STEM_PARAMS = ['space', 'echo', 'pan']
export const STEM_PARAMS_2 = [...STEM_PARAMS, 'room', 'length', 'boost', 'trim', 'transpose', 'echoTime', 'echoFeedback']
const FORMAT_2_FIELDS = ['register', 'push', 'orbit', 'echo', 'layers']
const FORMAT_2_PART = ['length', 'params', 'env', 'voices', 'strike']
const ENGINE_ARGS = ['out', 'post', 'freq']
const RESERVED = ['Brightness', 'Reverb', 'Level', 'Pattern', 'Chords', 'Fog', 'Thin', 'Tension', 'Master', 'Chapter',
  'Break']

export const kebab = text => text.replace(/([a-z0-9])([A-Z])/g, '$1-$2').toLowerCase()
  .replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '')

// File names keep the words of the old labels: Reverb is "space" and Delay is "echo" in a stem's file name (renaming the
// files would break every track and perform script that names them)
const FILE_WORDS = { reverb: 'space', delay: 'echo' }
const fileSlug = text => kebab(text).split('-').map(word => FILE_WORDS[word] ?? word).join('-')

export const stemBaseName = stem => [stem.sample.name, ...['k1', 'k2', 'k3', 'b1', 'b2']
  .map(key => stem.controls[key].label)].map((part, i) => i === 0 ? kebab(part) : fileSlug(part)).join('-')

const typeOf = value => value === null ? 'null' : Array.isArray(value) ? 'array'
  : Number.isInteger(value) ? 'integer' : typeof value

const typeMatches = (value, type) => type === typeOf(value) || type === 'number' && typeOf(value) === 'integer'

export function validate(schema, value, where = '', defs = schema.$defs) {
  if (schema.$ref) return validate(defs[schema.$ref.split('/').pop()], value, where, defs)
  const at = where || '(root)'
  const types = schema.type && [schema.type].flat()
  if (types && !types.some(type => typeMatches(value, type))) return [`${at}: expected ${types.join(' or ')}`]
  if ('const' in schema && value !== schema.const) return [`${at}: must be ${JSON.stringify(schema.const)}`]
  if (schema.enum && !schema.enum.includes(value)) {
    return [`${at}: ${JSON.stringify(value)} not one of ${schema.enum.join(', ')}`]
  }
  const errors = []
  if (typeof value === 'string') {
    if (schema.pattern && !new RegExp(schema.pattern).test(value)) {
      errors.push(`${at}: "${value}" does not match ${schema.pattern}`)
    }
    if (schema.minLength && value.length < schema.minLength) errors.push(`${at}: empty`)
    if (schema.maxLength && value.length > schema.maxLength) {
      errors.push(`${at}: ${value.length} characters, at most ${schema.maxLength}`)
    }
  }
  if (typeof value === 'number') {
    if ('minimum' in schema && value < schema.minimum) errors.push(`${at}: below ${schema.minimum}`)
    if ('maximum' in schema && value > schema.maximum) errors.push(`${at}: above ${schema.maximum}`)
    if ('exclusiveMinimum' in schema && value <= schema.exclusiveMinimum) {
      errors.push(`${at}: must be above ${schema.exclusiveMinimum}`)
    }
  }
  if (Array.isArray(value)) {
    if (schema.minItems && value.length < schema.minItems) errors.push(`${at}: at least ${schema.minItems} items`)
    if (schema.maxItems && value.length > schema.maxItems) errors.push(`${at}: at most ${schema.maxItems} items`)
    if (schema.uniqueItems && new Set(value.map(v => JSON.stringify(v))).size < value.length) {
      errors.push(`${at}: items repeat`)
    }
    if (schema.items) value.forEach((item, i) => errors.push(...validate(schema.items, item, `${where}[${i}]`, defs)))
  }
  if (typeOf(value) === 'object') {
    for (const key of schema.required ?? []) if (!(key in value)) errors.push(`${at}: missing "${key}"`)
    for (const [key, item] of Object.entries(value)) {
      const sub = where ? `${where}.${key}` : key
      if (schema.propertyNames) errors.push(...validate(schema.propertyNames, key, `${sub} (name)`, defs))
      if (schema.properties?.[key]) errors.push(...validate(schema.properties[key], item, sub, defs))
      else if (schema.additionalProperties === false) errors.push(`${at}: unknown field "${key}"`)
      else if (typeof schema.additionalProperties === 'object') {
        errors.push(...validate(schema.additionalProperties, item, sub, defs))
      }
    }
  }
  return errors
}

export function miniErrors(text) {
  const pairs = { ']': '[', '>': '<' }
  const open = []
  for (const ch of text) {
    if (ch === '[' || ch === '<') open.push(ch)
    else if (pairs[ch] && open.pop() !== pairs[ch]) return [`unbalanced "${ch}"`]
  }
  return open.length ? [`unclosed "${open.pop()}"`] : []
}

export function soundInfo(root, name) {
  const file = path.join(root, 'sc', 'sounds', `${name}.scd`)
  if (!fs.existsSync(file)) return null
  const text = fs.readFileSync(file, 'utf8')
  const base = text.match(/~ce\.loadSound\(\\(\w+)\)/)?.[1]
  const baseInfo = base && base !== name ? soundInfo(root, base) : null
  const params = [...text.matchAll(/^\s*([A-Za-z]\w*):\s*\(default:/gm)].map(m => m[1])
  const files = [...(text.match(/files:\s*\[([^\]]*)\]/)?.[1] ?? '').matchAll(/"([^"]+)"/g)].map(m => m[1])
  const argList = text.match(/SynthDef\([^{]*\{\s*\|([^|]*)\|/)?.[1] ?? ''
  const args = argList.split(',').map(arg => arg.trim().match(/^[A-Za-z]\w*/)?.[0]).filter(Boolean)
  const own = { params, files, controllable: [...new Set([...params, ...args])].filter(p => !ENGINE_ARGS.includes(p)) }
  return baseInfo ? { params: [...baseInfo.params, ...own.params], files: [...baseInfo.files, ...own.files],
    controllable: [...new Set([...baseInfo.controllable, ...own.controllable])] } : own
}

const readJson = (file, errors) => {
  try { return JSON.parse(fs.readFileSync(file, 'utf8')) } catch (e) {
    errors.push(`not valid JSON: ${e.message}`)
    return null
  }
}

const loadContext = root => ({
  root,
  stemSchema: JSON.parse(fs.readFileSync(path.join(root, 'sc', 'stems', 'stem.schema.json'), 'utf8')),
  trackSchema: JSON.parse(fs.readFileSync(path.join(root, 'sc', 'stems', 'track.schema.json'), 'utf8')),
  addons: JSON.parse(fs.readFileSync(path.join(root, 'sc', 'stems', 'addons.json'), 'utf8')).addons,
  groups: readGroups(root).groups,
  shown: shownNames(root)
})

const shownKey = meta => [meta.role, meta.displayName, meta.displayVersion].join(' / ')

// Which stems the menu shows under each role / displayName / displayVersion
function shownNames(root) {
  const shown = new Map()
  for (const file of walk(path.join(root, 'sc', 'stems'), '.stem')) {
    const meta = readJson(file, [])?.meta
    if (meta?.displayName) shown.set(shownKey(meta), [...shown.get(shownKey(meta)) ?? [], path.resolve(file)])
  }
  return shown
}

function shownErrors(file, stem, context) {
  const others = (context.shown.get(shownKey(stem.meta)) ?? []).filter(other => other !== path.resolve(file))
  if (!others.length) return []
  const other = path.relative(context.root, others[0])
  return [`meta: role / displayName / displayVersion "${shownKey(stem.meta)}" is also ${other}`]
}

// The knob group library (sc/stems/knob-groups.json): groups of 1-3 knob templates for pages 2-3
export const readGroups = (root = repoRoot) =>
  JSON.parse(fs.readFileSync(path.join(root, 'sc', 'stems', 'knob-groups.json'), 'utf8'))
const KNOB_KINDS = ['param', 'strip', 'engine']
const STRIP_KNOBS = ['thin', 'pan', 'echo']
const ENGINE_KNOBS = ['hits', 'swing']
const OPS = ['scale', 'add', 'set']

// The library itself: every group 1-3 knobs with a label, an about, a default and one way to act
export function groupLibraryErrors(library) {
  const errors = []
  for (const [name, group] of Object.entries(library.groups ?? {})) {
    const at = `group ${name}`
    if (!/^[a-z]+$/.test(name)) errors.push(`${at}: name must be lower-case letters`)
    if (!group.label || !group.about) errors.push(`${at}: needs a label and an about`)
    if (!Array.isArray(group.knobs) || group.knobs.length < 1 || group.knobs.length > 3) {
      errors.push(`${at}: 1 to 3 knobs`)
      continue
    }
    for (const knob of group.knobs) {
      const where = `${at}.${knob.name}`
      const kinds = KNOB_KINDS.filter(kind => kind in knob)
      if (kinds.length !== 1) errors.push(`${where}: needs exactly one of ${KNOB_KINDS.join(', ')}`)
      if (!knob.name || !knob.label || !knob.about) errors.push(`${where}: needs a name, a label and an about`)
      if (knob.label && knob.label.length > 20) errors.push(`${where}: label over 20 characters`)
      if (RESERVED.includes(knob.label)) errors.push(`${where}: label "${knob.label}" is reserved for another job`)
      if (!(knob.default >= 0 && knob.default <= 1)) errors.push(`${where}: default must be 0..1`)
      if (knob.strip && !STRIP_KNOBS.includes(knob.strip)) errors.push(`${where}: strip must be ${STRIP_KNOBS.join(', ')}`)
      if (knob.engine && !ENGINE_KNOBS.includes(knob.engine)) {
        errors.push(`${where}: engine must be ${ENGINE_KNOBS.join(', ')}`)
      }
      if (knob.param && !(OPS.includes(knob.op) && Array.isArray(knob.range) && knob.range.length === 2)) {
        errors.push(`${where}: a param knob needs an op (${OPS.join(', ')}) and a range`)
      }
    }
  }
  for (const [role, names] of Object.entries(library.roles ?? {})) {
    for (const name of names) if (!library.groups?.[name]) errors.push(`roles.${role}: group "${name}" not in the library`)
  }
  return errors
}

// The groups a stem names for pages 2-3 (none: Strip), as { group, defaults }
export const stemPages = stem => (stem.pages ?? ['strip'])
  .map(page => typeof page === 'string' ? { group: page, defaults: {} } : { defaults: {}, ...page })

function pageErrors(stem, sound, context) {
  const errors = []
  const sounds = [stem.sample.name, ...(stem.sample.extra ?? []), ...(stem.layers ?? []).map(l => l.sound)]
    .filter(Boolean).map(name => soundInfo(context.root, name)).filter(Boolean)
  stemPages(stem).forEach((page, i) => {
    const at = `pages[${i}]`
    const group = context.groups[page.group]
    if (!group) {
      errors.push(`${at}: group "${page.group}" not in sc/stems/knob-groups.json`)
      return
    }
    if (group.knobs.length > 3) errors.push(`${at}: group "${page.group}" has more than 3 knobs`)
    for (const [name, value] of Object.entries(page.defaults)) {
      if (!group.knobs.some(knob => knob.name === name)) errors.push(`${at}.defaults: "${name}" is not a knob of ${page.group}`)
      if (!(value >= 0 && value <= 1)) errors.push(`${at}.defaults.${name}: must be 0..1`)
    }
    for (const knob of group.knobs.filter(knob => knob.param)) {
      if (sound && !sounds.some(info => info.controllable.includes(knob.param))) {
        errors.push(`${at}: ${page.group}.${knob.name} needs "${knob.param}", not a parameter of the stem's sounds`)
      }
    }
  })
  if (new Set(stemPages(stem).map(page => page.group)).size < stemPages(stem).length) errors.push('pages: a group twice')
  return errors
}

function nameErrors(file, stem) {
  const errors = []
  const folder = path.basename(path.dirname(file))
  const base = path.basename(file, '.stem')
  if (folder !== stem.sample.name) errors.push(`folder "${folder}" is not the sample "${stem.sample.name}"`)
  if (base !== stem.name) errors.push(`file name "${base}" is not the stem name "${stem.name}"`)
  const expected = stemBaseName(stem)
  const suffix = base.startsWith(expected) ? base.slice(expected.length) : null
  const versionSuffix = /^-([2-9]|[1-9]\d+)$/.test(suffix) || /^(-[a-z][a-z0-9]*)+$/.test(suffix)
  if (suffix === null || !(suffix === '' || versionSuffix)) {
    errors.push(`name should be "${expected}" (or "${expected}-<what changed>", "-2" …), from sample + control labels`)
  }
  return errors
}

const CONVENTIONAL = { k1: { label: 'Brightness', param: 'bright' }, k2: { label: 'Reverb', param: 'space' } }

// The name of a knob follows its job: knob 1 and 2 are Brightness and Reverb, unless the knob drives another parameter
// (then they are named like knob 3); knob 3 and button 2 are named for what they do, never with a name that is
// reserved for another job.
export function knobLabelErrors(key, knob) {
  const errors = []
  const { label, param } = knob
  const convention = CONVENTIONAL[key]
  if (convention && (param === undefined || param === convention.param)) {
    if (label !== convention.label) errors.push(`${key} label must be "${convention.label}" while it drives ${convention.param}`)
    return errors
  }
  if (RESERVED.includes(label)) errors.push(`${key} label "${label}" is reserved for another job`)
  if (!/^[A-Z0-9]/.test(label)) errors.push(`${key} label "${label}" must start with a capital letter`)
  if (!kebab(label)) errors.push(`${key} label "${label}" has no letters for the file name`)
  return errors
}

function labelErrors(stem) {
  const { controls, meta } = stem
  const errors = ['k1', 'k2', 'k3', 'b2'].flatMap(key => knobLabelErrors(key, controls[key]))
  if (controls.b1.label === 'Chords' && meta.role !== 'chords') errors.push('b1 "Chords" only on a chords stem')
  return errors
}

// Column code that asks a Float for .odd / .even: only Integers know them, so the column's code throws and the column
// goes silent (the crash of 2026-12-18: acid-shakers' `b.odd` with b = (k / 16).floor, above Complexity 0.5). Loose:
// a name declared with `var` from a division (without .asInteger) is a Float; so is a .floor / .ceil / .round / .trunc
// that is asked straight away. Comments and strings are left out; a block parameter of the same name may be flagged.
const topLevelSplit = (text, sep) => {
  const parts = []
  let depth = 0, start = 0
  for (let i = 0; i < text.length; i++) {
    const c = text[i]
    if ('([{'.includes(c)) depth++
    else if (')]}'.includes(c) && --depth < 0) return [...parts, text.slice(start, i)]   // the enclosing block ends
    else if (c === sep && depth === 0) { parts.push(text.slice(start, i)); start = i + 1 }
  }
  return [...parts, text.slice(start)]
}

// sclang code without comments, and with empty strings and symbols ($x is a character, which may be a quote)
const stripScd = source => {
  let out = '', i = 0
  while (i < source.length) {
    const c = source[i], next = source[i + 1]
    if (c === '$') { out += source.slice(i, i + 2); i += 2 }
    else if (c === '/' && next === '/') { while (i < source.length && source[i] !== '\n') i++ }
    else if (c === '/' && next === '*') { const end = source.indexOf('*/', i + 2); i = end < 0 ? source.length : end + 2 }
    else if (c === '"' || c === "'") {
      i++
      while (i < source.length && source[i] !== c) i += source[i] === '\\' ? 2 : 1
      out += c + c; i++
    } else { out += c; i++ }
  }
  return out
}

export function floatParityErrors(source) {
  const code = stripScd(source)
  const floats = new Set()
  for (const match of code.matchAll(/\bvar\b/g)) {
    const rest = code.slice(match.index + 3)
    const statement = topLevelSplit(rest, ';')[0]
    for (const part of topLevelSplit(statement, ',')) {
      const [, name, expr] = part.match(/^\s*([a-z]\w*)\s*=\s*([\s\S]*)$/) ?? []
      if (name && !expr.trim().startsWith('{') && expr.includes('/') && !/\.asInt(eger)?\b|\bdiv\b/.test(expr)) floats.add(name)
    }
  }
  const errors = []
  for (const name of floats) {
    for (const match of code.matchAll(new RegExp(`(?<![\\w.\\\\])${name}\\.(odd|even)\\b`, 'g'))) {
      errors.push(`"${match[0]}": ${name} can be a Float (a division), which has no ${match[1]}; use ${name}.asInteger.${match[1]}`)
    }
  }
  for (const match of code.matchAll(/\.(floor|ceil|round|trunc)(\([^()]*\))?\.(odd|even)\b/g)) {
    errors.push(`"${match[0]}": ${match[1]} can give a Float, which has no ${match[3]}; put .asInteger before .${match[3]}`)
  }
  return errors
}

function referenceErrors(file, stem, context) {
  const errors = []
  const dir = path.dirname(file)
  const codeExists = (where, code) => {
    if (code && !fs.existsSync(path.join(dir, code))) {
      errors.push(`${where}: code file "${code}" not found next to the stem`)
    } else if (code) {
      for (const error of floatParityErrors(fs.readFileSync(path.join(dir, code), 'utf8'))) {
        errors.push(`${where}: ${code}: ${error}`)
      }
    }
  }
  const sound = soundInfo(context.root, stem.sample.name)
  if (!sound) errors.push(`sample "${stem.sample.name}" not found in sc/sounds/`)
  for (const extra of stem.sample.extra ?? []) {
    if (!soundInfo(context.root, extra)) errors.push(`sample.extra: "${extra}" not found in sc/sounds/`)
  }
  for (const key of Object.keys(stem.sample.preset ?? {})) {
    if (sound && !sound.controllable.includes(key)) errors.push(`sample.preset: "${key}" is not a parameter of the sample`)
  }
  codeExists('code', stem.code)
  const reads = layerErrors(stem, sound, context, errors)
  const stemParams = stem.format === 2 ? STEM_PARAMS_2 : STEM_PARAMS
  const paramExists = (where, param) => {
    if (sound && !sound.controllable.includes(param) && !stemParams.includes(param)
      && !(stem.layers ?? []).some(layer => soundInfo(context.root, layer.sound ?? stem.sample.name)?.controllable
        .includes(param))) {
      errors.push(`${where}: "${param}" is not a parameter of the sample nor one of ${stemParams.join(', ')}`)
    }
  }
  for (const key of ['k1', 'k2', 'k3']) {
    const knob = stem.controls[key]
    const ways = ['param', 'targets', 'code'].filter(way => knob[way])
    if (ways.length > 1 || (!ways.length && !stem.code && !reads.has(key))) {
      errors.push(`${key}: needs exactly one of "param", "targets", "code" (none only with a stem "code" or a ` +
        'layer that reads it)')
    }
    if (knob.param && !knob.range && !knob.points) errors.push(`${key}: "param" needs a "range"`)
    if (knob.param) paramExists(key, knob.param)
    knob.targets?.forEach((target, i) => {
      paramExists(`${key}.targets[${i}]`, target.param)
      if (!target.range && !target.points) errors.push(`${key}.targets[${i}]: needs a "range" or "points"`)
    })
    for (const target of [knob, ...(knob.targets ?? [])]) {
      if (target.param === 'trim' && target.points) errors.push(`${key}: trim takes a "range", not "points"`)
    }
    codeExists(key, knob.code)
  }
  codeExists('b1', stem.controls.b1.code)
  const b2 = stem.controls.b2
  if ((b2.addon && b2.code) || (!b2.addon && !b2.code && !stem.code && !reads.has('b2'))) {
    errors.push('b2: needs exactly one of "addon", "code" (none only with a stem "code" or a layer that reads it)')
  }
  if (b2.addon) {
    const addon = context.addons[b2.addon]
    if (!addon) errors.push(`b2: add-on "${b2.addon}" not in sc/stems/addons.json`)
    else {
      if (b2.label !== addon.label) {
        errors.push(`b2: add-on "${b2.addon}" is labelled "${addon.label}", not "${b2.label}"`)
      }
      if (!addon.modes.includes(b2.mode)) errors.push(`b2: add-on "${b2.addon}" has no mode "${b2.mode}"`)
    }
  }
  codeExists('b2', b2.code)
  if (stem.parent) {
    const parent = path.join(context.root, 'sc', 'stems', stem.parent)
    if (!fs.existsSync(parent)) errors.push(`parent "${stem.parent}" not found`)
    if (path.dirname(stem.parent) !== stem.sample.name) errors.push('parent must be a version of the same sample')
    if (path.resolve(parent) === path.resolve(file)) errors.push('parent is the stem itself')
  }
  return errors
}

const pointsErrors = (where, points) => points?.some((pt, i) => i > 0 && pt[0] < points[i - 1][0])
  ? [`${where}: points must go up in x`] : []

const usesFormat2 = stem => FORMAT_2_FIELDS.some(key => key in stem) || 'kit' in stem.sample
  || 'tensionFilter' in (stem.frame ?? {})
  || stem.patterns.some(p => FORMAT_2_PART.some(key => key in p) || typeof p.velocity === 'object')
  || ['k1', 'k2', 'k3'].some(key => [stem.controls[key], ...(stem.controls[key].targets ?? [])]
    .some(target => target.points))

// The layers of a stem (a format 1 stem: one layer of its patterns): every pattern has a rhythm or held chords, mini-
// notation brackets, layer sounds, parameters and kit notes exist. Returns the controls the layers read.
function layerErrors(stem, sound, context, errors) {
  const reads = new Set()
  if (stem.format !== 2 && usesFormat2(stem)) errors.push('uses format 2 fields: needs "format": 2')
  const kit = stem.sample.kit
  if (kit) {
    if (stem.pitch !== 'none') errors.push('a kit needs "pitch": "none" (the notes name the kit\'s files)')
    for (const [key, file] of Object.entries(kit)) {
      if (sound && !sound.files.includes(file)) errors.push(`sample.kit.${key}: "${file}" is not a file of the sample`)
    }
  }
  const layers = stem.layers ?? [{}]
  const sounds = [stem.sample.name, ...(stem.sample.extra ?? [])]
  layers.forEach((layer, li) => {
    const where = stem.layers ? `layers[${li}]` : 'patterns'
    const layerSound = layer.sound ?? stem.sample.name
    if (!sounds.includes(layerSound)) errors.push(`${where}: sound "${layerSound}" is not the sample nor in its extra`)
    const info = soundInfo(context.root, layerSound)
    const paramOk = param => !info || info.controllable.includes(param) || STEM_PARAMS_2.includes(param)
    if ((layer.patterns?.length ?? 0) > stem.patterns.length) {
      errors.push(`${where}: ${layer.patterns.length} patterns, the stem has ${stem.patterns.length}`)
    }
    stem.patterns.forEach((pattern, i) => {
      const own = layer.patterns?.[i] ?? {}
      const part = { ...pattern, ...layer, ...own, params: { ...pattern.params, ...layer.params, ...own.params } }
      const at = stem.layers ? `${where} pattern ${i}` : `patterns[${i}]`
      if (!part.rhythm && !part.strike && !stem.code) errors.push(`${at}: needs "rhythm" (or a stem "code" file)`)
      for (const key of ['rhythm', 'notes', 'length', 'velocity']) {
        if (typeof part[key] === 'string') errors.push(...miniErrors(part[key]).map(e => `${at}.${key}: ${e}`))
      }
      for (const param of Object.keys(part.params)) {
        if (!paramOk(param)) errors.push(`${at}: "${param}" is not a parameter of "${layerSound}"`)
      }
      if (kit && part.notes) {
        for (const token of part.notes.match(/[^\s[\]<>@!~]+/g) ?? []) {
          if (!(token in kit)) errors.push(`${at}.notes: "${token}" is not a key of sample.kit`)
        }
      }
    })
    for (const key of ['amount', 'chance']) {
      const a = layer[key]
      if (a && typeof a === 'object') {
        reads.add(a.source)
        errors.push(...pointsErrors(`${where}.${key}`, a.points))
        if (a.param && info && !info.controllable.includes(a.param)) {
          errors.push(`${where}.${key}: "${a.param}" is not a parameter of "${layerSound}"`)
        }
        if (a.zero === 'play' && !a.param) errors.push(`${where}.${key}: "zero": "play" needs a "param"`)
      }
    }
  })
  for (const key of ['k1', 'k2', 'k3']) {
    const knob = stem.controls[key]
    for (const [i, target] of [knob, ...(knob.targets ?? [])].entries()) {
      errors.push(...pointsErrors(i ? `${key}.targets[${i - 1}]` : key, target.points))
    }
  }
  return reads
}

export function checkStem(file, context = loadContext(repoRoot)) {
  const errors = []
  const stem = readJson(file, errors)
  if (!stem) return errors
  const schemaErrors = validate(context.stemSchema, stem)
  if (schemaErrors.length) return schemaErrors
  const sound = soundInfo(context.root, stem.sample.name)
  return [...nameErrors(file, stem), ...labelErrors(stem), ...shownErrors(file, stem, context),
    ...referenceErrors(file, stem, context), ...pageErrors(stem, sound, context)]
}

export function checkTrack(file, context = loadContext(repoRoot)) {
  const errors = []
  const track = readJson(file, errors)
  if (!track) return errors
  const schemaErrors = validate(context.trackSchema, track)
  if (schemaErrors.length) return schemaErrors
  const folder = path.basename(path.dirname(file))
  if (folder !== track.name || path.basename(file, '.track') !== track.name) {
    errors.push(`a track lives at sc/tracks/${track.name}/${track.name}.track`)
  }
  if (!fs.existsSync(path.join(path.dirname(file), track.frame))) errors.push(`frame "${track.frame}" not found`)
  for (const [slot, ref] of [...Object.entries(track.slots), ...Object.entries(track.fx ?? {})]) {
    if (!fs.existsSync(path.join(context.root, 'sc', 'stems', ref))) errors.push(`slot ${slot}: stem "${ref}" not found`)
  }
  errors.push(...trackDefaultErrors(track, context))
  return errors
}

// The keys a track's `defaults` may set for a stem: k1-k3, the page 1 labels (kebab), p<page>.<knob> of its pages
export const defaultKeys = (stem, groups) => [...['k1', 'k2', 'k3'].flatMap(key => [key, kebab(stem.controls[key].label)]),
  ...stemPages(stem).flatMap(({ group }, i) => (groups[group]?.knobs ?? []).map(knob => `p${i + 2}.${knob.name}`))]

function trackDefaultErrors(track, context) {
  const errors = []
  for (const [slot, knobs] of Object.entries(track.defaults ?? {})) {
    const ref = track.slots[slot]
    const file = ref && path.join(context.root, 'sc', 'stems', ref)
    if (!file || !fs.existsSync(file)) {
      errors.push(`defaults: slot ${slot} holds no stem`)
      continue
    }
    const keys = defaultKeys(JSON.parse(fs.readFileSync(file, 'utf8')), context.groups)
    for (const key of Object.keys(knobs)) {
      if (!keys.includes(key)) errors.push(`defaults.${slot}: "${key}" is not a knob of its stem (${keys.join(', ')})`)
    }
  }
  return errors
}

const walk = (dir, ext) => !fs.existsSync(dir) ? [] : fs.readdirSync(dir, { withFileTypes: true })
  .flatMap(entry => entry.isDirectory() ? walk(path.join(dir, entry.name), ext)
    : entry.name.endsWith(ext) ? [path.join(dir, entry.name)] : [])

export function libraryFiles(root = repoRoot) {
  return [...walk(path.join(root, 'sc', 'stems'), '.stem'), ...walk(path.join(root, 'sc', 'tracks'), '.track')]
}

export function checkFiles(files, root = repoRoot) {
  const context = loadContext(root)
  return files.map(file => ({ file, errors: (file.endsWith('.track') ? checkTrack : checkStem)(file, context) }))
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2).map(f => path.resolve(process.env.INIT_CWD ?? process.cwd(), f))
  const results = checkFiles(args.length ? args : libraryFiles())
  for (const { file, errors } of results) {
    const name = path.relative(repoRoot, file)
    if (!errors.length) console.log(`ok    ${name}`)
    for (const error of errors) console.log(`FAIL  ${name}: ${error}`)
  }
  const failed = results.filter(r => r.errors.length).length
  console.log(`${results.length} files, ${failed} with errors`)
  process.exit(failed ? 1 : 0)
}
