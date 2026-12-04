---
name: lc-extended-controls
description: Phase 2 of set mode - one surface model for the LC XL 3 in DAW mode - target a column, page its knobs through meaningful groups, browse a stem menu to swap it, mute and solo, a colour language - and stems that sound good at their own knob defaults
status: backlog
approved: 2026-11-29
created: 2026-11-29T12:00:00Z
---

# PRD: lc-extended-controls

Phase 2 of 4 in the set-mode plan:
1. `lcxl3-daw-mode` (done): every LC runs in DAW mode, the engine draws its LEDs and screen.
2. **this PRD**: the surface model, knob pages, the stem menu, mute / solo, colours, knob defaults.
3. `set-mode`: a set = a start configuration + a stem pool, swaps made safe for a stage.
4. `automations`: macros in bars, drops and build-ups on one press, tempo glides.

Approved 2026-11-29; epic `.claude/epics/lc-extended-controls/`. The questions marked **(spike)** are answered on the
devices in the epic's first task; Q9 and Q10 are built as switchable options and chosen in the rehearsal.

## Executive Summary

The LC has 24 knobs, 8 faders, 16 column buttons and nine more buttons. Phase 1 gave Page ▲ / ▼ (modes), Play and
Record their jobs. This PRD makes the rest one coherent instrument:

- **Target a column**, then work on it: page its knobs through up to three groups of three (more sound per column,
  not just a doubled knob), or open the **stem menu** and swap its stem from a tree that finds a replacement in a few
  presses.
- **Mute and Solo** per column, on the bar, without touching the faders.
- **Knob defaults replace "all knobs at 0":** every stem sounds good at its own defaults; the engine sets the knobs
  there on load and can send them back there.
- **Colours** that let a player read the LC without a screen; the knob colour scheme is chosen by trying several on
  the device.

Stem tracks only; the hand-written `.scd` tracks keep today's behaviour. Pilot: 018-acid-tech-house.

## Problem Statement

- A column has three knobs. The rest of a stem's sound (filter shape, envelope, drive, rhythm detail) is out of reach
  live; "Shift doubles the knobs" (the first draft) still caps a column at six and gives every stem the same second
  row whether it fits or not.
- "Every knob at 0 sounds good together with every other stem" was possible for hand-made tracks. With stems mixed
  freely (phase 3) it cannot hold: a knob's useful home is often in the middle (a filter, a pan, a pitch).
- Changing a column's stem needs the computer (the player's swap list).
- Taking a column out means pulling its fader and finding the value again; soloing is not possible.
- The LC looks the same whatever plays; a pending press is invisible until the bar.

## The surface model

One model for all four phases, per LC (two LCs each have their own context and target; values, mutes and swaps are
shared and the last move wins, as today).

### Contexts
| Context | Entered by | What the knobs do | What the arrows do | Left by |
|---|---|---|---|---|
| **Play** (default) | start, or leaving another context | page 1 of every column (today) | Page ▲ / ▼ = mode (phase 1) | — |
| **Edit** | targeting a column | the targeted column's knobs follow its page; other columns stay as they were | Page ▲ / ▼ = knob page of the target, Track ◀ ▶ = move the target | the target's button pulsing; press it again (Q5) |
| **Browse** | arming a column for a swap | as in Play | the stem menu (▲ ▼ list, ◀ ▶ tree level) | confirm (green) or cancel (red) |
| Macro (phases 3-4) | the small button (CC 104) | tempo (phase 3) / macro settings (phase 4) | phase 4 | the small button again |

Page ▲ / ▼ in Play only ever step through the modes (user, 2026-11-29). Macro is entered from the small button next
to Solo/Arm: it reports on the DAW page, has an LED (off in Play, lit in Macro), and has no other job. A session
plays a track or a set, never both, so there is no separate set context: the few set-wide controls (tempo, back to
start) live on the Macro page (user, 2026-11-29). Shift + Mode is not possible: the host never sees the Mode button, and Shift + Mode opens
the LC's own settings menu (measured 2026-11-28). Decided 2026-11-29 (Q12).

The screen always says the context in its first line; the LC's colours change with it (see Colours).

### Button jobs (decided 2026-11-29 from the review of Q1-Q5)
The LC's own labels give each of the two buttons two jobs: **Mute/Select** and **Solo/Arm**. Each button is always in
one of its two **button modes**; **Shift + the button** switches between them, and the button's colour shows the mode
(Select / Mute, Arm / Solo; colours in FR19). Start state: Select and Arm. A held button + a column's button 1 does the
job of its current mode.

| Button | Play | Edit | Browse |
|---|---|---|---|
| Page ▲ / ▼ | mode | knob page of the target (Shift: every column's page) | menu: previous / next item |
| Track ◀ ▶ | - | target to the previous / next column | menu: up a level / into the item |
| Mute/Select (held) + column button 1 | Select mode: target that column (Edit). Mute mode: mute / unmute it | same; Select moves the target | - |
| Solo/Arm (held) + column button 1 | Arm mode: arm that column for a swap (Browse). Solo mode: solo / unsolo it | same; Arm leaves Edit and arms | - |
| Shift + Mute/Select | Select <-> Mute | Select <-> Mute | - |
| Shift + Solo/Arm | Arm <-> Solo | Arm <-> Solo | - |
| Column button 1 | Pattern | Pattern | the armed column's: **confirm** (green pulse; swap at the next bar) |
| Column button 2 | add-on | add-on | the armed column's: **cancel** (red pulse) |
| Small button (CC 104) | Macro context (tempo from phase 3, macros from phase 4); does nothing until then | | |
| Play, Record | transport (phase 1) | | |

Leaving a context (user, 2026-11-29): the column being edited or swapped **pulses** (its top button) for as long as the
context lasts. Edit ends when that pulsing button is pressed again. Browse ends on confirm (button 1, green pulse) or
cancel (button 2, red pulse). There is no timeout.

Targeting options (Q1): **T1** touch a column's knob (the LC can send touch events, ch 7 CC 71; whether its knobs
report touch is not measured: **spike**); **T2** Mute/Select + column button 1, only while Mute/Select is in Select
mode (decided as the way in; always works); **T3** hold a column's button 1 (conflicts with Pattern); **T4** Shift +
column button 1. T1 stays a possible addition after the spike.

## Functional Requirements

### Knob pages
- FR1 **Up to three pages per stem** in this version; page 1 is today's three knobs (Brightness, Space, row 3), so
  takes, scripts and `@ctl` of page 1 do not change. A page holds a **group**: 1-3 knobs that belong together
  (fewer than three when a fourth knob would not belong; an unused knob is dark and does nothing).
- FR2 **Consistency** (Q6), options:
  - **C1 full freedom:** every stem defines its own pages. Most musical, no consistency, a player must read every
    screen.
  - **C2 same pages for every stem:** page 2 always Filter, page 3 always Shape. Fully predictable; many stems have
    nothing meaningful for some slots.
  - **C3 per role:** every kick has the same pages, every pad has the same. Predictable inside a role; role templates
    must be maintained.
  - **C4 a group library** (proposed): `sc/stems/knob-groups.json`, like `addons.json` for button 2 and next to
    `knobs.json`: named groups (Filter: cutoff, resonance, envelope; Drive; Envelope: attack, decay, release; Rhythm:
    swing, ghost notes, density; Strip: thin, pan, echo; …), each knob a template with a label, an about, a default
    and a parameter mapping resolved against the stem's sound. A stem picks groups for pages 2-3; a role suggests
    groups (the Stem Designer offers them first). Same group = same knob positions and names in every stem, so muscle
    memory carries across stems; `check-stems` refuses a group that is not in the library.
- FR3 **The Strip group** (thin, pan, echo send) works on every stem's mixer strip without sound parameters, so every
  stem has at least one page 2 from day one.
- FR4 **Page changes are instant and per column:** knob positions and LEDs of the page are sent to the LC (knob
  feedback, as on a mode switch); each knob continues from its value. Shift + Page in Edit pages every column at once
  (meaningful under C2-C4).
- FR5 **Ids:** page 1 keeps CC 13-36 / 61-84. Pages 2-3 get named ids per slot and knob (`1:3 p2 k1`), recorded in
  takes, sent by auto-perform script v2, checked by `check-perform`, shown and moved in the web view.

### Knob defaults
- FR6 **The rule changes:** a stem must sound good **at its knob defaults** (each knob's `default`, already in the
  stem format; missing = 0 = today), alone and in its track. "All knobs at 0 sound good" is dropped from `CLAUDE.md`,
  `docs/features/stems.md` and the Stem Designer's checks.
- FR7 **Load sets defaults:** every knob of every page starts at its default and the LCs are sent those positions.
- FR8 **Back to default:** one gesture resets the target's current page to its defaults at once (proposed: Shift +
  Page ▼ in Edit); a whole-track reset is out of scope (a macro in phase 4).
- FR9 **A track may override a stem's defaults** for its slots (Q7), so a stem fits its track without a new stem
  version. The `.track` file gets an optional `defaults` block keyed by slot and knob:
  `"defaults": { "1:3": { "brightness": 0.35, "p2.cutoff": 0.6 } }`.
  - A knob starts at the track's value, else the stem's default, else 0; knobs not listed keep the stem's default.
  - The stem file is not edited; the same stem in another track starts at its own default.
  - A swapped-in stem uses its own defaults (the override belonged to the old stem).
  - FR8's reset goes back to the track's value; the screen shows it as "track default".
  - Authored from the Stem Designer or Tracks lab ("use the current knobs as this track's start"), not by hand.
  - Built as a late step of the epic, so it can be dropped after the rehearsal.

### Stem menu (Browse)
- FR10 **Arm a column, browse, confirm:** the armed column's buttons flash; the screen shows the menu; confirm (button 1, green pulse)
  swaps at the next bar through the existing swap (`~ce.swapSlot`); cancel (button 2, red pulse) leaves everything as
  it was.
- FR11 **What is offered:** only stems that can take over the slot now (same strip shape, `~ce.swapProblem` is nil),
  of the mode's kind (Mode 1: foundation roles, Mode 2: colour roles; Q8) and in the track's harmony
  (`meta.harmony`). Phase 3 widens this to a set's pool and to stems that need a new strip.
- FR12 **The tree** (Q9: all three are built as switchable options and tried together), options:
  - **M1 role → sound → version** (proposed): three levels, ◀ ▶ moves between levels, ▲ ▼ through a level; inside a
    level the items closest to the current stem come first (energy, tags, genre).
  - **M2 one ranked list:** "stems like this one", ▲ ▼ only. Fastest when the right stem is near; lost when it is not.
  - **M3 facets:** ◀ ▶ picks a facet (role, energy, genre, tag), ▲ ▼ its value, the list narrows. Most powerful,
    most presses.
- FR13 **The screen** shows three lines: the path (`bass › bassFM`), the item (name or label), and its meta (energy,
  key, version). Whether the 128 × 64 bitmap gives a better list is tried in the stem-menu spike.
- FR14 **Undo:** button 2 is Cancel in Browse, so undo moves into the menu: the first item of the menu is the stem
  that was playing before the last swap (A / B); confirming it swaps back at the next bar. No pre-listening: one audio
  output on the Mac; the undo is the safety.
- FR15 **Preload:** a stem's sounds and samples load when the menu rests on it (not when it is confirmed), so the
  swap lands on the bar.

### Mute and Solo
- FR16 **Button modes, not views:** while Mute/Select is in Mute mode, Mute/Select + a column's button 1 mutes /
  unmutes that column; while Solo/Arm is in Solo mode, Solo/Arm + a column's button 1 solos / unsolos it. Pattern,
  button 2 and column 8 keep their jobs. Shift + the button switches its mode (Select <-> Mute, Arm <-> Solo).
- FR17 **On the next bar** (user: good for now, may change later); the column's button flashes until then; a second
  press before the bar cancels. The timing is one setting, so "at once" can be tried without a rebuild.
- FR18 After the fader: the fader keeps its value and pickup. Solo: every column not soloed is silent; the Launchkey
  is not affected. A muted column keeps running (it comes back in phase). A load clears mutes, solos and button modes.

### Colours
- FR19 **Buttons** (proposed, settled enough to build): top button hue = the column's role group (about six groups),
  brightness = level as today, dark when silent; any press waiting for the bar flashes (ch 2, measured); the two
  mode buttons show their mode by colour (Select = one colour, Mute = red; Arm = one colour, Solo = yellow; exact hues
  tried on the device), muted columns show red and soloed columns yellow; the column being edited or swapped pulses
  (Edit: its colour; Browse: button 1 green, button 2 red).
- FR20 **Knob LEDs: chosen by trying** (spike, Q10). Approaches to build as switchable prototypes on 018:
  - **K1 function:** hue = what the knob does (a group's colour: filter, space, drive, envelope, rhythm, pitch);
    brightness = value. Reads "what is this knob", not "where is it".
  - **K2 distance from default:** at default = one neutral colour; turned left of it = one hue, right = another,
    brighter the further away. Reads "what have I changed, and how much", helps to return home.
  - **K3 page:** hue = the page (1 / 2 / 3), brightness = value. Reads "which page is this column on".
  - **K4 today:** one colour per row, brightness = value (phase 1).
  - **K5 mixed:** hue from K1 or K3, a pulse when the knob sits exactly on its default (K2 in one bit).
  A knob LED has one colour; the choice is what that colour carries. Built behind one setting so the rehearsal can
  flip between them; the one kept becomes the default, the others are removed.
- FR21 One table of colour meanings in `docs/features/controllers.md`; the player's Live view uses the same hues.

### Players and recording
- FR22 Two LCs: each has its own context, target and button modes; one armed swap per slot (the last arm wins, the other LC's
  screen says so); mutes and solos are shared.
- FR23 Takes record page moves, defaults resets, mutes, solos and swaps (the stem's ref); a replay plays them back.
- FR24 Hand-written `.scd` tracks: the new buttons do nothing; the status box says "stem tracks only" once.

## Non-Functional Requirements
- A player who never leaves Play feels no change, except knobs starting at their defaults.
- A context or page change repaints one LC in under one beat at 140 BPM (the phase 1 coalescing applies).
- Mute, solo and the Strip group make no clicks (short ramps).
- English, short labels; one name per job (Select, Arm, Mute, Solo, Page; group names one word).
- Feature tests in `npm test` (loose): a page routes a knob and back, a default reset, a swap through the menu lands
  on the bar and undoes, a mute keeps the fader, ids replay.

## Success Criteria
- On 018 with both LCs, the maintainers page knobs, swap two stems from the menu and mute / solo, without the
  computer's screen; the knob colour approach is chosen in that rehearsal.
- Every library stem has page 1 and the Strip page; at least three stems of 018 have a library group on page 3.
- A take with pages, swaps, mutes and solos replays bar by bar (`node trajectory/check-replay.mjs`).
- `npm test`, `npm run verify-sc`, `npm run check-stems`, `npm run path-lint` clean.

## Open Questions
- **Q1 Targeting** (decided 2026-11-29): T2, only while Mute/Select is in Select mode; Shift + Mute/Select switches
  Select <-> Mute, Shift + Solo/Arm switches Arm <-> Solo; the buttons' colours show the mode. T1 (touch) remains a
  spike for later. The held button + column button 1 does the job of the current mode (confirmed
  2026-11-29).
- **Q2 Mode switch** (decided 2026-11-29): Page ▲ / ▼ in Play step through the modes only; Macro is not reached by
  Page.
- **Q3 Mute / Solo timing** (decided for now, 2026-11-29): next bar; one setting, to be revisited.
- **Q4 Where Mute and Solo live** (answered by Q1): in the first draft Mute and Solo were *views* switched on with
  Shift; now they are the second mode of the same two buttons, switched with Shift, so the question is dropped.
- **Q5 Leaving Edit and Browse** (decided 2026-11-29): the edited or swapped column pulses; pressing its button again
  ends Edit; Browse ends with confirm (button 1, green pulse) or cancel (button 2, red pulse). No timeout.
- **Q6 Consistency of pages** (decided 2026-11-29): C4, a group library with role suggestions.
- **Q7 Track overrides of defaults** (FR9, decided 2026-11-29): yes, in the shape of FR9. A stem carries one default per
  knob (say `bassFM`'s filter at 0.5); a track may want it darker (0.3) without touching the stem, which other tracks
  also use. **Yes:** a `defaults` block in the `.track` file; cost: a default lives in two places, so one stem can
  start differently in two tracks. **No:** a default belongs to the stem only; a different start means a new stem
  version; cost: many near-duplicate stems.
- **Q8 Mode kinds** (decided 2026-11-29): kick, perc, hats, clap, sub, bass = foundation (Mode 1); keys,
  chords, pad, lead, texture, fx = colour (Mode 2). No override per stem, by a player or a set, for now; a stem's kind is fixed by its role.
- **Q9 Menu tree** (open, tried while building): M1-M3 are all built as switchable options and tried together on the
  device; whether the choice stays a setting for the player is decided after trying.
- **Q10 Knob colours** (open, tried while building): K1-K5 are built behind one setting and tried together; whether
  the choice stays a setting is decided after trying.
- **Q11 Launchkey** (decided 2026-11-29): stays out of this PRD; its own PRD follows after phase 3 as a follow-up effort.
- **Q12 Into Macro** (decided 2026-11-29): the small button; no separate set context (tempo and back to start are on
  the Macro page).

## Out of Scope
- Pools, start configurations, stems that need a new strip, tempo and back to start on the Macro page (phase 3, `set-mode`).
- Macros, drops on one press, tempo glides (phase 4, `automations`; epic `drop-buildup` folds in there).
- The Launchkey in DAW mode; a page system for the faders; more than three pages.
- The custom-mode fallback (deprecated: it sees page 1 only).

## Dependencies
- Phase 1 (`sc/lib/lcxl3-daw.scd`, decisions in `docs/reference/lcxl3-daw-mode.md`).
- The stem format, `knobs.json`, `addons.json`, `check-stems`, the Stem Designer (`docs/features/stems.md`).
- `~ce.swapSlot` / `~ce.swapProblem` (`sc/lib/stemtrack.scd`), the stem index (`tools/stems/stem-index.mjs`).
- Takes, auto-perform and `check-perform` (`tools/trajectory/`).
- Device time with both LCs for the spikes and the rehearsal.
- Epic `multi-column-stems` (`span: 2`): a spanned stem pages, mutes and swaps as a pair.
- PRD `alt-rebuild` (track 018-alt) plans its own jobs for Page and Track (Scale, Tonic) and possibly its own custom
  mode; a track with its own surface keeps it, and the phase 1 auto-return must allow that custom mode (to settle
  with that PRD).
