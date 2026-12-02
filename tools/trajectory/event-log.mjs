// The player's event log: what happened in this player session, for debugging when someone (a person or an agent)
// tries out the app. Always on and fail safe: a failure to write is never an error of the player (the file is then
// dropped and the memory buffer goes on).
// One JSON line per event: { seq, t (ms since 1970), src: server | sc | page, kind, …data }, in
// <dir>/events-<start time>-<pid>.jsonl; dir = CE_EVENT_LOG_DIR, else $TMPDIR/cerulean-echoes. The newest `keep`
// session files stay, a file stops at `maxBytes` (one log-full line), the newest `ring` events are kept in memory.
//   GET  /log?since=<seq>&kind=a,b&limit=n   { file, events } (this server's host only)
//   POST /log   [{ kind, …data }, …] from the player's own pages, stored with src page (at most 50 events, 32 KB)
import fs from 'fs'
import os from 'os'
import path from 'path'

export const defaultDir = () => process.env.CE_EVENT_LOG_DIR || path.join(os.tmpdir(), 'cerulean-echoes')
const PAGE_EVENTS = 50, PAGE_BYTES = 32 * 1024

export const createEventLog = ({ dir = defaultDir(), keep = 10, maxBytes = 20e6, ring = 2000 } = {}) => {
  const events = []
  let seq = 0, bytes = 0, stream = null, writing = false, file = null
  try {
    fs.mkdirSync(dir, { recursive: true })
    const old = fs.readdirSync(dir).filter(name => /^events-.*\.jsonl$/.test(name)).sort()
    for (const name of old.slice(0, Math.max(0, old.length - keep + 1))) fs.rmSync(path.join(dir, name), { force: true })
    file = path.join(dir, `events-${new Date().toISOString().replace(/[:.]/g, '-')}-${process.pid}.jsonl`)
    stream = fs.createWriteStream(file, { flags: 'a' })
    stream.on('error', () => { writing = false })
    writing = true
  } catch {}

  const write = line => {
    if (!writing) return
    bytes += line.length + 1
    if (bytes <= maxBytes) return void stream.write(line + '\n')
    stream.write(JSON.stringify({ seq, t: Date.now(), src: 'server', kind: 'log-full', maxBytes }) + '\n')
    writing = false
  }

  const log = (src, kind, data = {}) => {
    try {
      const event = { seq: ++seq, t: Date.now(), src, kind, ...data }
      let line
      try { line = JSON.stringify(event) } catch { line = JSON.stringify({ seq, t: event.t, src, kind, error: 'unserialisable' }) }
      events.push(JSON.parse(line))
      if (events.length > ring) events.shift()
      write(line)
    } catch {}
  }

  const recent = ({ since = 0, kind = null, limit = ring } = {}) => {
    const kinds = kind ? new Set(String(kind).split(',')) : null
    return events.filter(event => event.seq > since && (!kinds || kinds.has(event.kind))).slice(-limit)
  }

  const readBody = request => new Promise((resolve, reject) => {
    let body = ''
    request.on('data', chunk => {
      body += chunk
      if (body.length > PAGE_BYTES) reject(new Error('too large'))
    })
    request.on('end', () => resolve(body))
    request.on('error', reject)
  })

  const handle = async (request, response, url, fromOwnPage) => {
    if (!fromOwnPage(request)) return response.writeHead(403).end('forbidden')
    if (request.method === 'GET') {
      const query = url.searchParams
      const body = { file, events: recent({ since: Number(query.get('since') ?? 0), kind: query.get('kind'),
        limit: Number(query.get('limit') ?? ring) }) }
      return response.writeHead(200, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' })
        .end(JSON.stringify(body))
    }
    if (request.method !== 'POST') return response.writeHead(405).end('method not allowed')
    try {
      const posted = JSON.parse(await readBody(request))
      if (!Array.isArray(posted)) throw new Error('expected a list')
      for (const { kind, ...data } of posted.slice(0, PAGE_EVENTS)) log('page', String(kind ?? 'unknown'), data)
      return response.writeHead(204).end()
    } catch (error) {
      return response.writeHead(400).end(error.message)
    }
  }

  const close = () => new Promise(resolve => {
    writing = false
    if (!stream || stream.closed || stream.destroyed) return resolve()
    stream.once('close', resolve)
    stream.end()
  })

  return { log, recent, handle, close, get file() { return file } }
}
