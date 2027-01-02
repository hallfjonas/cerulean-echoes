# Texture machine

A live instrument that is played on a Launchpad grid: eight layers side by side, each with a few variants that can
play together. It is the first step of a larger plan (several players, layers that react to each other); this page
describes what works now.

## What it is

`030-texture-machine` loads in the player like a live track (Live page, Record, takes). Its view is laid out as the
devices stand on the desk: the Launch Control on top of the Launchpad X, both as wide (each LC column over its
Launchpad column), the row names once on the left. Right of them, on the same lines: the live spectrum (as high as the
LC), under it the set's last 60 minutes as a waterfall (now at the top, the same frequency axis), and one line on the
Launchpad's bottom edge: tempo, mood and chord on the left, the 8 bar marks and 4 beat dots on the right. Lights that
wait for the bar fade softly instead of blinking.

| Column | Layer | Variants (rows 1-6, calm at the top, intense below) |
|---|---|---|
| 1 | low | kick, 909 kick, rumble, sub, pump sub, (free) |
| 2 | tops | hats, 909 clap, congas, swung 16ths, (free), (free) |
| 3 | bass | root bass, rolling bass, sparse bass, groove bass, funk bass, fm bass |
| 4 | melody | fm loop, blips, fm mallets, lead blips, acid 303, italo arp |
| 5 | harmony | pump pads, strings, saw stab, acid stab, drone, shimmer |
| 6 | events | metal hits, radio, accents, ticks, metal, glitch |
| 7 | atmosphere | hiss, sea wind, swirl, riser, birds, dove |
| 8 | Global | mood, home, chord 3, 4, 5, 6, (free), build (below) |

All 15 stems of track 019 are here as copies: the same stem files on the same slots (kick, rumble, sub, root bass,
congas, hats, pump pads, strings, saw stab, acid stab, fm loop, blips; metal hits, radio, accents), with 019's knobs,
patterns and the knobs that act across stems (rumble's Filter, Decay, Motion for kick, rumble and sub; the strings'
Swell, Width, Release for pads and strings; the stabs' and the leads' shared knobs). Nothing is layered on top of them.
The other stems come from the stem library, the pad voices (drone, ticks, birds …) are 019's Launchkey pad sounds.
The machine holds at most 27 stems (14 slots, 8 backing, 8 fx), so three pads (low 6, tops 5-6) stay free.

## How to play it

- Pick `030-texture-machine` in the track list and press Play.
- Click a pad to switch it on or off. A sound that is off starts at once and becomes its column's **active** sound.
  A sound that plays stops with one click, active or not; if it was the active one it stays active, so the Launch
  Control keeps its knobs. Several sounds of one column can play at once.
- Right-click a pad (on the real Launchpad: hold it for about half a second): it becomes active without starting or
  stopping.
- A sound switches at once, no waiting for the bar: a stem keeps playing silently while it is off, so it comes back on
  the beat. A sound effect (pad voice) starts on the next 16th.
- Every sound starts at level 0: start it, then raise its fader on the Launch Control (below).
- A lit pad plays, a dim pad is off; the view marks each column's active sound. Rows 7 and 8 of columns 1-7 and the
  side buttons 3-8 are dark: they have no job yet.
- Top button **impulse**: press it to switch it on (it stays lit), press again for off. It has no sound job yet. The
  **dice** button next to it has no job either.

### Column 8 and the side buttons

Column 8 plays the whole machine (from the top):

| Pad | What it does |
|---|---|
| mood | the next mood, from the next bar (it flashes while it waits); after the last one the first again |
| home | back to the first mood (Dark), from the next bar; lit while Dark plays |
| 3, 4, 5, 6 | the chord: every harmonic layer (bass, pads, stabs, lead …) moves its root to that step of the mood's scale, from the next bar, and stays there (on top of the pump pads' progression). The lit pad is the chord playing; press it again to go back to chord 1 (the home chord). A pad that flashes is waiting for the bar (arriving, or leaving) |
| (row 7) | free |
| build | hold it: Tension rises from where it is to full over 8 bars; let go: it falls back within a bar |

There are no automatic chord changes until you ask for them: the machine stays on chord 1 until a chord pad or the pump
pads' Chords button (019's progressions) is pressed. The chord pads move the
root by steps of the scale: 3 = two steps up, 4 = three up, 5 = three down, 6 = two down.

The moods, all on F: Dark, Tight, Warm, Eastern, Bare (only five notes, so the chord pads move by bigger steps there),
Edge. The Launch Control's Chapter button steps through the same six moods as the mood pad. The track starts in Tight.

The round side buttons (right edge, from the top):

| Button | What it does |
|---|---|
| echo | hold it: everything goes into the echo; let go: back to the Echo knob |
| fog | hold it: Fog closes smoothly over 2 beats; let go: it opens again (2 beats) |

Build, echo and fog never move a control: what plays is the knob (Fog: the fader) or the hold, whichever is higher. So
nothing jumps and the Fog fader keeps its pickup; while you hold, a control that sits higher still wins.

A real Launchpad X works the same way: plug it in and the engine switches it to Programmer mode. The on-screen pads send
exactly the notes the device sends, so the hardware needs no extra setup.

### Launch Control XL 3

Each column 1-7 plays its active sound (the pad pressed last in that Launchpad column; nothing pressed yet: the
column's first) with that sound's own controls, exactly as in its stem track. The view and the Launch Control's
displays show the sound's name and its control names.

| Control | What it does |
|---|---|
| Knobs 1-3 | the active sound's own three knobs (for the kick: Brightness, Space, Punch; for a sound effect: see below) |
| Fader | the active sound's level. It has pickup: after you switch to another sound the fader does nothing until it meets that sound's level, so no level jumps. The other sounds of the column keep their own levels |
| Button 1 (top) | the active sound's **Pattern** (the pump pads: **Chords**, 019's chord progressions), from the next bar |
| Button 2 (bottom) | the active sound's own second button (Drop out, Echo throw, Octave …); lit while it is on |
| Hold Solo/Arm + button 1 | solo the column, from the next bar (again: solo off) |
| Hold Mute/Select + button 2 | mute the column, from the next bar (again: on) |
| Column 8 | knobs **Tension**, **Echo**, **Thin**, fader **Fog**; buttons **Chapter** (the next of six moods) and **Break** |

The sound effects (pad voices) have these knobs. All start at 0, which is the sound as before.

| Sound effect | Knob 1 | Knob 2 | Knob 3 |
|---|---|---|---|
| ticks, metal, glitch, hiss | **Rate**: how often it plays, up to 4× (at most every 16th) | **Cluster**: each hit becomes 2-6 quick hits that fade | **Space**: more room and echo |
| riser | **Tone**: brighter | **Length**: 2 to 4 bars | **Space** |
| drone, dove | **Tone**: brighter | **Motion**: its slow sweep from 8 bars down to 2 | **Space** |
| shimmer | **Tone**: brighter | **Length**: longer notes | **Space** |
| birds | **Tone**: brighter | **Calls**: 2 to 4 kinds of birds | **Space** |

The Launchkey's knobs 2-4 are the same three when a drum pad is their target (knob 1: Level). Each sound effect has
its own room, so two sound effects never share a Space.

While Solo/Arm or Mute/Select is held, the other column buttons do nothing. There is no column volume: each sound has
its own level and nothing else scales it.

- One Launch Control page: the view shows Mode 1 only (an LC switched to Mode 2 with Page ▲ / ▼ still does the same).
  The Launch Control's stem menu and Edit are off here: the Launchpad picks the sounds.
- The Launchkey's keys play nothing here; its drum pads still switch the sound effects, as the Launchpad does (also at
  once).
- The mix: the 019 stems keep their 019 balance; each variant may have a gain in dB in the instrument file (`db`):
  the sound effects are raised (+9 dB, the riser +6 dB), the swung shakers lowered (−10 dB).

## Good to know

- The instrument file is `sc/tracks/030-texture-machine/030-texture-machine.instrument`: a stem track plus the list of
  columns and variants (`sc/lib/instrument.scd` explains the format). Its frame is a copy of 019's, so 019 is unchanged.
- The Launchpad driver is `sc/lib/launchpad-x.scd`; the view is `sc/ui/instrument.html`.
- `npm run verify-sc -- sc/tracks/030-texture-machine/030-texture-machine.instrument` checks that it loads and that a
  tap switches a variant at once; `npm test` also checks that a column's controls reach its active sound (knobs,
  level with pickup, pattern, button 2), a sound effect's level and knobs, mute and solo (with the held buttons),
  impulse, and column 8 (mood, home and the chord pads switch at the next bar, every mood plays, build, echo and fog
  come back on release).
- Column 8 and the side buttons are the frame's (`lpPad8`, `lpSide`, `lpLeds8`, `lpLabels` in the frame;
  `sc/lib/instrument.scd` hands them over).

## Sequencer rehearsal

Choose **030-sequencer-rehearsal** in Live for the first drum and bass experiment. Press Play and raise the
first three faders for kick, hats and bass. The hats and bass start on the preset groove. Their first two knobs
are **Density** and **Variation**. Density at the midpoint gives you the written pattern. Turn it down for
fewer hits or up for ghost notes. Variation adds changes between bars. The third knob shapes the sound.

A fader controls the whole column even when you select another sound. The three ordinary knobs adjust
**Density**, **Variation**, and **Tone** for the sounds in the column that support those controls. Turning a
shared knob moves those sounds together. An unused role is dimmed, including Density on the straight kick.

Tap row 7 in the hats or bass column to freeze the last completed bar at the next bar line. Tap again to resume
variation. Hold row 7 to recall the lane's starting pattern and sequencer settings on the next bar. Level and
sound controls stay playable while the pattern is frozen. The bass keeps following the frame's harmony.

Try taking both lanes from sparse to busy over the steady kick, freezing the bass while the hats move, then
returning both to their starting grooves. Listen for changes you can repeat without looking at the screen.

### Hold a pad to edit

Hold a sound's pad for about 0.4 seconds. It pulses and **Density**, **Variation**, and **Tone** stay at the same
positions in that column. While you hold, those knobs adjust that sound alone. The following two LC columns
offer **Trim**, **Length**, **Space** and **Cluster**, **Depth**, **Rate**. They wrap from column 7 to 1 so the
global column stays available. A dash shows an unavailable assignment. Trim sets one sound's level inside its
column, while its fader remains the level of the whole column.

Release to return to column control. The edited sound keeps its changes and its on or off state. A right-click
or Control-click in the virtual grid selects the pad for focus. A quick ordinary tap toggles it. In the virtual
grid, focus a pad and hold **Space** to leave the mouse free for the knobs. **Escape** releases a virtual hold.

### Hat Shape

With **seq hats** focused, tap row 8 in the tops column. It flashes until the next bar, when the LC's three tops
knobs become **Steps**, **Pulses**, and **Rotate**. The first entry plays five evenly spread hits over 16 steps.
Shorter cycles continue across bar lines. The fader still controls level, and row 7 can freeze a bar of shaped hats.
Tap row 8 again to return to the authored groove and its Density, Variation, and Tone knobs on the next bar.

### Texture patch

Top button 3, **Mod**, opens the routing controls.

Turn on **Ticks** and **Metal** in the Events column and raise its fader. Side button 3, **Couple**, makes every fourth
audible tick eligible for a quieter metal reply on the next 16th. The virtual **Reply chance** control sets the
chance of that reply. **Reply level** sets the answer's volume. **Metal pattern** sets Metal's independent
rhythm level. To hear the route by itself, set Metal pattern to zero, Reply chance to full, and bring up Reply level.
The patch adds at most one reply per beat. Turn Couple off or stop either voice to clear the pending reply.

Bring up **Sea Wind** in the Atmosphere column and tap side button 7, **Filter**, for a continuous filter sweep.
The virtual **Sea Wind depth** and **Filter rate** controls set the amount and a cycle of four to sixteen bars.
Depth at zero gives Sea Wind its unmodulated cutoff.

Bring up **Shimmer** in the Harmony column and tap side button 5, **Pan**, to move it left and right while the
notes are sounding. **Shimmer pan depth** and **Pan rate** control the stereo balance independently of the
Sea Wind filter. The rate covers four to sixteen bars, and depth at zero leaves Shimmer's stereo balance as it was.
Try both LFOs with the kick out, then bring the kick and bass back while the textures keep moving.

**Drift** is a third LFO with its own depth and rate in seconds. Choose Ticks pan, Metal pan, or both using
**Drift target**. Side button 6 switches between both targets and bypass from the Launchpad.

Side button 4 toggles the first route of **LFO 1**, which starts assigned to Dove Pan. In Mod, use
row 7 to choose a source and row 8 to bypass its routes. Set the route destinations in the browser. See [Live instrument redesign](live-instrument-redesign.md) for all of the pilot's controls.

## Related

- [Live tracks](live-tracks.md), [Stems](stems.md), [Controllers](controllers.md)

## Step mode on the Launch Control

Track **030-drum-steps** is `030-texture-machine` with one addition: the LC's 16 column buttons can be the 16 steps of
the kick or the hats. Stems, layout and knobs are the texture machine's.

| Control | In step mode |
| --- | --- |
| Page ▲ or ▼ | step mode on and off (Launchpad: top 7, `steps`) |
| Track ◀ ▶ | kick or hats (Launchpad: top 8, `voice`) |
| Tap a button | that step on or off; top row = steps 1-8, bottom row = 9-16 |
| Knobs of the voice's column | **Density**, **Variation**, **Length** |
| Hold steps and turn these knobs | their **Volume**, **Chance** and **Roll** (1-4 hits) |
| Second layer (Novation button, below) and tap buttons 1-4 | the voice's pattern 1-4, from the next bar |
| Second layer and turn these knobs | **Swing**, **Accent** and **Rotate** (the whole pattern 0-15 steps later) |

- Changes play from the next bar. The other knobs, all faders, and held Solo/Arm or Mute/Select work as always. Pattern,
  button 2, Chapter and Break wait until you leave step mode.
- A step you set yourself always plays, unless you give it a Chance. Density adds or removes only the groove's own extra
  hits around it. The random choices are the same on every run.
- Length 15 or less runs on across the bar line, so the pattern moves against the others. Length 16 is back on the bar.
- Lights: the column's colour, bright = plays, dim = silent, dark = beyond the length, white = the playhead.
- On the screen, right-click a step to hold it, turn the knobs, and right-click again to let go.
- Levels: every sound was measured alone at fader 1, with its knobs at 0 and in the middle, and its `db` set so that the
  louder of the two meets the target of its role (docs/features/stems.md, "Loudness"), with at most +6 dB. Below the
  target by that limit: rumble, root / sparse / groove bass, pump pads, sea wind.
- Each voice has four patterns of its own, with their own steps, density and length. Outside step mode the column's button 1
  goes to the next one at the next bar. The hats start with their four grooves (straight, swung, 8ths, groove; the shaker and
  clap go with them), the kick with 4/4 in all four.
- Kick, button 1 held outside step mode: double time, the pattern at twice the speed until you let go. It does not change the
  pattern; a press under 0.25 s does.
- **kick** and **909 kick** share one set of steps: step mode shows the one you picked in the column.
- Pause and Stop keep the steps. This track cannot be saved as a new track yet, as `030-texture-machine`.

An instrument opts in with `"stepVoices": ["1:1", "1:6"]`: slots whose variant has a `seqProfile`. Code:
`sc/lib/stepmode.scd`, `sc/lib/performseq.scd`; the stems are `sdSynthMod/steps-kick.scd` and `clap909/steps-tops.scd`.

### Second layer of knobs

In `030-drum-steps`, the **Novation button** of the LC (the small one next to Solo/Arm) gives the three knobs of columns
1-7 a second job: the second page of the column's active sound (**HPF**, **Pan**, **Delay** for most stems). Hold it while
you turn, or tap it and it stays on until the next tap; the LC's screen says `layer 2`. The 909 kick has the
parameters of the TR-1000's analog 909 bass drum: **Tune** (depth of the pitch envelope), **Decay**, **Attack** and on the second
layer **Pitch**, with **Drive** and **Reverb** beside it. Shift cannot do this: while it is held, the LC
only shows a knob's value and sends nothing.
The pad voices (drone, shimmer, ticks, metal, glitch,
hiss, riser, birds, dove) have no second page yet (`-`). On the screen, the Launchpad's top 6 (`layer 2`) switches the
layer. An instrument opts in with `"shiftLayer": true`. Code: `sc/lib/shiftlayer.scd`; the kick's sound is
`sc/sounds/kick909Body.scd`.
