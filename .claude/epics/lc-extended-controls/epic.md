---
name: lc-extended-controls
status: in-progress
created: 2026-11-29T12:45:00Z
updated: 2026-11-29T16:40:00Z
progress: 90%
prd: .claude/prds/lc-extended-controls.md
github: (not synced; issue sync is off, see CONTRIBUTING.md)
---

# Epic: lc-extended-controls

## Overview
Phase 2 of set mode. It turns the LC XL 3 in DAW mode into one instrument for stem tracks:
- target a column and page its knobs through up to three groups;
- arm a column and swap its stem from a menu;
- mute and solo on the bar;
- colours that can be read without a screen;
- stems that sound good at their own knob defaults, which a track may override.

Hand-written `.scd` tracks keep today's behaviour. The pilot is 018-acid-tech-house with both LCs.

## Architecture Decisions
- **Surface state per LC, values shared.** Each LC keeps its own context (Play / Edit / Browse), target, armed column
  and button modes in its `~ce.lcDaw[uid]` entry. Mutes, solos, knob values, pages and swaps live on the track and
  are shared; the last move wins, as today.
- **A surface layer beside the driver.** A new `sc/lib/lcxl3-surface.scd` holds the contexts, button modes and
  pulses. `lcxl3-daw.scd` keeps the device I/O: CCs in, LEDs, screen, sysex. It hands the buttons in
  `~ce.dawButtons` (65 Solo/Arm, 66 Mute/Select, 102 / 103 Track, 106 / 107 Page, 104 small) to the surface layer
  instead of `uiPress` alone. In Play, Page ▲ / ▼ keep their phase 1 job (mode).
- **Button modes, not views.** Mute/Select is in Select or Mute mode and Solo/Arm is in Arm or Solo mode; Shift + the
  button toggles the mode. A held button + a column's button 1 does the job of its current mode. Its LED colour shows
  the mode. Start state on load: Select and Arm.
- **Leaving a context.** The edited or armed column's top button pulses. Pressing it again ends Edit. Browse ends with
  button 1 (confirm, green pulse) or button 2 (cancel, red pulse). There is no timeout.
- **Knob pages = groups from a library.** `sc/stems/knob-groups.json` holds named groups of 1-3 knob templates,
  each with a label, an about, a default and a parameter mapping. A stem's `pages` names groups for pages 2-3; page 1
  stays its three `controls` knobs, so the CCs, takes and `@ctl` of page 1 do not change. The Strip group (thin, pan,
  echo send) works on any stem's mixer strip.
- **Page knobs are not CCs.** A page 2-3 knob is a control bus per slot and knob, id `<slot> p<page> k<knob>` (for
  example `1:3 p2 k1`). The LC's physical knob CC is routed to the bus of the target's current page. Takes,
  auto-perform script v2, `check-perform` and the web view address it by id.
- **Defaults.** The value a knob starts at is: the track's `defaults[slot][knob]` (FR9), else the stem's `default`,
  else 0. One function resolves it; load, reset and the screen ("track default") use it.
- **Mute / solo on the strip,** gain-ramped, scheduled on the next bar through the same clock as Pattern. The timing
  is one setting (`~ce.muteTiming`: `\bar`, later `\now`).
- **Stem menu from the stem index.** `tools/stems/stem-index.mjs` gives SC the candidates. SC filters them with
  `~ce.swapProblem`, the mode kind (fixed by role: kick, perc, hats, clap, sub, bass = Mode 1; the rest = Mode 2) and
  `meta.harmony`. Trees M1-M3 are switchable behind one setting (`~ce.menuTree`). The swap itself is
  `~ce.swapSlot`. Undo is the menu's first item, the stem that played before the last swap.
- **Colours behind settings while trying.** The knob colour approaches K1-K5 sit behind `~ce.knobColours`. The menu
  tree and the knob colours are tried together on the device. Whether either stays a setting for the player is
  decided after the rehearsal; options that lose are removed.

## Technical Approach

### SC (`sc/lib/`)
- `lcxl3-surface.scd` (new): contexts, button modes, held combos, target and arm, pulses, screen line 1 = context.
- `lcxl3-daw.scd`: route buttons to the surface; page-aware knob routing and feedback; LED channels for flash and
  pulse (measured in 001).
- `stemtrack.scd`: knob pages and buses per slot, defaults resolution (incl. track overrides), reset, mute / solo
  on the strip, menu candidates, preload on browse, undo memory per slot.
- `stems.scd` / `stemkit.scd`: a stem's page groups resolved against its sound; the Strip group on the mixer strip.

### Stem library and tools
- `sc/stems/knob-groups.json` (new), `stem.schema.json` (`pages`), `track.schema.json` (`defaults`).
- `tools/stems/check-stems.mjs` (groups exist, pages ≤ 3, knobs ≤ 3 per page), `stem-tags.mjs` (`@ctl` for page
  knobs), `stem-index.mjs` (what the menu needs: role, energy, tags, genre, key, version).
- The Stem Designer offers a role's groups first; it checks "sounds good at defaults", not "at 0".

### Player (`tools/trajectory/`)
- Takes, auto-perform (`sc-auto.mjs`, script v2), `check-perform`, `check-replay`: page knob ids, resets, mutes,
  solos, swaps (by stem ref).
- Live view: the page a column is on, mutes / solos, the hues from FR19 / FR21.

### Docs
- `docs/features/controllers.md`: the surface, button jobs, one colour table.
- `docs/features/stems.md`: pages, the group library, defaults and track overrides.
- `docs/reference/lcxl3-daw-mode.md`: device facts from the spike.
- `CLAUDE.md`: "all knobs at 0 must sound good" becomes "every stem sounds good at its knob defaults".

## Implementation Strategy
1. Start with the device spike (001). Everything that drives LEDs or reads touch waits for its measurements.
2. The surface (002) is the spine; mute / solo (003), pages (006) and the menu (008) hang off it.
3. Defaults (004) and the group library (005) do not need the surface, so they can run beside 002.
4. Then ids and replay (007), colours (009) and track overrides (010).
5. Last, the pilot and rehearsal on 018 (011).

Branches are `epic/lc-extended-controls-<nnn>` off a fresh `origin/main`, one PR per task. Before each task, check
`gh pr list` for work on `sc/lib/lcxl3-daw.scd`, `stemtrack.scd` and the stem schema.

Risks:
- **Repaint speed:** a page or context change repaints a whole LC. Phase 1's coalescing must keep it under a beat at
  140 BPM with two LCs.
- **Feedback loops:** page knob feedback must not echo back as a move (the `lcRaw` guard extends to page buses).
- **Pickup:** the faders keep their pickup through mutes and solos. Knobs move to their new page's positions
  through feedback, with no pickup.
- **Swap timing:** preload on browse must not stall the audio thread. If it does, 008 holds the preload until the menu
  rests for a moment.
- **Test reach:** device-only behaviour (LED pulses, touch) cannot run in CI. Feature tests check the state and the
  messages sent, not the device.

## Task Breakdown Preview

| # | Task | Depends on | Parallel |
|---|---|---|---|
| 001 | Device spike: touch, flash / pulse channels, mode-button LEDs, screen lines and bitmap | - | yes |
| 002 | Surface layer: contexts, button modes, held combos, target / arm, pulses, screen line 1 | 001 | no |
| 003 | Mute and Solo on the bar | 002 | with 006, 008 |
| 004 | Knob defaults: the rule, load, reset gesture | - | with 001, 005 |
| 005 | Knob group library, `pages` in the stem format, checks, Strip group | - | with 001, 004 |
| 006 | Knob pages in the engine: routing, Page ▲ / ▼ in Edit, feedback, ids | 002, 004, 005 | with 003, 008 |
| 007 | Ids in takes, auto-perform, `check-perform`, replay, web view | 003, 006, 008 | no |
| 008 | Stem menu: candidates, trees M1-M3, screen, preload, confirm / cancel, undo | 002 | with 003, 006 |
| 009 | Colours: buttons (FR19), knob approaches K1-K5, colour table, Live view hues | 001, 003, 006 | no |
| 010 | Track default overrides (FR9) | 004, 006 | with 009 |
| 011 | Pilot and rehearsal on 018; choose M and K; remove the losers; docs | all | no |

## Dependencies
- Phase 1 (`sc/lib/lcxl3-daw.scd`, `docs/reference/lcxl3-daw-mode.md`).
- `~ce.swapSlot` / `~ce.swapProblem`, `tools/stems/stem-index.mjs`, the Stem Designer.
- Device time with both LCs for 001 and 011.
- Epic `multi-column-stems`: a spanned stem pages, mutes and swaps as a pair. If it lands first, 006 and 008 handle
  pairs. If it lands later, that epic adds them.
- PRD `alt-rebuild`: a track with its own surface keeps it; 002 lets a track opt out of the surface layer.

## Success Criteria (Technical)
- On 018 with both LCs, without the computer's screen: page knobs, swap two stems from the menu and back, mute and
  solo on the bar.
- Every library stem has page 1 and the Strip page. At least three 018 stems have a library group on page 3.
- A take with pages, resets, swaps, mutes and solos replays bar by bar (`node trajectory/check-replay.mjs`).
- A player who stays in Play notices no change, apart from knobs starting at their defaults.
- `npm test`, `npm run verify-sc`, `npm run check-stems` and `npm run path-lint` are clean.

## Estimated Effort
Eleven short branches. The larger ones are 002, 006 and 008; 001 and 011 need device time.
