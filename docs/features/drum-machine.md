# Drum machine (track 031)

`031-drum-machine` is a drum machine on one Launch Control XL 3: 14 tracks in 7 columns, each with its own 16 steps, level
and on / off switch. Column 8 is all drums. First test version: one pattern, existing samples. No Launchpad: it stays dark here and
goes with a second Launch Control for the melodic tracks later. The view (`/sc/instrument`) draws the whole Launch Control
with its screen; a click presses, a right-click holds a button until the next one, so the mouse can turn a knob meanwhile.

## Play

| | Kick | Low | Perc 1 | Perc 2 | Clap | Hats | Top | All |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| top button | 909 kick | Rumble | Congas | Agogo | Clap | Closed hat | Shaker | Fill (hold) |
| bottom button | 808 kick | Sub | Bongos | Rim | Snare | Open hat | Ride | Break (hold) |

| Control | What it does |
| --- | --- |
| Knobs 1-3 | **Colour** (dark, bright), **Length**, **Reverb** of both tracks of the column; column 8: **Filter**, Length, Reverb of everything |
| Fader | level of the column; column 8: of everything. All columns start at 0, so raise a fader to hear something |
| Track button, short press | track on / off, at once, when you let go |
| Track button held + its column's knobs | only that track: Colour, Length, **Level** |
| Novation button held | knobs are **Tune**, **Delay**, **Drive**; column 8: **Swing**, Delay, Drive |
| Solo held + top button, Mute held + bottom button | solo or mute the column, from the next bar (yellow or red while it waits); also in the steps |
| Record, Play | as in every track |

Colour, Length and Tune are neutral in the middle. Group, track and column 8 add up.

## Steps

| Control | What it does |
| --- | --- |
| Page ▼ | the steps of the track you pressed last; the 16 buttons are steps 1-16 |
| Page ▼ held + a track button | the steps of that track |
| Page ▲ | back to playing, always |
| Tap a step | on or off, from the next bar |
| Hold a step + its column's knobs | its **Volume**, **Chance**, **Roll** |
| Knobs 1-3 of any column | **Density**, **Variation**, **Steps** (the pattern's length) of the track picked last in that column |
| Column 8, knob 1 | **Swing** |

## What the Launch Control shows

- Buttons: a colour per column, bright = on, dim = off, white = held. In the steps: one colour, white = the playhead.
- Knobs: a colour per row while playing, blue while Novation is held, violet in the steps, white for one track or one step.
- Page ▲ / ▼: the bright one is where you are.
- Screen while playing: the two button rows. A capital = heard, a small letter = on but silent (fader down, muted), a dash =
  off. In the steps: the track, its length and the two rows of steps (`x...x...`). While a knob turns: whose sound, which
  value, how far it reaches. A fader that does nothing yet says where it has to go (`raise to 40%`).

## For the file

`sc/tracks/031-drum-machine/031-drum-machine.instrument`: `"drumMachine": true`, per column a name, an optional start `reverb` and two
`variants` with `voice` (a key of `~ce.dmVoices`), `db` and `on`. To change a column, change its two voices. Code:
`sc/lib/drummachine.scd` (layout, sounds, start patterns), `sc/sounds/drumSample.scd`, `sc/sounds/drumLow.scd`, `sc/sounds/kick909Body.scd`;
the steps are `sc/lib/performseq.scd`. Levels: each track alone at fader 1 meets its role's target (stems.md, "Loudness").
Tests: `tools/sc-test/run.scd`, the block `031-drum-machine`.
