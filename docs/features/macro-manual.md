# Macro manual

Every macro, what it does and how to shape it. Made from the macro files (`sc/macros/`) by `npm run macro-manual`
(in `tools/`): do not edit by hand. How macros work, the pages and the colours: [macros](macros.md). In the player,
hovering a macro button in the Live view (or using one) shows the same summary in the sidebar.

## Degrees of freedom

| What | How | Applies to |
|---|---|---|
| Start | at the next bar, or on the next 4-bar phrase (`quantize: 4`) | every macro |
| Length | scales every time in the macro (a ramp's bars, an LFO's run, when steps happen); an LFO's speed stays | hold its button and turn column 8's knob 1 on the LC; a script, a take or the Tracks lab |
| Intensity | 0..1: how far a ramp goes from where the control is, how deep an LFO swings | the same, with knob 2 |
| End | stays, returns (back over N bars, or a snap on the one), chains into another macro, or runs until pressed again (open) | the file's `end`, `open` |
| Targets | by role, group, tag, energy or mode, across both modes; a target the track lacks is skipped | every step |
| Glide | 0 (next bar) to 16 bars, column 8's knob 3 while a Set is armed | the Sets |
| Stop | press it again: its LFOs end; a returning macro returns | every macro |

The bottom-right button of every page is **Swap**, not a macro: hold it and turn a column's knobs 1-3 to pick a stem,
let go to swap it in at the next bar.

How to read a label: `+` / `-` more or less of it, `No…` a part leaves for a while, `…Pat` a pattern change, a
group first (Kck, Bas, Drm, Pad, Mel, Fx) that group only.

## Ride, Mode 1

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | [KckSet](#kick-set) | [BasSet](#bass-set) | [DrmSet](#drm-set) | [DrmPat](#groove-shift) | [Shuffl](#shuffle) | [Spin](#spin) | [AllPat](#pattern-cycle) | [Wander](#wander) |
| bottom | [KckHit](#kick-hit) | [BasHit](#bass-hit) | [DrmHit](#drm-hit) | [KckCut](#kick-cut) | [BasCut](#bass-cut) | [DrmCut](#drm-cut) | [OddPat](#off-grid) | Swap |

### KckSet
<a id="kick-set"></a>

Press, set kick and sub with the faders (column 8 knob 3: glide), press again: the levels glide there

- **Where**: Ride · Mode 1 · top 1 (file `sc/macros/kick-set.macro`)
- **Function**: group levels; **colour**: mint → blue: a group's levels go where you set them
- **Timing**: arms now; the glide starts at the next bar
- **Shape it**: glide: knob 3 while armed
- **What moves**:
  - press: armed (it flashes)
  - move the faders of the kick and the sub: the sound waits
  - press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### BasSet
<a id="bass-set"></a>

Press, set the bass with the faders (column 8 knob 3: glide), press again: the levels glide there

- **Where**: Ride · Mode 1 · top 2 (file `sc/macros/bass-set.macro`)
- **Function**: group levels; **colour**: mint → blue: a group's levels go where you set them
- **Timing**: arms now; the glide starts at the next bar
- **Shape it**: glide: knob 3 while armed
- **What moves**:
  - press: armed (it flashes)
  - move the faders of the bass: the sound waits
  - press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### DrmSet
<a id="drm-set"></a>

Press, set the percussion with the faders (column 8 knob 3: glide), press again: the levels glide there

- **Where**: Ride · Mode 1 · top 3 (file `sc/macros/drm-set.macro`)
- **Function**: group levels; **colour**: mint → blue: a group's levels go where you set them
- **Timing**: arms now; the glide starts at the next bar
- **Shape it**: glide: knob 3 while armed
- **What moves**:
  - press: armed (it flashes)
  - move the faders of the drums (perc, hats, clap): the sound waits
  - press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### DrmPat
<a id="groove-shift"></a>

The drums change pattern on every 8-bar phrase

- **Where**: Ride · Mode 1 · top 4 (file `sc/macros/groove-shift.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 8 bars: Pattern of the drums (perc, hats, clap)

### Shuffl
<a id="shuffle"></a>

The drums' second button: rolls, fills, open hats

- **Where**: Ride · Mode 1 · top 5 (file `sc/macros/shuffle.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - button 2 of the drums (perc, hats, clap)

### Spin
<a id="spin"></a>

Space circles round the drums, each in its own phase, until stopped

- **Where**: Ride · Mode 1 · top 6 (file `sc/macros/spin.macro`)
- **Function**: groove and variation; **colour**: violet: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; a script or take can give it a length
- **What moves**:
  - Space of the drums (perc, hats, clap) swings ±0.2 (sine) every 2 bars, each stem its own way

### AllPat
<a id="pattern-cycle"></a>

Every pattern button but the chords steps on every 4 bars, on the phrase

- **Where**: Ride · Mode 1 · top 7 (file `sc/macros/pattern-cycle.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 4 bars: Pattern of kick, sub and bass
  - every 4 bars: Pattern of the drums (perc, hats, clap)
  - every 4 bars: Pattern of the leads
  - every 4 bars: Pattern of texture and fx

### Wander
<a id="wander"></a>

Brightness and Space drift gently around where they are, each stem its own way, until stopped

- **Where**: Ride · Mode 1 · top 8 (file `sc/macros/wander.macro`)
- **Function**: groove and variation; **colour**: violet: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; a script or take can give it a length
- **What moves**:
  - Brightness of every stem swings ±0.12 (drift) every 2 bars, each stem its own way
  - Space of every stem swings ±0.1 (drift) every 4 bars, each stem its own way

### KckHit
<a id="kick-hit"></a>

Muted kick and sub land on the next phrase line, bright for a bar

- **Where**: Ride · Mode 1 · bottom 1 (file `sc/macros/kick-hit.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts on the next 4-bar phrase; 1 bar; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the kick and the sub in
  - Brightness of the kick and the sub up 0.3 over 1 16th

### BasHit
<a id="bass-hit"></a>

The muted bass lands on the next phrase line, bright for a bar

- **Where**: Ride · Mode 1 · bottom 2 (file `sc/macros/bass-hit.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts on the next 4-bar phrase; 1 bar; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the bass in
  - Brightness of the bass up 0.3 over 1 16th

### DrmHit
<a id="drm-hit"></a>

Muted the percussion land on the next phrase line, bright for a bar

- **Where**: Ride · Mode 1 · bottom 3 (file `sc/macros/drm-hit.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts on the next 4-bar phrase; 1 bar; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the drums (perc, hats, clap) in
  - Brightness of the drums (perc, hats, clap) up 0.3 over 1 16th

### KckCut
<a id="kick-cut"></a>

Kick and sub cut on the next phrase line

- **Where**: Ride · Mode 1 · bottom 4 (file `sc/macros/kick-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts on the next 4-bar phrase; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the kick and the sub out

### BasCut
<a id="bass-cut"></a>

The bass cuts on the next phrase line

- **Where**: Ride · Mode 1 · bottom 5 (file `sc/macros/bass-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts on the next 4-bar phrase; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the bass out

### DrmCut
<a id="drm-cut"></a>

The percussion thrown into Space for a bar, cut on the one; the tail rings

- **Where**: Ride · Mode 1 · bottom 6 (file `sc/macros/drm-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 1 bar; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Space of the drums (perc, hats, clap) up 0.4 over 1 bar (ease-in)
  - at 1 bar: the drums (perc, hats, clap) out

### OddPat
<a id="off-grid"></a>

Drums and texture change pattern every 3 bars, across the phrase

- **Where**: Ride · Mode 1 · bottom 7 (file `sc/macros/off-grid.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 12 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 3 bars: Pattern of the drums (perc, hats, clap)
  - every 3 bars from 2 bars: Pattern of texture and fx

## Ride, Mode 2

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | [PadSet](#pad-set) | [MelSet](#mel-set) | [FxSet](#fx-set) | [Breath](#breathe) | [Call](#call-answer) | [Octave](#octave) | [Tide](#tide) | [Swell](#swell) |
| bottom | [PadHit](#pad-hit) | [MelHit](#mel-hit) | [FxHit](#fx-hit) | [PadCut](#pad-cut) | [MelCut](#mel-cut) | [FxCut](#fx-cut) | [Morph](#morph) | Swap |

### PadSet
<a id="pad-set"></a>

Press, set keys, chords and pads with the faders (column 8 knob 3: glide), press again: the levels glide there

- **Where**: Ride · Mode 2 · top 1 (file `sc/macros/pad-set.macro`)
- **Function**: group levels; **colour**: mint → blue: a group's levels go where you set them
- **Timing**: arms now; the glide starts at the next bar
- **Shape it**: glide: knob 3 while armed
- **What moves**:
  - press: armed (it flashes)
  - move the faders of keys, chords and pads: the sound waits
  - press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### MelSet
<a id="mel-set"></a>

Press, set the leads with the faders (column 8 knob 3: glide), press again: the levels glide there

- **Where**: Ride · Mode 2 · top 2 (file `sc/macros/mel-set.macro`)
- **Function**: group levels; **colour**: mint → blue: a group's levels go where you set them
- **Timing**: arms now; the glide starts at the next bar
- **Shape it**: glide: knob 3 while armed
- **What moves**:
  - press: armed (it flashes)
  - move the faders of the leads: the sound waits
  - press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### FxSet
<a id="fx-set"></a>

Press, set texture and fx with the faders (column 8 knob 3: glide), press again: the levels glide there

- **Where**: Ride · Mode 2 · top 3 (file `sc/macros/fx-set.macro`)
- **Function**: group levels; **colour**: mint → blue: a group's levels go where you set them
- **Timing**: arms now; the glide starts at the next bar
- **Shape it**: glide: knob 3 while armed
- **What moves**:
  - press: armed (it flashes)
  - move the faders of texture and fx: the sound waits
  - press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### Breath
<a id="breathe"></a>

Pads and texture breathe in Level over 4 bars, taking turns, until stopped

- **Where**: Ride · Mode 2 · top 4 (file `sc/macros/breathe.macro`)
- **Function**: groove and variation; **colour**: violet: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; a script or take can give it a length
- **What moves**:
  - Level of keys, chords and pads swings ±0.2 (sine) every 4 bars
  - Level of texture and fx swings ±0.15 (sine) every 4 bars

### Call
<a id="call-answer"></a>

Lead and texture take turns every 2 bars

- **Where**: Ride · Mode 2 · top 5 (file `sc/macros/call-answer.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - texture and fx out
  - at 2 bars: texture and fx in
  - at 2 bars: the leads out
  - at 4 bars: texture and fx out
  - at 4 bars: the leads in
  - at 6 bars: texture and fx in
  - at 6 bars: the leads out
  - at 8 bars: the leads in

### Octave
<a id="octave"></a>

The bass and leads' second button: octave and lift

- **Where**: Ride · Mode 2 · top 6 (file `sc/macros/octave.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - button 2 of the bass
  - button 2 of the leads

### Tide
<a id="tide"></a>

Brightness rises and falls slowly, each stem in its own phase, until stopped

- **Where**: Ride · Mode 2 · top 7 (file `sc/macros/tide.macro`)
- **Function**: groove and variation; **colour**: violet: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; a script or take can give it a length
- **What moves**:
  - Brightness of everything but kick, sub and bass swings ±0.15 (sine) every 8 bars, each stem its own way

### Swell
<a id="swell"></a>

Space swells up and back down, the low end stays dry

- **Where**: Ride · Mode 2 · top 8 (file `sc/macros/swell.macro`)
- **Function**: groove and variation; **colour**: violet: the sound moves, the energy stays
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Space of the drums (perc, hats, clap) swells by 0.3 over 4 bars (ease-in)
  - Space of keys, chords and pads swells by 0.3 over 4 bars (ease-in)
  - Space of the leads swells by 0.3 over 4 bars (ease-in)
  - Space of texture and fx swells by 0.3 over 4 bars (ease-in)
  - at 4 bars: Space of the drums (perc, hats, clap) swells by -0.3 over 4 bars (ease-out)
  - at 4 bars: Space of keys, chords and pads swells by -0.3 over 4 bars (ease-out)
  - at 4 bars: Space of the leads swells by -0.3 over 4 bars (ease-out)
  - at 4 bars: Space of texture and fx swells by -0.3 over 4 bars (ease-out)

### PadHit
<a id="pad-hit"></a>

Muted keys, chords and strings land on the next phrase line, bright for a bar

- **Where**: Ride · Mode 2 · bottom 1 (file `sc/macros/pad-hit.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts on the next 4-bar phrase; 1 bar; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - keys, chords and pads in
  - Brightness of keys, chords and pads up 0.3 over 1 16th

### MelHit
<a id="mel-hit"></a>

Muted the leads land on the next phrase line, bright for a bar

- **Where**: Ride · Mode 2 · bottom 2 (file `sc/macros/mel-hit.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts on the next 4-bar phrase; 1 bar; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the leads in
  - Brightness of the leads up 0.3 over 1 16th

### FxHit
<a id="fx-hit"></a>

Muted the fx land on the next phrase line, bright for a bar

- **Where**: Ride · Mode 2 · bottom 3 (file `sc/macros/fx-hit.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts on the next 4-bar phrase; 1 bar; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - texture and fx in
  - Brightness of texture and fx up 0.3 over 1 16th

### PadCut
<a id="pad-cut"></a>

Keys, chords and strings thrown into Space for a bar, cut on the one; the tail rings

- **Where**: Ride · Mode 2 · bottom 4 (file `sc/macros/pad-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 1 bar; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Space of keys, chords and pads up 0.4 over 1 bar (ease-in)
  - at 1 bar: keys, chords and pads out

### MelCut
<a id="mel-cut"></a>

The leads thrown into Space for a bar, cut on the one; the tail rings

- **Where**: Ride · Mode 2 · bottom 5 (file `sc/macros/mel-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 1 bar; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Space of the leads up 0.4 over 1 bar (ease-in)
  - at 1 bar: the leads out

### FxCut
<a id="fx-cut"></a>

The fx thrown into Space for a bar, cut on the one; the tail rings

- **Where**: Ride · Mode 2 · bottom 6 (file `sc/macros/fx-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 1 bar; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Space of texture and fx up 0.4 over 1 bar (ease-in)
  - at 1 bar: texture and fx out

### Morph
<a id="morph"></a>

Each stem's third knob drifts on its own above the low end, until stopped

- **Where**: Ride · Mode 2 · bottom 7 (file `sc/macros/morph.macro`)
- **Function**: groove and variation; **colour**: violet: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; a script or take can give it a length
- **What moves**:
  - row 3 of everything but kick, sub and bass swings ±0.2 (drift) every 4 bars, each stem its own way

## Build & drop, Mode 1

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | [HatsUp](#hats-up) | [NoBass](#bass-out) | [Choke](#choke) | [Knock](#knock) | [Tense](#tension-rise) | [Dark](#dark) | [Sweep](#sweep) | [Build](#build-up) |
| bottom | [Hammer](#hammer) | [Surge](#surge) | [Roll](#snare-climb) | [Stutr](#stutter) | [Gap](#gap) | [Drop](#drop) | [Drop+](#double-drop) | Swap |

### HatsUp
<a id="hats-up"></a>

The hats step to their next pattern and brighten over 4 bars

- **Where**: Build & drop · Mode 1 · top 1 (file `sc/macros/hats-up.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Pattern of the hats
  - Brightness of the stems tagged swung / swing / shaker / hats (else the hats) up 0.3 over 4 bars (ease-in)

### NoBass
<a id="bass-out"></a>

Sub and bass leave for 4 bars, the kick plays on

- **Where**: Build & drop · Mode 1 · top 2 (file `sc/macros/bass-out.macro`)
- **Function**: tension; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the sub out
  - the bass out
  - at 4 bars: the sub in
  - at 4 bars: the bass in

### Choke
<a id="choke"></a>

Kick, sub and bass darken and sink over 8 bars; they snap back on the one

- **Where**: Build & drop · Mode 1 · top 3 (file `sc/macros/choke.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts on the next 4-bar phrase; 8 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Brightness of kick, sub and bass down 0.4 over 8 bars (ease-in)
  - Level of kick, sub and bass down 0.2 over 8 bars (ease-in)

### Knock
<a id="knock"></a>

Only the kick, with Tension climbing, for 4 bars; all back on the one

- **Where**: Build & drop · Mode 1 · top 4 (file `sc/macros/knock.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 4 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - only the kick
  - at 4 bars: the kick unsoloed
  - Tension up 0.3 over 4 bars (ease-in)

### Tense
<a id="tension-rise"></a>

Tension climbs slowly and stays

- **Where**: Build & drop · Mode 1 · top 5 (file `sc/macros/tension-rise.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Tension up 0.4 over 16 bars

### Dark
<a id="dark"></a>

Fog creeps in over 16 bars and stays: the mix sinks into the dark

- **Where**: Build & drop · Mode 1 · top 6 (file `sc/macros/dark.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog up 0.35 over 16 bars (ease-in)

### Sweep
<a id="sweep"></a>

A high-pass sweeps the low end away over 8 bars; it snaps back on the one

- **Where**: Build & drop · Mode 1 · top 7 (file `sc/macros/sweep.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts on the next 4-bar phrase; 8 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Thin to 0.7 over 8 bars (ease-in)

### Build
<a id="build-up"></a>

Thin, Tension and every Brightness rise; all snap back on the one

- **Where**: Build & drop · Mode 1 · top 8 (file `sc/macros/build-up.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts on the next 4-bar phrase; 8 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Thin to 0.6 over 8 bars (ease-in)
  - Tension to 0.8 over 8 bars (ease-in)
  - Brightness of every stem up 0.3 over 8 bars (ease-in)

### Hammer
<a id="hammer"></a>

Kick and clap hit harder, Tension steps up for 4 bars; back on the one

- **Where**: Build & drop · Mode 1 · bottom 1 (file `sc/macros/hammer.macro`)
- **Function**: peak; **colour**: red → white: the impact on the one
- **Timing**: starts at the next bar; 4 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Brightness of the kick up 0.3 over 1 bar (ease-out)
  - Brightness of the clap up 0.3 over 1 bar (ease-out)
  - Tension up 0.3 over 4 bars

### Surge
<a id="surge"></a>

The low end lands on the phrase, the drivers brighten and Tension steps up, and stay

- **Where**: Build & drop · Mode 1 · bottom 2 (file `sc/macros/surge.macro`)
- **Function**: energy up; **colour**: red → white: the impact on the one
- **Timing**: starts on the next 4-bar phrase; 2 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - kick, sub and bass in
  - Tension up 0.15 over 2 bars (ease-out)
  - Brightness of the stems of energy 4 or more up 0.15 over 2 bars (ease-out)

### Roll
<a id="snare-climb"></a>

Tension to the top in 4 bars, the roll climbs; snaps back on the one

- **Where**: Build & drop · Mode 1 · bottom 3 (file `sc/macros/snare-climb.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 4 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Tension to 1 over 4 bars (ease-in)

### Stutr
<a id="stutter"></a>

The whole track chops in 16ths for a bar: Fog and Thin slam shut on every off-16th

- **Where**: Build & drop · Mode 1 · bottom 4 (file `sc/macros/stutter.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog chops by 0.8 every 2 16ths (upward), for 1 bar
  - Thin chops by 0.5 every 2 16ths (upward), for 1 bar

### Gap
<a id="gap"></a>

Silence on the last beat of the bar: the one lands into a hole

- **Where**: Build & drop · Mode 1 · bottom 5 (file `sc/macros/gap.macro`)
- **Function**: tension; **colour**: red → white: the impact on the one
- **Timing**: starts at the next bar; 1 bar; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - at 11 16ths: Level of every stem to 0 over 1 16th (ease-out)

### Drop
<a id="drop"></a>

Break: the beat goes out for a bar and lands back on the one

- **Where**: Build & drop · Mode 1 · bottom 6 (file `sc/macros/drop.macro`)
- **Function**: peak; **colour**: red → white: the impact on the one
- **Timing**: starts at the next bar; 2 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Break on
  - at 1 bar: Break off

### Drop+
<a id="double-drop"></a>

Drop, and new patterns land with the beat on the one

- **Where**: Build & drop · Mode 1 · bottom 7 (file `sc/macros/double-drop.macro`)
- **Function**: peak; **colour**: red → white: the impact on the one
- **Timing**: starts at the next bar; 2 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Break on
  - at 1 bar: Break off
  - at 1 bar: Pattern of kick, sub and bass
  - at 1 bar: Pattern of the drums (perc, hats, clap)
  - at 1 bar: Pattern of the leads
  - at 1 bar: Pattern of texture and fx

## Build & drop, Mode 2

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | [Riser](#riser) | [Drone](#drone) | [Wind](#wind) | [Flare](#flare) | [Stab](#stab) | [Shout](#shout) | [Vortx](#vortex) | [Open](#open) |
| bottom | [Wide](#wide) | [Peak](#peak-hold) | [Climax](#climax) | [Rave](#rave) | [AllIn](#all-in) | [Burst](#burst) | [Rush](#rush) | Swap |

### Riser
<a id="riser"></a>

The texture rises: Level, Brightness and Space climb, cut on the one

- **Where**: Build & drop · Mode 2 · top 1 (file `sc/macros/riser.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 8 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Level of texture and fx up 0.3 over 8 bars (ease-in)
  - Brightness of texture and fx up 0.5 over 8 bars (ease-in)
  - Space of texture and fx up 0.3 over 8 bars (ease-in)

### Drone
<a id="drone"></a>

The held, warm stems swell in Level and Space over 16 bars, and stay

- **Where**: Build & drop · Mode 2 · top 2 (file `sc/macros/drone.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Level of the stems tagged strings / warm / airy / bowed / held (else keys, chords and pads) up 0.2 over 16 bars (ease-in)
  - Space of the stems tagged strings / warm / airy / bowed / held (else keys, chords and pads) up 0.3 over 16 bars (ease-in)

### Wind
<a id="wind"></a>

Noise, whooshes and risers come in and grow over 16 bars, and stay

- **Where**: Build & drop · Mode 2 · top 3 (file `sc/macros/wind.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the stems tagged riser / whoosh / noise / sweep / siren (else texture and fx) in
  - Level of the stems tagged riser / whoosh / noise / sweep / siren (else texture and fx) up 0.25 over 16 bars (ease-in)
  - Brightness of the stems tagged riser / whoosh / noise / sweep / siren (else texture and fx) up 0.3 over 16 bars (ease-in)

### Flare
<a id="flare"></a>

The accents, zaps and bells flare up on every second bar

- **Where**: Build & drop · Mode 2 · top 4 (file `sc/macros/flare.macro`)
- **Function**: peak; **colour**: pink → pale pink: the top, held
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the stems tagged accents / zap / metal / bell / drops (else texture and fx) in
  - every 2 bars: Level of the stems tagged accents / zap / metal / bell / drops (else texture and fx) swells by 0.35 over 1 16th (ease-out), for 1 beat
  - Space of the stems tagged accents / zap / metal / bell / drops (else texture and fx) up 0.2 over 1 bar

### Stab
<a id="stab"></a>

The stabs and brass flash brighter on every second bar

- **Where**: Build & drop · Mode 2 · top 5 (file `sc/macros/stab.macro`)
- **Function**: peak; **colour**: red → white: the impact on the one
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 2 bars: Brightness of the stems tagged stab / stabs / brass / acid (else keys, chords and pads) swells by 0.4 over 1 16th (ease-out), for 1 beat

### Shout
<a id="shout"></a>

The hook stems step forward: brighter, louder, more Space; back over 2 bars

- **Where**: Build & drop · Mode 2 · top 6 (file `sc/macros/shout.macro`)
- **Function**: peak; **colour**: pink → pale pink: the top, held
- **Timing**: starts at the next bar; 8 bars; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Brightness of the stems tagged brass / sequence / answer / guitar (else the leads) up 0.4 over 1 bar (ease-out)
  - Level of the stems tagged brass / sequence / answer / guitar (else the leads) up 0.15 over 1 bar
  - Space of the stems tagged brass / sequence / answer / guitar (else the leads) up 0.2 over 1 bar

### Vortx
<a id="vortex"></a>

Risers in, Space spins up on everything above the low end; cut on the one

- **Where**: Build & drop · Mode 2 · top 7 (file `sc/macros/vortex.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 4 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the stems tagged riser / whoosh / noise / sweep / siren (else texture and fx) in
  - Level of the stems tagged riser / whoosh / noise / sweep / siren (else texture and fx) up 0.3 over 4 bars (ease-in)
  - Space of everything but kick, sub and bass up 0.4 over 4 bars (ease-in)
  - Brightness of everything but kick, sub and bass swings ±0.15 (sine) every 1 beat, each stem its own way

### Open
<a id="open"></a>

Fog and Thin open in 2 bars, and stay: the full, clear sound

- **Where**: Build & drop · Mode 2 · top 8 (file `sc/macros/open.macro`)
- **Function**: peak; **colour**: pink → pale pink: the top, held
- **Timing**: starts at the next bar; 2 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog to 0 over 2 bars (ease-out)
  - Thin to 0 over 2 bars (ease-out)

### Wide
<a id="wide"></a>

Space opens on everything above the low end, and stays

- **Where**: Build & drop · Mode 2 · bottom 1 (file `sc/macros/wide.macro`)
- **Function**: peak; **colour**: pink → pale pink: the top, held
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Space of everything but kick, sub and bass up 0.25 over 4 bars

### Peak
<a id="peak-hold"></a>

Fog and Thin open, Tension and Brightness up; held until stopped

- **Where**: Build & drop · Mode 2 · bottom 2 (file `sc/macros/peak-hold.macro`)
- **Function**: peak; **colour**: pink → pale pink: the top, held
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; a script or take can give it a length
- **What moves**:
  - Fog to 0 over 4 bars (ease-out)
  - Thin to 0 over 4 bars (ease-out)
  - Tension up 0.3 over 4 bars (ease-out)
  - Brightness of every stem up 0.2 over 4 bars (ease-out)

### Climax
<a id="climax"></a>

Every stem in, Fog and Thin open, Tension and Brightness climb, and stay

- **Where**: Build & drop · Mode 2 · bottom 3 (file `sc/macros/climax.macro`)
- **Function**: peak; **colour**: pink → pale pink: the top, held
- **Timing**: starts on the next 4-bar phrase; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every stem in
  - every stem unsoloed
  - Break off
  - Fog to 0 over 1 bar (ease-out)
  - Thin to 0 over 1 bar (ease-out)
  - Tension to 0.5 over 8 bars
  - Brightness of every stem up 0.2 over 8 bars

### Rave
<a id="rave"></a>

Tension past the roll and every Brightness up over 8 bars, on the phrase, and stay

- **Where**: Build & drop · Mode 2 · bottom 4 (file `sc/macros/rave.macro`)
- **Function**: peak; **colour**: pink → pale pink: the top, held
- **Timing**: starts on the next 4-bar phrase; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Tension to 0.6 over 8 bars
  - Brightness of every stem up 0.25 over 8 bars

### AllIn
<a id="all-in"></a>

Every stem in on the phrase, solos and Break off

- **Where**: Build & drop · Mode 2 · bottom 5 (file `sc/macros/all-in.macro`)
- **Function**: peak; **colour**: green → mint: stems come in
- **Timing**: starts on the next 4-bar phrase; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every stem in
  - every stem unsoloed
  - Break off

### Burst
<a id="burst"></a>

The track chops in 16ths for a bar, the echo opens; back on the one

- **Where**: Build & drop · Mode 2 · bottom 6 (file `sc/macros/burst.macro`)
- **Function**: peak; **colour**: red → white: the impact on the one
- **Timing**: starts at the next bar; 1 bar; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog chops by 0.8 every 2 16ths (upward), for 1 bar
  - Thin chops by 0.5 every 2 16ths (upward), for 1 bar
  - Tension up 0.2 over 1 bar

### Rush
<a id="rush"></a>

The track pumps through a filter on the beat, then on the 8ths, into the next one

- **Where**: Build & drop · Mode 2 · bottom 7 (file `sc/macros/rush.macro`)
- **Function**: peak; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 2 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog ducks by 0.5 every 1 beat (upward), for 1 bar
  - at 1 bar: Fog ducks by 0.6 every 2 16ths (upward), for 1 bar
  - Level of everything but kick, sub and bass ducks by 0.5 every 1 beat, for 2 bars

## Break & return, Mode 1

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | [NoKick](#kick-out) | [HatsOn](#hats-only) | [LastK](#last-kick) | [Hush](#hush) | [Cathed](#cathedral) | [Under](#under) | [BrkDwn](#breakdown) | [Cool](#cool-down) |
| bottom | [Stack](#entrance) | [Peel](#strip-down) | [Fade+](#fade-in) | [Fade-](#fade-out) | [Dive](#filter-dive) | [Wash](#echo-throw) | [Echout](#echo-out) | Swap |

### NoKick
<a id="kick-out"></a>

Only the kick leaves, and comes back at the end

- **Where**: Break & return · Mode 1 · top 1 (file `sc/macros/kick-out.macro`)
- **Function**: break-down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the kick out
  - at 4 bars: the kick in

### HatsOn
<a id="hats-only"></a>

Only the hats play for 4 bars

- **Where**: Break & return · Mode 1 · top 2 (file `sc/macros/hats-only.macro`)
- **Function**: break-down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - only the hats
  - at 4 bars: the hats unsoloed

### LastK
<a id="last-kick"></a>

Only the kick plays, and after 4 bars it fades out

- **Where**: Break & return · Mode 1 · top 3 (file `sc/macros/last-kick.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - only the kick
  - at 4 bars: Level of the kick to 0 over 4 bars (ease-out)

### Hush
<a id="hush"></a>

Every Level drops for 4 bars, then comes back over 2

- **Where**: Break & return · Mode 1 · top 4 (file `sc/macros/hush.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 4 bars; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Level of every stem down 0.3 over 1 bar (ease-out)

### Cathed
<a id="cathedral"></a>

Space opens wide on everything above the low end; back over 4 bars

- **Where**: Break & return · Mode 1 · top 5 (file `sc/macros/cathedral.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 8 bars; every control it moved goes back where it was, over 4 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Space of everything but kick, sub and bass up 0.4 over 2 bars (ease-in)

### Under
<a id="under"></a>

Deep Fog for 8 bars: the track under water, clearing over 2

- **Where**: Break & return · Mode 1 · top 6 (file `sc/macros/under.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 8 bars; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog to 0.7 over 1 bar (ease-out)

### BrkDwn
<a id="breakdown"></a>

Drums and kick out, Space up, Fog in and open again; all back at the end

- **Where**: Break & return · Mode 1 · top 7 (file `sc/macros/breakdown.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts on the next 4-bar phrase; 8 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the drums (perc, hats, clap) out
  - the kick out
  - Space of keys, chords and pads up 0.3 over 4 bars (ease-out)
  - Space of the leads up 0.3 over 4 bars (ease-out)
  - Space of texture and fx up 0.3 over 4 bars (ease-out)
  - Fog up 0.25 over 2 bars (ease-out)
  - at 4 bars: Fog down 0.25 over 4 bars (ease-in)
  - at 8 bars: the drums (perc, hats, clap) in
  - at 8 bars: the kick in

### Cool
<a id="cool-down"></a>

Tension eases and a little Fog comes in, and stays

- **Where**: Break & return · Mode 1 · top 8 (file `sc/macros/cool-down.macro`)
- **Function**: energy down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Tension down 0.4 over 8 bars (ease-out)
  - Fog up 0.15 over 8 bars (ease-out)

### Stack
<a id="entrance"></a>

Muted stems come in one by one, kick first

- **Where**: Break & return · Mode 1 · bottom 1 (file `sc/macros/entrance.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 1 bar: the next muted stem in

### Peel
<a id="strip-down"></a>

The stems leave one by one, texture first, kick last

- **Where**: Break & return · Mode 1 · bottom 2 (file `sc/macros/strip-down.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 1 bar: the next playing stem out

### Fade+
<a id="fade-in"></a>

The master fades in

- **Where**: Break & return · Mode 1 · bottom 3 (file `sc/macros/fade-in.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the master to 0.8 over 8 bars (ease-in)

### Fade-
<a id="fade-out"></a>

The master fades out

- **Where**: Break & return · Mode 1 · bottom 4 (file `sc/macros/fade-out.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the master to 0 over 8 bars (ease-out)

### Dive
<a id="filter-dive"></a>

Fog dives in and every Brightness down, then all opens up again

- **Where**: Break & return · Mode 1 · bottom 5 (file `sc/macros/filter-dive.macro`)
- **Function**: break-down; **colour**: violet: the sound moves, the energy stays
- **Timing**: starts at the next bar; 2 bars; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog up 0.5 over 2 bars (ease-out)
  - Brightness of every stem to 0 over 2 bars (ease-out)

### Wash
<a id="echo-throw"></a>

Space thrown up on every stem but the low end for a bar, cut on the one

- **Where**: Break & return · Mode 1 · bottom 6 (file `sc/macros/echo-throw.macro`)
- **Function**: break-down; **colour**: violet: the sound moves, the energy stays
- **Timing**: starts at the next bar; 1 bar; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Space of the drums (perc, hats, clap) up 0.5 over 1 bar (ease-in)
  - Space of keys, chords and pads up 0.5 over 1 bar (ease-in)
  - Space of the leads up 0.5 over 1 bar (ease-in)
  - Space of texture and fx up 0.5 over 1 bar (ease-in)

### Echout
<a id="echo-out"></a>

The echo opens and everything above the low end fades into its tail; back on the one

- **Where**: Break & return · Mode 1 · bottom 7 (file `sc/macros/echo-out.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 4 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Tension up 0.4 over 1 bar (ease-out)
  - Level of everything but kick, sub and bass down 0.4 over 4 bars (ease-in)

## Break & return, Mode 2

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | [PadBed](#bed) | [Veil](#fog-veil) | [SoloPd](#solo-pad) | [SoloLd](#solo-lead) | [Glow](#glow) | [Float](#float) | [Gate](#pulse) | [Haze](#haze) |
| bottom | [Layer](#layer-up) | [Radio](#thin-out) | [Dawn](#dawn) | [Outro](#outro) | [Lift](#lift) | [Echo](#echo-spike) | [Reset](#reset) | Swap |

### PadBed
<a id="bed"></a>

Only harmony and texture play, with more Space; all back at the end

- **Where**: Break & return · Mode 2 · top 1 (file `sc/macros/bed.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 8 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - only keys, chords and pads
  - only texture and fx
  - Space of keys, chords and pads up 0.2 over 2 bars (ease-out)
  - Space of texture and fx up 0.2 over 2 bars (ease-out)
  - at 8 bars: keys, chords and pads unsoloed
  - at 8 bars: texture and fx unsoloed

### Veil
<a id="fog-veil"></a>

Harmony and lead leave, Fog and the texture's Space come in; all back at the end

- **Where**: Break & return · Mode 2 · top 2 (file `sc/macros/fog-veil.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 8 bars; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - keys, chords and pads out
  - the leads out
  - Fog up 0.35 over 2 bars (ease-out)
  - Space of texture and fx up 0.3 over 2 bars (ease-out)
  - at 8 bars: keys, chords and pads in
  - at 8 bars: the leads in

### SoloPd
<a id="solo-pad"></a>

Only keys, chords and pads play for 8 bars, on the phrase

- **Where**: Break & return · Mode 2 · top 3 (file `sc/macros/solo-pad.macro`)
- **Function**: break-down; **colour**: blue → dark: stems leave
- **Timing**: starts on the next 4-bar phrase; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - only keys, chords and pads
  - at 8 bars: keys, chords and pads unsoloed

### SoloLd
<a id="solo-lead"></a>

Only the leads play for 8 bars, on the phrase

- **Where**: Break & return · Mode 2 · top 4 (file `sc/macros/solo-lead.macro`)
- **Function**: break-down; **colour**: blue → dark: stems leave
- **Timing**: starts on the next 4-bar phrase; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - only the leads
  - at 8 bars: the leads unsoloed

### Glow
<a id="glow"></a>

The warm, held stems brighten and open, the rest darkens; back over 2 bars

- **Where**: Break & return · Mode 2 · top 5 (file `sc/macros/glow.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 8 bars; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Brightness of everything but keys, chords and pads down 0.2 over 2 bars
  - Brightness of the stems tagged strings / warm / airy / bowed / held (else keys, chords and pads) up 0.3 over 2 bars
  - Space of the stems tagged strings / warm / airy / bowed / held (else keys, chords and pads) up 0.2 over 2 bars

### Float
<a id="float"></a>

The low end leaves, the warm and wide stems open their Space; all back on the phrase

- **Where**: Break & return · Mode 2 · top 6 (file `sc/macros/float.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts on the next 4-bar phrase; 8 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - kick, sub and bass out
  - at 8 bars: kick, sub and bass in
  - Space of the stems tagged strings / warm / airy / bowed / held / wide / space (else keys, chords and pads) up 0.3 over 2 bars
  - Space of texture and fx up 0.3 over 2 bars

### Gate
<a id="pulse"></a>

The levels above the low end jump on every beat, like a gate, until stopped

- **Where**: Break & return · Mode 2 · top 7 (file `sc/macros/pulse.macro`)
- **Function**: groove and variation; **colour**: violet: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; a script or take can give it a length
- **What moves**:
  - Level of the drums (perc, hats, clap) swings ±0.3 (steps) every 1 beat
  - Level of keys, chords and pads swings ±0.3 (steps) every 1 beat
  - Level of the leads swings ±0.3 (steps) every 1 beat
  - Level of texture and fx swings ±0.3 (steps) every 1 beat

### Haze
<a id="haze"></a>

Space jumps on every beat and Brightness wanders fast, until stopped

- **Where**: Break & return · Mode 2 · top 8 (file `sc/macros/haze.macro`)
- **Function**: groove and variation; **colour**: violet: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; a script or take can give it a length
- **What moves**:
  - Space of the drums (perc, hats, clap) swings ±0.2 (steps) every 1 beat
  - Space of the leads swings ±0.2 (steps) every 1 beat
  - Space of texture and fx swings ±0.2 (steps) every 1 beat
  - Brightness of every stem swings ±0.15 (drift) every 1 bar

### Layer
<a id="layer-up"></a>

Muted stems come in one every 2 bars, on the phrase

- **Where**: Break & return · Mode 2 · bottom 1 (file `sc/macros/layer-up.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 2 bars: the next muted stem in

### Radio
<a id="thin-out"></a>

Thin rises slowly and stays: the low end recedes

- **Where**: Break & return · Mode 2 · bottom 2 (file `sc/macros/thin-out.macro`)
- **Function**: energy down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Thin up 0.35 over 16 bars

### Dawn
<a id="dawn"></a>

Fog and Thin close, then open over 16 bars: the track comes up from under water

- **Where**: Break & return · Mode 2 · bottom 3 (file `sc/macros/dawn.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog to 0.6 over 1 beat (hold)
  - Thin to 0.4 over 1 beat (hold)
  - at 1 bar: Fog to 0 over 15 bars (ease-in)
  - at 1 bar: Thin to 0 over 15 bars (ease-in)

### Outro
<a id="outro"></a>

Fog closes and the master fades out over 16 bars

- **Where**: Break & return · Mode 2 · bottom 4 (file `sc/macros/outro.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog up 0.6 over 16 bars (ease-in)
  - the master to 0 over 16 bars (ease-out)

### Lift
<a id="lift"></a>

Every Brightness rises, Fog and Thin open over 8 bars, and stay

- **Where**: Break & return · Mode 2 · bottom 5 (file `sc/macros/lift.macro`)
- **Function**: energy up; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Brightness of every stem up 0.2 over 8 bars (ease-in)
  - Fog to 0 over 8 bars
  - Thin to 0 over 8 bars

### Echo
<a id="echo-spike"></a>

Tension spikes on the last beat: an echo tail into the next bar

- **Where**: Break & return · Mode 2 · bottom 6 (file `sc/macros/echo-spike.macro`)
- **Function**: peak; **colour**: violet: the sound moves, the energy stays
- **Timing**: starts at the next bar; 1 bar; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - at 3 beats: Tension up 0.5 over 1 beat (ease-out)

### Reset
<a id="reset"></a>

Every knob to its default, mutes and Break off, bindings released

- **Where**: Break & return · Mode 2 · bottom 7 (file `sc/macros/reset.macro`)
- **Function**: reset; **colour**: white: everything back to its defaults
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every knob to its default, mutes, solos and Break off

## Not in a bank

### NoDrop
<a id="anti-drop"></a>

No drop: the low end and harmony stay out, the drums land alone; all in by bar 4

- Break on
- keys, chords and pads out
- at 2 bars: keys, chords and pads in
- at 4 bars: Break off

### Lights
<a id="lights"></a>

For one bar everything opens, Fog and Thin off, every Brightness up; back on the one

- Fog to 0 over 1 beat (ease-out)
- Thin to 0 over 1 beat (ease-out)
- Brightness of every stem up 0.4 over 1 beat (ease-out)

### Ping
<a id="ping"></a>

An echo blip on the last beat of every 4 bars

- every 4 bars from 3.75 bars: Tension swells by 0.4 over 1 16th (ease-out), for 1 beat

### Pump
<a id="pump"></a>

Everything above the low end ducks on every beat and swells back, in level and brightness, like a sidechain, until stopped

- Level of everything but kick, sub and bass ducks by 0.35 every 1 beat
- Brightness of everything but kick, sub and bass ducks by 0.2 every 1 beat
