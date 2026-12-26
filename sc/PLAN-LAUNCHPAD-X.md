# Plan: Launchpad awakening (021)

Status: in progress, 2026-12-21. Branch `feat/021-launchpad-awakening`, stacked on `release/0.8.0`, with the codex
stack (#239 → #243) merged in.

Goal: one way to play a Novation Launchpad X in every SC track, built from the pieces that already exist, and a first
track, `021-launchpad-awakening`, that is designed for LC XL 3 + Launchpad X + Launchkey from the start.

## Decisions (Jonas, 2026-12-21)
- Build on the codex stack, taking its Launchpad parts: the top-row pages (freeze 2, mod 3, seq 4, shift 5, capture 6),
  the seq step grid, the LFO bank, named parameters (`live-patch.scd`). #240 / #241 (LC identity, drum bank) merge on
  their own. Left out: LFO patches in the browser's storage (the track file is the only source); the T-1 LC rows stay
  on the seq page only.
- Consequence: the instrument (`sc/lib/instrument.scd`) is the one Launchpad engine, since seq, mod and freeze live
  there. 021 is therefore an **instrument**, not a stem track (section 4 changed). Stem-track frames with their own
  Launchpad hooks (009-house-lp, 019-lsd-opus-lp) keep working; new Launchpad work goes into instruments.
- Side buttons: an instrument's frame keeps them (030: echo, fog and the texture toggles; chapters live on column 8).

## Done in this PR
- `sc/lib/lp-grid.scd`: the shared parts: `~ce.lpTop` (top-button names by position; `instrument.scd`'s view uses
  it), `~ce.lpJobs` / `~ce.lpFollow` (019-lsd-opus-lp's "Launchkey knobs follow the active stem", now for any
  instrument with `"lkFollow": true`; synced from `instSelect`).
- `sc/tracks/021-launchpad-awakening/021-launchpad-awakening.instrument`: 030-sequencer-rehearsal's layout, stems and
  start, with `lkFollow`. The SC tests run the rehearsal's checks on it, plus a knob-follow check.
- 021's low column: a wheel of the two kicks with a quiet point, ghost volume, sub volume. Button 1 picks where the
  ghosts land (off, 4, 3+4, 3), button 2 steps the subs' patterns; on the tops, button 1 cycles hats, bongos and clap
  (straight, groove, sparse, off-beat). 021's own frame puts Fog on knob 3 and Thin on the fader.
- 021's bass, melody and harmony columns: Brightness on knob 1, Complexity on knob 2 for every sound of the column;
  knob 3 is Variation on bass, Echo on melody and harmony.
- 021's tops column: its LC knobs are three wheels (Hats, Bongos, Clap) made from 020-divine-twnty-nine's tops, congas
  and space bongos (PR 204); the endless knob comes from there too (`~ce.endlessTurn`).
- `lp` steps in auto-perform scripts (`autoperform.mjs`, `sc-auto.mjs` → POST `/sc/lp`), takes (`take.mjs`: a port
  with `LPX` → `lp` steps; its CCs no longer become LC steps), `check-perform` and the Tracks lab.

## Next prototype build (2026-12-23)
Replaces parts of the above on 021: a permanent step grid with a pattern bank (`sc/lib/seqbank.scd`,
`sc/lib/instrument-grid.scd`, `"seqGrid": true`), one kick pad, separate hat / shaker / percussion pads, held double
time, fill and mute. The controls are described in `docs/features/controllers.md`; the wheel stems, Freeze and Shape
are gone from 021.

## Still open
- An auto-performance for 021 that uses `lp` steps (`/auto-perform`, with a listening round).
- The Launchpad panel in `index.html` from `parts.js` (UI lane #228 / #235), for stem tracks with a Launchpad.
- Sequencer targets beyond the drums and the seq bass; a lead and a chord stem.
- Listening round for the new pads, the kick mix and the percussion split.
- 021's own character: genre, stems and levels after a first play (it starts as the rehearsal).
- Pressure (aftertouch) on held pads; device numbers from `sc/devices/launchpad-x.json` (#225).

The sections below are the plan as first written (before the decisions).

## 1. What exists

### On the base (`release/0.8.0` = main + changelog)
| Piece | Where | What it does |
|---|---|---|
| Driver | `sc/lib/launchpad-x.scd` | Programmer mode on connect, Live mode on quit; pads 11-88 → `lpPress` / `lpRelease` (row from the top, column 1-8), round buttons → `lpButton` (`\top` / `\side`); `lpLeds` → only the changed LEDs are sent; `lpView` → the Live page (`/ce/lp`). Muted runs never switch or light it. |
| Stem-track hooks | `sc/lib/stemtrack.scd` | A frame may bring `lpPress`, `lpRelease`, `lpButton`, `lpFocus`, `lpLeds`, `lpView`. |
| 009-house-lp | `sc/tracks/009-house-lp/` | Pads only light up (first try). |
| 019-lsd-opus-lp | `sc/tracks/019-lsd-opus-lp/` | Columns 1-6 = the Mode 2 stems: row 1 start / stop at the next bar, rows 2-8 pick the pattern; the pad pressed last makes its stem active; Launchkey knobs 1-7 follow the active stem (`lkKnobNames`). Feedback: `feedback.md`. Tested in `tools/sc-test/run.scd`. |
| Instrument | `sc/lib/instrument.scd`, `030-texture-machine.instrument` | 8 columns × up to 6 variants on rows 1-6; tap = on / off at once, long press (0.4 s) = active; the LC column plays the active variant (CCs shifted by 256, pickup on switch); column 8 and side buttons belong to the frame (`lpPad8`, `lpSide`, `lpLeds8`, `lpLabels`); top button 1 = impulse (no sound job yet). |
| Virtual Launchpad | `sc/ui/instrument.html`, `POST /sc/lp` (`sc-link.mjs`) | Sends the same Programmer-mode numbers as the device, so a track plays without one. Only instruments get it. |
| Docs | `docs/features/controllers.md`, `docs/features/texture-machine.md` | |

### In open PRs
| PR | Lane | What it adds for the Launchpad |
|---|---|---|
| #205 | plan | PRD coupled instrument: stations, couplings, controller rules (faders = one global value, no pickup; pressure on pads). |
| #213 | plan | Texture-machine epic (A1 LC+LP+LK setup, A2 shared UI parts, A3 names from the stem file). |
| #208 → #222 → #225 → #228 → #233 → #235 | UI | LC + LP + LK mockup (`sc/ui/reference/lc-lp-lk-mockup.html`), screenshot CI, device JSON `sc/devices/launchpad-x.json` checked against the driver, `sc/ui/parts.js` (`lpCells` / `lpGrid`), square Launchpad, labels that shrink to fit. The Launchpad is still only in the mockup, not in `index.html`. |
| #239 → #240 → #241 → #243 | engine (codex) | Big draft stack (46 files in #239): Freeze and Mod on top buttons 2 / 3, LFO bank (`sc/lib/lfo-bank.scd`), Mod rows 7 / 8, `030-sequencer-rehearsal`, Seq step pads on the bottom two rows (#243), controller identity (#240), second LC as drum bank (#241). Edits `launchpad-x.scd`, `instrument.scd`, `stemtrack.scd`, 019-lsd-opus-lp. No physical rehearsal yet. |

## 2. What does not fit together yet
1. **Three grid models.** 019-lp: row 1 = start / stop, rows 2-8 = patterns, change at the next bar. 030: rows 1-6 =
   variants (other stems), change at once, long press = active. #243: rows 7-8 = 16 steps, rows 1-6 stems. Each is
   written in its own file; a new track has to pick one and copy code.
2. **Two "active" ideas.** 019-lp moves the Launchkey knobs to the active stem; 030 moves the LC column to it. Same
   job, two code paths.
3. **Top and side buttons have no fixed meaning.** 030: top 1 impulse, side = frame; #239: top 2 Freeze, top 3 Mod,
   side 3 Couple; 019-lp: unused. The labels rule ("one name per job in every track") is not met on the Launchpad.
4. **Two views.** `instrument.html` (live, instruments only) and the mockup + `parts.js` (PR lane, not live). A stem
   track with a Launchpad (019-lp) shows it through `lpView` in `index.html` in yet another way.
5. **Device numbers twice.** The driver has the numbers; #225 copies them to JSON and only a test keeps them equal.
6. **No Launchpad in auto-perform or takes.** Script v2 carries controls, buttons, keys, pads and Launchkey CCs, not
   Launchpad pads or buttons; `check-perform` does not know them. A take with a Launchpad cannot be replayed.
7. **Pressure unused.** The PRD wants tap / hold / pressure; the driver ignores aftertouch (check the Programmer's
   reference for the Launchpad X's pressure messages before building).

## 3. Target: one Launchpad layer
A shared library `sc/lib/lp-grid.scd` on top of the unchanged driver. A track (stem track frame or instrument) only
declares data; the library does the pressing, lighting, timing and the view.

- **Pages on the top buttons, the same in every track** (names short, English, one job each):
  `Play` · `Seq` · `Mod` · `Freeze` · `Mix` (later) · 3 free for the track. A track that has no Seq or Mod leaves the
  button dark. Top 1-3 keep the meaning #239 / #243 gave them where possible (to settle in step S1).
- **Play page, one column model:** column = a stem (or an instrument column); its rows hold **variants**, and a variant
  is a stem with an optional pattern. 019-lp's "row 1 start / stop, rows 2-8 patterns" becomes a column whose
  variants are one stem's patterns; 030's columns are variants of different stems. Per track: `launch: \bar | \now`.
- **One focus.** Tap = on / off, long press (and the view's right-click) = focus. The focused column drives every
  device that follows focus: the LC column (030), the Launchkey knobs (019-lp), the Launchkey keys (`lkKeys`).
- **Side buttons = Chapter / scenes**, track-defined but named in the same place (`lpLabels.side`).
- **Seq and Mod pages** come from #243 (steps on rows 7-8) and #239 (LFO rows) as they land, moved behind the page
  buttons instead of per-track code.
- **Lights:** one colour per column (`instColours`), on = bright, off = dim, focus = pulsing, queued (next bar) =
  flashing (channels 1 / 2 / 3 of the driver).
- **View:** the Launchpad panel in `index.html`, drawn by `parts.js` from `sc/devices/launchpad-x.json` (#228 / #235),
  for every track that has a Launchpad; `instrument.html` then uses the same parts or is retired.
- **Auto-perform and takes:** script v2 gets `lp` steps (`{ bar, lp: { note | cc: [number, value] } }`, the same numbers
  as `/sc/lp`), `sc-auto.mjs` sends them, takes capture them, `check-perform` validates them.

## 4. Track 021-launchpad-awakening
A stem track (`sc/tracks/021-launchpad-awakening/021-launchpad-awakening.track` + `-frame.scd`), the first one built
only on `lp-grid.scd`. Proposal, to decide with Jonas in a listening round:
- LC Mode 1 = foundation as usual (drums, bass); the Launchpad Play page = colour and texture columns with 3-6 variants
  each; Seq for the bass or a lead; Mod for one LFO bank; Launchkey knobs and keys follow the focus.
- Genre and stems: picked from `docs/reference/genres.md` and the stem library (`npm run stems`), boards with rhythm,
  every stem good at its knob defaults.
- An auto-performance (`/auto-perform`) that uses `lp` steps, so CI and agents can hear it without hardware.

## 5. Steps (one PR each, stacked on this plan)
| Step | What | Depends on | Check |
|---|---|---|---|
| S0 | Land or rebase what the layer stands on: UI lane #222 → #235 (mostly independent), decide on the codex stack #239 → #243 (it rewrites the files S1 touches). | Jonas: merge order | — |
| S1 | `sc/lib/lp-grid.scd`: column / variant model, focus, launch timing, lights, page buttons. Port 019-lsd-opus-lp and 030 behaviour onto it **without changing what they do**; their existing SC tests stay green. | S0 | `npm run verify-sc`, SC tests in CI |
| S2 | Launchpad panel in `index.html` from `parts.js` + device JSON, for every track with a Launchpad; virtual pads send `/sc/lp`. | #228, #235 | screenshot CI view `lc-lp-lk` |
| S3 | `lp` steps in perform script v2, takes and `check-perform`. | S1 | `node trajectory/check-perform.mjs`, `check-replay` |
| S4 | Seq and Mod as pages (from #243 / #239) on the shared layer. | S1, codex stack | SC tests |
| S5 | Track 021 + auto-performance + listening round. | S1-S3 | verify-sc, `/player` |
| S6 | Docs: `docs/features/controllers.md` (one Launchpad section), `sc/devices` as the single source of numbers (optional: the driver reads the JSON), CHANGELOG. Remove this plan. | S5 | `npm run path-lint` |

Optional later: pressure (aftertouch) on held pads; a Mix page; 009-house-lp onto the layer as a new version.

## 6. Questions for Jonas
1. Is 021 a new **track** (stem track, proposed) or a new **instrument** like 030?
2. The codex stack #239-#243: build on it (S1 after it merges) or keep it a pilot and take only its ideas?
3. Top-button names and order (`Play` · `Seq` · `Mod` · `Freeze` …): fixed for every track?
4. Launch timing default for the Play page: next bar (019-lp) or at once (030)?
5. Genre and mood of 021 (the name suggests a slow build: ambient to groove?).
