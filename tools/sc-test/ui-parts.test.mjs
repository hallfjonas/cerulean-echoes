// The live view's shared parts (sc/ui/parts.js): they read the device files (sc/devices) into what the view draws, make
// the status line, and the servers hand them to the page. Loose checks of the feature, no picture comparison (that is
// the screenshot job, .github/workflows/ui-screenshots.yml).
import { test } from 'node:test'
import assert from 'node:assert/strict'
import fs from 'fs'
import path from 'path'
import vm from 'vm'
import { fileURLToPath } from 'url'
import { uiFile } from '../trajectory/sc-link.mjs'

const repo = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..')
const read = rel => fs.readFileSync(path.join(repo, rel), 'utf8')
const device = id => JSON.parse(read('sc/devices/' + id + '.json'))
const P = (() => { const ctx = {}; vm.runInNewContext(read('sc/ui/parts.js'), ctx); return ctx.CEParts })()
const count = (html, re) => (html.match(re) ?? []).length

test('parts.js is a plain script that sets CEParts with every part', () => {
  for (const name of ['loadDevices', 'lcRows', 'lkLayout', 'lpCells', 'knob', 'setKnob', 'fader', 'setFader', 'setButton',
    'pad', 'setPad', 'keys', 'lpGrid', 'beatLine', 'bpmOf', 'what']) assert.equal(typeof P[name], 'function', name)
})

test('LC: one row per control of a column, and row base + column gives every placed control its CC', () => {
  const dev = device('lcxl3'), { rows, ccRow } = P.lcRows(dev)
  assert.equal(rows.length, dev.layout.rows)
  assert.equal(new Set(rows).size, rows.length)
  const placed = dev.controls.filter(c => c.at)
  assert.equal(placed.length, dev.layout.rows * dev.layout.cols)
  for (const c of placed) assert.equal(ccRow[c.slot] + c.at[0], c.midi[0].number, c.id)
})

test('Launchkey: knobs left to right with their tags, two pad rows of distinct drum notes, the wheel, the keys', () => {
  const dev = device('launchkey-mk4-25'), lk = P.lkLayout(dev)
  assert.equal(lk.knobs.length, 8)
  for (const [key, cc] of lk.knobs) assert.ok(/^k\d$/.test(key) && Number.isInteger(cc), key)
  assert.equal(lk.padsTop.length, 8); assert.equal(lk.padsBottom.length, 8)
  const notes = [...lk.padsTop, ...lk.padsBottom]
  assert.equal(new Set(notes).size, 16)
  assert.ok(notes.every(n => n >= 36 && n <= 51))
  assert.equal(lk.wheel, dev.controls.find(c => c.kind === 'wheel').midi[0].number)
  const keys = P.keys(lk.keys)
  assert.equal(count(keys, /data-key=/g), lk.keys)
  assert.equal(count(keys, /class=blk/g), 10)   // 25 keys from C: two octaves of 5 black keys
})

test('Launchpad: a 9 x 9 grid of 64 pads and 16 round buttons, the logo corner empty', () => {
  const dev = device('launchpad-x'), cells = P.lpCells(dev)
  assert.equal(cells.length, 9); assert.ok(cells.every(r => r.length === 9))
  const flat = cells.flat()
  assert.equal(flat.filter(c => c?.kind === 'pad').length, 64)
  assert.equal(flat.filter(c => c?.kind === 'button').length, 16)
  assert.equal(cells[0][8], null)
  const grid = P.lpGrid(dev, { label: c => c.id, lit: c => c.kind === 'pad' ? (c.at[0] === 1 ? 'on' : '') : c.at[0] === 9 })
  assert.equal(count(grid, /class="pad[ "]/g), 64)
  assert.equal(count(grid, /class="pad on"/g), 8)
  assert.equal(count(grid, /class="sq on"/g), 8)
})

test('parts: a pad carries its name escaped, a knob its label; the status line has 8 bar marks, 4 beat dots, the chord', () => {
  assert.match(P.pad({ attrs: 'data-pad="36"', name: 'a <b>' }), /^<div class="pad" data-pad="36"><span>a &lt;b&gt;<\/span><\/div>$/)
  assert.equal(P.pad({ tag: 'span', cls: 'dim' }), '<span class="pad dim"></span>')
  assert.match(P.knobCell(false, 'Level'), /^<svg class=knob viewBox="0 0 24 24".*<span class=kl>Level<\/span>$/)
  assert.match(P.knob(true), /viewBox="0 0 26 26"/)
  const line = P.beatLine({ bar: 9, beat: 2, chord: 'Am<' })
  assert.equal(count(line, /<i/g), 12)
  assert.equal(count(line, /class=on/g), 2)
  assert.match(line, /<span class=chord>Am&lt;<\/span>$/)
  assert.equal(P.beatLine(null), '')
})

test('status line: tempo from the beats, tempo · mood · chord', () => {
  assert.equal(P.bpmOf([0, 500, 1000, 1500]), 120)
  assert.equal(P.bpmOf([0, 500]), null)
  assert.equal(P.what({ bpm: 124, mood: 'vamp', chord: 'Am9' }), '124 bpm · vamp · Am9')
  assert.equal(P.what({ chord: 'Am9' }), 'Am9')
})

test('the page gets its parts and device files from the player, the bridge and the screenshot server', () => {
  assert.match(uiFile(repo, '/parts.js').type, /javascript/)
  assert.deepEqual(JSON.parse(uiFile(repo, '/device/lcxl3.json').body).id, 'lcxl3')
  for (const bad of ['/device/../tracks.json', '/device/nope.json', '/index.html', '/parts.js/x']) assert.equal(uiFile(repo, bad), null, bad)
  const page = read('sc/ui/index.html')
  assert.match(page, /<script src=parts\.js><\/script>/)
  for (const id of ['lcxl3', 'launchkey-mk4-25']) assert.ok(page.includes("'" + id + "'"), id)
  assert.match(read('sc/ui/reference/lc-lp-lk-mockup.html'), /<script src=\.\.\/parts\.js>[\s\S]*'launchpad-x'/)
  for (const server of ['tools/trajectory/sc-link.mjs', 'sc/ui/bridge.mjs', 'tools/ui-screenshots/shoot.mjs'])
    assert.match(read(server), /uiFile\((repo|root|path\.join)/, server)
})
