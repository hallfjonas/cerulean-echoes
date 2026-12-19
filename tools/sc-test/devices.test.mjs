// The device definitions (sc/devices/*.json, docs/reference/devices.md) against the SuperCollider drivers that talk to
// the devices: every number the drivers use is read out of their source here and compared with the JSON, so a driver
// change that the JSON does not follow fails this test. Facts that only the docs hold are checked against the doc text.
// No sclang needed: the drivers are read as text.
import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '..')
const file = rel => path.join(root, rel)
const read = rel => fs.readFileSync(file(rel), 'utf8')
const device = id => JSON.parse(read(`sc/devices/${id}.json`))
const range = (a, b) => Array.from({ length: b - a + 1 }, (_, i) => a + i)
const byId = d => Object.fromEntries(d.controls.map(c => [c.id, c]))
const daw = c => c.midi.find(m => m.port === 'daw')

// a regex that must match the source; returns the groups as numbers (hex too) where they look like numbers
const grab = (src, re, what) => {
  const m = src.match(re)
  assert.ok(m, `driver source changed, not found: ${what ?? re}`)
  return m.slice(1).map(g => /^(0x[0-9a-f]+|-?\d+(\.\d+)?)$/i.test(g ?? '') ? Number(g) : g)
}

// the literal assigned to ~ce.<name> (numbers, 'symbols', \symbols, [arrays], (events)) as JS
const scLiteral = (src, name) => {
  const at = src.indexOf(`~ce.${name} = `)
  assert.ok(at >= 0, `driver source changed: ~ce.${name} not found`)
  const s = src.slice(at + name.length + 7)
  let i = 0
  const ws = () => { while (/\s/.test(s[i])) i++ }
  const value = () => {
    ws()
    if (s[i] === '[') { i++; const a = []; ws(); while (s[i] !== ']') { a.push(value()); ws(); if (s[i] === ',') i++; ws() } i++; return a }
    if (s[i] === '(') {
      i++; const o = {}; ws()
      while (s[i] !== ')') { const k = s.slice(i).match(/^(\w+)\s*:/); assert.ok(k, `~ce.${name}: not an event`); i += k[0].length
        o[k[1]] = value(); ws(); if (s[i] === ',') i++; ws() }
      i++; return o
    }
    const m = s.slice(i).match(/^(0x[0-9a-f]+|-?\d+(?:\.\d+)?|'[^']*'|\\\w+)/i)
    assert.ok(m, `~ce.${name}: unknown literal at "${s.slice(i, i + 20)}"`)
    i += m[0].length
    return /^['\\]/.test(m[0]) ? m[0].replace(/^\\|'/g, '') : Number(m[0])
  }
  return value()
}

// MIDI calls with numbers in a piece of driver code (SC channels count from 0, the JSON from 1)
const calls = (code, vars = {}) => [...code.matchAll(/\.(noteOn|control)\((\d+), (\d+), ([\w.]+)\)/g)].map(m => ({
  type: m[1] === 'noteOn' ? 'note' : 'cc', channel: Number(m[2]) + 1, number: Number(m[3]),
  value: /^\d+$/.test(m[4]) ? Number(m[4]) : vars[m[4]] }))
const block = (src, name) => { const a = src.indexOf(`~ce.${name} = `); assert.ok(a >= 0, `~ce.${name} not found`)
  const b = src.indexOf('\n~ce.', a + 1); return src.slice(a, b < 0 ? undefined : b) }
// a fact the JSON takes from a doc: a loose pattern on the doc text, so a reworded sentence still passes
const docHas = (doc, re, key) => assert.match(doc, re, `the doc no longer says what \`${key}\` takes from it`)
const noPort = list => list.map(({ port, ...m }) => m)

// SC arithmetic: left to right, no precedence (as sclang does); numbers, variables, parentheses, + - * and div: / %
const scEval = (expr, vars) => {
  const toks = expr.match(/\d+|\w+:|\w+|[()+\-*%]/g); let i = 0
  const atom = () => { const t = toks[i++]; if (t === '(') { const v = binary(); i++; return v }
    return /^\d+$/.test(t) ? Number(t) : (assert.ok(t in vars, `unknown name ${t}`), vars[t]) }
  const binary = () => { let v = atom()
    while (i < toks.length && toks[i] !== ')') { const op = toks[i++], r = atom()
      v = op === '+' ? v + r : op === '-' ? v - r : op === '*' ? v * r : op === '%' ? v % r : Math.floor(v / r) }
    return v }
  return binary()
}

const SHAPES = new Set(['knob', 'fader', 'button', 'pad', 'square', 'round', 'logo', 'keys', 'wheel'])
const checkShape = d => {
  const ids = d.controls.map(c => c.id)
  assert.equal(new Set(ids).size, ids.length, `${d.id}: control ids are unique`)
  const cells = new Set()
  for (const c of d.controls) {
    assert.ok(SHAPES.has(c.shape), `${d.id} ${c.id}: shape ${c.shape}`)
    assert.ok(Array.isArray(c.midi), `${d.id} ${c.id}: midi is a list`)
    for (const m of c.midi) {
      assert.ok(['cc', 'note'].includes(m.type), `${d.id} ${c.id}: midi type`)
      assert.ok(d.ports.some(p => p.id === m.port), `${d.id} ${c.id}: port ${m.port}`)
      if (m.channel !== undefined) assert.ok(m.channel >= 1 && m.channel <= 16, `${d.id} ${c.id}: channel 1-16`)
      if (m.number !== undefined) assert.ok(m.number >= 0 && m.number <= 127, `${d.id} ${c.id}: number 0-127`)
    }
    if (c.at) {
      const [x, y] = c.at, [w, h] = c.span ?? [1, 1]
      assert.ok(x >= 1 && y >= 1 && x + w - 1 <= d.layout.cols && y + h - 1 <= d.layout.rows, `${d.id} ${c.id}: inside the grid`)
      for (let i = 0; i < w; i++) for (let j = 0; j < h; j++) {
        const k = `${x + i},${y + j}`; assert.ok(!cells.has(k), `${d.id} ${c.id}: cell ${k} taken twice`); cells.add(k) }
    } else assert.ok(d.layout.noPosition?.includes(c.id), `${d.id} ${c.id}: no position, so listed in layout.noPosition`)
  }
}

test('Launch Control XL 3 (sc/devices/lcxl3.json) against lcxl3-daw.scd and lcxl3-surface.scd', () => {
  const src = read('sc/lib/lcxl3-daw.scd'), surf = read('sc/lib/lcxl3-surface.scd'), doc = read('docs/reference/lcxl3-daw-mode.md')
  const d = device('lcxl3'), c = byId(d)
  checkShape(d)
  grab(src, /portMatch: \{ \|d, n\| n\.contains\("LCXL3"\) and: \{ n\.contains\("DAW"\) \} \}/, 'portMatch LCXL3 + DAW')
  assert.deepEqual(d.ports[0].match, ['LCXL3', 'DAW'])

  // knobs and faders: ch 16 (SC 15), the device numbers 5-36; column and row as dawCol / ctlName compute them
  const [kfCh, kfLo, kfHi] = grab(src, /\{ chan == (\d+) and: \{ num >= (\d+) \} and: \{ num <= (\d+) \} \} \{ ce\.lcControl/)
  const [knobLo, knobHi] = grab(src, /\((\d+)\.\.(\d+)\)\.do \{ \|k\| var num = k \+ \(48/)
  const [fadLo, fadHi] = grab(src, /\((\d+)\.\.(\d+)\)\.do \{ \|k\| self\.dawTopLed/)
  assert.deepEqual([fadLo, knobHi], [kfLo, kfHi])
  const knobs = d.controls.filter(x => x.kind === 'knob'), faders = d.controls.filter(x => x.kind === 'fader')
  assert.deepEqual(knobs.map(x => daw(x).number).sort((a, b) => a - b), range(knobLo, knobHi))
  assert.deepEqual(faders.map(x => daw(x).number).sort((a, b) => a - b), range(fadLo, fadHi))
  const [colFader, colKnobBase] = grab(src, /~ce\.dawCol = \{ \|self, k\| if\(k <= 12\) \{ k - (\d+) \} \{ \(k - (\d+)\) % 8 \+ 1 \} \}/)
  grab(src, /var row = case \{ k <= 12 \} \{ "fader" \} \{ "k" \+\+ \(\(k - 13\) div: 8 \+ 1\) \}/, 'ctlName rows')
  for (const x of [...knobs, ...faders]) {
    const k = daw(x).number
    assert.equal(daw(x).channel, kfCh + 1, `${x.id}: channel`)
    assert.equal(x.at[0], k <= 12 ? k - colFader : (k - colKnobBase) % 8 + 1, `${x.id}: column`)
    assert.equal(x.slot, k <= 12 ? 'fader' : 'k' + (Math.floor((k - 13) / 8) + 1), `${x.id}: row`)
  }

  // the 16 column buttons: ch 1, 37-52; top row (b1) = fader + 32, painted 25; bottom row (b2): dawRepaint paints 37,
  // then surfLeds paints columns 1-7 in surfColours.bottom (red while muted), so only column 8 keeps 37
  const [btnCh, btnLo, btnHi] = grab(src, /\{ chan == (\d+) and: \{ num >= (\d+) \} and: \{ num <= (\d+) \} \} \{\s*if\(ce\.surfColumnButton/)
  const [rLo, rHi, split, topPal, botPal] = grab(src, /\((\d+)\.\.(\d+)\)\.do \{ \|i\| self\.dawSend\(st, \{ st\.out\.control\(0, i, if\(i <= (\d+)\) \{ (\d+) \} \{ (\d+) \}\) \}\) \}/)
  assert.deepEqual([rLo, rHi], [btnLo, btnHi])
  const [topOffset] = grab(src, /\[1, 0x53, k \+ (\d+)\] \+\+ rgb/)
  const b1 = d.controls.filter(x => x.slot === 'b1'), b2 = d.controls.filter(x => x.slot === 'b2')
  assert.deepEqual([...b1, ...b2].map(x => daw(x).number).sort((a, b) => a - b), range(btnLo, btnHi))
  for (const x of b1) {
    assert.ok(daw(x).number <= split); assert.equal(daw(x).number, c[`fader-${x.at[0]}`].midi[0].number + topOffset)
    assert.equal(x.light.palette, topPal) }
  const sc = scLiteral(surf, 'surfColours')
  const [b2Lo, b2Hi, b2Base] = grab(surf, /\((\d+)\.\.(\d+)\)\.do \{ \|col\| var slot = self\.surfSlot\(st, col\), top = 36 \+ col, bottom = (\d+) \+ col;/)
  grab(surf, /\{ \[\\static, if\(mix\.notNil and: \{ mix\[\\muted\] \}\) \{ c\[\\muted\]\[0\] \} \{ c\[\\bottom\] \}\] \}/, 'surfLeds: bottom buttons plain / muted')
  for (const x of b2) {
    const n = daw(x).number, col = x.at[0]
    assert.ok(n > split); assert.equal(n, btnLo + 8 + col - 1)
    if (col >= b2Lo && col <= b2Hi) {
      assert.equal(n, b2Base + col, `${x.id}: surfLeds number`)
      assert.deepEqual(x.light, { via: 'palette', palette: sc.bottom, states: { muted: sc.muted[0] } }, `${x.id}: light (surfLeds)`)
    } else assert.deepEqual(x.light, { via: 'palette', palette: botPal }, `${x.id}: light (dawRepaint)`)
  }
  for (const x of [...b1, ...b2]) assert.equal(daw(x).channel, btnCh + 1, `${x.id}: channel`)
  docHas(doc, /bottom buttons 37.44 \/ 45.52/, 'b1 / b2 midi')

  // named buttons (dawButtons, ch 1) and Shift (ch 7 CC 63)
  const named = scLiteral(src, 'dawButtons')
  const [namedCh] = grab(src, /\{ chan == (\d+) and: \{ ce\.dawButtons\[num\]\.notNil \} \}/)
  for (const [num, id] of Object.entries(named)) {
    assert.ok(c[id], `button ${id} in the JSON`)
    assert.deepEqual(noPort(c[id].midi), [{ type: 'cc', channel: namedCh + 1, number: Number(num) }], id)
  }
  const [shCh, shNum] = grab(src, /\{ chan == (\d+) and: \{ num == (\d+) \} \} \{ ce\.dawShift/)
  assert.deepEqual(noPort(c.shift.midi), [{ type: 'cc', channel: shCh + 1, number: shNum }])

  // modes and pages
  assert.equal(d.modes.engine.count, scLiteral(src, 'dawModes'))
  assert.equal(d.modes.page, scLiteral(src, 'dawPage'))
  grab(src, /plus = 48 \* \(\(st !\? \{ st\.mode \} \? 1\) - 1\)/, 'Mode 2 = CC + 48')
  assert.equal(d.modes.engine.ccOffset, 48)
  const [pgCh, pgNum] = grab(src, /\{ chan == (\d+) and: \{ num == (\d+) \} and: \{ st\.state == \\waiting \} \}/)
  assert.deepEqual(d.modes.pageCC, { channel: pgCh + 1, number: pgNum })
  assert.deepEqual(d.setup.watch.map(({ port, ...m }) => m), calls(block(src, 'dawWatch')))
  assert.deepEqual(noPort(d.setup.watch)[0], { type: 'cc', ...d.modes.pageQuery })
  docHas(doc, /1 = DAW Mixer[^\n]*2 = DAW Control[^\n]*6.9 = Custom 1.4[^\n]*18.29 = Custom 5.16/, 'modes.pages')
  assert.deepEqual(d.modes.pages, [{ name: 'mixer', value: 1 }, { name: 'control', value: 2 },
    { name: 'custom 1-4', from: 6, to: 9 }, { name: 'custom 5-16', from: 18, to: 29 }])
  grab(src, /if\(num == 106\) \{ 1 \} \{ -1 \}\) % self\.dawModes \+ 1/, 'Page ▲ next, wrapping')

  // setup: connect, quit, persistent settings, sysex header
  const vars = { 'self.dawTimeout': scLiteral(src, 'dawTimeout') }
  assert.deepEqual(noPort(d.setup.connect), calls(block(src, 'dawStart'), vars))
  assert.deepEqual(noPort(d.setup.quit), calls(block(src, 'dawLeave')))
  assert.deepEqual(noPort(d.setup.quit), calls(block(src, 'dawFallback')))
  const settings = scLiteral(src, 'dawSettings')
  assert.deepEqual(noPort(d.setup.settings).map(m => [m.number, m.value]).sort(), Object.entries(settings).map(([k, v]) => [Number(k), v]).sort())
  const [setCh, queryCh] = grab(src, /st\.out\.control\((\d+), num, want\); st\.out\.control\((\d+), num, 0\)/)
  for (const m of d.setup.settings) assert.equal(m.channel, setCh + 1)
  assert.equal(d.setup.settingsQuery.channel, queryCh + 1)
  assert.deepEqual(d.setup.sysex, grab(src, /Int8Array\.newFrom\(\[(\w+), (\w+), (\w+), (\w+), (\w+), (\w+)\] \+\+ bytes \+\+ \[(\w+)\]\)/).slice(0, 6))
  assert.equal(d.setup.sysexEnd, 0xF7)

  // lights
  const ch = scLiteral(surf, 'surfChan')
  assert.deepEqual(d.lights.channels, { static: ch.static + 1, flash: ch.flash + 1, pulse: ch.pulse + 1 })
  const knobPal = grab(src, /palette colours (\d+) \/ (\d+) \/ (\d+) as RGB/), knobRgb = scLiteral(src, 'dawKnobRgb')
  for (const x of knobs) { const r = Number(x.slot[1]) - 1
    assert.deepEqual(x.light, { via: 'rgb', palette: knobPal[r], rgb: knobRgb[r], dim: 'value' }, x.id) }
  const [topPal2] = grab(src, /top buttons: palette colour (\d+) as RGB/)
  assert.equal(topPal2, topPal)
  for (const x of b1) assert.deepEqual(x.light, { via: 'rgb', palette: topPal, rgb: scLiteral(src, 'dawTopRgb'), dim: 'fader' })
  assert.equal(d.lights.dimFloor, scLiteral(src, 'dawLedFloor'))
  assert.deepEqual(d.lights.rgbMessage, grab(src, /\[(\d+), (0x53), k\] \+\+ rgb/))
  assert.equal(c['page-up'].light.palette, scLiteral(src, 'dawPageColour'))
  assert.equal(c['page-down'].light.palette, scLiteral(src, 'dawPageColour'))
  const play = scLiteral(src, 'dawPlayColours'), rec = scLiteral(src, 'dawRecColours')
  assert.deepEqual(c.play.light.states, { playing: play[0], stopped: play[1] })
  assert.deepEqual(c.record.light.states, { recording: rec[0], idle: rec[1] })
  grab(src, /if\(self\.transport\.recording\) \{ st\.out\.control\(2, 118, self\.dawRecColours\[0\]\) \}/, 'Record pulses (ch 3) while recording')
  assert.deepEqual(c.record.light.pulse, ['recording'])
  // Mute/Select, Solo/Arm, Track ◀ ▶: lit by surfLeds on stem tracks only (0 otherwise)
  const [muteNum, muteKey, armNum, armKey] = grab(surf, /st\.out\.control\(0, (\d+), if\(on\) \{ c\[\\(\w+)\] \} \{ 0 \}\); st\.out\.control\(0, (\d+), if\(on\) \{ c\[\\(\w+)\] \} \{ 0 \}\);/)
  const [trA, trB] = grab(surf, /\[(\d+), (\d+)\]\.do \{ \|b\| st\.out\.control\(0, b, if\(on\) \{ self\.dawPageColour \} \{ 0 \}\) \}/)
  const ledOf = n => Object.values(c).find(x => x.midi[0]?.number === n && x.midi[0]?.channel === 1 && !x.slot)
  assert.deepEqual(ledOf(muteNum).light, { via: 'palette', palette: sc[muteKey] }, 'mute light')
  assert.deepEqual(ledOf(armNum).light, { via: 'palette', palette: sc[armKey] }, 'solo light')
  for (const n of [trA, trB]) assert.deepEqual(ledOf(n).light, { via: 'palette', palette: scLiteral(src, 'dawPageColour') }, `${ledOf(n).id} light`)
  for (const n of [muteNum, armNum, trA, trB]) assert.match(ledOf(n).note, /stem tracks only, off otherwise/)
  docHas(doc, /Select 3[^\n]*Mute 5[^\n]*Arm 45[^\n]*Solo 13/, 'mute / solo note (device colours)')
  for (const k of ['muted', 'soloed', 'plain']) assert.deepEqual(d.lights.surface[k], { palette: sc[k][0], rgb: sc[k][1] })
  assert.deepEqual(d.lights.surface.bottom, { palette: sc.bottom })
  docHas(doc, /CC 104[^\n]*no LED/, 'small.light')
  assert.equal(c.small.light.via, 'none')
  assert.equal(d.lights.throttle, scLiteral(src, 'dawThrottle'))

  // screen
  const [cfgByte, tmpConfig] = grab(src, /self\.dawSysex\(st, \[(\d+), k, (0x62)\]\)/)
  assert.deepEqual(d.screen.configMessage, [cfgByte])
  assert.equal(d.screen.temporary.config, tmpConfig)
  const [textByte, lo, hi] = grab(src, /\[(\d+), target, field\] \+\+ text\.asString\.ascii\.asArray\.select \{ \|b\| b >= (\d+) and: \{ b <= (\d+) \} \}/)
  assert.deepEqual(d.screen.textMessage, [textByte]); assert.deepEqual(d.screen.ascii, [lo, hi])
  const [stTarget, stConfig, cut, stTarget2, show] = grab(surf, /\[4, (0x35), (0x62)\]\);\s*lines\.do \{ \|l, i\| self\.dawText\(st, 0x35, i, l\.asString\.keep\((\d+)\)\) \};\s*self\.dawSysex\(st, \[4, (0x35), (0x7F)\]\)/)
  assert.deepEqual([d.screen.stationary.target, d.screen.stationary.config, d.screen.stationary.cut, d.screen.show],
    [stTarget, stConfig, cut, show])
  assert.equal(stTarget2, stTarget)
  docHas(doc, /16 characters per line/, 'screen.stationary.chars')
  assert.equal(d.screen.stationary.chars, 16)
  docHas(doc, /36h = global temporary/, 'screen.globalTemporary')
  assert.equal(d.screen.globalTemporary.target, 0x36)
  assert.deepEqual([d.screen.timeout.channel, d.screen.timeout.number, d.screen.timeout.value],
    [d.setup.connect[3].channel, d.setup.connect[3].number, scLiteral(src, 'dawTimeout')])
  docHas(doc, /CC 113[^\n]*tenths/, 'screen.timeout.unit')
  assert.equal(d.screen.throttle, scLiteral(src, 'dawThrottle'))
})

// The Launchpad X driver came with PR #215. A branch made before it (lane UI, stacked on an older main) has no
// Launchpad code at all: only then is this part skipped. If the driver file is gone but some sc/lib file still defines
// ~ce.lpNote (the driver moved or was renamed), the test fails: update `driver` in launchpad-x.json.
const lpDriver = device('launchpad-x').driver[0]
const lpCode = fs.readdirSync(file('sc/lib')).filter(f => f.endsWith('.scd')).some(f => read(`sc/lib/${f}`).includes('~ce.lpNote = '))
const lpSkip = !fs.existsSync(file(lpDriver)) && !lpCode
test('Launchpad X (sc/devices/launchpad-x.json) against launchpad-x.scd',
  { skip: lpSkip ? `no Launchpad driver on this branch (${lpDriver} missing and no ~ce.lpNote in sc/lib: made before PR #215)` : false }, () => {
  assert.ok(fs.existsSync(file(lpDriver)), `${lpDriver} (launchpad-x.json "driver") is missing, but sc/lib defines ~ce.lpNote: the driver moved`)
  const src = read(lpDriver), d = device('launchpad-x'), c = byId(d)
  checkShape(d)
  grab(src, /portMatch: \{ \|d, n\| n\.contains\("LPX"\) and: \{ n\.contains\("DAW"\)\.not \} \}/, 'portMatch LPX, not DAW')
  assert.deepEqual([d.ports[0].match, d.ports[0].exclude], [['LPX'], ['DAW']])
  const header = grab(src, /~ce\.lpSysex = .*Int8Array\.newFrom\(\[(\w+), (\w+), (\w+), (\w+), (\w+), (\w+)\] \+\+ bytes \+\+ \[(\w+)\]\)/)
  assert.deepEqual(d.setup.sysex, header.slice(0, 6)); assert.equal(d.setup.sysexEnd, header[6])
  const [progA, progB] = grab(src, /ce\.lpSysex\(to, \[(0x0E), (\d)\]\)/), [liveA, liveB] = grab(src, /c\.lpSysex\(o, \[(0x0E), (\d)\]\)/)
  assert.deepEqual(d.modes.programmer, [progA, progB]); assert.deepEqual(d.modes.live, [liveA, liveB])
  assert.deepEqual(d.setup.connect[0].bytes, [...header.slice(0, 6), progA, progB, header[6]])
  assert.deepEqual(d.setup.quit[1].bytes, [...header.slice(0, 6), liveA, liveB, header[6]])
  const [offLo, offHi, offCh, offVal] = grab(src, /\((\d+)\.\.(\d+)\)\.do \{ \|n\| o\.noteOn\((\d+), n, (\d+)\) \}/)
  assert.deepEqual(noPort([d.setup.quit[0]])[0], { type: 'note', channel: offCh + 1, from: offLo, to: offHi, value: offVal })

  // every pad and round button: its number from lpNote / lpCC, its place from lpIn (row 1 = the top row of pads)
  const [noteExpr] = grab(src, /~ce\.lpNote = \{ \|self, row, col\| (.+?) \};/)
  const [topExpr, sideExpr] = grab(src, /~ce\.lpCC = \{ \|self, where, n\| if\(where == \\top\) \{ (.+?) \} \{ (.+?) \} \};/)
  const [topLo, topHi] = grab(src, /kind == \\cc and: \{ num\.inclusivelyBetween\((\d+), (\d+)\) \}/)
  grab(src, /row = 9 - \(num div: 10\), col = num % 10/, 'lpIn rows from the top')
  for (let r = 1; r <= 8; r++) {
    for (let col = 1; col <= 8; col++) {
      const p = c[`pad-${r}-${col}`]; assert.ok(p, `pad ${r} ${col}`)
      assert.deepEqual(p.midi, [{ port: 'midi', type: 'note', number: scEval(noteExpr, { row: r, col }), velocity: true }])
    }
    assert.equal(c[`top-${r}`].midi[0].number, scEval(topExpr, { n: r }))
    assert.equal(c[`side-${r}`].midi[0].number, scEval(sideExpr, { n: r }))
  }
  assert.deepEqual(d.controls.filter(x => x.id.startsWith('top-')).map(x => x.midi[0].number), range(topLo, topHi))
  // LEDs: round buttons (n % 10 == 9 or n >= 91) take CCs, pads notes; the logo is 99 (header)
  grab(src, /if\(\(n % 10 == 9\) or: \{ n >= 91 \}\) \{\s*o\.control\(w\[1\], n, w\[0\]\) \} \{ o\.noteOn\(w\[1\], n, w\[0\]\) \}/, 'pads notes, buttons CCs')
  grab(src, /the top row 91-98 \(99 the logo\)/, 'logo 99')
  for (const x of d.controls) {
    const n = x.midi[0].number
    assert.equal(x.midi[0].type, (n % 10 === 9 || n >= 91) ? 'cc' : 'note', `${x.id}: cc or note`)
    assert.deepEqual(x.at, [n % 10, 10 - Math.floor(n / 10)], `${x.id}: place from its number`)
  }
  assert.equal(c.logo.midi[0].number, 99)
  const [s1, s2, s3] = grab(src, /channel (\d) static, (\d) flashing, (\d) pulsing/)
  assert.deepEqual(d.lights.channels, { static: s1, flash: s2, pulse: s3 })
  grab(src, /the velocity a colour of the palette \(p\. 12, (0) = off\)/, 'velocity 0 = off')
  assert.equal(d.lights.off, 0)
})

test('Launchkey MK4 25 (sc/devices/launchkey-mk4-25.json) against launchkey-mk4.scd and devices.md', () => {
  const src = read('sc/lib/launchkey-mk4.scd'), doc = read('midi-layouts/devices.md'), d = device('launchkey-mk4-25'), c = byId(d)
  checkShape(d)
  grab(src, /portMatch: \{ \|d, n\| n\.contains\("Launchkey"\) and: \{ n\.contains\("DAW"\)\.not \} \}/, 'MIDI port')
  grab(src, /portMatch: \{ \|d, n\| n\.contains\("Launchkey"\) and: \{ n\.contains\("DAW"\) \} \}/, 'DAW port')
  const port = id => d.ports.find(p => p.id === id)
  assert.deepEqual([port('midi').match, port('midi').exclude, port('daw').match], [['Launchkey'], ['DAW'], ['Launchkey', 'DAW']])

  // setup
  const opened = src.slice(src.indexOf("name: 'launchkey-mk4-daw'"))
  assert.deepEqual(noPort(d.setup.connect), calls(opened.slice(0, opened.indexOf('inCC'))))
  assert.deepEqual(noPort(d.setup.quit), calls(src.slice(src.indexOf('~ceLkShutDown'))))
  const [fbCh] = grab(src, /o\.control\((\d+), num, \(v \* 127\)\.round\.asInteger\)/)
  const [fbLo, fbHi] = grab(src, /~ce\.syncLkKnobs = \{ \|self\| \((\d+)\.\.(\d+)\)\.do/)
  assert.deepEqual(d.setup.knobFeedback, { port: 'daw', type: 'cc', channel: fbCh + 1, from: fbLo, to: fbHi })
  assert.deepEqual(d.setup.sysex, grab(src, /Int8Array\.newFrom\(\[(\w+), (\w+), (\w+), (\w+), (\w+), (\w+)\] \+\+ bytes/))
  docHas(doc, /disable[^\n]*CC 29 = 1, CC 30 = 6/, 'setup.quitReport')
  assert.deepEqual(noPort(d.setup.quitReport), [{ type: 'cc', channel: 7, number: 29, value: 1 }, { type: 'cc', channel: 7, number: 30, value: 6 }])

  // knobs: DAW port ch 16 CC 21-28; MIDI port CC 21-28 (devices.md: channel 1) and bank B 31-38 (assumed)
  const [kCh, kLo, kHi] = grab(src, /\(chan == (\d+)\) and: \{ num >= (\d+) \} and: \{ num <= (\d+) \} \} \{ ce\.lkKnob/)
  const [mLo, mHi] = grab(src, /if\(\((\d+)\.\.(\d+)\)\.includes\(num\)\) \{ ce\.lkKnob/)
  assert.deepEqual([mLo, mHi], [kLo, kHi])
  docHas(doc, /Knobs 1.8 \| CC 21.28, channel 1/, 'k1-k8 midi (port midi)')
  docHas(doc, /bank B \| CC 31.38 \(assumed/, 'k1-k8 midi (bank b)')
  const knobs = d.controls.filter(x => x.kind === 'knob')
  assert.deepEqual(knobs.map(x => daw(x).number), range(kLo, kHi))
  for (const [i, x] of knobs.entries()) {
    assert.deepEqual(x.midi, [{ port: 'daw', type: 'cc', channel: kCh + 1, number: kLo + i },
      { port: 'midi', type: 'cc', channel: 1, number: kLo + i },
      { port: 'midi', type: 'cc', number: 31 + i, bank: 'b', note: 'assumed, not measured' }], x.id)
    assert.equal(x.slot, 'lk.k' + (i + 1))
    assert.deepEqual(x.at, [i + 2, 1])
  }
  grab(src, /"lk\.k" \+\+ k/, 'knob label tag lk.k<n>')

  // the two target buttons (ch 1 CC 51 / 52: previous / next), the mod wheel (CC 1)
  const [tCh, prev, next, prevNum] = grab(src, /\(chan == (\d+)\) and: \{ val > 0 \} and: \{ \(num == (\d+)\) or: \{ num == (\d+) \} \} \} \{\s*ce\.lkTargetStep\(if\(num == (\d+)\) \{ -1 \} \{ 1 \}\)/)
  assert.equal(prevNum, prev)
  assert.deepEqual(c['target-prev'].midi, [{ port: 'daw', type: 'cc', channel: tCh + 1, number: prev }])
  assert.deepEqual(c['target-next'].midi, [{ port: 'daw', type: 'cc', channel: tCh + 1, number: next }])
  const [wheel] = grab(src, /if\(num == (\d+)\) \{\s*ce\.pickup\(uid, \\lk1/)
  assert.deepEqual(c.wheel.midi, [{ port: 'midi', type: 'cc', number: wheel }])

  // pads: DAW port ch 10 (SC 9) notes 36-51, placed as devices.md says (top row 40-43 + 48-51, bottom 36-39 + 44-47)
  const [padCh] = grab(src, /if\(chan == (\d+)\) \{ ce\.lkDeviceNote/)
  const [pLo, pHi] = grab(src, /\((\d+)\.\.(\d+)\)\.do \{ \|n\|\s*var c = cols/)
  docHas(doc, /Notes 36.51, channel 10/, 'pad-* midi (port midi)')
  docHas(doc, /bottom left 36.39, top left 40.43, bottom right 44.47, top right 48.51/, 'pad-* at')
  const pads = d.controls.filter(x => x.kind === 'pad')
  assert.deepEqual(pads.map(x => daw(x).number), range(pLo, pHi))
  const top = [40, 41, 42, 43, 48, 49, 50, 51], bottom = [36, 37, 38, 39, 44, 45, 46, 47]
  for (const x of pads) {
    const n = daw(x).number
    assert.deepEqual(x.midi, [{ port: 'daw', type: 'note', channel: padCh + 1, number: n, velocity: true },
      { port: 'midi', type: 'note', channel: 10, number: n, velocity: true }], x.id)
    assert.deepEqual(x.at, top.includes(n) ? [top.indexOf(n) + 2, 2] : [bottom.indexOf(n) + 2, 3], `${x.id}: place`)
  }
  docHas(doc, /Keys \(25\)/, 'keys.count')
  assert.equal(c.keys.count, 25)

  // lights: pads by palette note, ch 10 static, ch 12 pulse (flash 11: devices.md); default [dim, bright], target 3
  const [dimDef, brightDef, stCh, puCh, target] = grab(src, /cs\[n - 36\] \} \? \[(\d+), (\d+)\], colour = .*\n\s*\{ o\.noteOn\((\d+), n, colour\);\s*if\(n == self\.lkTarget or: \{ self\.lkOn\[n\]\.notNil \}\) \{ o\.noteOn\((\d+), n, if\(n == self\.lkTarget\) \{ (\d+) \}/)
  assert.deepEqual([d.lights.pads.channels.static, d.lights.pads.channels.pulse], [stCh + 1, puCh + 1])
  assert.deepEqual(d.lights.padDefault, { dim: dimDef, bright: brightDef })
  assert.deepEqual(d.lights.target, { palette: target, channel: 'pulse' })
  docHas(doc, /drum layout: 10 \/ 11 \/ 12/, 'lights.pads.channels.flash')
  docHas(doc, /1 static, 2 flashing, 3 pulsing/, 'lights.buttons.channels')
  assert.equal(d.lights.pads.channels.flash, 11)
  assert.deepEqual(d.lights.buttons.channels, { static: 1, flash: 2, pulse: 3 })
  grab(src, /in drum mode the pads ignore the RGB sysex/, 'pads: palette only')
  assert.equal(d.lights.pads.rgb, false)

  // screen: a knob's temporary display (target = its CC, config 61h, field 0 name, 1 value), at most every 30 ms
  const [cfgB, cfg, tB, f0, f1] = grab(src, /sx\.\(o, \[(\d+), n, (0x61)\]\); sx\.\(o, \[(\d+), n, (\d+)\] \+\+ txt\.\(nv\[0\]\)\); sx\.\(o, \[6, n, (\d+)\] \+\+ txt\.\(nv\[1\]\)\)/)
  assert.deepEqual([d.screen.configMessage, d.screen.temporary.config, d.screen.textMessage], [[cfgB], cfg, [tB]])
  assert.deepEqual([f0, f1], [0, 1]); assert.deepEqual(d.screen.temporary.lines, ['name', 'value'])
  assert.deepEqual(d.screen.ascii, grab(src, /select \{ \|b\| b >= (\d+) and: \{ b <= (\d+) \} \}/))
  assert.deepEqual([d.screen.throttle], grab(src, /SystemClock\.sched\((0\.\d+), \{\s*st\.pending = false/))
  docHas(doc, /04 20 62[^\n]*three lines/, 'screen.stationary')
  docHas(doc, /04 20 7F/, 'screen.show')
  assert.deepEqual([d.screen.stationary.target, d.screen.stationary.config, d.screen.stationary.lines, d.screen.show], [0x20, 0x62, 3, 0x7F])

  // modes (devices.md, DAW mode survey; the engine uses the drum layout only)
  docHas(doc, /CC 29 = pad layout \(2 = DAW[^)]*15 = DAW Drum, 1 = Drum\)/, 'modes.layouts')
  docHas(doc, /CC 30 = encoder mode \(2 = Plugin\)/, 'modes.encoders')
  docHas(doc, /query \(ch 8\)/, 'modes.query')
  assert.deepEqual(d.modes.layouts, [{ name: 'drum', value: 1 }, { name: 'daw', value: 2 }, { name: 'daw drum', value: 15 }])
  assert.deepEqual([d.modes.layoutCC, d.modes.encoderCC, d.modes.encoders, d.modes.query],
    [{ channel: 7, number: 29 }, { channel: 7, number: 30 }, [{ name: 'plugin', value: 2 }], { channel: 8 }])
  docHas(doc, /96.103 and 112.119, channel 1/, 'modes.dawPads')
  assert.deepEqual(d.modes.dawPads, { channel: 1, notes: [[96, 103], [112, 119]], use: false })
  assert.deepEqual(noPort(d.setup.connect).slice(1).map(m => [m.number, m.value]), [[84, 1], [29, 1]])
})

test('docs/reference/devices.md describes every top-level key of the device files', () => {
  const doc = read('docs/reference/devices.md')
  for (const id of ['lcxl3', 'launchpad-x', 'launchkey-mk4-25'])
    for (const key of Object.keys(device(id))) assert.ok(doc.includes('`' + key + '`'), `devices.md names \`${key}\` (${id})`)
})
