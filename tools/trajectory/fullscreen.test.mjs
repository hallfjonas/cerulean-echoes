// Feature test of key F (fullscreen): it never throws, also where the page has no Fullscreen API (the app's window,
// the page error of 2026-12-18), and it switches where there is one.
import test from 'node:test'
import assert from 'node:assert/strict'
import { toggleFullscreen } from './fullscreen.mjs'

test('no Fullscreen API (the app window): key F does nothing and throws nothing', () => {
  assert.equal(toggleFullscreen({ body: {}, fullscreenElement: undefined }), false)
  assert.equal(toggleFullscreen({ body: {}, fullscreenElement: {} }), false)
  assert.equal(toggleFullscreen(undefined), false)
})

test('with the API: on when off, off when on', () => {
  const calls = []
  const doc = { fullscreenElement: null, exitFullscreen() { calls.push(['exit', this]) } }
  doc.body = { requestFullscreen() { calls.push(['enter', this]) } }
  assert.equal(toggleFullscreen(doc), true)
  doc.fullscreenElement = doc.body
  assert.equal(toggleFullscreen(doc), true)
  assert.deepEqual(calls, [['enter', doc.body], ['exit', doc]])
})

test('a refused request (rejected promise or a throw) stays quiet', async () => {
  let unhandled = 0
  const count = () => { unhandled++ }
  process.on('unhandledRejection', count)
  const refuse = () => Promise.reject(new TypeError('not allowed'))
  assert.equal(toggleFullscreen({ fullscreenElement: null, body: { requestFullscreen: refuse } }), true)
  assert.equal(toggleFullscreen({ fullscreenElement: null, body: { requestFullscreen() { throw new Error('no') } } }), false)
  await new Promise(resolve => setTimeout(resolve, 10))
  process.off('unhandledRejection', count)
  assert.equal(unhandled, 0)
})
