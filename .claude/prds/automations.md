---
name: automations
description: Phase 4 of set mode (draft) - macros - short scripts in bars that move controls, mutes, pages and tempo - started from the LC, so a drop or a build-up is one press in many variants; no LLM in the live path
status: draft
created: 2026-11-29T12:00:00Z
---

# PRD: automations (draft)

Phase 4 of 4 in the set-mode plan. Builds on phase 2 (`lc-extended-controls`: surface model, knob pages and
defaults, mute / solo) and phase 3 (`set-mode`: sets, swaps, tempo). The `drop-buildup` epic (Break recipes, no PRD)
folds into this PRD: its recipes become the first macro library, and the epic is removed when this PRD is approved.

## Executive Summary

A **macro** is a short script in bars: "Brightness of column 3 up to 70 % over 8 bars, then back to its default over
4"; "Fog up, Thin up, Tension up over 8 bars, Break on the last bar, everything back on the one". A player starts
it with one press; it runs in SuperCollider on the bar clock, so it is tight, works without a screen, and renders
offline. A hand on a control always wins over a macro. Drops and build-ups come in kinds, lengths and intensities,
picked on the LC.

Not an LLM: macros are files, written ahead (by hand, in a Macro lab, or with Claude), and played live.

## Problem Statement
- A good drop needs Fog, Thin, Tension and Break moved together, at the right bars; one player has two hands.
- Every drop sounds the same: Break is one toggle.
- Slow moves (a filter opening over 16 bars) need a hand on a knob for the whole time.
- Auto-perform scripts play a whole track; nothing plays a short move inside a live performance.

## Definitions
- **Macro**: a file with steps in bars: targets, curves, an end. Shared in `sc/macros/`, or next to a track or set.
- **Target**: any control id of phase 2 (page 1 CCs, page knobs, faders, column 8), a mute / solo, a knob page, the
  tempo (phase 3), a Pattern / Chapter / Break press.
- **Variant**: one macro with parameters (length in bars, intensity 0..1) the player picks when starting it.

## User Stories
1. **As a player**, I press one button and a build-up runs for 8 bars and drops on the one. Acceptance: the macro
   moves its targets as written, the Break lands on the bar it says, the track is back where the macro says at its
   end.
2. **As a player**, I pick a drop's length (4, 8, 16 bars) and intensity before starting it. Acceptance: the same
   macro at 4 and 16 bars ends on its bar; intensity scales how far its targets move.
3. **As a player**, I start a slow filter move and keep both hands for something else; if I touch the knob, the macro
   lets go of it. Acceptance: touching a knob a macro moves stops the macro for that knob only.
4. **As a player**, I see which macros run and how far they are, on the LC.
5. **As the person preparing a set**, I write and try macros in the Macro lab against a track or set, from a bar, and save them.
6. **As Claude**, I write a macro from a description ("a long riser, then a short break, everything back on the one")
   and check it.

## Functional Requirements

### Macro format
- FR1 `sc/macros/<name>.macro` (JSON, schema `sc/macros/macro.schema.json`): name, about, parameters (`length`,
  `intensity`, with defaults and ranges), steps: `{ at, target, to, over, curve }` in bars relative to the start;
  `to` absolute (0..1), relative to the value at the start, or `default` (phase 2 knob defaults); curves `lin`,
  `ease`, `exp`, `hold`; presses as steps (`Break`, `Chapter`, `Pattern`, mute / solo).
- FR2 **Targets by role, not only by slot** (Q1): a macro can name a slot (`1:3 k1`), a column-8 control (`Fog`), or a
  role (`all drums`, `the pad`), resolved when it starts; so one macro works in every track and set.
- FR3 **The end:** `stay` (keep the values), `return` (back to the values at the start, over n bars), or `chain`
  (start another macro).
- FR4 **Starts on the grid:** at the next bar, or the next phrase (`quantize` in the macro); its bars count from there.

### Running
- FR5 Macros run in SC on the bar clock (the engine's 16th tick), not in Node: tight against the patterns, no screen
  needed, played by `render.scd` too. Auto-perform (Node) can start a macro as one more step type.
- FR6 **Hands win:** a move of a control a macro is moving stops the macro for that control; the other targets go on.
  Knobs follow a macro on the LC (knob feedback). Faders: a macro moves a fader only when the macro says so, and the
  physical fader then waits for pickup (as after a mode switch).
- FR7 **Several macros at once:** allowed when their targets differ; a second macro on the same target replaces the
  first for that target (the last start wins), the LC shows it.
- FR8 **Stop:** a press stops a macro (proposed: its own button again); `return` macros return over one bar when
  stopped (Q3).

### On the LC
- FR9 **The macro page:** the small button (CC 104) opens and closes it (phase 2 surface model; Page ▲ / ▼ only
  step through the modes). It holds the set-wide controls from phase 3 (tempo, glide, back to start) and the set's
  or track's macros on the remaining buttons, column 8 included (proposed: top row build-ups and drops, bottom row
  slow moves; layout decided in the epic); a macro's column knobs set `length` and `intensity` of its next start, the screen
  names the macro under the last button touched.
- FR10 **A quick start from Play:** Shift + a column 8 button starts that column 8 job's macro (Break →
  the chosen drop, Chapter → the chosen build-up), so a drop does not need a page change (Q2).
- FR11 **Colours:** a running macro's button pulses (ch 3, measured); a target a macro moves pulses its LED; the
  screen shows the macro's bar ("drop 5 / 8").

### Library and tools
- FR12 **First library** from the `drop-buildup` recipes: build-ups (riser, filter sweep, snare roll), drops (1, 2, 4,
  8 bars, with and without crash), slow moves (filter open / close, space wash); each with `length` and `intensity`.
- FR13 **Checks:** schema, targets that exist in a track or set (`check-perform`-style), and a headless test that a
  macro ends on the values it says.
- FR14 **Macro lab** (player, Labs → Macros), probably needed (Q4): pick a track or set to try against, write a
  macro's steps as lanes in bars (the Tracks lab's lane editor, `docs/features/tracks-lab.md`, as the starting point),
  set its parameters, play it from a bar at different lengths and intensities, Save / Save as (never overwrites).
- FR15 **Takes** record macro starts and stops (not every step); a replay restarts them.
- FR16 **Skill:** `/auto-perform` learns macros (or a small `/macro` skill, Q4).

## Non-Functional Requirements
- Timing: a macro step lands on the 16th it says (feature test against the bar clock).
- CPU: running macros cost the language side only (no new synths).
- English, short labels; macro names one or two words.

## Success Criteria
- In a set, three kinds of drops and two build-ups, each at two lengths and two intensities, played from the LC
  without the screen; a hand on a knob always takes it back.
- `npm test` covers a macro that ends on its values, hands-win, a `return`, a chain, a replayed take with macros.
- `npm run path-lint` clean.

## Open Questions
- **Q1 Targets by role** (FR2): needed in this version (proposed), or slots only?
- **Q2 Where macros start:** the macro page (small button) and the quick start (Shift + column 8, proposed), or the
  macro page only?
- **Q3 Stop:** by pressing again (proposed), by any hand on a target, or both?
- **Q4 Authoring:** a Macro lab of its own (proposed), macros inside the Tracks lab, or files and a `/macro` skill
  first?
- **Q5 Live recording of a macro:** "record what I do for 8 bars as a macro", now or later (proposed later)?

## Out of Scope
- LLM steering in the live path (auto-perform steering stays an offline tool).
- Macros that change the frame (harmony, chapters as a structure).
- Macros for the Launchkey's keys and pads.

## Dependencies
- Phase 2 (control ids of all pages, knob defaults, mute / solo), phase 3 (tempo, sets).
- The bar clock and latches (`sc/lib/controls.scd`), auto-perform script v2 and takes (`tools/trajectory/`).
- Epic `drop-buildup` (recipes, removed when this PRD is approved).
