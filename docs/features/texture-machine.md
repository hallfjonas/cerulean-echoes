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
| 2 | tops | hats, 909 clap, congas, shakers, (free), (free) |
| 3 | bass | root bass, rolling bass, sparse bass, groove bass, funk bass, fm bass |
| 4 | melody | fm loop, blips, fm mallets, lead blips, acid 303, italo arp |
| 5 | harmony | pump pads, strings, saw stab, acid stab, drone, shimmer |
| 6 | events | accents, ticks, metal, clank, morse, glitch |
| 7 | atmosphere | hiss, sea wind, swirl, riser, birds, dove |
| 8 | Global | mood, home, chord 3, 4, 5, 6, (free), build (below) |

The sounds come from track 019 (its stems and its Launchkey pad voices), two noise stems of track 007 and the stem library
(`sc/stems/`). The track holds at most 27 stems (14 slots, 8 backing, 5 free fx slots), so three pads (low 6, tops 5-6) stay free.

## How to play it

- Pick `030-texture-machine` in the track list and press Play.
- Click a pad to switch that variant on or off. Several variants of one column can play at once.
- A variant switches at once, no waiting for the bar: a stem keeps playing silently while it is off, so it comes back
  on the beat. A sound effect (pad voice) starts on the next 16th; the two noise stems of column 7 follow on their
  next note.
- A lit pad plays, a dim pad is off. Rows 7 and 8 of columns 1-7, the top round buttons and the side buttons 3-8 are
  dark: they have no job yet.
- Hold a pad and turn the column's knob 1: that variant gets louder or quieter (while you hold, the knob shows its
  level). Letting go after a turn does not switch the pad.
- The pad of a column you pressed last is its **last-touched** sound (none pressed yet: its first sound that plays).
  The column's two Launch Control buttons act on it.
- Right-click a pad (on the real Launchpad: hold it for about half a second): **adjust mode** for that sound. The pad
  pulses and the whole Launch Control edits only this sound (table below). Right-click it again, press its column's
  button 2, or put another sound into adjust mode to leave; it keeps playing.

### Column 8 and the side buttons

Column 8 plays the whole machine (from the top):

| Pad | What it does |
|---|---|
| mood | the next mood, from the next bar (it flashes while it waits); after the last one the first again |
| home | back to the first mood (Dark), from the next bar; lit while Dark plays |
| 3, 4, 5, 6 | the chord: every harmonic layer (bass, pads, stabs, lead …) moves its root to that step of the mood's scale, from the next bar, and stays there. The lit pad is the chord playing; press it again to go back to chord 1 (the home chord). A pad that flashes is waiting for the bar (arriving, or leaving) |
| (row 7) | free |
| build | hold it: Tension rises from where it is to full over 8 bars; let go: it falls back within a bar |

There are no automatic chord changes: the machine stays on chord 1 until a chord pad is pressed. The chord pads move the
root by steps of the scale: 3 = two steps up, 4 = three up, 5 = three down, 6 = two down.

The moods, all on F: Dark, Tight, Warm, Eastern, Bare (only five notes, so the chord pads move by bigger steps there),
Edge. The Launch Control's Chapter button steps through the same six moods as the mood pad. The track starts in Tight.

The round side buttons (right edge, from the top):

| Button | What it does |
|---|---|
| echo | hold it: everything goes into the echo; let go: back to the Echo fader |
| fog | hold it: Fog closes smoothly over 2 beats; let go: it opens again (2 beats) |

Build, echo and fog never move a fader: what plays is the fader or the hold, whichever is higher. So a fader does not
jump and keeps its pickup; while you hold, a fader that sits higher still wins.

A real Launchpad X works the same way: plug it in and the engine switches it to Programmer mode. The on-screen pads send
exactly the notes the device sends, so the hardware needs no extra setup.

### Launch Control XL 3

| Control | What it does |
|---|---|
| Faders 1-6 | for the whole mix: Fog (muffled), Thin (no low end), Resonance (a ringing peak at Fog's edge), Space (hall), Echo, Tension (as in 019: echo and hall up, strings rise, a snare roll) |
| Faders 7-8 | free for now |
| Knobs, columns 1-7 | Level, Density, Complexity of that column |
| Button 1 (top) | **Pattern**: the next pattern of the column's last-touched sound, from the next bar |
| Button 2 (bottom) | **Adjust**: adjust mode on / off for the column's last-touched sound; lit while it is on |
| Hold Solo/Arm + button 1 | solo the column, from the next bar (again: solo off) |
| Hold Mute/Select + button 2 | mute the column, from the next bar (again: on) |
| Column 8 | buttons Chapter (the next of six moods) and Break; knobs free |

While Solo/Arm or Mute/Select is held, the other column buttons do nothing.

In adjust mode the 21 knobs of columns 1-7 belong to the one sound; the view and the Launch Control's displays show
their names. A knob without a name does nothing.

| Knobs | In adjust mode |
|---|---|
| Column 1 | Level (this sound only), Density, Complexity |
| Column 2 | Colour, Space |
| Column 3 | the sound's own three knobs (as in its stem track: for example Brightness, Space, Length) |
| Columns 4-5 | its knob pages 2 and 3 (for example its strip: Thin, Pan, Echo), if it has them |
| Columns 6-7 | free |

A sound effect (pad voice) has Level, Density (how often it plays), Complexity (Burst), Colour (Resonance) and Space,
and on column 3 Offset, Crush and Echo.

- **Level** sets the whole column; each variant plays at Level × its own level.
- **Density** starts in the middle (as written). Turn it down and notes drop out; turn it up and some notes are repeated
  a 16th later, quieter. For the sound effects (birds, metal …) it is how often they play. Each sound has its own
  Density (adjust mode); the column knob moves all of them by as much as you turn.
- **Complexity** (and in adjust mode **Colour** and **Space**) move the sound's own matching knob (for example its
  Brightness). A sound without a matching knob does not react. The column knobs start in the middle.
- The sounds' own second buttons (Echo throw, Lift …) have no place on the Launch Control here for now.
- One Launch Control page: the view shows Mode 1 only (an LC switched to Mode 2 with Page ▲ / ▼ still does the same).
  The Launch Control's stem menu and Edit are off here: the Launchpad picks the sounds.
- The Launchkey's keys play nothing here; its drum pads still switch the sound effects, as the Launchpad does (also at
  once).

## Good to know

- The instrument file is `sc/tracks/030-texture-machine/030-texture-machine.instrument`: a stem track plus the list of
  columns and variants (`sc/lib/instrument.scd` explains the format). Its frame is a copy of 019's, so 019 is unchanged.
- The Launchpad driver is `sc/lib/launchpad-x.scd`; the view is `sc/ui/instrument.html`.
- `npm run verify-sc -- sc/tracks/030-texture-machine/030-texture-machine.instrument` checks that it loads and that a
  tap switches a variant at once; `npm test` also checks the Launch Control's level, pattern, adjust mode, mute and
  solo (with the held buttons), Density, and column 8 (mood, home and the chord pads switch at the next bar, every mood
  plays, build, echo and fog come back on release).
- Column 8 and the side buttons are the frame's (`lpPad8`, `lpSide`, `lpLeds8`, `lpLabels` in the frame;
  `sc/lib/instrument.scd` hands them over).
- Which knob of a sound Colour, Space and Complexity move is set per variant in the instrument file (`knobs`).

## Related

- [Live tracks](live-tracks.md), [Stems](stems.md), [Controllers](controllers.md)
