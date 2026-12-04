---
name: automations-rules
status: backlog
created: 2026-12-01T15:00:00Z
updated: 2026-12-04T12:00:00Z
progress: 0%
prd: .claude/prds/automations.md
github: (not synced; issue sync is off, see CONTRIBUTING.md)
---

# Epic: automations-rules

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

## Task Breakdown Preview
1. Event bus on the runner; once-per-bar and loop cut.
2. Rule format and loading from macro, track and set files.
3. Rules and firings on the LC and the Live page.
4. Control as a source; value triggers if wanted.
5. Rule checks, tests and takes that record firings.
6. Swap sequence and tempo glide, when phase 3 has landed swap and tempo (moved from `automations-macros`).

## Dependencies
- Epics `automations-bindings`, `automations-macros`, `automations-lc`.

## Success Criteria (Technical)
- `npm test` covers: a rule fires once per bar, a loop is cut, a replayed take with rules.

## Decides
Q7, Q8, Q9 (see the PRD, Open Questions).
