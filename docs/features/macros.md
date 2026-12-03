# Macros

A macro is a move of the whole track on one press: a drop, a build-up, a breakdown, a slow fade. It is a short
recipe of timed steps: Fades and LFOs ([bindings](bindings.md)), mutes, Break, pattern presses, a reset. Every button
of a bank is a different kind of move. Length and intensity give the variants.

Macros run in SuperCollider on the bar clock (`sc/lib/macros.scd`), so they land on the bar, need no screen and play
in an offline render too. A hand on a control still wins: it takes that control back, and the rest of the macro goes
on.

## Play them on the LC (stem tracks)

1. In Play, press **Page ▲**. The column buttons switch from Pattern to the macros: **three pages**, each with a bank on
   Mode 1 and a bank on Mode 2 (**Track ◀ ▶**). The screen says "macros 1" to "macros 6", and every button lights in
   the colour of its intent. The player's Live view shows the bank too. Page ▲ steps to the next page, **Page ▼** goes
   back; past the last page is Pattern again.
2. **Press a button.** Its macro starts at the next bar; the phrase macros wait for the next 4-bar phrase, so they end
   on a phrase line too. The button flashes while it waits; while it runs, its colour travels from start to end. The
   screen names it.
3. **Press it again** to stop it. Its Fades and LFOs end. A macro that returns puts the controls it moved back where
   they were.
4. Most macros end by themselves. The open ones (Wander, Tide, Breath, Morph, Spin, Pump, Gate, Haze, Peak) run until
   you press them again.

In a bank, **Shift + button 1 / 2** of columns 1-7 still arm a swap or edit a column. Held Solo/Arm and Mute/Select act
on the column buttons only in the Pattern layer. A hand-written track has no banks: there Page ▲ / ▼ switch the mode,
as before.

## The pages

A page holds every move one kind of scene needs, so a scene plays on one page: a groove that rides, a build into a
drop, a break and the return. Mode 1 / Mode 2 (Track ◀ ▶) is no page change. A typical set turns the page once per
scene: Ride → Build & drop → Break & return → Build & drop → Ride. In a bank, left is subtle or long and right is
strong or short. The group columns (Low, Drm, Pad, Mel, Fx) are in-out pairs: the top button brings the group in, the
bottom one takes it out.

`sc/macros/banks.json` holds the six banks under `default`; every genre plays them. A genre key can give a genre its
own banks, or point to another genre's.

### Page 1: Ride

A groove section. Stems come and go and the sound moves, but nothing breaks the groove.

Mode 1, **Flow**: in a group fades in (top) or out (bottom); columns 6-8 do the same for the whole track.

| | Low | Drm | Pad | Mel | Fx | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | LowIn | DrmIn | PadIn | MelIn | FxIn | Stack | Layer | Fade+ |
| bottom | LowOut | DrmOut | PadOut | MelOut | FxOut | Peel | Radio | Fade- |

Mode 2, **Groove**: drifts and LFOs (top), pattern changes (bottom).

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | Wander | Tide | Breath | Swell | Morph | Spin | Pump | Gate |
| bottom | AllPat | DrmPat | OddPat | Shuffl | Octave | Call | Haze | Ping |

### Page 2: Build & drop

From the first rise to the landing and the peak. Build, Roll, Gap and Drop sit side by side.

Mode 1, **Tension**: long rises (top), the bars before the one (bottom), Drop on the right.

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | Tense | Dark | Drone | Wind | Sweep | Choke | Vortx | Riser |
| bottom | HatsUp | NoBass | Knock | Build | Roll | Stutr | Gap | Drop |

Mode 2, **Peak**: states to hold at the top (top), hits on the one (bottom).

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | Open | Wide | Peak | Climax | Rave | Shout | Flare | AllIn |
| bottom | Hammer | Stab | Burst | Rush | Lights | Echo | Drop+ | NoDrop |

### Page 3: Break & return

Take the track apart, sit in the break, bring it back on the phrase. The set's ends sit here too: Dawn, Outro, LastK.

Mode 1, **Break**: sit in the break (top), strip down (bottom).

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | Hush | Glow | Cathed | Under | Float | PadBed | Veil | Cool |
| bottom | SoloPd | SoloLd | HatsOn | NoKick | BrkDwn | Dive | Wash | Echout |

Mode 2, **Cut & return**: a group drops in on the phrase (top) or is cut (bottom); columns 6-8: the whole track.

| | Low | Drm | Pad | Mel | Fx | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | LowHit | DrmHit | PadHit | MelHit | FxHit | Surge | Lift | Dawn |
| bottom | LowCut | DrmCut | PadCut | MelCut | FxCut | Outro | LastK | Reset |

The groups, in the order they come into a set: **Low** (kick, sub, bass), **Drm** (perc, hats, clap), **Pad** (keys,
chords, strings and pads), **Mel** (the leads), **Fx** (texture and fx). The ins bring a muted group back to its fader
level, so they follow an out, a Mute or Peel; a group whose fader is down stays silent. The outs mute the group and
keep its level for the next in.

| Kind | Length | What it does |
|---|---|---|
| In (fade in, page 1) | 1 + 8 | the group stays silent for a bar, then comes in from the bar line and rises to its fader level over 8 bars |
| Out (fade out, page 1) | 8 | the group fades out over 8 bars and mutes |
| Hit (drop in, page 3) | 1, on the phrase | the group lands on the next phrase line, its Brightness up for a bar and back over 2 |
| Cut (page 3) | 1 | Low: cut on the next phrase line. The others: thrown into Space for a bar and cut on the one, the reverb tail rings |

### The macros

How to read a label: `+` / `-` = more / less of it (Fade+, Drop+), `No…` = that part leaves for a while (NoKick,
NoBass, NoDrop), `…Pat` = a pattern change and who changes (AllPat, DrmPat, OddPat), a group name first = that group
only (LowIn, PadOut, MelCut). The rest name the sound of the move (Wash, Dive, Radio, Veil).

The function says what a macro does in the music: `up` and `down` (energy), `tension`, `break`, `peak`, `groove`. A
page mixes functions by scene; scenes will read the function.

| Macro | Function | Length | Intent | What it does |
|---|---|---|---|---|
| LowIn | up | 1 | in | Muted kick, sub and bass fade in from the next bar line to their fader level over 8 bars |
| DrmIn | up | 1 | in | Muted the percussion fade in from the next bar line to their fader level over 8 bars |
| PadIn | up | 1 | in | Muted keys, chords and strings fade in from the next bar line to their fader level over 8 bars |
| MelIn | up | 1 | in | Muted the leads fade in from the next bar line to their fader level over 8 bars |
| FxIn | up | 1 | in | Muted the fx fade in from the next bar line to their fader level over 8 bars |
| Stack | up | 4 | in | Muted stems come in one by one, kick first |
| Layer | up | 16, on the phrase | in | Muted stems come in one every 2 bars, on the phrase |
| Fade+ | up | 8 | in | The master fades in |
| LowOut | down | 8 | out | Kick, sub and bass fade out over 8 bars and mute; their level waits for the next in |
| DrmOut | down | 8 | out | The percussion fade out over 8 bars and mute; their level waits for the next in |
| PadOut | down | 8 | out | Keys, chords and strings fade out over 8 bars and mute; their level waits for the next in |
| MelOut | down | 8 | out | The leads fade out over 8 bars and mute; their level waits for the next in |
| FxOut | down | 8 | out | The fx fade out over 8 bars and mute; their level waits for the next in |
| Peel | down | 4 | out | The stems leave one by one, texture first, kick last |
| Radio | down | 16 | calm | Thin rises slowly and stays: the low end recedes |
| Fade- | down | 8 | out | The master fades out |
| Wander | groove | open | colour | Brightness and Space drift gently around where they are, each stem its own way, until stopped |
| Tide | groove | open | colour | Brightness rises and falls slowly, each stem in its own phase, until stopped |
| Breath | groove | open | colour | Pads and texture breathe in Level over 4 bars, taking turns, until stopped |
| Swell | groove | 8 | colour | Space swells up and back down, the low end stays dry |
| Morph | groove | open | colour | Each stem's third knob drifts on its own above the low end, until stopped |
| Spin | groove | open | colour | Space circles round the drums, each in its own phase, until stopped |
| Pump | groove | open | colour | Everything above the low end ducks on every beat and swells back, like a sidechain, until stopped |
| Gate | groove | open | colour | The levels above the low end jump on every beat, like a gate, until stopped |
| AllPat | groove | 16, on the phrase | pattern | Every pattern button but the chords steps on every 4 bars, on the phrase |
| DrmPat | groove | 16, on the phrase | pattern | The drums change pattern on every 8-bar phrase |
| OddPat | groove | 12, on the phrase | pattern | Drums and texture change pattern every 3 bars, across the phrase |
| Shuffl | groove | 1 | pattern | The drums' second button: rolls, fills, open hats |
| Octave | groove | 1 | pattern | The bass and leads' second button: octave and lift |
| Call | groove | 8, on the phrase | pattern | Lead and texture take turns every 2 bars |
| Haze | groove | open | colour | Space jumps on every beat and Brightness wanders fast, until stopped |
| Ping | groove | 16 | colour | An echo blip on the last beat of every 4 bars |
| Tense | tension | 16 | rise | Tension climbs slowly and stays |
| Dark | tension | 16 | rise | Fog creeps in over 16 bars and stays: the mix sinks into the dark |
| Drone | tension | 16 | rise | The held, warm stems swell in Level and Space over 16 bars, and stay |
| Wind | tension | 16 | rise | Noise, whooshes and risers come in and grow over 16 bars, and stay |
| Sweep | tension | 8, on the phrase | rise | A high-pass sweeps the low end away over 8 bars; it snaps back on the one |
| Choke | tension | 8, on the phrase | rise | Kick, sub and bass darken and sink over 8 bars; they snap back on the one |
| Vortx | tension | 4 | rise | Risers in, Space spins up on everything above the low end; cut on the one |
| Riser | tension | 8 | rise | The texture rises: Level, Brightness and Space climb, cut on the one |
| HatsUp | tension | 4 | rise | The hats step to their next pattern and brighten over 4 bars |
| NoBass | tension | 4 | out | Sub and bass leave for 4 bars, the kick plays on |
| Knock | tension | 4 | rise | Only the kick, with Tension climbing, for 4 bars; all back on the one |
| Build | tension | 8, on the phrase | rise | Thin, Tension and every Brightness rise; all snap back on the one |
| Roll | tension | 4 | rise | Tension to the top in 4 bars, the roll climbs; snaps back on the one |
| Stutr | tension | 1 | rise | Everything above the low end chops in 16ths for a bar |
| Gap | tension | 1 | hit | Silence on the last beat of the bar: the one lands into a hole |
| Drop | peak | 2 | hit | Break: the beat goes out for a bar and lands back on the one |
| Open | peak | 2 | peak | Fog and Thin open in 2 bars, and stay: the full, clear sound |
| Wide | peak | 4 | peak | Space opens on everything above the low end, and stays |
| Peak | peak | open | peak | Fog and Thin open, Tension and Brightness up; held until stopped |
| Climax | peak | 8, on the phrase | peak | Every stem in, Fog and Thin open, Tension and Brightness climb, and stay |
| Rave | peak | 8, on the phrase | peak | Tension past the roll and every Brightness up over 8 bars, on the phrase, and stay |
| Shout | peak | 8 | peak | The hook stems step forward: brighter, louder, more Space; back over 2 bars |
| Flare | peak | 8 | peak | The accents, zaps and bells flare up on every second bar |
| AllIn | peak | 1, on the phrase | in | Every stem in on the phrase, solos and Break off |
| Hammer | peak | 4 | hit | Kick and clap hit harder, Tension steps up for 4 bars; back on the one |
| Stab | peak | 8 | hit | The stabs and brass flash brighter on every second bar |
| Burst | peak | 1 | hit | Everything chops in 16ths for a bar, the echo opens; back on the one |
| Rush | peak | 2 | rise | Everything above the low end pumps on the beat, then on the 8ths, into the next one |
| Lights | peak | 1 | peak | For one bar everything opens, Fog and Thin off, every Brightness up; back on the one |
| Echo | peak | 1 | colour | Tension spikes on the last beat: an echo tail into the next bar |
| Drop+ | peak | 2 | hit | Drop, and new patterns land with the beat on the one |
| NoDrop | peak | 4 | hit | No drop: the low end and harmony stay out, the drums land alone; all in by bar 4 |
| Hush | break | 4 | calm | Every Level drops for 4 bars, then comes back over 2 |
| Glow | break | 8 | calm | The warm, held stems brighten and open, the rest darkens; back over 2 bars |
| Cathed | break | 8 | calm | Space opens wide on everything above the low end; back over 4 bars |
| Under | break | 8 | calm | Deep Fog for 8 bars: the track under water, clearing over 2 |
| Float | break | 8, on the phrase | calm | The low end leaves, the warm and wide stems open their Space; all back on the phrase |
| PadBed | break | 8 | calm | Only harmony and texture play, with more Space; all back at the end |
| Veil | break | 8 | calm | Harmony and lead leave, Fog and the texture's Space come in; all back at the end |
| Cool | down | 8 | calm | Tension eases and a little Fog comes in, and stays |
| SoloPd | break | 8, on the phrase | out | Only keys, chords and pads play for 8 bars, on the phrase |
| SoloLd | break | 8, on the phrase | out | Only the leads play for 8 bars, on the phrase |
| HatsOn | break | 4 | out | Only the hats play for 4 bars |
| NoKick | break | 4 | out | Only the kick leaves, and comes back at the end |
| BrkDwn | break | 8, on the phrase | calm | Drums and kick out, Space up, Fog in and open again; all back at the end |
| Dive | break | 2 | colour | Fog dives in and every Brightness down, then all opens up again |
| Wash | break | 1 | colour | Space thrown up on every stem but the low end for a bar, cut on the one |
| Echout | break | 4 | calm | The echo opens and everything above the low end fades into its tail; back on the one |
| LowHit | up | 1, on the phrase | in | Muted kick, sub and bass land on the next phrase line, bright for a bar |
| DrmHit | up | 1, on the phrase | in | Muted the percussion land on the next phrase line, bright for a bar |
| PadHit | up | 1, on the phrase | in | Muted keys, chords and strings land on the next phrase line, bright for a bar |
| MelHit | up | 1, on the phrase | in | Muted the leads land on the next phrase line, bright for a bar |
| FxHit | up | 1, on the phrase | in | Muted the fx land on the next phrase line, bright for a bar |
| Surge | up | 2, on the phrase | hit | The low end lands on the phrase, the drivers brighten and Tension steps up, and stay |
| Lift | up | 8 | rise | Every Brightness rises, Fog and Thin open over 8 bars, and stay |
| Dawn | up | 16, on the phrase | in | Fog and Thin close, then open over 16 bars: the track comes up from under water |
| LowCut | down | 1, on the phrase | out | Kick, sub and bass cut on the next phrase line |
| DrmCut | down | 1 | out | The percussion thrown into Space for a bar, cut on the one; the tail rings |
| PadCut | down | 1 | out | Keys, chords and strings thrown into Space for a bar, cut on the one; the tail rings |
| MelCut | down | 1 | out | The leads thrown into Space for a bar, cut on the one; the tail rings |
| FxCut | down | 1 | out | The fx thrown into Space for a bar, cut on the one; the tail rings |
| Outro | down | 16 | out | Fog closes and the master fades out over 16 bars |
| LastK | down | 8 | out | Only the kick plays, and after 4 bars it fades out |
| Reset | reset | 1 | reset | Every knob to its default, mutes and Break off, bindings released |

LastK leaves the kick soloed at Level 0: Reset brings the track back.

## Colours

A button's colour says what its macro does to the energy, before you press it. Read it like a thermometer:

- **Warm (orange, red, pink, yellow)**: energy goes up or the groove changes. Orange builds, red hits, pink is the top,
  yellow changes the pattern.
- **Green**: stems come in. **Blue**: stems go out. Green and blue are the pair: something enters, something leaves.
- **Cyan**: the energy settles without anything leaving for good (a breakdown, a bed, a cool-down).
- **Violet**: colour only. The sound moves, the energy stays where it is.
- **White**: Reset.

The colour also shows where a macro is:

| State | Button |
|---|---|
| idle | its start colour |
| waiting for its bar or phrase | flashes |
| running | travels from the start colour to the end colour, so you see how far along it is (a Build turns red near the drop, an Out fades dark) |
| open (runs until stopped) | breathes in its start colour |

| Intent | Colour (start → end) | Means | Macros |
|---|---|---|---|
| rise | orange → red | Tension builds toward a moment: the colour heats up as the moment nears | Build, Riser, Roll, Tense |
| hit | red → white | The impact on the one: a drop lands | Drop, Drop+, NoDrop |
| peak | hot pink → pale pink | The top of the set, held there | Climax, Peak |
| pattern | yellow → lime | The rhythm changes; the energy stays | AllPat, Call, DrmPat, OddPat |
| in | green → bright mint | Stems come in: the mix grows | Dawn, DrmHit, DrmIn, Fade+, FxHit, FxIn, Layer, LowHit, LowIn, MelHit, MelIn, PadHit, PadIn, Stack |
| out | blue → dark | Stems leave: the mix shrinks, the colour fades with them | DrmCut, DrmOut, Fade-, FxCut, FxOut, LastK, LowCut, LowOut, MelCut, MelOut, NoBass, NoKick, Outro, PadCut, PadOut, Peel |
| calm | cyan → deep teal | Energy settles and space opens, nothing leaves for good | BrkDwn, Cool, PadBed, Radio, Veil |
| colour | violet | The sound moves (filter, space, level LFOs); the energy stays | Dive, Echo, Gate, Haze, Pump, Swell, Wander, Wash |
| reset | white | Everything back to the defaults | Reset |

## In the player

The Live view follows the LC: while an LC is on the macro banks, the Mode 1 panel says "macros 1" and the Mode 2 panel
"macros 2", and their buttons show the banks' macros in their colours, filled while they run. A click starts or stops a macro, like the button on the LC.

## Length and intensity

A start can take a **length** (bars) and an **intensity** (0..1). Every time in the macro scales with the length (an
LFO's speed does not). Intensity scales how far it moves: a Fade goes that part of the way from where the control is
to its target, an LFO swings that much of its depth. From the LC a macro starts at its own length and full
intensity; the knobs for both come with the next epic.

## Targets by role and vibe

A step names stems by role or by vibe, never by place, so one macro works in every track, on the stems of both modes:

- a slot: `1:3`; every stem: `all`
- a role: `kick`, `sub`, `bass`, `perc`, `hats`, `clap`, `keys`, `chords`, `pad`, `lead`, `fx`
- a role group: `low` (kick, sub, bass), `drums` (perc, hats, clap), `harmony` (keys, chords, pad), `lead`, `texture`
  (texture, fx)
- a vibe, from the stem's `meta` ([stems](stems.md)): `tag:riser,noise` (a stem with any of these tags), `energy:4+`
  (energy 4 or more; `energy:2-` 2 or less; `energy:3` exactly 3)
- a mode: `mode:1` (the foundation stems), `mode:2` (the colour stems)
- every stem but some: `!low`
- the first that names any: `tag:brass,sequence|lead` (the hook stems by tag; a track without them, its leads)

Macros pick stems by the vibe the move needs: Drone swells the warm, held stems, Wind the noise and risers, Flare the
accents and bells, Stab the stabs and brass.

A binding's target is the word and a row: `drums k1`, `all level`, `pad k2`. Column 8's `fog`, `thin`, `tension`,
`master` work as in a binding; on a track without a master fader (masterless, such as 018) `master` means every
column's Level. A role the track does not have is skipped.

On several stems a binding can set them apart: `spread` (0..1) spreads an LFO's phase over them (sine, duck, gate) or
gives each its own seed (drift, steps), so Wander, Tide and Spin move each stem its own way, not in lockstep;
`stagger` (bars or `"1b"`) starts each stem that much after the one before.

## The file

One macro per file, `sc/macros/<name>.macro` (JSON). `sc/macros/banks.json` lists the banks: 16 names each, top
row first, two banks to a page. The engine reads them again on every load, so an edit plays at the next load.

| Field | Value |
|---|---|
| `name` | what the screen shows (1-6 characters) |
| `function` | `up`, `down`, `tension`, `break`, `peak`, `groove`, `reset`: what it does in the music (scenes read it) |
| `intent` | `rise`, `hit`, `peak`, `pattern`, `in`, `out`, `calm`, `colour`, `reset`: what it does to the energy (the colour, below) |
| `length` | bars, at intensity 1; the steps' `at` count in this length |
| `steps` | the steps, below |
| `end` | `stay` (default), `return` (Fades go back where they started, over `returnOver` bars; 0 = on the bar) or `chain` (then `chain`: a macro started when this one ends) |
| `open` | `true`: runs until stopped |
| `quantize` | the grid it starts on, in bars (default 1: the next bar) |
| `about` | one line for people |

A step has `at` (bars from the start, default 0), optional `every` (repeat every N bars until the macro ends) and one
of:

| Step | Value |
|---|---|
| `bind` | a binding ([bindings](bindings.md)) whose target may name stems by role |
| `mute`, `unmute`, `solo`, `unsolo` | a slot or role: set, not toggled (a muted stem stays muted) |
| `break` | `on` / `off` |
| `chapter` | `next` |
| `press` | `<slots> b1` or `<slots> b2`: the pattern button or button 2 of those stems |
| `enter`, `leave` | `one`: the next muted stem comes in, or the next playing one goes out |
| `reset` | `all` |
| `release` | a target or `all`: bindings that are not the macro's own end |
| `macro` | another macro's name: it starts |

Presses, mutes and Break act at the bar a step names, like a hand's press just before that bar line.

```json
{ "name": "NoKick", "intent": "out", "function": "break", "length": 4,
  "steps": [{ "at": 0, "mute": "kick" }, { "at": 4, "unmute": "kick" }] }
```

Check the library with `npm run check-macros` (in `tools/`).

## In a script or a take

- **Auto-perform**: `{ "bar": 8, "macro": "drop", "length": 2, "intensity": 0.5 }` starts a macro at the next bar
  (length and intensity optional); `{ "bar": 16, "stop": "wander" }` stops one (`"all"`: every one). See
  [auto-perform](auto-perform.md). A script started from a later bar drops the macros before it.
- **Takes** keep every macro started or stopped on the LC as these steps; the macro's own mutes and Fades are not
  recorded, so a replay plays the macro again.
- `node trajectory/check-perform.mjs` checks the macro steps.

## How it works

- A macro's bindings do not count against the cap of 8 bindings made by hand; all bindings together stop at 64.
  Wander on a 14-stem track runs 28 LFOs: about 3 ms of language time per 16th (a 16th lasts about 121 ms at 124 BPM).
- Events go to the player's event log as `macro` (start, each step, end).
