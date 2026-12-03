# Macros

A macro is a move of the whole track on one press: a drop, a build-up, a breakdown, a slow fade. It is a short
recipe of timed steps: Fades and LFOs ([bindings](bindings.md)), mutes, Break, pattern presses, a reset. Every button
of a bank is a different kind of move. Length and intensity give the variants.

Macros run in SuperCollider on the bar clock (`sc/lib/macros.scd`), so they land on the bar, need no screen and play
in an offline render too. A hand on a control still wins: it takes that control back, and the rest of the macro goes
on.

## Play them on the LC (stem tracks)

1. In Play, press **Page ▲**. The column buttons switch from Pattern to the **macro banks** of the track's genre:
   Mode 1 shows bank 1, Mode 2 (Track ▶) bank 2. The screen says "macros 1" or "macros 2", and every button lights in
   the colour of its intent. The player's Live view shows the bank too. **Page ▼** (or Page ▲ again, it wraps round) goes back to Pattern.
2. **Press a button.** Its macro starts at the next bar; the phrase macros (Build, BrkDwn, AllPat, Dawn,
   Layer, Climax, DrmPat, Call, OddPat) wait for the next 4-bar phrase, so they end on a phrase
   line too. The button flashes while it waits; while it
   runs, its colour travels from start to end. The screen names it.
3. **Press it again** to stop it. Its Fades and LFOs end. A macro that returns (Build, Dive, Wash,
   BrkDwn) puts the controls it moved back where they were.
4. Most macros end by themselves. **Wander**, **Gate**, **Pump**, **Haze** and **Peak** run until you press
   them again.
5. **Page ▲ again** opens banks 3 and 4: the ins and outs of each musical group (below). Page ▲ once more goes back
   to Pattern.

In a bank, **Track ◀ ▶** switch Mode 1 / 2 and with it bank 1 / 2, and **Shift + button 1 / 2** of columns 1-7 still arm a swap or
edit a column. Held Solo/Arm and Mute/Select act on the column buttons only in the Pattern layer. A hand-written
track has no banks: there Page ▲ / ▼ switch the mode, as before.

## The banks, by genre

`sc/macros/banks.json` gives each genre its banks of 16: two for the moves, two for the group ins and outs.
In banks 1 and 2 the columns are time in a set: **left is early, right is late**, following the genre's set arc
([genres](../reference/genres.md), Set arc). A column holds four moves of one phase: bank 1 (Mode 1) the main two, bank
2 (Mode 2) two more. Reset stays on column 8. Techno plays the groove techno banks; ambient, ambient house and any
genre without banks play the house banks (`default`).


### House

| | intro | groove | groove | build | drop | peak | wind down | out |
|---|---|---|---|---|---|---|---|---|
| Bank 1 top | Fade+ | Pump | AllPat | Build | Drop | Climax | Peel | Fade- |
| Bank 1 bottom | Stack | Wander | NoKick | Roll | Drop+ | Peak | PadBed | Reset |
| Bank 2 top | Dawn | Swell | NoBass | Tense | BrkDwn | Gate | Cool | Outro |
| Bank 2 bottom | Layer | Dive | Wash | Riser | NoDrop | Echo | Radio | LastK |


### Groove techno

| | high start | groove | fun | break, confused | mysterious | high, drop | ease, end game | out |
|---|---|---|---|---|---|---|---|---|
| Bank 1 top | Stack | AllPat | Call | BrkDwn | Veil | Build | Peel | Fade- |
| Bank 1 bottom | Climax | DrmPat | Gate | NoKick | Haze | Drop | PadBed | Reset |
| Bank 2 top | Peak | Wander | Echo | Dive | Swell | Roll | Cool | Outro |
| Bank 2 bottom | Pump | NoBass | Wash | OddPat | Tense | Drop+ | Radio | LastK |

### Banks 3 and 4: ins and outs by group (every genre)

One column per musical group, in the order they come into a set: **Low** (kick, sub, bass), **Drm** (perc, hats,
clap), **Pad** (keys, chords, strings and pads), **Mel** (the leads), **Fx** (texture and fx). A label is the group and
the move: In, Hit, Out, Cut. Bank 3 (Mode 1) fades a group in (top) or out (bottom); bank 4
(Mode 2) drops it in on the phrase line (top) or cuts it (bottom). The ins bring a muted group back to its fader
level, so they follow an out, a Mute or Peel; a group whose fader is down stays silent. The outs mute the group
and keep its level for the next in.

| | Low | Drm | Pad | Mel | Fx |
|---|---|---|---|---|---|
| Bank 3 top | LowIn | DrmIn | PadIn | MelIn | FxIn |
| Bank 3 bottom | LowOut | DrmOut | PadOut | MelOut | FxOut |
| Bank 4 top | LowHit | DrmHit | PadHit | MelHit | FxHit |
| Bank 4 bottom | LowCut | DrmCut | PadCut | MelCut | FxCut |

| Kind | Length | What it does |
|---|---|---|
| In (fade in) | 1 + 8 | the group stays silent for a bar, then comes in from the bar line and rises to its fader level over 8 bars (press it in the bar before the phrase) |
| Hit (drop in) | 1, on the phrase | the group lands on the next phrase line, its Brightness up for a bar and back over 2 |
| Out (fade out) | 8 | the group fades out over 8 bars and mutes |
| Cut | 1 | Low: cut on the next phrase line. The others: thrown into Space for a bar and cut on the one, the reverb tail rings |

### The macros

How to read a label: `+` / `-` = more / less of it (Fade+, Drop+), `No…` = that part leaves for a while (NoKick,
NoBass, NoDrop), `…Pat` = a pattern change and who changes (AllPat, DrmPat, OddPat), a group name first = that group
only (LowIn, PadOut, MelCut). The rest name the sound of the move (Wash, Dive, Radio, Veil).

| Macro | Length | Intent | What it does |
|---|---|---|---|
| Fade+ | 8 | in | The master fades in |
| Dawn | 16, on the phrase | in | Fog and Thin close, then open over 16 bars: the track comes up from under water |
| Stack | 4 | in | Muted stems come in one by one, kick first |
| PadBed | 8 | calm | Only harmony and texture play, with more Space; all back at the end |
| Riser | 8 | rise | The texture rises: Level, Brightness and Space climb, cut on the one |
| Layer | 16, on the phrase | in | Muted stems come in one every 2 bars, on the phrase |
| Build | 8, on the phrase | rise | Thin, Tension and every Brightness rise; all snap back on the one |
| Tense | 16 | rise | Tension climbs slowly and stays |
| Pump | open | colour | The levels above the low end dip on every beat, like a sidechain, until stopped |
| Wander | open | colour | Brightness and Space drift gently around where they are, until stopped |
| Swell | 8 | colour | Space swells up and back down, the low end stays dry |
| Gate | open | colour | The levels above the low end jump on every beat, like a gate, until stopped |
| AllPat | 16, on the phrase | pattern | Every pattern button but the chords steps on every 4 bars, on the phrase |
| Wash | 1 | colour | Space thrown up on every stem but the low end for a bar, cut on the one |
| Dive | 2 | colour | Fog dives in and every Brightness down, then all opens up again |
| NoBass | 4 | out | Sub and bass leave for 4 bars, the kick plays on |
| Peel | 4 | out | The stems leave one by one, texture first, kick last |
| Cool | 8 | calm | Tension eases and a little Fog comes in, and stays |
| Radio | 16 | calm | Thin rises slowly and stays: the low end recedes |
| Roll | 4 | rise | Tension to the top in 4 bars, the roll climbs; snaps back on the one |
| Echo | 1 | colour | Tension spikes on the last beat: an echo tail into the next bar |
| Peak | open | peak | Fog and Thin open, Tension and Brightness up; held until stopped |
| BrkDwn | 8, on the phrase | calm | Drums and kick out, Space up, Fog in and open again; all back at the end |
| NoKick | 4 | out | Only the kick leaves, and comes back at the end |
| Drop | 2 | hit | Break: the beat goes out for a bar and lands back on the one |
| NoDrop | 4 | hit | No drop: the low end and harmony stay out, the drums land alone; all in by bar 4 |
| Drop+ | 2 | hit | Drop, and new patterns land with the beat on the one |
| Climax | 8, on the phrase | peak | Every stem in, Fog and Thin open, Tension and Brightness climb, and stay |
| Outro | 16 | out | Fog closes and the master fades out over 16 bars |
| LastK | 8 | out | Only the kick plays, and after 4 bars it fades out |
| Fade- | 8 | out | The master fades out |
| Reset | 1 | reset | Every knob to its default, mutes and Break off, bindings released |
| DrmPat | 16, on the phrase | pattern | The drums change pattern on every 8-bar phrase |
| Call | 8, on the phrase | pattern | Lead and texture take turns every 2 bars |
| OddPat | 12, on the phrase | pattern | Drums and texture change pattern every 3 bars, across the phrase |
| Haze | open | colour | Space jumps on every beat and Brightness wanders fast, until stopped |
| Veil | 8 | calm | Harmony and lead leave, Fog and the texture's Space come in; all back at the end |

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

## Targets by role

A step names stems by role, so one macro works in every track:

- a slot: `1:3`; every stem: `all`
- a role: `kick`, `sub`, `bass`, `perc`, `hats`, `clap`, `keys`, `chords`, `pad`, `lead`, `texture`, `fx`
- a role group: `low` (kick, sub, bass), `drums` (perc, hats, clap), `harmony` (keys, chords, pad), `lead`, `texture`
  (texture, fx)

A binding's target is the word and a row: `drums k1`, `all level`, `pad k2`. Column 8's `fog`, `thin`, `tension`,
`master` work as in a binding; on a track without a master fader (masterless, such as 018) `master` means every
column's Level. A role the track does not have is skipped.

## The file

One macro per file, `sc/macros/<name>.macro` (JSON). `sc/macros/banks.json` lists the banks: up to 16 names each, top
row first. The engine reads them again on every load, so an edit plays at the next load.

| Field | Value |
|---|---|
| `name` | what the screen shows (1-6 characters) |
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
{ "name": "NoKick", "intent": "out", "length": 4,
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
