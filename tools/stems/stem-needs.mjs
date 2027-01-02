// What a stem needs from the frame it plays in, and what a frame offers (bug #126). A stem's code files call functions
// of its track's frame (`fr.moodAt`, `fr.stabHere`) and read keys a frame's `build` puts on the track (`tr.colour`);
// a frame that lacks one makes the stem fail at its first note. The stem lists them in `needs`, the frame in a
// `// offers:` comment line; both are derived from the code here, so they can be re-checked (check-stems) and
// rewritten (--write). Format: docs/features/stems.md ("Frame needs").
// usage (in tools/): node stems/stem-needs.mjs [--write]   (no flag: list what differs from the code; exit 1 if any)
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

const here = path.dirname(fileURLToPath(import.meta.url))
const defaultRoot = path.resolve(here, '..', '..')

// Keys every stem track has, read from sc/lib/stemtrack.scd: the top-level keys of the track Event ~ce.loadStemTrack
// makes, the keys its methods set on it (`self.chapter = …`) and the keys set on `track` (or `t`) anywhere in the file
// (`track.genre = …`, ~ce.liveBpm's `track[\bpm0]`). Not a frame's to offer, so never a stem's need.
export function stemTrackKeys(source) {
  const text = stripComments(source)
  const keys = new Set()
  const start = text.search(/\btrack = \(/)
  if (start >= 0) {
    let depth = 0, prev = ''
    for (let i = text.indexOf('(', start); i < text.length; i++) {
      const c = text[i]
      if ('([{'.includes(c)) depth++
      else if (')]}'.includes(c)) { if (--depth === 0) break }
      else if (depth === 1 && /[a-zA-Z]/.test(c) && /[(,]/.test(prev)) {
        const m = text.slice(i).match(/^([a-zA-Z]\w*):(?!:)/)
        if (m) keys.add(m[1])
      }
      if (!/\s/.test(c)) prev = c
    }
    const block = text.slice(start)
    for (const m of block.matchAll(/(?<![\w.])self\.([a-zA-Z]\w*)\s*=(?!=)/g)) keys.add(m[1])
  }
  for (const m of text.matchAll(/(?<![\w.])(?:track|t)(?:\.([a-zA-Z]\w*)|\[\\([a-zA-Z]\w*)\])\s*=(?!=)/g)) keys.add(m[1] ?? m[2])
  return keys
}
const coreCache = new Map()
export const coreTrackKeys = (root = defaultRoot) => {
  if (!coreCache.has(root)) {
    coreCache.set(root, stemTrackKeys(fs.readFileSync(path.join(root, 'sc', 'lib', 'stemtrack.scd'), 'utf8')))
  }
  return coreCache.get(root)
}
// The frame keys stemtrack.scd itself reads (its header): the frame's own keys are the others
export const STANDARD_FRAME_KEYS = new Set(['chordAt', 'chordAtK', 'nextChords', 'chapterBars', 'orbits', 'states',
  'samples', 'maps', 'stems', 'build', 'global', 'globalOrbit', 'aliases', 'masterless', 'tensionEchoAmt',
  'tensionRoomAmt', 'uiHead', 'uiGlobal', 'lkNote', 'lkCtl', 'lkStart', 'lkKeys', 'lkPadNames', 'lkPadToggle',
  'lkPadColours', 'lkPadKnobNames', 'lkPadKnobName', 'lkPadVelocity', 'lkPadDefaults', 'lkKnobNames', 'lpPress',
  'lpRelease', 'lpButton', 'lpFocus', 'lpLeds', 'lpView', 'lpLabels', 'lpPad8', 'lpSide', 'lpLeds8', 'chordRow',
  'surface', 'ccStart'])

// SC source without comments and with empty strings ("…" and '…'), so neither is read as code; characters ($x) stay
export function stripComments(text) {
  let out = ''
  for (let i = 0; i < text.length; i++) {
    const c = text[i], next = text[i + 1]
    if (c === '$') { out += c + (next ?? ''); i++ }
    else if (c === '"' || c === "'") {
      let j = i + 1
      while (j < text.length && text[j] !== c) j += text[j] === '\\' ? 2 : 1
      out += c + c
      i = j
    } else if (c === '/' && next === '/') {
      while (i < text.length && text[i] !== '\n') i++
      out += '\n'
    } else if (c === '/' && next === '*') {
      let depth = 1
      i += 2
      while (i < text.length && depth) {
        if (text[i] === '/' && text[i + 1] === '*') { depth++; i += 2 }
        else if (text[i] === '*' && text[i + 1] === '/') { depth--; i += 2 }
        else i++
      }
      i--
    } else out += c
  }
  return out
}

const escape = text => text.replace(/[[\]\\.]/g, ch => `\\${ch}`)

// The number of arguments of the call whose "(" is at text[open]: top-level commas inside the balanced brackets
export function argCount(text, open) {
  let depth = 0, commas = 0, empty = true
  for (let i = open; i < text.length; i++) {
    const c = text[i]
    if (c === '$') { i++; empty = false; continue }
    if (c === '"' || c === "'") {
      i++
      while (i < text.length && text[i] !== c) i += text[i] === '\\' ? 2 : 1
      empty = false
      continue
    }
    if ('([{'.includes(c)) depth++
    else if (')]}'.includes(c)) { if (--depth === 0) return empty ? 0 : commas + 1 }
    else if (c === ',' && depth === 1) commas++
    else if (depth >= 1 && !/\s/.test(c)) empty = false
  }
  return commas + 1
}

// The frame functions and track keys a code file reads, as "fr.<name>" / "tr.<name>"; a frame function the code calls
// gets the fewest arguments it is called with, "fr.degMidi/3" (the frame itself not counted). The frame is reached as
// `fr`, `frame`, `tr[\frame]` or any variable bound to one of these; the track as `tr`, `track`, `col[\track]` or a
// variable bound to it. A key that is tested first (`fr[\stabGap].notNil`, `fr[\x] !? …`) is optional, not a need;
// a key the code writes (`tr.kept = …`) is the stem's own.
export function codeNeeds(source, core = coreTrackKeys()) {
  const text = stripComments(source)
  const trackRoots = ['tr', 'track', 'col[\\track]']
  const frameRoots = ['fr', 'frame', ...trackRoots.map(root => `${root}[\\frame]`)]
  const binds = (roots) => {
    const found = new Set()
    const re = new RegExp(`(?<![\\w.])([a-z]\\w*)\\s*=\\s*(${roots.map(escape).join('|')})(?![\\w.\\[])`, 'g')
    for (const m of text.matchAll(re)) found.add(m[1])
    return [...found]
  }
  const tracks = [...new Set([...trackRoots, ...binds(['col[\\track]'])])]
  const frames = [...new Set([...frameRoots, ...binds(tracks.map(t => `${t}[\\frame]`))])]
  const access = roots => new RegExp(`(?<![\\w.\\\\])(?:${roots.map(escape).join('|')})` +
    `(?:\\.([a-zA-Z]\\w*)(\\()?|\\[\\\\([a-zA-Z]\\w*)\\])(\\s*(?:\\.notNil|\\.isNil|!\\?|\\?\\?|\\?(?!\\?)|=(?!=)))?`, 'g')
  const collect = (roots, prefix, skip) => {
    const used = new Map(), optional = new Set()   // key → fewest call arguments (Infinity: read, not called)
    for (const m of text.matchAll(access(roots))) {
      const key = m[1] ?? m[3]
      if (skip(key)) continue
      if (m[4]) { optional.add(key); continue }
      const args = m[2] ? argCount(text, m.index + m[0].length - 1) : Infinity
      used.set(key, Math.min(used.get(key) ?? Infinity, args))
    }
    return [...used].filter(([key]) => !optional.has(key))
      .map(([key, args]) => `${prefix}.${key}${prefix === 'fr' && args !== Infinity ? `/${args}` : ''}`)
  }
  const fromFrame = collect(frames, 'fr', () => false)
  // tr[\frame].x is counted above
  const fromTrack = collect(tracks, 'tr', key => core.has(key))
  return [...new Set([...fromFrame, ...fromTrack])].sort()
}

// The code files of a stem (paths next to it): the stem's code and those of k1-k3, b1, b2
export const stemCodeFiles = stem => [stem.code, ...['k1', 'k2', 'k3', 'b1', 'b2'].map(key => stem.controls?.[key]?.code)]
  .filter(Boolean)

// What a stem's code needs (sorted); missing code files are skipped (check-stems names them)
export function stemNeeds(file, stem = JSON.parse(fs.readFileSync(file, 'utf8'))) {
  const needs = new Set()
  for (const code of stemCodeFiles(stem)) {
    const codeFile = path.join(path.dirname(file), code)
    if (fs.existsSync(codeFile)) for (const need of codeNeeds(fs.readFileSync(codeFile, 'utf8'))) needs.add(need)
  }
  return [...needs].sort()
}

// The frame's own top-level keys (the outermost Event's keys at the start of a line, minus the standard ones; a
// function as "fr.<name>/<n>", n = its arguments without a default value, the frame not counted) and the track keys
// its code puts on the track (`track.colour = …`), as "tr.<name>"
export function frameDefines(source, core = coreTrackKeys()) {
  const text = stripComments(source)
  const own = [...text.matchAll(/^([a-zA-Z]\w*):[ \t]*(\{[ \t]*(?:\|([^|]*)\||arg\b([^;]*);)?)?/gm)]
    .filter(m => !STANDARD_FRAME_KEYS.has(m[1]))
    .map(m => {
      if (!m[2]) return `fr.${m[1]}`
      const params = (m[3] ?? m[4] ?? '').split(',').map(p => p.trim()).filter(Boolean).slice(1)
      if (params.some(p => p.startsWith('...'))) return `fr.${m[1]}`
      return `fr.${m[1]}/${params.filter(p => !p.includes('=')).length}`
    })
  const onTrack = [...text.matchAll(/(?<![\w.])track(?:\.([a-zA-Z]\w*)|\[\\([a-zA-Z]\w*)\])\s*=(?!=)/g)]
    .map(m => m[1] ?? m[2]).filter(key => !core.has(key))
  return [...new Set([...own, ...onTrack.map(key => `tr.${key}`)])].sort()
}

// The frame's `// offers: fr.a fr.b tr.c` line (null: none). One line; "// offers: none" for a frame that offers
// nothing of its own.
export const OFFERS_LINE = /^\/\/ offers:(.*)$/m
export function frameDeclared(source) {
  const m = source.match(OFFERS_LINE)
  if (!m) return null
  const names = m[1].trim().split(/\s+/).filter(Boolean)
  return names.length === 1 && names[0] === 'none' ? [] : names
}
export const offersLine = names => `// offers: ${names.length ? names.join(' ') : 'none'}`

// What a stem track's frame offers: its declaration; a frame without one (check-stems refuses it) offers what its code
// defines
export function frameOffers(frameFile) {
  const source = fs.readFileSync(frameFile, 'utf8')
  return frameDeclared(source) ?? frameDefines(source)
}

// Why a stem cannot play in a frame (null: it can). A need "fr.x/3" is met by an offer "fr.x/n" with n <= 3 (a
// function that wants no more arguments than the stem gives) or a plain "fr.x"; any other need by the same name.
const nameOf = need => need.replace(/\/\d+$/, '')
const argsOf = need => need.match(/\/(\d+)$/)?.[1] ?? null
export function misfit(needs, offers) {
  const missing = [], fewer = []
  for (const need of needs ?? []) {
    const offer = offers.find(o => nameOf(o) === nameOf(need))
    if (!offer) missing.push(nameOf(need).replace(/^(fr|tr)\./, ''))
    else if (argsOf(need) !== null && argsOf(offer) !== null && Number(argsOf(offer)) > Number(argsOf(need))) {
      fewer.push(`the frame's ${nameOf(need).slice(3)} wants ${argsOf(offer)} arguments, the stem gives ${argsOf(need)}`)
    }
  }
  const why = [missing.length ? `the frame has no ${missing.join(', ')}` : null, ...fewer].filter(Boolean)
  return why.length ? why.join('; ') : null
}

// A stem track's frame file (sc/tracks/<id>/<id>.track → its frame)
export function trackFrame(trackFile) {
  const track = JSON.parse(fs.readFileSync(trackFile, 'utf8'))
  return path.join(path.dirname(trackFile), track.frame)
}

// Every library stem's needs that misfit a frame: { ref: reason }; a stem file that is not valid JSON is left out
// (check-stems names it)
export function frameMisfits(frameFile, root = defaultRoot) {
  const offers = frameOffers(frameFile)
  const out = {}
  for (const file of libraryStems(root)) {
    let stem
    try { stem = JSON.parse(fs.readFileSync(file, 'utf8')) } catch { continue }
    const why = misfit(stem?.needs, offers)
    if (why) out[path.relative(path.join(root, 'sc', 'stems'), file).split(path.sep).join('/')] = why
  }
  return out
}

const walk = (dir, test) => !fs.existsSync(dir) ? [] : fs.readdirSync(dir, { withFileTypes: true })
  .flatMap(entry => entry.isDirectory() ? walk(path.join(dir, entry.name), test)
    : test(entry.name) ? [path.join(dir, entry.name)] : [])
export const libraryStems = (root = defaultRoot) => walk(path.join(root, 'sc', 'stems'), name => name.endsWith('.stem')).sort()
export const frameFiles = (root = defaultRoot) => walk(path.join(root, 'sc', 'tracks'), name => name.endsWith('-frame.scd')).sort()

const sameList = (a, b) => JSON.stringify([...(a ?? [])].sort()) === JSON.stringify([...(b ?? [])].sort())

// A stem file with `needs` set (an empty list removes the key), its formatting kept: the key goes after "code", else
// after "pitch"
export function withNeeds(text, needs) {
  const lines = text.split('\n')
  const start = lines.findIndex(line => /^ {2}"needs": \[/.test(line))
  if (start >= 0) {
    const end = lines.findIndex((line, i) => i >= start && /\],?$/.test(line))
    lines.splice(start, end - start + 1)
  }
  if (needs.length) {
    const after = [/^ {2}"code": /, /^ {2}"pitch": /].map(re => lines.findIndex(line => re.test(line))).find(i => i >= 0)
    const block = ['  "needs": [', ...needs.map((need, i) => `    "${need}"${i < needs.length - 1 ? ',' : ''}`), '  ],']
    lines.splice(after + 1, 0, ...block)
  }
  return lines.join('\n')
}

// A frame file with its `// offers:` line set: replaced in place, else after the header comment
export function withOffers(text, names) {
  const line = offersLine(names)
  if (OFFERS_LINE.test(text)) return text.replace(OFFERS_LINE, line)
  const lines = text.split('\n')
  const first = lines.findIndex(l => !l.startsWith('//'))
  const at = lines.slice(0, first).findIndex(l => l.startsWith('// @'))
  lines.splice(at >= 0 ? at : first, 0, line)
  return lines.join('\n')
}

// What differs between the declarations and the code: [{ file, declared, derived }]
export function needsReport(root = defaultRoot) {
  const out = []
  for (const file of libraryStems(root)) {
    const stem = JSON.parse(fs.readFileSync(file, 'utf8'))
    const derived = stemNeeds(file, stem)
    if (!sameList(stem.needs, derived)) out.push({ file, kind: 'stem', declared: stem.needs ?? [], derived })
  }
  for (const file of frameFiles(root)) {
    const source = fs.readFileSync(file, 'utf8')
    const derived = frameDefines(source), declared = frameDeclared(source)
    if (declared === null || !sameList(declared, derived)) out.push({ file, kind: 'frame', declared, derived })
  }
  return out
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const write = process.argv.includes('--write')
  const report = needsReport()
  for (const { file, kind, declared, derived } of report) {
    const name = path.relative(defaultRoot, file)
    if (write) {
      const text = fs.readFileSync(file, 'utf8')
      fs.writeFileSync(file, kind === 'stem' ? withNeeds(text, derived) : withOffers(text, derived))
      console.log(`wrote ${name}: ${derived.join(' ') || 'none'}`)
    } else {
      console.log(`${name}: declared ${declared === null ? '(nothing)' : declared.join(' ') || 'none'}, ` +
        `the code ${derived.join(' ') || 'none'}`)
    }
  }
  if (!write) console.log(report.length ? `${report.length} files differ (node stems/stem-needs.mjs --write)` : 'all in step')
  process.exit(!write && report.length ? 1 : 0)
}
