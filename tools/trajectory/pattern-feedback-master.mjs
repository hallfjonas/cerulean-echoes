// Mastering new sounds (docs/features/pattern-feedback.md), without network or DOM: listens to a render of whole stems
// (sc/lib/feedback-render.scd) and says at which Brightness and at which level each one plays.
//   heard    { hit, whole, peak, tone }   hit: the loudest 200 ms, whole: the average of the pattern, both K-weighted in dB (as LUFS);
//            peak in dB; tone: where the sound mostly is, the middle of its K-weighted energy on a scale of octaves, in Hz
import fs from 'fs'

const SIZE = 2048, HOP = 1024
const db = x => 10 * Math.log10(Math.max(x, 1e-14))
const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v))

// a WAV of 32 bit floats: { rate, channels, data (interleaved) }
export const readWav = file => {
  const bytes = fs.readFileSync(file), view = new DataView(bytes.buffer, bytes.byteOffset, bytes.length)
  const tag = at => bytes.toString('latin1', at, at + 4)
  if (tag(0) !== 'RIFF' || tag(8) !== 'WAVE') throw new Error('not a WAV file')
  let format = null
  for (let at = 12; at + 8 <= bytes.length;) {
    const size = view.getUint32(at + 4, true), from = at + 8
    if (tag(at) === 'fmt ') format = { channels: view.getUint16(from + 2, true), rate: view.getUint32(from + 4, true), bits: view.getUint16(from + 14, true) }
    if (tag(at) === 'data') {
      if (format?.bits !== 32) throw new Error('not a WAV of floats')
      const count = Math.floor(Math.min(size, bytes.length - from) / 4), data = new Float32Array(count)
      Buffer.from(data.buffer).set(bytes.subarray(from, from + count * 4))
      return { ...format, data }
    }
    at = from + size + size % 2
  }
  throw new Error('a WAV file without sound')
}

// the power spectrum of two real signals at once (an FFT of a + ib holds both)
const COS = Float64Array.from({ length: SIZE / 2 }, (_, i) => Math.cos(2 * Math.PI * i / SIZE)), SIN = COS.map((_, i) => Math.sin(2 * Math.PI * i / SIZE))
const WINDOW = Float64Array.from({ length: SIZE }, (_, i) => 0.5 - 0.5 * Math.cos(2 * Math.PI * i / SIZE))
const fft = (re, im) => {
  for (let i = 1, j = 0; i < SIZE; i++) {
    let bit = SIZE >> 1
    for (; j & bit; bit >>= 1) j ^= bit
    j ^= bit
    if (i < j) { [re[i], re[j]] = [re[j], re[i]]; [im[i], im[j]] = [im[j], im[i]] }
  }
  for (let size = 2; size <= SIZE; size *= 2) {
    const half = size / 2, skip = SIZE / size
    for (let from = 0; from < SIZE; from += size) for (let k = 0; k < half; k++) {
      const c = COS[k * skip], s = -SIN[k * skip], a = from + k, b = a + half
      const x = re[b] * c - im[b] * s, y = re[b] * s + im[b] * c
      re[b] = re[a] - x; im[b] = im[a] - y; re[a] += x; im[a] += y
    }
  }
}
// how much the ear counts a frequency (the K curve of LUFS: no rumble, a little more above 1.5 kHz)
const weight = f => (f * f / (f * f + 38 * 38)) ** 2 * 10 ** (0.4 / (1 + (1500 / Math.max(f, 1)) ** 2))

// channels left and left + 1 of a WAV between two times (seconds)
export const listen = ({ rate, channels, data }, { left = 0, from = 0, to = Infinity } = {}) => {
  const start = Math.round(from * rate), end = Math.min(data.length / channels, Number.isFinite(to) ? Math.round(to * rate) : Infinity)
  const re = new Float64Array(SIZE), im = new Float64Array(SIZE), frames = [], weights = Array.from({ length: SIZE / 2 }, (_, i) => weight(i * rate / SIZE))
  let peak = 0, energy = 0, octaves = 0
  for (let i = start; i < end; i++) peak = Math.max(peak, Math.abs(data[i * channels + left]), Math.abs(data[i * channels + left + 1]))
  // a window's mean power, from the spectrum: the sum over both halves / (SIZE x the window's own power)
  const scale = 2 / (SIZE * WINDOW.reduce((sum, w) => sum + w * w, 0))
  for (let at = start - HOP; at < end; at += HOP) {
    for (let i = 0; i < SIZE; i++) {
      const n = at + i, inside = n >= start && n < end
      re[i] = inside ? data[n * channels + left] * WINDOW[i] : 0
      im[i] = inside ? data[n * channels + left + 1] * WINDOW[i] : 0
    }
    fft(re, im)
    let sum = 0
    for (let i = 1; i < SIZE / 2; i++) {
      // |L|² + |R|² = (|Z(i)|² + |Z(−i)|²) / 2
      const power = weights[i] * scale * (re[i] ** 2 + im[i] ** 2 + re[SIZE - i] ** 2 + im[SIZE - i] ** 2) / 2
      sum += power
      octaves += power * Math.log2(i * rate / SIZE)
    }
    energy += sum
    frames.push(sum)
  }
  const long = Math.max(1, Math.round(0.2 * rate / HOP))
  let hit = 0
  for (let i = 0; i + long <= frames.length; i++) hit = Math.max(hit, frames.slice(i, i + long).reduce((a, b) => a + b, 0) / long)
  return { hit: db(hit), whole: db(energy / frames.length), peak: 2 * db(peak), tone: energy > 1e-12 ? 2 ** (octaves / energy) : 0 }
}

// a render's stems: { start: [Brightness where the knob starts, per stem], settings: [Brightness …], seconds } as SuperCollider told it →
// per stem { start, settings: [{ at, hit, whole, peak, tone }] by Brightness }
const short = v => Math.round(v * 10) / 10
export const listenAll = (wav, { start, settings, seconds }) => start.map((home, i) => {
  const heard = [...settings, home].map((at, n) => ({ at, ...listen(wav, { left: 2 * i, from: n * seconds, to: (n + 1) * seconds }) }))
  const once = heard.filter((x, n) => heard.findIndex(y => y.at === x.at) === n).sort((a, b) => a.at - b.at)
  return { start: home, settings: once.map(({ at, hit, whole, peak, tone }) => ({ at, hit: short(hit), whole: short(whole), peak: short(peak), tone: Math.round(tone) })) }
})

// between two settings that were heard
const between = (settings, at) => {
  const next = settings.findIndex(s => s.at >= at)
  if (next <= 0) return settings[next < 0 ? settings.length - 1 : 0]
  const a = settings[next - 1], b = settings[next], x = (at - a.at) / (b.at - a.at), mix = key => a[key] + (b[key] - a[key]) * x
  return { at, hit: mix('hit'), whole: mix('whole'), peak: mix('peak'), tone: 2 ** (Math.log2(Math.max(a.tone, 1)) * (1 - x) + Math.log2(Math.max(b.tone, 1)) * x) }
}
// The place of Brightness nearest to where the knob starts at which the sound is within range ([low, high] Hz); none is: where it comes closest
export const bestBrightness = ({ start, settings }, range) => {
  if (!range) return start
  const off = at => { const { tone } = between(settings, at); return Math.max(0, Math.log2(range[0] / Math.max(tone, 1)), Math.log2(Math.max(tone, 1) / range[1])) }
  const places = [start, ...Array.from({ length: 101 }, (_, i) => i / 100)].map(at => ({ at, off: Math.round(off(at) * 20) / 20 }))
  return places.reduce((best, p) => p.off < best.off || (p.off === best.off && Math.abs(p.at - start) < Math.abs(best.at - start)) ? p : best).at
}
// Half the loudest hit, half the whole pattern: a busy stem comes down, a sparse one up. A typical pattern of the track's own sounds
// averages 4.5 dB below its loudest hit, so for one like that this is the loudness of the hit, on the scale of the column's level.
const TYPICAL = 4.5, PEAK = -3
export const gainFor = ({ settings }, at, level) => {
  const { hit, whole, peak } = between(settings, at)
  return short(clamp(Math.min(level - (hit + whole + TYPICAL) / 2, PEAK - peak), -40, 40))
}
