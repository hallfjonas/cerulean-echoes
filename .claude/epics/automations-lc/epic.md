---
name: automations-lc
status: backlog
created: 2026-12-01T15:00:00Z
updated: 2026-12-01T15:00:00Z
progress: 0%
prd: .claude/prds/automations.md
github: (not synced; issue sync is off, see CONTRIBUTING.md)
---

# Epic: automations-lc

## Overview
Epic 3 of 5 of the automations PRD. Replaces the epic 1 prototype page with the real macro page behind the small
button: macros on the column buttons, `length` and `intensity` on the knobs, the list of running bindings with release,
pulses and the three-line screen.

## Done when
The drop and build-up success criteria pass from the macro page on one LC, and a running LFO can be seen and released
from the LC.

## Architecture Decisions
- Built from the epic 1 prototype: kept where it worked, redesigned where it did not.
- Pulses for running macros and modulated controls; the screen shows a macro's bar ("drop 5 / 8") in the phase 2
  three-line style. Decides Q11 on the LC side.
- Phase 3 adds tempo, glide and back to start to the same page; whichever epic lands second adapts to the first.

## Task Breakdown Preview
1. Macro page layout: macros on the buttons, variant knobs, screen lines.
2. Running-bindings list with release; pulses and LEDs.
3. User docs: a macro and binding section in `docs/features/live-mode.md`, a picture of each kind.

## Dependencies
- Epics `automations-bindings` and `automations-macros`; phase 2 surface model.

## Success Criteria (Technical)
- Every control on the page has a short English label; `npm run path-lint` clean.
- The page is rehearsed on the device with one LC.

## Decides
Q11 (LC side) (see the PRD, Open Questions).
