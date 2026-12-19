// Soak test: every stem track (sc/tracks/*/*.track) plays headless on the real engine (sc/engine.scd through
// tools/sc-soak/soak.scd, CE_SC_MUTE=1) while this driver acts as the player: it loads each track, then for
// SOAK_SECONDS moves random knobs and faders, presses buttons, changes the tempo, swaps stems from the library,
// fires Launchkey pads and pauses / resumes once. It fails on a crash (sclang or the server ends), a server error
// (FAILURE IN SERVER, a real-time alloc failure, an exceeded server limit), a NaN / inf on the master, or a load that
// fails or times out, an unresponsive server, a NaN monitor that reported too little, a missing report, or sclang not
// ending cleanly. Stem errors, swap errors, language errors, late bundles and the wake watchdog are warnings
// (SOAK_STRICT=1: stem errors and language errors during play fail too). Peak levels are information only.
// Nothing here changes a sound: it only drives the tracks. A CI job (.github/workflows/soak.yml) runs it nightly and
// on demand; it prints a summary to stdout, to $GITHUB_STEP_SUMMARY and as GitHub annotations.
//   node sc-soak/soak.mjs              (in tools/; needs sclang, else it says so and exits 0)
//   node sc-soak/soak.mjs --plan       print the tracks and the first events, start nothing
// Environment: SOAK_SECONDS (per track, default 50), SOAK_SHARD (e.g. 2/3: every third track from the second),
// SOAK_SEED (default 1: the same events every run), SOAK_TRACKS (comma-separated ids, default all), SOAK_OSC / SOAK_SERVER
// (UDP ports, default 57191 / 57192), SOAK_STRICT (1 = stem and language errors fail), SOAK_ALLOW (a regular expression:
// language errors that never fail, even strict), SOAK_BUDGET (seconds for the whole run; SOAK_SECONDS shrinks to fit),
// SCLANG.
import { spawn } from 'child_process'
import dgram from 'dgram'
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'
import { encode, decode } from '../trajectory/osc.mjs'

const here = path.dirname(fileURLToPath(import.meta.url))
const repo = path.resolve(here, '..', '..')
const env = process.env
const SECONDS = Number(env.SOAK_SECONDS ?? 50)
const STRICT = env.SOAK_STRICT === '1'
// language errors that are known and never fail, even strict (none yet); SOAK_ALLOW adds a regular expression
const ALLOW = [...env.SOAK_ALLOW ? [new RegExp(env.SOAK_ALLOW)] : []]
const BUDGET = env.SOAK_BUDGET ? Number(env.SOAK_BUDGET) : null
const SEED = Number(env.SOAK_SEED ?? 1)
const OSC_PORT = Number(env.SOAK_OSC ?? 57191), SERVER_PORT = Number(env.SOAK_SERVER ?? 57192)
const [SHARD, SHARDS] = (env.SOAK_SHARD ?? '1/1').split('/').map(Number)
const BOOT_MS = 120e3, LOAD_MS = 90e3

// a small seeded random generator (mulberry32), so a failing run can be repeated with its seed
export const rng = seed => () => {
  seed = (seed + 0x6D2B79F5) | 0
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed)
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296
}

const runInfo = { seconds: SECONDS }
const hash = text => [...text].reduce((h, c) => (Math.imul(h, 31) + c.charCodeAt(0)) | 0, 7)

// the LC layout every stem track uses (CLAUDE.md, Controller mapping): columns 1-7 on Mode 1 and Mode 2 (+ 48),
// column 8 global (its Mode 2 CCs are aliases)
export const CONTROLS = (() => {
  const knobs = [], buttons = []
  for (const plus of [0, 48]) for (let n = 1; n <= 7; n++) {
    knobs.push(4 + n + plus, 12 + n + plus, 20 + n + plus, 28 + n + plus)
    buttons.push(36 + n + plus, 44 + n + plus)
  }
  knobs.push(12, 20, 28, 36)
  buttons.push(44, 52)
  return { knobs, buttons }
})()
const FADERS = [...Array(7).keys()].flatMap(i => [5 + i, 53 + i]).concat([12])
export const SLOTS = ['1:1', '1:2', '1:3', '1:4', '1:5', '1:6', '1:7', '2:1', '2:2', '2:3', '2:4', '2:5', '2:6', '2:7']

// one line of sclang's output (the server's messages come through it): what it means for the run
export const classify = line => {
  let m
  if ((m = line.match(/^SOAK (\w+) ?(.*)$/))) return { kind: 'soak', what: m[1], text: m[2] }
  if (/Server '.*' exited with exit code/.test(line)) return { kind: 'exit', what: 'server exited', text: line }
  // a node that ended by itself before a late /n_set reached it: harmless
  if (/FAILURE IN SERVER.*Node -?\d+ not found/i.test(line)) return { kind: 'warn', what: 'server: not found', text: line }
  if (/FAILURE IN SERVER/.test(line)) return { kind: 'fail', what: 'server failure', text: line }
  if (/alloc failed|exceeded number of|too many nodes|FIFO full|exception in real ?time|out of real ?time memory/i.test(line))
    return { kind: 'fail', what: 'server limit', text: line }
  if (/Segmentation fault|core dumped|^Aborted/.test(line)) return { kind: 'fail', what: 'crash', text: line }
  // known, see docs/research/robustness.md (risk 5): the reverb's head convolution cannot run at fftSize = 2 × blockSize
  if (/PartConv Error/.test(line)) return { kind: 'known', what: 'PartConv error (reverb head silent)', text: line }
  if ((m = line.match(/^late (\d+(\.\d+)?)/))) return { kind: 'late', value: Number(m[1]) }
  if (/woke up after/.test(line)) return { kind: 'warn', what: 'wake watchdog reload', text: line }
  if (/^ERROR:/.test(line)) return { kind: 'warn', what: 'language error', text: line }
  return null
}
// `k=v k=v …` of a SOAK track line
export const fields = text => Object.fromEntries(text.split(' ').map(kv => kv.split('=')).filter(p => p.length === 2)
  .map(([k, v]) => [k, Number.isNaN(Number(v)) ? v : Number(v)]))

const trackFiles = () => {
  const dir = path.join(repo, 'sc', 'tracks')
  const all = fs.readdirSync(dir).sort().flatMap(id => fs.existsSync(path.join(dir, id, id + '.track')) ? [path.join(dir, id, id + '.track')] : [])
  const only = env.SOAK_TRACKS?.split(',').map(s => s.trim()).filter(Boolean)
  return all.filter(file => !only || only.includes(path.basename(file, '.track'))).filter((_, i) => i % SHARDS === SHARD - 1)
}
const libraryStems = () => {
  const dir = path.join(repo, 'sc', 'stems')
  return fs.readdirSync(dir).sort().flatMap(folder => {
    const sub = path.join(dir, folder)
    return fs.statSync(sub).isDirectory() ? fs.readdirSync(sub).filter(f => f.endsWith('.stem')).sort().map(f => `${folder}/${f}`) : []
  })
}
// stems known to fail in a frame (tools/sc-test/stem-frames-known.json) are never swapped into it
export const knownBad = (() => { try { return JSON.parse(fs.readFileSync(path.join(repo, 'tools', 'sc-test', 'stem-frames-known.json'), 'utf8')) } catch { return {} } })()

// the events of one track: [ms, kind, …args], sorted by time
export const planTrack = (id, stems, random, seconds = SECONDS, bad = knownBad) => {
  const ms = seconds * 1000, events = [], pick = list => list[Math.floor(random() * list.length)]
  const value = {}
  for (let t = 300; t < ms; t += 80) {
    const cc = pick(CONTROLS.knobs)
    // mostly a walk (a hand on a knob), sometimes a jump to an end (where filters and feedback are at their limits)
    const v = random() < 0.2 ? (random() < 0.5 ? 0 : 1) : Math.min(1, Math.max(0, (value[cc] ?? 0.5) + (random() - 0.5) * 0.4))
    value[cc] = v
    events.push([t, 'cc', cc, v])
  }
  for (let t = 1500; t < ms; t += 3000) events.push([t, 'press', pick(CONTROLS.buttons)])
  for (let t = 5000; t < ms; t += 10000) events.push([t, 'bpm', 70 + Math.round(random() * 100)])
  const candidates = stems.filter(ref => !bad[id]?.[ref])
  for (let t = 7000; t < ms; t += 15000) if (candidates.length) events.push([t, 'swap', pick(SLOTS), pick(candidates)])
  for (let t = 2000; t < ms; t += 2000) events.push([t, 'pad', 36 + Math.floor(random() * 16)])
  for (let t = 2500; t < ms; t += 5000) events.push([t, 'lkcc', pick([1, 21, 22, 23, 24, 25, 26, 27, 28]), random()])
  events.push([Math.round(ms / 2), 'pause'], [Math.round(ms / 2) + 1500, 'resume'])
  return events.sort((a, b) => a[0] - b[0])
}

// strict mode: does this language error fail the run? (not when an allowlist entry matches)
export const strictError = (line, allow = ALLOW) => /^ERROR:/.test(line) && !allow.some(re => re.test(line))
// the seconds per track that fit a time budget (each track also needs up to ~60 s to load and report, the run ~180 s)
export const fitSeconds = (seconds, tracks, budget) => budget == null || tracks === 0 ? seconds
  : Math.max(10, Math.min(seconds, Math.floor((budget - 180) / tracks) - 60))
// the monitor reports 4 times a second from the reset (after the load) until the report (SOAK_SECONDS + 1 s): fewer
// than 80 % of that means the server stopped answering for a while
export const minWindows = seconds => Math.floor(0.8 * 4 * (seconds + 1))

const sleep = ms => new Promise(resolve => setTimeout(resolve, ms))
const findSclang = () => {
  if (env.SCLANG) return fs.existsSync(env.SCLANG) ? env.SCLANG : null
  for (const p of ['/Applications/SuperCollider.app/Contents/MacOS/sclang', '/usr/bin/sclang', '/usr/local/bin/sclang']) if (fs.existsSync(p)) return p
  return null
}

const main = async () => {
  const files = trackFiles(), stems = libraryStems()
  const seconds = fitSeconds(SECONDS, files.length, BUDGET)
  // each track's events depend on the seed and the track only (not on the shard it runs in)
  const plans = files.map(file => { const id = path.basename(file, '.track'); return [file, planTrack(id, stems, rng(SEED + hash(id)), seconds)] })
  console.log(`soak: shard ${SHARD}/${SHARDS}, seed ${SEED}, ${seconds} s per track${seconds < SECONDS ? ` (asked ${SECONDS}, cut to fit ${BUDGET} s)` : ''}, ${STRICT ? 'strict, ' : ''}${files.length} tracks: ${files.map(f => path.basename(f, '.track')).join(', ')}`)
  runInfo.seconds = seconds
  if (process.argv.includes('--plan')) {
    for (const [file, events] of plans) console.log(path.basename(file), events.length, 'events, first:', JSON.stringify(events.slice(0, 4)))
    return 0
  }
  const sclang = findSclang()
  // in CI a missing sclang or no tracks must not pass as green
  if (!sclang) { console.log('soak: no sclang, nothing to do'); return env.GITHUB_ACTIONS ? 1 : 0 }
  if (files.length === 0) { console.log('soak: no stem tracks in this shard'); return 1 }

  const result = { tracks: [], fails: [], warns: [], known: {}, late: { count: 0, max: 0 }, events: 0, exit: null }
  const fail = (what, text) => { result.fails.push({ what, text: String(text).slice(0, 300) }); console.log(`FAIL ${what}: ${text}`) }
  const warn = (what, text) => result.warns.push({ what, text: String(text).slice(0, 300) })
  let current = null   // the track's row while it plays
  const lineWaiters = new Set(), oscWaiters = new Set()
  const waitLine = (test, ms) => new Promise(resolve => {
    const w = { test, resolve }; lineWaiters.add(w)
    setTimeout(() => { if (lineWaiters.delete(w)) resolve(null) }, ms)
  })
  const waitOsc = (test, ms) => new Promise(resolve => {
    const w = { test, resolve }; oscWaiters.add(w)
    setTimeout(() => { if (oscWaiters.delete(w)) resolve(null) }, ms)
  })

  // the player's side of the link: SC sends to OSC_PORT, we answer to where it sent from (its language port)
  const udp = dgram.createSocket('udp4')
  let scAddr = null
  const toSc = (address, ...args) => { if (scAddr) udp.send(encode(address, args), scAddr.port, scAddr.address) }
  udp.on('message', (buf, rinfo) => {
    let m
    try { m = decode(buf) } catch { return }
    scAddr = { address: rinfo.address, port: rinfo.port }
    const row = current
    if (row) {
      if (m.address === '/ce/stemerror') {
        row.stemErrors++
        // swaps skip the stems known to fail in this frame, so any stem error is unexpected; it fails when strict
        if (STRICT) fail('stem error', `${row.name} ${m.args.join(' ')}`); else warn('stem error', `${row.name} ${m.args.join(' ')}`)
      }
      if (m.address === '/ce/swapped') row.swapOk++
      if (m.address === '/ce/swapReload') row.swapReload++
      if (m.address === '/ce/swapError') { row.swapError++; warn('swap error', `${row.name} ${m.args.join(' ')}`) }
      if (m.address === '/ce/error') fail('track error', `${row.name}: ${m.args[0]}`)
    }
    for (const w of [...oscWaiters]) if (w.test(m)) { oscWaiters.delete(w); w.resolve(m) }
  })
  await new Promise((resolve, reject) => udp.bind(OSC_PORT, '127.0.0.1', resolve).once('error', reject))

  const child = spawn(sclang, [path.join(here, 'soak.scd'), String(OSC_PORT), String(SERVER_PORT)], {
    cwd: path.join(repo, 'sc'), stdio: ['ignore', 'pipe', 'pipe'],
    env: { ...env, CE_SC_MUTE: '1', CE_PLAYER_PID: String(process.pid) } })
  let finished = false, exited = false
  const exitedP = new Promise(resolve => child.on('exit', (code, signal) => {
    exited = true
    result.exit = { code, signal }
    if (!finished) fail('crash', `sclang ended during the soak (code ${code}, signal ${signal})`)
    resolve()
  }))
  const onLine = line => {
    if (env.SOAK_VERBOSE === '1' || /^SOAK |FAILURE|ERROR|exited|late|PartConv|woke/.test(line)) console.log('sc| ' + line)
    const c = classify(line)
    if (c?.kind === 'fail' || (c?.kind === 'exit' && !finished)) fail(c.what, `${current?.name ?? '-'}: ${c.text}`)
    else if (STRICT && current?.playing && strictError(line)) fail('language error', `${current.name}: ${line}`)
    else if (c?.kind === 'warn') warn(c.what, `${current?.name ?? '-'}: ${c.text}`)
    else if (c?.kind === 'known') result.known[c.what] = (result.known[c.what] ?? 0) + 1
    else if (c?.kind === 'late') { result.late.count++; result.late.max = Math.max(result.late.max, c.value); if (current) current.late++ }
    else if (c?.kind === 'soak') {
      if (c.what === 'nan') fail('NaN / inf', c.text)
      if (c.what === 'unresponsive' && !finished) fail('server unresponsive', `${current?.name ?? '-'}: ${c.text}`)
      if (c.what === 'serverdown' && !finished) fail('server down', `${current?.name ?? '-'}: ${c.text}`)
      if (c.what === 'bpm' && current) current.bpmOk++
      if (c.what === 'bpmerror') warn('bpm error', `${current?.name ?? '-'}: ${c.text}`)
    }
    for (const w of [...lineWaiters]) if (w.test(line, c)) { lineWaiters.delete(w); w.resolve({ line, c }) }
  }
  for (const stream of [child.stdout, child.stderr]) {
    let rest = ''
    stream.on('data', chunk => {
      rest += chunk.toString()
      let at
      while ((at = rest.indexOf('\n')) >= 0) { onLine(rest.slice(0, at).replace(/\r$/, '')); rest = rest.slice(at + 1) }
    })
  }

  const run = async () => {
    const ready = await waitOsc(m => m.address === '/ce/ready', BOOT_MS)
    if (!ready) return fail('boot', `no /ce/ready after ${BOOT_MS / 1000} s`)
    for (const [file, events] of plans) {
      if (exited) return
      const name = path.basename(file, '.track')
      const row = { name, loadMs: null, events: 0, swapOk: 0, swapReload: 0, swapError: 0, stemErrors: 0, late: 0, bpmOk: 0 }
      result.tracks.push(row)
      current = row
      const t0 = Date.now()
      const answer = waitOsc(m => m.address === '/ce/loaded' || m.address === '/ce/error', LOAD_MS)
      // faders and the master up from the first note, so every column plays (into the muted bus)
      toSc('/ce/load', file, 'cc', ...FADERS.flatMap(cc => [{ i: cc }, { f: 0.8 }]), 'lk')
      const loaded = await answer
      if (!loaded) { fail('load timeout', `${name}: no answer after ${LOAD_MS / 1000} s`); continue }
      if (loaded.address === '/ce/error') continue   // counted by the listener
      row.loadMs = Date.now() - t0
      toSc('/soak/reset', name)
      row.playing = true
      const start = Date.now()
      for (const [at, kind, a, b] of events) {
        if (exited) return
        const wait = start + at - Date.now()
        if (wait > 0) await sleep(wait)
        row.events++
        if (kind === 'cc') toSc('/ce/cc', { i: a }, { f: b })
        else if (kind === 'press') { toSc('/ce/cc', { i: a }, { f: 1 }); setTimeout(() => toSc('/ce/cc', { i: a }, { f: 0 }), 60) }
        else if (kind === 'bpm') toSc('/soak/bpm', { f: a })
        else if (kind === 'swap') toSc('/ce/swap', a, b)
        else if (kind === 'pad') toSc('/ce/lknote', { i: a }, { i: 100 }, { i: 9 })
        else if (kind === 'lkcc') toSc('/ce/lkcc', { i: a }, { f: b })
        else if (kind === 'pause') toSc('/ce/pause')
        else if (kind === 'resume') toSc('/ce/resume')
      }
      result.events += row.events
      await sleep(1000)
      row.playing = false
      const report = waitLine((line, c) => c?.kind === 'soak' && c.what === 'track', 10e3)
      toSc('/soak/report')
      const got = await report
      // no report = sclang no longer answers; too few monitor windows = the server stopped answering for a while
      if (!got) { fail('no report', `${name}: sclang did not answer /soak/report within 10 s`); continue }
      Object.assign(row, fields(got.c.text), { name })
      if (!(row.windows >= minWindows(seconds))) fail('monitor short', `${name}: ${row.windows} monitor windows, expected at least ${minWindows(seconds)}`)
    }
    current = null
  }
  const timeout = (files.length * (seconds + 60) + 180) * 1000
  const timer = setTimeout(() => { fail('timeout', `the soak took longer than ${timeout / 1000} s`); child.kill('SIGTERM') }, timeout)
  await Promise.race([run(), exitedP])
  clearTimeout(timer)
  finished = true
  if (!exited) {
    toSc('/ce/quit')
    await Promise.race([exitedP, sleep(8000)])
    if (!exited) { fail('quit', 'sclang did not end within 8 s of /ce/quit: killed'); child.kill('SIGKILL'); await exitedP }
  }
  if (result.exit && result.exit.code !== 0) fail('exit', `sclang ended with ${JSON.stringify(result.exit)}`)
  udp.close()
  return report(result)
}

// the summary: stdout, $GITHUB_STEP_SUMMARY (Markdown) and annotations
export const report = result => {
  const ok = result.fails.length === 0
  const n = (list, what) => list.filter(x => x.what === what).length
  const warnKinds = [...new Set(result.warns.map(w => w.what))]
  const rows = result.tracks.map(t => `| ${t.name} | ${t.loadMs ?? '-'} | ${t.events} | ${t.swapOk}/${t.swapReload}/${t.swapError} | ${t.stemErrors} | ${t.badPre ?? '-'}/${t.badPost ?? '-'} | ${t.peakPre ?? '-'} | ${t.cpuPeak ?? '-'} | ${t.synthsStart ?? '-'}→${t.synthsMax ?? '-'}→${t.synthsEnd ?? '-'} | ${t.stallMax ?? '-'} | ${t.late} |`)
  const md = [
    `## Soak ${ok ? 'passed' : 'FAILED'} (shard ${SHARD}/${SHARDS}, seed ${SEED}, ${runInfo.seconds} s per track${STRICT ? ', strict' : ''})`,
    '',
    'Peak levels are information only (levels are set by ear); nothing passes or fails on them.',
    '',
    `${result.tracks.length} tracks, ${result.events} events; failures ${result.fails.length}; warnings ${result.warns.length} (${warnKinds.map(k => `${k} ${n(result.warns, k)}`).join(', ') || 'none'}); late bundles ${result.late.count} (max ${result.late.max.toFixed(3)} s); known: ${Object.entries(result.known).map(([k, v]) => `${k} × ${v}`).join(', ') || 'none'}; sclang exit ${JSON.stringify(result.exit)}`,
    '',
    '| track | load ms | events | swaps ok/reload/error | stem errors | NaN windows pre/post | peak pre | CPU peak % | synths start→max→end | stall max s | late |',
    '|---|---|---|---|---|---|---|---|---|---|---|',
    ...rows,
    '',
    ...result.fails.length ? ['**Failures**', '', ...result.fails.map(f => `- ${f.what}: ${f.text}`), ''] : [],
    ...result.warns.length ? ['**Warnings (first 30)**', '', ...result.warns.slice(0, 30).map(w => `- ${w.what}: ${w.text}`), ''] : [],
  ].join('\n')
  console.log('\n' + md)
  if (env.GITHUB_STEP_SUMMARY) fs.appendFileSync(env.GITHUB_STEP_SUMMARY, md + '\n')
  if (env.GITHUB_ACTIONS) {
    const esc = s => String(s).replace(/%/g, '%25').replace(/\r/g, '%0D').replace(/\n/g, '%0A')
    for (const f of result.fails.slice(0, 10)) console.log(`::error title=soak ${SHARD}/${SHARDS}: ${esc(f.what)}::${esc(f.text)}`)
    for (const k of warnKinds) console.log(`::warning title=soak ${SHARD}/${SHARDS}: ${esc(k)}::${n(result.warns, k)} × e.g. ${esc(result.warns.find(w => w.what === k).text)}`)
    for (const [k, v] of Object.entries(result.known)) console.log(`::warning title=soak ${SHARD}/${SHARDS}: known::${esc(k)} × ${v}`)
    // one line per track (annotations are what an agent without log access can read)
    for (const t of result.tracks) console.log(`::notice title=soak ${SHARD}/${SHARDS}: ${t.name}::load ${t.loadMs} ms, ${t.events} events, swaps ${t.swapOk}/${t.swapReload}/${t.swapError} (ok/reload/error), bpm ${t.bpmOk}, stem errors ${t.stemErrors}, NaN windows ${t.badPre}/${t.badPost} of ${t.windows} (monitors ${t.monitors}), denormal windows ${t.denorm}, peak pre ${t.peakPre}, CPU peak ${t.cpuPeak} % avg ${t.cpuAvg} %, synths ${t.synthsStart}→${t.synthsMax}→${t.synthsEnd}, stall ${t.stallMax} s, late ${t.late}`)
    const cpu = Math.max(0, ...result.tracks.map(t => Number(t.cpuPeak) || 0))
    const stall = Math.max(0, ...result.tracks.map(t => Number(t.stallMax) || 0))
    console.log(`::notice title=soak ${SHARD}/${SHARDS}: ${ok ? 'passed' : 'FAILED'}::${result.tracks.length} tracks, ${result.events} events, ${result.fails.length} failures, ${result.warns.length} warnings, late ${result.late.count} (max ${result.late.max.toFixed(3)} s), CPU peak ${cpu} %, stall max ${stall} s, known ${Object.values(result.known).reduce((a, b) => a + b, 0)}`)
  }
  return ok ? 0 : 1
}

if (process.argv[1] && fileURLToPath(import.meta.url) === path.resolve(process.argv[1])) {
  main().then(code => process.exit(code), error => { console.error(error); process.exit(1) })
}
