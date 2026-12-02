---
name: automations-macros
status: backlog
created: 2026-12-01T15:00:00Z
updated: 2026-12-01T15:00:00Z
progress: 0%
prd: .claude/prds/automations.md
github: (not synced; issue sync is off, see CONTRIBUTING.md)
---

# Epic: automations-macros

## Overview
Epic 2 of 5 of the automations PRD. A macro is a recipe: a timed bundle of bindings and discrete actions (press, mute,
solo, Break, reset, macro start) with a `length` and an `intensity`. This epic adds the macro format and runner on top
of the bindings, and the first library from the `drop-buildup` epic's recipes, so a drop or build-up is one press.

## Done when
Three kinds of drops and two build-ups, each at two lengths and two intensities, play from a macro bank (Page ▲ / ▼)
on one LC; a hand on a knob takes it back.

## Architecture Decisions
- `sc/macros/<name>.macro` (JSON, schema `sc/macros/macro.schema.json`); a `bind` entry, the move short form and
  discrete actions share one timeline in bars.
- Targets by role (`all drums`, `the pad`) resolved at start, so one macro works in every track (Q1).
- End modes `stay`, `return`, `chain`; a press stops a macro and releases its bindings (Q3).
- Several macros at once: `add` bindings sum, a second `write` on a target replaces the first.

## Task Breakdown Preview
1. Macro format, schema and runner on the binding runner; parameters `length` and `intensity`.
2. Discrete actions, targets by role, the end modes, stop.
3. Macro banks: Page ▲ / ▼ step the column buttons Pattern → bank 1 → … (wrapping); each of the 16 buttons fires
   one macro, again stops it; Mode 1 / 2 moves to Track ◀ ▶ on hand-written tracks (Q2, FR19).
4. First library: fades, build-ups, drops, entrances, pattern cycle, reset, LFO presets.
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
