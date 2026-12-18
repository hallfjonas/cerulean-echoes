---
name: coupled-instrument
description: A semi-modular live instrument on the SC engine for several players (groove, melody, texture stations plus a global master bus), where shared LFOs and couplings between layers make new rhythms and sounds; built up in stages from the gear we have
status: backlog
created: 2026-12-14T17:55:00Z
---

# PRD: coupled-instrument

Working name; rename before the plan PR if a better one comes up.

## Executive Summary
One instrument for a live set of 1-2 hours (ambient to techno), played by several people at once. It has three
stations and a global master bus:

- **Groove:** drums and rhythmic bass (e.g. a two-note ostinato).
- **Melody:** a melodic bass and two leads, generated from a small tone pool the player gives ("guided generativity").
- **Texture:** 8 texture layers (Shimmer, Birds, Wave, Warm, Ticks, Metal …), each with variants.
- **Global:** a master bus in the spirit of an Elektron Analog Heat, plus tempo and transpose.

What is new compared with our tracks: the layers are **coupled**. Shared modulation sources (LFOs, random, envelope
followers) and couplings between layers (one layer's level drives another's density, one layer's events trigger
another) make rhythms and sounds that no single layer plays. The instrument is **semi-modular**: the wiring is
prepared in scenes; the knobs stay absolute and play on top of it.

It is built in stages: first with little gear (1 LC XL 3, a Launchpad X, a cheap 27-knob box for the global master bus; a second LC when two people play), then extended.

## Problem Statement
Our tracks are songs with fixed patterns and independent stems. In the earlier setup (one LC as drum machine with a
bass stem, one LC for pads and leads, 16 pads + 8 knobs for texture layers with frequency, clustering and bitcrush),
every layer ran on its own. Nothing reacted to anything else, so complexity could only grow by adding layers. We want
complexity to grow from interaction, raised and lowered with a few knobs, the way a patched modular system plays.

## Vision
- New rhythms and new sounds come from interaction, not from more layers.
- Few controls with large effect: what is touched every minute gets its own control, what is touched per section goes
  on a page or Shift, what is touched per piece goes into a scene.
- Played without looking at a screen.
- Melodic material stays apart from the textures; textures follow the shared tonal centre.

## User Stories
- **As the texture player,** I raise one knob and the layers start answering each other (Ticks set off Metal, Birds
  thin out when Wave is loud). Accept: with the coupling knob at 0 the layers are independent; raising it makes the
  interaction audible within a few seconds; at max the system stays bounded (no runaway, no silence from NaN).
- **As the texture player,** I tap a pad and a layer gets a burst of events; I hold it for a longer swell, pressure
  sets how much. Accept: tap, hold and pressure give audibly different results.
- **As the melody player,** I play or press a few notes and the bass and leads build lines from them; knobs raise
  complexity, voices and mutation. Accept: with complexity at 0 a line repeats; raising it varies the line without
  leaving the tone pool.
- **As the groove player,** the beat stays steady while the textures move. Accept: kick and bass are not coupled by
  default.
- **As any player,** I recall a scene and the wiring changes while my knobs keep their meaning and value. Accept: no
  control jumps on a scene change; the change takes effect at the next bar or over the morph time.
- **As a performer,** I start the instrument with the laptop closed and see its state on the controllers.

## Functional Requirements

### Sound and events
- Texture layers produce events as point processes: density (base rate), clustering (how much an event raises the
  chance of the next ones, a Hawkes process with branching ratio below 1), regularity (from random to clock-bound).
  Cross-excitation between layers is a coupling matrix kept stable (spectral radius below 1).
- Each layer has up to 6 variants (e.g. different birds); several can play at once, and any of them can get an
  impulse (decided 2026-12-18).
- Melody voices: bass, lead 1, lead 2; tone pool from the LC buttons or the Launchkey keys; parameters per voice from
  the earlier discussion: voices, fullness, complexity, ratio, mutation, density, range, timbre, glide.
- A shared harmony bus: the tonal centre changes rarely; pads and textures follow it.

### Sound sources (proposal, to confirm)
- Rule: code by default, samples where realism matters, and those mostly through granular or slicing, so they stay
  continuous and can be coupled like a synth. Samples played as they are only where a specific character matters
  (a particular kick, a voice).
- Rough split: code for bass, leads, pads, Ticks, Metal, Warm, Shimmer and most drums; samples via granular for Birds,
  Wave / water and other real-world textures. Decided per layer, by ear.

### Modulation and coupling
- Shared sources: a few LFOs (with spread between them), random (sample & hold, smooth), envelope followers on layers,
  optional Kuramoto-style synchronisation (phases pull together with a sync amount; the order parameter is itself a
  source).
- Coupling kinds: parameter (A's level → B's density), event (A's events trigger or suppress B; logic, counting),
  audio (A excites a resonator in B, FM, ring mod, cross-synthesis). Slow control couplings run at control rate (`.kr`);
  tight rhythmic triggers and anything above about 20 Hz run at audio rate (`.ar`), chosen per coupling.
- At most one coupling per ordered pair of layers: 8 × 7 = 56 strengths. Its kind (what drives what) is set by the base
  wiring; live you shape it through coupling total, evolution, leader and on/off per layer.
- Every feedback loop has `LeakDC`, a soft limiter (`tanh`) and `Sanitize`; a hard limiter on the master.

### Wiring, evolution and scenes
- **Base wiring:** a curated set of sensible couplings with well-tuned weights (worked out in stage 0). This is the
  default, not a set of many prepared scenes.
- **Evolution knob:** sets how fast and how far the coupling weights drift at random. 0 = fixed wiring; more = the
  wiring wanders slowly. The drift stays bounded (weights within limits, coupling matrix kept stable), in the spirit
  of the "Déjà vu" knob on Mutable Marbles: between repeating and new.
- **Keep instead of prepare:** one button freezes the current wiring, one stores it as a scene when it sounds good,
  one jumps back to the base wiring. Scenes are mostly captured while playing.
- **A few contrasting base wirings** (2-3, e.g. calm, dense, rhythmic) as scenes for clear sections over 1-2 hours;
  evolution runs between them.
- A scene stores the wiring: sources, destinations, coupling amounts, loaded sounds and variants, hidden settings.
  It does not store knob values; knobs stay absolute.
- Morph A → B crossfades the hidden values over a morph time (frequencies logarithmically; switches flip at 50 %).
  At first morph is only timed (scene buttons + a morph time); a morph fader is an open question.

### Melody station: line generation (proposal, 2026-12-16)
- **Core: a T-1-like algorithmic generator, built in SC** (after the Torso T-1). Per voice: steps, pulses
  (Euclidean), rotate, repeats, note length, division, scale / root from the tone pool, voicing / range, random
  amount and rate. The line loops and changes generatively with random amount and rate.
- **Fixed vs free per voice:** bass mostly fixed (low mutation, often frozen; carries groove and drive), leads freer
  (more randomness, but motifs return and vary), pads in between and following the tonal centre.
- **Keep instead of prepare:** freeze a good line; store it as a motif and recall it later (e.g. in a drop); a line
  played in on keys can be the starting material the generator varies. Motifs replace prepared pattern banks.
- **Controller, solo:** Launchkey (16 pads show the 16 steps of the selected voice, 8 endless encoders for the
  generator, its screen for names and values, keys for the tone pool and playing in). One voice at a time.
- **Controller, together:** the second LC gives bass / lead 1 / lead 2 their own knobs at once (column groups
  2 / 3 / 3), its 16 buttons can show steps.
- **Fallback:** if our version does not feel as good, a Torso T-1 (about 525 €) sends its 16 tracks as MIDI
  channels to SC, which keeps making the sound. Trade-off: the note decisions then happen outside the instrument,
  so couplings can shape the sound but not which notes are played.
- **First step:** a sketch with one voice (steps, pulses, rotate, scale, random), then listening rounds.

### Controller rules (decided 2026-12-16)
- A fader controls exactly one value that nothing else changes: a global sound value (2026-12-18; before: the column
  level). Faders are never on Shift or hold layers. So no pickup is needed. Column levels are on endless encoders, so
  a scene may set them.
- Pots only where nothing is ever switched (e.g. the global master box). Anything with layers, selection or values
  that move by themselves uses endless encoders with a value display (LED rings, a screen or lit pads).

### Groove station
- Follows the Roland TR logic (reference: TR-1000): a column per instrument (fader, tune, decay, a free CTRL), step
  entry, hold a step and turn a knob for per-step values (velocity, probability, cycle), variations and fills with
  auto fill, accent, sub-steps, own length per track, mute, step loop, roll, morph. Worked out in its own PRD.

### Running without a screen
- One start: SC, audio interface and all controllers come up on their own; an unplugged controller reconnects.
- State on the controllers: knob rings, Launchpad colours, a few status pads (clock, audio, CPU, missing controller).
- An emergency gesture (all mute / restart).
- Laptop closed first (sleep off), later a headless Mac mini; for emergencies a status page over the network.

## Stages (getting to know it with less gear)
Each stage is playable on its own. We move on when the stage feels good, not when it is complete. All mappings in
stages 1-2 are proposals to try, not decisions.

### Stage 0: first playable version (built by the other maintainer)
- LC = drum machine; Launchkey + Launchpad = texture plus pads, leads and basslines.
- Learn the instrument with gear we have; no coupling engine needed yet.

### Stage 1: LC XL 3 + Launchpad X, solo (this PRD builds it)
Column = layer on every device, the same 8 columns on LC and Launchpad; no page switching. Every controller is
optional. Hardware now: **one LC XL 3**; the Launchpad X is not here yet, so stage 1 starts with a **virtual Launchpad
X** in the player (decided 2026-12-18, see step A).

**Columns, solo layout (decided 2026-12-18):**

| Column | Layer | Variants (Launchpad rows 1-6), from our tracks |
|---|---|---|
| 1 | Low | kick, rumble, sub (019) |
| 2 | Tops | congas / bongos / agogo, hat / shaker / clap, Accents, Ticks (019) |
| 3 | Bass | chord-root bass (019) |
| 4 | Lead | FM-mallet lead loop, answer blips (019) |
| 5 | Stabs | pump pads, strings, saw stab, acid stab (019) |
| 6 | Events | Birds, Dove (019's "Wind" pad, it sounds like a dove), Metal, Clank, Morse, Glitch (019) |
| 7 | Atmosphere (surface + air) | Drone, Shimmer, Hiss, Riser (019), sea-wind, swirl (007) |
| 8 | Global | — |

Sounds are reused as they are (copies of the 019 / 007 stems and pad voices); redesign comes later, by ear.

**Roles belong to devices; the layout adapts to what is connected (decided 2026-12-18).** Planned, designed for now,
none of it built in stage 1:
- a second LC takes the drums: columns 1-2 move there, the solo LC's columns 1-2 are freed;
- a globals knob box takes column 8: column 8 is freed, and Atmosphere splits again into surface and air;
- a sources box replaces Shift (texture sources on their own knobs);
- a T-1-like generator drives lead and bass.
So the engine keeps a table "role → device + column" instead of fixed CCs per layer.

**LC (decided 2026-12-18): the 8 faders are global, the knobs belong to the columns.**
- **Faders, global sound** (absolute, nothing else changes them, so no pickup): 1 Fog (low-pass), 2 Thin
  (high-pass), 3 Resonance, 4 Space, 5 Echo, 6 Tension, 7-8 free (later the texture sources: Sync / Kuramoto,
  coupling total). No Master. Fog, Thin and Tension are the drop controls, as 019's faders 7 and 8 were; Tension as in
  019: echo and reverb up, the strings rise, a snare roll.
- **Knobs per column, page 1:** knob 1 Level, knob 2 Density, knob 3 Complexity. **Page 2:** one press on the
  column's button below the fader switches to knob 1 Colour, knob 2 Space, knob 3 the focused stem's own third knob;
  another press switches back; the button lights while page 2 is on. Knobs are endless encoders with LED rings, so a
  page switch makes no jump.
- Level → the column's level (the variants' sum).
- Colour → the variants' own brightness / space (forward or back in the mix).
- Density → generic, in the engine, for every stem: thins notes out below the middle, adds notes above it (repeats on
  the next 16ths, ghost notes), so a stem needs no code of its own for it. Events / Atmosphere: events per time,
  fullness.
- Complexity → the variant's own third knob where it fits (019 stems have one: complexity, grooves, motion …);
  otherwise the generic clustering and variety of events.
- Variant level: hold a variant pad and turn the column's top knob; level = variant gain × column level. The pad's
  brightness shows the variant gain.
- **LC buttons (default for step A):** top button = mute the column; in edit focus it plays the focused stem's own
  pattern / action button instead. Bottom button = the knob page (above).
- **Column 8:** knobs free in step A (later texture sources); buttons Chapter, Break.
- **Density keeps its name** here (decided 2026-12-18), although in the other tracks "Density" is Tension.

**Launchpad X, per column (decided):**

| Row | Job |
|---|---|
| 1-6 | variants, as many as the layer has (unused rows dark); several can play at once; tap toggles |
| 7 | freeze pattern on / off (the layer repeats its last events instead of new ones) |
| 8 | coupling on / off (tap); hold = this layer leads. Visible but inactive until couplings exist |

Rows are counted from the top (row 1 = the top row of the grid). Gestures are behaviour of the layers, not own sounds or
buttons: swell on Riser = riser (and crash reverse), swell or a strong impulse on Drone / Shimmer = braaam / hit.

- **Edit focus:** on the hardware: long-press a pad + Hold (as below); in the virtual Launchpad: right-click. The pad
  flashes and the column's LC knobs become that stem's own three knobs (with their own names); a tap on the flashing
  pad exits (it never switches the stem off). No timeout.
- **Impulse button (top row; decided 2026-12-16, refined 2026-12-18):** tap latches, hold is momentary; while latched,
  holding changes nothing, only a tap unlatches; lit while latched. While active, a pad press is an impulse on exactly
  that variant (it need not be playing): strength = velocity (virtual: the click height in the pad, low = soft); a held
  pad is a swell (pressure shapes it). Without the button the pads do their normal jobs.
- **Dice (top row):** tap = re-roll all layers; Dice held + a pad of a column = re-roll that layer; variant held +
  Dice = re-roll that variant; double tap = undo the last roll.
- **Hold-then-press grammar:** hold a variant, then press an action: the action applies to that variant only.
- **Shift (top row):** the texture sources (coupling total, evolution, breath / LFO rate, sync …) on the LC knobs;
  later, not in step A.
- **Side buttons:** scenes (2-3 base wirings), freeze wiring, store as scene, back to base wiring; later.
- **Computer keyboard (default for step A; active only while the instrument view has focus, as several of these keys
  are player shortcuts):** Launchpad rows 1-4 = keys `1`-`8`, `Q`-`I`, `A`-`K`, `Y`-`,`
  (German layout); space = the Impulse button.
- **Tone pool:** the Launchpad X note mode, or the Launchkey keys when connected; later.
- **27-knob box = global only (master bus):** drive, character, filter frequency and resonance, envelope follower on
  the filter, bass, treble, mix, delay amount and feedback, reverb amount and size, bitcrush, BPM, transpose in
  semitones from the next bar, master. Nothing for single stations, layers or texture sources; spare knobs stay free.
- **First coupling sketch inside stage 1 (step B):** 3 layers and three couplings (Atmosphere's level → Events'
  density; a Ticks event sets off a Metal hit with a probability; one shared LFO with spread); play, record, listen,
  change one thing; expect 2-3 rounds.

#### Step A: the texture machine's view and basic functions (planned 2026-12-18)
- It loads like a live track (Live page, recording, takes, auto-perform keep working) but has its **own view**: the
  8 columns, the virtual Launchpad X (8 × 8 grid, top row, side buttons) and the LC.
- **Virtual Launchpad X:** clickable, sends the same MIDI as the hardware in programmer mode (pad notes, velocity,
  top-row and side-button CCs; numbers checked against Novation's programmer's reference before building), so the
  real Launchpad drops in later without changes. Its lights come back from SC, the same messages a real one would get.
- In step A: the columns and their variants, toggling (several at once), Colour / Density / Complexity / Level,
  variant level, edit focus, freeze pattern, mute, the stems' buttons, column 8, Impulse, Dice with undo, the
  computer keyboard.
- **Not in step A:** couplings (row 8 only drawn), leader, Shift and the texture sources, scenes, knob boxes, the
  melody generator, the second LC, the hardware Launchpad (beyond the same notes).
- **Defaults for step A (2026-12-18):** it lives in `sc/tracks/030-texture-machine/` (a new `.instrument` file, so
  takes, recording and auto-perform work by id); 019's pad voices are copied into it (019 stays untouched); small
  additions to the engine, stems, catalogue, player and server code, no change to other tracks.
- **Build order:** A1 skeleton (loads, own view, virtual Launchpad, variants toggle) → A2 LC (global faders, knob
  pages, Level, Density, Complexity, Colour, variant level, edit focus, mute, column 8) → A3 gestures (Impulse, swell, Freeze, Dice, keyboard)
  → A4 takes, auto-perform, docs. One draft PR each.
- **Open:** the name of the instrument.
- Learn: how many controls do we really touch? Is Shift for the sources fast enough?
- Exit (stage 1): a 30-minute set runs stably, and we have a list of what is missing or too much.

### Stage 2 (optional): more texture controls
- Only if needed: a small knob box for the texture sources (no Shift), or a bigger texture controller (e.g. Mixer
  Buddy XL, 12 columns, 5 knobs each).

### Stage 3: removed (the global 27-knob box from stage 1 is the master bus; MC-24 no longer needed)

### Stage 4: headless computer (e.g. used Mac mini M1/M2, 16 GB)
- The instrument runs as a box: power on, play. The laptop stays home.

### Later, only if wanted
- Live playing-in of lines on the Launchkey as material for the generator.
- A physical pin matrix, only if the wiring should change live (scenes cover it until then).
- An external display: a small LED panel with 8 × 4 cells showing which variants sound, optionally the coupling
  matrix.

## Non-Functional Requirements
- Stable for 2 hours: no clicks from CPU peaks (density and voices capped), no runaway feedback.
- CPU: the full set is estimated at 20-40 % of one core on an M1 (to be measured in stage 0/1); if needed, supernova
  or one server per station.
- Latency: hardware buffer 128-256 samples; control-rate modulation (one block, about 1.3 ms) is fine; tight triggers
  at audio rate.
- Every controller optional, as in our tracks.
- Sound quality: smoothed control values; oversampling or antialiasing where nonlinear (master saturation, FM,
  feedback with distortion); recordings for samples at 48 kHz, 24 bit. Details in the SC docs, as they apply to all
  tracks.

## Success Criteria
- Stage 1: a 30-minute rehearsal set with three players, recorded, where listening back shows rhythms or sounds that
  came from coupling and were not programmed.
- A 1-2 hour set with clear sections (5-8 scenes with contrast), without a screen.

## Constraints & Assumptions
- **Repo rules may change:** this is a redesign; where a convention below gets in the way, it is changed with the
  user, not worked around.
- **Several LCs share every value today** (every LC gets the full layout, the last move wins). This instrument needs
  per-device roles (LC 1 groove, LC 2 texture / melody). The engine needs a way to give a device its own role: a table
  role → device + column, so the layout adapts to what is connected (stage 1).
- **Labels:** like `alt-rebuild`, this instrument probably needs its own names instead of Brightness / Space / Level /
  Pattern. To be agreed.
- **"All knobs at 0 must sound good":** may not hold for coupling or level knobs; a start state sent to the encoders
  on load, as in `alt-rebuild`.
- Custom modes are deprecated: the LCs run in DAW mode only.
- **Launchpad:** a Launchpad X (velocity and pressure), decided 2026-12-14; until it is here, a virtual one in the
  player that sends the same notes (2026-12-18).
- Hardware facts to check: whether the Mixer Buddy XL and the MC-24 have pots or endless encoders (ask the makers); the MC-24 ships
  from the USA (import VAT).

## Open Questions (decided by the user, not by the implementer)
- Name of the instrument and of this PRD.
- One track, or a new kind of thing next to the tracks (an instrument with its own folder)?
- Texture layer knobs: which 2 of clustering, space, modulation, coupling get the two free places?
- Knobs absolute and scenes change only the wiring: confirm.
- Morph only timed, or with its own fader?
- One shared tone pool, or one per voice?
- Column split with two players (solo is decided: stage 1).
- Which source parameters are on the Shift layer, and which Launchpad button is Shift?
- Together: which LC plays which station? (Solo: decided, stage 1.)
- Which coupling kinds come first (from stage 0).

## Hardware and Budget (prices as found on 2026-12-14, rough)
| Item | Stage | Price | Weight |
|---|---|---|---|
| LC XL 3 (a second one when two play), laptop; Launchkey MK4 25 borrowed, optional | have | — | 0.92 kg each |
| Launchpad X | 1 | from about 169 € | 0.82 kg |
| Mixer Buddy XL (12 columns, 60 knobs, 12 switches, no case) | 2, optional | 325 € + 17.95 € shipping | unknown |
| 27-knob box, global only (Toplionace, model B, CC1-27, pots, 19 × 9.5 cm) | 1 | 78 € | unknown |
| Nakedboards MC-24 (no longer planned) | — | 99 $ + import VAT, about 110-125 € | 620 g |
| Used Mac mini M2, 16 GB, 256 GB | 4 | about 450-650 € | about 1.2 kg |
| USB hub with power, cables | 1 | 30-60 € | — |

Audio interface: open (do we have one?).

## Out of Scope
- Changes to existing tracks, stems or the shared conventions beyond what the per-device roles need.
- A physical pin matrix and its firmware.
- Auto-perform scripts for the instrument (later, once controls are stable).
- VCV Rack / Cardinal.

## Dependencies
- Engine: `sc/lib/` (control buses, pickup, LC DAW-mode driver `sc/lib/lcxl3-daw.scd`), the player
  (`tools/trajectory/`).
- Related: PRD `alt-rebuild` (Launchpad as a pin matrix, start state, own labels): share code where it fits.
- Optional SC plugins: sc3-plugins, mi-UGens, miSCellaneous_lib (`Fb1`), to be checked on the target machine.
