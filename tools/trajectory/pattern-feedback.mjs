// Pattern feedback, the server's side (docs/features/pattern-feedback.md): asks Claude for six patterns of a sound, six new sounds with
// a pattern each (slot new:<column>) or one pattern for each sound of a column, or draws six from the history, puts them on the Launchpad column (sc/lib/feedback.scd) and keeps every round.
//   GET  /feedback/state?track=<id>[&slot=<slot> | &column=<name>]  → { track, sounds: [{ slot, name, column, steps, fresh, count }], columns, busy, cost,
//                             slot | column, round, rating, diffs, groups, patterns, ready }
//                             round: the latest one of the sound or column; diffs: { id: points its ranking brought }; groups: its pads said to go together or to clash;
//                             cost: { today, month, all }, what Claude used for this track; round.cost: for this round (pattern-feedback-cost.mjs)
//                             patterns: all of the sound, best first; ready: Compete has enough (both only with a slot)
//   POST /feedback/generate   { track, slot | column, energy, groove, mood, prompt }  → the state, with a new round on the pads
//   POST /feedback/compete    { track, slot }                                 → the same, drawn from the history
//   POST /feedback/show       { track, slot | column }                        → the latest round on the pads again
//   POST /feedback/rate       { track, round, order: [[ids of a rank], … best first], notes: { id: text }, group }  → the state
//   POST /feedback/group      { track, round, ids, fits: true | false | null }  → the state; null takes it back
//   POST /feedback/move       { track, slot, id, by: 1 | -1 }                 one place up or down in the sound's scores
//   POST /feedback/play       { on }                                          every pad of the round on or off
//   POST /feedback/together   { on }                                          a tap adds a pattern to those that play, or plays it alone
//   POST /feedback/close                                                      the pads are the column's sounds again
// Own pages only. The history is one file per track that is only ever added to, outside the repo and so shared by every copy of the
// player: ~/Documents/cerulean-echoes/pattern-feedback/<track>.jsonl (CE_FEEDBACK_DIR). Scores are never stored: replayed from it.
// Claude is Claude Code on this computer (`claude -p`, with the user's own sign-in; nothing to install here, no key):
// CE_CLAUDE_BIN names the program, CE_CLAUDE_MODEL the model.
import { spawn } from 'child_process'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { COLUMN_SCHEMA, SCHEMA, SYSTEM, buildColumnPrompt, buildPrompt, cleanGroup, cleanPrompt, cleanRating, cleanSettings, columnPatterns,
  drawRound, feedbackColumns, feedbackSounds, graphOf, lastColumn, movePast, newPatterns, ranksOf, replay, schemaOf, signature, soundsOf, toDeal, toItem } from './pattern-feedback-core.mjs'
import { addUsage, costTotals, roundCost, usageOf } from './pattern-feedback-cost.mjs'
import { soundLine } from './pattern-feedback-sounds.mjs'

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
    const file = path.join(dir(), `${entry.id}.jsonl`)
    return { id: entry.id, instrument, sounds: feedbackSounds(instrument), file, history: readEvents(file) }
  }
  const soundOf = (track, slot) => track.sounds.find(s => s.slot === slot) ?? (() => { throw fail(400, `no pattern feedback for '${slot}'`) })()
  const columnOf = (track, column) => {
    if (!feedbackColumns(track.sounds).includes(column)) throw fail(400, `no whole column '${column}'`)
    return soundsOf(track.sounds, column)
  }
  // what a round holds for the page, and the groups said about it
  const roundOf = (track, last) => ({
    round: last ? { round: last.round, mode: last.mode, cost: roundCost(track.history, last.round), settings: last.settings, prompt: last.prompt, patterns: last.patterns.map(p => ({ slot: last.slot, ...p, ...p.sound && { uses: soundLine(p.sound) } })) } : null,
    rating: last?.rating ? { order: ranksOf(last.rating.order), notes: last.rating.notes, group: last.rating.group } : null,
    diffs: last?.diffs ?? null,
    groups: last ? graphOf(track.history).groups.filter(g => g.ids.every(id => last.patterns.some(p => p.id === id))).map(({ ids, fits }) => ({ ids, fits })) : [] })
  // of: { slot } or { column }
  const stateOf = (track, { slot, column } = {}) => {
    const base = { track: track.id, sounds: track.sounds.map(({ slot, name, column, steps, complexity, fresh = false, count }) => ({ slot, name, column, steps, complexity, fresh, count })), columns: feedbackColumns(track.sounds), busy, cost: costTotals(track.history, now()) }
    if (column) {
      columnOf(track, column)
      return { ...base, column, ...roundOf(track, lastColumn(track.history, column)), patterns: [], ready: false }
    }
    if (!slot) return base
    const { count } = soundOf(track, slot), { patterns, rounds } = replay(track.history, slot), last = rounds.at(-1)
    return { ...base, slot, ...roundOf(track, last), patterns: patterns.map(({ met, ...p }) => p), ready: patterns.filter(p => p.rounds > 0).length >= count }
  }
  const add = (track, event) => { addEvent(track.file, event); track.history.push(event) }
  const needsPlay = track => { if (getSc().loadedTrack() !== track.id) throw fail(409, 'Press Play first: the patterns go onto the pads of the track that plays') }
  const deal = async (track, round) => getSc().dealFeedback(round.unit === 'column'
    ? { round: round.round, items: round.patterns.map(p => ({ slot: p.slot, ...toItem(p, soundOf(track, p.slot)) })) }
    : toDeal(round, soundOf(track, round.slot)))

  // six new ones from Claude (as many as the column has pads for new sounds); asked once more for what is missing (too close to one already heard, or empty)
  const generate = async (track, sound, round, spent) => {
    const playing = await getSc().feedbackSounds().catch(() => null)
    const known = new Set(replay(track.history, sound.slot).patterns.map(p => signature(p.hits, p.sound)))
    const base = { sound, sounds: track.sounds, track: track.instrument, playing, settings: round.settings, prompt: round.prompt, events: track.history }
    let patterns = []
    for (let tries = 0; tries < 2 && patterns.length < sound.count; tries++) {
      const answer = await ask(buildPrompt({ ...base, count: sound.count - patterns.length, avoid: patterns }), { schema: schemaOf(sound), spent })
      const found = newPatterns(answer.patterns, sound, { round: round.round, from: patterns.length,
        known: new Set([...known, ...patterns.map(p => signature(p.hits, p.sound))]) })
      patterns = [...patterns, ...found].slice(0, sound.count)
    }
    if (patterns.length < 2) throw fail(502, 'Claude sent no usable patterns: try again, or change the instruction')
    return patterns
  }
  // one for each sound of the column; asked once more for a sound that got none
  const generateColumn = async (track, column, round, spent) => {
    const own = columnOf(track, column), playing = await getSc().feedbackSounds().catch(() => null)
    const known = [...graphOf(track.history).patterns.values()]
    let patterns = []
    for (let tries = 0; tries < 2 && patterns.length < own.length; tries++) {
      const answer = await ask(buildColumnPrompt({ column, sounds: track.sounds, track: track.instrument, playing, settings: round.settings,
        prompt: round.prompt, events: track.history, have: patterns }), { schema: COLUMN_SCHEMA, spent })
      patterns = columnPatterns(answer.patterns, own, { round: round.round, known, have: patterns })
    }
    if (patterns.length < 2) throw fail(502, 'Claude sent no usable column: try again, or change the instruction')
    return patterns
  }
  const begin = async (mode, body) => {
    const track = open(body.track), column = body.column ? String(body.column) : null, sound = column ? null : soundOf(track, body.slot)
    if (column) columnOf(track, column)
    if (column && mode === 'compete') throw fail(400, 'Whole columns cannot compete yet')
    needsPlay(track)
    if (busy) throw fail(409, 'Claude is still writing the last round')
    const round = { type: 'round', round: `r${now().toString(36)}`, at: new Date(now()).toISOString(), mode, ...column ? { unit: 'column', column } : { slot: sound.slot },
      ...mode === 'generate' && { settings: cleanSettings(body), prompt: cleanPrompt(body.prompt) } }
    busy = column ?? sound.slot
    const started = now(), used = []
    try {
      if (mode === 'compete') {
        try { round.patterns = drawRound(replay(track.history, sound.slot), { count: sound.count, random }) } catch (error) { throw fail(409, error.message) }
      } else round.patterns = column ? await generateColumn(track, column, round, u => used.push(u)) : await generate(track, sound, round, u => used.push(u))
      log.log('feedback', mode, { track: track.id, of: column ?? sound.slot, patterns: round.patterns.length, ms: now() - started })
    } finally {
      busy = null
      // a round that failed has used tokens too
      if (used.length) {
        const cost = { of: column ?? sound.slot, round: round.round, ok: !!round.patterns, ...addUsage(used) }
        add(track, { type: 'cost', at: round.at, ...cost })
        log.log('feedback', 'cost', { track: track.id, ...cost })
      }
    }
    // kept before it is dealt: the patterns are not lost if the track stopped meanwhile
    add(track, round)
    return dealt(track, round)
  }
  const dealt = async (track, round) => {
    let notDealt = null
    try { needsPlay(track); await deal(track, round) } catch (error) { notDealt = error.message }
    return { ...stateOf(track, round), ...notDealt && { notDealt } }
  }

  const routes = {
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
      try { rating = cleanRating(body, round.patterns.map(p => p.id)) } catch (error) { throw fail(400, error.message) }
      add(track, { type: 'rating', round: round.round, at: new Date(now()).toISOString(), ...rating })
      return stateOf(track, round)
    },
    group: async body => {
      const track = open(body.track), round = track.history.find(e => e.type === 'round' && e.round === body.round)
      if (!round) throw fail(404, `no round '${body.round}'`)
      let group
      try { group = cleanGroup(body, round.patterns.map(p => p.id)) } catch (error) { throw fail(400, error.message) }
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
    together: async body => { getSc().sendFeedback('together', body.on ? 1 : 0); return {} },
    close: async () => { getSc().sendFeedback('stop'); return {} }
  }
  const handle = async (request, response, url, fromOwnPage) => {
    const reply = (status, body) => response.writeHead(status, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' }).end(JSON.stringify(body))
    const name = url.pathname.slice('/feedback/'.length)
    if (!fromOwnPage(request)) return reply(403, { error: 'forbidden' })
    try {
      if (name === 'state' && request.method === 'GET') return reply(200, stateOf(open(url.searchParams.get('track')), Object.fromEntries(url.searchParams)))
      if (!Object.hasOwn(routes, name) || request.method !== 'POST') return reply(404, { error: 'not found' })
      return reply(200, await routes[name](await readBody(request)))
    } catch (error) {
      return reply(error.status ?? 500, { error: error.message })
    }
  }
  return { handle }
}
