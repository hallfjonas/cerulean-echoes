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
| Knobs 1-3 | **Colour** (dark, bright), **Decay**, **Reverb** (Low: **Duck**, how far the kick pushes it down, instead of Reverb); kick: **Punch** (the first 12 ms), **Decay**, **Body** (the 50-250 ms after it); column 8, every drum: **Reverb**, **Delay**, **LPF** |
| Fader | level of the column; column 8: **HPF** of everything, open at the bottom: pull it down for the drop. All columns start at 0, so raise a fader to hear something |
| Track button | a **run** of that track (every 16th, kicks and open hat every 8th): a tap to the next beat, held for as long as you hold; a track that is off comes in for it |
| **Mute held** + a track button | that track on / off, at once. With the mouse: right-click the button (with Shift it is held instead) |
| **Mute held** + knobs 1, 2 | the **level** of the column's top and bottom track |
| **Solo held** + a track button | that track alone; again: all back |
| Track button held + its column's knobs | that track's knobs, whichever one they had before (the run ends) |
| Novation button held | knobs are **Tune** (an octave both ways, kick and low 5 semitones), **Delay**, **Drive**; kick: **Colour** instead of Delay; column 8: **Tune** (6 semitones both ways, in semitones), **BPM** (20 both ways), **Comp**, of everything |
| Page ▲ | the patterns; again: back to play |
| Page ▼ | the steps; again: back to play |
| Record, Play | as in every track |

Every track has its own values. The knobs are those of the track that is on; with both on, of the one pressed last: its button is
lighter. The fader is common. Colour, Decay, Tune, Punch and Body are neutral in the middle. Track and column 8 add up. LPF, HPF (24 dB, a little resonance) and Comp of column 8
are one bus for all drums (`sc/lib/drumbus.scd`), neutral at 0. Shift held and a knob or fader moved: the Launch Control shows its
name and value and changes nothing.

## Patterns (Page ▲)

| Control | What it does |
| --- | --- |
| First six top buttons | House, Tech, 2step, Break, Elec, Latin: that pattern for every track, from the next bar. Lit = all tracks have it |
| Knobs 1, 2 of a column | the pattern of its top and bottom track alone |
| Faders, Fill, Break, Mute, Solo and Novation held | as in play |

The screen shows each track's pattern as a number (1 = House) where its button lies, and `mixed` when they differ.

## Steps (Page ▼)

| Control | What it does |
| --- | --- |
| 16 buttons | the steps of one track: a tap sets or clears one, from the next bar |
| Track ◀ ▶ | the track before, the next track |
| Page held + a track button | straight to that track |
| A step held + knobs 1-3 of any column | its **Volume**, **Chance**, **Roll** |
| Knobs 1-3 of a column | **Density**, **Variation**, **Steps** (length) of the track pressed last in that column |
| Column 8 | knob 1: **Swing** |

Each track keeps its changes in the pattern they were made in, so
another pattern and back loses nothing. Mute and Solo held work as in Play.

## What the Launch Control shows

- Buttons: a colour per column, bright = on, dim = off, white = held, dark grey = silent through a solo. In the steps: one
  colour, white = the playhead.
- Knobs: a colour per row while playing, blue while Novation is held, violet in the steps, orange for patterns, white for one
  track or one step.
- Page ▲ lit bright = you are in the patterns, ▼ = in the steps, Track ◀ ▶ lit = they work.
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

LPF and HPF are state-variable filters (`sc/plugins/src/CeSvf.cpp`); they do not jump when they are moved fast.

The reverb is JPverb (`sc/lib/reverbjp.scd`, a plugin in `sc/plugins/`), as long and as loud as the convolution it replaces; if the
plugin does not load, the convolution plays. The rumble keeps its own room, the convolution. Only this track has JPverb: an orbit asks for it with `jp` in the frame.

`sc/tracks/031-drum-machine/031-drum-machine.instrument`: `"drumMachine": true`, per column a name, an optional start `reverb` and two
`variants` with `voice` (a key of `~ce.dmVoices`), `db` and `on`. To change a column, change its two voices. Code:
`sc/lib/drummachine.scd` (layout, sounds, start patterns), `sc/sounds/drum*.scd`, `sc/sounds/kick909Body.scd`;
the steps are `sc/lib/performseq.scd`. Levels are not LUFS here: that averages over 0.4 s, so short, sparse
or high strokes come out too loud, and it overrates 50 Hz. Each track's strokes (98th percentile of Zwicker's time-varying loudness,
ISO 532-1, full scale = 100 dB SPL) are set to: kicks 87-88 phon, clap and snare 87, hats, ride and bongos 82, other percussion 81.
Tests: `tools/sc-test/run.scd`, the block `031-drum-machine`.
