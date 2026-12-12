// Feature tests for the event log: events in memory and in the session file, filters, the caps, failing safe, and the
// player's server logging its start, a failed request, SuperCollider's messages and the page's posts.
import test from 'node:test'
import assert from 'node:assert/strict'
import { spawn } from 'child_process'
import dgram from 'dgram'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { fileURLToPath } from 'url'
import { createEventLog } from './event-log.mjs'
import { encode } from './osc.mjs'

const here = path.dirname(fileURLToPath(import.meta.url))
const tempDir = () => fs.mkdtempSync(path.join(os.tmpdir(), 'ce-event-log-'))
const readLines = file => fs.readFileSync(file, 'utf8').trim().split('\n').map(line => JSON.parse(line))

test('events: kept in memory and in the session file, filtered by seq and kind', async () => {
  const events = createEventLog({ dir: tempDir() })
  events.log('server', 'start', { port: 1 })
  events.log('sc', 'ready')
  events.log('sc', 'error', { args: ['boom'] })
  assert.deepEqual(events.recent().map(event => event.kind), ['start', 'ready', 'error'])
  assert.deepEqual(events.recent({ since: 1 }).map(event => event.kind), ['ready', 'error'])
  assert.deepEqual(events.recent({ kind: 'start,error' }).map(event => event.kind), ['start', 'error'])
  assert.equal(events.recent({ limit: 1 })[0].kind, 'error')
  await events.close()
  const lines = readLines(events.file)
  assert.equal(lines.length, 3)
  assert.equal(lines[2].src, 'sc')
  assert.deepEqual(lines[2].args, ['boom'])
})

test('caps: memory keeps the newest, other session files stay, a full file stops with log-full', async () => {
  const dir = tempDir()
  for (let i = 0; i < 5; i++) fs.writeFileSync(path.join(dir, `events-2026-01-0${i}.jsonl`), '')
  const events = createEventLog({ dir, ring: 2, maxBytes: 200 })
  for (let i = 0; i < 10; i++) events.log('server', 'tick', { i })
  assert.deepEqual(events.recent().map(event => event.i), [8, 9])
  await events.close()
  assert.equal(fs.readdirSync(dir).length, 6)
  const lines = readLines(events.file)
  assert.equal(lines.at(-1).kind, 'log-full')
  assert.ok(lines.length < 10)
})

test('fail safe: an unwritable folder and unserialisable data never throw', () => {
  const blocker = path.join(tempDir(), 'file')
  fs.writeFileSync(blocker, '')
  const events = createEventLog({ dir: path.join(blocker, 'sub') })
  const loop = {}
  loop.self = loop
  assert.doesNotThrow(() => events.log('page', 'error', { loop }))
  assert.equal(events.recent()[0].error, 'unserialisable')
})

test('page batches: long texts are cut and every post fits the server caps', async () => {
  const posts = [], realFetch = globalThis.fetch
  globalThis.location = { pathname: '/', hash: '' }
  globalThis.fetch = async (url, { body }) => { posts.push(body); return {} }
  const timers = test.mock.timers
  timers.enable({ apis: ['setTimeout'] })
  try {
    const { pageLog } = await import('./page-log.mjs')
    for (let i = 0; i < 120; i++) pageLog('error', { i, message: 'x'.repeat(i % 2 ? 5000 : 10) })
    for (let second = 0; second < 10; second++) timers.tick(1000)
    const events = posts.flatMap(body => JSON.parse(body))
    assert.deepEqual(events.map(event => event.i), [...Array(120).keys()])
    assert.ok(posts.every(body => body.length <= 32 * 1024 && JSON.parse(body).length <= 50))
    assert.ok(events.every(event => event.message.length <= 1001))
  } finally {
    timers.reset()
    delete globalThis.location
    globalThis.fetch = realFetch
  }
})

const waitFor = async (check, ms = 10e3) => {
  for (const until = Date.now() + ms; Date.now() < until; await new Promise(resolve => setTimeout(resolve, 100))) {
    try { const value = await check(); if (value) return value } catch {}
  }
  throw new Error('timed out')
}

test('server: logs its start, failed requests, SuperCollider messages and the page posts', { timeout: 30e3 }, async () => {
  const port = 8794, osc = 57173, dir = tempDir()
  const server = spawn(process.execPath, [path.join(here, 'server.mjs'), String(port)], { stdio: 'ignore',
    env: { ...process.env, CE_SC_PORT: String(osc), CE_SC_SERVER_PORT: '57174', SCLANG: 'none', CE_EVENT_LOG_DIR: dir } })
  const base = `http://localhost:${port}`
  const kinds = async () => (await (await fetch(base + '/log')).json()).events.map(event => event.kind)
  try {
    await waitFor(async () => (await fetch(base + '/catalogue')).ok)
    const identity = await (await fetch(base + '/identity')).json()
    assert.equal(path.dirname(identity.eventLog), dir)

    const load = await fetch(base + '/sc/load', { method: 'POST', body: JSON.stringify({ id: '001' }) })
    assert.equal(load.status, 500)
    const failed = await waitFor(async () => (await (await fetch(base + '/log?kind=http')).json()).events[0])
    assert.deepEqual([failed.path, failed.status], ['/sc/load', 500])

    const udp = dgram.createSocket('udp4')
    await new Promise(resolve => udp.send(encode('/ce/stemerror', ['1:4', 'x.stem', 'oops']), osc, '127.0.0.1', resolve))
    udp.close()
    await waitFor(async () => (await kinds()).includes('stemerror'))

    const posted = await fetch(base + '/log', { method: 'POST', body: JSON.stringify([{ kind: 'error', message: 'probe' }]) })
    assert.equal(posted.status, 204)
    const foreign = await fetch(base + '/log', { method: 'POST', headers: { Origin: 'http://example.com' }, body: '[]' })
    assert.equal(foreign.status, 403)
    const page = (await (await fetch(base + '/log?kind=error')).json()).events.find(event => event.src === 'page')
    assert.equal(page.message, 'probe')
    assert.ok((await kinds()).includes('start'))
  } finally {
    server.kill('SIGTERM')
    await new Promise(resolve => server.once('exit', resolve))
  }
  const file = fs.readdirSync(dir).find(name => name.endsWith('.jsonl'))
  const lines = readLines(path.join(dir, file))
  assert.equal(lines.at(-1).kind, 'stop')
})
