// Pattern feedback, the server's side (docs/features/pattern-feedback.md): asks Claude for six patterns of a sound, six new sounds with
// a pattern each (slot new:<column>), or draws six from the history, puts them on the Launchpad column (sc/lib/feedback.scd) and keeps every round.
//   GET  /feedback/state?track=<id>[&slot=<slot> | &column=<name>]  → { track, sounds: [{ slot, name, column, steps, fresh, count }], columns, busy, cost,
//                             slot | column, round, rating, diffs, groups, patterns, ready }
//                             round: the latest one of the sound or column; diffs: { id: points its ranking brought }; groups: its pads said to go together or to clash;
//                             cost: { today, month, all }, what Claude used for this track; round.cost: for this round (pattern-feedback-cost.mjs)
//                             patterns: all of the sound, best first; ready: Compete has enough (both only with a slot)
//                             with a column: score, kept, canBack, columnsKept: [{ round, names, score }], waits: why none can be drawn, or null
//   POST /feedback/generate   { track, slot, energy, groove, mood, prompt, only: [pads, 0 = top] }  → the state, with a new round on the pads; only: just these get new ones;
//                             columns: [{ slot, only }] instead of only: several columns, a round each, slot: the one to show; answers made and failed too
//   POST /feedback/compete    { track, slot, only | columns }                 → the same, drawn from the history
//   POST /feedback/draw       { track, column }                              → the column's state, with a column drawn from the stems heard so far
//   POST /feedback/swap       { track, round, pad, text }                     → one pad of it changed: by the scores, or by Claude when there is a text
//   POST /feedback/back       { track, round }                                → the last swap taken back
//   POST /feedback/keep       { track, round }                                → the column as it is now is kept
//   POST /feedback/show       { track, slot | column }                        → the latest round on the pads again
//   POST /feedback/rate       { track, round, order: [[ids of a rank], … best first], notes: { id: text }, group }  → the state
//   POST /feedback/group      { track, round, ids, fits: true | false | null }  → the state; null takes it back
//   POST /feedback/move       { track, slot, id, by: 1 | -1 }                 one place up or down in the sound's scores
//   POST /feedback/play       { on }                                          every pad of the round on or off
//   POST /feedback/picking    { on }, /feedback/pick { col, rows }             Shift + tap picks pads for only; these pads of a column are picked (col 0: none)
//   POST /feedback/current    { col }                                         the column that play is about, when several have a round open
//   POST /feedback/together   { on }                                          a tap adds a pattern to those that play, or plays it alone
//   POST /feedback/close                                                      the pads are the column's sounds again
// Own pages only. The history is one file per track that is only ever added to, outside the repo and so shared by every copy of the
// player (a track made from another one goes on with that one's: "feedbackTrack" in its file): ~/Documents/cerulean-echoes/pattern-feedback/<track>.jsonl (CE_FEEDBACK_DIR). Scores are never stored: replayed from it.
// Claude is Claude Code on this computer (`claude -p`, with the user's own sign-in; nothing to install here, no key):
// CE_CLAUDE_BIN names the program, CE_CLAUDE_MODEL the model.
import { spawn } from 'child_process'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { SCHEMA, SYSTEM, buildPrompt, cleanGroup, cleanPrompt, cleanRating, cleanSettings,
  drawRound, feedbackColumns, feedbackSounds, graphOf, guestSetup, lastColumn, movePast, newPatterns, ranksOf, replay, schemaOf, signature, toDeal, toItem, turnedKnobs } from './pattern-feedback-core.mjs'
import { addUsage, costTotals, roundCost, usageOf } from './pattern-feedback-cost.mjs'
import { buildSwapPrompt, candidates, columnHistory, columnModel, columnScore, drawColumn, drawSwap, missing, stayOf, swapSchema, swapSound, toStem, triedOn } from './pattern-feedback-columns.mjs'
import { bestBrightness, gainFor, listenAll, readWav } from './pattern-feedback-master.mjs'
import { describeSound, soundLine } from './pattern-feedback-sounds.mjs'

const TIMEOUT = 180e3
const fail = (status, message) => Object.assign(new Error(message), { status })

export const feedbackDir = () => process.env.CE_FEEDBACK_DIR ?? path.join(os.homedir(), 'Documents', 'cerulean-echoes', 'pattern-feedback')

// --- the history file ---
export const readEvents = file => {
  if (!fs.existsSync(file)) return []
  return fs.readFileSync(file, 'utf8').split('\n').filter(Boolean).flatMap(row => {
    // a line cut off by a crash is left out, the rest counts
    try { return [JSON.parse(row)] } catch { return [] }
  })
}
const addEvent = (file, event) => {
  fs.mkdirSync(path.dirname(file), { recursive: true })
  // after a cut-off line, start a new one
  const text = fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : ''
  fs.appendFileSync(file, (text && !text.endsWith('\n') ? '\n' : '') + JSON.stringify(event) + '\n')
}

// --- Claude ---
// the app starts the player without the Terminal's PATH, so the usual places are looked at too
export const findClaude = () => {
  if (process.env.CE_CLAUDE_BIN) return fs.existsSync(process.env.CE_CLAUDE_BIN) ? process.env.CE_CLAUDE_BIN : null
  const home = os.homedir()
  const dirs = [...(process.env.PATH ?? '').split(':'), path.join(home, '.local/bin'), path.join(home, '.claude/local'), '/opt/homebrew/bin', '/usr/local/bin']
  return dirs.filter(Boolean).map(dir => path.join(dir, 'claude')).find(file => fs.existsSync(file)) ?? null
}
// no tools, no project files, no saved session: only the prompt goes in and patterns come out
const claudeArgs = schema => ['-p', '--output-format', 'json', '--json-schema', JSON.stringify(schema), '--system-prompt', SYSTEM,
  '--model', process.env.CE_CLAUDE_MODEL || 'claude-opus-5-6', '--effort', 'low', '--tools', '', '--strict-mcp-config', '--safe-mode',
  '--no-session-persistence']
// spent: called once per request that ran, with what it used (null: it ended without saying so), before the answer is judged
export const askClaude = (prompt, { bin = findClaude(), timeout = TIMEOUT, schema = SCHEMA, spent = () => {} } = {}) => new Promise((resolve, reject) => {
  if (!bin) return reject(fail(503, 'Claude Code is not installed on this computer: install it, then run "claude" once in the Terminal to sign in'))
  const { CLAUDECODE, ...env } = process.env
  const child = spawn(bin, claudeArgs(schema), { cwd: os.tmpdir(), stdio: ['pipe', 'pipe', 'pipe'],
    env: { ...env, PATH: [env.PATH, path.dirname(process.execPath)].filter(Boolean).join(':') } })
  let out = '', err = '', late = false
  const timer = setTimeout(() => { late = true; child.kill() }, timeout)
  child.stdout.on('data', chunk => { out += chunk })
  child.stderr.on('data', chunk => { err += chunk })
  child.stdin.on('error', () => {})   // it ended before it read the prompt: 'close' tells why
  child.on('error', error => { clearTimeout(timer); reject(fail(502, `Claude Code did not start: ${error.message}`)) })
  child.on('close', code => {
    clearTimeout(timer)
    let answer = null
    try { answer = JSON.parse(out) } catch { /* told below */ }
    spent(usageOf(answer))
    if (late) return reject(fail(504, `Claude gave no answer in ${timeout / 1000} s`))
    if (!answer) return reject(fail(502, `Claude Code failed (code ${code}): ${(err || out).trim().slice(0, 300)}`))
    if (answer.is_error) {
      const why = String(answer.result ?? 'no reason given').slice(0, 300)
      return reject(fail(502, /auth|sign|log(ged)? ?in/i.test(why) ? `Claude Code is not signed in: run "claude" in the Terminal once (${why})` : `Claude: ${why}`))
    }
    if (!answer.structured_output) return reject(fail(502, 'Claude sent no patterns: try again, or change the instruction'))
    resolve(answer.structured_output)
  })
  child.stdin.end(prompt)
})

const readBody = async request => {
  let body = ''
  for await (const chunk of request) body += chunk
  try { return JSON.parse(body || '{}') } catch { throw fail(400, 'not JSON') }
}

// find: the catalogue's; getSc: the SuperCollider link; ask(prompt, { schema, spent }) → { patterns }
export const createPatternFeedback = ({ find, getSc, ask = askClaude, dir = feedbackDir, random = Math.random, now = Date.now,
  events: log = { log () {} } }) => {
  let busy = null   // the slot or column Claude writes for

  const open = id => {
    const entry = find(String(id ?? ''))
    if (!entry?.path?.endsWith('.instrument')) throw fail(404, `no instrument '${id}'`)
    const instrument = JSON.parse(fs.readFileSync(entry.path, 'utf8'))
    const file = path.join(dir(), `${path.basename(instrument.feedbackTrack ?? entry.id)}.jsonl`)
    return { id: entry.id, instrument, sounds: feedbackSounds(instrument), file, history: readEvents(file) }
  }
  const soundOf = (track, slot) => track.sounds.find(s => s.slot === slot) ?? (() => { throw fail(400, `no pattern feedback for '${slot}'`) })()
  const columnOf = (track, column) => {
    if (!feedbackColumns(track.sounds).includes(column)) throw fail(400, `no whole column '${column}'`)
  }
  // what a round holds for the page, and the groups said about it
  const roundOf = (track, last) => ({
    round: last ? { round: last.round, mode: last.mode, only: last.only ?? null, cost: roundCost(track.history, last.round), settings: last.settings, prompt: last.prompt, patterns: last.patterns.map(p => ({ slot: last.slot, ...p, ...p.sound && { uses: soundLine(p.sound), set: settingOf(track, freshOf(track, last.column ?? soundOf(track, last.slot).column), p).knobs } })) } : null,
    rating: last?.rating ? { order: ranksOf(last.rating.order), notes: last.rating.notes, group: last.rating.group } : null,
    diffs: last?.diffs ?? null,
    groups: last ? graphOf(track.history).groups.filter(g => g.ids.every(id => last.patterns.some(p => p.id === id))).map(({ ids, fits }) => ({ ids, fits })) : [] })
  // of: { slot } or { column }
  const stateOf = (track, { slot, column } = {}) => {
    const base = { track: track.id, sounds: track.sounds.map(({ slot, name, column, steps, complexity, fresh = false, count }) => ({ slot, name, column, col: track.instrument.columns.findIndex(c => c.name === column) + 1, steps, complexity, fresh, count })), columns: feedbackColumns(track.sounds), busy, cost: costTotals(track.history, now()) }
    if (column) {
      columnOf(track, column)
      const last = lastColumn(track.history, column), from = columnModel(track.history, track.sounds, column), state = last && from.history.rounds.get(last.round)
      const shown = roundOf(track, state ? { ...last, patterns: state.patterns } : null), solo = new Map(from.pool.map(p => [p.id, p]))
      return { ...base, column, ...shown, patterns: [], ready: false, waits: missing(from.pool, from.pads),
        ...state && { round: { ...shown.round, patterns: shown.round.patterns.map(p => ({ ...p, score: solo.get(p.id)?.rounds ? solo.get(p.id).score : null })) },
          kept: state.kept, canBack: state.versions.length > 0, score: columnScore(from.model, state.patterns) },
        columnsKept: from.history.kept.map(({ round, patterns }) => ({ round, names: patterns.map(p => p.name), score: columnScore(from.model, patterns) })).sort((a, b) => b.score - a.score) }
    }
    if (!slot) return base
    const { count } = soundOf(track, slot), { patterns, rounds } = replay(track.history, slot), last = rounds.at(-1)
    return { ...base, slot, ...roundOf(track, last), patterns: patterns.map(({ met, ...p }) => p), ready: patterns.filter(p => p.rounds > 0 && !p.own).length >= count }
  }
  const add = (track, event) => { addEvent(track.file, event); track.history.push(event) }
  // what the requests of one press used, also when it failed
  const spend = (track, about, used, at) => {
    if (!used.length) return
    const cost = { ...about, ...addUsage(used) }
    add(track, { type: 'cost', at, ...cost })
    log.log('feedback', 'cost', { track: track.id, ...cost })
  }
  const needsPlay = track => { if (getSc().loadedTrack() !== track.id) throw fail(409, 'Press Play first: the patterns go onto the pads of the track that plays') }
  // --- mastering: every new sound gets its place of Brightness and its level before it goes onto a pad ---
  const heardOf = track => Object.assign({}, ...track.history.filter(e => e.type === 'heard').map(e => e.heard))
  // the sounds nobody listened to yet are played into a file and measured, once in their life
  const listenTo = async (track, sound, patterns) => {
    const known = heardOf(track), open = patterns.filter(p => p.sound && !known[p.id])
    if (!open.length) return
    const id = `m${now().toString(36)}`, folder = fs.mkdtempSync(path.join(os.tmpdir(), 'ce-master-')), file = path.join(folder, 'stems.wav'), started = now()
    try {
      const found = await getSc().renderFeedback({ id, file, ...guestSetup(sound), items: open.map((p, i) => ({ ...toItem(p, sound), slot: p.pad ?? sound.pads[i], knobs: p.knobs ?? {} })) })
      const heard = listenAll(readWav(file), found)
      add(track, { type: 'heard', at: at(), heard: Object.fromEntries(open.map((p, i) => [p.id, heard[i]])) })
      log.log('feedback', 'mastered', { track: track.id, of: sound.slot, sounds: open.length, ms: now() - started })
    } catch (error) {
      // SuperCollider then matches them by one hit (feedbackLevels)
      log.log('feedback', 'not mastered', { track: track.id, of: sound.slot, error: error.message })
    } finally { fs.rmSync(folder, { recursive: true, force: true }) }
  }
  // where a new sound's knobs belong: as the user left them, else as Claude wrote them and the mastering found
  const settingOf = (track, sound, p) => {
    const heard = heardOf(track)[p.id], knobs = { ...heard && { brightness: bestBrightness(heard, sound.tone) }, ...p.knobs, ...turnedKnobs(track.history).get(p.id) }
    return { knobs, ...heard && { gain: gainFor(heard, knobs.brightness ?? heard.start, sound.level) } }
  }
  const asItem = (track, sound, p) => p.own ? toItem(p, sound) : ({ ...toItem(p, sound), ...p.sound && { id: p.id, ...settingOf(track, sound, p) } })
  const freshOf = (track, column) => track.sounds.find(s => s.column === column && s.fresh)
  // a column's pads as SuperCollider takes them: a new sound brings its machine's settings, new says how the column plays them
  const onPads = async (track, column, patterns) => {
    const fresh = freshOf(track, column)
    if (fresh) await listenTo(track, fresh, patterns)
    return { items: patterns.map(p => ({ ...asItem(track, soundOf(track, p.slot), p), slot: p.pad })), ...fresh && { new: guestSetup(fresh) } }
  }
  // only: the pads that change, the others play on
  const deal = async (track, round, only) => {
    if (round.unit === 'column') {
      const { patterns } = columnHistory(track.history, round.column).rounds.get(round.round)
      return getSc().dealFeedback({ round: round.round, play: true, ...await onPads(track, round.column, patterns) })
    }
    const sound = soundOf(track, round.slot)
    if (sound.fresh) await listenTo(track, sound, round.patterns)
    return getSc().dealFeedback({ ...toDeal(round, sound), items: round.patterns.map(p => asItem(track, sound, p)), ...only && sound.fresh && { only } })
  }
  // knobs the user turned while a new sound played alone: from now on they are that sound's
  const keepKnobs = async track => {
    if (getSc().loadedTrack() !== track.id) return
    const turned = await getSc().feedbackKnobs().catch(() => [])
    const ids = new Set(track.history.flatMap(e => e.type === 'round' ? e.patterns.map(p => p.id) : e.type === 'swap' ? [e.in.id] : []))
    for (const { id, knobs } of turned) if (ids.has(id)) add(track, { type: 'knobs', at: at(), id, knobs })
  }

  // what each pad holds now: new sounds and the column's own ones, or the open round's patterns of one sound
  const staying = (track, sound, playing) => {
    if (!sound.fresh) return replay(track.history, sound.slot).rounds.at(-1).patterns
    if (!playing) throw fail(502, 'SuperCollider did not say what is on the pads: try again')
    const { patterns } = graphOf(track.history), variants = track.instrument.columns.find(c => c.name === sound.column).variants
    return sound.pads.map(pad => {
      const guest = patterns.get(playing.guests?.find(g => g.slot === pad)?.id)
      if (!guest?.sound) return { id: `own:${pad}`, name: variants.find(v => v.slot === pad).name, why: '', own: true, hits: [] }
      const { id, name, why, hits, sound: own, knobs } = guest
      return { id, name, why, hits, sound: own, ...knobs && { knobs } }
    })
  }
  // six new ones from Claude (as many as the column has pads for new sounds); asked once more for what is missing (too close to one already heard, or empty)
  // round.only: just for these pads; what the others hold stays in the round, to be ranked with them
  // also: the columns that get new stems by requests of their own at the same time
  const generate = async (track, sound, round, spent, playing, also) => {
    const held = round.only && staying(track, sound, playing), wanted = round.only?.length ?? sound.count
    const stay = held ? held.filter((p, i) => !round.only.includes(i)) : []
    const known = new Set(replay(track.history, sound.slot).patterns.map(p => signature(p.hits, p.sound)))
    const base = { sound, sounds: track.sounds, track: track.instrument, playing, settings: round.settings, prompt: round.prompt, events: track.history, stay, also }
    let patterns = []
    for (let tries = 0; tries < 2 && patterns.length < wanted; tries++) {
      const answer = await ask(buildPrompt({ ...base, count: wanted - patterns.length, first: !tries, avoid: patterns }), { schema: schemaOf(sound), spent })
      const found = newPatterns(answer.patterns, sound, { round: round.round, from: patterns.length,
        known: new Set([...known, ...patterns.map(p => signature(p.hits, p.sound))]) })
      patterns = [...patterns, ...found].slice(0, wanted)
    }
    if (patterns.length < Math.min(2, wanted)) throw fail(502, 'Claude sent no usable patterns: try again, or change the instruction')
    if (!held) return patterns
    // too few: the last picked pads keep what they have
    round.only = round.only.slice(0, patterns.length)
    return held.map((p, i) => patterns[round.only.indexOf(i)] ?? p)
  }
  // a swap with words: one of the stems they know, or a new one; asked once more when the answer cannot be used
  const askSwap = async (track, column, from, state, pad, words, id, spent) => {
    const sound = swapSound(track.sounds, column, pad), stay = stayOf(from, state.patterns, pad), out = state.patterns.find(p => p.pad === pad)
    const playing = await getSc().feedbackSounds().catch(() => null), offered = candidates(from, pad, stay, triedOn(state, pad))
    const prompt = buildSwapPrompt({ from, now: state, pad, text: words, sounds: track.sounds, column, track: track.instrument, playing, events: track.history })
    const known = new Set(from.pool.filter(p => p.slot === sound.slot).map(p => signature(p.hits, p.sound)))
    for (let tries = 0; tries < 2; tries++) {
      const answer = await ask(prompt, { schema: swapSchema(sound), spent })
      const picked = offered.find(c => c.stem.id === answer.pick)
      if (picked) return toStem(picked.stem, pad)
      const [made] = newPatterns(answer.patterns, sound, { round: id, known })
      // never the same sound twice in a column
      if (made && ![...stay, out].some(p => made.sound && p.sound && describeSound(p.sound) === describeSound(made.sound))) return toStem({ ...made, slot: sound.slot }, pad)
    }
    throw fail(502, 'Claude sent no usable stem: try again, or write it differently')
  }
  // what a round is about: { sound, only }, only: the picked pads; all of them = a round as always
  const planOf = (track, mode, { slot, only }) => {
    const sound = soundOf(track, slot), picked = [...new Set(only ?? [])].map(Number).sort((a, b) => a - b)
    if (picked.some(i => !(Number.isInteger(i) && i >= 0 && i < sound.count))) throw fail(400, 'only: pads of the column, 0 = the top one')
    const some = picked.length && picked.length < sound.count ? picked : null
    if (some && !sound.fresh && (replay(track.history, sound.slot).rounds.at(-1)?.patterns.length ?? 0) < sound.count) throw fail(409, 'Put six patterns of this sound on the pads first')
    return { sound, only: some }
  }
  // the round of one column, asked or drawn and kept; playing: what plays beside it
  const makeRound = async (track, mode, { sound, only }, body, id, playing, also) => {
    const round = { type: 'round', round: id, at: at(), mode, slot: sound.slot,
      ...mode === 'generate' && { settings: cleanSettings(body), prompt: cleanPrompt(body.prompt) }, ...only && { only } }
    const started = now(), used = []
    try {
      if (mode === 'compete') {
        const held = only && staying(track, sound, playing)
        let drawn
        try { drawn = drawRound(replay(track.history, sound.slot), { count: only?.length ?? sound.count, random, ...held && { held: held.map(p => p.id) } }) } catch (error) { throw fail(409, error.message) }
        round.patterns = held ? held.map((p, i) => drawn[only.indexOf(i)] ?? p) : drawn
      } else round.patterns = await generate(track, sound, round, u => used.push(u), playing, also)
      log.log('feedback', mode, { track: track.id, of: sound.slot, patterns: round.patterns.length, ms: now() - started })
    } finally { spend(track, { of: sound.slot, round: round.round, ok: !!round.patterns }, used, round.at) }
    // kept before it is dealt: the patterns are not lost if the track stopped meanwhile
    add(track, round)
    return round
  }
  // body.columns: several columns at once, a request and a round for each, asked at the same time. The answer is the state of
  // body.slot, or of the first one; failed: the columns without a round
  const begin = async (mode, body) => {
    if (body.column) throw fail(400, mode === 'compete' ? 'Whole columns cannot compete yet' : 'Columns are drawn, not generated')
    const track = open(body.track), several = Array.isArray(body.columns) && body.columns.length > 0
    const plans = (several ? body.columns : [body]).map(one => planOf(track, mode, one))
    if (new Set(plans.map(p => p.sound.column)).size < plans.length) throw fail(400, 'columns: each one once')
    needsPlay(track)
    if (busy) throw fail(409, 'Claude is still writing the last round')
    busy = plans.map(p => p.sound.slot).join(', ')
    let results
    try {
      const playing = mode === 'generate' || plans.some(p => p.only) ? await getSc().feedbackSounds().catch(() => null) : null, id = `r${now().toString(36)}`
      results = await Promise.allSettled(plans.map((plan, i) => makeRound(track, mode, plan, body, several ? `${id}${'abcdefg'[i]}` : id, playing,
        plans.filter(p => p !== plan).map(p => p.sound.column))))
    } finally { busy = null }
    const rounds = results.filter(r => r.status === 'fulfilled').map(r => r.value), failed = results.flatMap((r, i) => r.status === 'rejected' ? [{ column: plans[i].sound.column, error: r.reason.message }] : [])
    if (!rounds.length) throw results[0].reason
    const shown = rounds.find(r => r.slot === body.slot) ?? rounds[0]
    let notDealt = null
    // the shown one last: SuperCollider takes the last as the current one
    for (const round of [...rounds.filter(r => r !== shown), shown]) notDealt = (await dealt(track, round, round.only)).notDealt ?? notDealt
    return { ...stateOf(track, shown), made: rounds.map(r => soundOf(track, r.slot).column), ...failed.length && { failed }, ...notDealt && { notDealt } }
  }
  // a column's stems change with every swap
  const idsOf = (track, round) => [...round.patterns, ...track.history.filter(e => e.type === 'swap' && e.round === round.round).map(e => e.in)].map(p => p.id)
  const dealt = async (track, round, only) => {
    let notDealt = null
    try { needsPlay(track); await deal(track, round, only) } catch (error) { notDealt = error.message }
    return { ...stateOf(track, round), ...notDealt && { notDealt } }
  }

  // the open column round a request is about
  const columnRound = body => {
    const track = open(body.track), round = track.history.findLast(e => e.type === 'round' && e.unit === 'column' && e.round === body.round)
    if (!round) throw fail(404, `no column '${body.round}'`)
    const from = columnModel(track.history, track.sounds, round.column)
    return { track, round, from, state: from.history.rounds.get(round.round) }
  }
  // one pad of the column changes while the others play on
  const dealPad = async (track, round, stem) => {
    let notDealt = null
    try { needsPlay(track); const { items: [item], ...setup } = await onPads(track, round.column, [stem]); await getSc().dealFeedback({ round: round.round, item, ...setup }, 'swap') } catch (error) { notDealt = error.message }
    return { ...stateOf(track, round), ...notDealt && { notDealt } }
  }
  const at = () => new Date(now()).toISOString()

  const routes = {
    draw: async body => {
      const track = open(body.track), column = String(body.column ?? '')
      columnOf(track, column)
      needsPlay(track)
      if (busy) throw fail(409, 'Claude is still writing')
      let patterns
      try { patterns = drawColumn(columnModel(track.history, track.sounds, column), { random }) } catch (error) { throw fail(409, error.message) }
      const round = { type: 'round', round: `r${now().toString(36)}`, at: at(), mode: 'draw', unit: 'column', column, patterns }
      add(track, round)
      return dealt(track, round)
    },
    swap: async body => {
      const { track, round, from, state } = columnRound(body), pad = String(body.pad), words = cleanPrompt(body.text), out = state.patterns.find(p => p.pad === pad)
      if (!out) throw fail(400, `no pad '${pad}' in this column`)
      needsPlay(track)
      if (busy) throw fail(409, 'Claude is still writing')
      const when = at()
      let stem
      if (words) {
        const used = []
        busy = round.column
        try { stem = await askSwap(track, round.column, from, state, pad, words, `s${now().toString(36)}`, u => used.push(u)) } finally {
          busy = null
          spend(track, { of: round.column, round: round.round, ok: !!stem }, used, when)
        }
      } else try { stem = drawSwap(from, state, pad, { random }) } catch (error) { throw fail(409, error.message) }
      add(track, { type: 'swap', round: round.round, at: when, pad, out: out.id, in: stem, by: words ? 'claude' : 'draw', ...words && { text: words } })
      return dealPad(track, round, stem)
    },
    back: async body => {
      const { track, round, state } = columnRound(body)
      if (busy) throw fail(409, 'Claude is still writing')
      if (!state.versions.length) throw fail(409, 'Nothing was swapped')
      const before = state.versions.at(-1), stem = before.find((p, i) => p.id !== state.patterns[i].id)
      add(track, { type: 'back', round: round.round, at: at() })
      return dealPad(track, round, stem)
    },
    keep: async body => {
      const { track, round } = columnRound(body)
      add(track, { type: 'keep', round: round.round, at: at() })
      return stateOf(track, round)
    },
    generate: body => begin('generate', body),
    compete: body => begin('compete', body),
    show: async body => {
      const track = open(body.track)
      const round = body.column ? lastColumn(track.history, body.column) : replay(track.history, soundOf(track, body.slot).slot).rounds.at(-1)
      if (!round) throw fail(404, 'no round yet')
      needsPlay(track)
      return dealt(track, round)
    },
    rate: async body => {
      const track = open(body.track), round = track.history.find(e => e.type === 'round' && e.round === body.round)
      if (!round) throw fail(404, `no round '${body.round}'`)
      let rating
      try { rating = cleanRating(body, idsOf(track, round)) } catch (error) { throw fail(400, error.message) }
      add(track, { type: 'rating', round: round.round, at: new Date(now()).toISOString(), ...rating })
      return stateOf(track, round)
    },
    group: async body => {
      const track = open(body.track), round = track.history.find(e => e.type === 'round' && e.round === body.round)
      if (!round) throw fail(404, `no round '${body.round}'`)
      let group
      try { group = cleanGroup(body, idsOf(track, round)) } catch (error) { throw fail(400, error.message) }
      add(track, { type: 'group', round: round.round, at: new Date(now()).toISOString(), ...group })
      return stateOf(track, round)
    },
    move: async body => {
      const track = open(body.track), { slot } = soundOf(track, body.slot), by = Number(body.by) > 0 ? 1 : -1
      let past
      try { past = movePast(replay(track.history, slot).patterns, body.id, by) } catch (error) { throw fail(409, error.message) }
      add(track, { type: 'move', at: new Date(now()).toISOString(), slot, id: body.id, past, by })
      return stateOf(track, { slot })
    },
    play: async body => { getSc().sendFeedback('play', body.on ? 1 : 0); return {} },
    // Shift + tap picks pads while the drawer is open; pick: these pads, no others
    picking: async body => { getSc().sendFeedback('picking', body.on ? 1 : 0); return {} },
    current: async body => { getSc().sendFeedback('current', Number(body.col) || 0); return {} },
    pick: async body => { getSc().sendFeedback('pick', JSON.stringify({ col: Number(body.col) || 0, rows: (body.rows ?? []).map(Number) })); return {} },
    together: async body => { getSc().sendFeedback('together', body.on ? 1 : 0); return {} },
    close: async body => { if (body.track) await keepKnobs(open(body.track)); getSc().sendFeedback('stop'); return {} }
  }
  // before these, what was turned since the last one is written down (their new pads would take it away)
  const KEEPS = new Set(['generate', 'compete', 'draw', 'swap', 'back', 'keep', 'show', 'rate', 'group'])
  const handle = async (request, response, url, fromOwnPage) => {
    const reply = (status, body) => response.writeHead(status, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' }).end(JSON.stringify(body))
    const name = url.pathname.slice('/feedback/'.length)
    if (!fromOwnPage(request)) return reply(403, { error: 'forbidden' })
    try {
      if (name === 'state' && request.method === 'GET') return reply(200, stateOf(open(url.searchParams.get('track')), Object.fromEntries(url.searchParams)))
      if (!Object.hasOwn(routes, name) || request.method !== 'POST') return reply(404, { error: 'not found' })
      const body = await readBody(request)
      if (KEEPS.has(name)) await keepKnobs(open(body.track))
      return reply(200, await routes[name](body))
    } catch (error) {
      return reply(error.status ?? 500, { error: error.message })
    }
  }
  return { handle }
}
