# Deprecations

Every agent working in this repo reads this file before it builds a feature. When a new feature is developed, do not
support anything listed here: build the feature on the replacement, and do not add code, controls, tests or docs that
extend a deprecated feature. If a request can only be met on a deprecated feature, say so and ask before you go on.

Deprecated features keep working where they already work. Existing files are not removed by this list. Removal is a
separate decision, made with the user.

## Deprecated

| Feature | Replacement | Deprecated since |
|---|---|---|
| Strudel (strudel.cc tracks, boards, the Strudel-based player and tools) | SuperCollider, see [SC-MIGRATION.md](SC-MIGRATION.md) and [sc/README.md](sc/README.md) | 2026-11-21 |
| Launch Control XL 3 custom modes (`midi-layouts/lcxl3-mode1.syx` / `-mode2.syx`, driver `sc/lib/lcxl3-custom.scd`) | DAW mode, driver `sc/lib/lcxl3-daw.scd`, see [docs/reference/lcxl3-daw-mode.md](docs/reference/lcxl3-daw-mode.md) | 2026-11-29 |
| The names Jonas and Jojo for controllers, modes, columns, row keys and people | Mode 1 = foundation, Mode 2 = colour (row keys `foundation:<n>` / `colour:<n>`), "the maintainers" | 2026-11-29 |

## Strudel

- **Not supported for new features:** new Strudel tracks, boards or stems; new controls, layouts, auto-performances or
  visuals written in Strudel; new Strudel-only helpers or checks.
- **New features go to SuperCollider** (`sc/`). Plans and decisions for the move are in [SC-MIGRATION.md](SC-MIGRATION.md).
- **Still there:** the files Strudel made, kept as assets: the measured reverb impulse responses (`sc/samples/ir/`), the
  noise buffers and the gm soundfont zones (`sc/samples/`), and the generators `soundfont-extract.py` and
  `noise-buffers.py` in `tools/sc-port/`. Nothing in the player or the tools runs Strudel.
- **Removed on 2026-11-22** (decided with the user, sc-migration 010): every Strudel track (001/002, 007-010, 016; the live tracks live in
  `sc/tracks/`), set 011, the historic tracks 000-006, the
  Strudel checks (`verify`, `compare`, `audibility`, `measure`, `scenario`, `check-sounds`, the sound list) and the
  skills `/strudel-mix` and `/strudel-optimize`.
- **Removed on 2026-11-26** (decided with the user): the lab tutorials (`lab/tutorials/`), `snippets/`,
  `superdirt-setup/`, the `dual-lc` template and the layout hooks that checked `.strudel` files, the Strudel-only
  comparison tools in `tools/sc-port/`, and the skills `/lab-board` and `/lab-to-track`.
- **Removed on 2026-11-27** (decided with the user): the producer (Guitar Pro MIDI → Strudel track: `tools/producer/`,
  `npm run producer`, the skill `/producer`, the producer mode docs, the 012 and 013 fixtures), the player's Strudel
  engine (`engine-strudel.mjs`, `strudel-source.mjs`, `strudel-globals.mjs`, `banks.mjs`, `make-tapped.mjs` and the
  routes and page code that served them), `tools/strudel-sim/`, `tools/shared/` (`npm run shared`), the reverb
  measuring script `tools/sc-port/reverb-ir.mjs` and every npm package of `tools/` (`tools/` has none left, so the
  session-start install hook, the `npm ci` step in CI and the launcher's first-start install went too). Git history
  keeps them.

## Launch Control XL 3 custom modes

- **Fallback only:** the two custom modes and their driver keep working, so an LC that lands in a custom mode (a Mode
  press, DAW mode not available) still plays the track, and other programs can use the LC. Load them into the custom
  slots as before (`midi-layouts/devices.md`).
- **Not supported for new features:** new controls, layouts, LED or screen behaviour, or button jobs in the custom
  modes or in `lcxl3-custom.scd`; new `.syx` files.
- **New controller features go to DAW mode** (`sc/lib/lcxl3-daw.scd`): every button, LED and the screen reach the
  engine there. Approved by the user after the two-LC rehearsal (epic `lcxl3-daw-mode`, 2026-11-29).

## How to add an entry

Add one row to the table, with the replacement and the date. Then add a section below it with what is no longer
supported for new features. Remove an entry only when the user decides the feature is gone.
