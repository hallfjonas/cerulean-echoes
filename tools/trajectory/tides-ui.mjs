// The Tides page (#tides): a full-screen dashboard of the five layers of tides.mjs, drawn as water, live from
// /sc/events. Its own picker plays a track, an auto-perform script or take, or replays a recording's script or take
// through the player's actions ({ play, playScript, stop }), so everything it shows is what SC plays now.
// docs/features/tides.md
import { createTides, LAYERS } from './tides.mjs'
import { createWater } from './tides-water.mjs'

const TAU = 2 * Math.PI, HEIGHT = 0.2, LIGHT = 0.15

const rgbOf = hex => {
  const n = parseInt(String(hex).trim().replace('#', ''), 16) || 0
  return [n >> 16 & 255, n >> 8 & 255, n & 255]
}
const DEPTH_ORDER = ['funk', 'groove', 'drive', 'tension', 'energy'], PERSPECTIVE = 1.2, SHADE_STOPS = 48
const make = (tag, className, text) => Object.assign(document.createElement(tag), { className },
  text === undefined ? {} : { textContent: text })

export const mountTides = ({ stage, catalogue, actions }) => {
  const tides = createTides()
  const water = createWater({ far: 1 + PERSPECTIVE, perspective: PERSPECTIVE })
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

  // the water seen from an angle: the horizon is the top edge, rows of the simulated height field are painted back to
  // front, each lit by its surface normal (light from the upper left, behind the water) and tinted by the layer whose
  // band of depth it lies in (Energy at the back, Funk at the front; neighbouring bands blend)
  let drawnAt = null
  const drawSea = (frame, c) => {
    const [W, H] = fit(sea), bands = DEPTH_ORDER.map(id => LAYERS.find(layer => layer.id === id))
      .filter(layer => shown[layer.id])
    const now = performance.now() / 1000, count = Math.max(1, bands.length)
    const states = bands.map((layer, i) => ({ layer, id: layer.id, v: frame.values[layer.id],
      rgb: rgbOf(c['t-' + layer.id]), centre: (i + 0.5) / count, width: 1 / count }))
    water.advance(drawnAt === null ? 0 : now - drawnAt, frame.playing ? states : [], frame.playing ? frame.pos : null)
    drawnAt = now
    seaCtx.fillStyle = c.bg; seaCtx.fillRect(0, 0, W, H)
    const far = 1 + PERSPECTIVE, samples = Math.ceil(W / options.sampling) + 1, rows = options.rows, bg = rgbOf(c.bg)
    const tint = states.length ? null : rgbOf(c.dim)
    const screenY = z => H * (1 / (1 + PERSPECTIVE * z) - 1 / far) / (1 - 1 / far)
    const line = new Float32Array(samples)
    for (let row = rows; row >= 0; row--) {
      const z = row / rows, d = 1 + PERSPECTIVE * z, y0 = screenY(z), scale = H * HEIGHT / d
      const weights = states.map(st => Math.exp(-(((z - st.centre) * count / 0.75) ** 2)))
      const total = weights.reduce((a, b) => a + b, 0) || 1
      const rgb = tint ?? [0, 1, 2].map(k => states.reduce((sum, st, i) => sum + st.rgb[k] * weights[i], 0) / total)
      const xAt = j => 0.5 + (j / (samples - 1) - 0.5) * d
      for (let j = 0; j < samples; j++) line[j] = y0 - water.height(xAt(j), z) * scale
      const mix = a => `rgb(${rgb.map((v, k) => Math.round(bg[k] + (v - bg[k]) * a)).join(',')})`
      seaCtx.beginPath(); seaCtx.moveTo(0, line[0])
      for (let j = 1; j < samples; j++) seaCtx.lineTo(j / (samples - 1) * W, line[j])
      seaCtx.lineTo(W, H + 2); seaCtx.lineTo(0, H + 2); seaCtx.closePath()
      const base = 0.1 + 0.12 * (1 - z), lit = seaCtx.createLinearGradient(0, 0, W, 0)
      for (let stop = 0; stop <= SHADE_STOPS; stop++) {
        const [hx, hz] = water.slope(xAt(Math.round(stop / SHADE_STOPS * (samples - 1))), z)
        const light = 0.5 + 0.5 * Math.tanh(LIGHT * (0.6 * hx + 0.8 * hz))
        lit.addColorStop(stop / SHADE_STOPS, mix(base * (0.35 + 1.9 * light)))
      }
      if (row === rows) { seaCtx.fillStyle = mix(base); seaCtx.fillRect(0, 0, W, H) }
      seaCtx.fillStyle = lit; seaCtx.fill()
      if (options.contours && options.contourAlpha > 0) {
        seaCtx.globalAlpha = options.contourAlpha
        seaCtx.strokeStyle = mix(0.45 + 0.55 * (1 - z)); seaCtx.lineWidth = 0.6 + 1.4 * (1 - z); seaCtx.stroke()
        seaCtx.globalAlpha = 1
      }
    }
    seaCtx.fillStyle = c['t-funk']
    for (const p of water.particles) {
      const d = 1 + PERSPECTIVE * p.z
      seaCtx.beginPath()
      const y = screenY(p.z) - water.height(p.x, p.z) * H * HEIGHT / d - p.y * H * 0.5 / d
      seaCtx.arc(W / 2 + (p.x - 0.5) * W / d, y, 2.2 / d, 0, TAU)
      seaCtx.fill()
    }
    if (!options.labels) return
    const font = 13
    seaCtx.font = `600 ${font}px ${getComputedStyle(stage).fontFamily}`
    for (const st of states) {
      seaCtx.fillStyle = c.fg
      seaCtx.fillText(`${st.layer.name}  ${st.v.toFixed(2)}`, 12, screenY(st.centre) + font / 2)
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
    setOption: (key, value) => {
      options[key] = value
      if (key === 'damping') water.setDamping(value)
      if (key === 'viscosity') water.setViscosity(value)
    },
    show: () => {
      refresh()
      if (!running) { running = true; tick() }
    },
    hide: () => { running = false; project(false) },
  }
}
