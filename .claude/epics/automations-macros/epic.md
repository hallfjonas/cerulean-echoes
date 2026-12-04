---
name: automations-macros
status: completed
created: 2026-12-01T15:00:00Z
updated: 2026-12-04T12:00:00Z
progress: 100%
prd: .claude/prds/automations.md
github: (not synced; issue sync is off, see CONTRIBUTING.md)
---

# Epic: automations-macros

## Status
Done, merged in #184, #185 and #189. It grew past this plan: three pages of 16 moves per mode (94 macros), the Set /
Hit / Cut groups, intent colours, targets by vibe, and `docs/features/macros.md` with the macro manual. Left out and
moved: swap sequence and tempo glide go to `automations-rules` (they need phase 3); the `length` / `intensity` knobs
go to `automations-lc`. Bank 1 below is the first design; the pages are in `docs/features/macros.md`.

## Overview
Epic 2 of 5 of the automations PRD. A macro is a recipe: a timed bundle of bindings and discrete actions (press, mute,
solo, Break, reset, macro start) with a `length` and an `intensity`. This epic adds the macro format and runner on top
of the bindings, and the first library from the `drop-buildup` epic's recipes, so a drop or build-up is one press.

## Done when
The 16 different moves of bank 1 (below), each at two lengths and two intensities, play from the bank (Page ▲ / ▼)
on one LC; a hand on a knob takes it back.

## Architecture Decisions
- `sc/macros/<name>.macro` (JSON, checked by `npm run check-macros`); a `bind` entry, the move short form and
  discrete actions share one timeline in bars.
- Targets by role (`all drums`, `the pad`) resolved at start, so one macro works in every track (Q1).
- End modes `stay`, `return`, `chain`; a press stops a macro and releases its bindings (Q3).
- Several macros at once: `add` bindings sum, a second `write` on a target replaces the first.

## Bank 1 (approved 2026-12-02)
Every button a different kind of move (PRD FR19); variants come from `length` and `intensity` on the knobs. Colour by
kind. Tempo glide and swap sequence (phase 3) go to bank 2.

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| Top: big moves | Build-up | Drop | Breakdown | Kick out | Filter dive | Echo throw | Strip-down | Reset |
| Bottom: slow / running | Fade in | Fade out | Entrance | Pattern cycle | Wander | Swell | Pulse | Tension rise |

- **Build-up:** Fog, Thin, Tension and a snare roll rise to the next phrase. **Drop:** Break, silence, all back on the one.
- **Breakdown:** drums out, pad and Space up, back after N bars. **Kick out:** only the kick leaves, returns on a bar.
- **Filter dive:** every Brightness down and back up. **Echo throw:** a throw of Space / echo on all, cut at the bar.
- **Strip-down:** stems leave one by one. **Reset:** every column back to its defaults.
- **Fade in / out:** the master. **Entrance:** muted stems come in one by one. **Pattern cycle:** patterns step every
  N bars. **Wander:** seeded drift around every knob. **Swell:** a ramp LFO on Space. **Pulse:** a steps LFO on the
  Levels. **Tension rise:** Tension (Density) climbs slowly and stays.

## Task Breakdown Preview
1. Macro format, schema and runner on the binding runner; parameters `length` and `intensity`.
2. Discrete actions, targets by role, the end modes, stop.
3. Macro banks: Page ▲ / ▼ step the column buttons Pattern → bank 1 → … (wrapping); each of the 16 buttons fires
   one macro, again stops it; Mode 1 / 2 moves to Track ◀ ▶ on hand-written tracks (Q2, FR19).
4. First library: the 16 moves of bank 1.
5. Macro checks, headless test, takes record macro starts.
6. Swap sequence and tempo glide, when phase 3's tempo has landed.

## Dependencies
- Epic `automations-bindings`.
- Phase 2 for mute / solo and reset; phase 3 only for tempo glide and set-level macros.
- Epic `drop-buildup` (recipes); it is removed when the PRD is approved.

## Success Criteria (Technical)
- `npm test` covers: a macro ends on its values, a `return`, a chain, targets by role.
- Check-perform-style target check for macros; `npm run path-lint` clean.

## Decides
Q1, Q2, Q3 (see the PRD, Open Questions).
