---
name: scenes
description: Store the whole texture of a stem track (which stems play, patterns, knobs, levels, the global column) as a scene and recall it on one press at the phrase - written ahead in the track file or captured live on a scene bank of the LC
status: backlog
created: 2026-12-03T09:00:00Z
---

# PRD: scenes

The next rung after macros. A macro is a verb: it moves the track from wherever it is. A scene is a noun: a stored
texture the track goes back to. The second drop sounds like the first because both are the same scene.

Builds on the macro banks (`automations-macros`, #184, tuned in #185), mute / solo and knob pages
(`lc-extended-controls`, #159) and knob defaults. Basis: the live-set gap analysis
(`docs/research/live-set-gap-analysis-v2-technical.md`, rung R6), where scenes are the missing middle rung between
one-press moves and songs.

## Decided (user, 2026-12-03)

- **D1 Both ways in:** scenes are written ahead in the track file and can be captured live on the LC.
- **D2 A scene bank page:** scenes are a layer of the column buttons, like the macro banks: Page ▲ / ▼ step
  Pattern → macro bank 1 → scenes → Pattern. Each of the 16 buttons is a scene slot.
- **D3 Levels with pickup:** a recall sets which stems play and their levels; a fader takes over again only when it
  meets the stored value (pickup, as today).
- **D4 Plan first:** this PRD, then an epic.

## Executive Summary

A performer of a stem track can press one button and get "the intro", "the groove" or "the drop" back, exactly as it
was: the same stems in, the same patterns, the same knob positions, on the next phrase line. Scenes come from two
places: the track's author writes a few into the `.track` file, and the performer stores the texture that plays now
into a free slot with a long press. A macro can recall a scene as one of its steps, so a Build-up can land in the drop
scene instead of only snapping back.

Stem tracks only; hand-written `.scd` tracks have no banks and keep today's behaviour. Pilot: 018-acid-tech-house.

## Problem Statement

- Macros are relative. Build-up rises from where the knobs are and returns there; nothing knows what "the drop"
  sounded like. A second drop after a long breakdown has to be rebuilt by hand, column by column, and rarely matches.
- The only stored states today are the knob defaults (Reset) and "Save as with knobs", which writes a new track file
  and cannot be recalled while playing.
- The pros' biggest single button is often a stored state: Ben Böhmer's drop is a scene launch
  (`docs/research/live-performers-technical.md`, section 4). The composition research names per-section snapshots as
  the state memory a live instrument needs (`docs/research/composition-theory-technical.md`, 10.3).

## What a scene holds

| Part | Per | Stored | Notes |
|---|---|---|---|
| In / out | slot (`1:1` … `2:7`) | playing or muted | a recall sets, never toggles; solo is not stored (a soloed texture is stored as mutes) |
| Pattern | slot | the pattern index | switches at the recall's line, like a press |
| Knobs | slot, every knob page | each knob's value | a knob the slot's current stem does not have is skipped |
| Level | slot | the fader value | with pickup (D3) |
| Global | column 8 | Fog, Thin, Tension, Master | Chapter and Break are not stored (Q4) |

Not stored: which stem plays in a slot (Q5), running bindings and macros, tempo, Break, solos.

A **written** scene may be partial: it names only what it sets (`"drop": { "in": "all", "fog": 0 }`), and everything
else stays as it is. A **captured** scene is always complete.

## Functional Requirements

### Recall
- FR1 Pressing a scene's button recalls it at the next phrase line (4 bars, the macros' phrase); the button flashes
  until then. A second press before the line cancels. The quantize is one setting per track (`sceneQuantize`, bars,
  default 4), so "next bar" can be tried without a rebuild.
- FR2 At the line every stored part is set at once: mutes and patterns as presses on that bar, knobs and global
  values as values. An optional `morph` (bars, default 0) glides knobs and levels there instead, as a Fade binding
  (`docs/features/bindings.md`); in / out and patterns still switch on the line.
- FR3 A recall releases the bindings and macros that move a control the scene sets; others keep running. A hand on a
  control after the recall takes it back, as today.
- FR4 Levels: the engine takes the stored level; a physical fader picks up when it meets it (D3). While a fader has
  not picked up, the screen shows the stored level when the fader moves, so the hand can find it.
- FR5 The scene that was recalled last is the **current** scene: its button is lit full, the others dim; the screen
  names it. Any hand move after the recall marks it as changed (its button breathes).

### Capture (D1)
- FR6 In the scene bank, a **long press** (0.6 s, Q1) on a button stores the texture that plays now into that slot;
  the button flashes white twice. A short press recalls.
- FR7 Capturing into a slot that holds a written scene replaces it for this session only; the track file never
  changes. "Reset slot" (Shift + long press) brings the written scene back.
- FR8 Captured scenes live until the next load. On the Live page, **Save as** writes the captured scenes into the new
  track file together with the stems (non-destructive, as "Save as with knobs").

### The scene bank (D2)
- FR9 Page ▲ / ▼ in Play step Pattern → macro bank(s) → scenes → Pattern (`surfLayer` in
  `sc/lib/lcxl3-surface.scd`). The screen says "scenes".
- FR10 Slots 1-8 are the top buttons, 9-16 the bottom ones; written scenes fill slots in file order. An empty slot is
  off; a written scene shows in its colour (`colour` field, else white), a captured one in white.
- FR11 Track ◀ ▶ still switch Mode 1 / 2 and Shift + button 1 / 2 of columns 1-7 keep their jobs, as in a macro bank.
  A scene acts on both modes at once: one press sets all 14 slots.
- FR12 The player's Live view shows the scene bank when an LC is on it; a click recalls, a long click captures.

### Written scenes (D1)
- FR13 A `.track` file may hold `scenes`: a list of up to 16 `{ name, colour?, morph?, set }`. `set` takes `in` (a
  list of slots or roles, or `all`; the rest go out), `out`, `patterns` (`{ slot: index }`), `knobs`
  (`{ "<slot or role> k1": value }`, the binding target words of `docs/features/macros.md`), `levels`, and `fog`,
  `thin`, `tension`, `master`. Roles work as in macros, so a scene can say `"in": ["low", "drums"]`.
- FR14 `sc/stems/track.schema.json` and `npm run check-stems` check scenes: names 1-14 characters, known slots and
  roles, values in range.

### Macros, scripts and takes
- FR15 A macro step `{ "at": 8, "scene": "drop" }` recalls a scene by name (written or captured; skipped if the track
  has none of that name). A Build-up can end in `{ "at": 8, "scene": "drop" }`.
- FR16 Auto-perform: `{ "bar": 32, "scene": "drop" }` recalls; `{ "bar": 16, "capture": "groove" }` stores the
  texture at that bar under a name. `check-perform` checks both.
- FR17 Takes record recalls and captures as these steps, with the captured content, so a replay recalls the same
  texture.
- FR18 Events go to the player's event log as `scene` (capture, recall, cancel).

## Non-Functional Requirements

- A recall with 14 slots costs no more language time than a Reset (measure on 018 at its tempo).
- No clicks: levels change with the strip's own short ramp.
- Works without an LC and in an offline render (scenes run in SC, not in the player).
- Two LCs: each has its own layer; scenes are shared; the last press wins.

## Success Criteria

- On 018: capture "groove", play a Breakdown macro and a few knob moves, recall "groove": the texture matches by ear
  and every stored value matches in the engine state.
- A written "drop" scene in 018 and a Build-up variant that ends in it: the second drop of a run-through sounds like
  the first.
- `npm test` covers capture, recall, cancel, partial written scenes, the macro step and the script steps (feature
  checks, no sound measuring).
- One rehearsal on the device: the performer finds scenes without the screen and does not lose a fader to pickup.

## Open Questions

1. **Capture gesture:** long press (0.6 s) on the scene button, or hold Mute/Select + press (free in bank layers)?
   A long press delays nothing, because a recall waits for the phrase anyway.
2. **Quantize:** phrase (4 bars) by default, or the next bar like most macros?
3. **Morph:** keep `morph` in v1, or recall always on the line?
4. **Chapter:** should a scene store the chapter (harmony)? It changes chords, which a performer may not expect from
   a texture recall. Proposed: no, a written scene may name it explicitly.
5. **Stems:** should a scene store which stem plays in a slot (so a recall undoes a swap)? Proposed: not in v1.
6. **Number of banks:** one scene bank of 16, or as many as a track writes?

## Out of Scope

- Song changes, another key or chord plan (set mode decision D3, #157).
- Crash recovery. A captured scene is a full snapshot of the texture, so the recovery epic can reuse the format.
- Scenes on the Launchkey pads.
- Hand-written `.scd` tracks.

## Dependencies

- `automations-macros` (#184, #185): bank layers on the LC, the macro runner, role targets. Must land first.
- `lc-extended-controls` (#159, in `plan/lc-extended-controls`): mute, knob pages, defaults.
- `automations-bindings` (#168): Fades for `morph`, releasing bindings on recall.
