---
name: automations
description: Phase 4 of set mode (draft) - macros (fades, wanders, build-ups, drops, pattern cycles) and event rules ("when the kick goes out, the hats step") - files in bars, started from the LC or by an event, run in SuperCollider; no LLM in the live path
status: draft
created: 2026-11-29T12:00:00Z
updated: 2026-12-01T09:00:00Z
---

# PRD: automations (draft)

Phase 4 of 4 in the set-mode plan. Builds on phase 2 (`lc-extended-controls`: surface model, knob pages and
defaults, mute / solo, stem menu; done on the device) and phase 3 (`set-mode`: sets, swaps, tempo). The `drop-buildup`
epic (Break recipes, no PRD) folds into this PRD: its recipes become the first macro library, and the epic is removed
when this PRD is approved.

## Executive Summary

A **macro** is a short plan in bars that moves controls: "Brightness of column 3 up to 70 % over 8 bars, easing in";
"Fog, Thin and Tension up over 8 bars, Break on the last bar, everything back on the one"; "keep Space drifting around
40 %". A player starts it with one press; it runs in SuperCollider on the bar clock, so it is tight, works without a
screen, and renders offline. A hand on a control always wins over a macro. Drops and build-ups come in kinds, lengths
and intensities, picked on the LC.

An **event rule** is the other half: a part listens for something that happens and answers with a move. "When a drop
happens, Fog goes to 0." "When the kick goes out, the hats step to their next pattern." Rules make a set react to
itself, so one press can set off a chain without a hand on every control.

Not an LLM: macros and rules are files, written ahead (by hand, in a Macro lab, or with Claude), and played live.

## Problem Statement
- A good drop needs Fog, Thin, Tension and Break moved together, at the right bars; one player has two hands.
- Every drop sounds the same: Break is one toggle.
- Slow moves (a filter opening over 16 bars) need a hand on a knob for the whole time.
- A held knob sounds static; a hand drifts, a machine does not.
- Things that belong together (the kick leaves, the hats change) need two hands at the same bar.
- Auto-perform scripts play a whole track; nothing plays a short move inside a live performance.

## Definitions
- **Macro**: a file with moves in bars: targets, curves, an end. Shared in `sc/macros/`, or next to a track or set.
- **Move**: one change of a target: a ramp, a press, a mute / solo, a reset, a swap, a tempo glide, a wander.
- **Target**: any control id of phase 2 (page 1 CCs, page knobs, faders, column 8), a mute / solo, a page, the tempo
  (phase 3), a Pattern / Chapter / Break press.
- **Variant**: one macro with parameters (length in bars, intensity 0..1) the player picks when starting it.
- **Event**: something the engine does at a bar line: a macro starts or ends, a drop lands, a pattern changes, Chapter,
  a mute or solo takes effect, a swap lands, every N bars.
- **Rule**: `when <event> → <move>`. The rule belongs to the part that listens (its column, or the track), not to the
  part that triggers.

## Kinds of macro
Taken from the auto-perform script steps (`tools/trajectory/autoperform.mjs`: control ramp, page knob, press, mute /
solo, reset, swap) plus what a live player needs on top.

| Kind | What it does | New in this PRD |
|---|---|---|
| **Fade** | A fader or knob goes to a target over N bars: fade in, fade out, or any value | curves: `lin`, `ease-in`, `ease-out`, `exp`; start from where the control is now |
| **Speed** | The same fade, with a changing speed: slow start, fast end (or the reverse) to a target in a set time | the curve is the speed |
| **Wander** | A control moves up and down around a centre (a slow LFO or smoothed random): organic variation | `depth`, `speed`, `shape`, a `seed` so a render repeats; follows the centre if a hand moves it |
| **Build-up** | Several fades on one clock, ending on a bar: Fog, Thin, Tension, a snare roll on a pad | variants by length and intensity |
| **Drop** | Break, a few bars of silence, back on the one, optionally a crash and a reset | variants; the recipes of `drop-buildup` |
| **Entrances** | Mute or solo parts in a staggered order, or out in reverse | order and spacing in bars |
| **Pattern cycle** | Step a column's Pattern every N bars or at each section, or Chapter at a bar | `every`, `wrap` |
| **Reset** | A page, a column or every column back to its defaults over n bars | whole-track reset (left out of phase 2) |
| **Swap sequence** | A column takes the next stem of a list at a bar | list in the macro |
| **Tempo glide** | The tempo moves to a target over N bars | phase 3 tempo |

A macro can hold several kinds at once (a build-up is fades plus presses plus a pad hit).

## User Stories
1. **As a player**, I press one button and a build-up runs for 8 bars and drops on the one. Acceptance: the macro
   moves its targets as written, the Break lands on the bar it says, the track is back where the macro says at its
   end.
2. **As a player**, I pick a drop's length (4, 8, 16 bars) and intensity before starting it. Acceptance: the same
   macro at 4 and 16 bars ends on its bar; intensity scales how far its targets move.
3. **As a player**, I start a slow filter move and keep both hands for something else; if I touch the knob, the macro
   lets go of it. Acceptance: touching a knob a macro moves stops the macro for that knob only.
4. **As a player**, I set a knob to drift around a value so the sound breathes. Acceptance: the control moves up and
   down around its centre by `depth`; moving the knob by hand moves the centre.
5. **As a player**, I see which macros and rules run and how far they are, on the LC.
6. **As a player**, I give the hats a rule "when the kick goes out, step to the next pattern"; I mute the kick and the
   hats change on the same bar. Acceptance: the rule fires once per event, at the bar the event lands on.
7. **As a player**, I give the track a rule "when a drop happens, Fog goes to 0"; every drop sets it. Acceptance: the
   move starts on the drop's bar; the rule shows on the LC while it is active.
8. **As the person preparing a set**, I write and try macros and rules in the Macro lab against a track or set, from a
   bar, and save them.
9. **As Claude**, I write a macro from a description ("a long riser, then a short break, everything back on the one")
   and check it.

## Functional Requirements

### Macro format
- FR1 `sc/macros/<name>.macro` (JSON, schema `sc/macros/macro.schema.json`): name, about, parameters (`length`,
  `intensity`, with defaults and ranges), moves: `{ at, target, to, over, curve }` in bars relative to the start;
  `to` absolute (0..1), relative to the value at the start, or `default` (phase 2 knob defaults); curves `lin`,
  `ease-in`, `ease-out`, `exp`, `hold`; presses, mutes, solos, resets and swaps as moves.
- FR2 **Targets by role, not only by slot** (Q1): a macro can name a slot (`1:3 k1`), a column-8 control (`Fog`), or a
  role (`all drums`, `the pad`), resolved when it starts; so one macro works in every track and set.
- FR3 **Wander** (a move with `wander: { depth, speed, shape }`): the value is `centre + depth × shape(t)`; `shape` is
  `sine`, `drift` (smoothed random) or `steps` (random per bar). Randomness is seeded from the macro and the start bar,
  so a render and a replay hear the same. It runs until it is stopped or its `over` ends.
- FR4 **The end:** `stay` (keep the values), `return` (back to the values at the start, over n bars), or `chain`
  (start another macro).
- FR5 **Starts on the grid:** at the next bar, or the next phrase (`quantize` in the macro); its bars count from there.

### Event rules
- FR6 **Events** (the first list): `macro-start`, `macro-end`, `drop` (Break returns on the one), `pattern` (a column
  steps its pattern, at the bar), `chapter`, `mute` / `solo` (takes effect at the bar), `swap` (lands), `every <n> bars`.
  An event carries its source (which column or macro).
- FR7 **Rules** `{ on: <event>, from?: <source>, do: <move or macro>, once?: bool }`, in a macro file, a track's file,
  or a set. A rule listens on behalf of a column or the track: "hats: on kick mute → next Pattern", "track: on drop →
  Fog to 0 over 1 bar". A rule's move is any move (FR1) or starts a macro.
- FR8 **Timing:** an event lands at a bar line; the rule's move starts on the same bar line (or `after: n` bars).
- FR9 **Safety:** a rule fires at most once per bar; a rule's own move cannot fire the same rule again in that bar;
  rules on one event run in file order. A loop (A starts B starts A) is cut by the once-per-bar rule.
- FR10 **Hands win** also for rules: a rule does not move a control a hand is moving.
- FR11 **Visible:** active rules show on the LC (Macro page, screen lines) and on the Live page. A rule that fires is
  noted on the screen for a bar ("drop → fog 0").

### Running
- FR12 Macros and rules run in SC on the bar clock (the engine's 16th tick), not in Node: tight against the patterns,
  no screen needed, played by `render.scd` too. Auto-perform (Node) can start a macro as one more step type.
- FR13 **Hands win:** a move of a control a macro is moving stops the macro for that control; the other targets go on.
  Knobs follow a macro on the LC (knob feedback). A wander follows a hand: the centre moves to the new value.
- FR14 **Faders** (Q6): the engine value moves; the physical fader waits for pickup (as after a mode switch). When a
  macro ends, the value stays and the fader must meet it again.
- FR15 **Several macros at once:** allowed when their targets differ; a second macro on the same target replaces the
  first for that target (the last start wins), the LC shows it.
- FR16 **Stop:** a press stops a macro (proposed: its own button again); `return` macros return over one bar when
  stopped (Q3).

### On the LC
- FR17 **The macro page:** the small button (CC 104) opens and closes it (phase 2 surface model). It has no LED
  (measured in the spike), so the page names itself on the screen and the Page / Track buttons stay lit. Page ▲ / ▼ in
  Play switch the button mode and Track ◀ ▶ the controller mode (decided in phase 2); the macro page does not change
  that. It holds the set-wide controls from phase 3 (tempo, glide, back to start) and the set's or track's macros on the
  column buttons, column 8 included (proposed: top row build-ups and drops, bottom row slow moves, fades and wanders;
  layout decided in the epic); a macro's column knobs set `length` and `intensity` of its next start, the screen
  names the macro under the last button touched and shows its variant.
- FR18 **A quick start from Play:** Shift + a column 8 button starts that job's macro (Break → the chosen drop,
  Chapter → the chosen build-up), so a drop does not need a page change (Q2). Shift + button 1 / 2 of columns 1-7 stay
  arm / edit (phase 2).
- FR19 **Colours:** a running macro's button pulses (ch 3, measured); a target a macro moves pulses its LED; the
  screen shows the macro's bar ("drop 5 / 8") in the three-line style of phase 2.

### Library and tools
- FR20 **First library** from the `drop-buildup` recipes: build-ups (riser, filter sweep, snare roll), drops (1, 2, 4,
  8 bars, with and without crash), slow moves (filter open / close, space wash), fades (in, out, up and down around a
  target), a wander, entrances, a pattern cycle; each with `length` and `intensity` where it makes sense.
- FR21 **Checks:** schema, targets that exist in a track or set (`check-perform`-style), events that exist, and a
  headless test that a macro ends on the values it says and a rule fires once per bar.
- FR22 **Macro lab** (player, Labs → Macros), probably needed (Q4): pick a track or set to try against, write a
  macro's moves as lanes in bars (the Tracks lab's lane editor, `docs/features/tracks-lab.md`, as the starting point),
  add rules, set its parameters, play it from a bar at different lengths and intensities, Save / Save as (never
  overwrites).
- FR23 **Takes** record macro starts and stops and rule firings (not every step); a replay restarts them.
- FR24 **Skill:** `/auto-perform` learns macros (or a small `/macro` skill, Q4).
- FR25 **User docs:** a macro section in `docs/features/live-mode.md`, with a picture of each kind.

## Non-Functional Requirements
- Timing: a macro step and a rule's move land on the 16th they say (feature test against the bar clock).
- CPU: running macros and rules cost the language side only (no new synths); a wander is cheap but ticks every 16th;
  the pulse and menu work of phase 2 showed that language-side stalls are heard, so a macro tick must stay small.
- English, short labels; macro names one or two words.

## Success Criteria
- In a set, three kinds of drops and two build-ups, each at two lengths and two intensities, played from the LC
  without the screen; a hand on a knob always takes it back.
- A drop sets Fog to 0 by a rule, and muting the kick steps the hats, with no hand on either control.
- `npm test` covers a macro that ends on its values, hands-win, a `return`, a chain, a seeded wander, a rule firing
  once per bar, a loop cut, a replayed take with macros.
- `npm run path-lint` clean.

## Phasing (proposed: two phases, one epic each)

The runner comes first, because everything else sits on it. The first phase gives a player a drop on one press; the
second makes the set react to itself and adds the tools to write it.

### Phase 4a: macros (epic `automations-macros`)
Goal: a player starts fades, build-ups and drops from the LC and a hand always wins.
- The runner on the bar clock (FR12), the format and schema (FR1, FR4, FR5), targets by role (FR2).
- Kinds: fade, speed (curves), build-up, drop, entrances, pattern cycle, reset (not wander, swap sequence, tempo glide).
- Hands win, faders and pickup, several macros, stop (FR13-FR16): decides Q1, Q2, Q3, Q6.
- On the LC: the macro page, the Shift + column 8 quick start, pulses and the screen (FR17-FR19).
- The first library from `drop-buildup` (FR20, without wander), checks and the headless test (FR21 for macros), takes
  that record macro starts and stops (FR23), the user docs (FR25). Macros are hand-written files.
- Done when: the success criteria for drops and build-ups pass, in a set on the device with one LC.

### Phase 4b: rules and authoring (epic `automations-rules`)
Goal: parts listen to each other, controls breathe, and macros are written in the player.
- Wander (FR3) and its library entries; swap sequence and tempo glide (needs phase 3's tempo).
- Events and rules (FR6-FR11): the event bus on the runner, once per bar, loop cut, rules on the LC; decides Q7, Q8, Q9.
- Rule checks and takes that record rule firings (FR21 for rules, FR23).
- The Macro lab and the skill (FR22, FR24): decides Q4, and Q5 if there is time.
- Done when: a drop sets Fog to 0 by a rule, and muting the kick steps the hats, with no hand on either control, and a
  macro and a rule are written and tried in the lab.

Why this order: (1) the runner and hands-win are the risky parts and the rules reuse them; (2) a seeded wander and
events both need the runner's tick to be proven cheap (the phase 2 stutter showed what a language-side stall costs);
(3) the lab is easier to build once the format has been used by hand in phase 4a.

## Open Questions
- **Q1 Targets by role** (FR2): needed in this version (proposed), or slots only?
- **Q2 Where macros start:** the macro page (small button) and the quick start (Shift + column 8, proposed), or the
  macro page only?
- **Q3 Stop:** by pressing again (proposed), by any hand on a target, or both?
- **Q4 Authoring:** a Macro lab of its own (proposed), macros inside the Tracks lab, or files and a `/macro` skill
  first?
- **Q5 Live recording of a macro:** "record what I do for 8 bars as a macro", now or later (proposed later)?
- **Q6 Faders after a macro:** the value stays and the fader picks up again (proposed), or the macro hands back at the
  fader's own position?
- **Q7 Where rules live:** inside the macro, in the track and set files (proposed: both), or a separate rules file?
- **Q8 Value triggers:** an event like "Fog reaches 0" (a control crossing a value) as well as bar events? Proposed:
  not in the first version; it needs the engine to watch controls.
- **Q9 How many rules:** a handful per set (proposed), so the LC can show them; or no limit?

## Out of Scope
- LLM steering in the live path (auto-perform steering stays an offline tool).
- Macros that change the frame (harmony, chapters as a structure).
- Macros for the Launchkey's keys and pads.
- Rules that watch audio (levels, spectrum).

## Dependencies
- Phase 2 (control ids of all pages, knob defaults, mute / solo, stem menu, the surface model), phase 3 (tempo, sets).
- The bar clock and latches (`sc/lib/controls.scd`), auto-perform script v2 and takes (`tools/trajectory/`).
- Epic `drop-buildup` (recipes, removed when this PRD is approved).
