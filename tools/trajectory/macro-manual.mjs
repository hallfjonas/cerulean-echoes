// The macro manual, made from the macro files (sc/macros/*.macro, banks.json) so it never drifts from them: a short
// summary per macro for the player's sidebar (GET /macros/manual) and the browsable docs/features/macro-manual.md.
// CLI: npm run macro-manual (writes the file), npm run macro-manual -- --check (fails if the file is out of date)
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { barsOf } from './bindings.mjs'
import { HOLD_BUTTONS, LFO_BUTTON, loadLibrary, pagesOf, SWAP_BUTTON } from './macros.mjs'

export const MANUAL_FILE = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '..', 'docs', 'features',
  'macro-manual.md')

export const INTENT_TEXT = {
  rise: ['orange → red', 'tension builds toward a moment'], hit: ['red → white', 'the impact on the one'],
  peak: ['pink → pale pink', 'the top, held'], pattern: ['yellow → lime', 'the rhythm changes, the energy stays'],
  in: ['green → mint', 'stems come in'], set: ['mint → blue', "a group's levels go where you set them"],
  out: ['blue → dark', 'stems leave'], calm: ['cyan → teal', 'the energy settles, space opens'],
  colour: ['purple', 'the sound moves, the energy stays'], reset: ['white', 'everything back to its defaults']
}
const FUNCTION_TEXT = { up: 'energy up', down: 'energy down', level: 'group levels', tension: 'tension',
  break: 'break-down', peak: 'peak', groove: 'groove and variation', reset: 'reset' }
const GROUPS = { low: 'kick, sub and bass', drums: 'the drums (perc, hats, clap)', harmony: 'keys, chords and pads',
  lead: 'the leads', texture: 'texture and fx', all: 'every stem' }
const ROWS = { k1: 'Brightness', k2: 'Space', k3: 'row 3', level: 'Level' }
const GLOBALS = { fog: 'Fog', thin: 'Thin', tension: 'Tension', master: 'the master' }

const num = x => Math.round(Number(x) * 100) / 100
// "2", "1b", 0.25 → "2 bars", "1 beat", "1 beat"
export const timeText = x => {
  const bars = barsOf(x)
  if (!(bars > 0)) return '0 bars'
  const beats = bars * 4
  if (bars < 1 && Number.isInteger(Math.round(beats * 100) / 100)) return beats === 1 ? '1 beat' : `${num(beats)} beats`
  if (bars < 1) return beats * 4 === 1 ? '1 16th' : `${num(beats * 4)} 16ths`
  return bars === 1 ? '1 bar' : `${num(bars)} bars`
}
// a slot word as people say it: "drums" → "the drums (perc, hats, clap)", "!low" → "everything but kick, sub and bass"
export const whoText = word => {
  const w = String(word).toLowerCase()
  if (w.includes('|')) { const [first, ...rest] = w.split('|'); return `${whoText(first)} (else ${rest.map(whoText).join(', else ')})` }
  const union = w.split(/\+(?=[^+])/)
  if (union.length > 1) return union.map(whoText).join(' and ')
  if (w.startsWith('!')) return `everything but ${whoText(w.slice(1))}`
  if (w.startsWith('tag:')) return `the stems tagged ${w.slice(4).split(',').join(' / ')}`
  let m = /^energy:([1-5])([+-]?)$/.exec(w)
  if (m) return `the stems of energy ${m[1]}${m[2] === '+' ? ' or more' : m[2] === '-' ? ' or less' : ''}`
  m = /^mode:([12])$/.exec(w)
  if (m) return `the Mode ${m[1]} stems`
  if (/^[12]:[1-7]$/.test(w)) return `column ${w}`
  return GROUPS[w] ?? `the ${w}`
}
const targetText = target => {
  const t = String(target).trim().toLowerCase()
  if (GLOBALS[t]) return GLOBALS[t]
  const [who, row] = t.split(/\s+/)
  return `${ROWS[row] ?? row} of ${whoText(who)}`
}
const curveText = c => c && c !== 'lin' ? ` (${c})` : ''
const bindText = b => {
  const what = targetText(b.target), mode = b.mode ?? (b.source === 'ramp' ? 'write' : 'add')
  let text
  if (b.source === 'ramp' && mode === 'write') {
    const to = String(b.to)
    const how = to === 'default' ? 'to its default' : /^\+/.test(to) ? `up ${num(to.slice(1))}` : /^-/.test(to)
      ? `down ${num(to.slice(1))}` : `to ${num(to)}`
    text = `${what} ${how} over ${timeText(b.over)}${curveText(b.curve)}`
  } else if (b.source === 'ramp') text = `${what} swells by ${num(b.to)} over ${timeText(b.over)}${curveText(b.curve)}`
  else if (b.source === 'duck') text = `${what} ducks by ${num(Math.abs(b.depth))} every ${timeText(b.rate)}${b.depth < 0 ? ' (upward)' : ''}`
  else if (b.source === 'gate') text = `${what} chops by ${num(Math.abs(b.depth))} every ${timeText(b.rate)}${b.depth < 0 ? ' (upward)' : ''}`
  else text = `${what} swings ±${num(b.depth)} (${b.source}) every ${timeText(b.rate)}`
  if (b.spread) text += ', each stem its own way'
  if (b.stagger) text += `, one stem after the other (${timeText(b.stagger)} apart)`
  if (b.until !== undefined && !['release', 'never'].includes(b.until)) text += `, for ${timeText(b.until)}`
  return text
}
const stepText = (step, labels) => {
  const v = Object.entries(step).find(([k]) => !['at', 'every'].includes(k))
  const [kind, value] = v
  const body = {
    bind: () => bindText(value), mute: () => `${whoText(value)} out`, unmute: () => `${whoText(value)} in`,
    solo: () => `only ${whoText(value)}`, unsolo: () => `${whoText(value)} unsoloed`, break: () => `Break ${value}`,
    chapter: () => 'next Chapter', enter: () => 'the next muted stem in', leave: () => 'the next playing stem out',
    reset: () => 'every knob to its default, mutes, solos and Break off', release: () => `bindings on ${value} end`,
    macro: () => `starts ${labels[value] ?? value}`,
    hit: () => `plays ${value.sample} on the master, on the bar itself`,
    press: () => { const [who, b] = String(value).split(/\s+/); return `${b === 'b1' ? 'Pattern' : 'button 2'} of ${whoText(who)}` },
    hold: () => { const [who, b] = String(value).split(/\s+/); return `holds ${b === 'b1' ? 'Pattern' : 'button 2'} of ${whoText(who)} until the end` }
  }[kind]()
  const when = step.every ? `every ${timeText(step.every)}${step.at ? ` from ${timeText(step.at)}` : ''}` : step.at ? `at ${timeText(step.at)}` : ''
  return when ? `${when}: ${body}` : body
}
const startText = m => barsOf(m.quantize ?? 1) >= 4 ? 'on the next 4-bar phrase' : 'at the next bar'
const endText = (m, labels) => {
  if (m.set) return 'the levels stay where you set them'
  if (m.call) return 'every stem it muted comes back'
  if (m.open && m.end === 'return' && m.steps.some(st => st.mute || st.unmute || st.solo || st.unsolo)) {
    return `press it again: what it muted or soloed comes back ${startText(m)}`
  }
  if (m.open) return 'press it again: its LFOs end'
  if (m.end === 'return') return barsOf(m.returnOver ?? 1) > 0
    ? `every control it moved goes back where it was, over ${timeText(m.returnOver ?? 1)}`
    : 'every control it moved snaps back where it was, on the one'
  if (m.end === 'chain') return `then ${labels[m.chain] ?? m.chain} starts`
  return 'what it changed stays'
}

// where each macro sits: name → { page, pageName, mode, row, column, everywhere }; a macro on several banks (Reset)
// keeps its first place and everywhere: true
export const placesOf = banks => {
  const where = {}
  pagesOf(banks, 'default').forEach((p, i) => (p.banks ?? [p]).forEach((bank, mode) => bank.forEach((name, b) => {
    if (!name || HOLD_BUTTONS.includes(name)) return
    if (where[name]) where[name].everywhere = true
    else where[name] = { page: i + 1, pageName: p.name ?? `page ${i + 1}`, mode: mode + 1, row: b < 8 ? 'top' : 'bottom', column: (b % 8) + 1 }
  })))
  return where
}
// knob 2's job while the button is held (sc/lib/macros.scd macroKnob2Name): a solo-only macro's cue, Peel's drop or fade
const soloOnly = m => m.steps.length > 0 && m.steps.every(st => (st.solo ?? st.unsolo) !== undefined && st.every === undefined)
const pickText = m => m.pick === 'order'
  ? "hold it and touch stems' knobs: those stems leave in the order touched (the first touch starts a new pick); " +
    'knob 2 picks drop (each cut in turn) or fade (each fades out once the one before has gone); no stem picked: ' +
    m.steps.map(step => stepText(step, {})).join('; ')
  : "hold it and touch stems' knobs: it acts on those stems together instead (the first touch starts a new pick)" +
    (m.steps.some(st => String(st.bind?.target).toLowerCase() === 'master')
      ? '; a fade on the master fades their Levels instead (out: then muted, the Level back; in: muted ones come in from 0)' : '')

// the sidebar's summary of one macro: { label, about, where, does: [lines], timing, shape, colour }
export const summaryOf = (name, m, place, labels = {}) => {
  const [colour, meaning] = INTENT_TEXT[m.intent] ?? ['', '']
  const does = m.set
    ? [`press: armed (it flashes)`, `move the faders of ${whoText(m.set)}: the sound waits`,
        'press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in']
    : m.call
      ? [`groups take turns, ${timeText(m.call.turn)} each: ${m.call.groups.map((g, i) => `${i + 1} ${whoText(g)}`).join(', ')}`,
          'the group whose turn it is plays, the other groups are out; stems in no group play on',
          "hold it and touch a stem's knob 1, 2 or 3: that stem joins group 1, 2 or 3 (the first touch starts new groups)",
          ...m.steps.map(step => stepText(step, labels))]
      : m.phases
        ? ["hold it and touch a stem's knob 1, 2 or 3: that stem rises in phase 1 (long: the whole length), 2 (half) or " +
            '3 (a quarter); every phase ends on the last bar (the first touch starts new picks)',
          'no stem picked: ' + m.steps.map(step => stepText(step, labels)).join('; ')]
        : m.pick
          ? [pickText(m), ...m.pick === 'together' ? m.steps.map(step => stepText(step, labels)) : []]
          : m.steps.map(step => stepText(step, labels))
  const intensity = m.intensity !== undefined && m.intensity !== 1 ? `, by default ${Math.round(m.intensity * 100)}%` : ''
  return {
    name, label: m.name, intent: m.intent, about: m.about ?? '',
    where: !place ? 'in no bank' : place.everywhere ? `every page · Mode 1 and 2 · ${place.row} ${place.column}`
      : `${place.pageName} · Mode ${place.mode} · ${place.row} ${place.column}`,
    function: FUNCTION_TEXT[m.function] ?? m.function, colour: `${colour}: ${meaning}`, does,
    timing: m.set ? 'a click or a press on a macro page glides from the next bar; elsewhere it arms first' : `starts ${startText(m)}; ${m.open ? 'open' : timeText(m.length)}; ${endText(m, labels)}`,
    starts: m.set ? 'arms at once; the glide begins at the next bar' : startText(m),
    lasts: m.set ? 'the glide: 0–16 bars (column 8 knob 3 while armed)' : m.open ? 'until pressed again' : timeText(m.length),
    ends: endText(m, labels),
    shape: m.set ? 'glide: knob 3 while armed' : m.call
      ? 'hold its button: column 8 knob 1 (Fog) sets how long it runs (open: until pressed again), knob 2 (Thin) how long a turn is'
      : soloOnly(m)
      ? `hold its button: column 8 knob 1 sets ${m.open ? 'a length (own: until pressed again)' : 'the length'}, knob 2 the cue (when it starts: own, 1, 2, 4 or 8 bars)`
      : m.pick === 'order'
      ? 'hold its button: column 8 knob 1 sets the length, knob 2 drop or fade'
      : m.open
      ? 'intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)'
      : `length scales every time in it; intensity scales how far it moves${intensity} (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)`
  }
}

// every macro's summary, in bank order: { name → summary }
export const manualOf = (lib = loadLibrary()) => {
  const places = placesOf(lib.banks), labels = Object.fromEntries([...lib.macros].map(([n, m]) => [n, m.name]))
  const order = [...Object.keys(places), ...[...lib.macros.keys()].filter(n => !places[n]).sort()]
  return Object.fromEntries(order.map(n => [n, summaryOf(n, lib.macros.get(n), places[n], labels)]))
}

const cell = s => String(s).replace(/\|/g, '\\|')
const heldLabel = name => name === SWAP_BUTTON ? 'Swap' : name === LFO_BUTTON ? 'LFO' : null
// a page's guide: what it is for, what each colour on it stands for, and what to try when (banks.json: about, try)
const pageGuide = (page, manual) => {
  const out = [], link = n => `[${manual[n].label}](#${n})`
  const onPage = [...new Set(page.banks.flat().filter(n => n && manual[n]))]
  out.push(`## ${page.name}\n`)
  if (page.about) out.push(page.about, '')
  out.push('### Colours on this page\n', '| Colour | Means | Macros |', '|---|---|---|')
  for (const [intent, [colour, meaning]] of Object.entries(INTENT_TEXT)) {
    const names = onPage.filter(n => manual[n].intent === intent)
    if (names.length) out.push(`| ${colour} | ${meaning} | ${names.map(link).join(', ')} |`)
  }
  if (page.try?.length) {
    out.push('', '### What to try when\n', '| When | Try |', '|---|---|')
    for (const { when, macros } of page.try) out.push(`| ${cell(when)} | ${macros.map(link).join(', ')} |`)
  }
  out.push('')
  return out
}
export const manualMarkdown = (lib = loadLibrary()) => {
  const manual = manualOf(lib), pages = pagesOf(lib.banks, 'default'), out = []
  out.push(`# Macro manual

Every macro, what it does and how to shape it. Made from the macro files (\`sc/macros/\`) by \`npm run macro-manual\`
(in \`tools/\`): do not edit by hand. How macros work, the pages and the colours: [macros](macros.md). In the player,
hovering a macro button in the Live view (or using one) shows the same summary in the sidebar.

## Degrees of freedom

| What | How | Applies to |
|---|---|---|
| Start | at the next bar, or on the next 4-bar phrase (\`quantize: 4\`) | every macro |
| Length | scales every time in the macro (a ramp's bars, an LFO's run, when steps happen); an LFO's speed stays | hold its button and turn column 8's knob 1 on the LC; a script, a take or the Tracks lab |
| Intensity | 0..1: how far a ramp goes from where the control is, how deep an LFO swings | the same, with knob 2 |
| End | stays, returns (back over N bars, or a snap on the one), chains into another macro, or runs until pressed again (open) | the file's \`end\`, \`open\` |
| Targets | by role, group, tag, energy or mode, across both modes; a target the track lacks is skipped | every step |
| Glide | 0 (next bar) to 16 bars, column 8's knob 3 while a Set is armed | the Sets |
| Stop | press it again: its LFOs end; a returning macro returns | every macro |

Two buttons are held, not pressed, and are no macros. The bottom-right button of every page is **Swap**: hold it and
turn a column's knobs 1-3 to pick a stem, let go to swap it in at the next bar. **LFO** (top left of the FX & LFO page, the
page after Break & return, both modes): hold it, set the LFO with column 8's knobs (1 Rate, 2 Depth, 3 Shape), then move a stem's
knob 1-3 or Level fader: that control gets an LFO of the setting at that moment, which later settings do not change.
The LFO starts at the next bar and runs until released on the binding page (the small button opens it; Page ▲ / ▼ pick a
running binding, Mute/Select releases it).

How to read a label: \`+\` / \`-\` more or less of it, \`No…\` a part leaves for a while, \`…Pat\` a pattern change, a
group first (Kck, Bas, Drm, Pad, Mel, Fx) that group only.
`)
  pages.forEach((p, i) => (p.banks ?? [p]).forEach((bank, mode) => {
    if (mode === 0 && p.banks) out.push(...pageGuide(p, manual))
    out.push(`## ${p.name ?? `Page ${i + 1}`}, Mode ${mode + 1}\n`)
    out.push('| | ' + [1, 2, 3, 4, 5, 6, 7, 8].join(' | ') + ' |\n|' + '---|'.repeat(9))
    for (const [r, from] of [['top', 0], ['bottom', 8]])
      out.push(`| ${r} | ` + bank.slice(from, from + 8).map(n => heldLabel(n) ?? (n ? `[${manual[n].label}](#${n})` : '–')).join(' | ') + ' |')
    out.push('')
    for (const n of bank.filter(x => x && !HOLD_BUTTONS.includes(x))) {
      const s = manual[n]
      out.push(`### ${s.label}`, `<a id="${n}"></a>`, '', `${s.about}`, '',
        `- **Where**: ${s.where} (file \`sc/macros/${n}.macro\`)`, `- **Function**: ${s.function}; **colour**: ${s.colour}`,
        `- **Timing**: ${s.timing}`, `- **Shape it**: ${s.shape}`, `- **What moves**:`, ...s.does.map(d => `  - ${cell(d)}`), '')
    }
  }))
  const loose = Object.keys(manual).filter(n => manual[n].where === 'in no bank')
  if (loose.length) {
    out.push('## Not in a bank\n')
    for (const n of loose) { const s = manual[n]; out.push(`### ${s.label}`, `<a id="${n}"></a>`, '', s.about, '', ...s.does.map(d => `- ${d}`), '') }
  }
  return out.join('\n').replace(/\n+$/, '\n')
}

if (process.argv[1] && fileURLToPath(import.meta.url) === path.resolve(process.argv[1])) {
  const text = manualMarkdown()
  if (process.argv.includes('--check')) {
    const same = fs.existsSync(MANUAL_FILE) && fs.readFileSync(MANUAL_FILE, 'utf8') === text
    console.log(same ? 'macro manual: up to date' : 'macro manual: out of date (npm run macro-manual)')
    process.exit(same ? 0 : 1)
  }
  fs.writeFileSync(MANUAL_FILE, text)
  console.log(`wrote ${path.relative(process.cwd(), MANUAL_FILE)} (${Object.keys(manualOf()).length} macros)`)
}
