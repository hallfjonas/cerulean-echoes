# Device definitions (`sc/devices/*.json`)

One plain JSON file per controller: what it has, where each control sits, which MIDI message each control sends, how
its lights and its screen are driven.

| File | Device | Driver |
|---|---|---|
| `sc/devices/lcxl3.json` | Novation Launch Control XL 3, DAW mode | `sc/lib/lcxl3-daw.scd`, `sc/lib/lcxl3-surface.scd` |
| `sc/devices/launchpad-x.json` | Novation Launchpad X, Programmer mode | `sc/lib/launchpad-x.scd` |
| `sc/devices/launchkey-mk4-25.json` | Novation Launchkey MK4 25 | `sc/lib/launchkey-mk4.scd` |

**Stage 1 (now):** the files describe what the drivers do. The drivers keep their own numbers. The live view draws
from them: `sc/ui/parts.js` (the shared parts: knob, fader, button, pad, keys, status line) reads the LC's rows and CCs,
the Launchkey's knobs, pads, wheel and keys, and the Launchpad's grid (the mockup `sc/ui/reference/lc-lp-lk-mockup.html`)
out of `controls`; the page fetches them as `device/<id>.json` beside it (player, bridge and screenshot server serve
them, `uiFile` in `tools/trajectory/sc-link.mjs`). `tools/sc-test/ui-parts.test.mjs` checks the reading.
**Stage 2 (later, with a hardware test):** the drivers read their numbers from these files.

Every number comes from a driver or a doc (`docs/reference/lcxl3-daw-mode.md`, `midi-layouts/devices.md`), not from
memory. `tools/sc-test/devices.test.mjs` (part of `npm test` and `npm run test:quick`) reads the numbers out of the
driver source and compares them with the files. Facts that only a doc has are checked with loose patterns on the doc
text (the fact, not the wording). When you
change a driver, change its file in the same commit. Something the sources do not say stays out of the file and goes
into `unknown`.

## Conventions
- **MIDI channels count from 1 to 16**, as the docs and the device manuals do. SuperCollider counts from 0
  (`out.control(6, 30, 1)` is channel 7).
- Numbers are decimal (JSON has no hex): `0x35` = 53, `0x62` = 98, `0x7F` = 127, sysex `F0 00 20 29 02 15` =
  `[240, 0, 32, 41, 2, 21]`.
- A key that is left out means "not known" or "any". For example, a MIDI entry without `channel` is read on any
  channel.
- Names are English, short, lower case where the panel shows them.

## Top-level keys

| Key | What |
|---|---|
| `format` | format version, 1 |
| `id` | file name without `.json` |
| `name` | the product name |
| `short` | the short name used in the player (`lc`, `lp`, `lk`) |
| `driver` | the SC driver files the numbers come from |
| `docs` | the docs the remaining facts come from |
| `ports` | the device's MIDI ports: `id` (what `midi[].port` refers to), `match` (every word must be in the port name), `exclude` (no word may be), `in` (the port the engine reads), `out` (the port it writes) |
| `layout` | the grid: `cols`, `rows`, `order` (what the grid follows), `noPosition` (control ids without a known place), device-specific notes (`columnGlobal`, `numbers`) |
| `controls` | every control, one per line (below) |
| `modes` | modes / pages / layouts of the device and which one the engine uses |
| `setup` | messages: `connect` (sent when the device is found), `quit` (sent on exit), plus device-specific lists (`ready`, `watch`, `settings`, `knobFeedback`, `quitReport`); `sysex` = the device's sysex header, `sysexEnd` = 247 |
| `lights` | LED channels (static / flash / pulse), how a colour is sent, dimming, the colours the engine uses |
| `screen` | the display: sysex bodies for config and text, display targets, lines, characters, timeout (LC and LK only) |
| `unknown` | what the sources do not say: open questions, never guessed |

## A control

```json
{"id": "k1-1", "kind": "knob", "shape": "knob", "at": [1, 1], "slot": "k1",
 "midi": [{"port": "daw", "type": "cc", "channel": 16, "number": 13}],
 "light": {"via": "rgb", "palette": 5, "rgb": [127, 0, 0], "dim": "value"}}
```

| Key | What |
|---|---|
| `id` | unique in the file; the LC's named buttons use the engine's press names (`page-up`, `play`, `solo`, …) |
| `kind` | what it does: `knob`, `fader`, `button`, `pad`, `keys`, `wheel`, `logo` |
| `shape` | how to draw it: `knob`, `fader`, `button` (rectangle), `pad`, `square`, `round`, `logo`, `keys`, `wheel` |
| `at` | `[column, row]` in the grid, from 1, row 1 at the top. Missing: no known place (listed in `layout.noPosition`) |
| `span` | `[columns, rows]` the control covers; default `[1, 1]` |
| `slot` | where its label comes from (below) |
| `midi` | every message the control sends: `port` (a `ports[].id`), `type` (`cc` / `note`), `channel`, `number`, `velocity: true` for velocity-sensitive notes, `bank` for an alternative knob bank. Empty list: sends nothing |
| `light` | its LED: `via` (`rgb` = RGB sysex, `palette` = a palette index sent as CC or note, `none` = no LED), `palette` (index), `rgb` (the driver's RGB for it, 0-127; the colour it shows by default), `dim` (`value`: as bright as the knob's value, `fader`: as bright as the column's fader), `states` (other states → palette index, e.g. `muted`), `pulse` (states shown on the pulse channel) |
| `count` | number of keys (`keys`) |
| `note` | a remark from the sources (an assumption, a disagreement) |

### Label slots
- **LC:** `slot` is the row (`k1`, `k2`, `k3`, `fader`, `b1`, `b2`) and `at[0]` the column. The `@ctl` tag is
  `16:<col>.<slot>` in Mode 1, `2:<col>.<slot>` in Mode 2, `g.<slot>` for column 8 (`layout.columnGlobal`); see
  `~ce.ctlRowName` in `sc/lib/lcxl3-daw.scd`.
- **LK:** `lk.k1` … `lk.k8` (knobs), `lk.level` (mod wheel): the track's `@lk` tags. `pad`: the pad's name is the
  track's `lkPadNames[note − 36]`.
- **LP:** no slot; the track's `lpView` names rows, columns and buttons (`sc/lib/launchpad-x.scd`, `~ce.lpUi`).

## The three grids
- **LC** (8 × 6): one column per strip, rows k1, k2, k3, fader, b1 (top buttons, CC 37-44), b2 (bottom buttons,
  CC 45-52), in the order the live view draws a column (it takes `ROWS` from here). That is the drawing order,
  not a measured photo of the device. Page, Track, Solo/Arm, Mute/Select, Record, Play, the small button, Shift,
  Mode and the screen have no known place.
- **LP** (9 × 9): the round top buttons in row 1, the logo top right, the 8 × 8 pads in rows 2-9 (pad row 1 = the top
  row, as the engine counts), the round side buttons in column 9. A control's place follows from its Programmer-mode
  number: `at = [number % 10, 10 − floor(number / 10)]`.
- **LK** (9 × 4): column 1 the mod wheel (rows 2-4), columns 2-9 the eight knobs (row 1), the 2 × 8 pads (rows 2-3:
  top 40-43 + 48-51, bottom 36-39 + 44-47, as `midi-layouts/devices.md` and the live view place them), the 25
  keys across row 4. The two target buttons beside the knobs and the screen have no known place.

## Modes
- **LC:** the DAW page CC (ch 7 CC 30: 1 Mixer, 2 Control, 6-9 Custom 1-4, 18-29 Custom 5-16); the engine keeps every
  LC on Mixer (`page`) and runs its own two modes on it (`engine`: Mode 2 = every CC + 48, Page ▲ next, Page ▼
  previous, wrapping). The custom modes are only the fallback (deprecated, `DEPRECATION.md`).
- **LP:** Programmer mode on connect, Live mode on quit (sysex bodies `[14, 1]` / `[14, 0]`).
- **LK:** DAW mode with the drum layout on the DAW port (ch 7 CC 84 = 1, CC 29 = 1); the other layouts and the
  encoder mode are listed from the survey in `midi-layouts/devices.md`, unused (`use: false`).
