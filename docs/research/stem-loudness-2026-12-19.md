# Stem loudness of every stem track (2026-12-19)

Mastering prep (epic texture-machine, task B4): measure only, **no level changed in any file**. The user decides by ear
which of the proposed gains to take.

## How to read this

- **LUFS** is a loudness unit that follows how the ear hears (low and very high pitches count less). One dB is the
  smallest change most people hear; +6 dB is about twice the amplitude and sounds clearly louder.
- **LUFS-M** is the loudness of the loudest 400 ms of the render. A sparse stem (one tick per bar) is as loud as its
  loudest hit, so LUFS-M is the number the tool compares; the plain integrated **LUFS** is the average over the whole
  render and is lower for sparse stems.
- **target** = −13.7 LUFS-M (the 009 kick, gain 1) plus an offset per role (`docs/features/stems.md`, "Loudness"):
  kick 0, sub / bass −4, clap −5.5, keys / chords / pad / lead −5, hats / perc / fx / texture −10 dB.
- **change (dB)** = target − LUFS-M: positive = the stem is too quiet, negative = too loud.
- **gain now** is the `gain` field of the stem file; **proposed gain** is the tool's result (gain now times the
  correction), i.e. the value that would bring LUFS-M to the target. Nothing was written.

## Method

- Tool: `tools/stems/stem-loudness.mjs <file.track>` (renders each stem alone in SuperCollider, offline, 8 bars, then
  ffmpeg `ebur128`). State: the stem's fader at 1, the track's master at 1 (only where the track has one), every knob at 0,
  first pattern, Chapter Vamp. Rows with `--start` repeat the run with the track's start values (its `start` cc, e.g.
  Tune and BPM) where the track defines any; they show the stem as the track really plays it.
- Run in CI (`.github/workflows/stem-loudness.yml`, one job per `sc/tracks/*/*.track`, run 50466357251 on PR #227), because
  local `sclang` runs are off limits tonight. The tables were copied from the job logs.
- Limits: one measure (LUFS-M at the first pattern, knobs 0). A knob at 0 can hide most of a stem (the chord columns of
  016 / 017 / 019 are quiet at default but near target with the start values, see the `--start` tables), pattern 2 or 3
  may be sparser or denser, and no effects of the other stems (reverb tails, sidechain) are included. The measure
  says nothing about spectrum overlap (a bass and a kick both near target can still fight).
  Rendered with the CI sclang (Ubuntu package), which may differ slightly from the macOS build.
- Tracks 090 and 091 are demos; 009-house is the reference (its stems are on target by construction).

## Flags

Thresholds: more than 3 dB off target. Per-stem list below, default state, columns as in the tables.

Pads / chords too quiet:
- 007-ambient 1:3 pad (+3.8 dB; gain now 0.46).
- 008-groove-techno 2:1 chords (+7.2 dB).
- 016-grroove-opus 2:1 chords (+17.1 dB), 017-groove-lsd 2:1 chords (+16.4 dB), 019-lsd-opus 2:1 chords (+12.1 dB),
  019-lsd-opus-lp 2:1 chords (+9.4 dB). In 019 the `--start` run puts the chords at +2.1 dB / near target, so this is the
  knob-at-0 state; check 016 and 017 by ear with their start values before touching the gain.
- Also quiet but not flagged by role: 010-ambient-house 1:2 texture (+17.5 dB, a noise riser, gain now small).

Sparse / ticky stems too loud (perc, fx, clap, hats, texture):
- 001-groove 1:2 perc (−4.9 dB) and 1:7 perc (−5.6 dB); 002-groove 1:5 perc (−4.9 dB) and 1:7 perc (−4.2 dB).
- 017-lsd-fx-2 2:4 fx (−4.0 dB) and 018-acid-tech-house 2:4 fx (−4.0 dB).
- Related: 007-ambient 2:5 pad is **11.6 dB too loud** (full-choir stem, gain 1); 007-ambient 2:1 chords −4.6 dB.

Other large misses (more than 8 dB, quiet side), for completeness: the shared sub (1:2, +9.3 dB) and bass (1:4, +9.6 dB)
stems of 008 / 016 / 017 / 017-fx; hats 1:6 in 008, 010, 016, 017, 018 (+9.3 to +9.8 dB); clap 1:5 in 008 and 010
(+9.9 dB); 008 2:6 perc (+10.5), 2:7 fx (+10.2); 007 2:6 lead (+10.7); 019-lsd-opus 1:4 bass (+10.7).
Many of these were set by ear (a low `gain` on purpose, e.g. hats 0.1), so a large number is not automatically a bug.

Decision for the user: which of these to level (by ear), and whether `gain` should follow the tool in every track or only
in the stem library. Not changed here.

## Tables

Rows are `slot` = mode:column. A stem marked **quiet** / **loud** is flagged above.

### 001-groove

master: none; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -18.1 | -17.3 | -13.7 | +3.6 | 1 | 1.51 | sd-synth-mod-brightness-space-punch-pattern-drop-out |
| 1:2 | perc | -19.3 | -18.8 | -23.7 | -4.9 **loud** | 1.5 | 0.85 | sd-sample-brightness-space-gate-pattern-roll |
| 1:3 | bass | -21.8 | -21.0 | -17.7 | +3.3 | 0.67 | 0.98 | sd-synth-mod-brightness-space-length-pattern-octave |
| 1:4 | lead | -20.1 | -17.0 | -18.7 | -1.7 | 1.5 | 1.23 | sd-synth-mod-brightness-space-squelch-pattern-open |
| 1:5 | perc | -24.1 | -21.2 | -23.7 | -2.5 | 1.95 | 1.46 | sd-sample-brightness-space-complexity-pattern-fill |
| 1:6 | hats | -24.1 | -23.4 | -23.7 | -0.3 | 0.35 | 0.34 | sd-sample-brightness-space-swing-pattern-open |
| 1:7 | perc | -21.9 | -18.1 | -23.7 | -5.6 **loud** | 0.63 | 0.33 | sd-sample-brightness-space-chop-pattern-stutter |
| 2:1 | chords | -20.1 | -19.2 | -18.7 | +0.5 | 1 | 1.06 | sd-synth-mod-brightness-space-length-chords-rhythm |
| 2:3 | lead | -21.8 | -20.9 | -18.7 | +2.2 | 1 | 1.29 | sd-synth-mod-brightness-space-length-pattern-octave-2 |
| 2:5 | pad | -22.6 | -20.2 | -18.7 | +1.5 | 0.9 | 1.07 | sd-supersaw-brightness-space-swipe-pattern-swipe |
| 2:6 | chords | -20.8 | -18.5 | -18.7 | -0.2 | 1 | 0.98 | sd-synth-mod-brightness-space-drive-pattern-ratchet |
| 2:7 | fx | -35.5 | -28.9 | -23.7 | +5.2 | 0.4 | 0.73 | sd-noise-brightness-space-complexity-pattern-riser |

### 002-groove

master: none; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -16.0 | -15.4 | -13.7 | +1.7 | 1 | 1.22 | sd-synth-mod-brightness-space-ghosts-pattern-drop-out |
| 1:2 | sub | -20.2 | -19.4 | -17.7 | +1.7 | 1 | 1.22 | sd-synth-mod-brightness-space-motion-pattern-swell |
| 1:3 | bass | -21.8 | -21.0 | -17.7 | +3.3 | 0.67 | 0.98 | sd-synth-mod-brightness-space-length-pattern-octave-3 |
| 1:4 | lead | -20.6 | -17.6 | -18.7 | -1.1 | 2.8 | 2.47 | sd-synth-mod-brightness-space-squelch-pattern-open-2 |
| 1:5 | perc | -19.3 | -18.8 | -23.7 | -4.9 **loud** | 1.5 | 0.85 | sd-sample-brightness-space-gate-pattern-roll-2 |
| 1:6 | hats | -25.0 | -24.0 | -23.7 | +0.3 | 0.35 | 0.36 | sd-sample-brightness-space-swing-pattern-open-2 |
| 1:7 | perc | -23.3 | -19.5 | -23.7 | -4.2 **loud** | 0.48 | 0.30 | sd-sample-brightness-space-complexity-pattern-fill-2 |
| 2:1 | chords | -20.1 | -19.2 | -18.7 | +0.5 | 1 | 1.06 | sd-synth-mod-brightness-space-length-chords-rhythm |
| 2:3 | lead | -21.8 | -20.9 | -18.7 | +2.2 | 1 | 1.29 | sd-synth-mod-brightness-space-length-pattern-octave-2 |
| 2:5 | pad | -22.6 | -20.5 | -18.7 | +1.8 | 0.9 | 1.11 | sd-supersaw-brightness-space-swipe-pattern-swipe |
| 2:7 | fx | -33.9 | -29.9 | -23.7 | +6.2 | 0.4 | 0.82 | sd-noise-brightness-space-complexity-pattern-riser-2 |

### 007-ambient

master: CC 12; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -19.2 | -16.4 | -13.7 | +2.7 | 0.95 | 1.30 | sd-synth-mod-brightness-space-punch-pattern-drop-out-4 |
| 1:2 | texture | -33.0 | -30.3 | -23.7 | +6.6 | 0.4 | 0.86 | sd-noise-brightness-space-sea-wind-pattern-riser |
| 1:3 | pad | -24.7 | -22.5 | -18.7 | +3.8 **quiet** | 0.46 | 0.71 | sd-synth-mod-brightness-space-beating-pattern-spare |
| 1:4 | bass | -28.7 | -23.0 | -17.7 | +5.3 | 0.38 | 0.70 | sd-synth-mod-brightness-space-groove-pattern-octave |
| 1:5 | perc | -23.1 | -22.9 | -23.7 | -0.8 | 3.5 | 3.19 | sd-synth-mod-brightness-space-complexity-pattern-roll-2 |
| 1:7 | perc | -27.5 | -26.4 | -23.7 | +2.7 | 1.7 | 2.32 | sd-synth-mod-brightness-space-complexity-pattern-fill-3 |
| 2:1 | chords | -16.3 | -14.1 | -18.7 | -4.6 | 0.79 | 0.47 | sd-synth-mod-brightness-space-swell-pattern-freeze-2 |
| 2:2 | texture | -25.2 | -21.6 | -23.7 | -2.1 | 1 | 0.79 | sd-sample-fx-brightness-space-complexity-pattern-layer |
| 2:5 | pad | -11.9 | -7.1 | -18.7 | -11.6 | 1 | 0.26 | sd-synth-fx-brightness-space-complexity-pattern-full-choir |
| 2:6 | lead | -32.3 | -29.4 | -18.7 | +10.7 | 2.4 | 8.23 | sd-sample-mod-brightness-space-complexity-pattern-run-2 |
| 2:7 | fx | -30.3 | -26.9 | -23.7 | +3.2 | 2.5 | 3.61 | sd-noise-brightness-space-length-pattern-swirl |

### 008-groove-techno

master: CC 12; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -18.8 | -18.5 | -13.7 | +4.8 | 1 | 1.74 | sd-synth-mod-brightness-space-punch-pattern-drop-out-2 |
| 1:2 | sub | -27.3 | -27.0 | -17.7 | +9.3 | 0.68 | 1.98 | sd-synth-mod-brightness-space-motion-pattern-riser |
| 1:3 | sub | -21.1 | -20.7 | -17.7 | +3.0 | 0.65 | 0.92 | sd-synth-mod-brightness-space-length-pattern-octave-4 |
| 1:4 | bass | -26.0 | -24.0 | -17.7 | +6.3 | 0.6 | 1.24 | sd-synth-mod-brightness-space-complexity-pattern-octave |
| 1:5 | clap | -29.4 | -29.1 | -19.2 | +9.9 | 0.4 | 1.25 | sd-sample-brightness-space-complexity-pattern-swell |
| 1:6 | hats | -33.4 | -33.1 | -23.7 | +9.4 | 0.075 | 0.22 | sd-sample-brightness-space-complexity-pattern-long |
| 1:7 | perc | -25.3 | -21.7 | -23.7 | -2.0 | 0.85 | 0.68 | sd-synth-mod-brightness-space-complexity-pattern-fill |
| 2:1 | chords | -28.6 | -25.9 | -18.7 | +7.2 **quiet** | 1.2 | 2.75 | sd-synth-mod-brightness-space-pump-chords-colour |
| 2:3 | lead | -25.6 | -21.5 | -18.7 | +2.8 | 0.8 | 1.10 | sd-synth-mod-brightness-space-complexity-pattern-octave-2 |
| 2:5 | lead | -29.5 | -25.0 | -18.7 | +6.3 | 0.79 | 1.63 | sd-synth-mod-brightness-space-complexity-pattern-answer |
| 2:6 | perc | -36.2 | -34.2 | -23.7 | +10.5 | 0.8 | 2.68 | sd-synth-mod-brightness-space-complexity-pattern-roll |
| 2:7 | fx | -43.1 | -33.9 | -23.7 | +10.2 | 0.17 | 0.55 | sd-noise-brightness-space-complexity-pattern-open |

### 009-house

master: CC 12; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -14.3 | -13.7 | -13.7 | 0.0 | 1 | 1.00 | kick909-brightness-space-punch-pattern-drop-out-2 |
| 1:2 | fx | -24.6 | -23.7 | -23.7 | 0.0 | 3.67 | 3.67 | sd-noise-brightness-space-motion-pattern-riser |
| 1:3 | sub | -18.8 | -17.9 | -17.7 | +0.2 | 1.24 | 1.27 | sub-sine-brightness-space-length-pattern-octave |
| 1:4 | bass | -20.5 | -17.7 | -17.7 | 0.0 | 1.8 | 1.80 | bass-fm-brightness-space-sound-pattern-octave |
| 1:5 | clap | -19.8 | -19.2 | -19.2 | 0.0 | 1.57 | 1.57 | clap909-brightness-space-complexity-pattern-roll |
| 1:6 | hats | -24.3 | -23.7 | -23.7 | 0.0 | 1.36 | 1.36 | hats909-brightness-space-hats-shaker-pattern-open |
| 1:7 | perc | -27.8 | -23.8 | -23.7 | +0.1 | 0.85 | 0.86 | congas727-brightness-space-complexity-pattern-fill |
| 2:2 | keys | -20.7 | -18.7 | -18.7 | 0.0 | 1.82 | 1.82 | house-keys-brightness-space-length-pattern-sound |
| 2:5 | lead | -22.0 | -18.7 | -18.7 | 0.0 | 1.7 | 1.70 | brass-section-brightness-space-complexity-pattern-lift |
| 2:6 | pad | -23.9 | -18.7 | -18.7 | 0.0 | 0.98 | 0.98 | string-section-brightness-space-complexity-pattern-lift |
| 2:7 | lead | -21.7 | -18.7 | -18.7 | 0.0 | 0.93 | 0.93 | strat-brightness-space-complexity-pattern-lift |

### 009-house-2

master: CC 12; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -14.3 | -13.7 | -13.7 | 0.0 | 1 | 1.00 | kick909-brightness-space-punch-pattern-drop-out-2 |
| 1:2 | fx | -24.6 | -23.7 | -23.7 | 0.0 | 3.67 | 3.67 | sd-noise-brightness-space-motion-pattern-riser |
| 1:3 | sub | -18.8 | -17.9 | -17.7 | +0.2 | 1.24 | 1.27 | sub-sine-brightness-space-length-pattern-octave |
| 1:4 | bass | -20.5 | -17.7 | -17.7 | 0.0 | 1.8 | 1.80 | bass-fm-brightness-space-sound-pattern-octave |
| 1:5 | clap | -19.8 | -19.2 | -19.2 | 0.0 | 1.57 | 1.57 | clap909-brightness-space-complexity-pattern-roll |
| 1:6 | hats | -24.3 | -23.7 | -23.7 | 0.0 | 1.36 | 1.36 | hats909-brightness-space-hats-shaker-pattern-open |
| 1:7 | perc | -27.8 | -23.8 | -23.7 | +0.1 | 0.85 | 0.86 | congas727-brightness-space-complexity-pattern-fill |
| 2:2 | keys | -20.7 | -18.7 | -18.7 | 0.0 | 1.82 | 1.82 | house-keys-brightness-space-length-pattern-sound |
| 2:3 | lead | -17.3 | -14.2 | -18.7 | -4.5 | 1.7 | 1.01 | brass-section-pan-space-complexity-pattern-lift |
| 2:5 | lead | -22.0 | -18.7 | -18.7 | 0.0 | 1.7 | 1.70 | brass-section-brightness-space-complexity-pattern-lift |
| 2:6 | pad | -23.9 | -18.7 | -18.7 | 0.0 | 0.98 | 0.98 | string-section-brightness-space-complexity-pattern-lift |
| 2:7 | lead | -21.7 | -18.7 | -18.7 | 0.0 | 0.93 | 0.93 | strat-brightness-space-complexity-pattern-lift |

### 009-house-3

master: CC 12; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -14.3 | -13.7 | -13.7 | 0.0 | 1 | 1.00 | kick909-brightness-space-punch-pattern-drop-out-2 |
| 1:2 | fx | -24.6 | -23.7 | -23.7 | 0.0 | 3.67 | 3.67 | sd-noise-brightness-space-motion-pattern-riser |
| 1:3 | sub | -18.8 | -17.9 | -17.7 | +0.2 | 1.24 | 1.27 | sub-sine-brightness-space-length-pattern-octave |
| 1:4 | bass | -20.5 | -17.7 | -17.7 | 0.0 | 1.8 | 1.80 | bass-fm-brightness-space-sound-pattern-octave |
| 1:5 | clap | -19.8 | -19.2 | -19.2 | 0.0 | 1.57 | 1.57 | clap909-brightness-space-complexity-pattern-roll |
| 1:6 | hats | -24.3 | -23.7 | -23.7 | 0.0 | 1.36 | 1.36 | hats909-brightness-space-hats-shaker-pattern-open |
| 1:7 | perc | -27.8 | -23.8 | -23.7 | +0.1 | 0.85 | 0.86 | congas727-brightness-space-complexity-pattern-fill |
| 2:2 | keys | -20.7 | -18.7 | -18.7 | 0.0 | 1.82 | 1.82 | house-keys-brightness-space-length-pattern-sound |
| 2:3 | lead | -17.3 | -14.2 | -18.7 | -4.5 | 1.7 | 1.01 | brass-section-pan-space-complexity-pattern-lift-2 |
| 2:5 | keys | -20.4 | -18.3 | -18.7 | -0.4 | 1.82 | 1.74 | house-keys-buffer-space-length-pattern-sound |
| 2:6 | pad | -23.9 | -18.7 | -18.7 | 0.0 | 0.98 | 0.98 | string-section-brightness-space-complexity-pattern-lift |
| 2:7 | lead | -21.7 | -18.7 | -18.7 | 0.0 | 0.93 | 0.93 | strat-brightness-space-complexity-pattern-lift |

### 009-house-lp

master: CC 12; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -14.3 | -13.7 | -13.7 | 0.0 | 1 | 1.00 | kick909-brightness-space-punch-pattern-drop-out-2 |
| 1:2 | fx | -24.6 | -23.7 | -23.7 | 0.0 | 3.67 | 3.67 | sd-noise-brightness-space-motion-pattern-riser |
| 1:3 | sub | -18.8 | -17.9 | -17.7 | +0.2 | 1.24 | 1.27 | sub-sine-brightness-space-length-pattern-octave |
| 1:4 | bass | -20.5 | -17.7 | -17.7 | 0.0 | 1.8 | 1.80 | bass-fm-brightness-space-sound-pattern-octave |
| 1:5 | clap | -19.8 | -19.2 | -19.2 | 0.0 | 1.57 | 1.57 | clap909-brightness-space-complexity-pattern-roll |
| 1:6 | hats | -24.3 | -23.7 | -23.7 | 0.0 | 1.36 | 1.36 | hats909-brightness-space-hats-shaker-pattern-open |
| 1:7 | perc | -27.8 | -23.8 | -23.7 | +0.1 | 0.85 | 0.86 | congas727-brightness-space-complexity-pattern-fill |
| 2:2 | keys | -20.7 | -18.7 | -18.7 | 0.0 | 1.82 | 1.82 | house-keys-brightness-space-length-pattern-sound |
| 2:3 | lead | -17.3 | -14.2 | -18.7 | -4.5 | 1.7 | 1.01 | brass-section-pan-space-complexity-pattern-lift-2 |
| 2:5 | keys | -20.4 | -18.3 | -18.7 | -0.4 | 1.82 | 1.74 | house-keys-buffer-space-length-pattern-sound |
| 2:6 | pad | -23.9 | -18.7 | -18.7 | 0.0 | 0.98 | 0.98 | string-section-brightness-space-complexity-pattern-lift |
| 2:7 | lead | -21.7 | -18.7 | -18.7 | 0.0 | 0.93 | 0.93 | strat-brightness-space-complexity-pattern-lift |

### 010-ambient-house

master: CC 12; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -14.0 | -13.0 | -13.7 | -0.7 | 1 | 0.92 | sd-synth-mod-brightness-space-softness-pattern-drop-out |
| 1:2 | texture | -42.0 | -41.2 | -23.7 | +17.5 | 0.6 | 4.50 | sd-noise-brightness-space-motion-pattern-riser-2 |
| 1:3 | sub | -19.4 | -17.8 | -17.7 | +0.1 | 1 | 1.01 | sd-synth-mod-brightness-space-length-pattern-octave-6 |
| 1:4 | bass | -19.6 | -17.6 | -17.7 | -0.1 | 1 | 0.99 | sd-synth-mod-brightness-space-complexity-pattern-octave-4 |
| 1:5 | clap | -29.1 | -29.1 | -19.2 | +9.9 | 0.5 | 1.56 | sd-sample-mod-brightness-space-complexity-pattern-roll |
| 1:6 | hats | -34.5 | -33.5 | -23.7 | +9.8 | 0.6 | 1.85 | sd-sample-mod-brightness-space-complexity-pattern-open |
| 1:7 | perc | -25.6 | -21.1 | -23.7 | -2.6 | 1 | 0.74 | sd-sample-mod-brightness-space-complexity-pattern-fill |
| 2:1 | pad | -18.4 | -16.4 | -18.7 | -2.3 | 1 | 0.77 | sd-synth-mod-brightness-space-swell-pattern-freeze |
| 2:2 | chords | -16.2 | -12.1 | -18.7 | -6.6 | 1 | 0.47 | sd-synth-mod-brightness-space-length-pattern-stab |
| 2:3 | lead | -20.0 | -16.0 | -18.7 | -2.7 | 1 | 0.73 | sd-synth-mod-brightness-space-complexity-pattern-octave-5 |
| 2:5 | lead | -24.9 | -20.2 | -18.7 | +1.5 | 1 | 1.19 | sd-synth-mod-brightness-space-complexity-pattern-answer-4 |
| 2:6 | lead | -27.3 | -19.7 | -18.7 | +1.0 | 4 | 4.49 | sd-sample-mod-brightness-space-complexity-pattern-run |
| 2:7 | fx | -38.5 | -33.3 | -23.7 | +9.6 | 1 | 3.02 | sd-synth-mod-brightness-space-complexity-pattern-flock |

### 016-grroove-opus

master: none; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -18.1 | -17.6 | -13.7 | +3.9 | 1 | 1.57 | sd-synth-mod-brightness-space-punch-pattern-drop-out-3 |
| 1:2 | sub | -27.6 | -27.0 | -17.7 | +9.3 | 0.68 | 1.98 | sd-synth-mod-brightness-space-motion-pattern-riser-2 |
| 1:3 | sub | -21.1 | -20.5 | -17.7 | +2.8 | 0.65 | 0.90 | sd-synth-mod-brightness-space-length-pattern-octave-5 |
| 1:4 | bass | -30.3 | -27.3 | -17.7 | +9.6 | 0.6 | 1.81 | sd-synth-mod-brightness-space-complexity-pattern-octave-3 |
| 1:5 | perc | -31.6 | -29.8 | -23.7 | +6.1 | 0.9 | 1.82 | sd-synth-mod-brightness-space-bounce-pattern-roll |
| 1:6 | hats | -33.5 | -33.0 | -23.7 | +9.3 | 0.105 | 0.31 | sd-sample-brightness-space-complexity-pattern-long-2 |
| 1:7 | perc | -26.3 | -24.1 | -23.7 | +0.4 | 0.85 | 0.89 | sd-synth-mod-brightness-space-complexity-pattern-fill-2 |
| 2:1 | chords | -38.4 | -35.8 | -18.7 | +17.1 **quiet** | 1 | 7.16 | sd-synth-mod-brightness-space-pump-chords-colour-2 |
| 2:3 | lead | -25.7 | -20.8 | -18.7 | +2.1 | 0.8 | 1.02 | sd-synth-mod-brightness-space-complexity-pattern-octave-2 |
| 2:5 | lead | -29.5 | -24.5 | -18.7 | +5.8 | 0.79 | 1.54 | sd-synth-mod-brightness-space-complexity-pattern-answer-2 |
| 2:6 | fx | -34.4 | -30.7 | -23.7 | +7.0 | 1.6 | 3.58 | sd-synth-mod-brightness-space-rate-pattern-burst |
| 2:7 | fx | -33.8 | -28.5 | -23.7 | +4.8 | 0.4 | 0.70 | sd-noise-brightness-space-complexity-pattern-riser-3 |

### 017-groove-lsd

master: none; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -18.1 | -17.6 | -13.7 | +3.9 | 1 | 1.57 | sd-synth-mod-brightness-space-punch-pattern-drop-out-3 |
| 1:2 | sub | -27.6 | -27.0 | -17.7 | +9.3 | 0.68 | 1.98 | sd-synth-mod-brightness-space-motion-pattern-riser-2 |
| 1:3 | sub | -21.1 | -20.5 | -17.7 | +2.8 | 0.65 | 0.90 | sd-synth-mod-brightness-space-length-pattern-octave-5 |
| 1:4 | bass | -30.3 | -27.3 | -17.7 | +9.6 | 0.6 | 1.81 | sd-synth-mod-brightness-space-complexity-pattern-octave-3 |
| 1:5 | perc | -28.7 | -26.5 | -23.7 | +2.8 | 0.9 | 1.24 | sd-synth-mod-brightness-space-bounce-pattern-roll-2 |
| 1:6 | hats | -33.5 | -33.0 | -23.7 | +9.3 | 0.105 | 0.31 | sd-sample-brightness-space-complexity-pattern-long-2 |
| 1:7 | perc | -26.8 | -23.7 | -23.7 | 0.0 | 0.85 | 0.85 | modal-perc-brightness-space-complexity-pattern-fill |
| 2:1 | chords | -37.9 | -35.1 | -18.7 | +16.4 **quiet** | 1 | 6.61 | sd-synth-mod-brightness-space-pump-chords-colour-3 |
| 2:3 | lead | -25.7 | -20.8 | -18.7 | +2.1 | 0.8 | 1.02 | sd-synth-mod-brightness-space-complexity-pattern-octave-2 |
| 2:5 | lead | -28.4 | -23.5 | -18.7 | +4.8 | 0.79 | 1.37 | sd-synth-mod-brightness-space-complexity-pattern-answer-3 |
| 2:6 | fx | -32.5 | -25.5 | -23.7 | +1.8 | 1.6 | 1.97 | sd-synth-mod-brightness-space-rate-pattern-burst-2 |
| 2:7 | fx | -35.0 | -28.4 | -23.7 | +4.7 | 0.4 | 0.69 | sd-noise-brightness-space-complexity-pattern-riser-4 |

### 017-lsd-fx

master: none; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -18.1 | -17.6 | -13.7 | +3.9 | 1 | 1.57 | sd-synth-mod-brightness-space-punch-pattern-drop-out-3 |
| 1:2 | sub | -27.6 | -27.0 | -17.7 | +9.3 | 0.68 | 1.98 | sd-synth-mod-brightness-space-motion-pattern-riser-2 |
| 1:3 | sub | -21.1 | -20.5 | -17.7 | +2.8 | 0.65 | 0.90 | sd-synth-mod-brightness-space-length-pattern-octave-5 |
| 1:4 | bass | -30.3 | -27.3 | -17.7 | +9.6 | 0.6 | 1.81 | sd-synth-mod-brightness-space-complexity-pattern-octave-3 |
| 1:5 | perc | -28.7 | -26.4 | -23.7 | +2.7 | 0.9 | 1.23 | sd-synth-mod-brightness-space-bounce-pattern-roll-2 |
| 1:6 | hats | -33.5 | -33.0 | -23.7 | +9.3 | 0.105 | 0.31 | sd-sample-brightness-space-complexity-pattern-long-2 |
| 1:7 | perc | -26.8 | -23.8 | -23.7 | +0.1 | 0.85 | 0.86 | modal-perc-brightness-space-complexity-pattern-fill |
| 2:1 | fx | -28.6 | -26.9 | -23.7 | +3.2 | 0.95 | 1.37 | sd-synth-mod-brightness-space-rate-pattern-ping-pong |
| 2:2 | fx | -30.0 | -26.9 | -23.7 | +3.2 | 2.5 | 3.61 | sd-noise-brightness-space-length-pattern-swirl |
| 2:3 | fx | -27.4 | -26.9 | -23.7 | +3.2 | 2.85 | 4.12 | sd-synth-mod-brightness-space-cluster-pattern-underwater |
| 2:4 | fx | -30.1 | -26.7 | -23.7 | +3.0 | 1 | 1.41 | sd-sample-mod-brightness-space-weight-pattern-reverse |
| 2:5 | fx | -28.9 | -26.9 | -23.7 | +3.2 | 2.45 | 3.54 | sd-synth-mod-brightness-space-static-pattern-tune |
| 2:6 | fx | -32.5 | -25.5 | -23.7 | +1.8 | 1.6 | 1.97 | sd-synth-mod-brightness-space-rate-pattern-burst-3 |
| 2:7 | fx | -35.0 | -28.4 | -23.7 | +4.7 | 0.4 | 0.69 | sd-noise-brightness-space-complexity-pattern-riser-5 |

### 017-lsd-fx-2

master: none; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -18.1 | -17.6 | -13.7 | +3.9 | 1 | 1.57 | sd-synth-mod-tune-space-punch-pattern-drop-out |
| 1:2 | sub | -27.6 | -27.0 | -17.7 | +9.3 | 0.68 | 1.98 | sd-synth-mod-filter-decay-motion-pattern-riser |
| 1:3 | sub | -21.1 | -20.5 | -17.7 | +2.8 | 0.65 | 0.90 | sd-synth-mod-drive-sweep-pump-pattern-octave |
| 1:4 | bass | -30.3 | -27.3 | -17.7 | +9.6 | 0.6 | 1.81 | sd-synth-mod-brightness-space-complexity-pattern-octave-3 |
| 1:5 | perc | -26.1 | -23.6 | -23.7 | -0.1 | 0.85 | 0.84 | congas727-brightness-space-complexity-pattern-fill-2 |
| 1:6 | hats | -33.5 | -33.0 | -23.7 | +9.3 | 0.105 | 0.31 | sd-sample-brightness-space-complexity-pattern-long-2 |
| 1:7 | clap | -19.1 | -18.6 | -19.2 | -0.6 | 1.57 | 1.47 | clap909-brightness-space-complexity-pattern-roll-2 |
| 2:3 | lead | -25.5 | -20.6 | -18.7 | +1.9 | 1 | 1.24 | sd-synth-mod-brightness-space-complexity-pattern-octave-6 |
| 2:4 | fx | -22.9 | -19.7 | -23.7 | -4.0 **loud** | 1 | 0.63 | sd-sample-mod-brightness-space-weight-pattern-rewind |
| 2:5 | fx | -25.8 | -22.6 | -23.7 | -1.1 | 2.45 | 2.16 | sd-synth-mod-brightness-space-static-pattern-tune-2 |
| 2:6 | fx | -29.7 | -23.8 | -23.7 | +0.1 | 1.6 | 1.62 | sd-synth-mod-brightness-space-rate-pattern-burst-4 |
| 2:7 | fx | -33.6 | -27.4 | -23.7 | +3.7 | 0.4 | 0.61 | sd-noise-brightness-space-complexity-pattern-riser-6 |

### 018-acid-tech-house

master: none; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -18.2 | -17.6 | -13.7 | +3.9 | 1 | 1.57 | sd-synth-mod-brightness-space-punch-pattern-drop-out-3 |
| 1:3 | sub | -21.1 | -20.4 | -17.7 | +2.7 | 0.65 | 0.89 | sd-synth-mod-brightness-space-length-pattern-octave-5 |
| 1:4 | bass | -24.3 | -21.5 | -17.7 | +3.8 | 0.45 | 0.70 | sd-synth-mod-brightness-space-complexity-pattern-octave-7 |
| 1:5 | perc | -26.1 | -23.1 | -23.7 | -0.6 | 0.85 | 0.79 | congas727-brightness-space-complexity-pattern-fill-2 |
| 1:6 | hats | -33.7 | -33.0 | -23.7 | +9.3 | 0.105 | 0.31 | sd-sample-brightness-space-complexity-pattern-long-2 |
| 1:7 | clap | -19.2 | -18.6 | -19.2 | -0.6 | 1.57 | 1.47 | clap909-brightness-space-complexity-pattern-roll-2 |
| 2:3 | lead | -25.7 | -20.5 | -18.7 | +1.8 | 1 | 1.23 | sd-synth-mod-brightness-space-complexity-pattern-octave-6 |
| 2:4 | fx | -23.0 | -19.7 | -23.7 | -4.0 **loud** | 1 | 0.63 | sd-sample-mod-brightness-space-weight-pattern-rewind |
| 2:5 | fx | -27.4 | -24.1 | -23.7 | +0.4 | 2.85 | 2.98 | sd-synth-mod-brightness-space-cluster-pattern-deep |
| 2:6 | fx | -29.8 | -24.9 | -23.7 | +1.2 | 1.6 | 1.84 | sd-synth-mod-brightness-space-rate-pattern-burst-4 |
| 2:7 | fx | -34.2 | -30.2 | -23.7 | +6.5 | 2.5 | 5.28 | sd-noise-brightness-space-length-pattern-swirl-2 |

### 019-lsd-opus

master: none; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -19.3 | -18.8 | -13.7 | +5.1 | 1 | 1.80 | sd-synth-mod-brightness-space-punch-pattern-drop-out-5 |
| 1:2 | sub | -26.3 | -25.7 | -17.7 | +8.0 | 0.68 | 1.71 | sd-synth-mod-filter-decay-motion-pattern-riser |
| 1:3 | sub | -23.6 | -23.1 | -17.7 | +5.4 | 0.65 | 1.21 | sd-synth-mod-drive-sweep-pump-pattern-octave |
| 1:4 | bass | -31.5 | -28.4 | -17.7 | +10.7 | 0.6 | 2.06 | sd-synth-mod-brightness-space-complexity-pattern-octave-grooves-bow |
| 1:5 | perc | -22.7 | -20.9 | -23.7 | -2.8 | 1.5 | 1.09 | congas727-congas-space-bongos-agogo-pattern-fill |
| 1:6 | hats | -22.7 | -20.8 | -23.7 | -2.9 | 1 | 0.72 | clap909-hat-shaker-clap-pattern-roll |
| 2:1 | chords | -33.2 | -30.8 | -18.7 | +12.1 **quiet** | 1.58 | 6.36 | sd-synth-mod-brightness-space-pump-chords-colour-pad-synth-louder |
| 2:5 | lead | -25.2 | -20.7 | -18.7 | +2.0 | 1 | 1.26 | sd-synth-mod-brightness-space-complexity-pattern-octave-9 |
| 2:6 | lead | -30.0 | -25.6 | -18.7 | +6.9 | 0.79 | 1.75 | sd-synth-mod-fm-decay-complexity-pattern-answer |

With the track's start values (`--start`):

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -18.1 | -17.6 | -13.7 | +3.9 | 1 | 1.57 | sd-synth-mod-brightness-space-punch-pattern-drop-out-5 |
| 1:2 | sub | -27.6 | -27.0 | -17.7 | +9.3 | 0.68 | 1.98 | sd-synth-mod-filter-decay-motion-pattern-riser |
| 1:3 | sub | -21.1 | -20.5 | -17.7 | +2.8 | 0.65 | 0.90 | sd-synth-mod-drive-sweep-pump-pattern-octave |
| 1:4 | bass | -30.3 | -27.3 | -17.7 | +9.6 | 0.6 | 1.81 | sd-synth-mod-brightness-space-complexity-pattern-octave-grooves-bow |
| 1:5 | perc | -22.7 | -20.9 | -23.7 | -2.8 | 1.5 | 1.09 | congas727-congas-space-bongos-agogo-pattern-fill |
| 1:6 | hats | -22.7 | -20.8 | -23.7 | -2.9 | 1 | 0.72 | clap909-hat-shaker-clap-pattern-roll |
| 2:1 | chords | -24.0 | -21.3 | -18.7 | +2.6 | 1.58 | 2.13 | sd-synth-mod-brightness-space-pump-chords-colour-pad-synth-louder |
| 2:5 | lead | -25.5 | -20.6 | -18.7 | +1.9 | 1 | 1.24 | sd-synth-mod-brightness-space-complexity-pattern-octave-9 |
| 2:6 | lead | -29.5 | -24.5 | -18.7 | +5.8 | 0.79 | 1.54 | sd-synth-mod-fm-decay-complexity-pattern-answer |

### 019-lsd-opus-lp

master: none; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -19.3 | -18.8 | -13.7 | +5.1 | 1 | 1.80 | sd-synth-mod-brightness-space-punch-pattern-drop-out-5 |
| 1:2 | sub | -26.3 | -25.7 | -17.7 | +8.0 | 0.68 | 1.71 | sd-synth-mod-filter-decay-motion-pattern-riser |
| 1:3 | sub | -26.6 | -26.1 | -17.7 | +8.4 | 0.46 | 1.21 | sd-synth-mod-drive-sweep-pump-pattern-octave-soft |
| 1:4 | bass | -21.9 | -18.8 | -17.7 | +1.1 | 1.81 | 2.05 | sd-synth-mod-brightness-space-complexity-pattern-octave-grooves-bow-louder |
| 1:5 | perc | -25.5 | -23.7 | -23.7 | 0.0 | 1.09 | 1.09 | congas727-congas-space-bongos-agogo-pattern-fill-quieter |
| 1:6 | hats | -25.5 | -23.7 | -23.7 | 0.0 | 0.72 | 0.72 | clap909-hat-shaker-clap-pattern-roll-quieter |
| 2:1 | chords | -30.6 | -28.1 | -18.7 | +9.4 **quiet** | 2.14 | 6.32 | sd-synth-mod-brightness-space-pump-chords-colour-pad-synth-boost |
| 2:5 | lead | -24.1 | -18.7 | -18.7 | 0.0 | 1.26 | 1.26 | sd-synth-mod-brightness-space-complexity-pattern-octave-sharp |
| 2:6 | lead | -24.2 | -19.8 | -18.7 | +1.1 | 1.54 | 1.75 | sd-synth-mod-fm-decay-complexity-pattern-answer-louder |

With the track's start values (`--start`):

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -18.1 | -17.6 | -13.7 | +3.9 | 1 | 1.57 | sd-synth-mod-brightness-space-punch-pattern-drop-out-5 |
| 1:2 | sub | -27.6 | -27.0 | -17.7 | +9.3 | 0.68 | 1.98 | sd-synth-mod-filter-decay-motion-pattern-riser |
| 1:3 | sub | -24.1 | -23.5 | -17.7 | +5.8 | 0.46 | 0.90 | sd-synth-mod-drive-sweep-pump-pattern-octave-soft |
| 1:4 | bass | -20.7 | -17.7 | -17.7 | 0.0 | 1.81 | 1.81 | sd-synth-mod-brightness-space-complexity-pattern-octave-grooves-bow-louder |
| 1:5 | perc | -25.5 | -23.7 | -23.7 | 0.0 | 1.09 | 1.09 | congas727-congas-space-bongos-agogo-pattern-fill-quieter |
| 1:6 | hats | -25.5 | -23.7 | -23.7 | 0.0 | 0.72 | 0.72 | clap909-hat-shaker-clap-pattern-roll-quieter |
| 2:1 | chords | -21.3 | -18.7 | -18.7 | 0.0 | 2.14 | 2.14 | sd-synth-mod-brightness-space-pump-chords-colour-pad-synth-boost |
| 2:5 | lead | -24.3 | -19.5 | -18.7 | +0.8 | 1.26 | 1.38 | sd-synth-mod-brightness-space-complexity-pattern-octave-sharp |
| 2:6 | lead | -23.7 | -18.7 | -18.7 | 0.0 | 1.54 | 1.54 | sd-synth-mod-fm-decay-complexity-pattern-answer-louder |

### 090-stem-demo

master: CC 12; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -14.3 | -13.7 | -13.7 | 0.0 | 1 | 1.00 | kick909-brightness-space-punch-pattern-drop-out |
| 1:4 | bass | -27.5 | -25.4 | -17.7 | +7.7 | 1 | 2.43 | bass-warm-brightness-space-length-pattern-octave |

### 091-soft-tom-demo

master: CC 12; other controls: at 0

| slot | role | LUFS | LUFS-M | target | change (dB) | gain now | proposed gain | stem |
|---|---|---|---|---|---|---|---|---|
| 1:1 | kick | -14.3 | -13.7 | -13.7 | 0.0 | 1 | 1.00 | kick909-brightness-space-punch-pattern-drop-out |
| 1:4 | bass | -27.5 | -25.4 | -17.7 | +7.7 | 1 | 2.43 | bass-warm-brightness-space-length-pattern-octave |
| 1:5 | perc | -28.9 | -26.9 | -23.7 | +3.2 | 1 | 1.45 | soft-tom-brightness-space-length-pattern-fill |

