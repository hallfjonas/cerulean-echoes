---
name: automations-lab
status: backlog
created: 2026-12-01T15:00:00Z
updated: 2026-12-01T15:00:00Z
progress: 0%
prd: .claude/prds/automations.md
github: (not synced; issue sync is off, see CONTRIBUTING.md)
---

# Epic: automations-lab

## Overview
Epic 5 of 5 of the automations PRD. Write and try bindings, macros and rules in the player (Labs → Macros) instead of
by hand in JSON, and a skill that writes them from a description.

## Done when
A binding, a macro and a rule are written, tried from a bar at different lengths and intensities, and saved in the lab.

## Architecture Decisions
- The lane editor of the Tracks lab (`docs/features/tracks-lab.md`) is the starting point.
- Pick a track or set to try against; Save and Save as never overwrite.
- A `/macro` skill, or `/auto-perform` extended (Q4); live recording of a macro stays a later option (Q5).

## Task Breakdown Preview
1. Macro lab page: target picker, timeline lanes, parameters, play from a bar.
2. Bindings and rules in the lab; Save / Save as.
3. The skill and its checks.

## Dependencies
- Bindings and macros (built, `docs/features/bindings.md`, `docs/features/macros.md`) and epic `automations-rules` (the formats used by hand first).

## Success Criteria (Technical)
- `npm test` covers the lab's save and load; `npm run path-lint` clean.

## Decides
Q4, Q5 (see the PRD, Open Questions).
