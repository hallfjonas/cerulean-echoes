# Overnight plan, 2026-12-19

Work that needs no feedback from the user: every task ends in a PR with a check that proves it (tests, CI, screenshots).
Nothing changes how a track sounds. Nothing is merged. Decisions that belong to the user are written down, not guessed.

Read first: `CLAUDE.md`, `CONTRIBUTING.md`, `DEPRECATION.md`, `TODO.md`, the texture-machine epic in PR #213
(`git show origin/plan/texture-machine-epic:.claude/epics/texture-machine/<id>.md`, ids A2, A3, D1).

## Two lanes

Run at most two implementer agents at the same time (16 GB machine, shared): lane UI and lane B; lane C adds one research agent beside them.

### Lane UI (sequential, stacked on PR #208)

`sc/ui/index.html` must never be edited by two branches at once. Every UI task builds on the previous one, starting
from the branch of PR #208 (`feat/ui-lk-labels-lc-lp-lk`); each PR's base is the previous task's branch. Do not touch
the branch of draft PR #210; list in the report what in #210 overlaps.

| Id | Task | Done when | Model |
|---|---|---|---|
| U1 | CI screenshot job (A2, "do first"): GitHub Actions job on PRs touching `sc/ui/` or `tools/trajectory/`; Playwright + Chromium opens the live view headless with mock state for a plain track, a stem track, the LC + LP + LK view, the texture machine (030), 1440x900; PNGs as a workflow artifact. No pixel comparison. | The job runs green on its own PR; the PNGs download with `gh run download` and show the four views. | sonnet |
| U2 | One definition per device: `sc/devices/lcxl3.json`, `launchpad-x.json`, `launchkey-mk4-25.json` (layout: controls, grid position, shape; MIDI: channel, CC / note per control, modes / pages, setup SysEx; lights: palette, dim / blink; screen). Facts taken from `sc/lib/lcxl3-daw.scd`, `launchpad-x.scd`, `launchkey-mk4.scd`, `midi-layouts/devices.md`, `docs/reference/lcxl3-daw-mode.md`, never from memory. A Node test checks the files against the numbers in the SC drivers. Document the format in `docs/reference/devices.md`. SC drivers stay unchanged (stage 2 needs a hardware test with the user). | Test green; every number in the files is traced to a source line in the PR text. | opus |
| U3 | Shared parts: one file (`sc/ui/parts.js` or similar) for fader, knob, button, pad, status line with bpm; the live view draws LC, LP and LK from the U2 files through these parts. Same look as before. | U1 screenshots before and after look the same (both sets attached to the PR); `npm run test:quick` green. | opus |
| U4 | Small fixes, one commit each: fader / level slider round at the bottom and clean at low values; no white line at the right of a bar when the fader goes down; Launchpad buttons square; labels shrink to fit, never "…"; no state changes a box's size. | Screenshots per fix in the PR. | sonnet |
| U5 | Stem names in the live view (A3), user-confirmed: the column head shows the stem's `meta.role` ("Perc", "Pad"), so 007 reads perc, perc, perc, pad … (`tools/stems/stem-tags.mjs` and `~ce.stemTrackTags` in `sc/lib/stemtrack.scd`, kept in step). Show `meta.displayName` instead (role only as a fallback). A test checks that each column head equals the stem's displayName. The names themselves are fixed in B1b. | Test green; screenshots of 007 and 010. | sonnet |

### Lane B (B1, B1b, B2, B3, B5, B6; one task at a time, each its own branch from a fresh `origin/main`, except B1b)

In this order:

| Id | Task | Done when | Model |
|---|---|---|---|
| B1 | Bug #126, stem drop-in: each `.stem` declares the frame functions its code calls (`needs`, e.g. `fr.moodAt`, `fr.stabHere`, `tr.colour`); each frame declares what it offers; `check-stems` compares; the Stem Lab drawer greys out a stem that cannot play in the current frame and says why (no throw at the first note); `tools/sc-test/stem-frames-known.json` gets the new check. Schema change documented in `docs/features/stems.md`. | `npm run test:quick` and `npm run check-stems` green; CI (full SC scope, since stems change) green. | opus |
| B1b | Descriptive stem names (user-confirmed), stacked on B1's branch (both touch the stem files). (1) Audit every stem's `meta.displayName` in every stem track (007 and 010 first, then 009-house*, 017*, 018, 019, 020, 030): descriptive and correct for what it plays; compare with the column names the track had before it became a stem track (`git log --follow` on the old `.scd`, e.g. 007's mood-choir, mood-drone, marimba, toms); ≤ 12 characters, English. (2) Rename files and folders: every stem on a generic voice (`sdSynthMod` 161, `sdSampleMod` 23, `sdNoise` 24, `sdSample` 22, `sdSynthFx`, `sdSampleFx`) gets a named wrapper sound as `docs/features/stems.md` "Wrapper sounds" prescribes (`sc/sounds/<name>.scd` = the voice + name, same sound) and moves to `sc/stems/<name>/` with a file name by the naming rule. Every reference moves with it: `.track` slots, `stem-frames-known.json`, Stem Lab projects (`sc/lab/stems/`), perform scripts, docs, tests. Keep `sc/stems/renamed.json` (old path → new path) and let the stem loader resolve old paths through it, so old takes and projects still load. Use a script for the move (commit it under `tools/stems/`), not hand edits. | `check-stems`, `npm run path-lint`, `npm run test:quick` green; `grep` finds no old path outside `renamed.json`; CI (full SC scope) green: every track loads and plays; a table old → new (name and path) per track in the PR. | opus |
| B2 | D1 crash guard: find the crash of 2026-12-18 in the event logs (`/tmp/claude-501/cerulean-echoes/events-2026-12-18*.jsonl`, kinds `sc-exit`, `sc-error`, `page-error`), name the cause, guard it, add a loose test. If the cause cannot be found, guard the likely spots and say so. | Cause named with the log lines; test green; CI green. | opus |
| B3 | Housekeeping: close the sc-migration epic (check each task, mark done or say what is missing); remove `sc/PLAN-SC-ENGINE.md` (the epic says so); remove retired stub pages (e.g. `docs/features/lab-boards.md`) and fix links to them; trim Strudel history lines in CLAUDE.md that `DEPRECATION.md` already holds. | `npm run path-lint` green; CI green. | sonnet |
| B5 | Licence inventory, warn only (user-confirmed: exact licences, no ranking as the record): read the PRD in PR #166 (`git show origin/plan/licensing-attribution-tooling:.claude/prds/sample-licensing-attribution.md`) and follow its file format where it fits. One `license.json` per folder in `sc/samples/` (and `samples/`, a file-level entry where files in a folder differ): the exact licence as an SPDX id (e.g. `CC0-1.0`, `MIT`, `CC-BY-4.0`) or `LicenseRef-<name>` with a link to its text (e.g. CC Sampling Plus 1.0), or `unknown`; source URL, author, attribution text, `verified: true/false` (true only when the licence text was read at the source). Inheritance keeps the exact licences: a stem carries the set of its samples' licences, a track the set of its stems' (synth-only stems: the repo's own code). Obligations (attribution, share-alike, non-commercial, unknown) are derived from that set for a summary line, never stored instead of it. A checker prints each track's set and obligations and only warns. Generate CREDITS from the files beside the hand-written one, do not replace it. | Checker runs; every folder has a file; unverified ones listed in the PR. No legal claims. | sonnet |
| B6 | Optional, if time: `verify-sc` skips (with a message) a sound whose UGen is missing; `~ce.checkSound` warns on stereo below ~120 Hz. Warnings only, no sound change. | `npm run test:quick` green; CI green. | sonnet |

### Lane C (research and listening material; may run beside lanes UI and B)

Mostly reading, writing reports and CI jobs, so it can run as a third agent. Any local `sclang` (renders) waits until no
other `sclang` / `scsynth` runs (`ps aux`); renders stay short (≤ 60 s each). Reports go to `docs/research/<topic>.md` in a
docs PR (one per task), with sources for every outside claim (fetched, not from memory).

| Id | Task | Done when | Model |
|---|---|---|---|
| C1 | Robustness research: what makes this setup crash or glitch, and what guards it. Outside: SuperCollider server limits and options (`memSize`, `numBuffers`, `maxNodes`, `numWireBufs`, OSC packet size, late messages), NaN / denormals (`CheckBadValues`, `Sanitize`, already used), buffer loading races, sclang ↔ server restarts, watchdogs. Inside: audit `sc/lib/`, `sc/engine.scd`, `tools/trajectory/sc-link.mjs`, `engine-sc.mjs` and the event logs (`/tmp/claude-501/cerulean-echoes/*.jsonl`, every `sc-exit` / `sc-error` / `page-error` since 2026-12-01) against that list. Then build a soak test as a CI job (nightly + manual dispatch, not on every PR): load each stem track headless, move random controls and buttons, change BPM, swap stems for ~5 min, fail on a crash, a server error or a NaN; print a summary. Coordinate with B2 (it fixes the 2026-12-18 crash). | Report ranked by risk with a proposed guard per item; the soak job runs once via `workflow_dispatch` and its result is in the PR. | opus |
| C2 | Reverb test case (B3 of the epic, half built on the local branch `feat/reverb-ab`, which a worktree has checked out: branch from it, never touch that worktree; read `origin/docs/reverb-research` first). Finish the plumbing only (track option `"reverb": "ir" \| "jp" \| "nh"`, fallback to IR with a log line when the class is missing, CI installs sc3-plugins). Then the test case: a CI job (manual dispatch) renders the same 30 s of a 019 test copy with each reverb, loudness-matched, uploads the WAVs, and prints CPU load and tail length per reverb (information for the user, not a pass / fail). A loose feature test: each option loads, a missing class falls back. | Job ran once; WAVs downloadable; numbers in the PR; the A/B by ear is listed as the user's. | opus |
| C3 | BPM crackle, measured (PR #212): build `tools/sc-port/crackle-scan.mjs` (or similar) that measures clicks in a render. Clean case first: a steady low sine (e.g. 110 Hz) through the echo alone while the BPM knob sweeps up and down (fast and slow moves); energy above ~6 kHz in short windows is artefact, report count, time and size of spikes. Then the real case: 019 with a BPM sweep and one steady track. Render main and #212's branch (CI job with WAVs as artifacts, or one short local render at a time) and compare the numbers. The scan is a tool and PR evidence, not part of `npm test` (project rule: no sound measuring in tests); propose in the report whether it should become a CI check. | Numbers main vs #212 in a comment on #212, WAVs downloadable, a 5-line note on what to listen for. | opus |
| C4 | Mastering prep (B4 of the epic, no change): run `tools/stems/stem-loudness.mjs` on every stem track; table per track (stem, loudness, proposed gain to the target the tool uses); flag pads too quiet and sparse / ticky stems too loud. | Table in `docs/research/stem-loudness-2026-12-19.md`. | sonnet |
| C5 | Bug #146 diagnosis (kick with an echoing tail in the groove / LSD techno tracks): find where the tail comes from (send to reverb / delay, release, sample) by reading code and, if needed, one short render; propose a fix in the issue, change no sound. | A comment on #146 with the cause and a proposed fix. | sonnet |

Priority if the night is short: U1, B1, B2, U2, U3, U5, B1b, B3, B5, U4, B6; lane C: C3, C1, C2, C5, C4.

## Not tonight (needs the user)

Auto-perform (not worked on now), B2 delay crackle (listen), B4 mastering (C4 only prepares the table), the reverb A/B by ear (C2 only prepares it), texture machine, Launchpad by role, energy wheel, reset-to-defaults
behaviour, SC drivers reading the device files (hardware test), retiring `sc/ui/instrument.html`, the five licence
decisions of PR #166, the open track PRs. `/add-sample` 48 kHz step: `.claude/skills` is not writable in the sandbox.

## Rules for every task

- Branch from a fresh `origin/main` (lane UI: from the previous UI branch); one PR per task; never push to or merge main;
  never force-push. `git status` and `gh pr list` before starting, so nothing is built twice.
- Tests locally: `npm run test:quick` in `tools/` (no SuperCollider tests locally; CI runs them). `npm run verify-sc` only
  for a changed SC file, one `sclang` at a time (`ps aux | grep -E "sclang|scsynth"` first).
- No sound, effect, level, naming or controller-layout change beyond what the task names. No new labels outside the
  rules in CLAUDE.md (English, short, lower case in the panel).
- Network for git and gh: in auto mode list `github.com`, `api.github.com`, `objects.githubusercontent.com` in the Bash
  call's `allowed_domains`.
- After CI: read the result; at most two fix rounds; then leave the PR as a draft with a note.
- Each PR text: what changed, how it was checked (test totals and the slowest files, as CLAUDE.md asks), what is
  unverified, what the user should decide or listen to.
- Kill every process you started (sclang, servers, browsers) before finishing.
- On swap or memory warnings: stop, write the cause into the report, do not restart.
