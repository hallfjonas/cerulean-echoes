// Feature tests for SuperCollider in the player: the track list, and (where sclang is installed) the player's server
// starting SC, playing, switching and stopping tracks, a click reaching the track, and nothing left behind.
// Loose checks: something plays (bars count), values arrive; never "is the output identical".
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawn, execFileSync } from 'child_process'
import fs from 'fs'
import os from 'os'
import path from 'path'
import vm from 'node:vm'
import { fileURLToPath } from 'url'
import { encode, decode } from './osc.mjs'
import { actArgs, FADER_MODES, findSclang, lpArgs, MENU_SENSES, loadArgs, pageCode, scLogEvent, staleEngines } from './sc-link.mjs'

const here = path.dirname(fileURLToPath(import.meta.url))
const viewFunction = (file, name, next) => {
  const source = fs.readFileSync(path.resolve(here, '../../sc/ui', file), 'utf8')
  const start = source.indexOf(`const ${name} =`), end = source.indexOf(next, start)
  return vm.runInNewContext(`${source.slice(start, end)}\n${name}`)
}

test('one LC moves the view frame to its reported mode before any control value changes', () => {
  const page = viewFunction('index.html', 'highlightedPage', '// panel label')
  const modes = [{ kind: 'lc', mode: 2 }]
  assert.equal(page('foundation', modes, false, false), 'colour')
  assert.equal(page('colour', [{ kind: 'lc', mode: 1 }], false, false), 'foundation')
  assert.equal(page('foundation', modes, false, true), 'foundation')
  assert.equal(page('colour', modes, true, false), 'foundation')
  assert.equal(page('foundation', [...modes, { kind: 'lc', mode: 1 }], false, false), null)
})

test('a rehearsal pad sends focus alone on right-click and Control-click', () => {
  const press = viewFunction('instrument.html', 'press', 'const cancelGestures')
  const classes = new Set(), listeners = {}, actions = []
  const node = { setPointerCapture() {}, classList: { contains: c => classes.has(c), add: c => classes.add(c), remove: c => classes.delete(c) },
    addEventListener(type, cb) { listeners[type] = cb } }
  press(node, v => actions.push(v), () => 100, () => actions.push('focus'), () => actions.push('cancel'))
  const dispatch = (type, options = {}) => listeners[type]({ button: 0, pointerId: 1, preventDefault() {}, ...options })
  for (const options of [{ button: 2 }, { ctrlKey: true }]) {
    dispatch('pointerdown', options); dispatch('contextmenu', options); dispatch('pointerup', options)
  }
  assert.deepEqual(actions, ['focus', 'focus'])
  dispatch('pointerdown'); dispatch('pointerup')
  assert.deepEqual(actions, ['focus', 'focus', 100, 0])
})

test('OSC: what the link sends reads back the same', () => {
  const m = decode(encode('/ce/cc', [{ i: 13 }, { f: 0.5 }, 'x']))
  assert.equal(m.address, '/ce/cc')
  assert.deepEqual(m.args, [13, 0.5, 'x'])
})

test('texture sliders address a specific pad and show actual pan and speed values', () => {
  const osc = decode(encode('/ce/act', actArgs({ kind: 'lkpad', args: [40, 8, 0.5] })))
  assert.deepEqual(osc.args, ['lkpad', 40, 8, 0.5])
  const route = decode(encode('/ce/act', actArgs({ kind: 'lforoute', args: [0, 1, 'shimmer', 'pan', 0.375, 1] })))
  assert.deepEqual(route.args, ['lforoute', 0, 1, 'shimmer', 'pan', 0.375, 1])
  const parameter = decode(encode('/ce/act', actArgs({ kind: 'param', args: ['wind.pan', 0.75] })))
  assert.deepEqual(parameter.args, ['param', 'wind.pan', 0.75])
  const text = viewFunction('index.html', 'textureValue', 'const lkEditHtml')
  const speed = { label: 'Speed', min: 0.04, max: 8, unit: 'Hz', scale: 'exp' }
  assert.equal(text(speed, 0), '0.04 Hz')
  assert.equal(text(speed, 0.5), '0.57 Hz')
  assert.equal(text(speed, 1), '8.00 Hz')
  const pan = { label: 'Pan', min: -100, max: 100, unit: 'pan' }
  assert.equal(text(pan, 0.5), 'Centre')
  assert.equal(text(pan, 0.75), '50% R')
})

test('SC log message: its kind, text and 16th become an event of the log', () => {
  assert.deepEqual(scLogEvent(['swap', '1:3 hats', 16]), { kind: 'swap', data: { text: '1:3 hats', k: 16 } })
})

test('load message: slots, bar-0 values, and button presses only when a script starts later', () => {
  assert.deepEqual(loadArgs('/t.track', null, { cc: [[13, 0.5]], lk: [[1, 2]] }),
    ['/t.track', 'cc', { i: 13 }, { f: 0.5 }, 'lk', { i: 1 }, { f: 1 }])
  assert.deepEqual(loadArgs('/t.track', { '1:4': 'x.stem' }, { press: [[44, 2], [37, 0]] }),
    ['/t.track', '{"1:4":"x.stem"}', 'cc', 'lk', 'press', { i: 44 }, { i: 2 }])
})

test('surface: page knobs, mutes and solos with the load as numbers; acts as OSC arguments', () => {
  assert.equal(pageCode('1:3 p2 k1'), 1321)
  assert.deepEqual(loadArgs('/t.track', null, { page: [['2:7 p3 k3', 0.5]], mute: ['1:3'] }),
    ['/t.track', 'cc', 'lk', 'page', { i: 2733 }, { f: 0.5 }, 'mute', { i: 13 }, { i: 1 }])
  assert.deepEqual(actArgs({ kind: 'reset', args: ['1:3', 2] }), ['reset', '1:3', { i: 2 }])
  assert.deepEqual(actArgs({ kind: 'key', args: ['page-up', 1] }), ['key', 'page-up', { i: 1 }])
  assert.deepEqual(actArgs({ kind: 'keybtn', args: [37, 127, 2] }), ['keybtn', { i: 37 }, { i: 127 }, { i: 2 }])
  assert.deepEqual(actArgs({ kind: 'control', args: ['keyboard'] }), ['control', 'keyboard'])
  assert.throws(() => actArgs({ kind: 'nope', args: [] }), /act 'nope'/)
})

test('track list: every SC track is a live track on engine sc', async () => {
  const { scan } = await import('./catalogue.mjs')
  const live = scan().filter(entry => entry.kind === 'live')
  const sc = live.filter(entry => entry.engine === 'sc')
  assert.ok(sc.length >= 4, 'at least the four ported tracks')
  for (const entry of sc) {
    assert.match(entry.path, entry.view === 'instrument' ? /\.instrument$/ : entry.stems ? /\.track$/ : /\.scd$/)
  }
  assert.equal(new Set(live.map(entry => entry.id)).size, live.length, 'ids are unique')
  assert.ok(sc.some(entry => entry.stems && entry.id === '090-stem-demo'), 'the stem demo track is listed')
  assert.ok(sc.some(entry => entry.view === 'instrument' && !entry.stems), 'an instrument is listed with its own view')
})

test('virtual Launchpad: a pad or round button as OSC arguments, its Programmer-mode number and value', () => {
  assert.deepEqual(lpArgs({ note: [81, 100] }), ['note', [{ i: 81 }, { i: 100 }]])
  assert.deepEqual(lpArgs({ note: [18, 0] }), ['note', [{ i: 18 }, { i: 0 }]], 'velocity 0 is the release')
  assert.deepEqual(lpArgs({ cc: [91, 300] }), ['cc', [{ i: 91 }, { i: 127 }]], 'values are clamped to 0-127')
  assert.deepEqual(lpArgs({ focus: [81, 127] }), ['focus', [{ i: 81 }, { i: 127 }]], 'a right-click: edit focus')
  assert.throws(() => lpArgs({ note: [5, 100] }), /lp:/)
  assert.deepEqual(lpArgs({ cancel: [23, 0] }), ['cancel', [{ i: 23 }, { i: 0 }]])
  assert.deepEqual(lpArgs({ cancel: [84, 0] }), ['cancel', [{ i: 84 }, { i: 0 }]])
  assert.throws(() => lpArgs({ cancel: [24, 127] }), /lp:/)
  assert.throws(() => lpArgs({ cancel: [28, 0] }), /lp:/)
  assert.throws(() => lpArgs({ cancel: [17, 0] }), /lp:/)
  assert.throws(() => lpArgs({}), /lp:/)
})

// an instrument's own view without SuperCollider: the page is served; a click on the virtual Launchpad reaches SC as
// the device's note (OSC /ce/lp); SC's lights (/ce/lp) reach open pages and a page that connects later
test('instrument: its view is served, a click reaches SC as the Launchpad note, the lights reach the page',
  { timeout: 30e3 }, async () => {
  const port = 8794, osc = 57175
  const server = spawn(process.execPath, [path.join(here, 'server.mjs'), String(port)],
    { env: { ...process.env, CE_SC_PORT: String(osc), CE_SC_SERVER_PORT: '57176', SCLANG: 'none' }, stdio: 'ignore' })
  const base = `http://localhost:${port}`
  const abort = new AbortController()
  const udp = (await import('dgram')).default.createSocket('udp4')
  const got = []
  udp.on('message', buf => got.push(decode(buf)))
  const until = async (test, ms = 5000) => {
    for (const end = Date.now() + ms; Date.now() < end; await new Promise(resolve => setTimeout(resolve, 50))) { const hit = test(); if (hit) return hit }
    return null
  }
  const listen = () => {
    const seen = []
    fetch(base + '/sc/events', { signal: abort.signal }).then(async response => {
      const decoder = new TextDecoder()
      let buffer = ''
      for await (const chunk of response.body) {
        buffer += decoder.decode(chunk, { stream: true })
        let at
        while ((at = buffer.indexOf('\n\n')) >= 0) {
          const data = buffer.slice(0, at).split('\n').find(line => line.startsWith('data: '))
          buffer = buffer.slice(at + 2)
          if (data) seen.push(JSON.parse(data.slice(6)))
        }
      }
    }).catch(() => {})
    return seen
  }
  try {
    for (let i = 0; i < 50; i++) {
      try { if ((await fetch(base + '/catalogue')).ok) break } catch {}
      await new Promise(resolve => setTimeout(resolve, 100))
    }
    const view = await fetch(base + '/sc/instrument')
    assert.equal(view.status, 200)
    assert.match(await view.text(), /Launchpad X/)
    const first = listen()
    // the fake SC says hello first, so the link learns where SC listens
    const lights = { name: 'i', columns: [{ name: 'low', variants: ['kick'] }], rows: [], top: [], lit: { 81: [5, 0] },
      shape: ['', 'shape'], texture: { couple: true, lfo: false, couplingDepth: 0.75, lfoDepth: 0.7, lfoRate: 0.5 } }
    await new Promise(resolve => udp.send(encode('/ce/lp', [JSON.stringify(lights)]), osc, '127.0.0.1', resolve))
    assert.deepEqual((await until(() => first.find(e => e.type === 'lp')))?.data, lights, 'the lights reach the open page')
    const later = listen()
    assert.deepEqual((await until(() => later.find(e => e.type === 'lp')))?.data, lights, 'and a page that connects later')
    const post = body => fetch(base + '/sc/lp', { method: 'POST', headers: { Origin: base }, body: JSON.stringify(body) })
    assert.equal((await post({ note: [81, 100] })).status, 204)
    assert.equal((await post({ note: [81, 0] })).status, 204)
    assert.equal((await post({ cc: [91, 127] })).status, 204)
    assert.equal((await post({ cancel: [23, 0] })).status, 204)
    const sent = await until(() => got.filter(m => m.address === '/ce/lp').length >= 4 && got.filter(m => m.address === '/ce/lp'))
    assert.deepEqual(sent?.map(m => m.args), [['note', 81, 100], ['note', 81, 0], ['cc', 91, 127], ['cancel', 23, 0]],
      'pad gestures and cancellations reach SC')
    assert.notEqual((await post({ note: [200, 1] })).status, 204, 'a number off the device is refused')
    const textureCc = await fetch(base + '/sc/cc', { method: 'POST', headers: { Origin: base }, body: '[[406,0.5]]' })
    assert.equal(textureCc.status, 204)
    assert.deepEqual((await until(() => got.find(m => m.address === '/ce/cc')))?.args, [406, 0.5],
      'the high-numbered virtual texture control reaches SuperCollider')
  } finally {
    udp.close()
    abort.abort()
    const exited = new Promise(resolve => server.once('exit', resolve))
    server.kill('SIGINT')
    await exited
  }
})

// the set view's data path without SuperCollider: OSC /ce/setsample (as sc/lib/ui.scd sends it every 10 s) → kept by
// the link → SSE setsample to open pages, and the whole history as one sethistory event to a page that connects later;
// a failed column (/ce/stemerror) is passed on too
test('set samples: passed on as they come, a new page gets the history; failed columns reach the page',
  { timeout: 30e3 }, async () => {
  const port = 8792, osc = 57171
  const server = spawn(process.execPath, [path.join(here, 'server.mjs'), String(port)],
    { env: { ...process.env, CE_SC_PORT: String(osc), CE_SC_SERVER_PORT: '57172', SCLANG: 'none' }, stdio: 'ignore' })
  const base = `http://localhost:${port}`
  const streams = []
  const listen = () => {
    const events = [], abort = new AbortController()
    streams.push(abort)
    fetch(base + '/sc/events', { signal: abort.signal }).then(async response => {
      const decoder = new TextDecoder()
      let buffer = ''
      for await (const chunk of response.body) {
        buffer += decoder.decode(chunk, { stream: true })
        let at
        while ((at = buffer.indexOf('\n\n')) >= 0) {
          const data = buffer.slice(0, at).split('\n').find(line => line.startsWith('data: '))
          buffer = buffer.slice(at + 2)
          if (data) events.push(JSON.parse(data.slice(6)))
        }
      }
    }).catch(() => {})
    return events
  }
  const until = async (test, ms = 5000) => {
    for (const end = Date.now() + ms; Date.now() < end; await new Promise(resolve => setTimeout(resolve, 50))) { const hit = test(); if (hit) return hit }
    return null
  }
  const udp = (await import('dgram')).default.createSocket('udp4')
  const sample = (energy, punch, tension) => new Promise(resolve =>
    udp.send(encode('/ce/setsample', [{ f: energy }, { f: punch }, { f: tension }, ...Array.from({ length: 64 }, (_, i) => ({ f: i / 63 }))]), osc, '127.0.0.1', resolve))
  try {
    for (let i = 0; i < 50; i++) {
      try { if ((await fetch(base + '/catalogue')).ok) break } catch {}
      await new Promise(resolve => setTimeout(resolve, 100))
    }
    const first = listen()
    assert.deepEqual((await until(() => first.find(e => e.type === 'sethistory')))?.data, [], 'a fresh server has no history')
    await sample(-20.5, 0.4, 0.25)
    await sample(-18, 1.7, -1)
    const live = await until(() => first.filter(e => e.type === 'setsample').length >= 2 && first.filter(e => e.type === 'setsample'))
    assert.ok(live, 'both samples reach the open page')
    assert.deepEqual(Object.keys(live[0].data).sort(), ['e', 'p', 's', 't', 'x'])
    assert.equal(live[0].data.e, -20.5)
    assert.equal(live[0].data.s.length, 64)
    assert.equal(live[1].data.p, 1, 'punch is clamped to 0..1')
    assert.equal(live[1].data.x, 0, 'tension is clamped to 0..1')
    const later = listen()
    const history = await until(() => later.find(e => e.type === 'sethistory'))
    assert.deepEqual(history?.data, live.map(e => e.data), 'a page that connects later gets the whole history')
    const failed = ['2:1', 'pump-chords-colour-2', "Message 'atBar' not understood."]
    await new Promise(resolve => udp.send(encode('/ce/stemerror', failed), osc, '127.0.0.1', resolve))
    const shown = await until(() => first.find(e => e.type === 'stemerror'))
    assert.deepEqual(shown?.data, failed, 'a failed column reaches the page')
  } finally {
    udp.close()
    for (const abort of streams) abort.abort()
    const exited = new Promise(resolve => server.once('exit', resolve))
    server.kill('SIGINT')
    await exited
  }
})

// pause and the state to keep, without SuperCollider: what SC reports (/ce/snapshot, /ce/paused, /ce/resumed, a load)
// reaches the pages as the host's paused and snapshot flags; an export without a state, or for another track, is refused
test('pause: the host says paused and that a state can be exported; a load takes both away', { timeout: 30e3 }, async () => {
  const port = 8793, osc = 57173
  const server = spawn(process.execPath, [path.join(here, 'server.mjs'), String(port)],
    { env: { ...process.env, CE_SC_PORT: String(osc), CE_SC_SERVER_PORT: '57174', SCLANG: 'none' }, stdio: 'ignore' })
  const base = `http://localhost:${port}`
  const abort = new AbortController()
  const hosts = []
  const udp = (await import('dgram')).default.createSocket('udp4')
  const tell = (address, ...args) => new Promise(resolve => udp.send(encode(address, args), osc, '127.0.0.1', resolve))
  const until = async test => {
    for (const end = Date.now() + 5000; Date.now() < end; await new Promise(resolve => setTimeout(resolve, 50))) if (test()) return true
    return false
  }
  const post = (route, body) => fetch(base + route, { method: 'POST', headers: { Origin: base }, body: JSON.stringify(body) })
  try {
    for (let i = 0; i < 50; i++) {
      try { if ((await fetch(base + '/catalogue')).ok) break } catch {}
      await new Promise(resolve => setTimeout(resolve, 100))
    }
    fetch(base + '/sc/events', { signal: abort.signal }).then(async response => {
      const decoder = new TextDecoder()
      for await (const chunk of response.body) for (const line of decoder.decode(chunk, { stream: true }).split('\n'))
        if (line.startsWith('data: ')) { const event = JSON.parse(line.slice(6)); if (event.type === 'host') hosts.push(event.data) }
    }).catch(() => {})
    const last = () => hosts.at(-1) ?? {}
    const state = JSON.stringify({ slots: { '1:1': 'a/b.stem' }, start: { cc: { 5: 0.5 } } })
    await tell('/ce/snapshot', state, { i: 1 })
    await tell('/ce/paused')
    assert.ok(await until(() => last().paused && last().snapshot && last().snapshotSame), 'paused, state = the loaded track')
    assert.equal((await post('/sc/export', { name: '009-house-9' })).status, 409, 'nothing to save while it matches')
    await tell('/ce/snapshot', state, { i: 0 })
    assert.ok(await until(() => last().snapshot && last().snapshotSame === false), 'a change while paused is reported')
    await tell('/ce/resumed')
    assert.ok(await until(() => last().paused === false && last().snapshot), 'resumed: the state stays until the next load')
    const refused = await post('/sc/export', { id: '009-house-2', name: '009-house-9' })
    assert.equal(refused.status, 409, 'the state belongs to no loaded track here')
    await tell('/ce/loaded', '009-house-2')
    assert.ok(await until(() => last().snapshot === false && last().paused === false), 'a load takes the state away')
    assert.equal((await post('/sc/export', { id: '009-house-2', name: '009-house-9' })).status, 409, 'nothing to export')
  } finally {
    udp.close()
    abort.abort()
    const exited = new Promise(resolve => server.once('exit', resolve))
    server.kill('SIGINT')
    await exited
  }
})

// the Faders setting without SuperCollider: a page's choice is kept by the server and reaches SC now (if it runs) and
// again whenever SC reports ready (a restart); an unknown behaviour is refused; Settings offers the same names
test('fader behaviour and knob menus: kept by the server, sent to SC on change and on every start', { timeout: 30e3 }, async () => {
  const { SETTINGS } = await import('./settings.mjs')
  assert.deepEqual(SETTINGS.find(setting => setting.id === 'faderMode').options, FADER_MODES)
  const senses = SETTINGS.find(setting => setting.id === 'menuSense')
  assert.deepEqual(senses.options.map(o => parseFloat(o) / 100), MENU_SENSES)
  assert.equal(parseFloat(senses.default) / 100, 1.3, 'the default steps 30 % faster than a plain knob range')
  const port = 8797, osc = 57191
  const server = spawn(process.execPath, [path.join(here, 'server.mjs'), String(port)],
    { env: { ...process.env, CE_SC_PORT: String(osc), CE_SC_SERVER_PORT: '57192', SCLANG: 'none' }, stdio: 'ignore' })
  const base = `http://localhost:${port}`
  const fakeSc = (await import('dgram')).default.createSocket('udp4')
  const got = []
  const senseGot = []
  const rigs = []
  const bassRoutes = []
  fakeSc.on('message', buf => { const m = decode(buf); if (m.address === '/ce/fadermode') got.push(m.args[0])
    if (m.address === '/ce/menusense') senseGot.push(m.args[0]); if (m.address === '/ce/drum-controller') rigs.push(m.args[0]); if (m.address === '/ce/bassmidi') bassRoutes.push(m.args) })
  await new Promise(resolve => fakeSc.bind(0, '127.0.0.1', resolve))
  const until = async (test, ms = 5000) => {
    for (const end = Date.now() + ms; Date.now() < end; await new Promise(resolve => setTimeout(resolve, 50))) if (test()) return true
    return false
  }
  const choose = mode => fetch(base + '/sc/fader-mode', { method: 'POST', body: JSON.stringify({ mode }) })
  const sense = x => fetch(base + '/sc/menu-sense', { method: 'POST', body: JSON.stringify({ sense: x }) })
  const rig = drums => fetch(base + '/sc/controller-rig', { method: 'POST', body: JSON.stringify({ drums }) })
  const bass = (output, channel) => fetch(base + '/sc/bass-midi', { method: 'POST', body: JSON.stringify({ output, channel }) })
  try {
    for (let i = 0; i < 50; i++) {
      try { if ((await fetch(base + '/catalogue')).ok) break } catch {}
      await new Promise(resolve => setTimeout(resolve, 100))
    }
    assert.equal((await rig('3102')).status, 204)
    assert.equal((await bass('551', 4)).status, 204)
    assert.equal((await bass('551', 17)).status, 400)
    assert.equal((await rig('unknown')).status, 400)
    assert.equal((await choose('jump')).status, 204, 'kept while SC is not running')
    assert.equal((await sense(1.6)).status, 204)
    assert.equal((await sense(5)).status, 400, 'an unknown sensitivity is refused')
    await new Promise(resolve => fakeSc.send(encode('/ce/ready', []), osc, '127.0.0.1', resolve))
    assert.ok(await until(() => rigs.includes('3102')), 'SC gets the saved controller setup on ready')
    assert.ok(await until(() => bassRoutes.some(([id, ch]) => id === '551' && ch === 3)))
    assert.equal((await bass('', 4)).status, 204)
    assert.ok(await until(() => bassRoutes.some(([id, ch]) => id === '' && ch === 3)))
    assert.equal((await rig('')).status, 204)
    assert.ok(await until(() => rigs.includes('')), 'the role can be cleared while SC is running')
    assert.ok(await until(() => got.includes('jump')), 'SC gets the setting when it is ready')
    assert.ok(await until(() => senseGot.some(x => Math.abs(x - 1.6) < 1e-4)), 'SC gets the knob menus setting when it is ready')
    assert.equal((await choose('pickup')).status, 204)
    assert.ok(await until(() => got.at(-1) === 'pickup'), 'a change reaches a running SC')
    assert.equal((await choose('nope')).status, 400, 'an unknown behaviour is refused')
  } finally {
    fakeSc.close()
    const exited = new Promise(resolve => server.once('exit', resolve))
    server.kill('SIGINT')
    await exited
  }
})

test('audience mic: the level is kept and sent on every start, inputs and mic from SC', { timeout: 30e3 }, async () => {
  const port = 8798, osc = 57193
  const server = spawn(process.execPath, [path.join(here, 'server.mjs'), String(port)],
    { env: { ...process.env, CE_SC_PORT: String(osc), CE_SC_SERVER_PORT: '57194', SCLANG: 'none' }, stdio: 'ignore' })
  const base = `http://localhost:${port}`
  const fakeSc = (await import('dgram')).default.createSocket('udp4')
  const gains = [], mics = []
  const reply = (address, args) => fakeSc.send(encode(address, args), osc, '127.0.0.1')
  fakeSc.on('message', buf => {
    const m = decode(buf)
    if (m.address === '/ce/micgain') gains.push(m.args[0])
    if (m.address === '/ce/inputs') reply('/ce/inputs', ['', 'MacBook Air Microphone', 'Scarlett 2i2'])
    if (m.address === '/ce/mic') {
      mics.push(m.args[0])
      if (m.args[0] === 'Gone') reply('/ce/micError', ['Gone', 'cannot open this input'])
      else reply('/ce/mic', [m.args[0]])
    }
  })
  await new Promise(resolve => fakeSc.bind(0, '127.0.0.1', resolve))
  const until = async (test, ms = 5000) => {
    for (const end = Date.now() + ms; Date.now() < end; await new Promise(resolve => setTimeout(resolve, 50))) if (await test()) return true
    return false
  }
  const post = (route, body) => fetch(`${base}/sc/${route}`, { method: 'POST', body: JSON.stringify(body) })
  try {
    for (let i = 0; i < 50; i++) {
      try { if ((await fetch(base + '/catalogue')).ok) break } catch {}
      await new Promise(resolve => setTimeout(resolve, 100))
    }
    assert.equal((await post('mic-gain', { db: -3 })).status, 204, 'kept while SC is not running')
    assert.equal((await post('mic-gain', { db: 6 })).status, 400, 'a level out of range is refused')
    await new Promise(resolve => fakeSc.send(encode('/ce/ready', []), osc, '127.0.0.1', resolve))
    assert.ok(await until(() => gains.some(db => Math.abs(db + 3) < 1e-4)), 'SC gets the level when it is ready')
    assert.deepEqual(await (await fetch(base + '/sc/inputs')).json(),
      { current: '', inputs: ['MacBook Air Microphone', 'Scarlett 2i2'] })
    const chosen = await post('mic', { name: 'Scarlett 2i2' })
    assert.deepEqual([chosen.status, await chosen.json()], [200, { mic: 'Scarlett 2i2' }])
    const failed = await post('mic', { name: 'Gone' })
    assert.equal(failed.status, 500)
    assert.match((await failed.json()).error, /cannot open this input/)
    assert.deepEqual(mics, ['Scarlett 2i2', 'Gone'])
    const foreign = await fetch(base + '/sc/mic', { method: 'POST', headers: { Origin: 'http://example.test' }, body: '{}' })
    assert.equal(foreign.status, 403, 'only own pages choose the mic')
  } finally {
    fakeSc.close()
    const exited = new Promise(resolve => server.once('exit', resolve))
    server.kill('SIGINT')
    await exited
  }
})

// a few ports away from a player that may be running (8766, 57131, 57140)
const PORT = +(process.env.CE_TEST_HTTP ?? 8790), OSC = +(process.env.CE_TEST_OSC ?? 57151), SERVER = +(process.env.CE_TEST_SERVER ?? 57152)
const engineProcesses = () => {
  try {
    return execFileSync('ps', ['-axo', 'pid,command'], { encoding: 'utf8' }).split('\n')
      .filter(line => line.includes('sc/engine.scd') && line.includes(String(OSC)) || line.includes(`scsynth -u ${SERVER}`))
  } catch { return [] }
}

test('SuperCollider in the player: start, play, click, switch, stop, quit', { skip: findSclang() ? false : 'sclang not installed', timeout: 180e3 }, async () => {
  const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'sc-link-recordings-'))
  const server = spawn(process.execPath, [path.join(here, 'server.mjs'), String(PORT)],
    { env: { ...process.env, CE_SC_PORT: String(OSC), CE_SC_SERVER_PORT: String(SERVER), CE_SC_MUTE: '1', RECORDINGS_DIR: folder }, stdio: 'ignore' })
  const base = `http://localhost:${PORT}`
  const post = (route, body) => fetch(base + '/sc/' + route, { method: 'POST', headers: { Origin: base },
    body: JSON.stringify(body ?? {}) })
  const events = []
  const abort = new AbortController()
  try {
    for (let i = 0; i < 50; i++) {
      try { if ((await fetch(base + '/catalogue')).ok) break } catch {}
      await new Promise(resolve => setTimeout(resolve, 100))
    }
    // the page's view of SC: every event in order
    fetch(base + '/sc/events', { signal: abort.signal }).then(async response => {
      const decoder = new TextDecoder()
      let buffer = ''
      for await (const chunk of response.body) {
        buffer += decoder.decode(chunk, { stream: true })
        let at
        while ((at = buffer.indexOf('\n\n')) >= 0) {
          const block = buffer.slice(0, at)
          buffer = buffer.slice(at + 2)
          const data = block.split('\n').find(line => line.startsWith('data: '))
          if (data) events.push(JSON.parse(data.slice(6)))
        }
      }
    }).catch(() => {})
    const since = () => events.length
    const waitFor = async (test, from, ms = 15000) => {
      const end = Date.now() + ms
      while (Date.now() < end) {
        const hit = events.slice(from).find(test)
        if (hit) return hit
        await new Promise(resolve => setTimeout(resolve, 100))
      }
      return null
    }
    const bars = from => events.slice(from).filter(e => e.type === 'beat').map(e => e.data.bar + e.data.beat / 4)

    let mark = since()
    let response = await post('load', { id: '009-house' })
    assert.equal(response.status, 200, await response.clone().text())
    assert.deepEqual(await response.json(), { track: '009-house' })
    assert.equal((await waitFor(e => e.type === 'layout', mark))?.data.bpm, 124, 'the LC view gets the track')
    assert.ok(await waitFor(e => e.type === 'beat' && e.data.bar >= 1, mark), 'bars count from the load')
    assert.equal(bars(mark)[0], 0, 'the first bar is bar 0')
    // the master output's spectrum (sc/lib/ui.scd): 48 bands 0..1, several frames a second
    const spectrum = await waitFor(e => e.type === 'spectrum', mark)
    assert.equal(spectrum?.data.length, 48, 'the spectrum arrives with 48 bands')
    assert.ok(spectrum.data.every(v => v >= 0 && v <= 1), 'bands are 0..1')
    // the set view's sample (sc/lib/ui.scd uiSetFrame), every 10 s: energy in dB, punch, tension, 64 bands
    const setsample = await waitFor(e => e.type === 'setsample', mark, 25000)
    assert.ok(setsample, 'a set sample arrives within 10 s of the load')
    assert.equal(setsample.data.s.length, 64)
    assert.ok(setsample.data.e >= -70 && setsample.data.e <= 10, 'energy in dB')

    // a click in the LC view (the same as a MIDI message) reaches the track and comes back as its state
    mark = since()
    assert.equal((await post('cc', [[13, 0.5]])).status, 204)
    assert.ok(await waitFor(e => e.type === 'cc' && Math.abs(e.data['13'] - 0.5) < 1e-3, mark), 'the click arrives')

    // switching: the other track, bars from 0 again
    mark = since()
    response = await post('load', { id: '008-groove-techno' })
    assert.equal(response.status, 200, await response.clone().text())
    assert.equal((await waitFor(e => e.type === 'layout', mark))?.data.bpm, 140)
    assert.ok(await waitFor(e => e.type === 'beat', mark), 'the new track plays')
    assert.equal(bars(mark)[0], 0, 'a switch starts at bar 0')
    assert.ok(await waitFor(e => e.type === 'spectrum', mark), 'the spectrum comes back after a switch (all nodes were freed)')

    // recording: SC writes the master to recordings/<track>/ (a temporary folder here); a valid WAV and a matching sidecar
    // (loose: the length and the header, not the loudness)
    const rec = (route, body) => fetch(`${base}/recording/${route}`, { method: 'POST', headers: { Origin: base },
      body: JSON.stringify(body ?? {}) })
    mark = since()
    response = await rec('008-groove-techno', { engine: 'sc', source: 'human', startCycle: 0, cps: 140 / 240 })
    assert.equal(response.status, 201, await response.clone().text())
    const { name } = await response.json()
    assert.match(name, /^\d{4}-\d\d-\d\d-\d{6}-human$/)
    const level = await waitFor(e => e.type === 'level', mark)
    assert.ok(level && level.data >= 0 && level.data <= 1, 'the meter gets a peak from SC')
    assert.equal((await rec('009-house', { engine: 'sc', source: 'human' })).status, 409, 'one recording at a time')
    await new Promise(resolve => setTimeout(resolve, 2000))
    response = await rec(`008-groove-techno/${name}/finish`, { endedBy: 'stop' })
    const meta = await response.json()
    assert.equal(response.status, 200)
    assert.equal(meta.engine, 'sc')
    assert.equal(meta.endedBy, 'stop')
    assert.equal(meta.mic, null, 'no audience mic: no mic file')
    assert.ok(meta.sampleRate >= 8000 && meta.seconds > 1 && meta.seconds < 6, `length ${meta.seconds} s`)
    const file = path.join(folder, '008-groove-techno', name)
    const wav = fs.readFileSync(file + '.wav')
    assert.equal(wav.toString('ascii', 0, 4), 'RIFF')
    assert.equal(wav.readUInt16LE(22), 2, 'stereo')
    assert.ok(Math.abs(wav.readUInt32LE(24) - meta.sampleRate) / meta.sampleRate < 0.001, 'the sidecar rate matches the file')
    assert.equal(wav.readUInt16LE(34), 16)
    assert.ok(Math.abs((wav.length - 44) / 4 / meta.sampleRate - meta.seconds) < 0.01, 'the sidecar length matches the file')
    assert.deepEqual(JSON.parse(fs.readFileSync(file + '.json', 'utf8')), meta, 'the sidecar file matches')
    assert.equal((await rec(`008-groove-techno/${name}/finish`)).status, 200, 'a second finish answers the same sidecar')
    // a track load ends a recording (the nodes are freed): the file is closed and the sidecar written
    response = await rec('008-groove-techno', { engine: 'sc', source: 'human' })
    const second = (await response.json()).name
    await new Promise(resolve => setTimeout(resolve, 1000))
    assert.equal((await post('load', { id: '009-house' })).status, 200)
    await new Promise(resolve => setTimeout(resolve, 500))
    const cut = JSON.parse(fs.readFileSync(path.join(folder, '008-groove-techno', second + '.json'), 'utf8'))
    assert.ok(cut.endedBy === 'stop' && cut.seconds > 0, 'a load leaves a finished sidecar')
    // the sidecar rounds seconds to 3 decimals
    assert.ok(Math.abs(fs.readFileSync(path.join(folder, '008-groove-techno', second + '.wav')).readUInt32LE(40) / 4 / cut.sampleRate - cut.seconds) < 0.001, 'the WAV length matches the sidecar')
    // a stem track: its @ctl texts come from its stems
    mark = since()
    response = await post('load', { id: '090-stem-demo' })
    assert.equal(response.status, 200, await response.clone().text())
    const layout = await waitFor(e => e.type === 'layout', mark)
    assert.equal(layout?.data.tags['16:4.k3'], 'Length | short ↔ long.', 'the stem track shows its stems')
    assert.ok(await waitFor(e => e.type === 'beat', mark), 'the stem track plays')

    // stem swap (stem-swap.mjs): kick version 2 fits the kick's strip (from the next bar); the FM bass needs another
    // strip (the track loads again with it); Revert plays the file's stems; the track file never changes
    const demoFile = path.join(here, '..', '..', 'sc', 'tracks', '090-stem-demo', '090-stem-demo.track')
    const demoText = fs.readFileSync(demoFile, 'utf8')
    const swap = (route, body) => fetch(base + route, { method: 'POST', headers: { Origin: base }, body: JSON.stringify(body) })
      .then(async r => ({ status: r.status, body: await r.json() }))
    const kick2 = 'kick909/kick909-brightness-space-punch-pattern-drop-out-2.stem'
    const bassFm = 'bassFM/bass-fm-brightness-space-sound-pattern-octave.stem'
    let swapped = await swap('/swap', { track: '090-stem-demo', slot: '1:1', stem: kick2 })
    assert.equal(swapped.status, 200, JSON.stringify(swapped.body))
    assert.equal(swapped.body.mode, 'next-bar')
    mark = since()
    swapped = await swap('/swap', { track: '090-stem-demo', slot: '1:4', stem: bassFm })
    assert.equal(swapped.status, 200, JSON.stringify(swapped.body))
    assert.equal(swapped.body.mode, 'reload')
    assert.ok(await waitFor(e => e.type === 'layout' && e.data.tags['16:4.k3'] === 'Sound | FM → M1 organ → analog.',
      mark), 'the reload plays the FM bass')
    const state = await (await fetch(base + '/swap?track=090-stem-demo')).json()
    assert.deepEqual([state.slots['1:1'].stem, state.slots['1:4'].stem], [kick2, bassFm])
    swapped = await swap('/swap/revert', { track: '090-stem-demo' })
    assert.equal(swapped.status, 200, JSON.stringify(swapped.body))
    assert.deepEqual(swapped.body.slots, JSON.parse(demoText).slots)
    assert.equal(fs.readFileSync(demoFile, 'utf8'), demoText, 'the track file is unchanged')

    // the audio output: SC lists its outputs; while a track plays it cannot change
    const listed = await (await fetch(base + '/sc/devices')).json()
    assert.equal(typeof listed.current, 'string')
    assert.ok(Array.isArray(listed.outputs), 'SC lists its outputs')
    assert.equal((await fetch(base + '/sc/device', { method: 'POST', headers: { Origin: 'http://example.test' }, body: '{}' })).status, 403, 'only own pages switch the output')
    assert.equal((await post('device', { name: listed.current })).status, 409, 'no switch while a track plays')

    // stop: no more bars
    assert.equal((await post('stop')).status, 200)
    await new Promise(resolve => setTimeout(resolve, 1500))
    mark = since()
    await new Promise(resolve => setTimeout(resolve, 1500))
    assert.equal(bars(mark).length, 0, 'nothing plays after Stop')

    // stopped: the output can change (SC restarts its sound server) and a track plays on it
    response = await post('device', { name: listed.current })
    assert.equal(response.status, 200, await response.clone().text())
    assert.deepEqual(await response.json(), { device: listed.current })
    mark = since()
    assert.equal((await post('load', { id: '009-house' })).status, 200, 'a track plays on the new output')
    assert.ok(await waitFor(e => e.type === 'spectrum', mark), 'the spectrum comes back on the new output')
    mark = since()
    assert.equal((await post('stop')).status, 200)
    assert.ok(await waitFor(e => e.type === 'host' && e.data.track === null, mark), 'SC confirms the stop')

    // an output that cannot be opened: nothing else reaches SC meanwhile, then the one before plays again
    mark = since()
    const switching = post('device', { name: 'No Such Output' })
    assert.ok(await waitFor(e => e.type === 'host' && e.data.switching, mark), 'the change has begun')
    assert.equal((await post('load', { id: '009-house' })).status, 409, 'no load while the output changes')
    response = await switching
    assert.equal(response.status, 500)
    assert.match((await response.json()).error, /cannot open this output/)
    mark = since()
    assert.equal((await post('load', { id: '009-house' })).status, 200, 'a track plays on the output before')
    assert.ok(await waitFor(e => e.type === 'spectrum', mark), 'the spectrum comes back after a failed change')
    assert.equal((await post('stop')).status, 200)

    // an unknown track is an error, not a hang
    response = await post('load', { id: 'no-such-track' })
    assert.equal(response.status, 500)
  } finally {
    fs.rmSync(folder, { recursive: true, force: true })
    abort.abort()
    const exited = new Promise(resolve => server.once('exit', resolve))
    server.kill('SIGINT')
    await exited
    await new Promise(resolve => setTimeout(resolve, 1500))
  }
  assert.deepEqual(engineProcesses(), [], 'no sclang or scsynth left behind')
})

test('sc-link: an engine a killed player left behind (orphaned sclang on this OSC port, its scsynth, an orphaned engine scsynth) is named; living ones are not', () => {
  const app = '/Applications/SuperCollider.app/Contents'
  const ps = [
    `  57844     1 ${app}/MacOS/sclang /repo/sc/engine.scd 57131 57141`,
    `  57846 57844 ${app}/Resources/scsynth -u 57141 -a 1022`,
    `  27120     1 ${app}/Resources/scsynth -u 57140 -a 1022`,
    `  81147 81075 ${app}/MacOS/sclang /repo/sc/engine.scd 57131 57142`,
    `  81149 81147 ${app}/Resources/scsynth -u 57142 -a 1022`,
    `    900     1 ${app}/MacOS/sclang /other/sc/engine.scd 57132 57143`,
    `    901     1 ${app}/Resources/scsynth -u 57110 -a 1024`,
    `    902   500 ${app}/MacOS/sclang`].join('\n')
  assert.deepEqual(staleEngines(ps, 57131), [57844, 57846, 27120])
  assert.deepEqual(staleEngines(ps, 57132), [900, 27120])
  assert.deepEqual(staleEngines('', 57131), [])
})
