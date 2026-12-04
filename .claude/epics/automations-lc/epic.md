---
name: automations-lc
status: backlog
created: 2026-12-01T15:00:00Z
updated: 2026-12-04T12:00:00Z
progress: 0%
prd: .claude/prds/automations.md
github: (not synced; issue sync is off, see CONTRIBUTING.md)
---

# Epic: automations-lc

## Status
Not started. The macros epic built the page layer (three pages, a bank per mode, intent colours, the running macro's
colour and pulse, the page and mode on the screen). What is left: `length` and `intensity` on the knobs, a bar counter
on the screen, the running-bindings list with release as the real page behind the small button (replacing the
prototype), and the user docs in `docs/features/live-mode.md`.

## Overview
Epic 3 of 5 of the automations PRD. Completes the macro pages (Page ▲ / ▼: `length` and `intensity` on
the knobs, colours, pulses and the three-line screen) and replaces the prototype binding page behind the small
button with the real one: the list of running bindings with release.

## Done when
The drop and build-up success criteria pass from the macro banks on one LC, and a running LFO can be seen and released
from the LC.

## Architecture Decisions
- Built from the prototype binding page (`sc/lib/lcxl3-bind.scd`): kept where it worked, redesigned where it did not.
- Pulses for running macros and modulated controls; the screen shows a macro's bar ("drop 5 / 8") in the phase 2
  three-line style. Decides Q11 on the LC side.
- Phase 3 adds tempo, glide and back to start to a macro bank; whichever epic lands second adapts to the first.

## Task Breakdown Preview
1. Variant knobs (`length`, `intensity`) and the bar counter on the screen; the macros on the 16 buttons already exist.
2. Running-bindings list with release; pulses and LEDs.
3. User docs: a macro and binding section in `docs/features/live-mode.md`, a picture of each kind.

## Dependencies
- Bindings and macros (built, #168, #184-#189); phase 2 surface model.

## Success Criteria (Technical)
- Every control on the page has a short English label; `npm run path-lint` clean.
- The page is rehearsed on the device with one LC.

## Decides
Q11 (LC side) (see the PRD, Open Questions).
