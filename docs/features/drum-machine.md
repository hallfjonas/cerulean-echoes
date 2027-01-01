# Drum machine (track 031)

`031-drum-machine` is a drum machine on one Launch Control XL 3: 14 tracks in 7 columns, each with its own steps, level and
on / off switch. Column 8 is all drums. No Launchpad: it stays dark here and goes with a second Launch Control for the
melodic tracks later. The view (`/sc/instrument`) draws the whole Launch Control with its screen; a click presses, a
right-click holds a button until the next one, so the mouse can turn a knob meanwhile.

## Play

| | Kick | Low | Perc 1 | Perc 2 | Clap | Hats | Top | All |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| top button | 909 kick | Rumble | Congas | Agogo | Clap | Closed hat | Shaker | Fill (hold) |
| bottom button | 808 kick | Sub | Bongos | Rim | Snare | Open hat | Ride | Break (hold) |

| Control | What it does |
| --- | --- |
| Knobs 1-3 | **Colour** (dark, bright), **Decay**, **Reverb** of both tracks of the column (Low: **Duck**, how far the kick pushes it down, instead of Reverb); column 8: **Filter**, **Comp**, Reverb of everything |
| Fader | level of the column; column 8: of everything. All columns start at 0, so raise a fader to hear something |
| Track button | a **run** of that track (every 16th, kicks and open hat every 8th): a tap to the next beat, held for as long as you hold; a track that is off comes in for it |
| **Mute held** + a track button | that track on / off, at once |
| **Mute held** + knobs 1, 2 | the **level** of the column's top and bottom track |
| **Solo held** + a track button | that track alone; again: all back |
| Track button held + its column's knobs | only that track: Colour, Decay, Level (the run ends) |
| Novation button held | knobs are **Tune**, **Delay**, **Drive**; column 8: **Swing**, Delay, Drive |
| Page ▲ or ▼ | play → steps → play |
| Record, Play | as in every track |

Colour, Decay, Tune and Filter are neutral in the middle. Group and track add up. Filter (24 dB, a little resonance: dark to the
left, thin to the right), Comp and Drive of column 8 are one bus for all drums (`sc/lib/drumbus.scd`).

## Steps

| Control | What it does |
| --- | --- |
| 16 buttons | the steps of one track: a tap sets or clears one, from the next bar |
| Track ◀ ▶ | the track before, the next track |
| Page held + a track button | straight to that track |
| A step held + knobs 1-3 of any column | its **Volume**, **Chance**, **Roll** |
| Knobs 1-3 of a column | **Density**, **Variation**, **Steps** (length) of the track pressed last in that column |
| Column 8 | **Swing**; **Pattern** of this track; **Groove**: the same pattern number on every track |

Patterns: House, Tech, 2step, Break, Elec, Latin. Each track keeps its changes in the pattern they were made in, so
another pattern and back loses nothing. Mute and Solo held work as in Play.

## What the Launch Control shows

- Buttons: a colour per column, bright = on, dim = off, white = held, dark grey = silent through a solo. In the steps: one
  colour, white = the playhead.
- Knobs: a colour per row while playing, blue while Novation is held, violet in the steps, orange for patterns, white for one
  track or one step.
- Page lit bright = you are in the steps, Track ◀ ▶ lit = they work.
- Screen while playing: the two button rows. A capital = heard, a small letter = on but silent, a dash = off. In the steps:
  the track, its pattern, the two rows of steps (`x...x...`). While a knob turns: whose sound, which value, how far it
  reaches. A fader that does nothing yet says where it has to go (`raise to 40%`).

## The sounds

Kicks, sub, snare and clap are synthesized: the 909 kick with the attack of a 909 sample, the 808 kick as a model of the real
one's circuit. It is one drum that rings on and is struck, so a hit meets what is still ringing and every hit of a roll differs a
little. It runs as a small plugin (`sc/plugins/`, nothing to install; model by ChatGPT Codex, fitted to 17 recordings and checked on 7
others; about 0.3 % of a core). Colour is its Tone knob, Decay its knob of the same name. If the plugin does not load, the older kick
(`sc/sounds/kick808.scd`) plays and the log says so. How loud hits get on top of each other is an assumption: no recording of a
real roll was found. Every clipper (Drive) runs at four times the sample rate (`~ce.softClip`);
the 909 kick's is the plain one it shares with 030. The rumble is the one of 008 and 030: the
kick again, low-passed, in a dark room of its own (`sc/sounds/drumRumble.scd`, orbit 3). Rim, hats and ride are
909 samples (the real one plays samples for hats and ride), congas, bongos, agogo and shaker 727 samples. Every knob was measured at
five positions on every track (2027-01-01): it changes the sound all the way, at about the same loudness.

## For the file

`sc/tracks/031-drum-machine/031-drum-machine.instrument`: `"drumMachine": true`, per column a name, an optional start `reverb` and two
`variants` with `voice` (a key of `~ce.dmVoices`), `db` and `on`. To change a column, change its two voices. Code:
`sc/lib/drummachine.scd` (layout, sounds, start patterns), `sc/sounds/drum*.scd`, `sc/sounds/kick909Body.scd`;
the steps are `sc/lib/performseq.scd`. Levels: each track alone at fader 1 meets its role's target (stems.md, "Loudness").
Tests: `tools/sc-test/run.scd`, the block `031-drum-machine`.
