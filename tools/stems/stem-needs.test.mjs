// Feature tests for stem-needs (bug #126): what a stem's code needs of its frame, what a frame offers, and that the
// declarations explain every known failure of tools/sc-test/stem-frames-known.json (the SC run of every library stem
// in every stem track's frame, which CI keeps in step).
import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'fs'
import os from 'os'
import path from 'path'
import { repoRoot } from './check-stems.mjs'
import {
  argCount, codeNeeds, coreTrackKeys, frameDeclared, frameDefines, frameMisfits, misfit, needsReport, stemTrackKeys,
  stripComments, trackFrame, withNeeds, withOffers
} from './stem-needs.mjs'

test('a stem\'s code: frame calls with their fewest arguments, frame data and track keys; comments, guarded and core keys left out', () => {
  const code = `// fr.inComment(1)
{ |col, k| var ce = col[\\ce], tr = col[\\track], fr = tr[\\frame], b = (k / 16).floor, str = "fr.inString(1)";
	/* fr.inBlock(1) */
	var m = fr.degMidi(fr.rootAt(tr, b) + 2, 4, tr.chapterAt(b));
	var n = fr.degMidi(0, 3);
	var p = fr[\\padColours][tr.colour.atBar(b)];
	if(fr[\\stabGap].notNil and: { fr.stabGap(tr, b) }) { tr.kept = 1 };
	str.split($ ); tr.bpm; tr.breakAt(b); col[\\track].global.tension;
	fr.tonesAt(tr, b, [0, [2, 4], (a: 1)], 3)
}`
  assert.deepEqual(codeNeeds(code), ['fr.degMidi/2', 'fr.padColours', 'fr.rootAt/2', 'fr.tonesAt/4', 'tr.colour'])
  assert.deepEqual(codeNeeds('{ |col| var t = col[\\track], f = t[\\frame]; f.moodAt(t, 0) }'), ['fr.moodAt/2'],
    'a frame reached through other variable names')
  assert.deepEqual(codeNeeds('{ |col| col[\\track][\\frame].lowAt(col[\\track], 0) }'), ['fr.lowAt/2'])
  assert.equal(argCount('f()', 1), 0)
  assert.equal(argCount('f(a, "x, y", $,, [1, 2])', 1), 4)
  assert.equal(stripComments('a // b\nc /* d /* e */ f */ g "h // i"'), 'a \nc  g ""')
})

test('a frame: its own keys (functions with their arguments) and the track keys it sets; the declaration line', () => {
  const frame = `// Frame of a test track.
// @ctl g.k1 Fog | clear.
(
var moods = [];
(
chapterBars: 4,
moods: moods,
degMidi: { |frame, deg, oct, mood| 0 },
stabHere: { |frame, track, b, push = false| true },
// rootAt: { |frame, track, b| 0 },
chordAt: { |frame, track, bar| nil },
build: { |frame, track, ce| track.colour = ce.latch(1, 0); track[\\rhythm] = 1; track.bpm = 1 },
)
)
`
  assert.deepEqual(frameDefines(frame), ['fr.degMidi/3', 'fr.moods', 'fr.stabHere/2', 'tr.colour', 'tr.rhythm'])
  assert.equal(frameDeclared(frame), null)
  const declared = withOffers(frame, frameDefines(frame))
  assert.match(declared, /^\/\/ Frame of a test track\.\n\/\/ offers: fr\.degMidi\/3 fr\.moods fr\.stabHere\/2 tr\.colour tr\.rhythm\n\/\/ @ctl/)
  assert.deepEqual(frameDeclared(declared), frameDefines(frame))
  assert.deepEqual(frameDeclared(withOffers(declared, [])), [], '"// offers: none"')
  assert.equal(withOffers(withOffers(declared, []), ['fr.x']).match(/offers:/g).length, 1, 'replaced in place')
})

test('a misfit names what the frame lacks, or a function that wants more arguments than the stem gives', () => {
  const offers = ['fr.degMidi/3', 'fr.rootAt/2', 'tr.colour']
  assert.equal(misfit(['fr.degMidi/3', 'fr.rootAt/2', 'tr.colour'], offers), null)
  assert.equal(misfit(undefined, offers), null)
  assert.equal(misfit(['fr.degMidi/4'], offers), null, 'more arguments than the function wants are dropped')
  assert.equal(misfit(['fr.moodAt/2', 'tr.rhythm'], offers), 'the frame has no moodAt, rhythm')
  assert.equal(misfit(['fr.degMidi/2'], offers), 'the frame\'s degMidi wants 3 arguments, the stem gives 2')
  assert.equal(misfit(['fr.degMidi/3'], ['fr.degMidi/2']), null, '010\'s degMidi takes (deg, oct)')
})

test('needs keep the stem file\'s format', () => {
  const text = '{\n  "format": 2,\n  "pitch": "none",\n  "code": "x.scd",\n  "frame": {}\n}\n'
  const set = withNeeds(text, ['fr.moodAt/2', 'tr.colour'])
  assert.deepEqual(JSON.parse(set).needs, ['fr.moodAt/2', 'tr.colour'])
  assert.equal(set.split('\n')[4], '  "needs": [', 'after "code"')
  assert.equal(withNeeds(set, ['fr.x']).match(/"needs"/g).length, 1, 'replaced')
  assert.equal(withNeeds(set, []), text, 'an empty list removes the key')
  assert.equal(withNeeds('{\n  "pitch": "none",\n  "x": 1\n}', ['fr.a']).split('\n')[2], '  "needs": [', 'after "pitch"')
})

test('the library\'s declarations are in step with the code (node stems/stem-needs.mjs --write)', () => {
  assert.deepEqual(needsReport().map(({ file, declared, derived }) =>
    `${path.relative(repoRoot, file)}: declared ${declared}, the code ${derived}`), [])
})

test('every known failure in stem-frames-known.json is a declared misfit, with the missing function named', () => {
  const known = JSON.parse(fs.readFileSync(path.join(repoRoot, 'tools', 'sc-test', 'stem-frames-known.json'), 'utf8'))
  const unexplained = []
  for (const [id, stems] of Object.entries(known)) {
    const trackFile = path.join(repoRoot, 'sc', 'tracks', id, `${id}.track`)
    assert.ok(fs.existsSync(trackFile), `${id}: a stem track`)
    const declared = frameMisfits(trackFrame(trackFile))
    for (const [ref, error] of Object.entries(stems)) {
      const why = declared[ref]
      const name = error.match(/^the frame has no (\w+)$/)?.[1]
      if (!why || (name && !why.match(new RegExp(`\\b${name}\\b`)))) unexplained.push(`${id} ${ref}: ${error} (declared: ${why})`)
    }
  }
  assert.deepEqual(unexplained, [], 'a stem fails in a frame for a reason its needs do not say')
})

test('the keys every stem track has come from sc/lib/stemtrack.scd, so a new one there is never a need', () => {
  const core = coreTrackKeys()
  for (const key of ['frame', 'chapterAt', 'breakAt', 'bpm', 'bpm0', 'global', 'ce', 'chapter', 'breakL', 'genre', 'start',
    'slotStep', 'switchSlot', 'columnFailed', 'lkNote', 'lpPress', 'tagLines']) assert.ok(core.has(key), key)
  for (const key of ['colour', 'rhythm', 'prog', 'kept', 'fog', 'ir']) assert.ok(!core.has(key), `${key} is a frame's or nested`)
  const source = `~ce.loadStemTrack = { |self, path|
	var track;
	track = (name: 1, orbits: (1: (ir: 2)), newKey: { |self| self.later = 3 },
		other: 4);
	track.genre = 5; track[\\extra] = 6;
};`
  assert.deepEqual([...stemTrackKeys(source)].sort(), ['extra', 'genre', 'later', 'name', 'newKey', 'orbits', 'other'])
  assert.deepEqual(codeNeeds('{ |col| var tr = col[\\track]; tr.newKey; tr.colour.atBar(0) }', stemTrackKeys(source)),
    ['tr.colour'])
})

test('a stem file that is not valid JSON is left out of the misfits, the others are still checked', () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'stem-needs-'))
  try {
    fs.mkdirSync(path.join(root, 'sc', 'stems', 'x'), { recursive: true })
    fs.writeFileSync(path.join(root, 'sc', 'stems', 'x', 'bad.stem'), '{ "needs": [')
    fs.writeFileSync(path.join(root, 'sc', 'stems', 'x', 'good.stem'), JSON.stringify({ needs: ['fr.moodAt/2'] }))
    fs.writeFileSync(path.join(root, 'frame.scd'), '// offers: none\n()\n')
    assert.deepEqual(frameMisfits(path.join(root, 'frame.scd'), root), { 'x/good.stem': 'the frame has no moodAt' })
  } finally {
    fs.rmSync(root, { recursive: true, force: true })
  }
})
