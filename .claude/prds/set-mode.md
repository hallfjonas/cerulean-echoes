---
name: set-mode
description: Phase 3 of set mode (draft) - a set is a start configuration plus a pool of stems; two players swap stems live from the controllers, made safe for a stage, with tempo and back to start on the LC's Macro page
status: draft
created: 2026-11-29T12:00:00Z
---

# PRD: set-mode (draft)

Phase 3 of 4 in the set-mode plan. Builds on phase 2 (`lc-extended-controls`: the surface model, the stem menu,
knob pages and defaults). Supersedes the `set-designer` PRD and epic (ordered tracks with transitions; user decision
2026-11-28: a set is a stem pool with live swaps); those files are removed when this PRD is approved.

## Executive Summary

A **set** is a starting point and a pool: it starts from a start configuration (most simply a stem track: 14 slots,
frame, chapters, Launchkey) and holds the stems that may be swapped into each mode during the performance. One player
plays the foundation mode, the other the colour mode; each swaps their own columns from the pool through the phase 2 stem menu, at bar lines, with no gap,
for as long as the set runs. The few set-wide controls (tempo, a return to the start configuration) sit on the LC's
Macro page: a session plays a set or a track, never both, so there is no separate set context.

Everything is done from the controllers. The computer's screen is optional.

## Problem Statement

- Phase 2 swaps only stems that fit the slot's mixer strip and lives inside one track; a set needs any stem of the
  pool, and a swap must never make a gap.
- Two players swap at the same time: two swaps can land on one bar, two players can arm the same slot, CPU can peak.
- A stem from another track may be louder, in another key or another tempo feel.
- There is no tempo control; the tempo is the start track's.

## Definitions
- **Set**: `sc/sets/<id>/<id>.set`: a start configuration, a pool per mode, a tempo range, optional notes.
- **Start configuration**: what plays when the set starts: 14 slots, a frame and knob defaults. The easiest start is an
  existing stem track (`sc/tracks/<id>/<id>.track`, taken as it is); a set may also fill its slots from its pool and
  take the frame of one of its tracks (Q7).
- **Pool**: the stems a set offers per mode. Options (Q1): **P1** an explicit list; **P2** library filters (role,
  genre, energy, tags, harmony) resolved when the set loads; **P3** both, a filter plus pins and exclusions
  (proposed).
- **Swap**: one slot's stem replaced by another at a bar line (phase 2 path, widened here).

## User Stories
1. **As the foundation player**, I start the set from a stem track and swap my foundation columns from the pool for an hour without a
   gap. Acceptance: 20 swaps in a row on both modes, none audible as a gap or a click, every swapped column plays at
   the next bar.
2. **As the colour player**, I swap colour stems while the foundation player swaps foundation stems; we never step on each other. Acceptance: the
   menu of each mode offers only its kind; two arms of the same slot: the last one wins and both LCs show it.
3. **As a player**, a swapped-in stem arrives at a sensible level and in key. Acceptance: its level is the column's
   fader level (gain-trimmed), and the menu offers only stems that fit the frame's harmony.
4. **As a player**, I change the tempo during the set and it glides, never jumps. Acceptance: a tempo move on the set
   page reaches its target over the bars it says, echoes stay in time.
5. **As a player**, I can go back to the start configuration (all slots, or one mode) in one gesture, landing at the
   next phrase.
6. **As the person preparing a set**, I build it in the Set lab or with Claude: pick a few tracks, take their stems
   into the pool, choose the start configuration, check it, and save it without overwriting an older set.

## Functional Requirements

### Set file and loading
- FR1 Format `sc/sets/<id>/<id>.set` (schema `sc/sets/set.schema.json`, checked by `check-stems`): name, about,
  `start` (a stem track id, or `slots` + `frame`: stem refs per slot and the track whose frame plays), `pool` per mode (P3: filters + pins + exclusions), `tempo` (min, max, start = the start
  track's), optional knob default overrides per slot and knob
  (the `defaults` block of phase 2 FR9; a start track's own `defaults` apply as they are).
- FR2 The player lists sets in the catalogue under Live and plays them like tracks; `render.scd` renders a set with a
  scenario (swaps at bars).
- FR3 Load: the start configuration plays as a track does today; the pool is resolved and checked (missing stems, stems that do not fit
  any slot) and listed in the status box.

### Swaps for a stage
- FR4 **Any pool stem can take a slot.** A stem that needs another mixer strip gets a new strip beside the old one and
  a one-bar crossfade (planned in the old `set-designer` epic); the old strip is freed after it. No reload, no gap.
- FR5 **Preload on browse** (phase 2 FR15), with a limit (Q2) of stems held loaded per LC; the least recently browsed
  is freed.
- FR6 **One pending swap per slot**, owner shown on both LCs; a swap waits until its stem is loaded, the button flashes
  meanwhile; a swap that cannot load in time lands at the following bar (status box says so).
- FR7 **At most one crossfade per mode at a time** (CPU on the M2 Air); a second waits for the next bar.
- FR8 **Level:** the new stem plays at the column's fader value × its `gain` (the library's loudness trim); no pickup
  jump (the fader keeps its value).
- FR9 **Key:** the menu offers only stems whose `meta.harmony` fits the frame (frame changes mid-set are out of scope,
  user decision 2026-11-28).
- FR10 **Undo** as in phase 2: the stem menu's first item is the stem that played before the last swap; it works
  across strip changes too.
- FR11 **Spanned stems** (`span: 2`, epic `multi-column-stems`): swap as a pair, or stay out of the pool until that
  epic lands.

### Modes and players
- FR12 **Each mode is for its own kind of stem** (phase 2 Q8): Mode 1 = foundation roles, Mode 2 = colour roles; the
  pool is split by it; a stem's kind is fixed by its role (Q3).
- FR13 Each LC can be on either mode; the menu always follows the LC's current mode.
- FR13a **A swap and the column's state** (Q9): proposed: a mute or solo stays on the slot (a muted slot swaps
  silently, so a stem can be changed out of earshot); the new stem starts on page 1 at its defaults; an Edit target on
  the slot stays.

### Set-wide controls on the Macro page
- FR14 **The small button** (CC 104) opens and closes the Macro page (phase 2 surface model; Page ▲ / ▼ only step
  through the modes). This phase builds the page with the set-wide controls only; phase 4 adds macros and may rearrange the
  page (macros may also sit on column 8).
  Proposed layout (Q4): column 8 knob row 1 = **tempo**, always gliding; row 2 = glide length (default 4 bars);
  button 1 = **back to start** (all slots, at the next phrase; Shift = only this LC's mode). The screen shows tempo,
  target and the start track. In a track (not a set) tempo works the same; back to start returns the track's own
  slots and knob defaults.
- FR15 **Tempo** moves within the set's range; stems with echoes in beats follow (`ownDelay`), the step engine keeps
  its 16th grid while the tempo changes. Tempo is also a macro target in phase 4 (user decision D4: a control and macros).

### Recording and preparing
- FR16 Takes record swaps (slot, stem ref), tempo moves and back-to-start; a replayed take plays the same set.
- FR17 **Set lab** (player, Labs → Sets), probably needed (Q8):
  - **choose tracks:** pick the stem tracks a set draws from;
  - **extract stems:** their stems go into the pool, sorted into the two modes by role, with pins and exclusions and
    library filters on top (P3), and a live count of what each mode offers;
  - **choose the start configuration:** one of the tracks as it is, or slots filled from the pool plus one track's
    frame;
  - try it (play the start, swap from the pool as on stage), Save / Save as (never overwrites).
- FR18 **`/set-designer` skill:** "a dark techno set starting from 008-groove-techno" writes a set file and checks it.

## Non-Functional Requirements
- No gap, no click on any swap (feature test: every slot plays at the bar after its swap; listening in the rehearsal).
- M2 Air: CPU measured through a crossfade of each mode at once; preload memory measured with the limit of FR5.
- Non-destructive: Save as; set files never edited by a performance.
- English, short labels.

## Success Criteria
- A 30-minute set (one start configuration, about 20 pool stems per mode) played by the maintainers on two LCs without the
  computer's screen; at least 10 swaps each, two tempo changes, one back-to-start.
- `npm test` covers set load, a swap with a strip change that ends with the new stem playing, the pending lock, a
  tempo glide that ends on its target, a replayed take.
- `npm run check-stems`, `npm run path-lint` clean.

## Open Questions
- **Q1 Pool:** P1 list, P2 filters, P3 both (proposed)?
- **Q2 Preload limit** per LC (proposed: 3 stems), or measured first?
- **Q3 Mode kind overrides** per stem in a set (decided 2026-11-29): not for now; fixed by role (phase 2 Q8).
- **Q4 Column 8 of the Macro page:** tempo on a knob (proposed) or on fader 8 (free on that page, but pickup)? What
  else belongs there (a pool filter such as energy, a "lock" against swaps)?
- **Q5 Several start configurations** in one set (a second track to return to later): now or later (proposed later)?
- **Q6 A cue output** for pre-listening with an audio interface: later option (proposed), not in this PRD.
- **Q7 Start configuration** not from a track: in this version (proposed: yes, slots from the pool + a track's frame)
  or tracks only first?
- **Q8 Set lab** in this PRD (proposed), or sets written by hand and by the skill first, the lab later?
- **Q9 A swap and the column's state** (FR13a, new from phase 2): mute / solo kept on the slot (proposed) or cleared?

## Out of Scope
- Frame changes mid-set: harmony, chapters and column 8 stay the start track's (D3).
- Macros and automated transitions (phase 4).
- Hand-written `.scd` tracks as start configurations (they join after a port to stem tracks).
- The Launchkey beyond what the start track gives it.

## Dependencies
- Phase 2 `lc-extended-controls` (surface model, stem menu, undo, preload, knob defaults and overrides).
- `~ce.swapSlot`, `~ce.swapProblem`, `soundMsgs`, `stateMsgs` (`sc/lib/stemtrack.scd`), the mixer (`sc/lib/mixer.scd`).
- Stem index and metadata (`tools/stems/stem-index.mjs`, `meta.role`, `meta.harmony`, `gain`).
- Device time with both LCs for the rehearsal.
