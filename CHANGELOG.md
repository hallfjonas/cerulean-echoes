# Changelog

One version per sprint (two weeks, Monday to Sunday), one entry per version, newest first. Sprints without any
commit get no version, so the dates jump where the project paused.
How to write an entry and bump the version: `CONTRIBUTING.md`, "Versions and the changelog".

## 0.8.0 — Sprint 2026-12-21 to 2027-01-03 (draft)

> Draft, written on 2026-12-21 as if every open PR were merged that day. Trim it to what really merged when the
> sprint ends.

**Theme:** The live instrument grows up: one shared live view drawn from device files, 030 as a sequencer, and safety
nets for the stage.

### New tracks and instruments
- 020-divine-twnty-nine: one LC moves the energy, the 16 Launchkey pads play the colours, six perc voices (#204)
- 030: Seq puts 16 step pads on the Launchpad's bottom rows while the top six rows keep playing stems (#243); a second
  Launch Control as an eight-stem drum bank (#241); a four-source LFO bank, Freeze and Mod in the pilot of the live
  instrument redesign, also in 019 (#239)
- 019: Groove Bass can play a USB MIDI synth, such as a Donner B-1 (#242)
- 017-lsd-fx-2: short-tail kick in every track with the opus kick, new bass grooves, open 8th hats, clap to shaker
  (#179); its automations: macros, bindings and rules (#200)

### Playing live
- Live view: one set of shared parts (`sc/ui/parts.js`), with the LC, Launchpad and Launchkey drawn from one JSON file
  per device (#225, #228); the LC + LP + LK mockup and its details (#208)
- Live view details: round faders, square Launchpad, labels that shrink to fit (#235); the page highlight follows the
  LC at once (#210); column heads show the stem's name (#233), and every stem name is at most 7 characters (#238)
- The player names the Launch Control that sent the last move (#240)
- Tides: a live dashboard of tension, energy, drive, groove and funk, drawn as water (#188)

### Sound
- No crackle when the BPM knob moves the delay time (#212), with a click counter and a CI render to prove it (#223)
- Reverb choice per track (IR, JPverb or NHHall) with a 019 test copy for A/B listening (#237, #221)
- Stem loudness table for every stem track, as prep for mastering (#227)
- Sound check: a clear error for a missing UGen, a warning for stereo low end (#236)

### Stems
- Stems declare what they need of a frame, frames what they offer (#224); stems on generic voices move to named
  folders (#229)

### Robustness
- The 2026-12-18 crash found (Float.odd in a stem); check-stems now refuses it (#226)
- Crash and glitch risks ranked, plus a soak test as a CI job (#232)

### Tools, CI and plans
- CI screenshots of the live view (#222)
- Licence inventory: a `license.json` per sample folder and `check-licenses` (#231); the sample licensing PRD (#166)
- Housekeeping: sc-migration epic checked, stale plans removed, CLAUDE.md trimmed (#230)
- Plans and drafts: the texture-machine epic (#213), the coupled-instrument PRD (#205), energy diagram and spectrum
  (#161), an external monitor view (#160), human takes in the Tracks lab (#143)

## 0.7.0 — Sprint 2026-12-07 to 2026-12-20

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

## 0.6.0 — Sprint 2026-11-23 to 2026-12-06

**Theme:** Goodbye Strudel. SuperCollider is the only engine, the LC runs in DAW mode, and the player grows up.

### Strudel removed
- All Strudel tracks, the non-stem 009-house, set 011, the historic tracks and the Strudel checks are retired
  (#94, #106); the Strudel engine and its packages are removed (#134); the tools need no npm packages (#136)

### New tracks
- 017-lsd-fx: 017's foundation under seven sparse FX columns (#122); 017-lsd-fx-2 with the Metal Story, Metal Mix and
  Metal Space auto-performances (#124, #127)
- 018-acid-tech-house: funky bass, Launchkey synth keys, shakers (#140)

### Controllers
- LC XL 3 in DAW mode: MIDI drivers, knob feedback, LEDs and screen, Mode-press defence and a player panel with the mode
  per LC (#147 to #153, #191); the custom modes are now only the fallback (#154)
- Launchkey: the keys play a chosen stem column, switchable live (#135); key pan on knob 8, drum pad bank on CC 31-38
  (#133)
- The player names Jonas and Jojo are deprecated; controls are named by role (#156)

### Player
- Live panel layout, the native app window, fader pickup across modes (#109, #115); Record is an always-clickable switch
  (#119)
- Space Analyzer: a frequency × time map of a stem track (#121)
- Tracks lab: edit, check, save and play auto-performances, drag moves between voices (#138, #144)
- Audio output device in Settings (#181); event log, one file per session (#183)
- Launcher: shows which player runs (version, branch, commit, folder), asks before reusing another folder's player,
  and quits cleanly (#171, #172, #174); `/player` opens the app, one player at a time (#180)

### Stems
- A stem can name its own column (#114); a failing column goes quiet, every stem is tested in every frame (#128); the
  stem drawer greys out stems that don't fit the track (#129)

### Tools, CI and plans
- CI: SuperCollider job and Swift launcher check (#177, #178); test durations on every `npm test` (#173); no local SC
  tests unless asked (#182)
- Plans: sound quality (reverbs, anti-aliasing, club output) (#116, #139, #141, #142), Sound Machine (#117),
  alt-rebuild (#113), multi-column stems (#103), code licence (#165), panel video (#70)

## 0.5.0 — Sprint 2026-11-09 to 2026-11-22

**Theme:** The player, the move to SuperCollider and stems as files. The busiest sprint so far (76 PRs).

### The player (trajectory)
- The player hub: catalogue, settings, auto-perform, Launchkey support, per-port MIDI (#19, #20, #24)
- Auto-performances: script format v2, the player's display, performances for 007-010 (#26)
- Audio recording, performance takes and replay (#34)
- MIDI panel landing page with sidebar (#49), Black and TE themes and the UI redesign (#61, #62, #63, #86), icon
  transport buttons and pause (#87), a Settings page behind a gear (#88, #95), dots to switch the set view (#108)

### SuperCollider
- The port: tracks 007-010, guides, port tools and the engine plan (#42); the sc-migration epic: feature tests with
  `npm test` and CI (#58), the SC engine in the player (#59), 016 ported (#64), engine features, the launcher and the
  001 / 002 ports (#91)
- Strudel is deprecated, `DEPRECATION.md` added (#71); layout sheets and per-track `.syx` retired (#54); the Tools and
  Analysis pages retired (#57)

### Sound lab and stems
- Stem library, Sample Designer, Stem Designer and stem swap (#65, #73, #90)
- Tracks 001, 002, 007, 008, 010, 016 and 017 translated into stem tracks (#96 to #105)

### Tracks
- One file per track for 007, 009 and 010, any controllers (#18)
- 016 groove techno, built to the new genre definitions in `docs/reference/genres.md` (#43, #44, #45)
- 001-groove (80s groove house on D, 124 BPM) and 002-groove (#48, #50, #51)
- Producer mode: Guitar Pro MIDI to live tracks (012, 013), later retired (#38, #53)
- Samples: voice one-shots and voice pads (#9, #10, #12)

### Controllers
- Launchkey knobs on CC 21-28, SC pads drawn as on the device, octave ±2 (#60); LC XL 3 DAW mode report (#75)

### Repo
- Repository translated to English (#22); genre folders, no old/ folders (#21); CCPM skill and planning epics (#25,
  #29, #31, #35, #37, #55, #56, #65, #67); workflow-review proposals P1-P17 built: hooks, tools, skills, rules (#23)

## 0.4.0 — Sprint 2026-10-26 to 2026-11-08

**Theme:** The Launch Control XL 3 arrives. Tracks become controller layouts, with Claude as co-author.

- Track 006: the first LC XL 3 layout (Mode 16 for the stems, Mode 2 for the melodies, column 8 global), with lean,
  lean-mix and arp variants
- The two-controller template (foundation and colour) and live tracks 007 ambient, 008 groove techno, 009 happy and
  cool house, 010 ambient house and 011 continuum with its set
- Boards for trying sounds: drums, bass, synth, kick synth; ear-training tutorials; `lab/` as sounds, stems and tracks
- 009: a harmony column with 10 chord progressions; wind phrases cut from Freesound recordings (CC BY 4.0)
- Layout sheets (PDF) and custom modes (`.syx`) generated from the tracks' `@ctl` tags; an LC view in the browser
- First Node tools: Strudel CPU check, stem loudness, layout sheets; SuperDirt setup; `CLAUDE.md` and skills;
  listening references by genre (PR #4, #5, #6)

## 0.3.0 — Sprint 2026-10-12 to 2026-10-25

**Theme:** From books to tracks.

- The first numbered tracks: 001, 002, 004 and 005 (Strudel), with bass snippets and shared global settings
- Book Two sketches, then folded into the tracks; a first Launch Control XL 3 mapping
- First recorded samples; a session with Johannes (PR #2, #3)

## 0.2.0 — Sprint 2026-08-31 to 2026-09-13

**Theme:** Die Letzte Wiese, the catalyst. Book One, chapters 1 and 2.

- Die Letzte Wiese festival, 2026-09-04 to 09-06: a small tent with a Strudel-like live-coding setup, epic sessions and
  the birthplace of this project. Voice samples recorded there are still in the tracks (`letzte_wiese`, `brace`, in
  `samples/voice/` and `sc/samples/voice/`)
- Book One chapters 1 (Frozen stillness) and 2 (Playful escape) and a reworked chapter 4 (Strudel)
- An effect manual; preparation for MIDI control (PR #1)

## 0.1.0 — Sprint 2026-01-19 to 2026-02-01

**Theme:** The idea, and a first try with Strudel.

- 2026-01-23: Johannes and Jonas share Sahara food and a beer at TRAUMA in Baumschulenweg and philosophize about
  making music with code. Johannes tells Jonas about Strudel.
- Jonas tries Strudel at home, and the repository starts on 2026-01-24: a first Strudel sketch and Book One, a story
  told in moods (mood trajectory, mood to musical states), with chapters 3 (Haunted realization) and 4 (Constant
  pressure)
- Strudel turns out tedious: commenting code in and out, a hard engine, hard debugging. Jonas soon drops out, and the
  repository rests until the summer.
