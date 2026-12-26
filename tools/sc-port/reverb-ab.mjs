// Reverb A/B (information for the user, not a pass / fail): the track option reverb (sc/lib/setup.scd: ir = the IR
// convolution, jp = JPverb, nh = NHHall) on the same 30 s of the 019 test copy (sc/tracks/019-lsd-opus-reverb/).
//   1. Bench (sc/tools/reverb-bench.scd): per reverb and 019 room an impulse response (tail length RT60 from the
//      Schroeder decay, T20 × 3; onset = the first sound above -40 dB of the peak) and the wet loudness of 3 s of pink
//      noise; CPU = render time of eight returns fed for 30 s, minus the same sources without a reverb.
//   2. Level, step one (the room): a reverbGain per orbit = each room's wet loudness of the algorithmic reverb below the
//      IR's, so the same send gives as much room as today's convolution in every room (the global Reverb knob drives
//      orbit 4, the 6.5 room); checked by a second bench pass with those gains (the leftover per room).
//   3. The track rendered once per reverb (sc/tools/render.scd, 16 bars at 134 BPM, then 2 s; faders up, the global
//      Reverb knob swept 0.25 → 0.75, every fader down at bar 13 so the tails ring out).
//   4. Level, step two (the mix): each render brought to the IR render's integrated loudness (EBU R128, ffmpeg).
// Writes <out>/019-reverb-<kind>.wav (32-bit float, loudness-matched), <out>/summary.md, <out>/results.json and the
// logs; prints the summary (and appends it to $GITHUB_STEP_SUMMARY). Needs sclang (SCLANG or the macOS app), ffmpeg.
// usage (in tools/): node sc-port/reverb-ab.mjs [--out <dir>] [--work <dir>] [--kinds ir,jp,nh] [--bars 16]
import fs from 'fs'
import os from 'os'
import path from 'path'
import { spawnSync } from 'child_process'
import { fileURLToPath } from 'url'

const here = path.dirname(fileURLToPath(import.meta.url))
const root = path.resolve(here, '..', '..')
export const SIZES = ['1.6', '4', '2.6', '6.5']   // 019's rooms, orbits 1-4
const TRACK = path.join(root, 'sc', 'tracks', '019-lsd-opus-reverb', '019-lsd-opus-reverb.track')
const FADERS = [5, 6, 7, 8, 9, 10, 53, 54, 55, 56, 57, 58]   // columns 1-6, Mode 1 and Mode 2

// a WAV file (PCM 16 / 24 / 32 bit or 32-bit float) as { rate, channels: [Float32Array, …] }
export function readWav(file) {
  const b = fs.readFileSync(file)
  if (b.toString('ascii', 0, 4) !== 'RIFF' || b.toString('ascii', 8, 12) !== 'WAVE') throw new Error(`${file}: not a WAV`)
  let pos = 12, fmt = null, data = null
  while (pos + 8 <= b.length) {
    const id = b.toString('ascii', pos, pos + 4)
    let size = b.readUInt32LE(pos + 4)
    if (id === 'fmt ') {
      fmt = { format: b.readUInt16LE(pos + 8), count: b.readUInt16LE(pos + 10), rate: b.readUInt32LE(pos + 12),
        bits: b.readUInt16LE(pos + 22) }
      if (fmt.format === 0xfffe) fmt.format = b.readUInt16LE(pos + 8 + 24)   // WAVE_FORMAT_EXTENSIBLE: the sub-format
    }
    if (id === 'data') {
      if (pos + 8 + size > b.length) size = b.length - pos - 8
      data = { start: pos + 8, size }
      break
    }
    pos += 8 + size + (size & 1)
  }
  if (!fmt || !data) throw new Error(`${file}: no fmt or data chunk`)
  const width = fmt.bits / 8, frames = Math.floor(data.size / (width * fmt.count))
  const channels = Array.from({ length: fmt.count }, () => new Float32Array(frames))
  const read = fmt.format === 3 ? o => b.readFloatLE(o)
    : fmt.bits === 16 ? o => b.readInt16LE(o) / 32768
    : fmt.bits === 24 ? o => b.readIntLE(o, 3) / 8388608
    : o => b.readInt32LE(o) / 2147483648
  for (let i = 0; i < frames; i++) {
    for (let c = 0; c < fmt.count; c++) channels[c][i] = read(data.start + (i * fmt.count + c) * width)
  }
  return { rate: fmt.rate, channels }
}

// an impulse response: RT60 from the Schroeder decay curve (T20 × 3, as sc/lib/mixer.scd's ~ce.reverbRt60 was
// measured) and the onset (ms after the impulse until the first sample above -40 dB of the peak); null when silent
export function decay({ rate, channels }) {
  const n = channels[0].length, energy = new Float64Array(n)
  let peak = 0
  for (let i = 0; i < n; i++) {
    for (const ch of channels) { energy[i] += ch[i] * ch[i]; peak = Math.max(peak, Math.abs(ch[i])) }
  }
  if (peak === 0) return { rt60: null, onsetMs: null, peakDb: null }
  let onset = 0
  while (onset < n && channels.every(ch => Math.abs(ch[onset]) < peak / 100)) onset++
  const edc = new Float64Array(n)
  for (let i = n - 1, sum = 0; i >= 0; i--) { sum += energy[i]; edc[i] = sum }
  const at = db => { const limit = edc[0] * 10 ** (db / 10); for (let i = 0; i < n; i++) if (edc[i] <= limit) return i / rate; return null }
  const t5 = at(-5), t25 = at(-25)
  return { rt60: t5 != null && t25 != null ? 3 * (t25 - t5) : null, onsetMs: 1000 * onset / rate,
    peakDb: 20 * Math.log10(peak) }
}

// integrated loudness (LUFS) and true peak (dBFS) of a file, EBU R128 (ffmpeg's ebur128 filter)
export function loudness(file) {
  const run = spawnSync('ffmpeg', ['-hide_banner', '-nostats', '-i', file, '-af', 'ebur128=peak=true', '-f', 'null', '-'],
    { encoding: 'utf8', maxBuffer: 256 << 20 })
  if (run.status !== 0) throw new Error(`ffmpeg failed on ${file}: ${(run.stderr ?? '').slice(-500)}`)
  const text = run.stderr
  const summary = text.slice(text.lastIndexOf('Summary:'))
  const num = re => { const m = summary.match(re); return m ? (m[1] === '-inf' ? -Infinity : Number(m[1])) : NaN }
  return { lufs: num(/I:\s*(-?[\d.]+|-inf) LUFS/), peak: num(/Peak:\s*(-?[\d.]+|-inf) dBFS/) }
}

// the scenario: faders up, the global Reverb knob (CC 28) swept from 0.25 to 0.75 over bars 1-12, every fader down at
// bar 13 (from the next note: the tails ring out); Tune and BPM in the middle (the track's start values)
export function scenario(kind, gainDb, bars = 16) {
  const cc = { 35: 0.5, 36: 0.5, 28: 0.25 }
  for (const f of FADERS) cc[f] = 0.8
  const events = []
  for (let bar = 1; bar <= 12; bar++) events.push({ t: bar, cc: 28, v: Number((0.25 + bar / 24).toFixed(4)) })
  for (const f of FADERS) events.push({ t: Math.min(13, bars - 1), cc: f, v: 0 })
  return { bpm: 134, cycles: bars, reverb: kind, reverbGain: gainDb, cc, events }
}

// the default room trims of ~ce.reverbTrim (sc/lib/mixer.scd): { jp: { '1.6': dB, …, mean: dB }, nh: … }
export function defaultTrims(text = fs.readFileSync(path.join(root, 'sc', 'lib', 'mixer.scd'), 'utf8')) {
  const out = {}
  for (const m of text.matchAll(/^\s*(\w+): Dictionary\[(.*?)\]/gm)) {
    out[m[1]] = Object.fromEntries([...m[2].matchAll(/(?:"([\d.]+)"|\\(\w+)) -> (-?[\d.]+)/g)].map(x => [x[1] ?? x[2], Number(x[3])]))
  }
  return out
}

const fmt = (x, digits = 1) => x == null || Number.isNaN(x) ? '–' : Number(x).toFixed(digits)

function findSclang() {
  if (process.env.SCLANG) return process.env.SCLANG
  const app = '/Applications/SuperCollider.app/Contents/MacOS/sclang'
  return fs.existsSync(app) ? app : 'sclang'
}

function runSclang(args, log, timeout) {
  const run = spawnSync(findSclang(), args, { encoding: 'utf8', timeout, maxBuffer: 256 << 20 })
  const out = `${run.stdout ?? ''}\n${run.stderr ?? ''}`
  fs.writeFileSync(log, out)
  return out
}

// lines of a log that tell of a PartConv error or a server out of real-time memory
const partConv = text => text.split('\n').filter(l => /PartConv/i.test(l)).length
const memory = text => text.split('\n').filter(l => /alloc failed|out of real time memory|RTAlloc/i.test(l)).length

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2)
  const opt = (name, dflt) => { const i = args.indexOf(name); return i < 0 ? dflt : args[i + 1] }
  const cwd = process.env.INIT_CWD ?? process.cwd()
  const out = path.resolve(cwd, opt('--out', 'reverb-ab'))
  const work = path.resolve(cwd, opt('--work', fs.mkdtempSync(path.join(os.tmpdir(), 'reverb-ab-'))))
  const kinds = opt('--kinds', 'ir,jp,nh').split(',')
  const bars = Number(opt('--bars', 16))
  if (!kinds.includes('ir')) kinds.unshift('ir')   // the reference for both level steps
  const bench = path.join(work, 'bench')
  for (const dir of [out, bench]) fs.mkdirSync(dir, { recursive: true })

  // 1. bench
  console.log(`bench: ${kinds.join(', ')} on the rooms ${SIZES.join(', ')} …`)
  const benchLog = runSclang([path.join(root, 'sc', 'tools', 'reverb-bench.scd'), bench, 'none', ...kinds],
    path.join(out, 'bench.log'), 1600e3)
  if (!/^BENCH DONE/m.test(benchLog)) {
    console.log(benchLog.split('\n').slice(-60).join('\n'))
    throw new Error('the bench failed (log: bench.log)')
  }
  const played = Object.fromEntries([...benchLog.matchAll(/^KIND (\S+) (\S+)/gm)].map(m => [m[1], m[2]]))
  const cpu = {}
  let cpuSeconds = 30.5   // the length of the CPU render (the bench prints it)
  for (const m of benchLog.matchAll(/^CPU (\S+) \d+ ([\d.]+) ([\d.]+)/gm)) {
    cpu[m[1]] = Math.min(cpu[m[1]] ?? Infinity, Number(m[2])); cpuSeconds = Number(m[3])
  }
  // the bench log's part per kind (between its BEGIN lines), for the PartConv and memory counts
  const benchPart = kind => benchLog.split(/^(?=BEGIN )/m).filter(p => p.startsWith(`BEGIN ${kind} `)).join('\n')
  const rooms = {}
  for (const kind of kinds) {
    rooms[kind] = SIZES.map(size => ({ size, ...decay(readWav(path.join(bench, `${kind}-imp-${size}.wav`))),
      wet: loudness(path.join(bench, `${kind}-noise-${size}.wav`)).lufs }))
  }
  // 2. level, step one: the room, one gain per orbit (orbit n = SIZES[n - 1]), then checked by a second bench pass
  const gain = {}, leftover = {}
  for (const kind of kinds) {
    gain[kind] = rooms[kind].map((r, i) => kind === 'ir' || !Number.isFinite(rooms.ir[i].wet - r.wet) ? 0
      : Number((rooms.ir[i].wet - r.wet).toFixed(1)))
  }
  const algo = kinds.filter(k => k !== 'ir')
  if (algo.length) {
    console.log('bench, check: the per-room gains …')
    const checkLog = runSclang([path.join(root, 'sc', 'tools', 'reverb-bench.scd'), bench,
      ...algo.map(k => `${k}=${gain[k].join(',')}`)], path.join(out, 'bench-check.log'), 600e3)
    if (!/^BENCH DONE/m.test(checkLog)) {
      console.log(checkLog.split('\n').slice(-60).join('\n'))
      throw new Error('the bench check failed (log: bench-check.log)')
    }
    for (const kind of algo) {
      leftover[kind] = SIZES.map((size, i) => loudness(path.join(bench, `${kind}-check-${size}.wav`)).lufs - rooms.ir[i].wet)
    }
  }
  const gainArg = kind => kind === 'ir' ? undefined : Object.fromEntries(gain[kind].map((g, i) => [String(i + 1), g]))

  // 3. the track, once per reverb
  const renders = {}
  for (const kind of kinds) {
    const scen = path.join(work, `${kind}.json`), prefix = path.join(work, kind)
    fs.writeFileSync(scen, JSON.stringify(scenario(kind, gainArg(kind), bars)))
    console.log(`render: ${kind} (reverbGain per orbit ${gain[kind].join(' / ')} dB) …`)
    const log = runSclang([path.join(root, 'sc', 'tools', 'render.scd'), TRACK, scen, prefix],
      path.join(out, `render-${kind}.log`), 1200e3)
    if (!/^rendered/m.test(log)) {
      console.log(log.split('\n').slice(-60).join('\n'))
      throw new Error(`the ${kind} render failed (log: render-${kind}.log)`)
    }
    renders[kind] = { played: log.match(/^reverb: (\S+)/m)?.[1], nrt: Number(log.match(/^nrt seconds ([\d.]+)/m)?.[1]),
      partConv: partConv(log), memory: memory(log), ...loudness(prefix + '.wav') }
  }
  // 4. level, step two: the mix, each render at the IR render's loudness
  const target = renders.ir.lufs
  for (const kind of kinds) {
    const r = renders[kind], file = path.join(out, `019-reverb-${kind}.wav`)
    r.match = Number.isFinite(r.lufs) && Number.isFinite(target) ? Number((target - r.lufs).toFixed(2)) : 0
    const run = spawnSync('ffmpeg', ['-hide_banner', '-loglevel', 'error', '-y', '-i', path.join(work, `${kind}.wav`),
      '-af', `volume=${r.match}dB`, '-c:a', 'pcm_f32le', file], { encoding: 'utf8' })
    if (run.status !== 0) throw new Error(`ffmpeg failed: ${run.stderr}`)
    r.matched = loudness(file).lufs
  }

  const name = { ir: 'IR convolution (today)', jp: 'JPverb', nh: 'NHHall' }
  const trims = defaultTrims()
  const seconds = (bars * 4 * 60 / 134 + 2).toFixed(1)
  const lines = [
    '## Reverb A/B: the 019 test copy (information, not a pass / fail)', '',
    `Same ${bars} bars of \`sc/tracks/019-lsd-opus-reverb\` (${seconds} s with the last 2 s), once per reverb. ` +
    'Faders at 80 %, the global Reverb knob swept 0.25 → 0.75 over bars 1-12, every fader down at bar 13 (tails).', '',
    '### The reverbs (bench: one return per room, impulse and pink noise)', '',
    `Rooms: ${SIZES.map((s, i) => `orbit ${i + 1} = ${s}`).join(', ')} (019's orbits; the global Reverb knob sends into orbit 4).`, '',
    `| reverb | played | RT60 per room (s) | onset (ms) | wet level vs IR (dB) | CPU per return (% of one core) |`,
    '|---|---|---|---|---|---|',
    ...kinds.map(kind => {
      const rs = rooms[kind]
      const wet = rs.map((r, i) => fmt(r.wet - rooms.ir[i].wet)).join(' / ')
      const per = cpu[kind] != null && cpu.none != null ? 100 * (cpu[kind] - cpu.none) / (cpuSeconds * 8) : null
      return `| ${name[kind] ?? kind} | ${played[kind] ?? '?'} | ${rs.map(r => fmt(r.rt60, 2)).join(' / ')} | ` +
        `${rs.map(r => fmt(r.onsetMs, 0)).join(' / ')} | ${wet} | ${fmt(per, 2)} |`
    }), '',
    `CPU: wall time of scsynth's offline render of eight returns (the four rooms twice) fed for 30 s (render ${cpuSeconds} s), ` +
    `best of two, minus the same noise without a reverb (${fmt(cpu.none, 2)} s), divided by ${cpuSeconds} s × 8; ` +
    `${kinds.map(k => `${k} ${fmt(cpu[k], 2)} s`).join(', ')}. Relative numbers: a CI runner core, not the Mac.`, '',
    '### Level match per room (step one)', '',
    '| reverb | reverbGain per room (dB) | leftover after it (dB) | default trim in mixer.scd (dB) |',
    '|---|---|---|---|',
    ...algo.map(kind => `| ${name[kind] ?? kind} | ${gain[kind].map(g => fmt(g)).join(' / ')} | ` +
      `${(leftover[kind] ?? []).map(x => fmt(x)).join(' / ')} | ${SIZES.map(s => fmt(trims[kind]?.[s])).join(' / ')} |`), '',
    'Leftover = the wet loudness with the gain, minus the IR\'s, measured again (0 = matched). Default trim: what a track ' +
    'without reverbGain gets (~ce.reverbTrim); the renders below use the measured gains.', '',
    '### The track renders', '',
    '| reverb | played | full render, scsynth (s) | loudness (LUFS) | true peak (dBFS) | match gain (dB) | matched (LUFS) | PartConv errors | memory errors |',
    '|---|---|---|---|---|---|---|---|---|',
    ...kinds.map(kind => {
      const r = renders[kind]
      return `| ${name[kind] ?? kind} | ${r.played ?? '?'} | ${fmt(r.nrt, 2)} | ${fmt(r.lufs)} | ${fmt(r.peak)} | ` +
        `${fmt(r.match, 2)} | ${fmt(r.matched)} | ${r.partConv} | ${r.memory} |`
    }), '',
    `Loudness matching, two steps: (1) the room: a reverbGain per orbit = the algorithmic reverb's wet loudness (EBU R128, ` +
    `pink noise through each room) below the IR's; (2) the mix: each render brought to the IR ` +
    `render's integrated loudness with ffmpeg (files \`019-reverb-<kind>.wav\`, 32-bit float).`,
    `PartConv errors in the bench: ${kinds.map(k => `${k} ${partConv(benchPart(k))}`).join(', ')}; ` +
    `memory errors in the bench: ${kinds.map(k => `${k} ${memory(benchPart(k))}`).join(', ')}.`, '',
  ]
  const summary = lines.join('\n')
  console.log(summary)
  fs.writeFileSync(path.join(out, 'summary.md'), summary + '\n')
  fs.writeFileSync(path.join(out, 'results.json'), JSON.stringify({ played, cpu, cpuSeconds, rooms, gain, leftover, trims, renders }, null, 2) + '\n')
  if (process.env.GITHUB_STEP_SUMMARY) fs.appendFileSync(process.env.GITHUB_STEP_SUMMARY, summary + '\n')
}
