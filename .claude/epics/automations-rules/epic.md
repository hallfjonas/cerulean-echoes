---
name: automations-rules
status: in-progress
created: 2026-12-01T15:00:00Z
updated: 2026-12-04T16:00:00Z
progress: 0%
prd: .claude/prds/automations.md
github: (not synced; issue sync is off, see CONTRIBUTING.md)
---

# Epic: automations-rules

## Status
Started 2026-12-04, folded into the automations work stream (tasks 001-006). Tasks 001, 002, 004 do not wait for
the LC epic; 003 builds on its screen lines; 006 waits for set mode phase 3.

## Overview
Epic 4 of 5 of the automations PRD. Event rules: `on <event> → <binding, move or macro>`, owned by the part that
listens. "When a drop happens, Fog goes to 0." "When the kick goes out, the hats step."

## Done when
A drop sets Fog to 0 by a rule, and muting the kick steps the hats, with no hand on either control.

## Architecture Decisions
- Events land at a bar line (`macro-start`, `macro-end`, `drop`, `pattern`, `chapter`, `mute`, `solo`, `swap`,
  `every n bars`); the rule's action starts on the same bar line, or `after: n`.
- A rule fires at most once per bar and cannot fire itself in that bar; this cuts loops. Rules never move a control a
  hand is moving.
- Rules live in macro files, track files and set files (Q7); a handful per set so the LC can show them (Q9).
- Control as a source (Follow) and value triggers share the machinery that watches controls (Q8).

## Tasks
| # | Task | Status | Depends on |
|---|---|---|---|
| [001](001.md) | Event bus, once per bar, loop cut | built | - |
| [002](002.md) | Rule format and loading (decides Q7, Q9) | open | 001 |
| [003](003.md) | Rules and firings on the LC and the Live page | open | 002, `automations-lc` 001 |
| [004](004.md) | Control as a source (Follow) and value triggers (decides Q8) | open | 001 |
| [005](005.md) | Rule checks, tests and takes that record firings | open | 002, 003 |
| [006](006.md) | Swap sequence and tempo glide | blocked | 002, set mode phase 3 |

## Dependencies
- Bindings and macros (built); epic `automations-lc`.

## Success Criteria (Technical)
- `npm test` covers: a rule fires once per bar, a loop is cut, a replayed take with rules.

## Decides
Q7, Q8, Q9 (see the PRD, Open Questions).
