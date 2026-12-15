# Macros

A macro is a move of the whole track on one press: a drop, a build-up, a breakdown, a slow fade. It is a short
recipe of timed steps: Fades and LFOs ([bindings](bindings.md)), mutes, Break, pattern presses, a reset. Every button
of a bank is a different kind of move. Length and intensity give the variants.

Every macro, one by one (what moves, timing, how to shape it): the [macro manual](macro-manual.md), made from the
macro files. In the player, hovering a macro button in the Live view (or using a macro) shows its summary in the sidebar.

Macros run in SuperCollider on the bar clock (`sc/lib/macros.scd`), so they land on the bar, need no screen and play
in an offline render too. A hand on a control still wins: it takes that control back, and the rest of the macro goes
on.

## Play them on the LC (stem tracks)

1. In Play, press **Page ▲**. The column buttons switch from Pattern to the macros: **three pages** (Ride, Build &
   drop, Break & return), each with a bank on Mode 1 and a bank on Mode 2 (**Track ◀ ▶**). The screen names the page
   and mode ("Ride M1"), and every button lights in the colour of its intent. The player's Live view shows the bank too. Page ▲ steps to the next page, **Page ▼** goes
   back; after Break & return comes the **Knobs** page (below), then Pattern again.
2. **Press a button.** Its macro starts at the next bar; the phrase macros wait for the next 4-bar phrase, so they end
   on a phrase line too. The button flashes while it waits; while it runs, its colour travels from start to end. The
   screen names it.
3. **Press it again** to stop it. Its Fades and LFOs end, and what it muted or soloed comes back on the next bar line
   (a phrase macro: the next phrase line). A macro that returns puts the controls it moved back where they were.
4. Most macros end by themselves. The open ones (Wander, Tide, Breath, Morph, Spin, Pump, Gate, Haze, Peak, HatsOn and
   the Cuts) run until you press them again; give one a length (hold it, column 8's knob 1) and it ends after that
   many bars.
5. **Reset** sits top right (button 8, above Swap) on every page and mode: every knob to its default, mutes, solos and
   Break off, bindings released.

In a bank, **Shift + button 2** of columns 1-7 still edits a column. Held Solo/Arm and Mute/Select act
on the column buttons only in the Pattern layer. A hand-written track has no banks: there Page ▲ / ▼ switch the mode,
as before.

## The pages

The screen and the Live view name the page and the mode ("Ride M1"). For each page the [macro manual](macro-manual.md)
adds what its colours mean and what to try when. A page holds every move one kind of scene needs,
so a scene plays on one page: a groove that rides, a build into a drop, a break and the return. A typical set turns the
page once per scene: Ride → Build & drop → Break & return → Build & drop → Ride.

Within a page the banks follow the modes: **Mode 1** holds the moves on its own stems (**kick, bass, drums**), **Mode
2** the moves on its stems (**pads, leads, fx**), so the button and the faders it works with are under your hands at
the same time. Moves that act on both modes sit on the right of each bank. The buttons of one colour always
touch: each colour is one area of the bank.

`sc/macros/banks.json` holds the pages under `default` (`{ "name", "banks": [Mode 1 bank, Mode 2 bank] }`); every
genre plays them. A genre key can give a genre its own pages, or point to another genre's.

### Page 1: Ride

A groove section: groups come and go, the sound moves, nothing breaks the groove. Column 1 on top: **LvlSet** (every
stem of the mode); columns 4-6 on top: the Pats of the mode's three groups. All six Cuts sit side by side in Mode 1's
bottom row.

Mode 1 (kick, bass, drums):

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | LvlSet | Wander | Spin | KckPat | BasPat | DrmPat | – | Reset |
| bottom | KckCut | BasCut | DrmCut | PadCut | MelCut | FxCut | – | Swap |

Mode 2 (pads, leads, fx):

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | LvlSet | Tide | Breath | PadPat | MelPat | FxPat | AllPat | Reset |
| bottom | Swell | Morph | Pump | Shuffl | RegPat | Call | Octave | Swap |

### Page 2: Build & drop

From the first rise to the landing and the peak. Build, Roll, Stutr, Gap and Drop follow each other on Mode 1, from
the top right down and to the left.

Mode 1 (kick, bass, drums):

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | LFO | HatsUp | Choke | Knock | Tense | Dark | Build | Reset |
| bottom | Hammer | Surge | Drop+ | Drop | Gap | Stutr | Roll | Swap |

Mode 2 (pads, leads, fx):

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | Riser | Drone | Wind | Vortx | Rush | Sweep | Flare | Reset |
| bottom | Stab | Burst | AllIn | Shout | Wide | Peak | Climax | Swap |

### Page 3: Break & return

Take the track apart, sit in the break, bring it back. Mode 1 strips down (HatsOn, SoloPd, SoloLd, Peel), settles
(Hush, BrkDwn, Cool) and brings stems back (Fade+, Stack); Mode 2 sits in the break (PadBed, Veil, Float), moves it
(Gate, Haze, Echo) and holds the ends (LastK, Outro) and the way back up (Dawn, Lift).

Peel, Hush, Fade+ and Fade- act on stems you pick: hold the button and touch a knob of each stem (the first touch
starts a new pick). Peel takes them out in the order touched; hold it and turn column 8's knob 2 for **drop** (each cut
in turn) or **fade** (each fades out once the one before has gone). Hush and the Fades act on the picked stems
together: Fade- fades their Levels out and mutes them, their Levels back where they were, so Stack or Fade+ brings them
in again. Nothing picked: as the file says (Fade+ / Fade- move the master). Stack brings back a stem a solo silenced
too. HatsOn, SoloPd and SoloLd have a **cue** on knob 2 instead of the intensity: own, 1, 2, 4 or 8 bars until they
start.

Mode 1 (kick, bass, drums):

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | LFO | HatsOn | SoloPd | SoloLd | Hush | BrkDwn | Cool | Reset |
| bottom | Peel | Fade- | Fade+ | Stack | Echout | Dive | Wash | Swap |

Mode 2 (pads, leads, fx):

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| top | PadBed | Veil | Float | – | – | LastK | Outro | Reset |
| bottom | Gate | Haze | Echo | – | – | Dawn | Lift | Swap |

### LvlSet, Pat, Cut

Six groups, three per mode: **Kck** (kick and sub), **Bas** (bass), **Drm** (perc, hats, clap) on Mode 1; **Pad**
(keys, chords, pads), **Mel** (the leads), **Fx** (texture and fx) on Mode 2.

**LvlSet** brings every stem of the mode to the level its fader shows, in or out. On a macro page the faders only set
targets ([controllers](controllers.md), Faders):

1. Move the faders where you want the levels. Nothing changes in the sound. Fader down takes a stem out, up from a
   muted stem brings it in. The Live view shows each fader's position as a line across it.
2. Hold LvlSet and turn column 8's knob 1 to pick the **glide** (own = column 8's knob 3 while armed, else 4 bars).
3. Press LvlSet: from the next bar each Level glides to its fader. The Live view shows where the glide goes as a thin
   line inside the fader.

A fader left where its level is changes nothing. A stem a running **Cut** holds out stays out: its level still glides,
and it comes back with the Cut's second press.

A click on LvlSet in the Live view works the same: one click glides every Level to where its fader is. The group Sets (KckSet, BasSet, DrmSet, PadSet, MelSet, FxSet) are still in the library for scripts and other
pages; they work the same way on their group only.

**Pat** steps the group's pattern button (button 1) on the phrase: KckPat presses kick and sub's Pattern at the start
and again 8 bars later (16 bars, from the next phrase), so the group plays its next pattern (each stem has up to 3,
then starts over). You hear a variation of the same groove, not a new one. AllPat does that for every stem but the
chords every 4 bars. **RegPat** does it for drums and texture together, every 4 bars on the grid; hold it and turn
column 8's knob 2 to pick every 1, 2, 3, 4 or 8 bars, and knob 1 to **open** to keep going until pressed again. A Pat
macro's knob 2 is always this "every", as presses have no intensity.

| Kind | Length | What it does |
|---|---|---|
| Set | glide | the levels go where the faders are, over the glide (above) |
| Pat | 16, on the phrase | the group's pattern button steps on every 8-bar phrase |
| Cut | open | Kck, Bas: cut on the next phrase line. The others: thrown into Space for a bar and cut on the one, the reverb tail rings. Press again: the group drops back in on the next phrase line |

### The macros

How to read a label: `+` / `-` = more / less of it (Fade+, Drop+), `No…` = that part leaves for a while (NoKick,
NoBass, NoDrop), `…Pat` = a pattern change and who changes (AllPat, DrmPat, OddPat), a group name first = that group
only (LowIn, PadOut, MelCut). The rest name the sound of the move (Wash, Dive, Radio, Veil).

The function says what a macro does in the music: `up` and `down` (energy), `tension`, `break`, `peak`, `groove`, `level` (the Sets).
A page mixes functions by scene; scenes will read the function.

| Macro | Function | Length | Intent | What it does |
|---|---|---|---|---|
| LvlSet | level | glide | set | Every stem of the mode glides to its fader (one in each mode's bank) |
| KckSet | level | glide | set | Press, set kick and sub with the faders (column 8 knob 3: glide), press again: the levels glide there |
| BasSet | level | glide | set | Press, set the bass with the faders (column 8 knob 3: glide), press again: the levels glide there |
| DrmSet | level | glide | set | Press, set the percussion with the faders (column 8 knob 3: glide), press again: the levels glide there |
| KckPat | groove | 16, on the phrase | pattern | Kick and sub change pattern on every 8-bar phrase |
| BasPat | groove | 16, on the phrase | pattern | The bass changes pattern on every 8-bar phrase |
| DrmPat | groove | 16, on the phrase | pattern | The drums change pattern on every 8-bar phrase |
| Spin | groove | open | colour | Space circles round the drums, each in its own phase, until stopped |
| Wander | groove | open | colour | Brightness and Space drift gently around where they are, each stem its own way, until stopped |
| KckCut | down | open, on the phrase | out | Kick and sub cut on the next phrase line; press again: back on the next phrase line |
| BasCut | down | open, on the phrase | out | The bass cuts on the next phrase line; press again: back on the next phrase line |
| DrmCut | down | open | out | The percussion thrown into Space for a bar, cut on the one, the tail rings; press again: back on the next phrase line |
| AllPat | groove | 16, on the phrase | pattern | Every pattern button but the chords steps on every 4 bars, on the phrase |
| Shuffl | groove | 4, or open | pattern | Holds the drums' second button while it runs: rolls, fills, open hats |
| RegPat | groove | 16 or open, on the phrase | pattern | Drums and texture step to their next pattern together every 4 bars (knob 2: every 1-8 bars) |
| Pump | groove | open | colour | Everything above the low end ducks on every beat and swells back, in level and brightness, like a sidechain, until stopped |
| PadSet | level | glide | set | Press, set keys, chords and pads with the faders (column 8 knob 3: glide), press again: the levels glide there |
| MelSet | level | glide | set | Press, set the leads with the faders (column 8 knob 3: glide), press again: the levels glide there |
| FxSet | level | glide | set | Press, set texture and fx with the faders (column 8 knob 3: glide), press again: the levels glide there |
| PadPat | groove | 16, on the phrase | pattern | Keys, chords and strings change pattern on every 8-bar phrase |
| MelPat | groove | 16, on the phrase | pattern | The leads change pattern on every 8-bar phrase |
| FxPat | groove | 16, on the phrase | pattern | The fx change pattern on every 8-bar phrase |
| Breath | groove | open | colour | Pads and texture breathe in Level over 4 bars, taking turns, until stopped |
| Tide | groove | open | colour | Brightness rises and falls slowly (±30 %), each stem in its own phase, until stopped |
| PadCut | down | open | out | Keys, chords and strings thrown into Space for a bar, cut on the one, the tail rings; press again: back on the next phrase line |
| MelCut | down | open | out | The leads thrown into Space for a bar, cut on the one, the tail rings; press again: back on the next phrase line |
| FxCut | down | open | out | The fx thrown into Space for a bar, cut on the one, the tail rings; press again: back on the next phrase line |
| Call | groove | 8, on the phrase | pattern | Groups take turns, 2 bars each (lead and texture unless you set the groups: [Call](#call)) |
| Octave | groove | 1, or open | pattern | Holds the bass and leads' second button while it runs: octave and lift |
| Swell | groove | 8 | colour | Space swells up (up to +55 %) and back down, the low end stays dry |
| Morph | groove | open | colour | Each stem's third knob drifts on its own above the low end, until stopped |
| Ping | groove | 16 | colour | An echo blip on the last beat of every 4 bars |
| HatsUp | tension | 4 | rise | The hats step to their next pattern and brighten over 4 bars |
| NoBass | tension | 4 | out | Sub and bass leave for 4 bars, the kick plays on |
| Choke | tension | 8, on the phrase | rise | Kick, sub and bass darken and sink over 8 bars; they snap back on the one |
| Knock | tension | 4 | rise | Only the kick, with Tension climbing, for 4 bars; all back on the one |
| Tense | tension | 16 | rise | Tension climbs slowly and stays |
| Dark | tension | 16 | rise | Fog creeps in over 16 bars and stays: the mix sinks into the dark |
| Sweep | tension | 8, on the phrase | rise | A high-pass sweeps the low end away over 8 bars; it snaps back on the one |
| Build | tension | 8, on the phrase | rise | Thin, Tension and every Brightness rise; all snap back on the one with a crash |
| Hammer | peak | 4 | hit | Kick and clap hit harder, Tension steps up for 4 bars; back on the one |
| Surge | up | 2, on the phrase | hit | The low end lands on the phrase, the drivers brighten and Tension steps up, and stay |
| Roll | tension | 4 | rise | Tension to the top in 4 bars, the roll climbs; snaps back on the one |
| Stutr | tension | 1 | rise | The whole track chops in 16ths for a bar: Fog and Thin slam shut on every off-16th |
| Gap | tension | 1 | hit | Silence on the last beat of the bar: the one lands into a hole |
| Drop | peak | 2 | hit | Break: the beat goes out for a bar and lands back on the one |
| Drop+ | peak | 2 | hit | Drop, and new patterns land with the beat on the one |
| NoDrop | peak | 4 | hit | No drop: the low end and harmony stay out, the drums land alone; all in by bar 4 |
| Riser | tension | 8 | rise | The texture (or the stems you pick: [phases](#riser-and-drone-phases)) rises: Level, Brightness and Space climb, cut on the one |
| Drone | tension | 16 | rise | The held, warm stems (or the stems you pick: [phases](#riser-and-drone-phases)) swell in Level and Space, and stay |
| Wind | tension | 16 | rise | Noise, whooshes and risers come in and grow over 16 bars, and stay |
| Flare | peak | 8 | peak | The accents, zaps and bells flare up on every second bar |
| Stab | peak | 8 | hit | The stabs and brass flash brighter on every second bar |
| Shout | peak | 8 | peak | The hook stems step forward: brighter, louder, more Space; back over 2 bars |
| Vortx | tension | 4 | rise | Risers in, Space spins up on everything above the low end; cut on the one |
| Open | peak | 2 | peak | Fog and Thin open in 2 bars, and stay: the full, clear sound |
| Wide | peak | 4 | peak | Space opens on everything above the low end, and stays |
| Peak | peak | open | peak | Fog and Thin open, Tension and Brightness up; held until stopped |
| Climax | peak | 8, on the phrase | peak | Every stem in, Fog and Thin open, Tension and Brightness climb, and stay |
| Rave | peak | 8, on the phrase | peak | Tension past the roll and every Brightness up over 8 bars, on the phrase, and stay |
| AllIn | peak | 1, on the phrase | in | Every stem in on the phrase, solos and Break off |
| Burst | peak | 1 | hit | The track chops in 16ths for a bar, the echo opens; back on the one |
| Rush | peak | 2 | rise | The track pumps through a filter on the beat, then on the 8ths, into the next one |
| Lights | peak | 1 | peak | For one bar everything opens, Fog and Thin off, every Brightness up; back on the one |
| NoKick | break | 4 | out | Only the kick leaves, and comes back at the end |
| HatsOn | break | open | out | Only the hats play until pressed again; a configured length ends it |
| LastK | down | 8 | out | Only the kick plays, and after 4 bars it fades out |
| Hush | break | 4 | calm | Every Level (held: the touched stems') drops for 4 bars, then comes back over 2 |
| Cathed | break | 8 | calm | Space opens wide on everything above the low end; back over 4 bars |
| Under | break | 8 | calm | Deep Fog for 8 bars: the track under water, clearing over 2 |
| BrkDwn | break | 8, on the phrase | calm | Drums and kick out, Space up, Fog in and open again; all back at the end |
| Cool | down | 8 | calm | Tension eases and a little Fog comes in, and stays |
| Stack | up | 4 | in | Muted stems come in one by one, kick first |
| Peel | down | 4 | out | The stems leave one by one, texture first, kick last; held, touched stems leave in that order |
| Fade+ | up | 8 | in | The master fades in; held, the touched stems fade in to their faders instead |
| Fade- | down | 8 | out | The master fades out; held, the touched stems fade out and mute instead |
| Dive | break | 2 | colour | Fog dives in and every Brightness down, then all opens up again |
| Wash | break | 1 | colour | Space thrown up on every stem but the low end for a bar (all the way at 100 %), cut on the one |
| Echout | break | 4 | calm | The echo opens and everything above the low end fades into its tail; back on the one |
| Reset | reset | 1 | reset | Every knob to its default, mutes and Break off, bindings released |
| PadBed | break | 8 | calm | Only harmony and texture play, with more Space; all back at the end |
| Veil | break | 8 | calm | Harmony and lead leave, Fog and the texture's Space come in; all back at the end |
| SoloPd | break | 8, on the phrase | out | Only keys, chords and pads play for 8 bars, on the phrase |
| SoloLd | break | 8, on the phrase | out | Only the leads play for 8 bars, on the phrase |
| Glow | break | 8 | calm | The warm, held stems brighten and open, the rest darkens; back over 2 bars |
| Float | break | 8, on the phrase | calm | The low end leaves, the warm and wide stems open their Space; all back on the phrase |
| Gate | groove | open | colour | The levels above the low end jump on every beat, like a gate, until stopped |
| Haze | groove | open | colour | Space climbs (all the way at 100 %) and jumps on every beat, Brightness wanders fast, until stopped |
| Layer | up | 16, on the phrase | in | Muted stems come in one every 2 bars, on the phrase |
| Radio | down | 16 | calm | Thin rises slowly and stays: the low end recedes |
| Dawn | up | 16, on the phrase | in | Fog and Thin close, then open over 16 bars: the track comes up from under water |
| Outro | down | 16 | out | Fog closes and the master fades out over 16 bars |
| Lift | up | 8 | rise | Every Brightness rises, Fog and Thin open over 8 bars, and stay |
| Echo | peak | 2 | colour | Tension spikes on the last beat of the bar: an echo tail through the next bar, fading over 1 |

LastK ends a set: it leaves the kick soloed at Level 0, and Reset brings the track back. Open, Rave, Cathed, Under,
Glow, Radio and Layer are in no bank (Peak, Climax and Stack do their jobs); they stay in the library for scripts.

## Colours

A button's colour says what its macro does to the energy, before you press it. Read it like a thermometer:

- **Warm (orange, red, pink, yellow)**: energy goes up or the groove changes. Orange builds, red hits, pink is the top,
  yellow changes the pattern.
- **Green**: stems come in. **Blue**: stems go out. Green and blue are the pair: something enters, something leaves.
  **Mint** is a Set: the levels go where you put them, in or out.
- **Cyan**: the energy settles without anything leaving for good (a breakdown, a bed, a cool-down).
- **Purple**: colour only. The sound moves, the energy stays where it is.
- **White**: Reset.
- **Light pink** is the LFO button and **blue** the Swap button: held buttons, not macros. The peak macros' pink is
  deeper and turns pale while they run.

The colour also shows where a macro is:

| State | Button |
|---|---|
| idle | its start colour |
| waiting for its bar or phrase | flashes |
| running | travels from the start colour to the end colour, so you see how far along it is (a Build turns red near the drop, an Out fades dark) |
| open (runs until stopped) | breathes in its start colour |

| Intent | Colour (start → end) | Means | Macros |
|---|---|---|---|
| rise | orange → red | Tension builds toward a moment: the colour heats up as the moment nears | Build, Choke, Dark, Drone, HatsUp, Knock, Lift, Riser, Roll, Rush, Stutr, Sweep, Tense, Vortx, Wind |
| hit | red → white | The impact on the one: a drop lands | Burst, Drop, Drop+, Gap, Hammer, NoDrop, Stab, Surge |
| peak | hot pink → pale pink | The top of the set, held there | Climax, Flare, Lights, Open, Peak, Rave, Shout, Wide |
| pattern | yellow → lime | The rhythm changes; the energy stays | AllPat, BasPat, Call, DrmPat, FxPat, KckPat, MelPat, Octave, PadPat, RegPat, Shuffl |
| in | green → bright mint | Stems come in: the mix grows | AllIn, Dawn, Fade+, Layer, Stack |
| set | mint → blue | A group's levels glide where you set them, in or out | LvlSet, BasSet, DrmSet, FxSet, KckSet, MelSet, PadSet |
| out | blue → dark | Stems leave: the mix shrinks, the colour fades with them | BasCut, DrmCut, Fade-, FxCut, HatsOn, KckCut, LastK, MelCut, NoBass, NoKick, Outro, PadCut, Peel, SoloLd, SoloPd |
| calm | cyan → deep teal | Energy settles and space opens, nothing leaves for good | BrkDwn, Cathed, Cool, Echout, Float, Glow, Hush, PadBed, Radio, Under, Veil |
| colour | purple | The sound moves (filter, space, level LFOs); the energy stays | Breath, Dive, Echo, Gate, Haze, Morph, Ping, Pump, Spin, Swell, Tide, Wander, Wash |
| reset | white | Everything back to the defaults | Reset |

## In the player

The Live view follows the LC: while an LC is on the macro banks, the Mode 1 panel says "macros 1" and the Mode 2 panel
"macros 2", and their buttons show the banks' macros in their colours, filled while they run. A click starts or stops a macro, like the button on the LC.

## The Swap button

The bottom-right button of every macro page is not a macro: **Swap**. It has no file in `sc/macros/`; `banks.json` holds
the name `swap`. Hold it and turn a column's knobs 1-3 to scroll that column's stem menu; release to swap at the next
bar (see [live mode](live-mode.md)); the button above Swap pulses red meanwhile and cancels the swap. Three macros lost their button to it (Ping, AntiDrop, Lights) and are in no bank, still in the library for scripts and the Tracks lab;
Reset moved to Break & return, Mode 2, button 15. NoBass and NoKick also have no button now; they stay in the library. The
top-left buttons of Build & drop and Break & return, Mode 1, are empty: LFO moved to the FX & LFO page.

## The LFO button

The top-left button of the FX & LFO page (both modes) is the second held button: **LFO**. Like Swap it has no file in
`sc/macros/`. It puts an LFO of your own on any one control:

1. Hold LFO. The screen shows the setting (`LFO sine 4 bars 20%`).
2. Set the LFO with column 8's knobs: knob 1 **Rate** (1/4 bar, 1/2, 1, 2, 4, 8, 16, 32 bars), knob 2 **Depth** (0-50 %),
   knob 3 **Shape** (sine, drift, steps, duck, gate). The three knobs show their values. Defaults: sine, 4 bars, 20 %.
3. Still holding, move a stem's knob 1-3 or its Level fader (columns 1-7 of the mode you are in). The control does not
   move; it gets an LFO with the setting it has at that moment, from the next bar, and swings around where the knob
   sits. The screen names it (`sine on 1:3 space`).
4. Let go. Nothing starts or stops by the release.

An LFO keeps the setting it was made with: turn Rate, Depth or Shape afterwards and the LFOs already on controls stay as
they are, only the next one differs. Moving the same control again while the setting is unchanged does nothing; with a
changed setting it replaces the LFO that control got from LFO before. Macros' LFOs on the same control are not touched.
To take one off, use the binding page (small button; Page ▲ / ▼ pick a binding, Mute/Select releases it). These LFOs count
as bindings made by hand: 8 at a time. A ninth is refused: the screen says `LFO cap: 8 run` while you hold LFO, and
the player shows a notice. A swap of a stem ends the LFOs on its column.

## The FX & LFO page

The page after Break & return (Page ▲, "FX & LFO M1" / "FX & LFO M2") puts any of a stem's controls on its main knobs and
an LFO on any control. Button 1 is LFO (above). Buttons 2-15 are the controls the mode's stems have, each name once.
The common ones come first and sit on the same button in both modes, in this order: Brightness, Space, Complexity,
Length, Low cut, Cutoff (the filter page's high cut), Pan, Echo; one that only the other mode has leaves its button dark.
The mode's other controls follow (Punch, Motion …). Button 16 is Swap. The Live view shows the same names on its buttons. Column 8's knobs (Fog,
Thin, Tension) and the faders are not part of it.

1. Hold a control's button (Echo). Every stem that has it shows it on one knob, lit at its value: the main knob it sits
   on, or, if it is in the background, the knob of its row (Echo is the Strip page's knob 3: knob 3). All other knobs of
   columns 1-7 go dark and do nothing; a stem without Echo stays dark.
2. Turn a lit knob: it moves the control. One from the background stays on that knob; the control it covered (Punch)
   takes its place in the background, at its value, and is reachable from Edit's Strip page or by holding its button
   here. Nothing changes its value by moving. A stem has each control once.
3. Let go: the knobs show the layout again. A tap starts nothing.

A swap of the stem or a new load puts every control back where the stem has it. The layout is not part of takes or
auto-perform scripts yet.

## Length and intensity

A start can take a **length** (bars) and an **intensity** (0..1). Every time in the macro scales with the length (an
LFO's speed does not). Intensity scales how far it moves: a Fade goes that part of the way from where the control is
to its target, an LFO swings that much of its depth. From the LC a macro starts at its own length and its default
intensity (full, or the file's `intensity`: Riser and Drone 50 %) until you hold its button and turn column 8's knob 1 (length) or knob 2 (intensity); each macro keeps its
own values for the next tap (see [live mode](live-mode.md)). A Set macro uses the length as its glide in bars (else
column 8's knob 3 sets it) and the intensity as how far the levels go toward where the faders are.

A macro that repeats a step (`every`) or holds a button (`hold`) also offers **open** as its last length: it runs
until pressed again. A macro of presses only with an `every` (the Pats, RegPat) uses knob 2 for **every** (own, 1, 2,
3, 4, 8 bars) instead of the intensity; Call uses it for its **turn** (same choices).

How far a knob turns per choice (these knobs, Swap's menu, the binding page, the Set glide) is the player's setting
Settings → Controllers → **Knob menus**: 100 % spreads the choices over the knob's whole range, the default 130 % needs
30 % less turning, 160 % and 200 % less still.

### Call

Call lets groups of stems take turns: the group whose turn it is plays, the stems of the other groups drop out; stems in
no group play on. Without groups of your own it is lead against texture.

1. Hold Call. The screen says `knob 1-3: group`.
2. Touch a stem's knob 1, 2 or 3 (any column 1-7): the stem joins group 1, 2 or 3; the knob does not move its sound.
   The screen lists the groups (`1 lead 2 pad,fx`). The first touch of a hold starts new groups; a hold without a touch
   keeps the ones you had.
3. Still holding, column 8's knob 1 (Fog) sets how long Call runs (own 8 bars, 1-32 bars, or open: until pressed
   again) and knob 2 (Thin) how long a turn is (own 2 bars, or 1, 2, 3, 4, 8 bars).
4. Let go, tap Call: it starts on the next phrase, group 1 first. Tap again to stop; every stem it muted comes back
   on the next bar (unless a Cut holds it).

One group alone takes turns with silence. The groups last until the track loads; a script or take can name them
(`"groups": [["1:6"], ["1:7", "2:5"]]`).

### Riser and Drone: phases

Riser and Drone rise on the stems you pick, each in one of three phases. Every phase ends on the macro's last bar (the
one), so a short phase starts late and rises fast.

1. Hold Riser (or Drone). The screen says `knob 1-3: phase`.
2. Touch a stem's knob 1, 2 or 3: the stem rises in phase 1 (**long**: the whole length), 2 (**balanced**: half of it)
   or 3 (**short**: the last quarter). The screen lists the picks (`long pad mid lead short fx`). The first touch of a
   hold starts new picks; a hold without a touch keeps the ones you had.
3. Still holding, column 8's knob 1 sets the length, knob 2 the intensity (default 50 %; 100 % takes each picked
   stem's Level all the way up).
4. Let go, tap it: it starts on the next bar.

Riser raises Level, Brightness and Space and snaps back on the one; Drone raises Level and Space and stays. Without picks
they rise on their own stems (Riser the texture, Drone the held, warm ones) over the whole length. The picks last until
the track loads; a script or take can name them (`"groups": [["1:5"], [], ["1:7"]]`: long, balanced, short).

**Which macros use the intensity:** every macro with a binding (Fades, LFOs): the colour ones (Spin, Wander, Pump,
Tide, Swell, Morph, Breath …), the builds, drops and breaks. Pure press, mute or hold macros (the Pats, Cuts, Shuffl,
Octave, Call) ignore it. To hear it, try **Pump** at 100 % and at 30 %: the duck goes from deep to barely there.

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
- several together: `kick+sub`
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
| `function` | `up`, `down`, `level`, `tension`, `break`, `peak`, `groove`, `reset`: what it does in the music (scenes read it) |
| `intent` | `rise`, `hit`, `peak`, `pattern`, `in`, `set`, `out`, `calm`, `colour`, `reset`: what it does to the energy (the colour, below) |
| `set` | a Set macro: the group's slots (`drums`, `kick+sub`, `mode:1`); it arms and confirms (above) and has no steps |
| `phases` | `true`: its bind steps play on the stems picked on the LC, in phases ([Riser and Drone](#riser-and-drone-phases)); the target's last word (`level`, `k1` …) picks the control |
| `intensity` | the default intensity, 0..1 (default 1) |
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
| `hold` | `<slots> b1` or `<slots> b2`: held from the step until the macro ends (a toggle add-on: on, then off) |
| `enter`, `leave` | `one`: the next muted stem comes in, or the next playing one goes out |
| `reset` | `all` |
| `release` | a target or `all`: bindings that are not the macro's own end |
| `macro` | another macro's name: it starts |
| `hit` | `{ "sample": "tr909/cr-00.wav", "gain": 0.5, "room": 0.3 }`: a one-shot (a file under `sc/samples/`) straight to the master, × the Master fader; `room` is its share in the reverb |

Presses, mutes and Break act at the bar a step names, like a hand's press just before that bar line; a `hit` sounds on
the bar itself.

```json
{ "name": "NoKick", "intent": "out", "function": "break", "length": 4,
  "steps": [{ "at": 0, "mute": "kick" }, { "at": 4, "unmute": "kick" }] }
```

Check the library with `npm run check-macros` (in `tools/`).

## In a script or a take

- **Auto-perform**: `{ "bar": 8, "macro": "drop", "length": 2, "intensity": 0.5 }` starts a macro at the next bar
  (length and intensity optional; `"length": "open"` runs it until stopped, `"every": 2` sets a Pat's every or Call's
  turn, `"groups"` Call's groups or Riser's and Drone's phases); `{ "bar": 16, "stop": "wander" }` stops one (`"all"`: every one).
  A Set step names where the Levels go: `{ "bar": 8, "macro": "level-set-1", "levels": { "1:1": 0.8 }, "glide": 4 }`
  (slot → level 0..1, glide in bars); without `levels` it glides to where the faders are, and `"arm": true` only arms it. See
  [auto-perform](auto-perform.md). A script started from a later bar drops the macros before it.
- **Takes** keep every macro started or stopped on the LC as these steps; the macro's own mutes and Fades are not
  recorded, so a replay plays the macro again. A Set keeps the levels it glided to, so its replay glides there too.
- `node trajectory/check-perform.mjs` checks the macro steps.

## How it works

- A macro's bindings do not count against the cap of 8 bindings made by hand; all bindings together stop at 64.
  Wander on a 14-stem track runs 28 LFOs: about 3 ms of language time per 16th (a 16th lasts about 121 ms at 124 BPM).
- Events go to the player's event log as `macro` (start, each step, end).
