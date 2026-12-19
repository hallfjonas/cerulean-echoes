// Licence inventory: reads one license.json per sample folder (sc/samples/<folder>, samples/<folder>), derives the
// set of exact licences of every stem and track from the sample folders they load, and prints the set with its
// obligation labels. Only warns: exit 1 only when a license.json is malformed. Writes no legal judgement.
// Format and rules: docs/features/samples-and-sounds.md ("Licence inventory").
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

export const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..')
export const OWN = 'LicenseRef-repo-own'
const AUDIO = /\.(wav|flac|mp3|m4a|ogg|aif|aiff)$/i

const readJson = file => JSON.parse(fs.readFileSync(file, 'utf8'))
const dirs = dir => fs.existsSync(dir) ? fs.readdirSync(dir, { withFileTypes: true }).filter(e => e.isDirectory()).map(e => e.name).sort() : []
const walk = dir => fs.readdirSync(dir, { withFileTypes: true })
  .flatMap(e => e.isDirectory() ? walk(path.join(dir, e.name)) : [path.join(dir, e.name)])

// Where licence files live: [key prefix, directory under the repo]. The key of a folder is "sc/samples/vcsl" etc.
const ROOTS = ['sc/samples', 'samples']

export function checkEntry(entry, where) {
  const errors = []
  const warnings = []
  const need = (obj, label, key, type) => { if (typeof obj[key] !== type) errors.push(`${label}: "${key}" must be a ${type}`) }
  const licenceOk = id => typeof id === 'string' && (id === 'unknown' || /^LicenseRef-[A-Za-z0-9.-]+$/.test(id) || /^[A-Za-z0-9][A-Za-z0-9.+-]*$/.test(id))
  const one = (obj, label, top) => {
    if (!licenceOk(obj.license)) errors.push(`${label}: "license" must be an SPDX id, LicenseRef-<name> or unknown`)
    need(obj, label, 'verified', 'boolean')
    if (top) for (const key of ['source', 'author', 'attribution']) need(obj, label, key, 'string')
    if (obj.verified === true && obj.license === 'unknown') errors.push(`${label}: verified: true needs a licence, not unknown`)
    if (typeof obj.license === 'string' && obj.license.startsWith('LicenseRef-') && obj.license !== OWN && !obj.licenseUrl)
      warnings.push(`${label}: ${obj.license} has no licenseUrl (link to the licence text)`)
  }
  one(entry, where, true)
  if (entry.format !== 1) errors.push(`${where}: "format" must be 1`)
  if (entry.files !== undefined) {
    if (typeof entry.files !== 'object' || entry.files === null || Array.isArray(entry.files)) errors.push(`${where}: "files" must be an object`)
    else for (const [file, e] of Object.entries(entry.files)) one({ ...e }, `${where} files["${file}"]`, false)
  }
  return { errors, warnings }
}

// Obligation labels derived from a licence id, never stored in a license.json.
export function obligations(id) {
  if (id === 'unknown') return ['unknown']
  if (id === OWN || id === 'CC0-1.0' || id === 'Unlicense') return []
  const labels = []
  if (/^CC-BY/.test(id) || id === 'MIT' || /^(BSD|Apache)/.test(id)) labels.push('attribution')
  if (/-SA/.test(id)) labels.push('share-alike')
  if (/-NC/.test(id)) labels.push('non-commercial')
  if (/-ND/.test(id)) labels.push('no-derivatives')
  if (id === 'LicenseRef-CC-Sampling-Plus-1.0') labels.push('attribution', 'see-text')
  if (!labels.length) labels.push('see-text')
  return [...new Set(labels)]
}
export const obligationsOf = set => [...new Set([...set].flatMap(obligations))].sort()

export function loadInventory(root = repoRoot) {
  const folders = new Map()
  const errors = []
  const warnings = []
  for (const base of ROOTS) {
    for (const name of dirs(path.join(root, base))) {
      const key = `${base}/${name}`
      const dir = path.join(root, base, name)
      const hasAudio = walk(dir).some(f => AUDIO.test(f))
      const file = path.join(dir, 'license.json')
      if (!fs.existsSync(file)) {
        if (hasAudio) warnings.push(`${key}: no license.json`)
        continue
      }
      let entry
      try { entry = readJson(file) } catch (e) { errors.push(`${key}/license.json: not valid JSON (${e.message})`); continue }
      const result = checkEntry(entry, `${key}/license.json`)
      errors.push(...result.errors)
      warnings.push(...result.warnings)
      if (result.errors.length) continue
      const set = new Set()
      for (const f of walk(dir).filter(f => AUDIO.test(f))) {
        const rel = path.relative(dir, f).split(path.sep).join('/')
        set.add(entry.files?.[rel]?.license ?? entry.license)
      }
      if (!set.size) set.add(entry.license)
      const verifiedAll = entry.verified && Object.values(entry.files ?? {}).every(e => e.verified)
      folders.set(key, { key, name, base, entry, set, verified: Boolean(verifiedAll) })
    }
  }
  return { folders, errors, warnings }
}

// Which sample folders a piece of text (a sound, a stem, a frame, a track) loads: "folder/…" strings and "repo:folder/…".
export function foldersIn(text, inventory) {
  const used = new Set()
  for (const f of inventory.folders.values()) {
    const name = f.name.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')
    const re = f.base === 'samples' ? new RegExp(`repo:${name}/`) : new RegExp(`["'/]${name}/`)
    if (re.test(text)) used.add(f.key)
  }
  if (/vcslFiles/.test(text) && inventory.folders.has('sc/samples/vcsl')) used.add('sc/samples/vcsl')
  if (/_sf2_file/.test(text) && inventory.folders.has('sc/samples/gm')) used.add('sc/samples/gm')
  return used
}

const read = file => fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : ''

function licenceSet(inventory, used, { own = true } = {}) {
  const set = new Set()
  for (const key of used) for (const id of inventory.folders.get(key).set) set.add(id)
  if (!set.size && own) set.add(OWN)
  return set
}

// Stem: its sound file (sc/sounds/<sample.name>.scd) plus the stem's own text; no sample folder = the repo's own code.
export function stemSets(inventory, root = repoRoot) {
  const out = new Map()
  const stemsDir = path.join(root, 'sc', 'stems')
  for (const dir of dirs(stemsDir)) {
    for (const f of fs.readdirSync(path.join(stemsDir, dir)).filter(f => f.endsWith('.stem'))) {
      const text = read(path.join(stemsDir, dir, f))
      let name = ''
      try { name = JSON.parse(text).sample?.name ?? '' } catch { continue }
      const used = foldersIn(read(path.join(root, 'sc', 'sounds', `${name}.scd`)) + text, inventory)
      out.set(`${dir}/${f}`, { used, set: licenceSet(inventory, used) })
    }
  }
  return out
}

// Track: a stem track = the stems of its slots + its frame (+ the engine's reverb IRs); a live track = the files it names.
export function trackSets(inventory, root = repoRoot, stems = stemSets(inventory, root)) {
  const out = new Map()
  const tracksDir = path.join(root, 'sc', 'tracks')
  for (const id of dirs(tracksDir)) {
    const dir = path.join(tracksDir, id)
    const used = new Set()
    let kind = 'live'
    const trackFile = fs.readdirSync(dir).find(f => f.endsWith('.track'))
    if (trackFile) {
      kind = 'stem'
      let track = {}
      try { track = readJson(path.join(dir, trackFile)) } catch { continue }
      for (const ref of Object.values(track.slots ?? {})) for (const k of stems.get(ref)?.used ?? []) used.add(k)
      if (track.frame) for (const k of foldersIn(read(path.join(dir, track.frame)), inventory)) used.add(k)
      if (inventory.folders.has('sc/samples/ir')) used.add('sc/samples/ir')
    } else {
      for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.scd'))) for (const k of foldersIn(read(path.join(dir, f)), inventory)) used.add(k)
    }
    out.set(id, { kind, used, set: licenceSet(inventory, used) })
  }
  return out
}

export function formatReport(inventory, tracks) {
  const lines = []
  const unverified = [...inventory.folders.values()].filter(f => !f.verified)
  lines.push('Licence sets per track (exact licences, then obligation labels derived from them)')
  for (const [id, t] of tracks) {
    const ob = obligationsOf(t.set)
    lines.push(`  ${id.padEnd(26)} ${[...t.set].sort().join(', ')}  ->  ${ob.length ? ob.join(', ') : 'none'}`)
  }
  lines.push('', `Sample folders: ${inventory.folders.size}, unverified: ${unverified.length}`)
  for (const f of unverified) lines.push(`  unverified  ${f.key}  ${[...f.set].sort().join(', ')}`)
  if (inventory.warnings.length) {
    lines.push('', 'Warnings')
    for (const w of inventory.warnings) lines.push(`  warning: ${w}`)
  }
  if (inventory.errors.length) {
    lines.push('', 'Malformed files')
    for (const e of inventory.errors) lines.push(`  error: ${e}`)
  }
  return lines.join('\n')
}

// CREDITS.generated.md: written from the license.json files; the hand-written CREDITS.md stays as it is.
export function creditsText(inventory) {
  const out = ['<!-- Generated by `npm run check-licenses -- --credits` from the license.json files. Do not edit; the hand-written list is CREDITS.md. -->',
    '# Sample licences (generated)', '',
    'One row per sample folder, as recorded in its `license.json`. "verified" = the licence text was read at the source.', '',
    '| Folder | Licence | Author | Source | Attribution | Verified |', '|---|---|---|---|---|---|']
  const cell = s => String(s || '').replace(/\|/g, '\\|').replace(/\n/g, ' ')
  for (const f of inventory.folders.values()) {
    const e = f.entry
    const lic = f.set.size > 1 ? [...f.set].sort().join(', ') : e.license
    out.push(`| \`${f.key}\` | ${cell(lic)} | ${cell(e.author)} | ${cell(e.source)} | ${cell(e.attribution)} | ${f.verified ? 'yes' : 'no'} |`)
  }
  return out.join('\n') + '\n'
}

export function run(argv = process.argv.slice(2), root = repoRoot) {
  const inventory = loadInventory(root)
  const stems = stemSets(inventory, root)
  const tracks = trackSets(inventory, root, stems)
  if (argv.includes('--credits')) {
    const file = path.join(root, 'sc', 'samples', 'CREDITS.generated.md')
    fs.writeFileSync(file, creditsText(inventory))
    console.log(`wrote ${path.relative(root, file)}`)
  }
  if (argv.includes('--json')) {
    console.log(JSON.stringify({
      folders: [...inventory.folders.values()].map(f => ({ folder: f.key, licenses: [...f.set].sort(), verified: f.verified })),
      stems: [...stems].map(([k, v]) => ({ stem: k, licenses: [...v.set].sort(), obligations: obligationsOf(v.set) })),
      tracks: [...tracks].map(([k, v]) => ({ track: k, licenses: [...v.set].sort(), obligations: obligationsOf(v.set) })),
      warnings: inventory.warnings, errors: inventory.errors }, null, 2))
  } else {
    console.log(formatReport(inventory, tracks))
  }
  return inventory.errors.length ? 1 : 0
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) process.exitCode = run()
