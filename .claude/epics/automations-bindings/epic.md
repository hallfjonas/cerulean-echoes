---
name: automations-bindings
status: completed
created: 2026-12-01T15:00:00Z
updated: 2026-12-04T12:00:00Z
progress: 100%
prd: .claude/prds/automations.md
github: (not synced; issue sync is off, see CONTRIBUTING.md)
---

# Epic: automations-bindings

## Status
Done, merged in #168. User guide: `docs/features/bindings.md`. Q6, Q10, Q11 (engine side), Q12 and Q13 are
decided in the PRD. The LC page is the prototype this epic planned; epic 3 replaces it.

## Overview
Epic 1 of 5 of the automations PRD. A binding attaches a signal source to a control: a Fade (a ramp that moves the
control) or an LFO (a `sine`, `drift` or `steps` swing around the control's own value). This epic builds the runner,
the base / effective value model and an LC prototype page, so a player can latch a binding onto any stem control from
the controller.

## Done when (on one LC, a track playing)
1. Touching any control of phase 2 (a column's Level fader, a knob on any page, a column 8 control such as Fog) makes
   it the target; the screen names it.
2. The player picks Fade or LFO and sets its parameters with the knobs (Fade: `to`, `over`, `curve`; LFO: shape,
   `depth`, `rate`); the screen shows the values as they change.
3. One button confirms the binding, another cancels it.
4. The binding starts at the next bar and plays; a knob follows a Fade on the controller (a fader's physical position
   waits for pickup, Q6); an LFO's target LED pulses.
5. A hand on the control takes it back (Fade) or moves the base under the LFO; running bindings can be released from
   the same page.

## Architecture Decisions
- Base value and effective value per control from the start; `write` moves the base, `add` sums on top. Only `write`
  exists in the first milestone, so the LFO sources are added without reworking the runner.
- The runner lives in SC on the bar clock, not in Node, and renders offline.
- Q10 (language tick vs a server-side signal on a control bus) is decided by a measured spike before the LFO work.
- The LC page is a prototype, marked on the screen; epic 3 builds the real page from it.

## Task Breakdown Preview
1. Runner and `write` ramp: bar clock, base / effective values, binding format, grid, hands win, faders and pickup,
   last start wins, binding checks, headless test (Q6).
2. Standing bindings in a track or set file, an auto-perform step, takes record starts and stops (Q13).
3. LC prototype page, Fade first: target, kind, configure, confirm, release.
4. LFO: Q10 spike, `add` mode, `sine` / `drift` / `steps`, `ramp`-as-swell, cap on running bindings (Q12), pulse and the
   knob-shows-base rule (Q11), the LFO choice on the LC page, seeded-render test.

## Dependencies
- Phase 2 (`lc-extended-controls`): control ids of all pages, knob defaults, the surface model.
- Phase 3 is not needed. Tempo as a target waits for it.
- The bar clock and control buses in `sc/lib/controls.scd`; auto-perform script v2 and takes in `tools/trajectory/`.

## Success Criteria (Technical)
- `npm test` covers: a ramp ends on its value, hands win for `write`, an `add` binding follows a moved base, a seeded
  drift repeats in a render, the cap holds, a standing binding in a track file starts with the track, an auto-perform
  step starts a binding, a replayed take restarts its bindings.
- `npm run verify-sc` and `npm run path-lint` clean.
- The five "Done when" steps work on the device.

## Decides
Q6, Q10, Q11 (engine side), Q12, Q13 (see the PRD, Open Questions).
