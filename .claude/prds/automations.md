---
name: automations
description: Phase 4 of set mode (draft; bindings and macros shipped, rules, LC polish and lab open) - bindings (a source latched onto a control: ramps, LFOs, drift) under macros (recipes that start bindings and presses on one clock) and event rules - run in SuperCollider; no LLM in the live path
status: draft
created: 2026-11-29T12:00:00Z
updated: 2026-12-04T12:00:00Z
---

# PRD: automations (draft)

Phase 4 of 4 in the set-mode plan. Builds on phase 2 (`lc-extended-controls`: surface model, knob pages and
defaults, mute / solo, stem menu; done on the device) and phase 3 (`set-mode`: sets, swaps, tempo). The `drop-buildup`
epic (Break recipes, no PRD) folds into this PRD: its recipes become the first macro library, and the epic is removed
when this PRD is approved.

## Status (2026-12-04)

Epics 1 and 2 are built and merged; this PRD stays `draft` for what is left.

| Epic | State | Where |
|---|---|---|
| 1 `automations-bindings` | done (#168) | `docs/features/bindings.md`, `sc/lib/bindings.scd` |
| 2 `automations-macros` | done except swap sequence and tempo glide (#184, #185, #189) | `docs/features/macros.md`, `docs/features/macro-manual.md`, `sc/macros/`, `sc/lib/macros.scd` |
| 3 `automations-lc` | open: `length` / `intensity` knobs, the real binding page, a bar counter on the screen | |
| 4 `automations-rules` | open, with swap sequence and tempo glide (they wait for phase 3) | |
| 5 `automations-lab` | open | |

What the build changed against the plan below (the text keeps the original wording where it still holds):
- **Banks became pages.** Page ▲ / ▼ step Pattern → three scene pages (Ride, Build & drop, Break & return) → Pattern;
  each page has a bank per mode (Track ◀ ▶), so 94 macros, not 16. Colour says the macro's `intent`; `function` says
  what it does in the music (scenes read it).
- **Groups.** Set / Hit / Cut per group (Kck, Bas, Drm, Pad, Mel, Fx): Set arms a group, the faders choose the levels,
  column 8 knob 3 becomes the glide, a second press glides there (FR19).
- **More sources.** `duck` (sidechain-style) and `gate` join `ramp`, `sine`, `drift`, `steps` (FR2); `spread` and
  `stagger` set several stems apart.
- **Targets by vibe** next to role: `tag:`, `energy:`, `mode:`, `!`, `+`.
- **Decided by the build:** Q1-Q3 (2026-12-02), Q6 (the fader picks the value up again), Q10 (language tick, 4 per
  16th, measured at about 0.6 ms per 16th for 8 LFOs), Q11 (knob shows the base, its LED follows the swing), Q12 (8
  by hand, 64 in all), Q13 (standing bindings in track files).
- **Schema** is `npm run check-macros` (`tools/trajectory/macros.mjs`), not a JSON schema file.
- **Takes** record a macro's and a binding's start and stop, not their inner steps (FR25).
- **Scenes** (the scenes PRD, planned in #187) sit on top: a macro step may recall a scene.

## Executive Summary

Two layers, one runner.

A **binding** attaches a signal to a control: "a slow sine on column 3's Level", "Brightness of column 1 ramps to
70 % over 8 bars", "Space drifts around its value". It is the smallest unit and can be used alone, with no macro.

A **macro** is a recipe: a named, timed bundle of bindings and discrete actions (a press, a mute, a Break, a reset, a
swap) on one clock, with a length and an intensity the player picks. "Fog, Thin and Tension up over 8 bars, Break on
the last bar, everything back on the one." A player starts it with one press.

An **event rule** is the third part: a column or the track listens for something that happens at a bar line and answers
with a binding or a macro. "When a drop happens, Fog goes to 0." "When the kick goes out, the hats step."

All run in SuperCollider on the bar clock, so they are tight, work without a screen, and render offline. A hand on a
control always wins. Not an LLM: bindings, macros and rules are files, written ahead (by hand, in a Macro lab, or with
Claude), and played live.

## Problem Statement
- A good drop needs Fog, Thin, Tension and Break moved together, at the right bars; one player has two hands.
- Every drop sounds the same: Break is one toggle.
- Slow moves (a filter opening over 16 bars) need a hand on a knob for the whole time.
- A held knob sounds static; a hand drifts, a machine does not. There is no way to put an LFO on a control.
- Things that belong together (the kick leaves, the hats change) need two hands at the same bar.
- Auto-perform scripts play a whole track; nothing plays a short move inside a live performance.

## Definitions

**Binding**
: A source attached to one target. It says what signal moves the control, how far (`depth`), how fast (`rate`, in
  bars or beats) and how it combines with the control's own value (`mode`). It has no story: it does not know about
  drops or build-ups. It lives until its `until` is reached or it is released. A binding can be started on its own (a
  standing line in a track or set file, or an action on the LC) or by a macro or a rule.

**Source**
: The signal over time that a binding plays. `ramp` (from the current value to `to`, over `over`, with a curve),
  `sine`, `drift` (smoothed random), `steps` (random per step). Later: another control. Random
  sources are seeded from the binding and its start bar, so a render and a replay agree.

**Target**
: What a binding or a move acts on: any control id of phase 2 (page 1 CCs, page knobs, faders, column 8), the tempo
  (phase 3), addressed by slot (`1:3 k1`), column-8 name (`Fog`) or role (`all drums`, `the pad`), resolved at start.

**Base value and effective value**
: Every control has a base value (what the hand, the knob default or the last `write` left) and an effective value
  (what the engine plays). Without bindings they are equal.

**Mode**
: `write` moves the base value (a fade: the control ends where the ramp ends, the knob follows). `add` leaves the base
  alone and adds a signal on top (`effective = base + depth × source`, clamped to the range; bipolar sources swing
  both ways). A hand moving the control moves the base, so an `add` binding follows the hand with no extra rule.

**Macro**
: A recipe: a file with a name, parameters (`length`, `intensity`), and a timeline in bars relative to its start. The
  timeline holds bindings, **moves** and discrete actions (press, mute / solo, Break, reset, swap, start another
  macro). A macro is what a player triggers from a button; it ends (FR7) or is stopped. A macro can start bindings
  that go on after it ends.

**Move**
: Short form for a one-shot `write` binding with a `ramp` source: `{ at, target, to, over, curve }`. Kept because most
  macro lines are moves.

**Variant**
: One macro with its parameters chosen at start: `length` in bars, `intensity` 0..1 (scales `depth` and how far a
  `to` travels from the start value).

**Event**
: Something the engine does at a bar line: a macro starts or ends, a drop lands, a pattern changes, Chapter, a mute or
  solo takes effect, a swap lands, every N bars.

**Rule**
: `on <event> → <binding, move or macro>`. It belongs to the part that listens (its column, or the track), not to the
  part that triggers.

### Binding or macro
| | Binding | Macro |
|---|---|---|
| Is | one source on one target | a timed recipe of many things |
| Knows about | the signal and the target | bars, drops, presses, other controls |
| Can press, mute, swap, Break | no | yes |
| Parameters | by source and target (FR2) | `length`, `intensity` |
| Ends | at its `until`, or released | at its last bar, or stopped; may leave bindings running |
| Use for | make a control breathe; a standing LFO; a single slow fade | one press for a build-up, drop, entrances; anything with things landing at set bars |
| Started by | a file line, the LC, a macro, a rule | a button, a rule, auto-perform, another macro |

Rule of thumb: no end and no choreography → a binding; a shape over bars with several things landing on set bars → a
macro. A fade is either: a move inside a macro, or a lone ramp binding.

## Kinds
Taken from the auto-perform script steps (`tools/trajectory/autoperform.mjs`: control ramp, page knob, press, mute /
solo, reset, swap) plus what a live player needs on top.

Bindings (a source on a control):

| Kind | Source, mode | What it does |
|---|---|---|
| **Fade** | `ramp`, `write` | a fader or knob goes to a value over N bars; `lin`, `ease-in`, `ease-out`, `exp`; starts from where the control is now |
| **LFO** | `sine`, `drift` or `steps`, `add` | a control swings around its base by `depth` at `rate`: tremolo on Level, filter sweep on Brightness (`sine`), slow organic drift on Space (`drift`, seeded) |
| **Follow** | a control, `add` (later) | one control drives another |

Macros (recipes):

| Kind | What it does |
|---|---|
| **Build-up** | several fades on one clock, ending on a bar: Fog, Thin, Tension, a snare roll on a pad; variants by length and intensity |
| **Drop** | Break, a few bars of silence, back on the one, optionally a crash and a reset; the recipes of `drop-buildup` |
| **Entrances** | mute or solo parts in a staggered order, or out in reverse |
| **Pattern cycle** | step a column's Pattern every N bars or at each section, or Chapter at a bar |
| **Reset** | a page, a column or every column back to its defaults over n bars |
| **Swap sequence** | a column takes the next stem of a list at a bar |
| **Tempo glide** | the tempo moves to a target over N bars (phase 3 tempo) |

A macro may hold any of these, bindings included (a drop that also starts an LFO on Space).

## User Stories
1. **As a player**, I press one button and a build-up runs for 8 bars and drops on the one. Acceptance: the macro
   moves its targets as written, the Break lands on the bar it says, the track is back where the macro says at its
   end.
2. **As a player**, I pick a drop's length (4, 8, 16 bars) and intensity before starting it. Acceptance: the same
   macro at 4 and 16 bars ends on its bar; intensity scales how far its targets move.
3. **As a player**, I start a slow filter move and keep both hands for something else; if I touch the knob, the move
   lets go of it. Acceptance: touching a knob a `write` binding moves stops that binding only.
4. **As a player**, I latch an LFO onto a column's Level so it pulses, or onto Space so it drifts. Acceptance: the
   control swings around its base by `depth` at `rate`; moving the fader moves the base, and the swing follows; the
   same seed gives the same `drift` in a render.
5. **As a player**, I see which bindings, macros and rules run and how far they are, on the LC, and I can release one.
6. **As a player**, I give the hats a rule "when the kick goes out, step to the next pattern"; I mute the kick and the
   hats change on the same bar. Acceptance: the rule fires once per event, at the bar the event lands on.
7. **As a player**, I give the track a rule "when a drop happens, Fog goes to 0"; every drop sets it. Acceptance: the
   move starts on the drop's bar; the rule shows on the LC while it is active.
8. **As the person preparing a set**, I write and try bindings, macros and rules in the Macro lab against a track or
   set, from a bar, and save them.
9. **As Claude**, I write a macro from a description ("a long riser, then a short break, everything back on the
    one") and check it.

## Functional Requirements

### Model
- FR1 **Base and effective value** per control (Definitions). `write` bindings change the base; `add` bindings sum on
  top; the effective value is clamped to the control's range. The knob LED and the page show the base (Q11); a
  modulated control pulses.
- FR2 **Binding format.** Every binding has `target`, `source`, `mode` and `until`. The other fields depend on the
  source and on the target.

  By source:

  | Source | Fields | Modes |
  |---|---|---|
  | `ramp` | `to`, `over`, `curve` | `write` (the base moves), `add` (a swell on top that starts at 0) |
  | `sine` | `depth`, `rate`, `phase?` | `add` |
  | `drift` | `depth`, `rate` (time to a new value), `seed` | `add` |
  | `steps` | `depth`, `rate` (step length), `seed` | `add` |
  | `duck`, `gate` | `depth`, `rate`, `phase?` (down on each cycle's start, curving back; down for its second half) | `add` |
  | a control (later) | `from`, `depth`, `curve` | `add` |

  `to` is absolute (0..1), relative to the value at the start, or `default` (the phase 2 knob default). Curves: `lin`,
  `ease-in`, `ease-out`, `exp`, `hold`. `rate` is in bars (`0.5`) or beats (`3b`). `until` is a bar count, `release` (by
  hand, or by the macro that started it) or `never`; a `ramp` also ends at its `over`.

  By target:

  | Target | Sources and modes | Units |
  |---|---|---|
  | knob, fader, column 8 control | every source, both modes | `depth` and `to` are fractions of the control's range; a fader's physical position waits for pickup (FR16) |
  | tempo (phase 3) | `ramp`, `write` only (a glide) | BPM |
  | Pattern, Chapter, Break, mute, solo, swap, page | none: macro actions and rules only | - |

  The checks (FR23) refuse a combination that is not in these tables.
- FR3 **Standing bindings** can be written in a track or set file (`bindings:`), start with it, and are listed and
  released on the LC. Q12 caps how many.
- FR4 **Random sources** (`drift`, `steps`) are seeded from the binding and its start bar. A render and a replay hear
  the same.

### Macro format
- FR5 `sc/macros/<name>.macro` (JSON, checked by `npm run check-macros`): name, about, `intent`, `function`, parameters
  (`length`, `intensity`, with defaults and ranges), and a timeline of entries at `at` bars from the start: a `bind` entry (FR2),
  a move (short form), a press, a mute, a solo, a reset, a swap, a macro start.
- FR6 **Targets by role, not only by slot** (Q1): a macro or binding can name a slot (`1:3 k1`), a column-8 control
  (`Fog`), or a role (`all drums`, `the pad`), resolved when it starts; so one macro works in every track and set.
- FR7 **The end of a macro:** `stay` (keep the base values and leave its bindings running), `return` (release its
  bindings and glide `write` targets back to the values at the start, over n bars), or `chain` (start another macro).
- FR8 **Starts on the grid:** at the next bar, or the next phrase (`quantize` in the macro or binding); its bars count
  from there.

### Event rules
- FR9 **Events** (the first list): `macro-start`, `macro-end`, `drop` (Break returns on the one), `pattern` (a column
  steps its pattern, at the bar), `chapter`, `mute` / `solo` (takes effect at the bar), `swap` (lands), `every <n>
  bars`. An event carries its source (which column or macro).
- FR10 **Rules** `{ on: <event>, from?: <source>, do: <binding, move or macro>, once?: bool }`, in a macro file, a
  track's file, or a set. A rule listens on behalf of a column or the track: "hats: on kick mute → next Pattern",
  "track: on drop → Fog to 0 over 1 bar".
- FR11 **Timing:** an event lands at a bar line; the rule's action starts on the same bar line (or `after: n` bars).
- FR12 **Safety:** a rule fires at most once per bar; a rule's own action cannot fire the same rule again in that bar;
  rules on one event run in file order. A loop (A starts B starts A) is cut by the once-per-bar rule.
- FR13 **Visible:** active rules show on the LC (Macro page, screen lines) and on the Live page. A rule that fires is
  noted on the screen for a bar ("drop → fog 0").

### Running
- FR14 Bindings, macros and rules run in SC on the bar clock, not in Node: tight against the patterns, no screen
  needed, played by `render.scd` too. Auto-perform (Node) can start a binding or macro as one more step type. How the
  signal is produced (language tick vs a small server-side signal on a control bus) is Q10.
- FR15 **Hands win:** a hand moving a control a `write` binding moves stops that binding for that control; the other
  targets go on. A hand moving a control with an `add` binding moves the base and the binding keeps swinging around the
  new base. Rules never move a control a hand is moving. Knobs follow `write` bindings on the LC (knob feedback).
- FR16 **Faders:** the engine value moves; the physical fader waits for pickup (as after a mode switch). When a `write`
  binding ends, the base stays and the fader must meet it again (Q6).
- FR17 **Several at once:** any number of `add` bindings on one target sum. A second `write` binding on a target
  replaces the first for that target (the last start wins); the LC shows it.
- FR18 **Stop:** a press of its own button again stops a macro (Q3), which releases its bindings; `return` macros
  return over one bar when stopped (Q3). A standing binding is released from the LC.

### On the LC
- FR19 **Macro pages (Q2, built):** in Play, Page ▲ / ▼ step the column buttons through layers, wrapping round:
  Pattern (the default, phase 2) → page 1 Ride → page 2 Build & drop → page 3 Break & return → Pattern. Each page has a
  bank for Mode 1 (kick, bass, drums) and one for Mode 2 (pads, leads, fx), switched with Track ◀ ▶ (on hand-written
  tracks, which have no banks, Page ▲ / ▼ still switch the mode). Each of the 16 column buttons fires one macro;
  pressing it again stops it (Q3). The screen names the page and mode ("Ride M1"); the buttons are lit in the colour of
  the macro's intent and a running macro's button pulses. **Every button is a different kind of move**: variants come
  from `length` and `intensity`. `sc/macros/banks.json` holds the pages; a genre may have its own. **Still open
  (epic 3):** the column knobs setting `length` and `intensity` of the next start (today a press starts at the macro's
  own length and full intensity), a bar counter ("drop 5 / 8") on the screen, the set-wide controls of phase 3, and
  the small button (CC 104) as the real binding page (a prototype is built, with the list of running bindings and a
  release action).
- FR20 **Shift + button 1 / 2** of columns 1-7 stay arm / edit (phase 2) in every layer; held Solo/Arm and
  Mute/Select act on the column buttons only in the Pattern layer.
- FR21 **Colours:** a running macro's button pulses (ch 3, measured); a target a binding moves pulses its LED; the
  screen shows the macro's bar ("drop 5 / 8") in the three-line style of phase 2.

### Library and tools
- FR22 **First library** (built: 94 macros, the manual in `docs/features/macro-manual.md`) from the `drop-buildup` recipes: build-ups (riser, filter sweep, snare roll), drops (1, 2, 4,
  8 bars, with and without crash), slow moves (filter open / close, space wash), fades (in, out), LFO
  presets (Level pulse, Brightness sweep, Space drift), entrances, a pattern cycle; each with `length` and `intensity`
  where it makes sense.
- FR23 **Checks:** schema, targets that exist in a track or set (`check-perform`-style), events that exist, and a
  headless test that a macro ends on the values it says, an `add` binding follows a moved base, and a rule fires once
  per bar.
- FR24 **Macro lab** (player, Labs → Macros), probably needed (Q4): pick a track or set to try against, write a
  macro's timeline as lanes in bars (the Tracks lab's lane editor, `docs/features/tracks-lab.md`, as the starting
  point), add bindings and rules, set its parameters, play it from a bar at different lengths and intensities, Save /
  Save as (never overwrites).
- FR25 **Takes** record binding, macro and rule starts, stops and firings (not every step); a replay restarts them.
- FR26 **Skill:** `/auto-perform` learns bindings and macros (or a small `/macro` skill, Q4).
- FR27 **User docs:** a section in `docs/features/live-mode.md`: "a macro is a recipe, a binding is one ingredient you
  can also use alone", with a picture of each kind.

## Non-Functional Requirements
- Timing: a macro step and a rule's action land on the 16th they say (feature test against the bar clock).
- Smoothness: an `add` binding on an audible control (filter, level) must not step audibly (Q10).
- CPU: bindings and rules must not stall the language side; the pulse and menu work of phase 2 showed that
  language-side stalls are heard, so a tick must stay small and the number of live bindings is capped (Q12).
- English, short labels; macro and binding names one or two words.

## Success Criteria
- In a set, three kinds of drops and two build-ups, each at two lengths and two intensities, played from the LC
  without the screen; a hand on a knob always takes it back.
- A sine bound to a column's Level pulses it, follows the fader when the hand moves it, and is released from the LC.
- A drop sets Fog to 0 by a rule, and muting the kick steps the hats, with no hand on either control.
- `npm test` covers a macro that ends on its values, hands-win for `write`, an `add` binding following a moved base, a
  `return`, a chain, a seeded drift, a rule firing once per bar, a loop cut, a replayed take with bindings and macros.
- `npm run path-lint` clean.

## Phasing (five epics, simple to hard; 1 and 2 are done, see Status)

Four stages: bindings first, then macros, then rules, then the lab. Each epic ends in something that works on the
device or in a test, and builds on the one before. The base / effective value model goes in at the start, even though
the first milestone only has `write`, so the LFO sources are added without reworking the runner.

### Epic 1: `automations-bindings` - a binding on any control, from the LC (done, #168)
Goal: a player latches a Fade or an LFO onto any stem control from the LC, confirms it, and it plays. A hand always
takes the control back.

Done when, on one LC with a track playing:
1. **Choose a target:** touch any stem control (a column's Level fader, a knob on any page); it is the target and the
   screen names it.
2. **Assign and configure a kind:** pick Fade or LFO; the knobs set its parameters (Fade: `to`, `over`, `curve`;
   LFO: shape `sine` / `drift` / `steps`, `depth`, `rate`), and the screen shows the values as they change.
3. **Confirm:** one button press confirms it (a second button cancels).
4. **It happens:** the binding starts at the next bar (FR8) and plays; the controller follows a Fade; the LED of an
   LFO's target pulses.
5. A hand on the control takes it back (Fade), or moves the base under the LFO; the running bindings can be released
   from the same page.

Scope, in the order to build it (simple to hard; each milestone is testable on its own):
- **Runner and `write` ramp:** the runner on the bar clock (FR14), base and effective values (FR1), the binding format
  (FR2), the grid (FR8), hands win (FR15), faders and pickup (FR16), the last start wins (FR17); the binding checks and
  a headless test: a ramp ends on its value, a hand stops it (FR23). Decides Q6.
- **Standing bindings and auto-perform:** bindings in a track or set file (FR3), an auto-perform step that starts a
  binding; takes record binding starts and stops (FR25). Decides Q13.
- **LC page (prototype):** the flow above, on a page behind the small button, marked "prototype" on the screen. Layout
  is not binding; epic 3 replaces it. First with Fade only.
- **LFO:** starts with a spike on Q10 (language tick vs a server-side signal on a control bus), measured against how
  `sc/lib/controls.scd` sums its buses. Decides Q10, and the engine side of Q11 (the knob shows the base) and Q12 (the
  cap on running bindings). Then `add` mode with `sine`, `drift`, `steps` and `ramp`-as-swell (FR2, FR4, FR15, FR17),
  the LFO choice on the page, the pulse, and tests: an `add` binding follows a moved base, a seeded drift repeats in a
  render, the cap holds. The first test of Q11 on the device.

### Epic 2: `automations-macros` - a drop on one press (done except swap sequence and tempo glide, #184, #185, #189)
Goal: a player starts a build-up or a drop with one press and it lands on the bar it says.
- The macro format and schema (FR5), parameters `length` and `intensity`, discrete actions (press, mute / solo, Break,
  reset, macro start), bindings inside a macro, the end modes (FR7), targets by role (FR6), stop (FR18).
- Macro banks on Page ▲ / ▼ (FR19), the only LC surface in this epic besides the epic 1 page.
- The first library from `drop-buildup`: fades, build-ups, drops, entrances, pattern cycle, reset, and the LFO
  presets (FR22). Swap sequence and tempo glide join when phase 3's tempo has landed.
- Macro checks and the headless test: a macro ends on its values, a `return`, a chain (FR23). Takes record macro
  starts (FR25).
- Decides Q1, Q2, Q3.
- Done when: three kinds of drops and two build-ups, each at two lengths and two intensities, play from a macro
  bank.

### Epic 3: `automations-lc` - see and steer on the controller (open: what FR19 lists as still open)
Goal: a player picks, varies and releases macros and bindings on the LC without the screen.
- The macro banks made complete (FR19): `length` and `intensity` on the knobs, the set-wide controls from phase 3;
  the binding page (small button) rebuilt from the epic 1 prototype (kept where it worked, redesigned where it did
  not), with the list of running bindings and a release action.
- Pulses for running macros and modulated controls, and the three-line screen (FR21); decides Q11 on the LC side.
- The user docs for macros and bindings (FR27).
- Done when: the drop and build-up success criteria pass from the macro banks on one LC, and a running LFO can be seen
  and released from the LC.

### Epic 4: `automations-rules` - parts listen to each other
Goal: a drop or a mute at a bar line sets off moves elsewhere.
- Events and rules (FR9-FR13): the event bus on the runner, once per bar, loop cut, rules shown on the LC; decides
  Q7, Q9.
- Control as a source (Follow) and value triggers if wanted: decides Q8.
- Swap sequence and tempo glide, once phase 3 has landed the swap and tempo controls (moved here from epic 2).
- Rule checks and takes that record rule firings (FR23, FR25).
- Done when: a drop sets Fog to 0 by a rule, and muting the kick steps the hats, with no hand on either control.

### Epic 5: `automations-lab` - writing them in the player
Goal: bindings, macros and rules are written and tried in the player, not by hand in JSON.
- The Macro lab (FR24) and the skill (FR26): decides Q4, and Q5 if there is time.
- Done when: a binding, a macro and a rule are written, tried from a bar at different lengths and intensities, and
  saved in the lab.

Why this order: first bindings, then macros, then rules, then the lab.
1. **Bindings (epic 1)** are the base of everything else. The runner and hands-win are the risky parts, and the LFO is
   the first thing to touch sound quality and the Q10 measurement; settling the tick design here means macros and
   rules inherit it. The LC prototype is part of the epic, so hands-win, pickup and the pulses are tried on the
   device from the start, and epic 3 builds the real page on what the prototype taught.
2. **Macros (epics 2-3)** are composition on top of bindings and give the first thing a player hears; the LC page is
   easier to design once macros exist to put on it.
3. **Rules (epic 4)** need the tick proven cheap (the phase 2 stutter showed what a language-side stall costs) and
   start macros and bindings, so they come after both.
4. **The lab (epic 5)** is easiest once the formats have been used by hand.

## Open Questions
- **Q1 Targets by role** (FR6): **decided 2026-12-02: by role**, resolved when the macro starts; slots still work.
- **Q2 Where macros start:** **decided 2026-12-02: macro banks.** Page ▲ / ▼ step the column buttons from Pattern
  through the macro banks; each of the 16 buttons fires one macro (FR19). No Shift + column 8 quick start.
- **Q3 Stop:** **decided 2026-12-02: pressing again** stops the macro and releases its bindings; a hand on a target
  takes back only that control.
- **Q4 Authoring:** a Macro lab of its own (proposed), macros inside the Tracks lab, or files and a `/macro` skill
  first?
- **Q5 Live recording of a macro:** "record what I do for 8 bars as a macro", now or later (proposed later)?
- **Q6 Faders after a `write` binding:** **decided 2026-12-03: the base stays and the fader picks up again.**
- **Q7 Where rules live:** inside the macro, in the track and set files (proposed: both), or a separate rules file?
- **Q8 Value triggers:** an event like "Fog reaches 0" as well as bar events? With control-as-source in epic 4 the engine
  already watches controls; proposed: decide in epic 4, not before.
- **Q9 How many rules:** a handful per set (proposed), so the LC can show them; or no limit?
- **Q10 How the signal is made:** **decided 2026-12-03: a language tick**, 4 per 16th, smoothed by the control buses'
  lag; 8 LFOs measured at about 0.6 ms per 16th. Smoothness on a filter still needs a listen on the device.
- **Q11 What the LC shows for a modulated control:** **decided 2026-12-03: the base**; the knob LED follows the swing.
- **Q12 How many bindings:** **decided 2026-12-03: 8 made by hand, by a script or by a track; a macro's own do not
  count; 64 in all.**
- **Q13 Standing bindings in track files** (FR3): **decided 2026-12-03: in the first version.**

## Out of Scope
- LLM steering in the live path (auto-perform steering stays an offline tool).
- Macros that change the frame (harmony, chapters as a structure).
- Macros and bindings for the Launchkey's keys and pads.
- Rules that watch audio (levels, spectrum).
- Audio-rate modulation (FM and similar): bindings move controls at control rate.

## Dependencies
- Phase 2 (control ids of all pages, knob defaults, mute / solo, stem menu, the surface model), phase 3 (tempo, sets).
- The bar clock and the bar latches (`sc/lib/controls.scd`: pattern switches that wait for the bar; not the same thing
  as a binding), the control buses, auto-perform script v2 and takes (`tools/trajectory/`).
- Epic `drop-buildup` (recipes, removed when this PRD is approved).
