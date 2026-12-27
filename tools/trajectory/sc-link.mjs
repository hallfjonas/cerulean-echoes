// The player's link to SuperCollider: starts `sclang sc/engine.scd` when an SC track is first loaded, talks OSC with
// it (UDP 57131, the messages of sc/lib/ui.scd and sc/engine.scd; 57130 stays free for the LC view bridge of
// sc/live.scd, so both can run) and passes its state to the pages over
// Server-Sent Events. Takes over the job of sc/ui/bridge.mjs inside the player's server (one process, one port).
// The controllers never go through here: MIDI goes straight to SC, so a crash of Node or the browser stops neither
// the music nor the controllers.
//   GET  /sc/         the LC view of the SC track (sc/ui/index.html), shown in the player's MIDI panel
//   GET  /sc/instrument  the view of an instrument (sc/ui/instrument.html: its columns on a virtual Launchpad X)
//   GET  /sc/events   live state: layout, ccs, cc, state, beat, midi, lk, lkcc, lknote, pages, page, surface,
//                     act, spectrum (48 bands 0..1), plus host
//                     ({ running, ready, track, error }); for the set view: sethistory (every set sample of this server
//                     session, sent once on connect) and setsample (each new one, every 10 s; see setSample below)
//                     and notes: [[stem, instrument, Hz, pan, level, seconds, room], …] per 25 ms (the sounding notes, for the visuals)
//                     and stemerror: [slot, stem, error] when a column's code fails and the column goes quiet
//                     and lp: { name, columns, rows, top, lit: { number: [colour, channel] } } an instrument's Launchpad
//   POST /sc/cc       [[cc, value], …] a click in the LC view, the same as a MIDI message   (own pages only)
//   POST /sc/lk       { cc: [[num, value]] } or { note: [note, velocity, chan] }             (own pages only)
//   POST /sc/lp       { note: [number, velocity] } or { cc: [number, value] }: the virtual Launchpad X, the numbers and
//                     values of its Programmer mode (velocity 0 = released; sc/lib/launchpad-x.scd)  (own pages only)
//   POST /sc/load     { id, cc?, lk?, press?, page?, mute?, solo? } start the track (SC is started first if needed)
//                     → { track } (own pages only); cc / lk: [[number, value]], page: [[id, value]], mute / solo:
//                     [slot] set before the first note (an auto-perform script's bar 0), press: [[cc, count]] buttons
//                     pressed that many times before it (a script started at a later bar)
//   (recording: recording.mjs asks `record.start(path)` / `record.stop()` of this link: OSC /ce/record start|stop, the
//   answers /ce/recording, /ce/recorded, /ce/recerror; `record.onEnd(fn)` is told when SC closed the WAV, also when a
//   load or SC ending did it; the master's peak comes as SSE `level`, 0..1, 10 times a second)
//   POST /sc/act      { kind, args } or a list: a page knob, mute, solo, reset or swap as the LC surface does it
//                     (knob ['1:3 p2 k1', v], mute ['1:3'], solo ['1:3'], reset ['1:3', page], swap ['1:3', stem]) (own pages only)
//   POST /sc/hello    SC sends its full state again (own pages only)
//   POST /sc/stop     stop what plays; the next load starts the track as its file has it (SC keeps running) (own pages only)
//   POST /sc/pause    the patterns stop where they are, the controls stay live; host.paused is true, host.snapshot says SC
//                     reported the state, host.snapshotSame that it is the one the track loaded with
//   POST /sc/resume   go on from there at the next beat
//   POST /sc/export   { id, name, overwrite? } the state SC reported while paused (host.snapshot) as a new
//                     stem track (track-export.mjs) → { name, replaced }; an existing name needs overwrite: true
//   GET  /sc/devices  the audio outputs → { current, outputs } ('' = the system default; SC is started first if needed)
//   POST /sc/device   { name } play through that output ('' = the system default): SC restarts its sound server on it;
//                     409 while a track plays (stop it first) → { device } (own pages only); host.device tells every
//                     page which output is in use
//   GET  /sc/inputs   the audio inputs → { current, inputs } (current = the audience mic, '' = none; SC is started
//                     first if needed)
//   POST /sc/mic      { name } the audience mic: that input ('' = none) is recorded into its own file next to the music
//                     (<name>.mic.wav), never played; SC restarts its sound server, 409 while a track plays → { mic }
//                     (own pages only)
//   POST /sc/mic-gain { db } the audience mic's level in its file (-60..0 dB), at once; kept and sent on every SC
//                     start; host.mic and host.micGain tell every page; SSE miclevel (0..1, 10 a second) while a mic
//                     is on
// load(id, slots) also takes a stem track's slots in place of its file's ({ '1:4': stem }); swap(slot, stem) puts a stem
// on a slot of the stem track that plays → { live: true } (from the next bar) or { live: false, reason } (load it
// instead). onLoaded(id, slots) is called after every load SC answers.
// SC → here: /ce/save <json> (the Save button of a Sample Designer project) calls onSave(values).
// events (event-log.mjs): SC's start, end, answers, errors, timeouts, MIDI device changes and job-less button presses
// go to events.log('sc', kind, data).
import { spawn, execFileSync } from 'child_process'
import dgram from 'dgram'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { encode, decode } from './osc.mjs'
import { exportTrack } from './track-export.mjs'
import { MIC_GAIN_RANGE, MIC_GAIN_DEFAULT } from './mic-gain.mjs'

// SC's own events (/ce/log kind text k) as an event of the log: { text, k }
export const scLogEvent = ([kind, text, k]) => ({ kind: String(kind), data: { text: String(text), k } })

export const OSC_PORT = Number(process.env.CE_SC_PORT ?? 57131)
// CE_SC_PORT / CE_SC_SERVER_PORT pin the ports (taken = error); without them the link takes the first free pair from
// 57131 / 57140 up, so several player servers (worktrees, sessions) run side by side
const PORTS_PINNED = process.env.CE_SC_PORT !== undefined || process.env.CE_SC_SERVER_PORT !== undefined
const PORT_TRIES = 40
const portFree = (port, address) => new Promise(resolve => {
  const probe = dgram.createSocket('udp4')
  probe.once('error', () => resolve(false))
  probe.bind(port, address, () => probe.close(() => resolve(true)))
})
export const firstFreePort = async (from, skip = []) => {
  for (let port = from; port < from + PORT_TRIES; port++)
    if (!skip.includes(port) && await portFree(port, '127.0.0.1') && await portFree(port, '0.0.0.0')) return port
  throw new Error(`no free UDP port from ${from} to ${from + PORT_TRIES - 1}`)
}
// SC's own sound server (not the IDE's 57110, so the player and an IDE session can run side by side)
export const SERVER_PORT = Number(process.env.CE_SC_SERVER_PORT ?? 57140)
// Engines a player left behind when it was killed (sclang and scsynth orphaned to launchd, ppid 1): an old sclang still
// sends to the player's port, holds the Launch Controls and gets the loads meant for the new one, so a load hangs. From
// `ps -axo pid=,ppid=,command=`: every orphaned sclang running an engine.scd for this OSC port, the scsynth it started,
// and every orphaned scsynth on an engine server port (from SERVER_PORT). An IDE's or a running player's processes
// have a living parent and are never named.
export const staleEngines = (psText, oscPort) => {
  const procs = psText.split('\n').map(line => line.trim().match(/^(\d+)\s+(\d+)\s+(.*)$/)).filter(Boolean)
    .map(([, pid, ppid, command]) => ({ pid: Number(pid), ppid: Number(ppid), command }))
  const engines = procs.filter(p => p.ppid === 1 && /\bsclang\b/.test(p.command)
    && new RegExp(`/sc/engine\\.scd ${oscPort}(\\s|$)`).test(p.command)).map(p => p.pid)
  const serverPort = p => Number(p.command.match(/\s-u (\d+)/)?.[1])
  const servers = procs.filter(p => /\bscsynth\b/.test(p.command) && (engines.includes(p.ppid)
    || (p.ppid === 1 && serverPort(p) >= SERVER_PORT && serverPort(p) < SERVER_PORT + PORT_TRIES))).map(p => p.pid)
  return [...engines, ...servers]
}
const stopStaleEngines = (oscPort, events) => {
  let pids = []
  try { pids = staleEngines(execFileSync('ps', ['-axo', 'pid=,ppid=,command='], { encoding: 'utf8' }), oscPort) } catch { return }
  for (const pid of pids) try { process.kill(pid, 'SIGTERM') } catch {}
  if (pids.length) events.log('sc', 'stale', { pids })
  return pids.length
}
const BOOT_TIMEOUT = 60e3, LOAD_TIMEOUT = 60e3
// an output change in sc/engine.scd: up to 5 s to quit, then three boots of up to 10 s (the output, the one before,
// the system default)
const SWITCH_TIMEOUT = 45e3

// sclang: SCLANG in the environment (a path that does not exist, e.g. SCLANG=none, means none), else the macOS app,
// else sclang on the PATH
export const findSclang = () => {
  if (process.env.SCLANG) return fs.existsSync(process.env.SCLANG) ? process.env.SCLANG : null
  const app = '/Applications/SuperCollider.app/Contents/MacOS/sclang'
  if (fs.existsSync(app)) return app
  try { return execFileSync('which', ['sclang'], { encoding: 'utf8' }).trim() || null } catch { return null }
}

const readBody = request => new Promise((resolve, reject) => {
  let body = ''
  request.on('data', chunk => { body += chunk })
  request.on('end', () => resolve(body))
  request.on('error', reject)
})
const clamp01 = v => Math.min(1, Math.max(0, +v))

// The arguments of /ce/load: <file> [slots JSON] cc <n> <v> … lk <n> <v> … [press <cc> <count> …]; slots (a stem
// track): { "1:4": stem ref, … }; init: { cc, lk } as [[number, value]] (an auto-perform script's bar 0), press as
// [[cc, count]] (sent only when there are presses, so a load without them is as it always was)
export const loadArgs = (file, slots, init = {}) => {
  const values = kind => (init[kind] ?? []).flatMap(([n, v]) => [{ i: n | 0 }, { f: clamp01(v) }])
  const presses = (init.press ?? []).filter(([, count]) => count > 0)
    .flatMap(([cc, count]) => [{ i: cc | 0 }, { i: count | 0 }])
  const pages = (init.page ?? []).flatMap(([id, v]) => [{ i: pageCode(id) }, { f: clamp01(v) }])
  const slotList = kind => (init[kind] ?? []).flatMap(slot => [{ i: slotCode(slot) }, { i: 1 }])
  return [file, ...slots ? [JSON.stringify(slots)] : [], 'cc', ...values('cc'), 'lk', ...values('lk'),
    ...presses.length ? ['press', ...presses] : [], ...pages.length ? ['page', ...pages] : [],
    ...['mute', 'solo'].flatMap(kind => init[kind]?.length ? [kind, ...slotList(kind)] : [])]
}
// a slot ('1:3') and a page knob ('1:3 p2 k1') as numbers for /ce/load: 13 and 1321
export const slotCode = slot => Number(slot[0]) * 10 + Number(slot[2])
export const pageCode = id => {
  const [, slot, page, knob] = /^([12]:[1-7]) p([23]) k([1-3])$/.exec(id) ?? []
  if (!slot) throw new Error(`page knob '${id}': '<slot> p<page> k<knob>', e.g. '1:3 p2 k1'`)
  return slotCode(slot) * 100 + Number(page) * 10 + Number(knob)
}
// the player's Faders setting (settings.mjs), as SC names it (sc/lib/controls.scd, faderModes)
export const FADER_MODES = ['jump', 'pickup']
// the player's Knob menus setting (settings.mjs): how fast a knob steps through choices (sc/lib/controls.scd, menuSense)
export const MENU_SENSES = [1, 1.3, 1.6, 2]
// /sc/act body { kind, args } as OSC arguments: knob id value, mute slot, solo slot, reset slot page, swap slot stem;
// the computer keyboard (sc/lib/lcxl3-keyboard.scd): key name down, keybtn number value mode, control lc|keyboard;
// the Launchkey knobs' target (Shift + pad, sc/lib/controls.scd): lktarget note. Texture edit: lkpad note knob value.
export const actArgs = ({ kind, args = [] }) => {
  const shapes = { knob: ['s', 'f'], mute: ['s'], solo: ['s'], reset: ['s', 'i'], swap: ['s', 's'], key: ['s', 'i'],
    keybtn: ['i', 'i', 'i'], control: ['s'], lktarget: ['i'], lkpad: ['i', 'i', 'f'], param: ['s', 'f'], lforoute: ['i', 'i', 's', 's', 'f', 'i'] }
  const shape = shapes[kind]
  if (!shape || args.length !== shape.length) throw new Error(`act '${kind}': ${Object.keys(shapes).join(', ')}`)
  return [kind, ...args.map((a, i) => shape[i] === 's' ? String(a) : shape[i] === 'i' ? { i: a | 0 } : { f: clamp01(a) })]
}
// /sc/lp body as OSC arguments: a pad (note) or round button (cc) of the virtual Launchpad X by its Programmer-mode
// number (pads 11-88, buttons 19-99) and its velocity / value 0-127 (sc/lib/launchpad-x.scd)
export const lpArgs = body => {
  // focus: the virtual Launchpad's right-click on a pad (edit focus), [note, 127]
  // cancel: clear a held edit or Freeze gesture without performing a tap, [note, 0]
  const kind = ['note', 'cc', 'focus', 'cancel'].find(key => body?.[key])
  const [num, value] = (kind && body[kind]) ?? []
  if (!kind || !Number.isInteger(num) || num < 11 || num > 99 || !Number.isFinite(value)
      || (kind === 'cancel' && (num < 21 || num > 87 || num % 10 < 1 || num % 10 > 7 || value !== 0))) {
    throw new Error('lp: { note: [11-88, 0-127] }, { cc: [19-99, 0-127] }, { focus: [11-88, 127] } or { cancel: [pad in rows 1–7, columns 1–7, 0] }')
  }
  return [kind, [{ i: num }, { i: Math.max(0, Math.min(127, Math.round(value))) }]]
}
const round = (v, digits) => Math.round(v * 10 ** digits) / 10 ** digits
// a set sample from SC's /ce/setsample (sc/lib/ui.scd uiSetFrame) as the pages get it: t = when it came (ms since
// 1970), e = energy in dB (loudness power, floor -70), p = punch 0..1, x = tension 0..1, s = 64 bands 0..1 (20 Hz-20 kHz)
export const setSample = (args, t = Date.now()) => ({ t, e: round(+args[0], 2), p: round(clamp01(args[1]), 3),
  x: round(clamp01(args[2]), 3), s: args.slice(3, 67).map(v => round(clamp01(v), 3)) })

// a fast sample from /ce/setfast (every second): t (ms since 1970), e = energy in dB, g = 12 band groups 0..1
export const setFastSample = (args, t = Date.now()) => ({ t, e: round(+args[0], 2), g: args.slice(1, 13).map(v => round(clamp01(v), 3)) })
export const FAST_KEEP = 3 * 3600   // fast samples kept: 3 hours
// the OSC messages from SC that go to the event log, by the event's kind (their arguments as args)
const LOGGED = { '/ce/ready': 'ready', '/ce/loaded': 'loaded', '/ce/stopped': 'stopped', '/ce/error': 'error',
  '/ce/stemerror': 'stemerror', '/ce/recording': 'recording', '/ce/recerror': 'recerror', '/ce/recorded': 'recorded',
  '/ce/swapped': 'swapped', '/ce/swapReload': 'swap-reload', '/ce/swapError': 'swap-error', '/ce/press': 'press' }

export const createScLink = ({ repo, resolveTrack, onSave = null, sclang = findSclang(), log = console.log,
  onLoaded = () => {}, events = { log() {} } }) => {
  const engineFile = path.join(repo, 'sc', 'engine.scd')
  const viewFile = path.join(repo, 'sc', 'ui', 'index.html')
  const instrumentFile = path.join(repo, 'sc', 'ui', 'instrument.html')
  let oscPort = OSC_PORT, serverPort = SERVER_PORT
  let logFile = path.join(os.tmpdir(), `cerulean-sc-engine-${oscPort}.log`)
  let sc = { address: '127.0.0.1', port: 57120 }   // learnt from SC's first message
  let child = null, bound = false, bindError = null
  const state = { layout: null, ccs: null, state: null, beat: null, midi: null, lk: null, lkpadedit: null, params: null, pages: null, surface: null, lp: null }
  const host = { running: false, ready: false, track: null, paused: false, snapshot: false, snapshotSame: false, error: null, device: process.env.CE_SC_OUT_DEVICE ?? '', switching: false,
    mic: '', micGain: MIC_GAIN_DEFAULT }
  let lastMidi = null
  // the state SC reported on the last pause or stop, with the catalogue id that was loaded then (for the export)
  let snapshot = null, loadedId = null
  // the Faders setting a page sent last: SC gets it again whenever it (re)starts; null = SC's own default (pickup)
  let faderMode = null
  let menuSense = null
  let drumController = ''
  const clients = new Set()
  const waiters = new Set()
  // the set's history for the set view: kept for the whole server session (survives track loads and SC restarts),
  // ~720 samples for a 2-hour set
  const setHistory = [], setFast = []

  const send = (res, type, data) => res.write('data: ' + JSON.stringify({ type, data }) + '\n\n')
  const broadcast = (type, data) => { for (const res of clients) send(res, type, data) }
  const setHost = changes => { Object.assign(host, changes); broadcast('host', host) }
  // resolves with the first OSC message for which test(message) is true; rejects after ms
  const waitFor = (test, ms, what) => new Promise((resolve, reject) => {
    const waiter = { test, resolve, reject }
    waiter.timer = setTimeout(() => {
      waiters.delete(waiter)
      events.log('sc', 'timeout', { what, ms })
      reject(new Error(`SuperCollider: no ${what} after ${ms / 1000} s (log: ${logFile})`))
    }, ms)
    waiters.add(waiter)
  })

  let recordEndHandler = () => {}
  const recordEnded = () => recordEndHandler()
  let ccBatch = {}, ccTimer = null
  const queueCc = (cc, v) => {
    ccBatch[cc] = v
    if (state.ccs) state.ccs[cc] = v
    ccTimer ??= setTimeout(() => { broadcast('cc', ccBatch); ccBatch = {}; ccTimer = null }, 25)
  }

  // /ce/note (sc/lib/steps.scd): one per sounding note, passed on in batches of 25 ms as the SSE event 'notes':
  // [[stem, instrument, Hz (0 = a sample), pan 0..1, level, seconds, room 0..1], …]
  let noteBatch = [], noteTimer = null
  const queueNote = args => {
    noteBatch.push([args[0], args[1], round(+args[2], 1), round(+args[3], 3), round(+args[4], 3), round(+args[5], 3), round(+args[6], 3)])
    noteTimer ??= setTimeout(() => { broadcast('notes', noteBatch); noteBatch = []; noteTimer = null }, 25)
  }

  const udp = dgram.createSocket('udp4')
  const toSc = (address, ...args) => udp.send(encode(address, args), sc.port, sc.address)
  // OSC goes over UDP, which can drop a packet when SC is busy (a fast ramp): 150 ms after the last change of a
  // control, its latest value is sent once more. Repeating a value changes nothing in SC (a press counts only on the
  // rising edge); a lost last value gets corrected. Pending repeats are dropped on a load (no value of the previous
  // track carries over).
  const settling = new Map()
  const settle = (address, n, v) => {
    const key = address + n
    clearTimeout(settling.get(key))
    settling.set(key, setTimeout(() => { settling.delete(key); toSc(address, { i: n }, { f: v }) }, 150))
  }
  const dropSettle = () => { for (const timer of settling.values()) clearTimeout(timer); settling.clear() }
  udp.on('message', (buf, rinfo) => {
    let m
    try { m = decode(buf) } catch { return }
    sc = { address: rinfo.address, port: rinfo.port }
    const json = () => JSON.parse(m.args[0])
    if (LOGGED[m.address]) events.log('sc', LOGGED[m.address], { args: m.args })
    if (m.address === '/ce/log') { const { kind, data } = scLogEvent(m.args); events.log('sc', kind, data) }
    if (m.address === '/ce/midi' && m.args[0] !== lastMidi) { lastMidi = m.args[0]; events.log('sc', 'midi', { devices: lastMidi }) }
    switch (m.address) {
      case '/ce/ready': setHost({ running: true, ready: true, error: null }); if (faderMode) toSc('/ce/fadermode', faderMode)
        if (menuSense) toSc('/ce/menusense', { f: menuSense })
        toSc('/ce/drum-controller', drumController)
        toSc('/ce/micgain', { f: host.micGain }); break
      case '/ce/loaded': snapshot = null; setHost({ track: m.args[0], paused: false, snapshot: false, snapshotSame: false, error: null }); break
      case '/ce/paused': setHost({ paused: true }); break
      case '/ce/resumed': setHost({ paused: false }); break
      case '/ce/snapshot': snapshot = { id: loadedId, same: m.args[1] === 1, ...json() }; setHost({ snapshot: true, snapshotSame: m.args[1] === 1 }); break
      case '/ce/stopped': snapshot = null; setHost({ track: null, paused: false, snapshot: false, snapshotSame: false }); break
      case '/ce/error': setHost({ error: m.args[0] }); break
      case '/ce/layout': state.layout = json(); broadcast('layout', state.layout); break
      case '/ce/ccs': state.ccs = json(); broadcast('ccs', state.ccs); break
      case '/ce/pages': state.pages = json(); broadcast('pages', state.pages); break
      case '/ce/page': (state.pages ??= {})[m.args[0]] = m.args[1]; broadcast('page', [String(m.args[0]), m.args[1]]); break
      case '/ce/surface': state.surface = json(); broadcast('surface', state.surface); break
      case '/ce/control': state.control = json(); broadcast('control', state.control); break
      case '/ce/act': broadcast('act', m.args.map(a => typeof a === 'string' ? a : Number(a))); break
      case '/ce/cc': queueCc(m.args[0], m.args[1]); break
      case '/ce/state': state.state = json(); broadcast('state', state.state); break
      case '/ce/note': queueNote(m.args); break
      case '/ce/beat': state.beat = { bar: m.args[0], beat: m.args[1], chord: m.args[2] }; broadcast('beat', state.beat); break
      case '/ce/midi': state.midi = json(); broadcast('midi', state.midi); break
      case '/ce/params': state.params = json(); broadcast('params', state.params); break
      case '/ce/param': (state.params ??= Object.create(null))[String(m.args[0])] = m.args[1]
        broadcast('param', [String(m.args[0]), m.args[1]]); break
      case '/ce/lkpadedit': state.lkpadedit = json(); broadcast('lkpadedit', state.lkpadedit); break
      case '/ce/lkccs': state.lk = json(); broadcast('lk', state.lk); break
      // where an uncaught fader physically sits (pickup, sc/lib/controls.scd): [key, 0..1], -1 = caught; not kept
      case '/ce/phys': broadcast('phys', [String(m.args[0]), m.args[1]]); break
      case '/ce/lkcc': (state.lk ??= {})[m.args[0]] = m.args[1]; broadcast('lkcc', [m.args[0], m.args[1]]); break
      case '/ce/lknote': broadcast('lknote', [m.args[0], m.args[1]]); break
      case '/ce/lp': state.lp = json(); broadcast('lp', state.lp); break
      case '/ce/press': broadcast('press', [String(m.args[0]), m.args[1]]); break
      case '/ce/level': broadcast('level', Math.round(m.args[0] * 1000) / 1000); break
      case '/ce/miclevel': broadcast('miclevel', Math.round(m.args[0] * 1000) / 1000); break
      case '/ce/recorded': recordEnded(); break
      // a column whose code failed and went quiet (sc/lib/stemtrack.scd): [slot, stem, error]; not kept
      case '/ce/stemerror': broadcast('stemerror', m.args.map(String)); break
      case '/ce/save': onSave?.(json()); break
      // the master output's spectrum, ~20 frames a second: passed on, not kept for new pages
      case '/ce/spectrum': broadcast('spectrum', m.args.map(v => Math.round(v * 1000) / 1000)); break
      // one set sample every 10 s: kept, and passed on
      case '/ce/setsample': { const sample = setSample(m.args); setHistory.push(sample); broadcast('setsample', sample); break }
      case '/ce/setfast': { const sample = setFastSample(m.args); setFast.push(sample); if (setFast.length > FAST_KEEP) setFast.shift(); broadcast('setfast', sample); break }
    }
    for (const waiter of [...waiters]) if (waiter.test(m)) {
      clearTimeout(waiter.timer)
      waiters.delete(waiter)
      waiter.resolve(m)
    }
  })
  udp.on('error', error => { bindError = error; log(`SuperCollider link: UDP ${oscPort}: ${error.message} (a second player server running?)`) })
  const binding = (async () => {
    try {
      if (!PORTS_PINNED) oscPort = await firstFreePort(OSC_PORT)
      logFile = path.join(os.tmpdir(), `cerulean-sc-engine-${oscPort}.log`)
      await new Promise(resolve => udp.bind(oscPort, '127.0.0.1', () => { bound = true; resolve() }).once('error', resolve))
    } catch (error) { bindError = error }
  })()

  // start sclang with the engine once; resolves when SC has booted
  let starting = null
  const start = () => {
    if (host.ready) return Promise.resolve()
    if (starting) return starting
    starting = begin().finally(() => { starting = null })
    return starting
  }
  const begin = async () => {
    await binding
    if (bindError) throw new Error(`SuperCollider link: UDP ${oscPort}: ${bindError.message}`)
    if (!sclang) {
      events.log('sc', 'no-sclang')
      throw new Error('SuperCollider is not installed (no sclang found)')
    }
    if (stopStaleEngines(oscPort, events)) {
      log('SuperCollider: stopped an engine a killed player left behind')
      await new Promise(resolve => setTimeout(resolve, 1000))
    }
    if (!PORTS_PINNED) serverPort = await firstFreePort(SERVER_PORT, [oscPort])
    const out = fs.openSync(logFile, 'w')
    child = spawn(sclang, [engineFile, String(oscPort), String(serverPort), ...host.device || host.mic ? [host.device, host.mic] : []], {
      cwd: path.dirname(engineFile), stdio: ['ignore', out, out], env: { ...process.env, CE_PLAYER_PID: String(process.pid) } })
    fs.closeSync(out)
    setHost({ running: true, ready: false, track: null, error: null })
    log(`SuperCollider: starting (log: ${logFile})`)
    events.log('sc', 'spawn', { sclang, osc: oscPort, server: serverPort, log: logFile })
    child.on('exit', (code, signal) => {
      events.log('sc', 'exit', { code, signal })
      child = null
      starting = null
      recordEnded()
      setHost({ running: false, ready: false, track: null, error: code ? `sclang ended (code ${code}), log: ${logFile}` : null })
    })
    return waitFor(m => m.address === '/ce/ready', BOOT_TIMEOUT, 'boot')
  }

  // while SC restarts its sound server on another output, nothing else may reach it (host.switching: pages lock Play)
  const notWhileSwitching = () => {
    if (host.switching) throw Object.assign(new Error('The sound output is changing: try again in a moment'), { status: 409 })
  }

  const load = async (id, slots, init = {}) => {
    notWhileSwitching()
    const file = resolveTrack(id)
    if (!file) throw new Error(`no SuperCollider track '${id}'`)
    await start()
    const loaded = waitFor(m => m.address === '/ce/loaded' || m.address === '/ce/error', LOAD_TIMEOUT, 'answer to the load')
    loadedId = id
    state.params = null
    broadcast('params', {})
    state.lkpadedit = null
    broadcast('lkpadedit', null)
    state.lp = null   // an instrument sends its Launchpad again while it loads; another track has none
    broadcast('lp', null)   // the Live page drops a Launchpad panel the last track had
    toSc('/ce/load', ...loadArgs(file, slots, init))
    const answer = await loaded
    if (answer.address === '/ce/error') throw new Error('SuperCollider: ' + answer.args[0])
    onLoaded(id, slots)
    return answer.args[0]
  }
  const SWAP_ANSWERS = ['/ce/swapped', '/ce/swapReload', '/ce/swapError']
  const swap = async (slot, stem) => {
    if (!host.track) throw new Error('nothing plays')
    const answered = waitFor(m => SWAP_ANSWERS.includes(m.address) && m.args[0] === slot, LOAD_TIMEOUT, 'answer to the swap')
    toSc('/ce/swap', slot, stem)
    const answer = await answered
    if (answer.address === '/ce/swapError') throw new Error('SuperCollider: ' + answer.args[1])
    return answer.address === '/ce/swapped' ? { live: true } : { live: false, reason: answer.args[1] }
  }
  // pattern feedback (pattern-feedback.mjs; sc/lib/feedback.scd): new patterns onto a Launchpad column, what plays now, and the
  // moves without an answer (play, together, stop)
  const dealFeedback = async (round, what = 'deal') => {
    const answered = waitFor(m => m.address === '/ce/feedbackdealt' && String(m.args[0]) === round.round, 5e3, 'answer to the patterns')
    toSc('/ce/feedback', what, JSON.stringify(round))
    const answer = await answered
    if (answer.args[1]) throw new Error('SuperCollider: ' + answer.args[1])
  }
  const feedbackSounds = async () => {
    const answered = waitFor(m => m.address === '/ce/feedbacksounds', 2e3, 'list of the sounds that play')
    toSc('/ce/feedback', 'sounds')
    return JSON.parse((await answered).args[0])
  }
  // new sounds played into a file, faster than they sound (sc/lib/feedback-render.scd) → { start, settings, seconds }
  const renderFeedback = async request => {
    const answered = waitFor(m => m.address === '/ce/feedbackrendered' && String(m.args[0]) === request.id, 20e3, 'render of the new sounds')
    toSc('/ce/feedback', 'render', JSON.stringify(request))
    const { args: [, error, found] } = await answered
    if (error) throw new Error('SuperCollider: ' + error)
    return JSON.parse(found)
  }
  // the new sounds whose knobs were turned: [{ id, knobs }]
  const feedbackKnobs = async () => {
    const answered = waitFor(m => m.address === '/ce/feedbackknobs', 2e3, 'knobs of the new sounds')
    toSc('/ce/feedback', 'knobs')
    return JSON.parse((await answered).args[0])
  }
  const sendFeedback = (what, value = 0) => { if (host.ready) toSc('/ce/feedback', what, typeof value === 'string' ? value : { i: value }) }
  const loadedTrack = () => host.ready && host.track ? loadedId : null
  const stop = () => { if (host.ready) toSc('/ce/stop') }
  const pause = () => { if (host.ready && host.track && !host.paused) toSc('/ce/pause') }
  const resume = () => { if (host.ready && host.paused) toSc('/ce/resume') }
  const exportState = ({ id, name, overwrite }) => {
    if (snapshot?.same === true) throw Object.assign(new Error('Nothing to save: the state is the loaded track'), { status: 409 })
    if (!snapshot || (id && snapshot.id !== id)) throw Object.assign(new Error('Nothing to export: pause the track first'), { status: 409 })
    const sourceFile = resolveTrack(snapshot.id)
    return exportTrack({ repo, sourceFile, snapshot, name, overwrite: overwrite === true })
  }

  const devices = async () => {
    await start()
    const answer = waitFor(m => m.address === '/ce/devices', 10e3, 'list of outputs')
    toSc('/ce/devices')
    const [current, ...outputs] = (await answer).args
    return { current, outputs }
  }
  const setDevice = async (name = '') => {
    notWhileSwitching()
    if (host.track) throw Object.assign(new Error('Stop the track to change the output'), { status: 409 })
    if (!host.ready) { setHost({ device: name }); return name }
    setHost({ switching: true })
    try {
      const answered = waitFor(m => m.address === '/ce/device' || m.address === '/ce/deviceError', SWITCH_TIMEOUT,
        'answer to the output change')
      toSc('/ce/device', name)
      const answer = await answered
      if (answer.address === '/ce/deviceError') {
        setHost({ device: answer.args[2] ?? host.device })
        throw new Error(`SuperCollider: ${answer.args[0] || 'system default'}: ${answer.args[1]}`)
      }
      setHost({ device: name })
      return name
    } finally {
      setHost({ switching: false })
    }
  }

  const inputs = async () => {
    await start()
    const answer = waitFor(m => m.address === '/ce/inputs', 10e3, 'list of inputs')
    toSc('/ce/inputs')
    const [current, ...listed] = (await answer).args
    return { current, inputs: listed }
  }
  const setMic = async (name = '') => {
    notWhileSwitching()
    if (host.track) throw Object.assign(new Error('Stop the track to change the audience mic'), { status: 409 })
    if (!host.ready) { setHost({ mic: name }); return name }
    setHost({ switching: true })
    try {
      const answered = waitFor(m => m.address === '/ce/mic' || m.address === '/ce/micError', SWITCH_TIMEOUT,
        'answer to the audience mic change')
      toSc('/ce/mic', name)
      const answer = await answered
      if (answer.address === '/ce/micError') {
        setHost({ mic: '' })
        throw new Error(`SuperCollider: ${answer.args[0]}: ${answer.args[1]}`)
      }
      setHost({ mic: name })
      return name
    } finally {
      setHost({ switching: false })
    }
  }
  const setMicGain = db => {
    if (!Number.isFinite(db) || db < MIC_GAIN_RANGE[0] || db > MIC_GAIN_RANGE[1]) {
      throw Object.assign(new Error(`mic gain: ${MIC_GAIN_RANGE.join('..')} dB`), { status: 400 })
    }
    setHost({ micGain: db })
    if (host.ready) toSc('/ce/micgain', { f: db })
  }

  // the WAV is written by SC itself (DiskOut), at the path given
  const record = {
    // resolves with the sample rate SC records at; rejects when SC is not running or cannot start
    start: async file => {
      notWhileSwitching()
      if (!host.ready) throw Object.assign(new Error('SuperCollider is not running: start a track first'), { status: 409 })
      const answer = waitFor(m => m.address === '/ce/recording' || m.address === '/ce/recerror', 10e3, 'answer to the recording start')
      toSc('/ce/record', 'start', file)
      const m = await answer
      if (m.address === '/ce/recerror') throw Object.assign(new Error('SuperCollider: ' + m.args[0]), { status: 409 })
      return Number(m.args[1])
    },
    // resolves when SC has closed the file (at once when SC is not running); a stop is also an end that SC reports by itself
    stop: () => {
      if (!host.ready) return Promise.resolve()
      const closed = waitFor(m => m.address === '/ce/recorded', 5e3, 'recording end').catch(() => {})
      toSc('/ce/record', 'stop')
      return closed
    },
    onEnd: fn => { recordEndHandler = fn },
  }

  // end sclang (and with it the sound server); waits up to 3 s, then kills
  const quit = () => new Promise(resolve => {
    if (!child) return resolve()
    const proc = child
    proc.once('exit', () => resolve())
    toSc('/ce/quit')
    setTimeout(() => { if (child === proc) proc.kill('SIGTERM') }, 3000).unref()
  })
  const close = async () => {
    await quit()
    if (bound) udp.close()
    for (const res of clients) res.end()
  }

  const handle = async (request, response, url, fromOwnPage) => {
    const route = url.pathname.slice('/sc'.length)
    if (request.method === 'GET' && (route === '/' || route === '')) {
      if (route === '') return response.writeHead(301, { Location: '/sc/' }).end()
      return response.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store' })
        .end(fs.readFileSync(viewFile))
    }
    if (request.method === 'GET' && route === '/instrument') {
      return response.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store' })
        .end(fs.readFileSync(instrumentFile))
    }
    if (request.method === 'GET' && route === '/events') {
      response.writeHead(200, { 'Content-Type': 'text/event-stream', 'Cache-Control': 'no-store', Connection: 'keep-alive' })
      response.write('retry: 1000\n\n')
      for (const k of ['layout', 'ccs', 'state', 'beat', 'midi', 'lk', 'lkpadedit', 'params', 'pages', 'surface', 'control', 'lp']) if (state[k]) send(response, k, state[k])
      send(response, 'sc', host.ready)
      send(response, 'host', host)
      send(response, 'sethistory', setHistory)
      send(response, 'setfasthistory', setFast)
      clients.add(response)
      request.on('close', () => clients.delete(response))
      if (host.ready && !state.layout) toSc('/ce/hello')
      return
    }
    if (request.method === 'GET' && route === '/devices') {
      try {
        const listed = await devices()
        return response.writeHead(200, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' }).end(JSON.stringify(listed))
      } catch (error) {
        return response.writeHead(500, { 'Content-Type': 'application/json' }).end(JSON.stringify({ error: error.message }))
      }
    }
    if (request.method === 'GET' && route === '/inputs') {
      try {
        const listed = await inputs()
        return response.writeHead(200, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' }).end(JSON.stringify(listed))
      } catch (error) {
        return response.writeHead(500, { 'Content-Type': 'application/json' }).end(JSON.stringify({ error: error.message }))
      }
    }
    if (request.method !== 'POST' || !fromOwnPage(request)) return response.writeHead(403).end('forbidden')
    const json = (status, body) => response.writeHead(status, { 'Content-Type': 'application/json' }).end(JSON.stringify(body))
    try {
      const body = await readBody(request)
      if (route === '/cc') {
        for (const [cc, v] of JSON.parse(body)) { toSc('/ce/cc', { i: cc | 0 }, { f: clamp01(v) }); settle('/ce/cc', cc | 0, clamp01(v)) }
        return response.writeHead(204).end()
      }
      // ask SC for its full state again (layout, all CCs, Launchkey, rows): a page or test that may have missed echoes
      if (route === '/hello') { if (host.ready) toSc('/ce/hello'); return response.writeHead(204).end() }
      if (route === '/lk') {
        const b = JSON.parse(body)
        for (const [n, v] of b.cc ?? []) { toSc('/ce/lkcc', { i: n | 0 }, { f: clamp01(v) }); settle('/ce/lkcc', n | 0, clamp01(v)) }
        if (b.note) toSc('/ce/lknote', { i: b.note[0] | 0 }, { i: b.note[1] | 0 }, { i: b.note[2] | 0 })
        return response.writeHead(204).end()
      }
      if (route === '/lp') {
        const [kind, args] = lpArgs(JSON.parse(body))
        toSc('/ce/lp', kind, ...args)
        return response.writeHead(204).end()
      }
      if (route === '/act') {
        for (const act of [JSON.parse(body)].flat()) toSc('/ce/act', ...actArgs(act))
        return response.writeHead(204).end()
      }
      if (route === '/load') { const b = JSON.parse(body); dropSettle(); return json(200, { track: await load(b.id, b.slots, b) }) }
      if (route === '/fader-mode') {
        const mode = String(JSON.parse(body).mode)
        if (!FADER_MODES.includes(mode)) return json(400, { error: `fader mode: ${FADER_MODES.join(', ')}` })
        faderMode = mode
        if (host.ready) toSc('/ce/fadermode', mode)
        return response.writeHead(204).end()
      }
      if (route === '/controller-rig') {
        const { drums } = JSON.parse(body)
        if (drums !== '' && (typeof drums !== 'string' || !/^-?\d{1,10}$/.test(drums) ||
            Number(drums) < -2147483648 || Number(drums) > 2147483647)) return json(400, { error: 'Invalid controller input ID' })
        drumController = drums
        if (host.ready) toSc('/ce/drum-controller', drumController)
        return response.writeHead(204).end()
      }
      if (route === '/menu-sense') {
        const sense = Number(JSON.parse(body).sense)
        if (!MENU_SENSES.includes(sense)) return json(400, { error: `menu sense: ${MENU_SENSES.join(', ')}` })
        menuSense = sense
        if (host.ready) toSc('/ce/menusense', { f: sense })
        return response.writeHead(204).end()
      }
      if (route === '/device') { dropSettle(); return json(200, { device: await setDevice(String(JSON.parse(body).name ?? '')) }) }
      if (route === '/mic') {
        dropSettle()
        return json(200, { mic: await setMic(String(JSON.parse(body).name ?? '')) })
      }
      if (route === '/mic-gain') { setMicGain(Number(JSON.parse(body).db)); return response.writeHead(204).end() }
      if (route === '/stop') { stop(); return json(200, { stopped: true }) }
      if (route === '/pause') { pause(); return json(200, { paused: true }) }
      if (route === '/resume') { resume(); return json(200, { paused: false }) }
      if (route === '/export') { const result = exportState(JSON.parse(body)); events.log('sc', 'export', result); return json(200, result) }
      return response.writeHead(404).end('not found')
    } catch (error) {
      return json(error.status ?? 500, { error: error.message })
    }
  }

  // keep the event streams open through proxies and sleep
  setInterval(() => { for (const res of clients) res.write(': ping\n\n') }, 15000).unref()

  return { handle, load, swap, stop, pause, resume, exportState, quit, close, record, dealFeedback, feedbackSounds, renderFeedback, feedbackKnobs, sendFeedback, loadedTrack, host, state, setHistory, get logFile() { return logFile },
    get ports() { return { osc: oscPort, server: serverPort } } }
}
