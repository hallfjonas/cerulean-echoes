// Local server for the player: serves this folder (the player at /) and the routes of the SuperCollider link.
// usage (in tools/): node trajectory/server.mjs [port]   (default 8766) → open http://localhost:8766
//   GET  /catalogue   the tracks the player can load, as a JSON list of { id, kind, label, scripts, engine }
//                    (live tracks and lab projects, see catalogue.mjs; the file path is never sent)
//   GET  /stems       the stem library as JSON (stems/stem-index.mjs); filters ?role=&genre=&energy=2-4&tag=
//   GET  /perform/<track>/<script>   an auto-perform script (perform/<track>/<script>.json, see autoperform.mjs) or a
//                                    take (<script> = takes/<name>); only for this server's own pages (Origin / Host
//                                    checked, no CORS)
//   POST /take/<track>   the page's capture of its play, written as a take (take-save.mjs); own pages only
//   POST /recording/<track>, PUT /recording/<track>/<name>, POST …/finish   audio recordings into the recordings
//                                    folder, only for this server's own pages (see recording.mjs)
//   GET /settings/recordings-folder, PUT …   the recordings folder (recordings-folder.mjs); own pages only
//   GET /swap, POST /swap, /swap/revert, /track/save-as   the stem swap of a stem track that plays (stem-swap.mjs)
//   /sc/…            SuperCollider tracks: their LC view, live state, load / stop (see sc-link.mjs); sclang is
//                    started on the first SC load and ended with this server
//   /lab/sample/…    Sample Designer projects: save, save as, export (see sample-lab.mjs)
//   /lab/stems/…     Stem Designer projects: save, save as, add, replace, remove, promote, knob (see stem-lab.mjs)
//   /lab/space/…     Space Analyzer: stem tracks, one stem rendered alone and measured per band and time cell (see space-lab.mjs)
//   /lab/tracks/…    Tracks lab: live tracks with their performances, a track's tempo and controls (perform-lab.mjs)
//   /feedback/…      pattern feedback: six patterns of a sound from Claude or from the history, ranked (pattern-feedback.mjs)
//   GET /sound-params?sample=<name>, GET /knobs   the parameters a knob can drive on that sound, the knob presets
//   GET /identity    which player this is: version, git branch and commit, folder, pid, port, SC ports (identity.mjs)
//   POST /quit       end this player and its SuperCollider (the launcher, when another app copy takes the port); own
//                    pages only
//   GET /log, POST /log   the event log of this player session (event-log.mjs): server, SuperCollider and page
//                    events, also in a JSONL file ($TMPDIR/cerulean-echoes/); own host only
import http from 'http'
import fs from 'fs'
import path from 'path'
import { fileURLToPath } from 'url'
import { find, scan, toPublic } from './catalogue.mjs'
import { handleTake } from './take-save.mjs'
import { handleRecording, useScLink } from './recording.mjs'
import { handleRecordingsFolder } from './recordings-folder.mjs'
import { createScLink, findSclang } from './sc-link.mjs'
import { createSampleLab } from './sample-lab.mjs'
import { createStemLab } from './stem-lab.mjs'
import { createSpaceLab } from './space-lab.mjs'
import { createPerformLab } from './perform-lab.mjs'
import { repo } from './catalogue.mjs'
import { stemIndex } from '../stems/stem-index.mjs'
import { knobPresets, soundParams } from '../stems/knob.mjs'
import { createStemSwap } from './stem-swap.mjs'
import { createStemFit } from './stem-fit.mjs'
import { createPatternFeedback } from './pattern-feedback.mjs'
import { identityLabel, readIdentity, runningIdentity } from './identity.mjs'
import { createEventLog } from './event-log.mjs'

const root = path.dirname(fileURLToPath(import.meta.url))
const port = Number(process.argv[2] ?? 8766)
const PERFORM = path.join(root, 'perform')
const LOCAL_HOSTS = [`localhost:${port}`, `127.0.0.1:${port}`]
const fromOwnPage = request => LOCAL_HOSTS.includes(request.headers.host) &&
  (!request.headers.origin || LOCAL_HOSTS.some(host => request.headers.origin === 'http://' + host))
const TYPES = { '.html': 'text/html', '.mjs': 'text/javascript', '.js': 'text/javascript', '.css': 'text/css',
  '.wav': 'audio/wav', '.jsonl': 'application/x-ndjson' }
const CORS = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type', 'Access-Control-Allow-Private-Network': 'true' }
const events = createEventLog()
// steady streams that would drown the log: an auto-perform's controls and the page's own log posts
const UNLOGGED = ['/sc/cc', '/sc/lk', '/log']
const logRequest = (request, response, url) => {
  const started = Date.now()
  response.on('finish', () => {
    if (url.pathname === '/favicon.ico') return
    if (response.statusCode < 400 && (request.method === 'GET' || UNLOGGED.includes(url.pathname))) return
    events.log('server', 'http', { method: request.method, path: url.pathname, status: response.statusCode,
      ms: Date.now() - started })
  })
}
const sampleLab = createSampleLab({ getSc: () => sc })
const stemLab = createStemLab({ getSc: () => sc })
const spaceLab = createSpaceLab()
const performLab = createPerformLab()
const sc = createScLink({ repo, events, onSave: values => sampleLab.onSave(values),
  resolveTrack: id => { const entry = find(id); return entry?.engine === 'sc' ? entry.path : null },
  onLoaded: (id, slots) => { swaps.loaded(id, slots); fits.fitOf(id).catch(() => {}) } })
const swaps = createStemSwap({ repo, find, sc })
const patternFeedback = createPatternFeedback({ find, getSc: () => sc, events })
const fits = createStemFit({ repo, find, sclang: findSclang() })
useScLink(sc)
const identity = readIdentity({ repo, port })

const server = http.createServer((request, response) => {
  const url = new URL(request.url, `http://${request.headers.host}`)
  logRequest(request, response, url)
  if (url.pathname === '/identity') {
    return response.writeHead(200, { ...CORS, 'Content-Type': 'application/json', 'Cache-Control': 'no-store' })
      .end(JSON.stringify({ ...identity, scPorts: sc.ports, eventLog: events.file }))
  }
  if (url.pathname === '/log') return events.handle(request, response, url, fromOwnPage)
  if (url.pathname === '/quit') {
    if (!fromOwnPage(request) || request.method !== 'POST') return response.writeHead(403).end('forbidden')
    response.writeHead(202).end('quitting')
    return shutdown('POST /quit')
  }
  if (url.pathname.startsWith('/take/')) {
    if (!fromOwnPage(request) || request.method !== 'POST') return response.writeHead(403).end('forbidden')
    return handleTake(request, response, decodeURIComponent(url.pathname.slice('/take/'.length)))
  }
  if (url.pathname.startsWith('/perform/')) {
    if (!fromOwnPage(request) || request.method !== 'GET') return response.writeHead(403).end('forbidden')
    const [id, ...rest] = decodeURIComponent(url.pathname.slice('/perform/'.length)).split('/')
    const script = rest.join('/')
    const entry = find(id)
    if (!entry?.scripts.includes(script)) {
      return response.writeHead(404).end('not found')
    }
    return response.writeHead(200, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' })
      .end(fs.readFileSync(path.join(PERFORM, id, script + '.json')))
  }
  if (url.pathname.startsWith('/recording/')) return handleRecording(request, response, url, fromOwnPage)
  if (url.pathname === '/settings/recordings-folder' || url.pathname === '/settings/recordings-folder/pick') {
    return handleRecordingsFolder(request, response, fromOwnPage)
  }
  if (url.pathname === '/sc' || url.pathname.startsWith('/sc/')) return sc.handle(request, response, url, fromOwnPage)
  if (['/swap', '/swap/revert', '/track/save-as'].includes(url.pathname)) return swaps.handle(request, response, url, fromOwnPage)
  if (url.pathname.startsWith('/feedback/')) return patternFeedback.handle(request, response, url, fromOwnPage)
  if (url.pathname.startsWith('/lab/sample/')) return sampleLab.handle(request, response, url, fromOwnPage)
  if (url.pathname.startsWith('/lab/stems/')) return stemLab.handle(request, response, url, fromOwnPage)
  if (url.pathname.startsWith('/lab/space/')) return spaceLab.handle(request, response, url, fromOwnPage)
  if (url.pathname.startsWith('/lab/tracks/')) return performLab.handle(request, response, url, fromOwnPage)
  if (request.method === 'OPTIONS') return response.writeHead(204, CORS).end()
  if (url.pathname === '/catalogue') {
    return response.writeHead(200, { ...CORS, 'Content-Type': 'application/json' })
      .end(JSON.stringify(scan().map(toPublic)))
  }
  if (url.pathname === '/stems/fit') return fits.handle(request, response, url)
  if (url.pathname === '/stems') {
    try {
      const filters = Object.fromEntries(['role', 'genre', 'energy', 'tag']
        .filter(key => url.searchParams.has(key)).map(key => [key, url.searchParams.get(key)]))
      const body = JSON.stringify(stemIndex(filters))
      return response.writeHead(200, { ...CORS, 'Content-Type': 'application/json', 'Cache-Control': 'no-store' })
        .end(body)
    } catch (error) {
      return response.writeHead(400, CORS).end(error.message)
    }
  }
  if (url.pathname === '/sound-params' || url.pathname === '/knobs') {
    try {
      const body = JSON.stringify(url.pathname === '/knobs' ? knobPresets(repo) : soundParams(url.searchParams.get('sample'), repo))
      return response.writeHead(200, { ...CORS, 'Content-Type': 'application/json', 'Cache-Control': 'no-store' }).end(body)
    } catch (error) {
      return response.writeHead(400, CORS).end(error.message)
    }
  }
  const file = path.join(root, path.normalize(url.pathname === '/' ? '/player.html' : url.pathname))
  if (!file.startsWith(root) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
    return response.writeHead(404, CORS).end('not found')
  }
  response.writeHead(200, { ...CORS, 'Content-Type': TYPES[path.extname(file)] ?? 'application/octet-stream',
    'Cache-Control': 'no-store' })
  fs.createReadStream(file).pipe(response)
}).listen(port, '127.0.0.1', () => {
  console.log(`player: http://localhost:${port} (${identityLabel(identity)}, ${repo}, event log: ${events.file})`)
  events.log('server', 'start', { ...identity, node: process.version })
})
server.on('error', async error => {
  if (error.code !== 'EADDRINUSE') throw error
  const other = await runningIdentity(port)
  events.log('server', 'port-taken', { port, other: other ? identityLabel(other) : null })
  await events.close()
  console.error(other
    ? `player: port ${port} is taken by player ${identityLabel(other)} (pid ${other.pid}, folder ${other.repo}). ` +
      `Open http://localhost:${port}, or quit it first, or start this one on another port.`
    : `player: port ${port} is used by another program. Quit it, or start the player on another port.`)
  await sc.close()
  process.exit(1)
})

// end SuperCollider with the server (Ctrl-C or kill): no sclang / scsynth left behind
const shutdown = async signal => {
  console.log(`player: stopping (${signal}, pid ${process.pid})`)
  events.log('server', 'stop', { signal })
  await sc.close()
  await events.close()
  server.close()
  process.exit(0)
}
process.once('SIGINT', shutdown)
process.once('SIGTERM', shutdown)
