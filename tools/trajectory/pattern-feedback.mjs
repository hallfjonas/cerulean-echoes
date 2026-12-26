// Pattern feedback, the server's side (docs/features/pattern-feedback.md): asks Claude for six patterns of a sound or draws six from
// its history, puts them on the sound's Launchpad column (sc/lib/feedback.scd) and keeps every round.
//   GET  /feedback/state?track=<id>[&slot=<slot>]  → { track, sounds: [{ slot, name, column, steps }], slot, round, rating, patterns, ready, busy }
//                             round: the sound's latest one; patterns: all of the sound, best first; ready: Compete has enough
//   POST /feedback/generate   { track, slot, energy, groove, mood, prompt }  → the state, with a new round on the pads
//   POST /feedback/compete    { track, slot }                                 → the same, drawn from the history
//   POST /feedback/show       { track, slot }                                 → the latest round on the pads again
//   POST /feedback/rate       { track, round, order: [ids, best first], notes: { id: text }, group }  → the state
//   POST /feedback/close                                                      the pads are the column's sounds again
// Own pages only. The history is one file per track that is only ever added to, outside the repo and so shared by every copy of the
// player: ~/Documents/cerulean-echoes/pattern-feedback/<track>.jsonl (CE_FEEDBACK_DIR). Scores are never stored: replayed from it.
// Claude is Claude Code on this computer (`claude -p`, with the user's own sign-in; nothing to install here, no key):
// CE_CLAUDE_BIN names the program, CE_CLAUDE_MODEL the model.
import { spawn } from 'child_process'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { COUNT, SCHEMA, SYSTEM, buildPrompt, cleanPrompt, cleanRating, cleanSettings, drawRound, feedbackSounds, newPatterns, replay,
  signature, toItem } from './pattern-feedback-core.mjs'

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
const claudeArgs = () => ['-p', '--output-format', 'json', '--json-schema', JSON.stringify(SCHEMA), '--system-prompt', SYSTEM,
  '--model', process.env.CE_CLAUDE_MODEL || 'claude-opus-5-6', '--effort', 'low', '--tools', '', '--strict-mcp-config', '--safe-mode',
  '--no-session-persistence']
export const askClaude = (prompt, { bin = findClaude(), timeout = TIMEOUT } = {}) => new Promise((resolve, reject) => {
  if (!bin) return reject(fail(503, 'Claude Code is not installed on this computer: install it, then run "claude" once in the Terminal to sign in'))
  const { CLAUDECODE, ...env } = process.env
  const child = spawn(bin, claudeArgs(), { cwd: os.tmpdir(), stdio: ['pipe', 'pipe', 'pipe'],
    env: { ...env, PATH: [env.PATH, path.dirname(process.execPath)].filter(Boolean).join(':') } })
  let out = '', err = '', late = false
  const timer = setTimeout(() => { late = true; child.kill() }, timeout)
  child.stdout.on('data', chunk => { out += chunk })
  child.stderr.on('data', chunk => { err += chunk })
  child.stdin.on('error', () => {})   // it ended before it read the prompt: 'close' tells why
  child.on('error', error => { clearTimeout(timer); reject(fail(502, `Claude Code did not start: ${error.message}`)) })
  child.on('close', code => {
    clearTimeout(timer)
    if (late) return reject(fail(504, `Claude gave no answer in ${timeout / 1000} s`))
    let answer
    try { answer = JSON.parse(out) } catch { return reject(fail(502, `Claude Code failed (code ${code}): ${(err || out).trim().slice(0, 300)}`)) }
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

// find: the catalogue's; getSc: the SuperCollider link; ask(prompt) → { patterns }
export const createPatternFeedback = ({ find, getSc, ask = askClaude, dir = feedbackDir, random = Math.random, now = Date.now,
  events: log = { log () {} } }) => {
  let busy = null   // the slot Claude writes for

  const open = id => {
    const entry = find(String(id ?? ''))
    if (!entry?.path?.endsWith('.instrument')) throw fail(404, `no instrument '${id}'`)
    const instrument = JSON.parse(fs.readFileSync(entry.path, 'utf8'))
    const file = path.join(dir(), `${entry.id}.jsonl`)
    return { id: entry.id, instrument, sounds: feedbackSounds(instrument), file, history: readEvents(file) }
  }
  const soundOf = (track, slot) => track.sounds.find(s => s.slot === slot) ?? (() => { throw fail(400, `no pattern feedback for '${slot}'`) })()
  const stateOf = (track, slot) => {
    const base = { track: track.id, sounds: track.sounds.map(({ slot, name, column, steps }) => ({ slot, name, column, steps })), busy }
    if (!slot) return base
    soundOf(track, slot)
    const { patterns, rounds } = replay(track.history, slot), last = rounds.at(-1)
    return { ...base, slot, round: last ? { round: last.round, mode: last.mode, settings: last.settings, prompt: last.prompt, patterns: last.patterns } : null,
      rating: last?.rating ? { order: last.rating.order, notes: last.rating.notes, group: last.rating.group } : null,
      patterns: patterns.map(({ met, ...p }) => p), ready: patterns.filter(p => p.rounds > 0).length >= COUNT }
  }
  const add = (track, event) => { addEvent(track.file, event); track.history.push(event) }
  const needsPlay = track => { if (getSc().loadedTrack() !== track.id) throw fail(409, 'Press Play first: the patterns go onto the pads of the track that plays') }
  const deal = async (track, sound, round) => getSc().dealFeedback({ round: round.round, slot: sound.slot, items: round.patterns.map(p => toItem(p, sound)) })

  // six new ones from Claude; asked once more for what is missing (too close to one already heard, or empty)
  const generate = async (track, sound, round) => {
    const playing = await getSc().feedbackSounds().catch(() => null)
    const known = new Set(replay(track.history, sound.slot).patterns.map(p => signature(p.hits)))
    const base = { sound, sounds: track.sounds, track: track.instrument, playing, settings: round.settings, prompt: round.prompt, events: track.history }
    let patterns = []
    for (let tries = 0; tries < 2 && patterns.length < COUNT; tries++) {
      const answer = await ask(buildPrompt({ ...base, count: COUNT - patterns.length, avoid: patterns }))
      const found = newPatterns(answer.patterns, sound, { round: round.round, from: patterns.length,
        known: new Set([...known, ...patterns.map(p => signature(p.hits))]) })
      patterns = [...patterns, ...found].slice(0, COUNT)
    }
    if (patterns.length < 2) throw fail(502, 'Claude sent no usable patterns: try again, or change the instruction')
    return patterns
  }
  const begin = async (mode, body) => {
    const track = open(body.track), sound = soundOf(track, body.slot)
    needsPlay(track)
    if (busy) throw fail(409, 'Claude is still writing the last six')
    const round = { type: 'round', round: `r${now().toString(36)}`, at: new Date(now()).toISOString(), mode, slot: sound.slot,
      ...mode === 'generate' && { settings: cleanSettings(body), prompt: cleanPrompt(body.prompt) } }
    busy = sound.slot
    const started = now()
    try {
      if (mode === 'compete') {
        try { round.patterns = drawRound(replay(track.history, sound.slot), random) } catch (error) { throw fail(409, error.message) }
      } else round.patterns = await generate(track, sound, round)
      log.log('feedback', mode, { track: track.id, slot: sound.slot, patterns: round.patterns.length, ms: now() - started })
    } finally { busy = null }
    // kept before it is dealt: the patterns are not lost if the track stopped meanwhile
    add(track, round)
    return dealt(track, sound, round)
  }
  const dealt = async (track, sound, round) => {
    let notDealt = null
    try { needsPlay(track); await deal(track, sound, round) } catch (error) { notDealt = error.message }
    return { ...stateOf(track, sound.slot), ...notDealt && { notDealt } }
  }

  const routes = {
    generate: body => begin('generate', body),
    compete: body => begin('compete', body),
    show: async body => {
      const track = open(body.track), sound = soundOf(track, body.slot), round = replay(track.history, sound.slot).rounds.at(-1)
      if (!round) throw fail(404, 'no round of this sound yet')
      needsPlay(track)
      return dealt(track, sound, round)
    },
    rate: async body => {
      const track = open(body.track), round = track.history.find(e => e.type === 'round' && e.round === body.round)
      if (!round) throw fail(404, `no round '${body.round}'`)
      let rating
      try { rating = cleanRating(body, round.patterns.map(p => p.id)) } catch (error) { throw fail(400, error.message) }
      add(track, { type: 'rating', round: round.round, at: new Date(now()).toISOString(), ...rating })
      return stateOf(track, round.slot)
    },
    close: async () => { getSc().stopFeedback(); return {} }
  }
  const handle = async (request, response, url, fromOwnPage) => {
    const reply = (status, body) => response.writeHead(status, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' }).end(JSON.stringify(body))
    const name = url.pathname.slice('/feedback/'.length)
    if (!fromOwnPage(request)) return reply(403, { error: 'forbidden' })
    try {
      if (name === 'state' && request.method === 'GET') return reply(200, stateOf(open(url.searchParams.get('track')), url.searchParams.get('slot')))
      if (!Object.hasOwn(routes, name) || request.method !== 'POST') return reply(404, { error: 'not found' })
      return reply(200, await routes[name](await readBody(request)))
    } catch (error) {
      return reply(error.status ?? 500, { error: error.message })
    }
  }
  return { handle }
}
