// Feature tests for the licence inventory on fixture folders in a temp dir (no sclang): the checker reads the
// license.json files, derives sets and obligation labels, warns without failing, and fails only on malformed files.
import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { loadInventory, obligations, obligationsOf, repoRoot, run, stemSets, trackSets } from './check-licenses.mjs'

const entry = (license, extra = {}) => ({ format: 1, license, source: 'https://example.org', author: 'a', attribution: '', verified: true, ...extra })

function fixture() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'licenses-'))
  const put = (rel, content) => {
    const file = path.join(root, rel)
    fs.mkdirSync(path.dirname(file), { recursive: true })
    fs.writeFileSync(file, typeof content === 'string' ? content : JSON.stringify(content))
  }
  put('sc/samples/cc0/a.wav', 'x')
  put('sc/samples/cc0/license.json', entry('CC0-1.0'))
  put('sc/samples/by/a.wav', 'x')
  put('sc/samples/by/license.json', entry('CC-BY-4.0'))
  put('sc/samples/mystery/a.wav', 'x')
  put('sc/samples/mystery/license.json', entry('unknown', { verified: false }))
  put('sc/samples/nofile/a.wav', 'x')
  put('samples/mixed/a.flac', 'x')
  put('samples/mixed/b.flac', 'x')
  put('samples/mixed/license.json', entry('CC0-1.0', { files: { 'b.flac': { license: 'CC-BY-4.0', verified: true } } }))
  put('sc/sounds/kick.scd', 'var f = "cc0/a.wav";')
  put('sc/sounds/pad.scd', 'var f = "by/a.wav"; var g = "repo:mixed/a.flac";')
  put('sc/sounds/synth.scd', 'SynthDef(\\s, { })')
  const stem = sample => ({ name: 's', sample: { name: sample } })
  put('sc/stems/kick/k.stem', stem('kick'))
  put('sc/stems/pad/p.stem', stem('pad'))
  put('sc/stems/synth/s.stem', stem('synth'))
  put('sc/tracks/t1/t1.track', { slots: { '1:1': 'kick/k.stem', '1:2': 'synth/s.stem' }, frame: 't1-frame.scd' })
  put('sc/tracks/t1/t1-frame.scd', 'samples: ["mystery/a.wav"]')
  put('sc/tracks/t2/t2.track', { slots: { '1:1': 'synth/s.stem' } })
  return { root, put }
}

test('every folder with audio and a license.json is read; a missing file is a warning', () => {
  const { root } = fixture()
  const inv = loadInventory(root)
  assert.equal(inv.errors.length, 0)
  assert.deepEqual([...inv.folders.keys()].sort(), ['sc/samples/by', 'sc/samples/cc0', 'sc/samples/mystery', 'samples/mixed'].sort())
  assert.ok(inv.warnings.some(w => w.includes('sc/samples/nofile') && w.includes('no license.json')))
})

test('file-level entries add their exact licence to the folder set', () => {
  const inv = loadInventory(fixture().root)
  assert.deepEqual([...inv.folders.get('samples/mixed').set].sort(), ['CC-BY-4.0', 'CC0-1.0'])
})

test('a stem carries its samples\' licences, a synth-only stem the repo\'s own code, a track the union', () => {
  const { root } = fixture()
  const inv = loadInventory(root)
  const stems = stemSets(inv, root)
  assert.deepEqual([...stems.get('kick/k.stem').set], ['CC0-1.0'])
  assert.deepEqual([...stems.get('pad/p.stem').set].sort(), ['CC-BY-4.0', 'CC0-1.0'])
  assert.deepEqual([...stems.get('synth/s.stem').set], ['LicenseRef-repo-own'])
  const tracks = trackSets(inv, root, stems)
  assert.deepEqual([...tracks.get('t1').set].sort(), ['CC0-1.0', 'unknown'])
  assert.deepEqual([...tracks.get('t2').set], ['LicenseRef-repo-own'])
})

test('obligation labels are derived from the set', () => {
  assert.deepEqual(obligations('CC0-1.0'), [])
  assert.deepEqual(obligations('CC-BY-4.0'), ['attribution'])
  assert.deepEqual(obligations('CC-BY-SA-4.0'), ['attribution', 'share-alike'])
  assert.deepEqual(obligations('CC-BY-NC-4.0'), ['attribution', 'non-commercial'])
  assert.deepEqual(obligations('unknown'), ['unknown'])
  assert.deepEqual(obligationsOf(new Set(['CC0-1.0', 'CC-BY-4.0', 'unknown'])), ['attribution', 'unknown'])
})

test('the checker only warns: exit 0 on unknown and unverified, 1 on a malformed file', () => {
  const { root, put } = fixture()
  const quiet = fn => { const log = console.log; console.log = () => {}; try { return fn() } finally { console.log = log } }
  assert.equal(quiet(() => run([], root)), 0)
  put('sc/samples/by/license.json', '{ not json')
  assert.equal(quiet(() => run([], root)), 1)
  put('sc/samples/by/license.json', entry('unknown', { verified: true }))
  assert.equal(quiet(() => run([], root)), 1)
})

test('--credits writes CREDITS.generated.md and leaves CREDITS.md alone', () => {
  const { root, put } = fixture()
  put('sc/samples/CREDITS.md', 'hand written')
  const log = console.log
  console.log = () => {}
  try { run(['--credits'], root) } finally { console.log = log }
  assert.match(fs.readFileSync(path.join(root, 'sc/samples/CREDITS.generated.md'), 'utf8'), /sc\/samples\/cc0/)
  assert.equal(fs.readFileSync(path.join(root, 'sc/samples/CREDITS.md'), 'utf8'), 'hand written')
})

test('the repository: every sample folder has a license.json and nothing is malformed', () => {
  const inv = loadInventory(repoRoot)
  assert.deepEqual(inv.errors, [])
  assert.ok(!inv.warnings.some(w => w.includes('no license.json')), inv.warnings.join('\n'))
  const tracks = trackSets(inv, repoRoot)
  assert.ok(tracks.size > 0)
})
