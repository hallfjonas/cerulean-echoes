// Crackle scan: finds clicks in a render. A click is a sudden burst of high frequencies (above ~6 kHz) in a few
// milliseconds: the signal is high-passed, its level measured in short windows (2.7 ms), and a window counts when it
// is well above both the level just before it (the loudest window of the last 20 ms: a buzzy note repeats its burst
// every pitch period, so it does not count) and the level around it (the median of the half second before and after),
// and above a floor. Windows closer than 10 ms are one click. A tool and PR evidence (e.g. the BPM crackle, PR #212),
// not a test: no sound measuring in `npm test`.
// usage (in tools/): node sc-port/crackle-scan.mjs <file.wav | file.wav=reference.wav …> [options]
//   file.wav=reference.wav: leave out every click that the reference (the same render without the knob moves) has
//   within ±5 ms (--ref-ms): what is left comes from the moves, not from the notes
//   --hp 6000: high-pass corner (Hz); --win 2.67: window (ms); --rise 10: dB above both baselines;
//   --prior 20: the "just before" span (ms); --gap 10: windows closer than this are one click (ms);
//   --floor -90: dBFS a click must reach; --floors -90,-80: count columns at these levels in --md;
//   --from/--to: seconds; --windows 6-7.5,10-11.6: also count (and find the loudest click) inside these time ranges;
//   --list 20: clicks listed per file; --json: one JSON object per file; --md: a Markdown table of all files;
//   --save16 <out.wav>: write the (one) file as 16-bit PCM, mono when its channels are equal (a smaller WAV to share).
// node sc-port/crackle-scan.mjs --make-scenarios <dir>: writes the BPM sweep scenarios (019-bpm-sweep.json,
//   019-bpm-steady.json; sc/tools/render.scd and sc/tools/crackle-clean.scd read them).
// WAV: PCM 16/24/32-bit or 32/64-bit float, also WAVE_FORMAT_EXTENSIBLE. No packages.
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'

// --- WAV ---------------------------------------------------------------------------------------------------------
export function readWav(file) {
  const b = fs.readFileSync(file)
  if (b.toString('ascii', 0, 4) !== 'RIFF' || b.toString('ascii', 8, 12) !== 'WAVE') throw new Error(`${file}: not a WAV`)
  let fmt = null, data = null
  for (let p = 12; p + 8 <= b.length;) {
    const id = b.toString('ascii', p, p + 4), size = b.readUInt32LE(p + 4)
    if (id === 'fmt ') {
      let format = b.readUInt16LE(p + 8)
      const bits = b.readUInt16LE(p + 22)
      if (format === 0xfffe) format = b.readUInt16LE(p + 32)   // extensible: the sub-format's first two bytes
      fmt = { format, channels: b.readUInt16LE(p + 10), rate: b.readUInt32LE(p + 12), bits }
    } else if (id === 'data') {
      // a render cut short may claim more data than the file has
      data = { start: p + 8, size: Math.min(size, b.length - p - 8) }
    }
    p += 8 + size + (size & 1)
  }
  if (!fmt || !data) throw new Error(`${file}: no fmt or data chunk`)
  const { format, channels, rate, bits } = fmt, bytes = bits / 8, frames = Math.floor(data.size / (bytes * channels))
  const ch = Array.from({ length: channels }, () => new Float32Array(frames))
  const read = format === 3
    ? (bits === 64 ? o => b.readDoubleLE(o) : o => b.readFloatLE(o))
    : bits === 16 ? o => b.readInt16LE(o) / 32768
      : bits === 24 ? o => b.readIntLE(o, 3) / 8388608
        : bits === 32 ? o => b.readInt32LE(o) / 2147483648
          : null
  if (!read || (format !== 1 && format !== 3)) throw new Error(`${file}: unsupported WAV (format ${format}, ${bits} bit)`)
  for (let i = 0, o = data.start; i < frames; i++) for (let c = 0; c < channels; c++, o += bytes) ch[c][i] = read(o)
  return { rate, channels: ch }
}

export function writeWav16(file, rate, channels) {
  const n = channels[0].length, k = channels.length, b = Buffer.alloc(44 + n * k * 2)
  b.write('RIFF', 0, 'ascii'); b.writeUInt32LE(36 + n * k * 2, 4); b.write('WAVEfmt ', 8, 'ascii')
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(k, 22); b.writeUInt32LE(rate, 24)
  b.writeUInt32LE(rate * k * 2, 28); b.writeUInt16LE(k * 2, 32); b.writeUInt16LE(16, 34)
  b.write('data', 36, 'ascii'); b.writeUInt32LE(n * k * 2, 40)
  for (let i = 0, o = 44; i < n; i++) for (let c = 0; c < k; c++, o += 2) {
    b.writeInt16LE(Math.max(-32768, Math.min(32767, Math.round(channels[c][i] * 32767))), o)
  }
  fs.writeFileSync(file, b)
}

// --- the scan ----------------------------------------------------------------------------------------------------
// 4th-order Butterworth high-pass: two biquads (RBJ cookbook) with the Butterworth Qs
function highPass(x, rate, hz) {
  let y = x
  for (const q of [0.5411961, 1.3065630]) {
    const w = 2 * Math.PI * hz / rate, a = Math.sin(w) / (2 * q), cw = Math.cos(w), a0 = 1 + a
    const b0 = (1 + cw) / 2 / a0, b1 = -(1 + cw) / a0, b2 = b0, a1 = -2 * cw / a0, a2 = (1 - a) / a0
    const out = new Float64Array(y.length)
    let x1 = 0, x2 = 0, y1 = 0, y2 = 0
    for (let i = 0; i < y.length; i++) {
      const v = b0 * y[i] + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
      x2 = x1; x1 = y[i]; y2 = y1; y1 = v; out[i] = v
    }
    y = out
  }
  return y
}

const db = x => x > 1e-8 ? 20 * Math.log10(x) : -160
const median = a => { const s = Float64Array.from(a).sort(); return s.length ? s[s.length >> 1] : -160 }

export function scan(wav, { hp = 6000, win = 2.67, rise = 10, floor = -90, from = 0, to = Infinity, prior = 20, gap = 10 } = {}) {
  const { rate, channels } = wav
  const n = channels[0].length, i0 = Math.max(0, Math.round(from * rate)), i1 = Math.min(n, Math.round(Math.min(to, n / rate) * rate))
  const w = Math.max(16, Math.round(win / 1000 * rate)), nw = Math.max(0, Math.floor((i1 - i0) / w))
  // per window: the loudest channel's high-passed RMS (dBFS); also the overall RMS and peak of the plain signal.
  // The whole channel is filtered, then sliced: a filter started at --from would ring like a click.
  const lev = new Float64Array(nw).fill(-160)
  let sum = 0, peak = 0, hfSum = 0
  for (const x of channels) {
    const h = highPass(x, rate, hp).subarray(i0, i1)
    let hs = 0
    for (let k = 0; k < nw; k++) {
      let s = 0
      for (let i = k * w; i < (k + 1) * w; i++) s += h[i] * h[i]
      hs += s
      lev[k] = Math.max(lev[k], db(Math.sqrt(s / w)))
    }
    hfSum = Math.max(hfSum, hs)
    for (let i = i0; i < i1; i++) { sum += x[i] * x[i]; peak = Math.max(peak, Math.abs(x[i])) }
  }
  // baselines: the median of ±0.5 s (a step of a few windows: medians change slowly) and the loudest window of the
  // last `prior` ms; a window counts when it is `rise` dB above the larger of the two
  const half = Math.round(0.5 * rate / w), step = Math.max(1, Math.round(half / 8)), base = new Float64Array(nw)
  for (let k = 0; k < nw; k += step) {
    const m = median(lev.subarray(Math.max(0, k - half), Math.min(nw, k + half + 1)))
    for (let j = k; j < Math.min(nw, k + step); j++) base[j] = m
  }
  const back = Math.max(1, Math.round(prior / 1000 * rate / w)), gapW = Math.max(1, Math.round(gap / 1000 * rate / w))
  const clicks = []
  let cur = null
  for (let k = 0; k < nw; k++) {
    let before = -160
    for (let j = Math.max(0, k - back); j < k; j++) before = Math.max(before, lev[j])
    // in the first `prior` ms of a click, compare with what was before it (else its own first window hides the
    // rest); later the click's own level is the reference, so a note that starts and holds is one short click
    if (cur && k - cur.lastK <= gapW && k - cur.startK <= back) before = Math.min(before, cur.before)
    const ref = Math.max(base[k], before), hit = lev[k] > floor && lev[k] > ref + rise
    if (!hit) continue
    const t = (i0 + k * w) / rate
    if (cur && k - cur.lastK <= gapW) {
      cur.lastK = k; cur.end = t + w / rate
      if (lev[k] > cur.level) { cur.level = lev[k]; cur.rise = lev[k] - ref }
    } else {
      cur = { t, end: t + w / rate, level: lev[k], rise: lev[k] - ref, lastK: k, startK: k, before }
      clicks.push(cur)
    }
  }
  const len = (i1 - i0) / rate
  return {
    seconds: len, rate, channels: channels.length,
    rmsDb: db(Math.sqrt(sum / Math.max(1, (i1 - i0) * channels.length))), peakDb: db(peak),
    hfRmsDb: db(Math.sqrt(hfSum / Math.max(1, nw * w))),
    clicks: clicks.map(({ t, end, level, rise }) => ({ t: +t.toFixed(3), ms: +((end - t) * 1000).toFixed(1), level: +level.toFixed(1), rise: +rise.toFixed(1) })),
  }
}

// the clicks of `r` with no click of the reference `ref` within ±ms
export function notIn(r, ref, ms = 5) {
  const ts = ref.clicks.map(c => c.t), tol = ms / 1000
  return { ...r, clicks: r.clicks.filter(c => !ts.some(t => Math.abs(t - c.t) <= tol)) }
}

// count, loudest and the clicks themselves, inside time ranges (null = everywhere) and at or above a level
export function summary(clicks, windows = null, minLevel = -Infinity) {
  const cs = clicks.filter(c => c.level >= minLevel && (!windows || windows.some(([a, b]) => c.t >= a && c.t < b)))
  return { count: cs.length, loudest: cs.length ? Math.max(...cs.map(c => c.level)) : null, clicks: cs }
}

// --- the BPM sweep scenarios -------------------------------------------------------------------------------------
// 019's BPM knob (global knob 3, CC 36): BPM = round(134 + (v − 0.5) × 40). The knob moves in MIDI steps (1/127),
// one message per step, like a hand on the LC; times in seconds, converted to bars at 134 BPM (the render's own clock
// stays at 134: only the echo times follow the knob, which is what the scan is about).
// 0-6 s steady 134 · 6-6.5 fast up to 154 · 10-10.6 fast down to 114 · 14-22 slow up to 134 ·
// 26-32 wiggle 134 ↔ 138 (three times, 1 s each way) · 32-43 steady (the tail)
export function sweepScenario({ bpm = 134, steady = false } = {}) {
  const bar = 240 / bpm, events = []
  let v = 0.5
  const move = (t0, t1, to) => {
    const steps = Math.round(Math.abs(to - v) * 127)
    for (let i = 1; i <= steps; i++) {
      const t = t0 + (t1 - t0) * i / steps
      events.push({ t: +(t / bar).toFixed(5), cc: 36, v: +(v + (to - v) * i / steps).toFixed(5) })
    }
    v = to
  }
  if (!steady) {
    move(6, 6.5, 1); move(10, 10.6, 0); move(14, 22, 0.5)
    for (let i = 0; i < 3; i++) { move(26 + 2 * i, 27 + 2 * i, 0.6); move(27 + 2 * i, 28 + 2 * i, 0.5) }
  }
  // the track's columns: bass line (1:4, fader CC 8) and pump pad (2:1, fader CC 53), both sustained and with little
  // high end of their own; Delay (global knob, CC 27) up, so everything goes through orbit 4's echo
  return {
    title: steady ? 'BPM steady' : 'BPM sweep',
    about: steady ? '019 at a steady 134 BPM, delay up: the echo must sound as before'
      : '019 BPM knob: fast up, fast down, slow up, a wiggle; delay up: clicks when the echo time moves',
    bpm, cycles: 24, feedback: 0.45,
    cc: { 8: 0.7, 53: 0.7, 27: 0.8, 35: 0.5, 36: 0.5 },
    events,
  }
}

// --- CLI ---------------------------------------------------------------------------------------------------------
const isMain = process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)
if (isMain) {
  const args = process.argv.slice(2)
  const valued = ['--hp', '--win', '--rise', '--floor', '--floors', '--from', '--to', '--prior', '--gap', '--ref-ms',
    '--windows', '--list', '--save16', '--make-scenarios']
  const opt = (name, dflt) => { const i = args.indexOf(name); return i < 0 ? dflt : args[i + 1] }
  const files = args.filter((a, i) => !a.startsWith('--') && !valued.includes(args[i - 1]))
  if (opt('--make-scenarios')) {
    const dir = opt('--make-scenarios')
    for (const [name, steady] of [['019-bpm-sweep', false], ['019-bpm-steady', true]]) {
      fs.writeFileSync(path.join(dir, `${name}.json`), JSON.stringify(sweepScenario({ steady })) + '\n')
      console.log(`wrote ${path.join(dir, `${name}.json`)}`)
    }
    process.exit(0)
  }
  if (!files.length) { console.error('usage: node sc-port/crackle-scan.mjs <file.wav | file.wav=reference.wav …> [--floor -90] [--windows a-b,…] [--json] [--md]'); process.exit(2) }
  const o = {
    hp: Number(opt('--hp', 6000)), win: Number(opt('--win', 2.67)), rise: Number(opt('--rise', 10)),
    floor: Number(opt('--floor', -90)), from: Number(opt('--from', 0)), to: Number(opt('--to', Infinity)),
    prior: Number(opt('--prior', 20)), gap: Number(opt('--gap', 10)),
  }
  const list = Number(opt('--list', 20)), refMs = Number(opt('--ref-ms', 5))
  const windows = opt('--windows') ? opt('--windows').split(',').map(w => w.split('-').map(Number)) : null
  const floors = (opt('--floors') ?? String(o.floor)).split(',').map(Number)
  const rows = []
  for (const arg of files) {
    const [f, refFile] = fs.existsSync(arg) ? [arg] : arg.split('=')
    const wav = readWav(f)
    let r = scan(wav, o)
    if (refFile) r = notIn(r, scan(readWav(refFile), o), refMs)
    const name = path.basename(f) + (refFile ? ` minus ${path.basename(refFile)}` : '')
    const all = summary(r.clicks), inW = windows && summary(r.clicks, windows)
    rows.push({ file: name, ...r, loudest: all.loudest, ...(windows ? { inWindows: inW.count, loudestInWindows: inW.loudest } : {}) })
    if (opt('--save16')) {
      const [a, b] = wav.channels, same = b && a.every((x, i) => Math.abs(x - b[i]) < 1e-6)
      writeWav16(opt('--save16'), wav.rate, same ? [a] : wav.channels)
    }
    if (args.includes('--json')) { console.log(JSON.stringify(rows.at(-1))); continue }
    if (args.includes('--md')) continue
    const fmt = x => x === null ? '-' : x.toFixed(1)
    console.log(`${name}: ${all.count} clicks, loudest ${fmt(all.loudest)} dBFS` +
      (windows ? `; in ${opt('--windows')} s: ${inW.count}, loudest ${fmt(inW.loudest)} dBFS` : '') +
      ` (above ${o.hp} Hz, floor ${o.floor} dBFS); ${r.seconds.toFixed(1)} s, level ${r.rmsDb.toFixed(1)} dBFS RMS, ` +
      `peak ${r.peakDb.toFixed(1)} dBFS, high end ${r.hfRmsDb.toFixed(1)} dBFS RMS`)
    for (const c of r.clicks.slice(0, list)) console.log(`  ${c.t.toFixed(3)} s  ${c.level.toFixed(1)} dBFS  +${c.rise.toFixed(1)} dB  ${c.ms} ms`)
    if (r.clicks.length > list) console.log(`  … ${r.clicks.length - list} more`)
  }
  if (args.includes('--md')) {
    const when = cs => {
      // the clicks grouped by whole second: "6s×12 10s×3"
      const by = new Map()
      for (const c of cs) by.set(Math.floor(c.t), (by.get(Math.floor(c.t)) ?? 0) + 1)
      const s = [...by].map(([t, k]) => `${t}s${k > 1 ? `×${k}` : ''}`)
      return s.length > 12 ? `${s.slice(0, 12).join(' ')} …` : s.join(' ') || '-'
    }
    const fmt = x => x === null ? '-' : x.toFixed(1)
    const scope = windows ? ` (in ${opt('--windows')} s)` : ''
    console.log(`| file | ${floors.map(f => `clicks ≥ ${f} dBFS${scope}`).join(' | ')} | loudest${scope} (dBFS) | level (dBFS RMS) | when${scope} |`)
    console.log(`|---|${floors.map(() => '---:|').join('')}---:|---:|---|`)
    for (const r of rows) {
      const counts = floors.map(f => summary(r.clicks, windows, f).count)
      const s = summary(r.clicks, windows)
      console.log(`| ${r.file} | ${counts.join(' | ')} | ${fmt(s.loudest)} | ${r.rmsDb.toFixed(1)} | ${when(s.clicks)} |`)
    }
  }
}
