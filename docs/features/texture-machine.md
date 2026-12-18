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

| Column | Layer | Variants (rows 1-6, from the top) |
|---|---|---|
| 1 | Low | kick, rumble, sub |
| 2 | Tops | congas, hats, accents, ticks |
| 3 | Bass | root bass |
| 4 | Lead | fm loop, blips |
| 5 | Stabs | pump pads, strings, saw stab, acid stab |
| 6 | Events | birds, dove, metal, clank, morse, glitch |
| 7 | Atmosphere | drone, shimmer, hiss, riser, sea wind, swirl |
| 8 | Global | (later) |

The sounds come from track 019 (its stems and its Launchkey pad voices) and two noise stems of track 007.

## How to play it

- Pick `030-texture-machine` in the track list and press Play.
- Click a pad to switch that variant on or off. Several variants of one column can play at once.
- A stem variant switches at the next bar (the pad flashes until then); a pad voice starts on the next bar.
- A lit pad plays, a dim pad is off. Rows 7 (freeze) and 8 (coupling) and the round buttons are shown but do nothing
  yet.
- Hold a pad and turn the column's knob 1: that variant gets louder or quieter (while you hold, the knob shows its
  level). Letting go after a turn does not switch the pad.
- Right-click a pad (on the real Launchpad: hold it for about half a second): **edit focus**. The pad pulses and the
  column's three knobs become that sound's own knobs, with their own names. Its buttons become the sound's own buttons
  too (pattern, and its action such as Echo throw). Click the pulsing pad to leave the focus; it keeps playing.

A real Launchpad X works the same way: plug it in and the engine switches it to Programmer mode. The on-screen pads send
exactly the notes the device sends, so the hardware needs no extra setup.

### Launch Control XL 3

| Control | What it does |
|---|---|
| Faders 1-6 | for the whole mix: Fog (muffled), Thin (no low end), Resonance (a ringing peak at Fog's edge), Space (hall), Echo, Tension (as in 019: echo and hall up, strings rise, a snare roll) |
| Faders 7-8 | free for now |
| Knobs, columns 1-7, page 1 | Level, Density, Complexity of that column |
| Knobs, page 2 | Colour, Space, and the own third knob of the sound focused last |
| Top button | mutes the column at the next bar (in edit focus: the sound's own pattern button) |
| Bottom button | switches the knobs between page 1 and page 2; lit on page 2 (in edit focus: the sound's own second button) |
| Column 8 | buttons Chapter (the mood) and Break; knobs free |

- **Level** sets the whole column; each variant plays at Level × its own level.
- **Density** starts in the middle (as written). Turn it down and notes drop out; turn it up and some notes are repeated
  a 16th later, quieter. For the sound effects (birds, metal …) it is how often they play.
- **Complexity**, **Colour** and **Space** move each sound's own matching knob (for example its Brightness) up or down
  by as much as you turn. A sound without a matching knob does not react. They also start in the middle.
- One Launch Control page: the view shows Mode 1 only (an LC switched to Mode 2 with Page ▲ / ▼ still does the same).
  The Launch Control's own stem functions (stem menu, solo, Edit) are off here: the Launchpad picks the sounds.
- The Launchkey's keys play nothing here; its drum pads still switch the sound effects, as the Launchpad does.

## Good to know

- The instrument file is `sc/tracks/030-texture-machine/030-texture-machine.instrument`: a stem track plus the list of
  columns and variants (`sc/lib/instrument.scd` explains the format). Its frame is a copy of 019's, so 019 is unchanged.
- The Launchpad driver is `sc/lib/launchpad-x.scd`; the view is `sc/ui/instrument.html`.
- `npm run verify-sc -- sc/tracks/030-texture-machine/030-texture-machine.instrument` checks that it loads and that a
  tap switches a variant; `npm test` also checks the Launch Control's level, page, focus and mute, and Density.
- Which knob of a sound Colour, Space and Complexity move is set per variant in the instrument file (`knobs`).

## Related

- [Live tracks](live-tracks.md), [Stems](stems.md), [Controllers](controllers.md)
