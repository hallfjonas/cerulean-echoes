// Feature tests for stems that moved (sc/stems/renamed.json): an old ref resolves to the new one, chains are followed,
// an existing or unknown ref stays; the move script rewrites old refs in text files and moves a stem left behind on a
// branch into its moved parent's folder; a Stem Designer project written before the move still checks; every entry
// of the real list points at a stem that exists, and every track names stems by their new refs. No sclang needed.
import test from 'node:test'
import assert from 'node:assert/strict'
import { execFileSync } from 'child_process'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { kebab, repoRoot } from './check-stems.mjs'
import { renamedStems, resolveStemRef } from './renamed.mjs'
import { move, plan, rewriteRefs } from './rename-stems.mjs'
import { checkProjectFile, migrateProject } from '../sound-lab/stem-project.mjs'

const temps = []
const tempDir = prefix => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), prefix))
  temps.push(dir)
  return dir
}
test.after(() => { for (const dir of temps) fs.rmSync(dir, { recursive: true, force: true }) })

function fixture() {
  const root = tempDir('renamed-')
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
  const root = tempDir('renamed-none-')
  assert.deepEqual(renamedStems(root), {})
  assert.equal(resolveStemRef('a/b.stem', root), 'a/b.stem')
})

test('the move script rewrites whole refs only, the longer one first', () => {
  const file = path.join(tempDir('renamed-refs-'), 'x.track')
  fs.writeFileSync(file, '{"1:1": "v/a-b.stem", "1:2": "v/a-b-2.stem", "1:3": "w/a-b.stem"}')
  const changed = rewriteRefs([file], { 'v/a-b.stem': 'n/new.stem', 'v/a-b-2.stem': 'n/new-2.stem' })
  assert.equal(changed.length, 1)
  assert.equal(fs.readFileSync(file, 'utf8'), '{"1:1": "n/new.stem", "1:2": "n/new-2.stem", "1:3": "w/a-b.stem"}')
  assert.deepEqual(rewriteRefs([file], { 'v/a-b.stem': 'n/new.stem' }), [], 'nothing left to rewrite')
})

// A branch made before the move adds a stem on sdSample whose parent moved to hats909 (as #179 does): a re-run moves
// it next to its parent, rewrites its parent and the track that names it, keeps the code file that moved already
test('a re-run moves a stem left on a generic voice into its moved parent\'s folder', () => {
  const root = tempDir('renamed-rerun-')
  const write = (rel, text) => {
    fs.mkdirSync(path.dirname(path.join(root, rel)), { recursive: true })
    fs.writeFileSync(path.join(root, rel), text)
  }
  const labels = ['Brightness', 'Reverb', 'Complexity', 'Pattern', 'Long']
  const voice = 'sdSample', base = `${kebab(voice)}-brightness-space-complexity-pattern-long`
  const parentNew = 'hats909/hats909-brightness-space-complexity-pattern-long.stem'
  const parentOld = `${voice}/${base}-2.stem`
  const leftName = `${base}-eighths`
  const stem = { format: 2, name: leftName, parent: parentOld, about: 'Hats in eighths.',
    meta: { displayName: 'Hat eighths', displayVersion: 'eighths', role: 'hats' }, sample: { name: voice },
    code: 'hats-eighths.scd',
    controls: Object.fromEntries(['k1', 'k2', 'k3', 'b1', 'b2'].map((key, i) => [key, { label: labels[i] }])) }
  stem.controls.b2.code = 'hats.scd'   // moved already with the parent; the copy left behind is the same
  write('sc/sounds/hats909.scd', '~ce.loadSound(\\sdSample).copy.putAll((name: \\hats909))\n')
  write('sc/stems/renamed.json', JSON.stringify({ renamed: { [parentOld]: parentNew } }))
  write(`sc/stems/${parentNew}`, '{}\n')
  write('sc/stems/hats909/hats.scd', '// hats\n')
  write(`sc/stems/${voice}/hats.scd`, '// hats\n')
  write(`sc/stems/${voice}/hats-eighths.scd`, '// eighths\n')
  write(`sc/stems/${voice}/${leftName}.stem`, JSON.stringify(stem, null, 2) + '\n')
  write('sc/tracks/x/x.track', JSON.stringify({ slots: { '1:6': `${voice}/${leftName}.stem` } }))
  execFileSync('git', ['init', '-q'], { cwd: root })
  execFileSync('git', ['add', '-A'], { cwd: root })
  const moves = plan(root)
  assert.deepEqual(moves.map(m => m.newRef), [`hats909/hats909-brightness-space-complexity-pattern-long-eighths.stem`])
  move(root, moves)
  const moved = JSON.parse(fs.readFileSync(path.join(root, 'sc', 'stems', moves[0].newRef), 'utf8'))
  assert.equal(moved.parent, parentNew)
  assert.equal(moved.sample.name, 'hats909')
  assert.ok(fs.existsSync(path.join(root, 'sc', 'stems', 'hats909', 'hats-eighths.scd')))
  assert.ok(!fs.existsSync(path.join(root, 'sc', 'stems', voice)), 'the old folder is empty and gone')
  assert.ok(fs.readFileSync(path.join(root, 'sc', 'tracks', 'x', 'x.track'), 'utf8').includes(moves[0].newRef))
  assert.equal(renamedStems(root)[`${voice}/${leftName}.stem`], moves[0].newRef)
})

// A project saved before the move: a column on an old ref and a draft whose parent is an old ref on its old folder
test('a Stem Designer project written before the move still checks; its drafts take the new folder', () => {
  const [oldRef, newRef] = Object.entries(renamedStems(repoRoot)).find(([, now]) => now.startsWith('organStab/'))
  const stem = JSON.parse(fs.readFileSync(path.join(repoRoot, 'sc', 'stems', newRef), 'utf8'))
  const draft = { ...stem, parent: oldRef, sample: { ...stem.sample, name: path.dirname(oldRef) } }
  const project = { format: 1, name: 'renamed-old-project', about: 'A project saved before the stems moved.',
    context: { track: '002-groove' }, columns: { '1:1': oldRef, '1:2': 'draft:organ' }, drafts: { organ: draft } }
  const migrated = migrateProject(project, repoRoot)
  assert.equal(migrated.columns['1:1'], newRef)
  assert.equal(migrated.drafts.organ.parent, newRef)
  assert.equal(migrated.drafts.organ.sample.name, path.dirname(newRef))
  const file = path.join(tempDir('renamed-project-'), 'renamed-old-project.stemlab.json')
  fs.writeFileSync(file, JSON.stringify(project, null, 2))
  assert.deepEqual(checkProjectFile(file, repoRoot), [])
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
