---
name: automations-lc
status: in-progress
created: 2026-12-01T15:00:00Z
updated: 2026-12-04T15:00:00Z
progress: 0%
prd: .claude/prds/automations.md
github: (not synced; issue sync is off, see CONTRIBUTING.md)
---

# Epic: automations-lc

## Status
Started 2026-12-04 (tasks 001-004). The macros epic built the page layer (three pages, a bank per mode, intent colours, the running macro's
colour and pulse, the page and mode on the screen). What is left: `length` and `intensity` on the knobs, a bar counter
on the screen, the running-bindings list with release as the real page behind the small button (replacing the
prototype), and the user docs in `docs/features/live-mode.md`.

## Overview
Epic 3 of 5 of the automations PRD. Completes the macro pages (Page ▲ / ▼: `length` and `intensity` on
the knobs, colours, pulses and the three-line screen) and replaces the prototype binding page behind the small
button with the real one: the list of running bindings with release. Also adds the Swap button: a held macro-page button that opens the stem
menu on the knobs (task 004).

## Done when
The drop and build-up success criteria pass from the macro banks on one LC, and a running LFO can be seen and released
from the LC.

## Architecture Decisions
- Built from the prototype binding page (`sc/lib/lcxl3-bind.scd`): kept where it worked, redesigned where it did not.
- Pulses for running macros and modulated controls; the screen shows a macro's bar ("drop 5 / 8") in the phase 2
  three-line style. Decides Q11 on the LC side.
- Phase 3 adds tempo, glide and back to start to a macro bank; whichever epic lands second adapts to the first.

## Tasks
| # | Task | Status | Depends on |
|---|---|---|---|
| [001](001.md) | Variant knobs (`length`, `intensity`) and the bar counter | in progress | - |
| [002](002.md) | Binding page: running bindings and release, pulses | open | - |
| [003](003.md) | Docs and rehearsal on one LC | open | 001, 002, 004 |
| [004](004.md) | Quick swap: hold the Swap button, turn the stem knobs | in progress | - (edit after 001) |
| [005](005.md) | LFO button: hold it, set the LFO, move a control | in progress | - |

## Dependencies
- Bindings and macros (built, #168, #184-#189); phase 2 surface model.

## Success Criteria (Technical)
- Every control on the page has a short English label; `npm run path-lint` clean.
- The page is rehearsed on the device with one LC.

## Decides
Q11 (LC side) (see the PRD, Open Questions).
