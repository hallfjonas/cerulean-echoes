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
- Each texture layer has up to 4 variants (e.g. different birds); one is active, the others can play as guest impulses.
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
- A fader controls exactly one value that nothing else changes: the column level. Scenes that change levels act on a
  hidden scene gain behind the fader. Faders are never on Shift or hold layers. So no pickup is needed.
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

### Stage 1: LC XL 3 + Launchpad X as texture machine plus pads, leads, basslines (this PRD builds it)
Column = layer on every device, same 8 columns on LC and Launchpad; no page switching. Every device has one fixed
role, and the layout adapts to which devices are connected (every controller optional, as in our tracks).
Columns: 1 Click (Ticks), 2 Metal (built as a resonator: rings from its own impulses and when other layers strike
it, e.g. Ticks), 3 Calls (Birds), 4 Surface (Warm, Shimmer, Drone), 5 Noise (Wave, Wind, Hiss), 6 bass, 7 lead,
8 pads. First version: a virtual Launchpad in the player UI (clickable, same notes as the hardware), since the
Launchpad X is not here yet.

**LC, the same three knobs in all 8 columns (decided 2026-12-14):** knob 1 colour, knob 2 density, knob 3
complexity, fader level; buttons open. Each layer realises the row in its own way, and its `@ctl` text says how:

| | Density | Complexity |
|---|---|---|
| Click, Metal, Calls | events per time | clustering and variety of the events |
| Surface, Noise | fullness (voices, partials) | movement and variation |
| Bass | notes per bar | groove, syncopation, more different notes |
| Lead, pads | notes per bar | variation, ornaments, more notes |

Length / decay is a fixed property of the variant or the scene. Colour stays: it places a layer forward or back in
the mix.

**Launchpad X, per column:**

| Row | Texture columns | Melodic columns |
|---|---|---|
| 1-4 | variants (tap selects) | patterns / variations (pads: held pads or stabs) |
| 5 | open (freed by the Impulse button) | open |
| 6 | open (freed by the Impulse button) | open |
| 7 | freeze pattern on / off (the layer repeats its last events instead of new ones) | same |
| 8 | coupling on / off (tap); hold = this layer leads, the others follow | same |

Gestures are behaviour of the layers, not own sounds or buttons: swell on Noise = riser (and crash reverse), swell or
a strong impulse on Surface = braaam / hit, stabs = a pads pattern.

- **Top row:** Shift (held: the LC knobs become the texture source controls: coupling total, evolution, breath /
  LFO rate, sync, and as needed spread, correlation, mutation, smoothness, regularity; endless encoders, no jumps),
  Dice, further buttons for all columns.
- **Side buttons:** scenes (2-3 base wirings), freeze wiring, store as scene, back to base wiring.
- **Impulse button (decided 2026-12-16):** one global button. While it is held, a tap on any pad is an impulse on
  exactly that variant (velocity = strength; it need not be the active variant), a held pad is a swell (pressure
  shapes it). Without the button the pads do their normal jobs. Short tap (under about 0.25 s) latches the mode on
  or off, a hold is momentary; while latched, holding changes nothing, only a tap unlatches. Lit while latched.
- **Hold button, edit latch:** long-press a stem pad and tap Hold; the pad flashes and the LC knobs stay assigned to
  that stem with both hands free. Long-press another pad to move the focus; tap the flashing pad or Hold to exit. A
  tap on the flashing pad only exits, it never switches the stem off. No timeout.
- **Variant level:** hold a variant pad and turn the column's top knob; the variant's level is variant gain × column
  fader. The pad's brightness can show the variant gain. Variant levels are mostly set in sound design.
- **Hold-then-press grammar:** hold a variant, then press an action, and the action applies to that variant only:
  variant + Dice = re-roll only that variant. Dice tapped alone = re-roll all
  layers; Dice held + a pad in a column = re-roll that layer. Dice tapped twice quickly = undo the last roll.
- **Tone pool:** the Launchpad X note mode, or the Launchkey keys when connected.
- **27-knob box = global only (master bus):** drive, character, filter frequency and resonance, envelope follower on
  the filter, bass, treble, mix, delay amount and feedback, reverb amount and size, bitcrush, BPM, transpose in
  semitones from the next bar, master. Nothing for single stations, layers or texture sources; spare knobs stay free.
- **First coupling sketch inside stage 1:** start with 3 texture layers and three couplings (Wave's level → Birds'
  density; a Ticks event sets off a Metal hit with a probability; one shared LFO with spread); play, record, listen,
  change one thing; expect 2-3 rounds before the remaining layers follow.
- **Open:** what rows 5 and 6 get now that the Impulse button replaces them; the LC buttons; where drums go (with two people: the second LC?); which Launchpad button is Shift;
  from track 019: Tension (changes the instruments, so not master bus), Chapter, Break and Tempo reset (buttons;
  the 27-knob box has none).
- Learn: how many controls do we really touch? Is Shift for the sources fast enough?
- Exit: a 30-minute set runs stably, and we have a list of what is missing or too much.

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
  per-device roles (LC 1 groove, LC 2 texture / melody). The engine needs a way to give a device its own role.
- **Labels:** like `alt-rebuild`, this instrument probably needs its own names instead of Brightness / Space / Level /
  Pattern. To be agreed.
- **"All knobs at 0 must sound good":** may not hold for coupling or level knobs; a start state sent to the encoders
  on load, as in `alt-rebuild`.
- Custom modes are deprecated: the LCs run in DAW mode only.
- **Launchpad:** a Launchpad X (velocity and pressure), decided 2026-12-14.
- Hardware facts to check: whether the Mixer Buddy XL and the MC-24 have pots or endless encoders (ask the makers); the MC-24 ships
  from the USA (import VAT).

## Open Questions (decided by the user, not by the implementer)
- Name of the instrument and of this PRD.
- One track, or a new kind of thing next to the tracks (an instrument with its own folder)?
- Texture layer knobs: which 2 of clustering, space, modulation, coupling get the two free places?
- Knobs absolute and scenes change only the wiring: confirm.
- Variants only as guest impulses, or also playing in parallel?
- Morph only timed, or with its own fader?
- One shared tone pool, or one per voice?
- Column split of the stations.
- Which source parameters are on the Shift layer, and which Launchpad button is Shift?
- Solo with one LC: where do groove and melody go? Together: which LC plays which station?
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
