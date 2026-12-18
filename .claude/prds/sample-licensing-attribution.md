---
name: sample-licensing-attribution
description: Tooling to track the licence of every sample and to attribute artists for influence, derivation and copies; manifest, intake gate, checks, generated credits
status: backlog
created: 2026-12-01T12:00:00Z
---

# PRD: sample-licensing-attribution

## Executive Summary

Two goals, one set of tools:

1. **Sample licensing.** Every audio file the repository ships has a recorded source, author and licence, and the build
   fails when one is missing, unclear or not allowed.
2. **Attribution.** When a track is influenced by, derived from or copies another artist's work (a DJ set, a track, a
   sample), the track says so in a machine-readable way, and credits are generated for releases. This includes the
   case where an AI agent draws on a reference the user supplied.

The code licence is a separate PRD (`code-license`). This PRD is tooling and process; the licence choices for music and
samples it enforces are listed under "Decisions needed".

## Problem Statement

- `sc/samples/CREDITS.md` is free prose. Many entries (drum machines, `dirt/`, `gm/`, `jrhodes/`, reverb impulse
  responses) have no licence recorded, and nothing checks that a file is credited at all.
- `.claude/skills/add-sample` says the licence "must allow it (CC0 / CC BY)" but has no step that records or verifies it.
- Stems, Sample Designer exports and recordings (`recordings/`, a sidecar `.json` per WAV) inherit the terms of the
  samples they use, and nothing tracks that.
- Spoken samples in `samples/voice/` are recordings of people; consent is not recorded.
- References for a track (for example a DJ set in `docs/reference/listening-list.md`) shape what an AI agent writes, but
  nothing ties a reference to a track, says what was taken from it, or reaches the credits.

## Definitions

- **Licence class**: `own`, `cc0`, `cc-by`, `permissive` (MIT-style), `cc-by-sa`, `cc-by-nc`, `cc-by-nd`, `custom`
  (for example CC Sampling Plus), `eula`, `unknown`.
- **Allowed** (ship in the repo and in paid packs): `own` (with consent where voices), `cc0`, `cc-by`, `permissive`.
  **Needs a decision**: `cc-by-sa`, `custom`. **Never ship**: `cc-by-nc`, `cc-by-nd`, `eula`, `unknown`. Not-shipped
  files may exist locally, gitignored.
- **Manifest**: one JSON file next to `sc/samples/CREDITS.md`, one entry per file or folder: source URL, author, licence
  class and SPDX id, attribution text, commercial use and redistribution flags, date checked, who checked, and for
  derived files the input files they come from.
- **Influence record**: a track-level statement of a reference, its level and what was taken.
- **Influence levels**: `influence` (tempo, groove feel, structure, energy curve, instrumentation; no legal duty,
  credited as courtesy), `derived` (a specific chord progression, bass line, drum pattern or melody modelled on a
  specific track; recorded and credited, and a hook a listener could name is forbidden), `copy` (audio, MIDI or notes
  taken from a recording; needs a licence, goes through the sample process).

## User Stories

1. **As a maintainer** I run one command and see every audio file with its licence class, and which are blocked.
   - Acceptance: the stem-library style listing (`npm run stems`) has a sibling that lists samples, filters by class,
     and exits non-zero for any `never ship` or `unknown` file that is tracked by git.
2. **As a contributor or Claude** I add a sample with `/add-sample` and cannot finish without a manifest entry.
   - Acceptance: the skill collects source URL, author, licence and attribution text, writes the manifest entry, and
     `npm run verify-sc` fails for a sample used by a track but missing from the manifest.
3. **As a maintainer** I see the strictest licence that reaches a stem or a track, so I know if a pack may be sold.
   - Acceptance: for each stem, track and recording the tool prints the strictest class among its samples, following
     the derived-from links.
4. **As a performer or listener** I see credits for the track I play: samples, influences, AI assistance.
   - Acceptance: the player's track page shows the generated credits; a release folder gets a credits file.
5. **As Claude** when the user gives me a reference ("make it feel like this set") I record it with its level and what I
   take, and I do not transcribe notes or rhythms from a specific recording.
   - Acceptance: a track with a `derived` or `copy` influence without a recorded source fails `verify-sc`; the rules are
     in `CLAUDE.md` and in the skills that write tracks.

## Functional Requirements

### Part 1: sample licence tracking

1. Manifest format and JSON schema, with a checker `npm run check-licenses` in `tools/`, in the style of
   `tools/stems/check-stems.mjs`.
2. Backfill: one entry per existing collection from `sc/samples/CREDITS.md` and the READMEs under `samples/`; mark rows
   with no recorded licence `unknown` and list them as the audit backlog (the unclear collections are drum machines,
   `dirt/`, `gm/`, `jrhodes/`, `ir/`, `noise/`, and the unsourced pad sample).
3. Intake gate: `.claude/skills/add-sample` gets a required licence step and checklist (read the licence at the source,
   not a mirror; record author and URL; class allowed; attribution text; keep a copy if the page might vanish).
4. Coverage check in `npm run verify-sc` and `npm test`: every tracked audio file under `sc/samples/` and `samples/` has
   a manifest entry; every sample a track, stem or Sample Designer project loads is covered; classes are allowed.
   Tracks and stems report their strictest class.
5. Derived content: Sample Designer exports and stem projects carry the derived-from link in the manifest; the strictest
   class propagates.
6. Recordings: the recording sidecar `.json` gains the list of samples and the strictest class, so a take can be
   cleared for release.
7. Generated `CREDITS.md` from the manifest (hand edits only in the manifest).
8. Voice consent: manifest field `consent` for `own` voice files (who, scope, date); the check requires it for files
   under `samples/voice/` and `sc/samples/voice/`.
9. Release checklist document: generated credits included, no unknown or NC file in the render, voices cleared.

### Part 2: attribution for influence, derivation, copies

1. Influence tag: a `// @influence` line next to the `@ctl` tags in a track (and in a stem track's frame), parsed by
   `tools/lcxl-layout/ctl.mjs` and `tools/stems/stem-tags.mjs`. Fields: reference URL or title, artist, level
   (`influence`, `derived`, `copy`), what was taken (one short phrase), where (stem or slot, optional).
2. Reference pool: `docs/reference/listening-list.md` entries get an optional stable id, so a tag can point at one
   instead of repeating the link.
3. Checks in `npm run verify-sc`: tag format; `derived` and `copy` need a reference with an artist and a source; `copy`
   needs a manifest entry (it is a sample); a track whose build used a reference but has no tag is a manual review item.
4. Generated credits: one page per track (samples, influences grouped by level, AI-assistance statement), shown in the
   player's track page and written to a release folder. The AI statement states what AI did and what humans did.
5. Agent rules in `CLAUDE.md` and in the track-writing skills (`auto-perform`, `stem-designer`, `sample-designer`):
   describe, do not transcribe; record every reference used with level and what was taken; do not claim a result is
   original; before release, ask of each melody or hook: could a listener name the source? If so, change it or clear it.
6. Prompt hygiene: copyrighted lyrics and full transcriptions are not pasted into the repository or used as source
   material.
7. A one-page AI use statement in the README: what AI did (code, sound design, arrangement suggestions), what humans did
   (direction, selection, performance), and that credit covers what we feed the model and what we ship, not the
   model's training data.

## Success Criteria

- `npm run check-licenses` passes on a clean checkout and fails when a sample is added without an entry or with a
  blocked class.
- Every audio file tracked by git is in the manifest, with no `unknown` left in the shipped tree (unknown files are
  cleared, replaced or removed first).
- `/add-sample` cannot complete without a licence.
- Every track shows its credits in the player; a release folder has a credits file.
- A track with a `derived` or `copy` influence cannot pass `verify-sc` without a recorded source.
- Feature tests only (`npm test` style): loose checks, no sound measuring.

## Constraints and Assumptions

- SuperCollider only (Strudel is deprecated, `DEPRECATION.md`); Node tools without installed packages.
- Non-destructive: the manifest and tags are new files and new lines; no track is rewritten.
- No file over 10 MB in git; the manifest stays small.
- The check must not need `sclang`, so CI can run it; `verify-sc` parts that load tracks skip without `sclang` as today.
- Not legal advice: the rules encode a conservative policy; a lawyer reviews it before the first public release.

## Out of Scope

- Choosing the code licence (PRD `code-license`).
- Auditing or clearing each unclear collection: the PRD makes the gaps visible; clearing them is follow-up work per
  collection.
- Rewriting git history to remove old files.
- Training data of the AI models.
- Automatic detection of similarity to existing recordings (fingerprinting); manual review stays the rule.

## Decisions needed

1. Music: all rights reserved, listen-and-share, or reusable (decides what the release credits promise).
2. `cc-by-sa` and `custom` (Sampling Plus) samples: never, or case by case.
3. Voices: who spoke, and is written consent available.
4. Where the credits show: player only, release folder, or both.
5. Whether `copy` is allowed at all, or only through licensed samples.

## Dependencies

- `code-license` is independent; both can land in either order.
- Decisions 1-3 gate the backfill; the tooling itself can be built first with `unknown` as the default class.

## Implementation order (epic outline)

1. Manifest schema, checker, backfill with `unknown` rows (Part 1, items 1-2).
2. Coverage check in `verify-sc` and `npm test`; strictest-class report (items 4-5).
3. `/add-sample` intake gate; generated `CREDITS.md`; voice consent field (items 3, 7, 8).
4. Influence tag, parsing, checks (Part 2, items 1-3).
5. Credits page in the player and release folder; recording sidecar fields (Part 1 item 6, Part 2 item 4).
6. Agent rules, AI use statement, release checklist (Part 2, items 5-7; Part 1 item 9).
7. Audit backlog: clear, replace or remove each `unknown` collection.

Each step is its own PR after the plan PR merges.
