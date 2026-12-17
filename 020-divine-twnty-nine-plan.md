# Plan: 020-divine-twnty-nine

A copy of 019-lsd-opus for one Launch Control XL 3 and the Launchkey MK4 25: the LC plays the foundation, the 16
drum pads play bass, leads, keys, textures and FX. There is no colour page on the LC.

Branch `plan/divine-twnty-nine`, stacked on `fix/lk-pad-knob-pickup` (PR #202), which gives the pads knobs without
pickup, knob focus by long press and playing lights.

## Files

- `sc/tracks/020-divine-twnty-nine/020-divine-twnty-nine.track` + `-frame.scd`, copied from 019-lsd-opus.
- New stems and code files under `sc/stems/`; no stem or track that 019 uses is edited.

## LC (one page)

| Col | Stem | Knobs (r1 / r2 / r3) | Button 1 | Button 2 |
|---|---|---|---|---|
| 1 | Kick | as 019 | as 019 | Drop out |
| 2 | Rumble | as 019 | as 019 | Riser |
| 3 | Sub | as 019 | as 019 | Octave |
| 4 | **Low toms** (new, replaces the groove bass) | Deep tom / Mid tom / Rim tom level | Pattern | Fill (held) |
| 5 | Congas | as 019 | as 019 | Fill |
| 6 | Tops | as 019 | as 019 | Roll |
| 7 | global | Wumms / Delay / Tune, Tension fader | Tempo reset | **Riser** (new) |
| 8 | global | Fog / Space / BPM, Thin fader | Chapter | Break |

- **Low toms** behave like Congas and Tops: one column, a level knob per sound, button 1 switches the pattern variant.
  Sounds: `softTom` plus two new voices or settings of it. Patterns: Pulse, Rolling, Tribal, Sparse.
- Low toms are tuned to the root and follow Tune; their row-1-to-3 level knobs follow Congas' and Tops' precedent.
- Page ▲ / ▼ have nothing to switch to. A second LC, if plugged in, mirrors this page.

### Energy lives on the LC

The LC moves the energy: builds, drops and breakdowns, in time. Pads add colour and never build or drop.
Riser is the first energy button; Downlifter and Drop can follow on the same model later.

- **Riser** (column 7 button 2): a press starts a riser in F that peaks on the next phrase (8 bars; at most 4 bars
  away it waits for the phrase after). A second press cancels it. The LED blinks while it runs.
- The riser lands on the one: Break, if pending, switches there.
- Its sound is 019's riser (`f:1` + the noise sweep), tuned to Tune. Tension raises its level, Space and Delay apply.
- It replaces the Riser button on the Rumble column (column 2 button 2), which gets a new job: **Swell**, the rumble
  grows over the bar while held.

## Launchkey pads

Each pad column holds two related pads.

| Pad col | Top | Bottom | From |
|---|---|---|---|
| 1 | Bass A (rolling sub bass) | Bass B (acid bass) | 019 groove bass + new |
| 2 | Lead A (FM mallets) | Lead B (blips) | 019 columns 2:5, 2:6 |
| 3 | Keys melody | String melody | new |
| 4 | Pump chords | JX strings | 019 columns 2:1, 2:2 |
| 5 | Static | Shimmer | today's pads |
| 6 | Thunder (today's Rumble pad, renamed: LC column 2 is Rumble) | Drone | today's pads |
| 7 | Clicks (ticks + glitch) | Metal (clank + metal) | merged |
| 8 | Noise (hiss + accents) | Signals (morse + birds) | merged |

Removed: Braaam, Crash reverse, Wind.

### Knobs

| Knob | FX and textures | Bass | Lead, keys, strings, chords |
|---|---|---|---|
| 1 | Level | Level | Level |
| 2 | Complexity | Complexity | Complexity |
| 3 | Variant | Variant (melody) | Variant (melody) |
| 4 | Burst | Cutoff | Brightness |
| 5 | Crush | Resonance | Decay (strings, chords: Swell) |
| 6 | Echo | Envelope (filter sweep) | Echo |
| 7 | Space | Drive | Space |
| 8 | Resonance | Glide | Width (leads: FM) |

- **Complexity** replaces Frequency and means what it means on the LC: more ghost notes, layers and fills at the same
  rate. How often a pad fires belongs to the variant.
- **Variant** replaces Offset, steps through fixed choices (the screen shows the name) and switches at the next bar.

### Variants of the merged and texture pads

| Pad | Variants |
|---|---|
| Clicks | Ticks, Glitch, Ticks + glitch, Ratchet, Sparse offbeat, Stutter |
| Metal | Clank, Metal, Gong, Scrape, Anvil, Clank answers ting |
| Noise | Hiss, Spark, Laser, Bleep, Hiss swell + pluck, Random |
| Signals | Morse, Birds, Sat, Mayday, Birds + morse, Pulsar |
| Static | Crackle, Broken radio, Crackle + hiss |
| Shimmer | High cloud, Bell dust, Cloud + bells |
| Thunder | Deep, Rolling, Deep + pulse |
| Drone | Root, Root + fifth, Metallic |

Bass, lead, keys and strings get 4 variants each, their melodies and patterns, all on degrees of the chord root.
Pump chords: Variant picks the progression (019's 8, all pads follow it), Complexity the colour (7 → 9 → Fourths →
Fifths). The progression keeps playing when the pad is off; a long press targets the pad to change it.
Bass pads read Wumms per note and duck under the kick, like the LC low end.

### Keys

The Launchkey keys play the targeted pad when it is melodic. With no pad targeted, knob 1 picks which melodic pad's
sound they play.

## Engine: pads that are stem columns

Today a pad is either code in the frame (`padNotes`) or a one-shot through `~ce.fxPad`. Writing bass and lead synths
into the frame would duplicate the stems, so the `.track` gets `"pads": { "<note>": "<stem>" }`:

- Each entry loads as a hidden column (as `fx` columns do) that steps while its pad is on.
- The stem names its eight knobs: Level drives its fader, Variant its pattern, the others its controls.
- Knob names on the Launchkey screen and the Live page come from the pad's stem, no longer one list per track.
- Each pad gets its own lane (crush, echo, room), no longer one per pad column.
- Melodic and chord pads duck under the kick like the columns they come from.
- Tracks without `pads` behave as before (017, 018, 019 untouched).

## Couplings in 019's frame to resolve

- `stabGap` reads the stab faders (CC 55 / 56) to place the blips: drop it, Lead B plays its own pattern.
- `progs` and `padColours` hang on the pump pad's buttons (CC 93 and its Chords button): move to the pad's Variant and
  Complexity.
- Mode 2 aliases (`aliases`, CC 91 → 43 etc.) and the Mode 2 `@col` / `@ctl` lines: drop, there is no Mode 2.
- `lkKeys` lists Mode 2 slots: it lists pads instead.
- Tension raises the strings: it acts on the strings pad while that pad is on.

## Build order (a listening round after each sound step)

1. Copy 019 to 020, no changes → `npm run verify-sc`.
2. Engine: `pads` entries, per-pad knobs and lanes, test in `tools/sc-test/run.scd` (runs in CI).
3. Move pump chords, strings and leads to pads, remove the 2:x slots and Mode 2 → listen.
4. Low-tom stem in LC column 4; groove bass to Bass A; Riser on column 7, Swell on Rumble → listen.
5. Bass B, keys melody, string melody (`/stem-designer`), each with its variants → listen.
6. FX and texture pads: Complexity, Variant, merges, removals → listen.
7. Keys target, pad colours by group, `@ctl` / `@lk` texts, `docs/features/stems.md` and `live-tracks.md`,
   `stem-frames-known.json`; PR on top of #202.

Done when: `npm run verify-sc` passes for 020 and 019, CI is green, all 16 pads and six LC columns sound good at
their defaults, and the set is playable with one LC and the Launchkey.

Load to watch: 16 pads plus six columns on an M2 Air, and long notes filling the server's queue of timed messages.

## Decisions

1. **Name**: `divine-twnty-nine` as written.
2. **Riser**: a global LC button (column 7 button 2), the first of the LC's energy buttons.
3. **Stabs**: the fifth stab becomes a variant of Pump chords, the acid stab a variant of Bass B.
4. **Bass**: only the groove bass moves to the pads; the sub stays with kick and rumble.
5. **Textures**: "column 1/2 in lsd-opus" = Pump pad and JX strings.
