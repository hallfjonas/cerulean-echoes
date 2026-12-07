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

Two buttons are held, not pressed, and are no macros. The bottom-right button of every page is **Swap**: hold it and
turn a column's knobs 1-3 to pick a stem, let go to swap it in at the next bar. **LFO** (top left of the FX & LFO page, the
page after Break & return, both modes): hold it, set the LFO with column 8's knobs (1 Rate, 2 Depth, 3 Shape), then move a stem's
knob 1-3 or Level fader: that control gets an LFO of the setting at that moment, which later settings do not change.
The LFO starts at the next bar and runs until released on the binding page (the small button opens it; Page ▲ / ▼ pick a
running binding, Mute/Select releases it).

How to read a label: `+` / `-` more or less of it, `No…` a part leaves for a while, `…Pat` a pattern change, a
group first (Kck, Bas, Drm, Pad, Mel, Fx) that group only.

## Ride

A groove section: groups come and go, the sound moves, nothing breaks the groove. LvlSet, Cut and the Pat buttons change who plays and what; the purple ones keep the sound moving.

### Colours on this page

| Colour | Means | Macros |
|---|---|---|
| yellow → lime | the rhythm changes, the energy stays | [KckPat](#kick-pat), [BasPat](#bass-pat), [DrmPat](#groove-shift), [PadPat](#pad-pat), [MelPat](#mel-pat), [FxPat](#fx-pat), [AllPat](#pattern-cycle), [Shuffl](#shuffle), [RegPat](#reg-pat), [Call](#call-answer), [Octave](#octave) |
| mint → blue | a group's levels go where you set them | [LvlSet](#level-set-1), [LvlSet](#level-set-2) |
| blue → dark | stems leave | [KckCut](#kick-cut), [BasCut](#bass-cut), [DrmCut](#drm-cut), [PadCut](#pad-cut), [MelCut](#mel-cut), [FxCut](#fx-cut) |
| purple | the sound moves, the energy stays | [Wander](#wander), [Spin](#spin), [Tide](#tide), [Breath](#breathe), [Swell](#swell), [Morph](#morph), [Pump](#pump) |
| white | everything back to its defaults | [Reset](#reset) |

### What to try when

| When | Try |
|---|---|
| Bring stems in or out smoothly: set the faders, press LvlSet | [LvlSet](#level-set-1), [LvlSet](#level-set-2) |
| Drop a group on the phrase line, bring it back later | [KckCut](#kick-cut), [BasCut](#bass-cut), [DrmCut](#drm-cut), [PadCut](#pad-cut), [MelCut](#mel-cut), [FxCut](#fx-cut) |
| Change the rhythm without breaking it | [KckPat](#kick-pat), [BasPat](#bass-pat), [DrmPat](#groove-shift), [PadPat](#pad-pat), [MelPat](#mel-pat), [FxPat](#fx-pat), [AllPat](#pattern-cycle), [RegPat](#reg-pat) |
| A quick fill or lift into the next phrase | [Shuffl](#shuffle), [Octave](#octave) |
| Lead and texture answer each other | [Call](#call-answer) |
| A static loop starts to feel alive | [Wander](#wander), [Tide](#tide), [Morph](#morph), [Breath](#breathe), [Spin](#spin) |
| The house pump | [Pump](#pump) |
| A wash of space into a change | [Swell](#swell) |

## Ride, Mode 1

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | [LvlSet](#level-set-1) | [Wander](#wander) | [Spin](#spin) | [KckPat](#kick-pat) | [BasPat](#bass-pat) | [DrmPat](#groove-shift) | – | [Reset](#reset) |
| bottom | [KckCut](#kick-cut) | [BasCut](#bass-cut) | [DrmCut](#drm-cut) | [PadCut](#pad-cut) | [MelCut](#mel-cut) | [FxCut](#fx-cut) | – | Swap |

### LvlSet
<a id="level-set-1"></a>

Every Mode 1 stem's Level glides to where its fader is (column 8 knob 3: glide). On a macro page the faders only set targets, so one press does it

- **Where**: Ride · Mode 1 · top 1 (file `sc/macros/level-set-1.macro`)
- **Function**: group levels; **colour**: mint → blue: a group's levels go where you set them
- **Timing**: a click or a press on a macro page glides from the next bar; elsewhere it arms first
- **Shape it**: glide: knob 3 while armed
- **What moves**:
  - press: armed (it flashes)
  - move the faders of the Mode 1 stems: the sound waits
  - press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### Wander
<a id="wander"></a>

Brightness (2-bar waves) and Space (4-bar waves) of every stem drift up to 30 % and 25 % around where you left them, each stem on its own random path: a static loop starts to breathe. Intensity scales the drift. Open.

- **Where**: Ride · Mode 1 · top 2 (file `sc/macros/wander.macro`)
- **Function**: groove and variation; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Brightness of every stem swings ±0.3 (drift) every 2 bars, each stem its own way
  - Space of every stem swings ±0.25 (drift) every 4 bars, each stem its own way

### Spin
<a id="spin"></a>

Space (reverb send) of every drum stem rises and falls up to 45 % every 2 bars, each stem in its own phase: the room circles round the beat. Intensity scales the swing. Open: runs until you press it again.

- **Where**: Ride · Mode 1 · top 3 (file `sc/macros/spin.macro`)
- **Function**: groove and variation; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Space of the drums (perc, hats, clap) swings ±0.45 (sine) every 2 bars, each stem its own way

### KckPat
<a id="kick-pat"></a>

Kick and sub change pattern on every 8-bar phrase

- **Where**: Ride · Mode 1 · top 4 (file `sc/macros/kick-pat.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 8 bars: Pattern of the kick and the sub

### BasPat
<a id="bass-pat"></a>

The bass changes pattern on every 8-bar phrase

- **Where**: Ride · Mode 1 · top 5 (file `sc/macros/bass-pat.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 8 bars: Pattern of the bass

### DrmPat
<a id="groove-shift"></a>

The drums change pattern on every 8-bar phrase

- **Where**: Ride · Mode 1 · top 6 (file `sc/macros/groove-shift.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 8 bars: Pattern of the drums (perc, hats, clap)

### Reset
<a id="reset"></a>

Every knob to its default, mutes and Break off, bindings released

- **Where**: every page · Mode 1 and 2 · top 8 (file `sc/macros/reset.macro`)
- **Function**: reset; **colour**: white: everything back to its defaults
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every knob to its default, mutes, solos and Break off

### KckCut
<a id="kick-cut"></a>

Kick and sub cut on the next phrase line; press again: back on the next phrase line

- **Where**: Ride · Mode 1 · bottom 1 (file `sc/macros/kick-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts on the next 4-bar phrase; open; press it again: what it muted or soloed comes back on the next 4-bar phrase
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - the kick and the sub out

### BasCut
<a id="bass-cut"></a>

The bass cuts on the next phrase line; press again: back on the next phrase line

- **Where**: Ride · Mode 1 · bottom 2 (file `sc/macros/bass-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts on the next 4-bar phrase; open; press it again: what it muted or soloed comes back on the next 4-bar phrase
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - the bass out

### DrmCut
<a id="drm-cut"></a>

The percussion thrown into Space for a bar, cut on the one, the tail rings; press again: back on the next phrase line

- **Where**: Ride · Mode 1 · bottom 3 (file `sc/macros/drm-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; open; press it again: what it muted or soloed comes back at the next bar
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Space of the drums (perc, hats, clap) up 0.4 over 1 bar (ease-in)
  - at 1 bar: the drums (perc, hats, clap) out

### PadCut
<a id="pad-cut"></a>

Keys, chords and strings thrown into Space for a bar, cut on the one, the tail rings; press again: back on the next phrase line

- **Where**: Ride · Mode 1 · bottom 4 (file `sc/macros/pad-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; open; press it again: what it muted or soloed comes back at the next bar
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Space of keys, chords and pads up 0.4 over 1 bar (ease-in)
  - at 1 bar: keys, chords and pads out

### MelCut
<a id="mel-cut"></a>

The leads thrown into Space for a bar, cut on the one, the tail rings; press again: back on the next phrase line

- **Where**: Ride · Mode 1 · bottom 5 (file `sc/macros/mel-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; open; press it again: what it muted or soloed comes back at the next bar
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Space of the leads up 0.4 over 1 bar (ease-in)
  - at 1 bar: the leads out

### FxCut
<a id="fx-cut"></a>

The fx thrown into Space for a bar, cut on the one, the tail rings; press again: back on the next phrase line

- **Where**: Ride · Mode 1 · bottom 6 (file `sc/macros/fx-cut.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; open; press it again: what it muted or soloed comes back at the next bar
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Space of texture and fx up 0.4 over 1 bar (ease-in)
  - at 1 bar: texture and fx out

## Ride, Mode 2

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | [LvlSet](#level-set-2) | [Tide](#tide) | [Breath](#breathe) | [PadPat](#pad-pat) | [MelPat](#mel-pat) | [FxPat](#fx-pat) | [AllPat](#pattern-cycle) | [Reset](#reset) |
| bottom | [Swell](#swell) | [Morph](#morph) | [Pump](#pump) | [Shuffl](#shuffle) | [RegPat](#reg-pat) | [Call](#call-answer) | [Octave](#octave) | Swap |

### LvlSet
<a id="level-set-2"></a>

Every Mode 2 stem's Level glides to where its fader is (column 8 knob 3: glide). On a macro page the faders only set targets, so one press does it

- **Where**: Ride · Mode 2 · top 1 (file `sc/macros/level-set-2.macro`)
- **Function**: group levels; **colour**: mint → blue: a group's levels go where you set them
- **Timing**: a click or a press on a macro page glides from the next bar; elsewhere it arms first
- **Shape it**: glide: knob 3 while armed
- **What moves**:
  - press: armed (it flashes)
  - move the faders of the Mode 2 stems: the sound waits
  - press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### Tide
<a id="tide"></a>

Brightness of every stem above the low end rises and falls in slow 8-bar waves (30 %), each stem a different phase: the filters open and close like waves, never all at once. Open.

- **Where**: Ride · Mode 2 · top 2 (file `sc/macros/tide.macro`)
- **Function**: groove and variation; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Brightness of everything but kick, sub and bass swings ±0.3 (sine) every 8 bars, each stem its own way

### Breath
<a id="breathe"></a>

Level of the pads and chords rises and falls over 4 bars, the texture the other way half a wave later: they take turns, and the harmony seems to breathe. Open.

- **Where**: Ride · Mode 2 · top 3 (file `sc/macros/breathe.macro`)
- **Function**: groove and variation; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Level of keys, chords and pads swings ±0.2 (sine) every 4 bars
  - Level of texture and fx swings ±0.15 (sine) every 4 bars

### PadPat
<a id="pad-pat"></a>

Keys, chords and strings change pattern on every 8-bar phrase

- **Where**: Ride · Mode 2 · top 4 (file `sc/macros/pad-pat.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 8 bars: Pattern of keys, chords and pads

### MelPat
<a id="mel-pat"></a>

The leads change pattern on every 8-bar phrase

- **Where**: Ride · Mode 2 · top 5 (file `sc/macros/mel-pat.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 8 bars: Pattern of the leads

### FxPat
<a id="fx-pat"></a>

The fx change pattern on every 8-bar phrase

- **Where**: Ride · Mode 2 · top 6 (file `sc/macros/fx-pat.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 8 bars: Pattern of texture and fx

### AllPat
<a id="pattern-cycle"></a>

Every pattern button but the chords steps on every 4 bars, on the phrase

- **Where**: Ride · Mode 2 · top 7 (file `sc/macros/pattern-cycle.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 4 bars: Pattern of kick, sub and bass
  - every 4 bars: Pattern of the drums (perc, hats, clap)
  - every 4 bars: Pattern of the leads
  - every 4 bars: Pattern of texture and fx

### Reset
<a id="reset"></a>

Every knob to its default, mutes and Break off, bindings released

- **Where**: every page · Mode 1 and 2 · top 8 (file `sc/macros/reset.macro`)
- **Function**: reset; **colour**: white: everything back to its defaults
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every knob to its default, mutes, solos and Break off

### Swell
<a id="swell"></a>

Space of drums, harmony, leads and texture swells up over 4 bars and falls back over 4: one slow wash of reverb (up to 55 % more Space), the low end stays dry. A swell into a change.

- **Where**: Ride · Mode 2 · bottom 1 (file `sc/macros/swell.macro`)
- **Function**: groove and variation; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Space of the drums (perc, hats, clap) swells by 0.55 over 4 bars (ease-in)
  - Space of keys, chords and pads swells by 0.55 over 4 bars (ease-in)
  - Space of the leads swells by 0.55 over 4 bars (ease-in)
  - Space of texture and fx swells by 0.55 over 4 bars (ease-in)
  - at 4 bars: Space of the drums (perc, hats, clap) swells by -0.55 over 4 bars (ease-out)
  - at 4 bars: Space of keys, chords and pads swells by -0.55 over 4 bars (ease-out)
  - at 4 bars: Space of the leads swells by -0.55 over 4 bars (ease-out)
  - at 4 bars: Space of texture and fx swells by -0.55 over 4 bars (ease-out)

### Morph
<a id="morph"></a>

Row 3 of every stem above the low end (each stem's own character knob) drifts slowly on its own path, up to 20 % each way: the sound changes colour without a pattern. Open.

- **Where**: Ride · Mode 2 · bottom 2 (file `sc/macros/morph.macro`)
- **Function**: groove and variation; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - row 3 of everything but kick, sub and bass swings ±0.2 (drift) every 4 bars, each stem its own way

### Pump
<a id="pump"></a>

Everything above the low end ducks on every beat and swells back, in Level (60 %) and Brightness (35 %): the sidechain pump of house. Kick, sub and bass stay solid. Intensity scales the duck. Open: until you press it again.

- **Where**: Ride · Mode 2 · bottom 3 (file `sc/macros/pump.macro`)
- **Function**: groove and variation; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Level of everything but kick, sub and bass ducks by 0.6 every 1 beat
  - Brightness of everything but kick, sub and bass ducks by 0.35 every 1 beat

### Shuffl
<a id="shuffle"></a>

Holds button 2 of the drum stems while it runs: each plays its add-on (roll, fill, open hats) while the pattern stays. 4 bars, or open until pressed again (column 8 knob 1).

- **Where**: Ride · Mode 2 · bottom 4 (file `sc/macros/shuffle.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - holds button 2 of the drums (perc, hats, clap) until the end

### RegPat
<a id="reg-pat"></a>

Drums and texture step to their next pattern together, every 4 bars on the grid (hold it, column 8 knob 2: every 1-8 bars). 16 bars or open, from the next phrase.

- **Where**: Ride · Mode 2 · bottom 5 (file `sc/macros/reg-pat.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 4 bars: Pattern of the drums (perc, hats, clap)
  - every 4 bars: Pattern of texture and fx

### Call
<a id="call-answer"></a>

Groups take turns, 2 bars each: the group whose turn it is plays, the other groups drop out (call and answer). Lead and texture unless you set the groups: hold Call and touch a stem's knob 1, 2 or 3 to put it into group 1, 2 or 3. 8 bars from the next phrase; everyone is back at the end.

- **Where**: Ride · Mode 2 · bottom 6 (file `sc/macros/call-answer.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts on the next 4-bar phrase; 8 bars; every stem it muted comes back
- **Shape it**: hold its button: column 8 knob 1 (Fog) sets how long it runs (open: until pressed again), knob 2 (Thin) how long a turn is
- **What moves**:
  - groups take turns, 2 bars each: 1 the leads, 2 texture and fx
  - the group whose turn it is plays, the other groups are out; stems in no group play on
  - hold it and touch a stem's knob 1, 2 or 3: that stem joins group 1, 2 or 3 (the first touch starts new groups)

### Octave
<a id="octave"></a>

Holds button 2 of the bass and the leads while it runs: the octave jump or lift add-on each stem has. 1 bar, or open until pressed again (column 8 knob 1).

- **Where**: Ride · Mode 2 · bottom 7 (file `sc/macros/octave.macro`)
- **Function**: groove and variation; **colour**: yellow → lime: the rhythm changes, the energy stays
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - holds button 2 of the bass until the end
  - holds button 2 of the leads until the end

## Build & drop

From the first rise to the landing and the peak. Orange is the build, red the hit on the one, pink the top held after it. A typical run: Tense or Drone 16 bars out, Build 8 bars out, Roll or Vortx for the last 4, Drop on the one, Peak or Climax to hold it.

### Colours on this page

| Colour | Means | Macros |
|---|---|---|
| orange → red | tension builds toward a moment | [HatsUp](#hats-up), [Choke](#choke), [Knock](#knock), [Tense](#tension-rise), [Dark](#dark), [Build](#build-up), [Stutr](#stutter), [Roll](#snare-climb), [Riser](#riser), [Drone](#drone), [Wind](#wind), [Vortx](#vortex), [Rush](#rush), [Sweep](#sweep) |
| red → white | the impact on the one | [Hammer](#hammer), [Surge](#surge), [Drop+](#double-drop), [Drop](#drop), [Gap](#gap), [Stab](#stab), [Burst](#burst) |
| pink → pale pink | the top, held | [Flare](#flare), [Shout](#shout), [Wide](#wide), [Peak](#peak-hold), [Climax](#climax) |
| green → mint | stems come in | [AllIn](#all-in) |
| white | everything back to its defaults | [Reset](#reset) |

### What to try when

| When | Try |
|---|---|
| 16 bars out: the long, slow build | [Tense](#tension-rise), [Dark](#dark), [Drone](#drone), [Wind](#wind) |
| 8 bars out: everything rises together | [Build](#build-up), [Sweep](#sweep), [Choke](#choke), [Riser](#riser) |
| The last 4 bars: the roll | [Roll](#snare-climb), [HatsUp](#hats-up), [Knock](#knock), [Vortx](#vortex) |
| The last bar: stutter into the one | [Stutr](#stutter), [Rush](#rush), [Gap](#gap) |
| The landing on the one | [Drop](#drop), [Drop+](#double-drop), [Hammer](#hammer), [Surge](#surge), [Burst](#burst) |
| Hold the top after the drop | [Wide](#wide), [Peak](#peak-hold), [Climax](#climax) |
| Colour on the top: accents and the hook | [Flare](#flare), [Stab](#stab), [Shout](#shout) |
| Everything back in at once | [AllIn](#all-in) |

## Build & drop, Mode 1

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | – | [HatsUp](#hats-up) | [Choke](#choke) | [Knock](#knock) | [Tense](#tension-rise) | [Dark](#dark) | [Build](#build-up) | [Reset](#reset) |
| bottom | [Hammer](#hammer) | [Surge](#surge) | [Drop+](#double-drop) | [Drop](#drop) | [Gap](#gap) | [Stutr](#stutter) | [Roll](#snare-climb) | Swap |

### HatsUp
<a id="hats-up"></a>

The hats step to their next pattern and brighten over 4 bars

- **Where**: Build & drop · Mode 1 · top 2 (file `sc/macros/hats-up.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Pattern of the hats
  - Brightness of the stems tagged swung / swing / shaker / hats (else the hats) up 0.3 over 4 bars (ease-in)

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

### Build
<a id="build-up"></a>

Thin, Tension and every Brightness rise; all snap back on the one with a crash

- **Where**: Build & drop · Mode 1 · top 7 (file `sc/macros/build-up.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts on the next 4-bar phrase; 8 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Thin to 0.6 over 8 bars (ease-in)
  - Tension up 0.4 over 8 bars (ease-in)
  - Brightness of every stem up 0.3 over 8 bars (ease-in)
  - at 8 bars: plays tr909/cr-00.wav on the master, on the bar itself

### Reset
<a id="reset"></a>

Every knob to its default, mutes and Break off, bindings released

- **Where**: every page · Mode 1 and 2 · top 8 (file `sc/macros/reset.macro`)
- **Function**: reset; **colour**: white: everything back to its defaults
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every knob to its default, mutes, solos and Break off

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

### Drop+
<a id="double-drop"></a>

Drop, and new patterns land with the beat on the one

- **Where**: Build & drop · Mode 1 · bottom 3 (file `sc/macros/double-drop.macro`)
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

### Drop
<a id="drop"></a>

Break: the beat goes out for a bar and lands back on the one

- **Where**: Build & drop · Mode 1 · bottom 4 (file `sc/macros/drop.macro`)
- **Function**: peak; **colour**: red → white: the impact on the one
- **Timing**: starts at the next bar; 2 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Break on
  - at 1 bar: Break off

### Gap
<a id="gap"></a>

Silence on the last beat of the bar: the one lands into a hole

- **Where**: Build & drop · Mode 1 · bottom 5 (file `sc/macros/gap.macro`)
- **Function**: tension; **colour**: red → white: the impact on the one
- **Timing**: starts at the next bar; 1 bar; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - at 11 16ths: Level of every stem to 0 over 1 16th (ease-out)

### Stutr
<a id="stutter"></a>

The whole track chops in 16ths for a bar: Fog and Thin slam shut on every off-16th

- **Where**: Build & drop · Mode 1 · bottom 6 (file `sc/macros/stutter.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog chops by 0.8 every 2 16ths (upward), for 1 bar
  - Thin chops by 0.5 every 2 16ths (upward), for 1 bar

### Roll
<a id="snare-climb"></a>

Tension to the top in 4 bars, the roll climbs; snaps back on the one

- **Where**: Build & drop · Mode 1 · bottom 7 (file `sc/macros/snare-climb.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 4 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Tension to 1 over 4 bars (ease-in)

## Build & drop, Mode 2

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | [Riser](#riser) | [Drone](#drone) | [Wind](#wind) | [Vortx](#vortex) | [Rush](#rush) | [Sweep](#sweep) | [Flare](#flare) | [Reset](#reset) |
| bottom | [Stab](#stab) | [Burst](#burst) | [AllIn](#all-in) | [Shout](#shout) | [Wide](#wide) | [Peak](#peak-hold) | [Climax](#climax) | Swap |

### Riser
<a id="riser"></a>

The texture rises: Level, Brightness and Space climb, cut on the one; hold it and touch knobs to pick stems and phases

- **Where**: Build & drop · Mode 2 · top 1 (file `sc/macros/riser.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 8 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves, by default 50% (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - hold it and touch a stem's knob 1, 2 or 3: that stem rises in phase 1 (long: the whole length), 2 (half) or 3 (a quarter); every phase ends on the last bar (the first touch starts new picks)
  - no stem picked: Level of texture and fx to 1 over 8 bars (ease-in); Brightness of texture and fx up 1 over 8 bars (ease-in); Space of texture and fx up 0.6 over 8 bars (ease-in)

### Drone
<a id="drone"></a>

The held, warm stems swell in Level and Space and stay; hold it and touch knobs to pick stems and phases

- **Where**: Build & drop · Mode 2 · top 2 (file `sc/macros/drone.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves, by default 50% (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - hold it and touch a stem's knob 1, 2 or 3: that stem rises in phase 1 (long: the whole length), 2 (half) or 3 (a quarter); every phase ends on the last bar (the first touch starts new picks)
  - no stem picked: Level of the stems tagged strings / warm / airy / bowed / held (else keys, chords and pads) to 1 over 16 bars (ease-in); Space of the stems tagged strings / warm / airy / bowed / held (else keys, chords and pads) up 0.6 over 16 bars (ease-in)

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

### Vortx
<a id="vortex"></a>

Risers in, Space spins up on everything above the low end; cut on the one

- **Where**: Build & drop · Mode 2 · top 4 (file `sc/macros/vortex.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 4 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the stems tagged riser / whoosh / noise / sweep / siren (else texture and fx) in
  - Level of the stems tagged riser / whoosh / noise / sweep / siren (else texture and fx) up 0.3 over 4 bars (ease-in)
  - Space of everything but kick, sub and bass up 0.4 over 4 bars (ease-in)
  - Brightness of everything but kick, sub and bass swings ±0.15 (sine) every 1 beat, each stem its own way

### Rush
<a id="rush"></a>

The track pumps through a filter on the beat, then on the 8ths, into the next one

- **Where**: Build & drop · Mode 2 · top 5 (file `sc/macros/rush.macro`)
- **Function**: peak; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 2 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog ducks by 0.5 every 1 beat (upward), for 1 bar
  - at 1 bar: Fog ducks by 0.6 every 2 16ths (upward), for 1 bar
  - Level of everything but kick, sub and bass ducks by 0.5 every 1 beat, for 2 bars

### Sweep
<a id="sweep"></a>

A high-pass sweeps the low end away over 8 bars; it snaps back on the one

- **Where**: Build & drop · Mode 2 · top 6 (file `sc/macros/sweep.macro`)
- **Function**: tension; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts on the next 4-bar phrase; 8 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Thin to 0.7 over 8 bars (ease-in)

### Flare
<a id="flare"></a>

The accents, zaps and bells flare up on every second bar

- **Where**: Build & drop · Mode 2 · top 7 (file `sc/macros/flare.macro`)
- **Function**: peak; **colour**: pink → pale pink: the top, held
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - the stems tagged accents / zap / metal / bell / drops (else texture and fx) in
  - every 2 bars: Level of the stems tagged accents / zap / metal / bell / drops (else texture and fx) swells by 0.35 over 1 16th (ease-out), for 1 beat
  - Space of the stems tagged accents / zap / metal / bell / drops (else texture and fx) up 0.2 over 1 bar

### Reset
<a id="reset"></a>

Every knob to its default, mutes and Break off, bindings released

- **Where**: every page · Mode 1 and 2 · top 8 (file `sc/macros/reset.macro`)
- **Function**: reset; **colour**: white: everything back to its defaults
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every knob to its default, mutes, solos and Break off

### Stab
<a id="stab"></a>

The stabs and brass flash brighter on every second bar

- **Where**: Build & drop · Mode 2 · bottom 1 (file `sc/macros/stab.macro`)
- **Function**: peak; **colour**: red → white: the impact on the one
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 2 bars: Brightness of the stems tagged stab / stabs / brass / acid (else keys, chords and pads) swells by 0.4 over 1 16th (ease-out), for 1 beat

### Burst
<a id="burst"></a>

The track chops in 16ths for a bar, the echo opens; back on the one

- **Where**: Build & drop · Mode 2 · bottom 2 (file `sc/macros/burst.macro`)
- **Function**: peak; **colour**: red → white: the impact on the one
- **Timing**: starts at the next bar; 1 bar; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog chops by 0.8 every 2 16ths (upward), for 1 bar
  - Thin chops by 0.5 every 2 16ths (upward), for 1 bar
  - Tension up 0.2 over 1 bar

### AllIn
<a id="all-in"></a>

Every stem in on the phrase, solos and Break off

- **Where**: Build & drop · Mode 2 · bottom 3 (file `sc/macros/all-in.macro`)
- **Function**: peak; **colour**: green → mint: stems come in
- **Timing**: starts on the next 4-bar phrase; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every stem in
  - every stem unsoloed
  - Break off

### Shout
<a id="shout"></a>

The hook stems step forward: brighter, louder, more Space; back over 2 bars

- **Where**: Build & drop · Mode 2 · bottom 4 (file `sc/macros/shout.macro`)
- **Function**: peak; **colour**: pink → pale pink: the top, held
- **Timing**: starts at the next bar; 8 bars; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Brightness of the stems tagged brass / sequence / answer / guitar (else the leads) up 0.4 over 1 bar (ease-out)
  - Level of the stems tagged brass / sequence / answer / guitar (else the leads) up 0.15 over 1 bar
  - Space of the stems tagged brass / sequence / answer / guitar (else the leads) up 0.2 over 1 bar

### Wide
<a id="wide"></a>

Space opens on everything above the low end, and stays

- **Where**: Build & drop · Mode 2 · bottom 5 (file `sc/macros/wide.macro`)
- **Function**: peak; **colour**: pink → pale pink: the top, held
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Space of everything but kick, sub and bass up 0.25 over 4 bars

### Peak
<a id="peak-hold"></a>

Fog and Thin open, Tension and Brightness up; held until stopped

- **Where**: Build & drop · Mode 2 · bottom 6 (file `sc/macros/peak-hold.macro`)
- **Function**: peak; **colour**: pink → pale pink: the top, held
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Fog to 0 over 4 bars (ease-out)
  - Thin to 0 over 4 bars (ease-out)
  - Tension up 0.3 over 4 bars (ease-out)
  - Brightness of every stem up 0.2 over 4 bars (ease-out)

### Climax
<a id="climax"></a>

Every stem in, Fog and Thin open, Tension and Brightness climb, and stay

- **Where**: Build & drop · Mode 2 · bottom 7 (file `sc/macros/climax.macro`)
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

## Break & return

Take the track apart, sit in the break, bring it back. Blue is stems leaving, cyan the energy settling with everything still there, green stems returning, purple movement inside the break, white a clean slate. The set's ends are here too: Fade-, Outro, Dawn.

### Colours on this page

| Colour | Means | Macros |
|---|---|---|
| orange → red | tension builds toward a moment | [Lift](#lift) |
| green → mint | stems come in | [Fade+](#fade-in), [Stack](#entrance), [Dawn](#dawn) |
| blue → dark | stems leave | [HatsOn](#hats-only), [SoloPd](#solo-pad), [SoloLd](#solo-lead), [Peel](#strip-down), [Fade-](#fade-out), [LastK](#last-kick), [Outro](#outro) |
| cyan → teal | the energy settles, space opens | [Hush](#hush), [BrkDwn](#breakdown), [Cool](#cool-down), [Echout](#echo-out), [PadBed](#bed), [Veil](#fog-veil), [Float](#float) |
| purple | the sound moves, the energy stays | [Dive](#filter-dive), [Wash](#echo-throw), [Gate](#pulse), [Haze](#haze), [Echo](#echo-spike) |
| white | everything back to its defaults | [Reset](#reset) |

### What to try when

| When | Try |
|---|---|
| Strip to a skeleton | [HatsOn](#hats-only), [Peel](#strip-down), [SoloPd](#solo-pad), [SoloLd](#solo-lead) |
| Sit in the break: the energy settles, the stems stay | [Hush](#hush), [BrkDwn](#breakdown), [PadBed](#bed), [Veil](#fog-veil), [Float](#float), [Echout](#echo-out), [Cool](#cool-down) |
| Keep a break moving | [Dive](#filter-dive), [Wash](#echo-throw), [Echo](#echo-spike), [Haze](#haze), [Gate](#pulse) |
| Bring the track back | [Stack](#entrance), [Dawn](#dawn), [Fade+](#fade-in), [Lift](#lift) |
| End the set or the scene | [Fade-](#fade-out), [Outro](#outro), [LastK](#last-kick) |
| A clean slate | [Reset](#reset) |

## Break & return, Mode 1

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | – | [HatsOn](#hats-only) | [SoloPd](#solo-pad) | [SoloLd](#solo-lead) | [Hush](#hush) | [BrkDwn](#breakdown) | [Cool](#cool-down) | [Reset](#reset) |
| bottom | [Peel](#strip-down) | [Fade-](#fade-out) | [Fade+](#fade-in) | [Stack](#entrance) | [Echout](#echo-out) | [Dive](#filter-dive) | [Wash](#echo-throw) | Swap |

### HatsOn
<a id="hats-only"></a>

Only the hats play until pressed again; a configured length ends it

- **Where**: Break & return · Mode 1 · top 2 (file `sc/macros/hats-only.macro`)
- **Function**: break-down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; open; press it again: what it muted or soloed comes back at the next bar
- **Shape it**: hold its button: column 8 knob 1 sets a length (own: until pressed again), knob 2 the cue (when it starts: own, 1, 2, 4 or 8 bars)
- **What moves**:
  - only the hats

### SoloPd
<a id="solo-pad"></a>

Only keys, chords and pads play for 8 bars, on the phrase

- **Where**: Break & return · Mode 1 · top 3 (file `sc/macros/solo-pad.macro`)
- **Function**: break-down; **colour**: blue → dark: stems leave
- **Timing**: starts on the next 4-bar phrase; 8 bars; what it changed stays
- **Shape it**: hold its button: column 8 knob 1 sets the length, knob 2 the cue (when it starts: own, 1, 2, 4 or 8 bars)
- **What moves**:
  - only keys, chords and pads
  - at 8 bars: keys, chords and pads unsoloed

### SoloLd
<a id="solo-lead"></a>

Only the leads play for 8 bars, on the phrase

- **Where**: Break & return · Mode 1 · top 4 (file `sc/macros/solo-lead.macro`)
- **Function**: break-down; **colour**: blue → dark: stems leave
- **Timing**: starts on the next 4-bar phrase; 8 bars; what it changed stays
- **Shape it**: hold its button: column 8 knob 1 sets the length, knob 2 the cue (when it starts: own, 1, 2, 4 or 8 bars)
- **What moves**:
  - only the leads
  - at 8 bars: the leads unsoloed

### Hush
<a id="hush"></a>

Every Level (held: the touched stems') drops for 4 bars, then comes back over 2

- **Where**: Break & return · Mode 1 · top 5 (file `sc/macros/hush.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 4 bars; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - hold it and touch stems' knobs: it acts on those stems together instead (the first touch starts a new pick)
  - Level of every stem down 0.3 over 1 bar (ease-out)

### BrkDwn
<a id="breakdown"></a>

Drums and kick out, Space up, Fog in and open again; all back at the end

- **Where**: Break & return · Mode 1 · top 6 (file `sc/macros/breakdown.macro`)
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

- **Where**: Break & return · Mode 1 · top 7 (file `sc/macros/cool-down.macro`)
- **Function**: energy down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Tension down 0.4 over 8 bars (ease-out)
  - Fog up 0.15 over 8 bars (ease-out)

### Reset
<a id="reset"></a>

Every knob to its default, mutes and Break off, bindings released

- **Where**: every page · Mode 1 and 2 · top 8 (file `sc/macros/reset.macro`)
- **Function**: reset; **colour**: white: everything back to its defaults
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every knob to its default, mutes, solos and Break off

### Peel
<a id="strip-down"></a>

The stems leave one by one, texture first, kick last; held, touched stems leave in that order

- **Where**: Break & return · Mode 1 · bottom 1 (file `sc/macros/strip-down.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: hold its button: column 8 knob 1 sets the length, knob 2 drop or fade
- **What moves**:
  - hold it and touch stems' knobs: those stems leave in the order touched (the first touch starts a new pick); knob 2 picks drop (each cut in turn) or fade (each fades out once the one before has gone); no stem picked: every 1 bar: the next playing stem out

### Fade-
<a id="fade-out"></a>

The master fades out; held, the touched stems fade out and mute instead

- **Where**: Break & return · Mode 1 · bottom 2 (file `sc/macros/fade-out.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - hold it and touch stems' knobs: it acts on those stems together instead (the first touch starts a new pick); a fade on the master fades their Levels instead (out: then muted, the Level back; in: muted ones come in from 0)
  - the master to 0 over 8 bars (ease-out)

### Fade+
<a id="fade-in"></a>

The master fades in; held, the touched stems fade in to their faders instead

- **Where**: Break & return · Mode 1 · bottom 3 (file `sc/macros/fade-in.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - hold it and touch stems' knobs: it acts on those stems together instead (the first touch starts a new pick); a fade on the master fades their Levels instead (out: then muted, the Level back; in: muted ones come in from 0)
  - the master to 0.8 over 8 bars (ease-in)

### Stack
<a id="entrance"></a>

Muted stems come in one by one, kick first

- **Where**: Break & return · Mode 1 · bottom 4 (file `sc/macros/entrance.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts at the next bar; 4 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every 1 bar: the next muted stem in

### Echout
<a id="echo-out"></a>

The echo opens and everything above the low end fades into its tail; back on the one

- **Where**: Break & return · Mode 1 · bottom 5 (file `sc/macros/echo-out.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts at the next bar; 4 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Tension up 0.4 over 1 bar (ease-out)
  - Level of everything but kick, sub and bass down 0.4 over 4 bars (ease-in)

### Dive
<a id="filter-dive"></a>

Fog dives in and every Brightness down, then all opens up again

- **Where**: Break & return · Mode 1 · bottom 6 (file `sc/macros/filter-dive.macro`)
- **Function**: break-down; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; 2 bars; every control it moved goes back where it was, over 2 bars
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog up 0.5 over 2 bars (ease-out)
  - Brightness of every stem to 0 over 2 bars (ease-out)

### Wash
<a id="echo-throw"></a>

Space thrown up on every stem but the low end for a bar (all the way at 100 %), cut on the one

- **Where**: Break & return · Mode 1 · bottom 7 (file `sc/macros/echo-throw.macro`)
- **Function**: break-down; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; 1 bar; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Space of the drums (perc, hats, clap) to 1 over 1 bar (ease-in)
  - Space of keys, chords and pads to 1 over 1 bar (ease-in)
  - Space of the leads to 1 over 1 bar (ease-in)
  - Space of texture and fx to 1 over 1 bar (ease-in)

## Break & return, Mode 2

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | [PadBed](#bed) | [Veil](#fog-veil) | [Float](#float) | – | – | [LastK](#last-kick) | [Outro](#outro) | [Reset](#reset) |
| bottom | [Gate](#pulse) | [Haze](#haze) | [Echo](#echo-spike) | – | – | [Dawn](#dawn) | [Lift](#lift) | Swap |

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

### Float
<a id="float"></a>

The low end leaves, the warm and wide stems open their Space; all back on the phrase

- **Where**: Break & return · Mode 2 · top 3 (file `sc/macros/float.macro`)
- **Function**: break-down; **colour**: cyan → teal: the energy settles, space opens
- **Timing**: starts on the next 4-bar phrase; 8 bars; every control it moved snaps back where it was, on the one
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - kick, sub and bass out
  - at 8 bars: kick, sub and bass in
  - Space of the stems tagged strings / warm / airy / bowed / held / wide / space (else keys, chords and pads) up 0.3 over 2 bars
  - Space of texture and fx up 0.3 over 2 bars

### LastK
<a id="last-kick"></a>

Only the kick plays, and after 4 bars it fades out

- **Where**: Break & return · Mode 2 · top 6 (file `sc/macros/last-kick.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - only the kick
  - at 4 bars: Level of the kick to 0 over 4 bars (ease-out)

### Outro
<a id="outro"></a>

Fog closes and the master fades out over 16 bars

- **Where**: Break & return · Mode 2 · top 7 (file `sc/macros/outro.macro`)
- **Function**: energy down; **colour**: blue → dark: stems leave
- **Timing**: starts at the next bar; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog up 0.6 over 16 bars (ease-in)
  - the master to 0 over 16 bars (ease-out)

### Reset
<a id="reset"></a>

Every knob to its default, mutes and Break off, bindings released

- **Where**: every page · Mode 1 and 2 · top 8 (file `sc/macros/reset.macro`)
- **Function**: reset; **colour**: white: everything back to its defaults
- **Timing**: starts at the next bar; 1 bar; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - every knob to its default, mutes, solos and Break off

### Gate
<a id="pulse"></a>

The levels above the low end jump on every beat, like a gate, until stopped

- **Where**: Break & return · Mode 2 · bottom 1 (file `sc/macros/pulse.macro`)
- **Function**: groove and variation; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Level of the drums (perc, hats, clap) swings ±0.3 (steps) every 1 beat
  - Level of keys, chords and pads swings ±0.3 (steps) every 1 beat
  - Level of the leads swings ±0.3 (steps) every 1 beat
  - Level of texture and fx swings ±0.3 (steps) every 1 beat

### Haze
<a id="haze"></a>

Space climbs (all the way at 100 %) and jumps on every beat, Brightness wanders fast, until stopped

- **Where**: Break & return · Mode 2 · bottom 2 (file `sc/macros/haze.macro`)
- **Function**: groove and variation; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; open; press it again: its LFOs end
- **Shape it**: intensity scales how far it swings; hold its button and turn column 8 knob 1 for a length (own: until pressed again)
- **What moves**:
  - Space of the drums (perc, hats, clap) to 1 over 1 bar (ease-out)
  - Space of the leads to 1 over 1 bar (ease-out)
  - Space of texture and fx to 1 over 1 bar (ease-out)
  - Space of the drums (perc, hats, clap) swings ±0.2 (steps) every 1 beat
  - Space of the leads swings ±0.2 (steps) every 1 beat
  - Space of texture and fx swings ±0.2 (steps) every 1 beat
  - Brightness of every stem swings ±0.15 (drift) every 1 bar

### Echo
<a id="echo-spike"></a>

Tension spikes on the last beat of the bar: an echo tail through the next bar, fading over 1

- **Where**: Break & return · Mode 2 · bottom 3 (file `sc/macros/echo-spike.macro`)
- **Function**: peak; **colour**: purple: the sound moves, the energy stays
- **Timing**: starts at the next bar; 2 bars; every control it moved goes back where it was, over 1 bar
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - at 3 beats: Tension up 0.5 over 1 beat (ease-out)

### Dawn
<a id="dawn"></a>

Fog and Thin close, then open over 16 bars: the track comes up from under water

- **Where**: Break & return · Mode 2 · bottom 6 (file `sc/macros/dawn.macro`)
- **Function**: energy up; **colour**: green → mint: stems come in
- **Timing**: starts on the next 4-bar phrase; 16 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Fog to 0.6 over 1 beat (hold)
  - Thin to 0.4 over 1 beat (hold)
  - at 1 bar: Fog to 0 over 15 bars (ease-in)
  - at 1 bar: Thin to 0 over 15 bars (ease-in)

### Lift
<a id="lift"></a>

Every Brightness rises, Fog and Thin open over 8 bars, and stay

- **Where**: Break & return · Mode 2 · bottom 7 (file `sc/macros/lift.macro`)
- **Function**: energy up; **colour**: orange → red: tension builds toward a moment
- **Timing**: starts at the next bar; 8 bars; what it changed stays
- **Shape it**: length scales every time in it; intensity scales how far it moves (hold its button and turn column 8 knobs 1 and 2; a script or take can set them too)
- **What moves**:
  - Brightness of every stem up 0.2 over 8 bars (ease-in)
  - Fog to 0 over 8 bars
  - Thin to 0 over 8 bars

## Not in a bank

### NoDrop
<a id="anti-drop"></a>

No drop: the low end and harmony stay out, the drums land alone; all in by bar 4

- Break on
- keys, chords and pads out
- at 2 bars: keys, chords and pads in
- at 4 bars: Break off

### NoBass
<a id="bass-out"></a>

Sub and bass leave for 4 bars, the kick plays on

- the sub out
- the bass out
- at 4 bars: the sub in
- at 4 bars: the bass in

### BasSet
<a id="bass-set"></a>

Press, set the bass with the faders (column 8 knob 3: glide), press again: the levels glide there

- press: armed (it flashes)
- move the faders of the bass: the sound waits
- press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### Cathed
<a id="cathedral"></a>

Space opens wide on everything above the low end; back over 4 bars

- Space of everything but kick, sub and bass up 0.4 over 2 bars (ease-in)

### DrmSet
<a id="drm-set"></a>

Press, set the percussion with the faders (column 8 knob 3: glide), press again: the levels glide there

- press: armed (it flashes)
- move the faders of the drums (perc, hats, clap): the sound waits
- press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### FxSet
<a id="fx-set"></a>

Press, set texture and fx with the faders (column 8 knob 3: glide), press again: the levels glide there

- press: armed (it flashes)
- move the faders of texture and fx: the sound waits
- press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### Glow
<a id="glow"></a>

The warm, held stems brighten and open, the rest darkens; back over 2 bars

- Brightness of everything but keys, chords and pads down 0.2 over 2 bars
- Brightness of the stems tagged strings / warm / airy / bowed / held (else keys, chords and pads) up 0.3 over 2 bars
- Space of the stems tagged strings / warm / airy / bowed / held (else keys, chords and pads) up 0.2 over 2 bars

### NoKick
<a id="kick-out"></a>

Only the kick leaves, and comes back at the end

- the kick out
- at 4 bars: the kick in

### KckSet
<a id="kick-set"></a>

Press, set kick and sub with the faders (column 8 knob 3: glide), press again: the levels glide there

- press: armed (it flashes)
- move the faders of the kick and the sub: the sound waits
- press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### Layer
<a id="layer-up"></a>

Muted stems come in one every 2 bars, on the phrase

- every 2 bars: the next muted stem in

### Lights
<a id="lights"></a>

For one bar everything opens, Fog and Thin off, every Brightness up; back on the one

- Fog to 0 over 1 beat (ease-out)
- Thin to 0 over 1 beat (ease-out)
- Brightness of every stem up 0.4 over 1 beat (ease-out)

### MelSet
<a id="mel-set"></a>

Press, set the leads with the faders (column 8 knob 3: glide), press again: the levels glide there

- press: armed (it flashes)
- move the faders of the leads: the sound waits
- press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### OddPat
<a id="off-grid"></a>

Drums change pattern every 3 bars and the texture every 3 bars, 2 bars later: the changes miss the 4-bar grid, so the loop never squares up. 12 bars, from the next phrase.

- every 3 bars: Pattern of the drums (perc, hats, clap)
- every 3 bars from 2 bars: Pattern of texture and fx

### Open
<a id="open"></a>

Fog and Thin open in 2 bars, and stay: the full, clear sound

- Fog to 0 over 2 bars (ease-out)
- Thin to 0 over 2 bars (ease-out)

### PadSet
<a id="pad-set"></a>

Press, set keys, chords and pads with the faders (column 8 knob 3: glide), press again: the levels glide there

- press: armed (it flashes)
- move the faders of keys, chords and pads: the sound waits
- press again: each moved Level glides to its fader from the next bar; a muted stem going up comes in

### Ping
<a id="ping"></a>

An echo blip on the last beat of every 4 bars

- every 4 bars from 3.75 bars: Tension swells by 0.4 over 1 16th (ease-out), for 1 beat

### Rave
<a id="rave"></a>

Tension past the roll and every Brightness up over 8 bars, on the phrase, and stay

- Tension to 0.6 over 8 bars
- Brightness of every stem up 0.25 over 8 bars

### Radio
<a id="thin-out"></a>

Thin rises slowly and stays: the low end recedes

- Thin up 0.35 over 16 bars

### Under
<a id="under"></a>

Deep Fog for 8 bars: the track under water, clearing over 2

- Fog to 0.7 over 1 bar (ease-out)
