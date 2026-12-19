// One-off move (task B1b, 2026-12-19): every stem on a generic voice (sdSynthMod, sdSampleMod, sdNoise, sdSample,
// sdSynthFx, sdSampleFx) moves to a folder named for the instrument it plays, sc/stems/<name>/, with a named wrapper
// sound sc/sounds/<name>.scd (the voice + a name: same SynthDef and parameters, so the same sound; docs/features/
// stems.md, "Wrapper sounds"). Stems on a voice that already has a named wrapper of the same instrument (909 hats,
// 909 clap, 727 congas on sdSample) join that wrapper's folder. A family (a stem and its parents) stays in one folder.
// The file name follows the naming rule (sample + control labels); plain version numbers are counted again per folder
// (the first version has none, then -2, -3 …), named suffixes stay. Code files move with their stems.
// Every move goes into sc/stems/renamed.json (old ref → new ref; the loaders resolve old refs through it), and every
// old ref in the files listed by --refs (or the repo's tracks, stem-frames-known.json and tests) is rewritten.
//
// usage (in tools/): node stems/rename-stems.mjs            dry run: the table old → new
//                    node stems/rename-stems.mjs --write    move the files (git mv), write wrappers, renamed.json, refs
//                    node stems/rename-stems.mjs --refs <file …>   only rewrite old refs (renamed.json) in these files
//                                                           (for a branch that still names old paths)
import fs from 'fs'
import path from 'path'
import { execFileSync } from 'child_process'
import { fileURLToPath } from 'url'
import { kebab, stemBaseName } from './check-stems.mjs'
import { renamedFile, renamedStems } from './renamed.mjs'

const repoRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..')
const stemsOf = root => path.join(root, 'sc', 'stems')
export const VOICES = ['sdSynthMod', 'sdSampleMod', 'sdNoise', 'sdSample', 'sdSynthFx', 'sdSampleFx']

// voice → displayName → the sound (and folder) the stem moves to. Names that only differ in a family share its sound.
export const SOUNDS = {
  sdSynthMod: {
    'Drone': 'drone', 'Wood blocks': 'woodBlocks', 'Drops': 'waterDrops',
    'Blips': 'leadSynth', 'FM mallets': 'leadSynth', 'FM loop': 'leadSynth',
    'Marimba': 'sineMarimba', 'Vowel lead': 'vowelLead', 'Sine bongos': 'sineBongos', 'Wood clicks': 'woodClicks',
    'Birds': 'birds', 'Sparse bass': 'synthBass', 'Funk bass': 'synthBass', 'Groove bass': 'synthBass',
    'Rolling bass': 'rollingBass', 'Pluck arp': 'pluckArp', 'Rim click': 'rimClick', 'Dark perc': 'fmClaves',
    'Organ stab': 'organStab', 'Rave stab': 'raveStab', 'Groove kick': 'grooveKick', 'Bass swells': 'bassSwells',
    'Juno chords': 'junoChords', 'Synth keys': 'synthKeys', 'Italo arp': 'italoArp', 'Disco bass': 'discoBass',
    'Pump sub': 'pumpSub', 'Deep chords': 'deepChords', 'Rumble': 'rumble', 'Pump pad': 'pumpPad',
    'Techno kick': 'technoKick', 'Heartbeat': 'heartbeat', 'Accents': 'accents', 'Laser zaps': 'laserZaps',
    'Ambient kick': 'ambientKick', 'Acid 303': 'acid303', 'Radio': 'radio', 'Saw chords': 'sawChords',
    'Warm pad': 'warmPad', 'Fifth stab': 'stabSynth', 'Acid stab': 'stabSynth', 'Top line': 'topLine'
  },
  sdSampleMod: {
    'Marimba': 'marimba', 'Low toms': 'lowToms', 'Shakers': 'shaker', 'Shaker': 'shaker',
    '727 congas': 'congas727Mod', '909 hats': 'hats909Mod', '909 clap': 'clap909Mod', 'Glockenspiel': 'glockenspiel',
    'Metal hits': 'metalHits'
  },
  sdNoise: {
    'Noise breath': 'noiseBreath', 'Risers': 'risers', 'Whoosh': 'whoosh', 'Noise pump': 'noisePump',
    'Sea + wind': 'seaWind'
  },
  sdSample: {
    'Breakbeat': 'breakbeat', '727 congas': 'congas727', '808 cowbell': 'cowbell808', '909 hats': 'hats909',
    '909 clap': 'clap909', 'Gated snare': 'gatedSnare'
  },
  sdSynthFx: { 'Choir': 'choir' },
  sdSampleFx: { 'Shimmer vibe': 'shimmerVibe', 'Radio voice': 'radioVoice' }
}

// displayNames the audit changed (voice → old displayName → new one)
export const DISPLAY_NAMES = { sdSynthMod: { 'Dark perc': 'FM claves' } }

const readJson = file => JSON.parse(fs.readFileSync(file, 'utf8'))
const stemFiles = dir => fs.existsSync(dir) ? fs.readdirSync(dir).filter(f => f.endsWith('.stem')).sort() : []
const codeFilesOf = stem => {
  const out = new Set()
  const walk = node => {
    if (node && typeof node === 'object') {
      for (const [key, value] of Object.entries(node)) key === 'code' && typeof value === 'string' ? out.add(value) : walk(value)
    }
  }
  walk(stem)
  return [...out]
}
const NUMBERED = /^(?:-([2-9]|[1-9]\d+))?$/

// The voice a wrapper sound wraps (sc/sounds/<sound>.scd), or null when there is no such file
const wrappedVoice = (root, sound) => {
  const file = path.join(root, 'sc', 'sounds', `${sound}.scd`)
  return fs.existsSync(file) ? fs.readFileSync(file, 'utf8').match(/~ce\.loadSound\(\\(\w+)\)/)?.[1] ?? sound : null
}

// The plan: one entry per moved stem (old ref, new ref, sound, displayName before / after, code files). A stem whose
// parent moved already (renamed.json, e.g. a stem added on a branch before the move) follows its parent's folder.
export function plan(root = repoRoot) {
  const stemsDir = stemsOf(root), renamed = renamedStems(root)
  const moves = []
  for (const voice of VOICES) {
    for (const file of stemFiles(path.join(stemsDir, voice))) {
      const ref = `${voice}/${file}`
      const stem = readJson(path.join(stemsDir, ref))
      const movedParent = stem.parent && renamed[stem.parent]
      const sound = SOUNDS[voice]?.[stem.meta.displayName] ?? (movedParent && path.dirname(movedParent))
      if (!sound) throw new Error(`${ref}: no sound for "${stem.meta.displayName}" (add it to SOUNDS)`)
      const wraps = wrappedVoice(root, sound)
      if (wraps && wraps !== voice) throw new Error(`${ref}: ${sound} wraps ${wraps}, the stem plays on ${voice}`)
      moves.push({ ref, voice, sound, stem, oldBase: stemBaseName(stem), codes: codeFilesOf(stem),
        parent: movedParent || stem.parent,
        displayName: DISPLAY_NAMES[voice]?.[stem.meta.displayName] ?? stem.meta.displayName })
    }
  }
  const byRef = new Map(moves.map(m => [m.ref, m]))
  // a family stays together: a parent on a generic voice moves to the same sound, a parent that moved already sits in it
  for (const m of moves) {
    if (!m.stem.parent) continue
    const target = byRef.get(m.stem.parent)?.sound
      ?? (renamed[m.stem.parent] ? path.dirname(renamed[m.stem.parent]) : null)
    if ((VOICES.includes(path.dirname(m.stem.parent)) || renamed[m.stem.parent]) && target !== m.sound) {
      throw new Error(`${m.ref}: parent ${m.stem.parent} goes to ${target}, the stem to ${m.sound}`)
    }
  }
  // new names per folder: stems already there keep theirs; plain numbers are counted again in the old order
  const bySound = Map.groupBy(moves, m => m.sound)
  for (const [sound, list] of bySound) {
    const voices = new Set(list.map(m => m.voice))
    if (voices.size > 1) throw new Error(`${sound}: stems of ${[...voices].join(', ')}; one voice per sound`)
    const taken = new Set(stemFiles(path.join(stemsDir, sound)).map(f => f.replace(/\.stem$/, '')))
    const base = m => stemBaseName({ ...m.stem, sample: { name: sound } })
    const suffix = m => m.stem.name.slice(m.oldBase.length)
    const numbered = list.filter(m => NUMBERED.test(suffix(m)))
      .sort((a, b) => Number(suffix(a).slice(1) || 1) - Number(suffix(b).slice(1) || 1) || a.ref.localeCompare(b.ref))
    for (const m of numbered) {
      let n = 1
      while (taken.has(base(m) + (n === 1 ? '' : `-${n}`))) n++
      m.name = base(m) + (n === 1 ? '' : `-${n}`)
      taken.add(m.name)
    }
    for (const m of list.filter(m => !NUMBERED.test(suffix(m)))) {
      m.name = base(m) + suffix(m)
      if (taken.has(m.name)) throw new Error(`${m.ref}: ${sound}/${m.name}.stem exists`)
      taken.add(m.name)
    }
    for (const m of list) m.newRef = `${sound}/${m.name}.stem`
  }
  return moves
}

const gitIn = root => (...args) => execFileSync('git', args, { cwd: root, encoding: 'utf8' })

// A wrapper: the voice with a name; the SynthDef, parameters and high-pass stay the voice's
function wrapperText(sound, voice, list) {
  const names = [...new Set(list.map(m => m.displayName))]
  const roles = Map.groupBy(list, m => m.stem.meta.role)
  const role = [...roles.entries()].sort((a, b) => b[1].length - a[1].length)[0][0]
  const about = `${names.join(', ').toLowerCase()} (stem column code) on the ${voice} voice`
  return `// ${names.join(', ')}: a named wrapper of the voice ${voice} for the stems in sc/stems/${sound}/ (their column\n`
    + `// code plays the notes). Same SynthDef, parameters and high-pass as ${voice}, so a note is the same note\n`
    + '// (docs/features/stems.md, "Wrapper sounds"). The voice is loaded once per session, not once per wrapper.\n'
    + `(~ce.sounds[\\${voice}] ?? { ~ce.loadSound(\\${voice}) }).copy.putAll((name: \\${sound}, role: \\${role},\n`
    + `\tabout: ${JSON.stringify(about)}))\n`
}

// The stem file with its new name, sample, parent and displayName; only those lines change
function movedStemText(root, m, newRefOf) {
  let text = fs.readFileSync(path.join(stemsOf(root), m.ref), 'utf8')
  const swap = (pattern, value) => {
    if (!pattern.test(text)) throw new Error(`${m.ref}: ${pattern} not found`)
    text = text.replace(pattern, value)
  }
  const parent = m.stem.parent && (newRefOf[m.stem.parent] ?? (m.parent !== m.stem.parent ? m.parent : null))
  swap(/^(\s*"name": )"[^"]*"/m, `$1${JSON.stringify(m.name)}`)
  swap(/("sample": \{\s*"name": )"[^"]*"/, `$1${JSON.stringify(m.sound)}`)
  if (parent) swap(/("parent": )"[^"]*"/, `$1${JSON.stringify(parent)}`)
  if (m.displayName !== m.stem.meta.displayName) swap(/("displayName": )"[^"]*"/, `$1${JSON.stringify(m.displayName)}`)
  const out = JSON.parse(text)
  if (out.name !== m.name || out.sample.name !== m.sound || out.meta.displayName !== m.displayName) {
    throw new Error(`${m.ref}: rewrite went wrong`)
  }
  return text
}

// Old refs → new refs in text files (exact strings, longest first so "x-2.stem" is never half of "x.stem")
export function rewriteRefs(files, renamed) {
  const olds = Object.keys(renamed).sort((a, b) => b.length - a.length)
  const changed = []
  for (const file of files) {
    const text = fs.readFileSync(file, 'utf8')
    let out = text
    for (const old of olds) out = out.split(old).join(renamed[old])
    if (out !== text) { fs.writeFileSync(file, out); changed.push(file) }
  }
  return changed
}

// The repo's files that name stems by ref: tracks, the known-failures list, Stem Designer projects, perform scripts,
// tests and docs (renamed.json itself never)
const refFiles = root => gitIn(root)('ls-files', 'sc/tracks', 'sc/lab/stems', 'tools', 'docs', 'sc/stems/*.json')
  .split('\n').filter(f => /\.(track|instrument|json|mjs|md)$/.test(f) && !f.endsWith('renamed.json') && !f.endsWith('rename-stems.mjs'))
  .map(f => path.join(root, f))

// The move (git mv, wrappers, renamed.json, refs). A code file that moved already (a re-run on a branch) stays; one
// left behind identical to the moved one is removed; two that differ stop the move.
export function move(root = repoRoot, moves = plan(root)) {
  const stemsDir = stemsOf(root), git = gitIn(root)
  const newRefOf = Object.fromEntries(moves.map(m => [m.ref, m.newRef]))
  for (const [sound, list] of Map.groupBy(moves, m => m.sound)) {
    fs.mkdirSync(path.join(stemsDir, sound), { recursive: true })
    if (!wrappedVoice(root, sound)) fs.writeFileSync(path.join(root, 'sc', 'sounds', `${sound}.scd`), wrapperText(sound, list[0].voice, list))
    for (const code of new Set(list.flatMap(m => m.codes))) {
      const from = path.join(stemsDir, list[0].voice, code), to = path.join(stemsDir, sound, code)
      const rel = file => path.relative(root, file)
      if (!fs.existsSync(to)) git('mv', rel(from), rel(to))
      else if (!fs.existsSync(from)) continue
      else if (fs.readFileSync(from).equals(fs.readFileSync(to))) git('rm', '-q', '-f', rel(from))
      else throw new Error(`${rel(from)} and ${rel(to)} differ: merge them by hand first`)
    }
  }
  for (const m of moves) {
    const text = movedStemText(root, m, newRefOf)
    git('mv', path.join('sc', 'stems', m.ref), path.join('sc', 'stems', m.newRef))
    fs.writeFileSync(path.join(stemsDir, m.newRef), text)
  }
  for (const voice of VOICES) {
    const dir = path.join(stemsDir, voice)
    if (fs.existsSync(dir) && !fs.readdirSync(dir).length) fs.rmdirSync(dir)
  }
  const renamed = { ...renamedStems(root), ...newRefOf }
  fs.writeFileSync(renamedFile(root), JSON.stringify({
    about: 'Stems that moved: old ref → new ref (sc/stems/<sample>/<name>.stem). The loaders (~ce.stemRef, '
      + 'tools/stems/renamed.mjs) resolve an old ref through this list, so old takes and projects still load.',
    renamed: Object.fromEntries(Object.entries(renamed).sort(([a], [b]) => a.localeCompare(b)))
  }, null, 2) + '\n')
  return rewriteRefs(refFiles(root), newRefOf).map(file => path.relative(root, file))
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2)
  if (args[0] === '--refs') {
    const changed = rewriteRefs(args.slice(1).map(f => path.resolve(process.env.INIT_CWD ?? process.cwd(), f)), renamedStems(repoRoot))
    console.log(changed.length ? `rewrote ${changed.map(f => path.relative(repoRoot, f)).join(', ')}` : 'no old refs')
    process.exit(0)
  }
  const moves = plan()
  for (const m of moves) {
    const shown = m.displayName === m.stem.meta.displayName ? m.displayName : `${m.stem.meta.displayName} → ${m.displayName}`
    console.log(`${m.ref}  →  ${m.newRef}  (${shown})`)
  }
  const sounds = new Set(moves.map(m => m.sound))
  const fresh = [...sounds].filter(s => !wrappedVoice(repoRoot, s))
  console.log(`${moves.length} stems, ${sounds.size} sounds (${fresh.length} new wrappers)`)
  if (!args.includes('--write')) process.exit(0)
  const changed = move(repoRoot, moves)
  console.log(`rewrote refs in ${changed.length} files: ${changed.join(', ')}`)
  console.log(`kebab check: ${[...sounds].map(kebab).join(' ')}`)
}
