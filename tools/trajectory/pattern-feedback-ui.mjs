// The player's pattern feedback drawer (docs/features/pattern-feedback.md), opened by "Pattern feedback" in the Live sidebar for a
// track whose instrument file has "feedback". Two units: Pad = six patterns of one sound, or six new sounds with a pattern each, from Claude (Generate) or from the
// ranked ones (Compete), on the pads of the sound's Launchpad column; Column = a whole column drawn from the stems heard so far, one per
// pad and all playing; Swap changes one pad, Back takes that back, Keep column saves it. A card per pad: rank (Pad only), play, steps, a note (Column: the words for a swap). Ranking: click the rank boxes best first; a
// second click takes one out. The pads that play can be marked as going together or clashing. Starting the next round
// saves what is ranked or written first.
// The server does the rest (pattern-feedback.mjs).
const el = (tag, props = {}, ...children) => {
  const element = Object.assign(document.createElement(tag), props)
  element.append(...children.filter(child => child !== null && child !== undefined && child !== false))
  return element
}
const withData = (data, ...rest) => { const element = el(...rest); Object.assign(element.dataset, data); return element }
const ENDS = { energy: ['calm', 'full'], groove: ['straight', 'syncopated'], mood: ['dark', 'bright'] }
const ask = async (name, body) => {
  const response = await fetch('feedback/' + name, body && { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) })
  const result = await response.json().catch(() => ({}))
  if (!response.ok) throw new Error(result.error ?? `${name}: ${response.status}`)
  return result
}
// order: the ranks, best first, each a list of ids (several = a tie)
const without = (order, id) => order.map(rank => rank.filter(x => x !== id)).filter(rank => rank.length)
export const rankOf = (order, id) => order.findIndex(rank => rank.includes(id))
// a click on a rank box: the next rank, or out again (those behind it move up)
export const toggleRank = (order, id) => rankOf(order, id) >= 0 ? without(order, id) : [...order, [id]]
// "=": not ranked yet, it joins the last rank given
export const tieRank = (order, id) => order.length && rankOf(order, id) < 0 ? [...order.slice(0, -1), [...order.at(-1), id]] : order
// + (by 1) and - (-1): half a place. Out of a tie to just above or below it; alone on a rank, into a tie with the next one
export const moveRank = (order, id, by) => {
  const at = rankOf(order, id)
  if (at < 0) return order
  if (order[at].length > 1) {
    const rest = order[at].filter(x => x !== id)
    return [...order.slice(0, at), ...by > 0 ? [[id], rest] : [rest, [id]], ...order.slice(at + 1)]
  }
  const next = order[at - by]
  return next ? order.map(rank => rank === next ? [...rank, id] : rank).filter((rank, i) => i !== at) : order
}
export const isRated = draft => !!(draft.order.length || draft.group.trim() || Object.values(draft.notes).some(note => note.trim()))
// "+38" or "−12": what the saved round changed
export const diffText = points => points > 0 ? `+${points}` : points < 0 ? `−${-points}` : '±0'
const diffOf = points => el('b', { className: points > 0 ? 'up' : points < 0 ? 'down' : '', textContent: ` ${diffText(points)}`, title: 'Change by this round' })
// what was said about exactly these pads: true (go together), false (clash) or null
export const sayGroup = (ids, groups) => groups.find(g => g.ids.length === ids.length && g.ids.every(id => ids.includes(id)))?.fits ?? null
// 830, "8.4k", "1.2M"
export const countText = n => n < 1000 ? String(n) : n < 999500 ? `${(n / 1000).toFixed(n < 9950 ? 1 : 0)}k` : `${(n / 1e6).toFixed(1)}M`
export const usdText = usd => usd === null ? 'price unknown' : usd > 0 && usd < 0.01 ? 'under $0.01' : `$${usd.toFixed(2)}`
export const tokensText = c => `${countText(c.input + c.cacheRead + c.cacheWrite)} tokens in, ${countText(c.output)} out`
// one round's cost in a line; Compete asks nobody, rounds from before the tracking have none
export const costText = ({ mode, cost }) => cost ? `Cost: ${cost.usd === null ? '' : 'about '}${usdText(cost.usd)}, ${tokensText(cost)}${cost.unreported ? ' (not all known)' : ''}`
  : mode === 'compete' ? 'Cost: none, Claude was not asked' : 'Cost: not recorded'
// "brightness 62, echo 20": where a new sound's knobs belong, in percent
export const knobText = set => Object.entries(set).map(([job, v]) => `${job} ${Math.round(v * 100)}`).join(', ')
// the note number of pad i (0 = top) of column col on the Launchpad X
export const padNote = (col, i) => (8 - i) * 10 + col

// button: the sidebar's; section: what holds it (hidden for tracks without feedback); onOpen: other drawers close
export const mountPatternFeedback = ({ button, section, onOpen = () => {} }) => {
  const panel = el('aside', { id: 'feedbackDrawer', hidden: true })
  document.body.append(panel)
  let track = null, state = null, lp = null, mode = 'generate', unit = 'pad', column = null, working = null, message = '', error = false
  let draft = { round: null, order: [], notes: {}, group: '', saved: true }
  const settings = { energy: 5, groove: 5, mood: 3 }
  let instruction = '', slot = null, swapWords = {}, scoresOpen = false, costOpen = false
  let wordsOf = null   // the round the swap texts belong to
  const isOpen = () => !panel.hidden
  // the pads picked with Shift, as SuperCollider has them, that the next Generate or Compete can replace: new sounds always, the six
  // patterns of one sound once they are on the pads
  const canPick = () => !isColumn() && !!lp?.picked && (isNew() || (onPads() && state.round.patterns.length === soundHere()?.count))
  // the sound a column's marked pads are for: the one chosen here, new sounds in the other columns
  const pickSound = col => col === soundHere()?.col ? (canPick() ? soundHere() : null) : state.sounds.find(s => s.col === col && s.fresh)
  // every column with marked pads: [{ sound, rows }]
  const marked = () => !isColumn() && lp?.picked ? lp.picked.pads.map(({ col, rows }) => {
    const sound = pickSound(col)
    return { col, sound, rows: rows.filter(i => i < sound?.count), dropped: rows.some(i => !(i < sound?.count)) } }) : []
  const picks = () => marked().find(m => m.col === soundHere().col)?.rows ?? []
  const setPicks = (rows, col = soundHere().col) => ask('pick', { col, rows }).catch(e => { say(e.message, true); render() })

  const say = (text, bad = false) => { message = text; error = bad }
  // a new round's empty rating, or the saved one of a round seen before
  const take = next => {
    state = next
    slot = next.slot ?? slot
    column = next.column ?? next.sounds.find(s => s.slot === slot)?.column ?? column
    if (next.round && next.round.round !== draft.round) {
      draft = { round: next.round.round, order: next.rating?.order ?? [], notes: { ...next.rating?.notes }, group: next.rating?.group ?? '', saved: true }
    }
    if (!next.round || next.round.round !== wordsOf) { swapWords = {}; wordsOf = next.round?.round ?? null }
    if (!next.round) draft = { round: null, order: [], notes: {}, group: '', saved: true }
  }
  const run = async (what, text) => {
    if (working) return
    const started = Date.now()
    working = text
    say(text)
    render()
    const clock = setInterval(() => { const out = panel.querySelector('output'); if (out) out.textContent = `${text} ${Math.round((Date.now() - started) / 1000)} s` }, 1000)
    try { await what() } catch (e) { say(e.message, true) } finally { clearInterval(clock); working = null; render(); if (isOpen()) followPicks() }
  }
  const isColumn = () => unit === 'column'
  // the column's choices: new sounds first
  const choicesOf = wanted => state.sounds.filter(s => s.column === wanted).sort((a, b) => b.fresh - a.fresh)
  const soundHere = () => state?.sounds.find(s => s.slot === slot)
  const isNew = () => !isColumn() && !!soundHere()?.fresh
  const target = () => isColumn() ? { column } : { slot }
  // of: { slot } or { column }; nothing: only what the track offers
  const load = async (of = {}) => { take(await ask(`state?${new URLSearchParams({ track, ...of })}`)) }
  const save = async () => {
    take(await ask('rate', { track, round: draft.round, order: draft.order, notes: draft.notes, group: draft.group }))
    draft.saved = true
  }
  const saveOpen = async () => { if (!draft.saved && isRated(draft)) await save() }
  const change = () => { draft.saved = false; panel.querySelectorAll('.score b').forEach(b => b.remove()); const go = panel.querySelector('.save'); if (go) go.disabled = !isRated(draft) }

  const next = () => run(async () => {
    const chosen = marked().filter(m => m.rows.length), columns = chosen.map(m => ({ slot: m.sound.slot, only: m.rows }))
    await saveOpen()
    const result = await ask(isColumn() ? 'draw' : mode, { track, ...target(), ...!isColumn() && { ...mode === 'generate' && { ...settings, prompt: instruction }, ...columns.length && { columns } } })
      // a failed round costs too: the totals again, then the reason
      .catch(async e => { await load(target()).catch(() => {}); throw e })
    take(result)
    const failed = (result.failed ?? []).map(f => `${f.column}: ${f.error}`).join('. ')
    say(result.notDealt ? `Kept, but not on the pads: ${result.notDealt}` : failed ? `Not made: ${failed}` : isColumn() ? 'All of it plays. Swap what does not fit, then keep the column.' : `On the pads. Tap one to hear it, then rank them${result.round.only ? ', also those that stayed' : ''}.${result.made?.length > 1 ? ' Each column has its own ranking.' : ''}`, !!(result.notDealt || failed))
  }, mode === 'compete' ? 'Drawing …' : isColumn() ? 'Drawing …' : marked().filter(m => m.rows.length).length > 1 ? 'Claude writes for each column …' : isNew() ? 'Claude writes new sounds …' : picks().length ? 'Claude writes new patterns …' : 'Claude writes six patterns …')
  const changed = result => { take(result); say(result.notDealt ? `Kept, but not on the pads: ${result.notDealt}` : 'It plays from the next bar.', !!result.notDealt) }
  const swap = pattern => run(async () => {
    const text = (swapWords[pattern.pad] ?? '').trim()
    // a failed request costs too
    const result = await ask('swap', { track, round: state.round.round, pad: pattern.pad, text }).catch(async e => { if (text) await load(target()).catch(() => {}); throw e })
    delete swapWords[pattern.pad]
    changed(result)
  }, (swapWords[pattern.pad] ?? '').trim() ? 'Claude looks for a stem …' : 'Drawing …')
  const back = () => run(async () => changed(await ask('back', { track, round: state.round.round })), 'Taking it back …')
  const keep = () => run(async () => { await saveOpen(); take(await ask('keep', { track, round: state.round.round })); say('Kept.') }, 'Saving …')
  const saveRound = () => run(async () => { await save(); say(isColumn() ? 'Saved.' : 'Saved. The change is beside each score.') }, 'Saving …')
  const showAgain = () => run(async () => { const r = await ask('show', { track, ...target() }); take(r); say(r.notDealt ?? 'On the pads.', !!r.notDealt) }, 'Putting them on the pads …')
  const pick = of => run(async () => { await saveOpen(); await load(of); say('') }, 'Loading …')
  const pickUnit = next => {
    if (unit === next) return
    unit = next
    followPicks()
    if (isColumn()) { mode = 'generate'; if (!state.columns.includes(column)) column = state.columns[0] }
    else if (state.sounds.find(s => s.slot === slot)?.column !== column) slot = choicesOf(column)[0].slot
    pick(target())
  }
  const playAll = on => ask('play', { on }).catch(e => { say(e.message, true); render() })
  const together = on => ask('together', { on }).catch(e => { say(e.message, true); render() })
  const move = (id, by) => run(async () => { take(await ask('move', { track, slot, id, by })); say('') }, 'Saving …')
  const mark = (ids, fits) => run(async () => { take(await ask('group', { track, round: state.round.round, ids, fits })); say('') }, 'Saving …')

  const press = async i => {
    const { col, rows } = lp?.feedback ?? {}
    if (!col) return
    for (const velocity of [127, 0]) {
      await fetch('sc/lp', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ note: [padNote(col, rows[i]), velocity] }) })
    }
  }
  const onPads = () => !!state?.round && lp?.feedback?.round === state.round.round
  // the patterns heard together, from the next bar at the latest
  const heardIds = () => onPads() ? lp.feedback.next.map(i => state.round.patterns[i]?.id).filter(Boolean) : []
  const names = ids => ids.map(id => state.round.patterns.find(p => p.id === id)).map(p => p.name).join(' + ')
  const soundName = wanted => state.sounds.find(s => s.slot === wanted)?.name ?? wanted
  const paint = () => {
    const live = onPads()
    panel.querySelectorAll('article .play').forEach((play, i) => {
      const now = live && lp.feedback.playing.includes(i), next = live && lp.feedback.next.includes(i)
      play.classList.toggle('playing', now)
      play.classList.toggle('waiting', now !== next)
      play.textContent = next ? '■' : '▶'
      play.disabled = !live
    })
    const heard = heardIds(), said = sayGroup(heard, state?.groups ?? [])
    panel.querySelectorAll('.together button').forEach(b => {
      b.disabled = !live
      b.setAttribute('aria-pressed', String(live && lp.feedback.together === (b.dataset.on === '1')))
    })
    panel.querySelectorAll('.all').forEach(b => { b.disabled = !live })
    panel.querySelectorAll('.fits').forEach(b => {
      b.disabled = !!working || heard.length < 2
      b.setAttribute('aria-pressed', String(said === (b.dataset.fits === '1')))
    })
    const which = panel.querySelector('.heard')
    if (which) which.textContent = heard.length < 2 ? 'Play two or more pads, then say if they fit.' : `Playing together: ${names(heard)}`
    const again = panel.querySelector('.again')
    if (again) again.hidden = live
  }

  const steps = ({ hits, slot, own }) => {
    if (own) return null
    const { steps: size, complexity } = state.sounds.find(s => s.slot === slot)
    return el('div', { className: 'steps' }, ...Array.from({ length: size }, (_, i) => {
      const hit = hits.find(h => h.step === i), extra = hit?.from > (complexity ?? 1), bar = el('b', { className: extra ? 'extra' : '' })
      if (hit) bar.style.height = Math.round(hit.vel * 100) + '%'
      return el('i', { title: hit ? `step ${i + 1}, ${Math.round(hit.vel * 100)} %${hit.note ? `, note ${hit.note}` : ''}${extra ? `, from Complexity ${Math.round(hit.from * 100)} %` : ''}` : '' }, hit && bar)
    }))
  }
  const card = (pattern, i) => {
    const rank = rankOf(draft.order, pattern.id), known = state.patterns.find(p => p.id === pattern.id)
    return el('article', {},
      el('div', { className: isColumn() ? 'head whole' : 'head' },
        !isColumn() && el('button', { type: 'button', className: rank >= 0 ? 'on' : '', title: 'Rank: click best first, again to take it out', ariaLabel: `Rank ${pattern.name}`,
          onclick: () => { draft.order = toggleRank(draft.order, pattern.id); change(); render() } }, rank >= 0 ? String(rank + 1) : '–'),
        !isColumn() && el('div', { className: 'move' }, ...rank < 0
          ? [el('button', { type: 'button', textContent: '=', disabled: !draft.order.length, title: 'A tie: the same rank as the last one given',
            ariaLabel: `Tie ${pattern.name} with the last rank`, onclick: () => { draft.order = tieRank(draft.order, pattern.id); change(); render() } })]
          : [[1, '+', 'up'], [-1, '−', 'down']].map(([by, sign, way]) => el('button', { type: 'button', textContent: sign, title: `Rank ${way}; a tie comes first`,
            disabled: moveRank(draft.order, pattern.id, by) === draft.order, ariaLabel: `Move ${pattern.name} ${way}`,
            onclick: () => { draft.order = moveRank(draft.order, pattern.id, by); change(); render() } }))),
        el('button', { type: 'button', className: 'play', title: isColumn() ? `Pad ${soundName(pattern.pad)}` : `Pad ${i + 1}`, ariaLabel: `Play ${pattern.name}`, onclick: () => press(i) }, '▶'),
        el('span', { className: 'name', textContent: pattern.name }),
        isColumn() && el('span', { className: 'score', title: 'Its own score, from Pad', textContent: pattern.score ?? 'new' }),
        !isColumn() && el('span', { className: 'score' }, known?.rounds ? String(known.score) : 'new',
          draft.saved && state.diffs && diffOf(state.diffs[pattern.id]))),
      pattern.own && el('div', { className: 'uses', textContent: 'the track\'s own sound' }),
      state.round.only?.includes(i) && el('div', { className: 'uses', textContent: 'new in this round' }),
      (pattern.uses || isColumn()) && el('div', { className: 'uses', textContent: pattern.uses ?? soundName(pattern.slot) }),
      pattern.set && el('div', { className: 'uses', title: 'The column\'s knobs go here when you press the pad. Turn them while it plays alone, and it keeps your setting.', textContent: knobText(pattern.set) }),
      steps(pattern),
      pattern.why && !isColumn() && el('div', { className: 'why', textContent: pattern.why }),
      isColumn() ? el('div', { className: 'swap' }, el('textarea', { rows: 1, maxLength: 500, placeholder: 'Why? Empty = by the scores', ariaLabel: `Why swap ${pattern.name}`,
        value: swapWords[pattern.pad] ?? '', oninput: event => { swapWords[pattern.pad] = event.target.value } }),
      el('button', { type: 'button', disabled: !!working, textContent: 'Swap', title: 'Another stem on this pad. With words, Claude picks or writes it', ariaLabel: `Swap ${pattern.name}`, onclick: () => swap(pattern) }))
      : el('textarea', { rows: 1, maxLength: 500, placeholder: 'Note on this one', ariaLabel: `Note on ${pattern.name}`, value: draft.notes[pattern.id] ?? '',
        oninput: event => { draft.notes[pattern.id] = event.target.value; change() } }))
  }
  // which pads the next Generate replaces
  const pickRow = () => {
    const { col, count } = soundHere(), names = lp.columns?.[col - 1]?.variants ?? [], on = picks(), all = marked().filter(m => m.rows.length)
    const elsewhere = all.filter(m => m.col !== col)
    return el('div', { className: 'pads' },
      el('p', { className: 'hint', textContent: all.length ? `${mode === 'compete' ? 'Ranked stems replace' : 'Generate replaces'} the marked pads${elsewhere.length ? `, also in ${elsewhere.map(m => `${m.sound.column} (${m.rows.length})`).join(', ')}` : ''}. The others stay and are ranked too.${all.length > 1 && mode === 'generate' ? ` ${all.length} requests, one per column.` : ''}`
        : `All pads ${mode === 'compete' ? 'compete' : 'get new ones'}. Shift + click pads (or hold Shift on the Launchpad) to replace only those, in any column with new sounds.` }),
      el('div', { className: 'chips' }, ...Array.from({ length: count }, (_, i) => el('button', { type: 'button', ariaPressed: String(on.includes(i)), disabled: !!working,
        title: `Pad ${i + 1}: replace it or let it stay`, textContent: names[i] || `Pad ${i + 1}`, onclick: () => setPicks(on.includes(i) ? on.filter(x => x !== i) : [...on, i].sort()) }))),
      all.length > 0 && el('button', { type: 'button', className: 'clear', disabled: !!working, textContent: 'Clear marks', onclick: () => setPicks([], 0) }))
  }
  // with rounds in several columns: which one is shown and ranked
  const roundTabs = () => {
    const open = (lp?.feedback?.rounds ?? []).map(r => ({ ...r, name: lp.columns?.[r.col - 1]?.name })).filter(r => r.name && state.sounds.some(s => s.slot === r.slot)).sort((a, b) => a.col - b.col)
    return open.length > 1 && !isColumn() && el('div', { className: 'modes tabs' }, ...open.map(r => el('button', { type: 'button', textContent: r.name, disabled: !!working,
      ariaPressed: String(r.round === state.round?.round), title: `Show and rank ${r.name}`, onclick: () => { pick({ slot: r.slot || choicesOf(r.name)[0].slot }) } })))
  }
  let picksShown = ''
  const followPicks = () => {
    if (!lp?.picked || !state) return
    // SuperCollider started anew, or the track did
    const wanted = !isColumn()
    if (lp.picked.on !== wanted) return void ask('picking', { on: wanted }).catch(() => {})
    // the round shown here is the one Play all is about
    const mine = lp.feedback?.rounds?.find(r => r.round === state.round?.round)
    if (mine && lp.feedback.round !== mine.round) ask('current', { col: mine.col }).catch(() => {})
    // a mark that nothing can come of goes again
    const lost = wanted && !working && marked().find(m => m.dropped)
    if (lost) {
      say(lost.sound?.fresh ? `New sounds go on the top ${lost.sound.count} pads of ${lost.sound.column}.` : choicesOf(soundHere().column)[0].fresh && lost.col === soundHere().col ? 'Choose New sounds, or put six patterns of this sound on the pads first.'
        : 'No new sounds for this column: mark pads on tops, bass, melody or harmony.')
      render()
      return void setPicks(lost.rows, lost.col)
    }
    const shown = JSON.stringify([marked(), lp.feedback?.rounds, canPick(), lp.columns?.[(soundHere()?.col ?? 1) - 1]?.variants])
    if (shown !== picksShown && !panel.contains(document.activeElement?.closest('textarea, input') ?? null)) { picksShown = shown; if (!working) render() }
  }
  // what Generate makes: "6", "2 of 6", or over several columns "5 pads"
  const goText = count => {
    const all = marked().filter(m => m.rows.length), n = all.flatMap(m => m.rows).length
    return !n ? count : all.length > 1 ? `${n} pads in ${all.length} columns` : all[0].col !== soundHere().col ? `${n} on ${all[0].sound.column}` : n < count ? `${n} of ${count}` : count
  }
  const slider = key => {
    const out = el('output', { textContent: settings[key] })
    return [el('label', { className: 'setting' }, key, el('input', { type: 'range', min: 0, max: 10, value: settings[key], ariaLabel: key,
      oninput: event => { settings[key] = Number(event.target.value); out.textContent = settings[key] } }), out),
    el('div', { className: 'ends' }, ...ENDS[key].map(text => el('span', { textContent: text })))]
  }
  const render = () => {
    if (!isOpen()) return
    const at = panel.scrollTop, sounds = state?.sounds ?? [], here = soundHere(), count = here?.count ?? 6
    const modeButton = (id, text) => el('button', { type: 'button', ariaPressed: String(mode === id), disabled: !!working || (id === 'compete' && isColumn()),
      title: id === 'compete' && isColumn() ? 'Whole columns cannot compete yet' : '', onclick: () => { mode = id; say(''); followPicks(); render() } }, text)
    const unitButton = (id, text, title) => el('button', { type: 'button', title, ariaPressed: String(unit === id), disabled: !!working || !state, onclick: () => pickUnit(id) }, text)
    const choice = (label, options, value, onPick) => {
      const select = el('select', { ariaLabel: label, disabled: !!working }, ...options.map(([v, text]) => new Option(text, v)))
      select.value = value
      select.onchange = () => onPick(select.value)
      return select
    }
    const ranked = (state?.patterns ?? []).filter(p => p.rounds), anyMarks = marked().some(m => m.rows.length)
    panel.replaceChildren(...[
      el('button', { className: 'close', type: 'button', title: 'Close: the pads are the column\'s sounds again', ariaLabel: 'Close', onclick: () => close() }, '×'),
      el('h2', {}, 'Pattern feedback'),
      el('div', { className: 'modes' }, modeButton('generate', 'Generate'), modeButton('compete', 'Compete')),
      el('div', { className: 'modes' }, unitButton('pad', 'Pad', 'Six patterns of one sound, or six new sounds'), unitButton('column', 'Column', 'A whole column, drawn from the stems you heard')),
      here && el('div', { className: 'pick' },
        choice('Column', isColumn() ? state.columns.map(c => [c, c]) : [...new Set(sounds.map(s => s.column))].map(c => [c, c]), isColumn() ? column : here.column,
          c => pick(isColumn() ? { column: c } : { slot: choicesOf(c)[0].slot })),
        !isColumn() && choice('Sound', choicesOf(here.column).map(s => [s.slot, s.fresh ? 'New sounds' : s.name]), slot, wanted => pick({ slot: wanted }))),
      isColumn() && el('p', { className: 'hint', textContent: state.waits ?? 'Draws one stem for each pad from those you heard in this column. What you ranked and kept makes better ones likelier. No Claude request.' }),
      mode === 'generate' && !isColumn() && el('div', {}, ...Object.keys(ENDS).flatMap(slider),
        el('textarea', { rows: 2, maxLength: 500, placeholder: 'Instruction, e.g. more space on the 4', ariaLabel: 'Instruction', value: instruction,
          oninput: event => { instruction = event.target.value } })),
      canPick() && pickRow(),
      mode === 'compete' && !anyMarks && el('p', { className: 'hint', textContent: state?.ready ? `${count} of the better half of the ranked ones play against each other.`
        : `Needs ${count} ranked ones of this sound (${ranked.length} so far).` }),
      mode === 'generate' && isNew() && el('p', { className: 'hint', textContent: `New sounds, each with its own pattern, equally loud. Pick a sound above to compare patterns only.` }),
      el('button', { className: 'go', type: 'button', disabled: !!working || !here || (mode === 'compete' && !state.ready && !anyMarks) || (isColumn() && !!state.waits), onclick: next },
        isColumn() ? 'Draw column' : mode === 'generate' ? `Generate ${goText(count)}` : `Draw ${goText(count)}`),
      el('output', { className: error ? 'error' : '', textContent: message, ariaLive: 'polite' }),
      state?.round && el('div', {},
        roundTabs(),
        el('h3', {}, isColumn() ? `This column${state.score === undefined ? '' : `, ${state.score}`}` : 'This round'),
        (!isColumn() || state.round.cost) && el('p', { className: 'hint cost', textContent: costText(state.round) }),
        !isColumn() && el('p', { className: 'hint', textContent: 'Click the left boxes best first. = gives a tie with the last rank, + and − move a ranked one. What you leave out counts as below the ranked ones.' }),
        el('button', { className: 'again', type: 'button', disabled: !!working, onclick: showAgain }, 'Put on the pads'),
        !isColumn() && el('div', { className: 'modes together' }, ...[['0', 'One at a time'], ['1', 'Together']].map(([on, text]) =>
          withData({ on }, 'button', { type: 'button', textContent: text, title: on === '1' ? 'A tap adds a pad or takes it out' : 'A tap plays that pad alone', onclick: () => together(on === '1') }))),
        el('div', { className: 'modes' }, el('button', { type: 'button', className: 'all', onclick: () => playAll(true) }, 'Play all'),
          el('button', { type: 'button', className: 'all', onclick: () => playAll(false) }, 'All off')),
        ...state.round.patterns.map(card),
        isColumn() && el('div', { className: 'modes keep' }, el('button', { type: 'button', disabled: !!working || !state.canBack, textContent: 'Back', title: 'The last swap taken back', onclick: back }),
          el('button', { type: 'button', disabled: !!working || state.kept, textContent: state.kept ? 'Kept' : 'Keep column', title: 'Better than what you swapped out, and saved', onclick: keep })),
        el('h3', {}, 'What fits'),
        el('p', { className: 'hint heard', ariaLive: 'polite' }),
        el('div', { className: 'modes' }, ...[['1', 'Goes together'], ['0', 'Clashes']].map(([fits, text]) =>
          withData({ fits }, 'button', { type: 'button', className: 'fits', onclick: () => { const ids = heardIds(); mark(ids, sayGroup(ids, state.groups) === (fits === '1') ? null : fits === '1') } }, text))),
        state.groups.length > 0 && el('ul', {}, ...state.groups.map(g => el('li', {}, el('span', { textContent: `${g.fits ? '✓' : '✕'} ${names(g.ids)}` }),
          el('button', { type: 'button', title: 'Take back', ariaLabel: `Take back ${names(g.ids)}`, onclick: () => mark(g.ids, null) }, '×')))),
        el('textarea', { rows: 2, maxLength: 500, placeholder: isColumn() ? 'Note on the whole column' : 'Note on the whole group', ariaLabel: 'Note on the whole', value: draft.group,
          oninput: event => { draft.group = event.target.value; change() } }),
        el('button', { className: 'go save', type: 'button', disabled: !!working || draft.saved || !isRated(draft), onclick: saveRound }, isColumn() ? 'Save note' : 'Save round')),
      isColumn() && state?.columnsKept?.length > 0 && el('details', { open: scoresOpen, ontoggle: event => { scoresOpen = event.target.open } }, el('summary', {}, `Kept columns (${state.columnsKept.length})`),
        el('ol', {}, ...state.columnsKept.map(c => el('li', {}, el('div', { className: 'kept' }, el('span', { textContent: c.names.join(' + ') }), el('span', { textContent: c.score })))))),
      ranked.length > 0 && el('details', { open: scoresOpen, ontoggle: event => { scoresOpen = event.target.open } }, el('summary', {}, `Scores (${ranked.length})`),
        el('ol', {}, ...ranked.slice(0, 30).map(p => el('li', {}, el('div', {},
          el('span', { textContent: p.name }), el('span', { textContent: p.score }),
          ...[[1, '+', 'up', ranked[0]], [-1, '−', 'down', ranked.at(-1)]].map(([by, sign, way, end]) => el('button', { type: 'button', textContent: sign,
            disabled: !!working || p === end, title: `One place ${way}`, ariaLabel: `Move ${p.name} one place ${way}`, onclick: () => move(p.id, by) }))))))),
      state?.cost.all.rounds > 0 && el('details', { className: 'costs', open: costOpen, ontoggle: event => { costOpen = event.target.open } },
        el('summary', {}, `Cost (today ${usdText(state.cost.today.usd)})`),
        el('dl', {}, ...[['Today', 'today'], ['This month', 'month'], ['In all', 'all']].flatMap(([text, key]) => {
          const c = state.cost[key]
          return [el('dt', {}, text), el('dd', {}, el('b', { textContent: usdText(c.usd) }), ` ${c.rounds} ${c.rounds === 1 ? 'round' : 'rounds'}${c.failed ? `, ${c.failed} failed` : ''}`,
            el('div', { textContent: tokensText(c) + (c.unreported ? `, ${c.unreported} not known` : '') }))]
        })),
        el('p', { className: 'hint', textContent: 'This track only. Claude Code\'s estimate at list price, not a bill: with a Claude subscription it normally comes out of the plan\'s usage.' }))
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
      if (!state) await load()
      // the pad tapped last, if its patterns can be ranked
      const focused = lp?.seq && state.sounds.find(s => s.name === lp.seq.name)
      slot ??= focused?.slot ?? state.sounds[0].slot
      await load(target())
      say('')
    }, 'Loading …')
    followPicks()
  }
  const close = () => {
    if (panel.hidden) return
    saveOpen().catch(() => {})
    panel.hidden = true
    document.body.classList.remove('drawer-open')
    button.setAttribute('aria-expanded', 'false')
    if (lp?.picked?.on) ask('picking', { on: false }).catch(() => {})
    if (lp?.feedback) ask('close', { track }).catch(() => {})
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
      state = slot = column = null
      unit = 'pad'
    },
    // the Launchpad as SC reports it (its feedback: { round, col, rows, together, playing: [pads], next: [pads] }, its rounds: every open one, its picked: { on, pads: [{ col, rows }] })
    onLp: data => { lp = data; if (isOpen()) { followPicks(); paint() } }
  }
}
