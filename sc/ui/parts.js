// Shared parts of the live view (sc/ui/index.html, sc/ui/reference/lc-lp-lk-mockup.html): knob, fader, button, pad,
// keys, the status line (bar marks, beat dots, chord; tempo for the views that show it), and the readers that turn a
// device file (sc/devices/*.json, docs/reference/devices.md) into what the view draws: the LC's rows, the Launchkey's
// knobs, pads, wheel and keys, the Launchpad's 9 x 9 grid.
// A plain script (no module): the live view's main script is a classic one and needs the parts before it runs. It
// sets globalThis.CEParts. Node tests load it with vm (tools/sc-test/ui-parts.test.mjs).
// The parts make the same markup the view made before them; the CSS stays in the page.
// Served next to the page as parts.js, the device files as device/<id>.json: by the player (tools/trajectory/sc-link.mjs,
// /sc/parts.js, /sc/device/), the stand-alone bridge (sc/ui/bridge.mjs) and the screenshot server
// (tools/ui-screenshots/shoot.mjs).
;(() => {
  const esc = s => String(s ?? '').replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c])
  const BLACK = [1, 3, 6, 8, 10]

  // ---- device files ----
  // { id: device } for the ids asked; rejects when one cannot be read
  const loadDevices = (ids, base = 'device/') => Promise.all(ids.map(id => fetch(base + id + '.json').then(r => {
    if (!r.ok) throw new Error(id + '.json: ' + r.status)
    return r.json()
  }))).then(list => Object.fromEntries(list.map(d => [d.id, d])))
  const placed = dev => (dev?.controls ?? []).filter(c => Array.isArray(c.at))
  const firstMidi = (c, type) => (c.midi ?? []).find(m => m.type === type && !m.bank)?.number

  // LC: the rows of a column in drawing order (k1, k2, k3, fader, b1, b2) and each row's CC base in Mode 1 (CC = base +
  // column), from the controls of column 1
  const lcRows = dev => {
    const col = placed(dev).filter(c => c.at[0] === 1 && c.slot).sort((a, b) => a.at[1] - b.at[1])
    return { rows: col.map(c => c.slot), ccRow: Object.fromEntries(col.map(c => [c.slot, firstMidi(c, 'cc') - 1])) }
  }

  // Launchkey: knobs [[tag key, CC]] left to right, the pad rows (top, bottom) as notes, the wheel's CC, the key count
  const lkLayout = dev => {
    const all = placed(dev), byCol = (a, b) => a.at[0] - b.at[0]
    const pads = all.filter(c => c.kind === 'pad'), rows = [...new Set(pads.map(c => c.at[1]))].sort((a, b) => a - b)
    const padRow = r => pads.filter(c => c.at[1] === r).sort(byCol).map(c => firstMidi(c, 'note'))
    const wheel = all.find(c => c.kind === 'wheel'), keys = all.find(c => c.kind === 'keys')
    return {
      knobs: all.filter(c => c.kind === 'knob').sort(byCol).map(c => [c.slot.replace(/^lk\./, ''), firstMidi(c, 'cc')]),
      padsTop: padRow(rows[0]), padsBottom: padRow(rows[1]),
      wheel: wheel ? firstMidi(wheel, 'cc') : null, keys: keys?.count ?? 0,
    }
  }

  // Launchpad: the grid row by row (row 1 at the top), each cell its control or null (the logo corner counts as empty)
  const lpCells = dev => {
    const { cols, rows } = dev.layout, cells = Array.from({ length: rows }, () => Array(cols).fill(null))
    for (const c of placed(dev)) if (c.kind !== 'logo') cells[c.at[1] - 1][c.at[0] - 1] = c
    return cells
  }

  // ---- parts: markup ----
  // knob: Minimal = arc (viewBox 24, radius 9, 135° → 405°), Retro = disc with pointer (viewBox 26, radius 12)
  const polar = (c, r, deg) => { const a = deg * Math.PI / 180; return [c + r * Math.cos(a), c + r * Math.sin(a)] }
  const arc = (a0, a1) => { const [x0, y0] = polar(12, 9, a0), [x1, y1] = polar(12, 9, a1)
    return 'M' + x0.toFixed(2) + ' ' + y0.toFixed(2) + 'A9 9 0 ' + (a1 - a0 > 180 ? 1 : 0) + ' 1 ' + x1.toFixed(2) + ' ' + y1.toFixed(2) }
  const knob = retro => retro
    ? '<svg class=knob viewBox="0 0 26 26" aria-hidden="true"><circle class=kb-disc cx=13 cy=13 r=12 /><line class=kb-ptr x1=13 y1=13 x2=13 y2=13 /></svg>'
    : '<svg class=knob viewBox="0 0 24 24" aria-hidden="true"><path class=kb-track d="' + arc(135, 405) + '"/><path class=kb-val d=""/></svg>'
  const setKnob = (el, v) => {
    v = Math.min(1, Math.max(0, +v || 0))
    if (el._v === v) return
    el._v = v
    const a = 135 + 270 * v, val = el.querySelector('.kb-val'), ptr = el.querySelector('.kb-ptr')
    if (val) val.setAttribute('d', v > 0.001 ? arc(135, a) : '')
    if (ptr) { const [x1, y1] = polar(13, 4, a), [x2, y2] = polar(13, 10, a); ptr.setAttribute('x1', x1); ptr.setAttribute('y1', y1); ptr.setAttribute('x2', x2); ptr.setAttribute('y2', y2) }
  }
  // a knob with its label under it (the inside of a .kw)
  const knobCell = (retro, label) => knob(retro) + '<span class=kl>' + esc(label) + '</span>'

  // fader: the inside of a .fader (slot, handle, the ghost of the device's own fader while it waits for pickup)
  const fader = () => '<div class=bar></div><div class=handle></div><div class=ghost></div>'
  const setFader = (el, v, ghost) => {
    el.style.setProperty('--v', v)
    el.classList.toggle('ghosted', ghost != null)
    if (ghost != null) el.style.setProperty('--g', ghost)
  }

  // button: text only; only the states given change (on = active, dim = unused, blink = a switch waits)
  const setButton = (el, { text, on, dim, blink }) => {
    if (on !== undefined) el.classList.toggle('on', on)
    if (dim !== undefined) el.classList.toggle('dim', dim)
    if (blink !== undefined) el.classList.toggle('blink', blink)
    if (text !== undefined && el.textContent !== text) el.textContent = text
  }

  // pad: a rubber pad, its name on it (wraps; lkFit shrinks it)
  const pad = ({ tag = 'div', cls = '', attrs = '', name = '' } = {}) =>
    '<' + tag + ' class="pad' + (cls ? ' ' + cls : '') + '"' + (attrs ? ' ' + attrs : '') + '>' + (name ? '<span>' + esc(name) + '</span>' : '') + '</' + tag + '>'
  const setPad = (el, { on, target }) => {
    if (on !== undefined) el.classList.toggle('on', on)
    if (target !== undefined) el.classList.toggle('target', target)
  }

  // keys: a keyboard of `count` keys from C (the Launchkey 25: two octaves, 15 white keys); black keys shorter,
  // between the white ones, slightly off-centre as on a real keyboard. layoutKeys in the page snaps them to pixels.
  const keys = count => {
    const white = [...Array(count).keys()].filter(k => !BLACK.includes(k % 12)), w = 100 / white.length
    return white.map((k, i) => '<i class=wht data-wi="' + i + '" data-key="' + k + '" style="left:' + (i * w) + '%"></i>').join('') +
      white.slice(0, -1).flatMap((k, i) => { const b = (k + 1) % 12, shift = { 1: -0.06, 6: -0.06, 3: 0.06, 10: 0.06 }[b] ?? 0
        return BLACK.includes(b) ? ['<i class=blk data-bi="' + (i + 1) + '" data-sh="' + shift + '" data-key="' + (k + 1) + '" style="left:' + ((i + 1) * w - w * 0.29 + w * shift) + '%"></i>'] : [] }).join('')
  }

  // the Launchpad grid (the inside of .lpg): pads as `pad`, round buttons as squares with their printed name, the
  // logo corner empty. label(control) = the printed name, lit(control) = 'on' | 'dim' | '' (pads), true (buttons)
  const lpGrid = (dev, { label = () => '', lit = () => '' } = {}) => lpCells(dev).flat().map(c => {
    if (!c) return '<span></span>'
    if (c.kind === 'pad') return pad({ tag: 'span', cls: lit(c) || '' })
    return '<span class="sq' + (lit(c) ? ' on' : '') + '">' + esc(label(c)) + '</span>'
  }).join('')

  // ---- fit ----
  // Labels shrink to fit their box: the font goes down in half pixels until the text fits, to `min` px (8). At the floor
  // a label that still does not fit is clipped (text-overflow: clip), never an ellipsis.
  // A one-line label keeps its box height while it shrinks (height and line-height pinned), so nothing below it moves;
  // a label that wraps (Launchkey knob names, pad names) is measured against its parent.
  // fit(root, min, els): els = only these elements (the ones a change touched); a label whose text, box width and
  // page number are the same as at its last fit is skipped, so a run on an unchanged board is cheap.
  const FIT = '.name, .kl, .btn, .pad span, .sq'
  const fit = (root = document, min = 8, els = null) => {
    const list = (els ?? [...root.querySelectorAll(FIT)]).filter(el => {
      const box = el.classList.contains('sq') ? el : el.parentElement
      const key = el.textContent + '|' + (el.dataset?.pg ?? '') + '|' + box.clientWidth + '|' + box.clientHeight
      if (el._fitKey === key) return false
      el._fitKey = null
      return true
    })
    for (const el of list) { el.style.fontSize = ''; el.style.lineHeight = ''; el.style.height = '' }
    for (const el of list) {
      if (el.textContent) {
        const pad = el.tagName === 'SPAN' && el.parentElement.classList.contains('pad')
        const wraps = getComputedStyle(el).whiteSpace === 'normal'
        const box = pad || wraps ? el.parentElement : el
        const over = () => el.scrollWidth > (pad ? box.clientWidth - 4 : box.clientWidth) + .5 || (pad && el.scrollHeight > box.clientHeight + .5)
        if (over()) {
          const h = pad || wraps ? 0 : el.getBoundingClientRect().height
          let fs = parseFloat(getComputedStyle(el).fontSize)
          while (over() && fs > min) { fs = Math.max(min, fs - .5); el.style.fontSize = fs + 'px' }
          if (h) { el.style.height = h + 'px'; el.style.lineHeight = h + 'px' }
        }
      }
      const kb = el.classList.contains('sq') ? el : el.parentElement
      el._fitKey = el.textContent + '|' + (el.dataset?.pg ?? '') + '|' + kb.clientWidth + '|' + kb.clientHeight
    }
  }

  // ---- status line ----
  // n marks, the one at `on` lit
  const marks = (cls, n, on) => '<span class="marks ' + cls + '">' + [...Array(n).keys()].map(k => '<i' + (k === on ? ' class=on' : '') + '></i>').join('') + '</span>'
  // the 8 bar marks, 4 beat dots and the chord of the bar ('' before the first beat)
  const beatLine = beat => !beat ? '' : marks('bars', 8, beat.bar % 8) + marks('beats', 4, beat.beat) +
    '<span class=chord>' + esc(beat.chord ?? '') + '</span>'
  // the tempo from the times of the last beats (ms): the median gap; null with fewer than 3 beats
  const bpmOf = times => {
    const gaps = times.slice(1).map((t, i) => t - times[i]).sort((x, y) => x - y)
    return gaps.length >= 2 ? Math.round(60000 / gaps[gaps.length >> 1]) : null
  }
  // tempo · mood · chord, what is known of them
  const what = ({ bpm, mood, chord } = {}) => [bpm && bpm + ' bpm', mood, chord].filter(Boolean).join(' · ')

  globalThis.CEParts = { esc, loadDevices, lcRows, lkLayout, lpCells, knob, setKnob, knobCell, fader, setFader, setButton,
    pad, setPad, keys, lpGrid, fit, FIT, marks, beatLine, bpmOf, what }
})()
