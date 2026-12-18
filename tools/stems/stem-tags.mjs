// The @ tags of a stem track (sc/tracks/<id>/<id>.track): modes, a heading and six @ctl lines per slot from its stems,
// a heading and a line per knob of pages 2-3 (`// @page`), then the frame file's own `// @` lines. sc/lib/stemtrack.scd (~ce.stemTrackTags) makes the same lines for the web
// UI; check-perform reads these. An instrument (.instrument): its frame's lines only (instrumentTags).
// usage (in tools/): node stems/stem-tags.mjs <file.track | file.instrument>
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'
import { readGroups, repoRoot, stemPages } from './check-stems.mjs'

export const SLOTS = ['1:1', '1:2', '1:3', '1:4', '1:5', '1:6', '1:7', '2:1', '2:2', '2:3', '2:4', '2:5', '2:6', '2:7']
const ROWS = ['k1', 'k2', 'k3', 'fader', 'b1', 'b2']

// The @page lines of a stem on slot mode:n: a heading per page, one line per knob of its group
export function pageTags(stem, mode, n, groups = readGroups().groups) {
  return stemPages(stem).flatMap(({ group }, i) => {
    const g = groups[group]
    if (!g) return []
    const at = `${mode}:${n}.p${i + 2}`
    return [`// @page ${at} ${g.label} | ${g.about}`, ...g.knobs.map((knob, k) => `// @page ${at}k${k + 1} ${knob.label} | ${knob.about}`)]
  })
}

export function trackTags(file, root = repoRoot) {
  const track = JSON.parse(fs.readFileSync(file, 'utf8'))
  if (file.endsWith('.instrument')) return instrumentTags(file, track)
  const groups = readGroups(root).groups
  const lines = [`// @layout ${track.name} (stem track)`, '// @mode 16 Mode 1 — Foundation',
    '// @mode 2 Mode 2 — Colour']
  for (const slot of SLOTS.filter(s => track.slots[s])) {
    const stem = JSON.parse(fs.readFileSync(path.join(root, 'sc', 'stems', track.slots[slot]), 'utf8'))
    const [mode, n] = [slot[0] === '1' ? '16' : '2', slot[2]]
    // the column's name: the stem's role (Fx), short for the column head; the swap menu shows its displayName
    const name = stem.meta.role
    lines.push(`// @col ${mode}:${n} ${n} ${name[0].toUpperCase()}${name.slice(1)}`)
    for (const row of ROWS) {
      lines.push(`// @ctl ${mode}:${n}.${row} ${stem.controls[row].label} | ${stem.controls[row].about}`)
    }
    lines.push(...pageTags(stem, mode, n, groups))
  }
  const frame = fs.readFileSync(path.join(path.dirname(file), track.frame), 'utf8')
  return [...lines, ...frame.split('\n').filter(line => line.startsWith('// @'))].join('\n')
}

// An instrument (sc/lib/instrument.scd, ~ce.instTags): the LC plays the instrument, not its stems, so only the frame's
// own lines, its Mode 1 controls repeated for Mode 2 (whose CCs are aliases of Mode 1's)
function instrumentTags(file, track) {
  const own = fs.readFileSync(path.join(path.dirname(file), track.frame), 'utf8').split('\n').filter(line => line.startsWith('// @'))
  return [`// @layout ${track.name} (instrument)`, ...own,
    ...own.filter(l => /^\/\/ @(ctl|col) 16:/.test(l)).map(l => l.replace('@ctl 16:', '@ctl 2:').replace('@col 16:', '@col 2:')),
    ...own.filter(l => l.startsWith('// @mode 16 ')).map(l => l.replace('@mode 16 Mode 1', '@mode 2 Mode 2'))].join('\n')
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  console.log(trackTags(path.resolve(process.env.INIT_CWD ?? process.cwd(), process.argv[2])))
}
