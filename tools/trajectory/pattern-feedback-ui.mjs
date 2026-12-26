// The player's pattern feedback drawer (docs/features/pattern-feedback.md), opened by "Pattern feedback" in the Live sidebar for a
// track whose instrument file has "feedback": six patterns of one sound, from Claude (Generate) or from the ranked ones
// (Compete), on the pads of the sound's Launchpad column. A card per pad: rank, play, steps, a note. Ranking: click the
// rank boxes best first; a second click takes one out. Starting the next six saves what is ranked or written first.
// The server does the rest (pattern-feedback.mjs).
const el = (tag, props = {}, ...children) => {
  const element = Object.assign(document.createElement(tag), props)
  element.append(...children.filter(child => child !== null && child !== undefined && child !== false))
  return element
}
const ENDS = { energy: ['calm', 'full'], groove: ['straight', 'syncopated'], mood: ['dark', 'bright'] }
const ask = async (name, body) => {
  const response = await fetch('feedback/' + name, body && { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) })
  const result = await response.json().catch(() => ({}))
  if (!response.ok) throw new Error(result.error ?? `${name}: ${response.status}`)
  return result
}
// clicks on rank boxes: the next rank, or out again (those behind it move up)
export const toggleRank = (order, id) => order.includes(id) ? order.filter(x => x !== id) : [...order, id]
export const isRated = draft => !!(draft.order.length || draft.group.trim() || Object.values(draft.notes).some(note => note.trim()))
// the note number of pad i (0 = top) of column col on the Launchpad X
export const padNote = (col, i) => (8 - i) * 10 + col

// button: the sidebar's; section: what holds it (hidden for tracks without feedback); onOpen: other drawers close
export const mountPatternFeedback = ({ button, section, onOpen = () => {} }) => {
  const panel = el('aside', { id: 'feedbackDrawer', hidden: true })
  document.body.append(panel)
  let track = null, state = null, lp = null, mode = 'generate', working = null, message = '', error = false
  let draft = { round: null, order: [], notes: {}, group: '', saved: true }
  const settings = { energy: 5, groove: 5, mood: 3 }
  let instruction = '', slot = null
  const isOpen = () => !panel.hidden

  const say = (text, bad = false) => { message = text; error = bad }
  // a new round's empty rating, or the saved one of a round seen before
  const take = next => {
    state = next
    slot = next.slot ?? slot
    if (next.round && next.round.round !== draft.round) {
      draft = { round: next.round.round, order: next.rating?.order ?? [], notes: { ...next.rating?.notes }, group: next.rating?.group ?? '', saved: true }
    }
    if (!next.round) draft = { round: null, order: [], notes: {}, group: '', saved: true }
  }
  const run = async (what, text) => {
    if (working) return
    const started = Date.now()
    working = text
    say(text)
    render()
    const clock = setInterval(() => { const out = panel.querySelector('output'); if (out) out.textContent = `${text} ${Math.round((Date.now() - started) / 1000)} s` }, 1000)
    try { await what() } catch (e) { say(e.message, true) } finally { clearInterval(clock); working = null; render() }
  }
  const load = async wanted => { take(await ask(`state?track=${encodeURIComponent(track)}${wanted ? '&slot=' + encodeURIComponent(wanted) : ''}`)) }
  const save = async () => {
    take(await ask('rate', { track, round: draft.round, order: draft.order, notes: draft.notes, group: draft.group }))
    draft.saved = true
  }
  const saveOpen = async () => { if (!draft.saved && isRated(draft)) await save() }
  const change = () => { draft.saved = false; const go = panel.querySelector('.save'); if (go) go.disabled = !isRated(draft) }

  const next = () => run(async () => {
    await saveOpen()
    const result = await ask(mode, { track, slot, ...mode === 'generate' && { ...settings, prompt: instruction } })
    take(result)
    say(result.notDealt ? `Kept, but not on the pads: ${result.notDealt}` : 'On the pads. Tap one to hear it, then rank them.', !!result.notDealt)
  }, mode === 'generate' ? 'Claude writes six patterns …' : 'Drawing six …')
  const saveRound = () => run(async () => { await save(); say('Saved. The scores below are up to date.') }, 'Saving …')
  const showAgain = () => run(async () => { const r = await ask('show', { track, slot }); take(r); say(r.notDealt ?? 'On the pads.', !!r.notDealt) }, 'Putting them on the pads …')
  const pickSlot = wanted => run(async () => { await saveOpen(); await load(wanted); say('') }, 'Loading …')

  const press = async i => {
    const col = lp?.feedback?.col
    if (!col) return
    for (const velocity of [127, 0]) {
      await fetch('sc/lp', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ note: [padNote(col, i), velocity] }) })
    }
  }
  const onPads = () => !!state?.round && lp?.feedback?.round === state.round.round
  const paint = () => {
    const live = onPads()
    panel.querySelectorAll('article .play').forEach((play, i) => {
      play.classList.toggle('playing', live && lp.feedback.playing === i)
      play.classList.toggle('waiting', live && lp.feedback.waiting === i)
      play.textContent = live && lp.feedback.playing === i ? '■' : '▶'
      play.disabled = !live
    })
    const again = panel.querySelector('.again')
    if (again) again.hidden = live
  }

  const steps = hits => {
    const size = state.sounds.find(s => s.slot === slot).steps
    return el('div', { className: 'steps' }, ...Array.from({ length: size }, (_, i) => {
      const hit = hits.find(h => h.step === i), bar = el('b')
      if (hit) bar.style.height = Math.round(hit.vel * 100) + '%'
      return el('i', { title: hit ? `step ${i + 1}, ${Math.round(hit.vel * 100)} %${hit.note ? `, note ${hit.note}` : ''}` : '' }, hit && bar)
    }))
  }
  const card = (pattern, i) => {
    const rank = draft.order.indexOf(pattern.id), known = state.patterns.find(p => p.id === pattern.id)
    return el('article', {},
      el('div', { className: 'head' },
        el('button', { type: 'button', className: rank >= 0 ? 'on' : '', title: 'Rank: click best first, again to take it out', ariaLabel: `Rank ${pattern.name}`,
          onclick: () => { draft.order = toggleRank(draft.order, pattern.id); change(); render() } }, rank >= 0 ? String(rank + 1) : '–'),
        el('button', { type: 'button', className: 'play', title: `Pad ${i + 1}`, ariaLabel: `Play ${pattern.name}`, onclick: () => press(i) }, '▶'),
        el('span', { className: 'name', textContent: pattern.name }),
        el('span', { className: 'score', textContent: known?.rounds ? known.score : 'new' })),
      steps(pattern.hits),
      pattern.why && el('div', { className: 'why', textContent: pattern.why }),
      el('textarea', { rows: 1, maxLength: 500, placeholder: 'Note on this one', ariaLabel: `Note on ${pattern.name}`, value: draft.notes[pattern.id] ?? '',
        oninput: event => { draft.notes[pattern.id] = event.target.value; change() } }))
  }
  const slider = key => {
    const out = el('output', { textContent: settings[key] })
    return [el('label', { className: 'setting' }, key, el('input', { type: 'range', min: 0, max: 10, value: settings[key], ariaLabel: key,
      oninput: event => { settings[key] = Number(event.target.value); out.textContent = settings[key] } }), out),
    el('div', { className: 'ends' }, ...ENDS[key].map(text => el('span', { textContent: text })))]
  }
  const render = () => {
    if (!isOpen()) return
    const at = panel.scrollTop, sounds = state?.sounds ?? [], here = sounds.find(s => s.slot === slot)
    const modeButton = (id, text) => el('button', { type: 'button', ariaPressed: String(mode === id), disabled: !!working, onclick: () => { mode = id; say(''); render() } }, text)
    const choice = (label, options, value, onPick) => {
      const select = el('select', { ariaLabel: label, disabled: !!working }, ...options.map(([v, text]) => new Option(text, v)))
      select.value = value
      select.onchange = () => onPick(select.value)
      return select
    }
    const ranked = (state?.patterns ?? []).filter(p => p.rounds)
    panel.replaceChildren(...[
      el('button', { className: 'close', type: 'button', title: 'Close: the pads are the column\'s sounds again', ariaLabel: 'Close', onclick: () => close() }, '×'),
      el('h2', {}, 'Pattern feedback'),
      el('div', { className: 'modes' }, modeButton('generate', 'Generate'), modeButton('compete', 'Compete')),
      here && el('div', { className: 'pick' },
        choice('Column', [...new Set(sounds.map(s => s.column))].map(c => [c, c]), here.column, c => pickSlot(sounds.find(s => s.column === c).slot)),
        choice('Sound', sounds.filter(s => s.column === here.column).map(s => [s.slot, s.name]), slot, pickSlot)),
      mode === 'generate' && el('div', {}, ...Object.keys(ENDS).flatMap(slider),
        el('textarea', { rows: 2, maxLength: 500, placeholder: 'Instruction, e.g. more space on the 4', ariaLabel: 'Instruction', value: instruction,
          oninput: event => { instruction = event.target.value } })),
      mode === 'compete' && el('p', { className: 'hint', textContent: state?.ready ? 'Six of the better half of the ranked patterns play against each other.'
        : `Needs six ranked patterns of this sound (${ranked.length} so far).` }),
      el('button', { className: 'go', type: 'button', disabled: !!working || !here || (mode === 'compete' && !state.ready), onclick: next },
        mode === 'generate' ? 'Generate 6' : 'Draw 6'),
      el('output', { className: error ? 'error' : '', textContent: message, ariaLive: 'polite' }),
      state?.round && el('div', {},
        el('h3', {}, 'This round'),
        el('p', { className: 'hint', textContent: 'Click the left boxes best first. What you leave out counts as below the ranked ones.' }),
        el('button', { className: 'again', type: 'button', disabled: !!working, onclick: showAgain }, 'Put on the pads'),
        ...state.round.patterns.map(card),
        el('textarea', { rows: 2, maxLength: 500, placeholder: 'Note on the whole group', ariaLabel: 'Note on the whole group', value: draft.group,
          oninput: event => { draft.group = event.target.value; change() } }),
        el('button', { className: 'go save', type: 'button', disabled: !!working || draft.saved || !isRated(draft), onclick: saveRound }, 'Save round')),
      ranked.length > 0 && el('details', {}, el('summary', {}, `Scores (${ranked.length})`),
        el('ol', {}, ...ranked.slice(0, 30).map(p => el('li', {}, p.name, el('span', { textContent: p.score })))))
    ].filter(Boolean))
    panel.scrollTop = at
    paint()
  }

  const open = async () => {
    onOpen()
    panel.hidden = false
    document.body.classList.add('drawer-open')
    button.setAttribute('aria-expanded', 'true')
    await run(async () => {
      if (!state) await load(null)
      // the pad tapped last, if its patterns can be ranked
      const target = lp?.seq, focused = target && state.sounds.find(s => s.name === target.name)
      await load(slot ?? focused?.slot ?? state.sounds[0].slot)
      say('')
    }, 'Loading …')
  }
  const close = () => {
    if (panel.hidden) return
    saveOpen().catch(() => {})
    panel.hidden = true
    document.body.classList.remove('drawer-open')
    button.setAttribute('aria-expanded', 'false')
    if (lp?.feedback) ask('close', {}).catch(() => {})
  }
  button.onclick = () => isOpen() ? close() : open()

  return {
    close,
    // the track picked in the sidebar
    show: entry => {
      section.hidden = !entry?.feedback
      if (entry?.id === track) return
      close()
      track = entry?.id ?? null
      state = slot = null
    },
    // the Launchpad as SC reports it (its feedback: { round, col, playing, waiting })
    onLp: data => { lp = data; if (isOpen()) paint() }
  }
}
