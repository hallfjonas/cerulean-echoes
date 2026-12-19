// Feature tests for stems that moved (sc/stems/renamed.json): an old ref resolves to the new one, chains are followed,
// an existing or unknown ref stays; the move script rewrites old refs in text files; every entry of the real list
// points at a stem that exists, and every track names stems by their new refs. No sclang needed.
import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { repoRoot } from './check-stems.mjs'
import { renamedStems, resolveStemRef } from './renamed.mjs'
import { rewriteRefs } from './rename-stems.mjs'

function fixture() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'renamed-'))
  fs.mkdirSync(path.join(root, 'sc', 'stems', 'lowToms'), { recursive: true })
  fs.writeFileSync(path.join(root, 'sc', 'stems', 'lowToms', 'low-toms-a.stem'), '{}')
  fs.writeFileSync(path.join(root, 'sc', 'stems', 'renamed.json'), JSON.stringify({ renamed: {
    'oldVoice/old-a.stem': 'midVoice/mid-a.stem', 'midVoice/mid-a.stem': 'lowToms/low-toms-a.stem',
    'oldVoice/old-gone.stem': 'lowToms/low-toms-gone.stem' } }))
  return root
}

test('an old ref resolves to the stem it moved to, through a chain', () => {
  const root = fixture()
  assert.equal(resolveStemRef('oldVoice/old-a.stem', root), 'lowToms/low-toms-a.stem')
  assert.equal(resolveStemRef('midVoice/mid-a.stem', root), 'lowToms/low-toms-a.stem')
})

test('an existing, unknown or draft ref stays as it is', () => {
  const root = fixture()
  assert.equal(resolveStemRef('lowToms/low-toms-a.stem', root), 'lowToms/low-toms-a.stem')
  assert.equal(resolveStemRef('nowhere/x.stem', root), 'nowhere/x.stem')
  assert.equal(resolveStemRef('draft:abc', root), 'draft:abc')
  assert.equal(resolveStemRef('oldVoice/old-gone.stem', root), 'lowToms/low-toms-gone.stem', 'mapped even if missing: the caller reports it')
})

test('no renamed.json: every ref stays', () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'renamed-none-'))
  assert.deepEqual(renamedStems(root), {})
  assert.equal(resolveStemRef('a/b.stem', root), 'a/b.stem')
})

test('the move script rewrites whole refs only, the longer one first', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'renamed-refs-'))
  const file = path.join(dir, 'x.track')
  fs.writeFileSync(file, '{"1:1": "v/a-b.stem", "1:2": "v/a-b-2.stem", "1:3": "w/a-b.stem"}')
  const changed = rewriteRefs([file], { 'v/a-b.stem': 'n/new.stem', 'v/a-b-2.stem': 'n/new-2.stem' })
  assert.equal(changed.length, 1)
  assert.equal(fs.readFileSync(file, 'utf8'), '{"1:1": "n/new.stem", "1:2": "n/new-2.stem", "1:3": "w/a-b.stem"}')
  assert.deepEqual(rewriteRefs([file], { 'v/a-b.stem': 'n/new.stem' }), [], 'nothing left to rewrite')
})

test('the real list: every new ref exists, no old ref exists, no track or instrument names an old ref', () => {
  const renamed = renamedStems(repoRoot)
  for (const [old, now] of Object.entries(renamed)) {
    assert.ok(fs.existsSync(path.join(repoRoot, 'sc', 'stems', now)), `${old} → ${now}: the new stem is missing`)
    assert.ok(!fs.existsSync(path.join(repoRoot, 'sc', 'stems', old)), `${old} still exists`)
  }
  const tracks = path.join(repoRoot, 'sc', 'tracks')
  for (const dir of fs.readdirSync(tracks)) {
    for (const file of fs.readdirSync(path.join(tracks, dir)).filter(f => /\.(track|instrument)$/.test(f))) {
      const text = fs.readFileSync(path.join(tracks, dir, file), 'utf8')
      for (const old of Object.keys(renamed)) assert.ok(!text.includes(old), `${file} names the old ${old}`)
    }
  }
})
