// The Tides page (#tides): a full-screen dashboard of the five layers of tides.mjs, drawn as water, live from
// /sc/events. Its own picker plays a track, an auto-perform script or take, or replays a recording's script or take
// through the player's actions ({ play, playScript, stop }), so everything it shows is what SC plays now.
// docs/features/tides.md
import { createTides, LAYERS } from './tides.mjs'

const SEED = 0x7e1d5, W16 = [0, 0.85, 0.4, 0.85], TAU = 2 * Math.PI
const hash = (n, salt) => {
  let h = Math.imul(n ^ SEED, 0x9e3779b1) ^ Math.imul(salt + 1, 0x85ebca6b)
  h ^= h >>> 15; h = Math.imul(h, 0x2c1b3c6d); h ^= h >>> 12; h = Math.imul(h, 0x297a2d39); h ^= h >>> 15
  return (h >>> 0) / 4294967296
}
const RIPPLES = [0, 1, 2, 3].map(i => ({ a: 0.25 + 0.3 * hash(i, 50), k: 1.5 + 6 * hash(i, 51),
  f: (hash(i, 52) - 0.5) * 1.4, p: TAU * hash(i, 53) }))

const funkEvents = s => {
  const events = [], last = Math.floor(s.beat * 4), first = Math.floor((s.beat - 1.5 / s.beatSec) * 4)
  for (let n = first; n <= last + 1; n++) {
    if (hash(n, 1) >= s.v * W16[((n % 4) + 4) % 4]) continue
    const age = (s.beat - (n + 0.4 * s.v * (hash(n, 2) - 0.5)) / 4) * s.beatSec
    if (age < 0 || age > 1.4) continue
    events.push({ n, age, x: 0.08 + 0.84 * hash(n, 3), a: s.h * (0.05 + 0.1 * s.v) * (0.6 + 0.4 * hash(n, 4)) })
  }
  return events
}

// the surface of each layer's band of water: y(x) for x around 0..1, s = { t seconds, beat, beatSec, v 0..1, h height }
const SURFACE = {
  tension: (x, s) => {
    const v = s.v, z = Math.sin(Math.PI * (2 + 12 * v) * x) * Math.cos(TAU * (0.35 + 2.6 * v) * s.t)
    const calm = 1 - Math.exp(-(((x - 0.5) / (0.04 + 0.3 * (1 - v))) ** 4))
    return s.h * (0.2 * v + 0.07 * (0.3 + v) * calm * Math.sign(z) * Math.abs(z) ** (1 - 0.55 * v))
  },
  energy: (x, s) => {
    const v = s.v, hit = 1 + 0.8 * v * Math.exp(-6 * (((s.beat % 1) + 1) % 1))
    return s.h * 0.12 * (0.12 + 0.88 * v) * hit * (Math.sin(TAU * (2.2 * x - 0.21 * s.t))
      + 0.55 * Math.sin(TAU * (5.3 * x + 0.35 * s.t) + 1) + 0.25 * Math.sin(TAU * (11.7 * x - 0.62 * s.t) + 2))
  },
  drive: (x, s) => {
    const v = s.v, c = 0.07 + 0.45 * v, a = s.h * 0.32 * (0.08 + 0.92 * v), w = 0.025 / Math.sqrt(0.15 + v)
    let y = 0.18 * a * Math.sin(TAU * 2.5 * (x - c * s.t))
    const n0 = Math.floor(s.beat), span = 1.3 / c / s.beatSec
    for (let n = n0; n > n0 - span - 1; n--) y += a / Math.cosh((x - (-0.05 + c * (s.beat - n) * s.beatSec)) / w) ** 2
    return y
  },
  groove: (x, s) => {
    const v = s.v, sw = 0.5 + 0.17 * v, u = ((s.beat % 1) + 1) % 1
    const phase = (Math.floor(s.beat) + (u < sw ? 0.5 * u / sw : 0.5 + 0.5 * (u - sw) / (1 - sw))) / 2
    const loose = RIPPLES.reduce((sum, g) => sum + g.a * Math.sin(TAU * (g.k * x - g.f * s.t) + g.p), 0)
    return s.h * 0.16 * (0.3 + 0.7 * v) * (v * Math.sin(TAU * (1.1 * x - phase)) + (1 - v) * loose)
  },
  funk: (x, s) => {
    let y = 0.03 * s.h * s.v * Math.sin(TAU * 9 * x - 7 * s.t) * Math.sin(TAU * 3.3 * x + 2 * s.t)
    for (const e of s.events) {
      const d = Math.abs(x - e.x)
      y += e.a * Math.exp(-3 * e.age) * Math.exp(-((d / (0.02 + 0.25 * e.age)) ** 2)) * Math.cos(60 * d - 16 * e.age)
    }
    return y
  },
}

const rgbOf = hex => {
  const n = parseInt(String(hex).trim().replace('#', ''), 16) || 0
  return [n >> 16 & 255, n >> 8 & 255, n & 255]
}
const DEPTH_ORDER = ['funk', 'groove', 'drive', 'tension', 'energy'], PERSPECTIVE = 1.2, SHADE_STOPS = 48
const make = (tag, className, text) => Object.assign(document.createElement(tag), { className },
  text === undefined ? {} : { textContent: text })

export const mountTides = ({ stage, catalogue, actions }) => {
  const tides = createTides()
  const options = { labels: true, contours: true, contourAlpha: 1, rows: 64, sampling: 4 }
  const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches
  stage.innerHTML = `
    <div class="td-bar">
      <select class="td-track" aria-label="Track"></select>
      <div class="td-seg" role="group" aria-label="Source">
        <button data-src="live" aria-pressed="true">Live</button>
        <button data-src="script" aria-pressed="false">Auto-perform</button>
        <button data-src="rec" aria-pressed="false">Recording</button>
      </div>
      <select class="td-item" aria-label="Script or recording" hidden></select>
      <button class="td-play">Play</button><button class="td-stop">Stop</button>
      <span class="td-status"></span><span class="grow"></span>
      <button class="td-proj" title="Only the water, full screen (Esc leaves)">Projection</button>
    </div>
    <div class="td-main">
      <canvas class="td-sea" role="img" 
        aria-label="Water seen from an angle: Energy at the back, Tension, Drive, Groove, Funk at the front"></canvas>
      <div class="td-cards"></div>
    </div>
    <div class="td-foot">
      <canvas class="td-spec" aria-label="Master spectrum"></canvas>
      <div class="td-stems"></div>
    </div>`
  const $ = selector => stage.querySelector(selector)
  const sea = $('.td-sea'), spec = $('.td-spec'), seaCtx = sea.getContext('2d'), specCtx = spec.getContext('2d')
  const shown = Object.fromEntries(LAYERS.map(layer => [layer.id, true]))
  const cards = LAYERS.map(layer => {
    const card = make('section', 'td-card')
    card.style.setProperty('--c', `var(--t-${layer.id})`)
    card.innerHTML = `<label><input type="checkbox" checked> <b>${layer.name}</b> <span class="dim">${layer.def}</span></label>
      <output>0.00</output><canvas class="td-spark"></canvas>
      <details><summary>how it is measured</summary><p>${layer.formula}</p><p class="dim">${layer.water}</p></details>`
    card.querySelector('input').onchange = event => { shown[layer.id] = event.target.checked }
    $('.td-cards').append(card)
    return { layer, out: card.querySelector('output'), spark: card.querySelector('.td-spark') }
  })

  let source = 'live', recordings = []
  const liveEntries = () => catalogue().filter(entry => entry.kind === 'live')
  const fillTracks = () => {
    const keep = $('.td-track').value
    $('.td-track').replaceChildren(...liveEntries().map(entry => new Option(entry.label, entry.id)))
    if (liveEntries().some(entry => entry.id === keep)) $('.td-track').value = keep
  }
  const fillItems = async () => {
    const track = $('.td-track').value, item = $('.td-item')
    item.hidden = source === 'live'
    if (source === 'script') {
      const scripts = liveEntries().find(entry => entry.id === track)?.scripts ?? []
      item.replaceChildren(...scripts.map(id => new Option(id.startsWith('takes/') ? `take ${id.slice(6)}` : id, id)))
    } else if (source === 'rec') {
      recordings = await fetch('recording/' + encodeURIComponent(track), { cache: 'no-store' })
        .then(r => r.ok ? r.json() : []).catch(() => [])
      item.replaceChildren(...recordings.map(rec => Object.assign(new Option(
        `${rec.name} · ${Math.round(rec.seconds)} s${rec.replay ? '' : ' · nothing to replay'}`, rec.name),
      { disabled: !rec.replay })))
      const first = recordings.find(rec => rec.replay)
      if (first) item.value = first.name
    }
    $('.td-play').disabled = source !== 'live' && !item.value
  }
  for (const button of stage.querySelectorAll('[data-src]')) button.onclick = () => {
    source = button.dataset.src
    for (const other of stage.querySelectorAll('[data-src]')) other.setAttribute('aria-pressed', String(other === button))
    fillItems()
  }
  $('.td-track').onchange = fillItems
  $('.td-item').onchange = () => { $('.td-play').disabled = !$('.td-item').value }
  $('.td-play').onclick = () => {
    const track = $('.td-track').value, item = $('.td-item').value
    if (source === 'live') return actions.play(track)
    if (source === 'script') return actions.playScript(track, item)
    const replay = recordings.find(rec => rec.name === item)?.replay
    if (replay) actions.playScript(track, replay)
  }
  $('.td-stop').onclick = () => actions.stop()
  const project = on => {
    stage.classList.toggle('projection', on)
    document.body.classList.toggle('tides-projection', on)
  }
  $('.td-proj').onclick = () => {
    project(true)
    stage.requestFullscreen?.().catch(() => {})
  }
  addEventListener('keydown', event => { if (event.key === 'Escape') project(false) })
  document.addEventListener('fullscreenchange', () => { if (!document.fullscreenElement) project(false) })

  const events = new EventSource('sc/events')
  events.onmessage = ({ data }) => { const { type, data: payload } = JSON.parse(data); tides.ingest(type, payload) }

  const fit = canvas => {
    const dpr = devicePixelRatio || 1, w = canvas.clientWidth, h = canvas.clientHeight
    if (canvas.width !== Math.round(w * dpr) || canvas.height !== Math.round(h * dpr)) {
      canvas.width = Math.round(w * dpr); canvas.height = Math.round(h * dpr)
    }
    canvas.getContext('2d').setTransform(dpr, 0, 0, dpr, 0, 0)
    return [w, h]
  }
  const colours = () => {
    const style = getComputedStyle(stage)
    return Object.fromEntries(['bg', 'fg', 'dim', 'line', ...LAYERS.map(layer => 't-' + layer.id)]
      .map(name => [name, style.getPropertyValue('--' + name).trim()]))
  }

  // one body of water seen from an angle: the horizon is the top edge, each layer owns a band of depth (Energy at the
  // back, Funk at the front), neighbouring bands blend into each other, and rows are painted back to front
  const drawSea = (frame, c) => {
    const [W, H] = fit(sea), bands = DEPTH_ORDER.map(id => LAYERS.find(layer => layer.id === id))
      .filter(layer => shown[layer.id])
    seaCtx.fillStyle = c.bg; seaCtx.fillRect(0, 0, W, H)
    if (!bands.length) return
    const t = performance.now() / 1000, beatSec = 60 / frame.bpm, beat = frame.pos ?? t / beatSec
    const count = bands.length, far = 1 + PERSPECTIVE, bandH = H / count, samples = Math.ceil(W / options.sampling) + 1
    const bg = rgbOf(c.bg), states = bands.map((layer, i) => {
      const s = { t, beat, beatSec, v: frame.values[layer.id], h: 1 }
      if (layer.id === 'funk') s.events = funkEvents(s)
      return { layer, s, rgb: rgbOf(c['t-' + layer.id]), centre: (i + 0.5) / count }
    })
    const screenY = z => H * (1 / (1 + PERSPECTIVE * z) - 1 / far) / (1 - 1 / far)
    const line = new Float32Array(samples)
    const rows = options.rows
    for (let row = rows; row >= 0; row--) {
      const z = row / rows, d = 1 + PERSPECTIVE * z, y0 = screenY(z), scale = bandH * 1.3 / d
      const weights = states.map(st => Math.exp(-(((z - st.centre) * count / 0.75) ** 2)))
      const total = weights.reduce((a, b) => a + b, 0) || 1
      const rgb = [0, 1, 2].map(k => states.reduce((sum, st, i) => sum + st.rgb[k] * weights[i], 0) / total)
      for (let j = 0; j < samples; j++) {
        const x = 0.5 + (j / (samples - 1) - 0.5) * d
        let y = 0
        states.forEach((st, i) => {
          if (weights[i] / total > 0.01) y += weights[i] / total * SURFACE[st.layer.id](x, st.s)
        })
        line[j] = y0 - y * scale
      }
      const mix = a => `rgb(${rgb.map((v, k) => Math.round(bg[k] + (v - bg[k]) * a)).join(',')})`
      seaCtx.beginPath(); seaCtx.moveTo(0, line[0])
      for (let j = 1; j < samples; j++) seaCtx.lineTo(j / (samples - 1) * W, line[j])
      seaCtx.lineTo(W, H + 2); seaCtx.lineTo(0, H + 2); seaCtx.closePath()
      const base = 0.1 + 0.12 * (1 - z), dx = W / (samples - 1), lit = seaCtx.createLinearGradient(0, 0, W, 0)
      for (let stop = 0; stop <= SHADE_STOPS; stop++) {
        const j = Math.round(stop / SHADE_STOPS * (samples - 1))
        const slope = (line[Math.min(samples - 1, j + 1)] - line[Math.max(0, j - 1)]) / (2 * dx)
        const crest = Math.min(1, Math.max(0, (y0 - line[j]) / (bandH * 0.15 / d)))
        const light = Math.min(1, Math.max(0, 0.5 - 1.6 * slope + 0.5 * crest))
        lit.addColorStop(stop / SHADE_STOPS, mix(base * (0.45 + 1.6 * light)))
      }
      seaCtx.fillStyle = lit
      if (row === rows) { seaCtx.fillStyle = mix(base); seaCtx.fillRect(0, 0, W, H); seaCtx.fillStyle = lit }
      seaCtx.fill()
      if (options.contours && options.contourAlpha > 0) {
        seaCtx.globalAlpha = options.contourAlpha
        seaCtx.strokeStyle = mix(0.45 + 0.55 * (1 - z)); seaCtx.lineWidth = 0.6 + 1.4 * (1 - z); seaCtx.stroke()
        seaCtx.globalAlpha = 1
      }
    }
    const funk = states.find(st => st.layer.id === 'funk')
    if (funk) {
      const z = funk.centre, d = 1 + PERSPECTIVE * z, scale = bandH * 1.3 / d
      seaCtx.fillStyle = c['t-funk']
      for (const e of funk.s.events) for (let k = 0; k < 3; k++) {
        const up = 1.5 + 2.5 * funk.s.v, lift = (up * e.age - 7 * e.age ** 2) * 0.6 * (0.6 + 0.6 * hash(e.n, 10 + k))
        if (lift <= 0) continue
        const x = e.x + (hash(e.n, 20 + k) - 0.5) * 0.25 * e.age
        seaCtx.beginPath()
        seaCtx.arc(W / 2 + (x - 0.5) * W / d, screenY(z) - (SURFACE.funk(x, funk.s) + lift) * scale,
          (1.5 + 1.5 * hash(e.n, 30 + k)) / d * 1.4, 0, TAU)
        seaCtx.fill()
      }
    }
    if (!options.labels) return
    const font = 13
    seaCtx.font = `600 ${font}px ${getComputedStyle(stage).fontFamily}`
    for (const st of states) {
      seaCtx.fillStyle = c.fg
      seaCtx.fillText(`${st.layer.name}  ${st.s.v.toFixed(2)}`, 12, screenY(st.centre) + font / 2)
    }
  }

  const drawSparks = (frame, c) => {
    for (const { layer, out, spark } of cards) {
      out.textContent = frame.values[layer.id].toFixed(2)
      const [W, H] = fit(spark), ctx = spark.getContext('2d'), points = frame.history
      ctx.clearRect(0, 0, W, H)
      if (points.length < 2) continue
      ctx.beginPath()
      points.forEach((p, i) => {
        const x = W - (points.length - 1 - i) / 239 * W, y = H - 2 - p[layer.id] * (H - 4)
        i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)
      })
      ctx.strokeStyle = c['t-' + layer.id]; ctx.lineWidth = 1.5; ctx.stroke()
    }
  }

  const drawSpectrum = (frame, c) => {
    const [W, H] = fit(spec), bands = frame.spectrum ?? []
    specCtx.clearRect(0, 0, W, H)
    const bw = W / 48
    bands.forEach((v, i) => {
      specCtx.fillStyle = i < 14 ? c['t-drive'] : c.dim
      specCtx.fillRect(i * bw + 1, H - v * H, bw - 2, v * H)
    })
  }

  const drawStatus = frame => {
    const where = frame.pos === null ? 'stopped'
      : `bar ${Math.floor(frame.pos / 4) + 1}.${Math.floor(frame.pos % 4) + 1}`
    $('.td-status').textContent = [frame.name, where, frame.pos === null ? '' : `${frame.bpm} BPM`, frame.head.join(' · ')]
      .filter(Boolean).join('  ·  ')
    $('.td-stems').replaceChildren(...frame.stems.map(({ stem, level }) => {
      const chip = make('span', 'td-chip', stem)
      chip.style.setProperty('--l', level.toFixed(2))
      return chip
    }))
  }

  let running = false, slow = 0
  const tick = () => {
    if (!running) return
    const frame = tides.read(), c = colours()
    drawSea(frame, c)
    drawSparks(frame, c)
    drawSpectrum(frame, c)
    if (++slow % 6 === 0) drawStatus(frame)
    if (!reduce) requestAnimationFrame(tick)
    else setTimeout(tick, 500)
  }

  const refresh = () => { fillTracks(); fillItems() }
  return {
    refresh,
    setOption: (key, value) => { options[key] = value },
    show: () => {
      refresh()
      if (!running) { running = true; tick() }
    },
    hide: () => { running = false; project(false) },
  }
}
