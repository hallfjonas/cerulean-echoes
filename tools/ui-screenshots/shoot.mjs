// Screenshots of the live view (sc/ui/index.html) with mock state, for the CI job "ui-screenshots" (.github/workflows/ui-screenshots.yml).
// No SuperCollider and no player: a tiny HTTP server serves the page and a fake /events stream (layout from a track's
// @ tags, made-up knob values). The pictures are only to look at, never compared.
// usage: PLAYWRIGHT_DIR=<dir with node_modules/playwright> node ui-screenshots/shoot.mjs <out-dir> [view ...]
import fs from 'fs'
import http from 'http'
import path from 'path'
import { createRequire } from 'module'
import { fileURLToPath } from 'url'
import { trackTags } from '../stems/stem-tags.mjs'
import { uiFile } from '../trajectory/sc-link.mjs'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..')
const out = path.resolve(process.argv[2] ?? 'ui-screenshots')
const only = process.argv.slice(3)

// name → what it shows. `track` is a stem track id in sc/tracks (all live tracks are stem tracks now).
// The texture machine (030) and the Launchpad column are not on this branch yet: add a row here when they are.
const VIEWS = [
  { name: '01-track-plain', track: '009-house', about: 'a stem track (no non-stem track exists any more), with the Launchkey row' },
  { name: '02-track-stem', track: '018-acid-tech-house', about: 'another stem track, other stems and labels' },
  { name: '03-lc-lk', track: '017-lsd-fx-2', about: 'two LC pages + Launchkey with keys column (lkKeys)' },
  { name: '04-lc-lp-lk', track: '017-lsd-fx-2', page: 'sc/ui/reference/lc-lp-lk-mockup.html', about: 'the LC + Launchpad + Launchkey mockup page (the Launchpad is only a mockup so far)' },
  { name: '06-stem-names-007', track: '007-ambient', about: 'column heads are the stems\' display names' },
  { name: '07-stem-names-010', track: '010-ambient-house', about: 'column heads are the stems\' display names' },
  { name: '08-fader-low', track: '009-house', lowFaders: true, about: 'faders at 0, 1, 2, 4, 8, 16, 32 percent: round bottom, clean low values, no light line at the side' },
]
// The texture machine (030) is not on every branch: its view appears once the track exists.
if (fs.existsSync(path.join(root, 'sc/tracks/030-texture-machine'))) {
  VIEWS.push({ name: '05-texture-machine', track: '030-texture-machine', about: 'the texture machine' })
}

const layoutOf = ({ track }) => {
  const file = path.join(root, 'sc/tracks', track, track + '.track')
  const spec = JSON.parse(fs.readFileSync(file, 'utf8'))
  const lines = trackTags(file).split('\n')
  const frame = fs.readFileSync(path.join(path.dirname(file), spec.frame), 'utf8')
  const tags = {}
  for (const line of lines) {
    const m = line.match(/^\/\/ @(layout|mode|col|ctl|lk|page) ([^ ]+) (.*)$/)
    if (m) tags[m[1] === 'lk' ? 'lk.' + m[2] : m[2]] = m[3]
  }
  const list = key => { const m = frame.match(new RegExp(key + ':\\s*(\\[[^\\]]*\\])')); return m ? JSON.parse(m[1]) : undefined }
  // like SC (sc/lib/ui.scd): the pad and pad-knob names of the frame are always sent
  const layout = { name: spec.name, bpm: spec.tempo, tags, lkPads: list('lkPadNames'), lkPadKnobs: list('lkPadKnobNames'), aliases: {} }
  // like SC: state.keys = the column the keys play (lkKeys: start slot, knob CC), its label = the stem's role, capitalised (as ~ce.lkColumnLabel, not the displayName of the @col head)
  const keys = frame.match(/lkKeys:\s*\([^)]*?start:\s*'([^']+)'[^)]*?cc:\s*(\d+)/s)
  const stemFile = keys && spec.slots[keys[1]]
  const role = stemFile && JSON.parse(fs.readFileSync(path.join(root, 'sc/stems', stemFile), 'utf8')).meta.role
  const label = role && role[0].toUpperCase() + role.slice(1)
  return { layout, keys: keys ? { slot: keys[1], label: label ?? '–', cc: +keys[2] } : undefined }
}

// a fixed pseudo-random stream, so two runs draw the same picture
const rng = (() => { let s = 7; return () => (s = (s * 1664525 + 1013904223) % 4294967296) / 4294967296 })()
const ccs = Array.from({ length: 128 }, (_, i) => (i >= 37 && i <= 52) || (i >= 85 && i <= 100) ? (rng() < 0.25 ? 1 : 0) : Math.round(rng() * 127) / 127)
const state = { rows: Object.fromEntries([1, 2, 3, 4, 5, 6, 7].flatMap(n => [['foundation:' + n, ['pat 1', 'pat 1']], ['colour:' + n, ['pat 2', 'pat 2']]])),
  head: [], global: { b1: ['Chapter 1', 'Chapter 1'], b2: ['', ''] }, mix: { muted: ['1:3'], soloed: [], pending: [], }, pages: [] }
const midi = [{ name: 'LCXL3 1', kind: 'lc', via: 'daw', mode: 1, modeName: 'Foundation' }, { name: 'Launchkey MK4 25', kind: 'lk' }]
const lkCcs = Object.fromEntries([1, 21, 22, 23, 24, 25, 26, 27, 28].map(k => [k, Math.round(rng() * 127) / 127]))

// view.lowFaders: the stem faders (CC 5-11, Mode 2: + 48) at 0 and the small values the fill must draw cleanly
const ccsOf = view => !view.lowFaders ? ccs : ccs.map((v, i) => { const k = (i - 5) % 48; return i >= 5 && i <= 59 && k >= 0 && k < 7 ? [0, .01, .02, .04, .08, .16, .32][k] : v })

const serve = (view, { layout, keys }) => {
  const send = (res, type, data) => res.write('data: ' + JSON.stringify({ type, data }) + '\n\n')
  return http.createServer((req, res) => {
    const url = new URL(req.url, 'http://x')
    if (url.pathname === '/') return res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' }).end(fs.readFileSync(path.join(root, view.page ?? 'sc/ui/index.html')))
    if (url.pathname === '/events') {
      res.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-store' })
      send(res, 'layout', layout); send(res, 'ccs', ccsOf(view)); send(res, 'state', keys ? { ...state, keys } : state); send(res, 'beat', { bar: 9, beat: 2, chord: 'Am' })
      send(res, 'midi', midi); send(res, 'sc', true); send(res, 'lk', lkCcs)
      const t = setInterval(() => send(res, 'spectrum', Array.from({ length: 48 }, (_, i) => Math.max(0, 0.75 - i / 70 + 0.1 * Math.sin(Date.now() / 300 + i)))), 100)
      req.on('close', () => clearInterval(t)); return
    }
    const own = req.method === 'GET' && uiFile(root, url.pathname)   // the view's parts.js and device/<id>.json
    if (own) return res.writeHead(200, { 'Content-Type': own.type }).end(own.body)
    const local = path.join(root, 'tools/trajectory', path.basename(url.pathname))   // the page's module imports
    if (req.method === 'GET' && fs.existsSync(local) && fs.statSync(local).isFile())
      return res.writeHead(200, { 'Content-Type': 'text/javascript' }).end(fs.readFileSync(local))
    res.writeHead(req.method === 'POST' ? 204 : 404).end()
  })
}

const { chromium } = createRequire(path.join(process.env.PLAYWRIGHT_DIR ?? process.cwd(), 'x.js'))('playwright')
fs.mkdirSync(out, { recursive: true })
const browser = await chromium.launch()
let failed = 0
for (const view of VIEWS.filter(v => !only.length || only.includes(v.name))) {
  const server = serve(view, layoutOf(view))
  await new Promise(r => server.listen(0, '127.0.0.1', r))
  try {
    const page = await browser.newPage({ viewport: { width: 1440, height: 900 } })
    const errors = []
    page.on('pageerror', e => errors.push(e.message))
    await page.goto('http://127.0.0.1:' + server.address().port + '/')
    await page.waitForSelector('.cl', { timeout: 10000 })
    await page.waitForTimeout(1500)   // knobs and the spectrum settle
    await page.screenshot({ path: path.join(out, view.name + '.png') })
    await page.screenshot({ path: path.join(out, view.name + '-full.png'), fullPage: true })
    console.log(view.name, '-', view.about, errors.length ? 'page errors: ' + errors.join(' | ') : 'ok')
    for (const e of errors) { failed++; console.log(`::error::${view.name}: page error: ${e}`) }
    await page.close()
  } catch (e) { failed++; console.error(view.name, 'failed:', e.message) }
  server.closeAllConnections?.(); server.close()
}
await browser.close()
process.exit(failed ? 1 : 0)
