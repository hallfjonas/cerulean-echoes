# Changelog

One version per sprint (two weeks, Monday to Sunday), one entry per version, newest first.
How to write an entry and bump the version: `CONTRIBUTING.md`, "Versions and the changelog".

## 0.2.0 — Sprint 2026-12-07 to 2026-12-20

**Theme:** 019-lsd-opus and the texture machine. The LC, Launchpad and Launchkey now play together as one setup.

### New tracks and instruments
- 019-lsd-opus: the new target setup, with global columns 7 and 8, FX pads with 8 knobs each, and the Launchkey in
  DAW mode (#193)
- 019-lsd-opus-lp: LC Mode 1, the stems on the Launchpad, and the stem's knobs on the Launchkey; the setup played on
  2026-12-19 (#215)
- 030-texture-machine: a new instrument type with its own view, a clickable Launchpad X and its own LC layout
  (#206, #207)

### Playing live
- Set mode phase 2: knob pages, mute and solo, stem browse and swap, Save as track; the computer keyboard can act as a
  Launch Control (#193)
- Launchkey knobs act at once (no pickup); hold a pad to focus it; clearer pad lights (#202)
- Live page: one combined LC + Launchpad + Launchkey view (#209); one Global label, labels that fit, readable
  Launchpad pads (#217)

### Sound
- Club-safe output: 48 kHz, mono below 100 Hz, a low cut on the reverb inputs and below 25 Hz (#162)

### Recording
- Recordings go to a folder outside the repo, set in Settings (default `~/Documents/cerulean-echoes/recordings`) (#198)
- Audience mic (prototype): records the room into its own file next to the music (#203)

### Renamed
- Space is now Reverb, Echo is now Delay (#214); Low cut is now HPF, Cutoff is now LPF (#217)

### Tools and CI
- SC tests run as three parallel jobs, with readable failures (#201)
- stem-loudness measures with the track's real master (#216)
- TODO.md rewritten by topic, with links to plans, epics and PRs (#218, #220)

## 0.1.0 — Before 2026-12-07

Everything up to the end of 2026-12-06, without a changelog: the move from Strudel to SuperCollider, the player, the
stem library, the sound lab and the live tracks 001 to 018. See the git history and the merged PRs.
