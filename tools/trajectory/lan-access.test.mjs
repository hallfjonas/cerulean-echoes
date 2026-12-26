import test from 'node:test'
import assert from 'node:assert/strict'
import { createLanAccess, lanAddresses } from './lan-access.mjs'

const port = 8766, lan = '192.168.1.20'
const access = (enabled = true) => createLanAccess({ port, enabled, key: 'abcd1234', addresses: () => [lan] })
const request = (remoteAddress, headers = {}, method = 'POST') => ({ method, socket: { remoteAddress }, headers })
const ask = (from, path, headers, method) => {
  const answer = {}
  const response = { writeHead: (status, sent) => { Object.assign(answer, { status, headers: sent }); return response }, end: () => {} }
  const refused = access().refuse(request(from, headers, method), response, new URL(path, 'http://x'))
  return { refused, ...answer }
}
const own = { host: `${lan}:${port}` }, withKey = { ...own, cookie: 'other=1; ce_key=abcd1234' }

test('off by default: this machine only', () => {
  const off = createLanAccess({ port, enabled: false, addresses: () => [lan] })
  assert.equal(off.bind, '127.0.0.1')
  assert.deepEqual(off.urls(), [])
  assert.equal(off.fromOwnPage(request('127.0.0.1', own)), false)
  assert.equal(off.fromOwnPage(request('127.0.0.1', { host: 'localhost:8766', origin: 'http://127.0.0.1:8766' })), true)
})

test('a network request needs the key; the address with the key sets the cookie', () => {
  assert.equal(ask('192.168.1.30', '/', own).status, 403)
  assert.equal(ask('192.168.1.30', '/?key=wrong', own).status, 403)
  const first = ask('192.168.1.30', '/?key=abcd1234', own)
  assert.equal(first.status, 302)
  assert.match(first.headers['Set-Cookie'], /^ce_key=abcd1234;.*HttpOnly/)
  assert.equal(ask('192.168.1.30', '/sc/cc', withKey).refused, false)
  assert.equal(ask('192.168.1.30', '/', { ...withKey, host: 'evil.example:8766' }).status, 403)
})

test('the network never reaches the routes that act on the Mac; the Mac itself needs no key', () => {
  assert.equal(ask('192.168.1.30', '/quit', withKey).status, 403)
  assert.equal(ask('192.168.1.30', '/settings/recordings-folder', withKey).status, 403)
  assert.equal(ask('192.168.1.30', '/settings/recordings-folder', withKey, 'GET').refused, false)
  assert.equal(ask('127.0.0.1', '/quit', { host: 'localhost:8766' }).refused, false)
})

test('own page: Origin must be the host the page came from', () => {
  const { fromOwnPage } = access()
  assert.equal(fromOwnPage(request('192.168.1.30', { ...own, origin: `http://${lan}:${port}` })), true)
  assert.equal(fromOwnPage(request('192.168.1.30', { ...own, origin: 'http://evil.example' })), false)
})

test('addresses: IPv4 of the real interfaces', () => {
  assert.deepEqual(lanAddresses({ lo0: [{ family: 'IPv4', internal: true, address: '127.0.0.1' }],
    en0: [{ family: 'IPv6', internal: false, address: 'fe80::1' }, { family: 'IPv4', internal: false, address: lan }],
    en5: [{ family: 'IPv4', internal: false, address: '169.254.3.4' }] }), [lan])
})
