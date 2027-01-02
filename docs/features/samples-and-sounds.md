# Samples and sounds

## What it is
A SuperCollider track plays two kinds of sound: synths (`sc/sounds/<name>.scd`, one sound per file) and samples. A
sample is a short audio file, such as a voice line, a drum hit or one note of a piano. Samples live in `sc/samples/`
(drum machines, instruments, the spoken lines in `sc/samples/voice/`, credits in `sc/samples/CREDITS.md`) or in the
repo's own `samples/` folder. Own samples are played from the Launchkey drum pads.

## When to use it
- You want to put your own recording on a pad.
- A sound is silent in the player and you want to know why.

## How to use it
Add a sample with the Claude skill `add-sample` ([Claude skills](claude-skills.md)). It does the steps:
1. The file goes into a folder under `sc/samples/` (`sc/samples/voice/` for spoken lines). Use a short lowercase name
   with hyphens, no spaces or commas, as wav or flac (SuperCollider cannot read m4a).
2. The track lists the file in its `samples:` and puts it on a pad (its `lkNote` one-shots and the pad name in
   `lkPadNames`). Pads are named like the Launchkey names them: C1 is note 36, E1 is note 40
   ([controllers](controllers.md)).
3. The level is set by ear in the player, so the new pad sits with the others.
4. Check that the track still loads and finds every file: `cd tools && npm run verify-sc -- <track.scd>`.

## Licence inventory
Every sample folder has a `license.json` (`sc/samples/<folder>/`, `samples/<folder>/`): the exact licence as an SPDX id
(`CC0-1.0`, `MIT`, `CC-BY-4.0`), `LicenseRef-<name>` with a `licenseUrl`, or `unknown`; plus `source`, `author`,
`attribution`, `verified` (`true` only when the licence text was read at the source) and `checked` (date). A folder
whose files differ adds a `files` map with a per-file entry. The repository's own recordings and code use
`LicenseRef-repo-own`.
- `cd tools && npm run check-licenses` prints each track's set of licences (a stem carries the set of its samples, a
  track the set of its stems; a synth-only stem is the repository's own code) and the obligation labels derived from
  it (attribution, share-alike, non-commercial, no-derivatives, unknown, see-text), then lists what is unverified.
  It only warns; it exits 1 only when a `license.json` is malformed. `-- --json` prints the same as JSON.
- The track sets come from the sample folders a sound, stem, frame or track file names; sounds a live `.scd` track
  uses only through a SynthDef name are not followed.
- `npm run check-licenses -- --credits` writes `sc/samples/CREDITS.generated.md` from the files. The hand-written
  `CREDITS.md` stays.
- The labels are not legal advice and say nothing about what is allowed; read the licence text.

## Good to know
- A file that is not on disk stays silent, with no error. `verify-sc` and `npm test` list missing files.
- SuperCollider reads the files from your checkout: a new sample plays at once, no push needed.
- New synth sounds and whole drum sounds come from the [sound lab](sound-lab.md) (Sample Designer).
- Use only sounds you may use: own recordings, or CC0 and CC BY files with the credit in `sc/samples/CREDITS.md`.
- No file over 10 MB goes into git. Keep samples small (trim silence, mono for voices).

## Related
- [Controllers](controllers.md)
- [Live tracks](live-tracks.md)
- [Checks](checks.md)
- [Sound lab](sound-lab.md)
