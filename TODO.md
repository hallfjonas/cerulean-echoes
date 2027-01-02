# TODO

Open work by topic (as of 2026-12-19). Each line points to the plan, epic, PRD or PR that holds the details.
Epics: `.claude/epics/<name>/`, PRDs: `.claude/prds/<name>.md`. The texture-machine epic is in PR #213 (not merged
yet); its task ids (A1, B3, …) are used below.

## 1. Controller UI and live view

- One UI for the LC, LP and LK that every view shares (texture-machine A2: CI screenshot job first, then shared
  parts: fader, knob, buttons, status line with bpm). Mockup: PR #208.
- Launchpad: square buttons.
- Energy wheel: moiré in the continuous display; it is almost always maxed out and not fine-grained enough
  (`Claude outputs/todo-jojo.md`).
- Every stem shows its right name (texture-machine A3, mostly done in #210; check 030).
- Launchpad by role: 2 columns pads, 2 stabs, 2 bass / leads, the rest textures (texture-machine A4, Jonas decides).
- Small bugs: level sliders not round at the bottom; a white line stays at the right of a bar when the fader goes down.
- Audio-output choice in the player settings.
- External monitor: decide size and aspect ratio (PR #160, draft).
- Open PRs: #210 live-view fixes (draft), #208 LC + LP + LK view, #160 external monitor (draft).
- Plan: `sc/PLAN-UI.md` (live-set control; written in German, nothing built yet).

## 2. Sound quality and mastering

Main plan: `sc/PLAN-SOUND-QUALITY.md`. Built: 48 kHz in the player and club output (mono low end, 25 Hz cut, reverb
/ delay low cut, `Sanitize`; PR #162), Reverb / Delay labels (#214), stem loudness tool (`tools/stems/stem-loudness.mjs`,
#216) with 019's levels from it (#211).

Next, in this order (texture-machine epic):
- **B2 delay crackle (must fix):** a BPM change must never crackle. Fix in PR #212 (draft, CI green), needs a
  listen (a BPM sweep in 019 and one steady track against main).
- **B4 mastering:** pads too quiet, sparse / ticky stems too loud. Run `stem-loudness.mjs` on the track, gains from
  the table, new stem versions only; copy the levels to 030. Goal: semi-automated mastering for every stem track.
- **B3 better reverb:** decided by ear on 2027-01-02: JPverb. Built for 031 (`sc/lib/reverbjp.scd`, `jp` on an orbit; the plugin lies in
  `sc/plugins/`, nothing to install). Next: Jonas listens, then the other tracks. The convolution they use leaves out its first 20 ms
  (`PartConv Error: no spareblocks`). `feat/reverb-test-case` has the older test with NHHall and is no longer needed.

Further concrete items from `sc/PLAN-SOUND-QUALITY.md` (not built):
- 2.1 import step: convert new samples to 48 kHz in `/add-sample`.
- 2.2 anti-aliasing: oversample or band-limit `.tanh` / `.fold2` / `LFTri.ar` in `bassM1`, `bassPluck`, `softTom`,
  `sdSbd`, `sdSynth*`; candidates: portedplugins (`AnalogVintageDistortion`, `LockhartWavefolder`), DADAA.
- 2.4 round robins and velocity layers: `sdSample` picks one file per hit at random from a list.
- 2.5 loudness-normalize samples on import (LUFS per one-shot or phrase).
- 2.6 soft glue / saturation on the drum and music buses before the limiter.
- 2.7 later: a live slider for the effect low cut (`~ce.fxLowCut`); `~ce.checkSound` warns on stereo below ~120 Hz.
- 3 better sources: multisampled drum machines (still to find, documented licence), a piano with velocity layers
  (Salamander Grand, Pianobook), more VSCO 2 articulations.
- 4 plugins on every machine that plays: sc3-plugins, mi-UGens (Plaits, Rings, Clouds, …), portedplugins; `verify-sc`
  skips a sound whose UGen is missing. Faust only for what no plugin covers.
- 5 a sample-by-sample A/B page in Labs (old / new at the same loudness).
- Open questions: which machines play (both Macs?), plugins installed on each? Which reverb replaces the IRs?

Notes of 2026-12-18:
- Every stem gets the important filters (HPF / LPF at least).
- Good libraries for reverbs and samples (see 3 and 4 above).
- What should be randomized? (Dice mode in `sc/PLAN-STEM-LIBRARY.md`, "Würfel-Modus".)

Bug #146: the kick of the groove / LSD techno tracks has an echoing tail.

## 3. Robustness

- Internal buffers and safety loops so nothing crashes (texture-machine D1: find the crash of 2026-12-18 in the event
  log, `curl -s localhost:8766/log?kind=sc-exit`, guard it, add a loose test).
- Bug #126: stems fail in frames other than their home track (Stem Lab swap); test coverage holes.

## 4. Instruments and sequencers

- **Texture machine** (030, texture-machine C1, PRD coupled-instrument in PR #205):
  - design decision: what is a good layout?
  - Impulse does not work.
  - Voice 5 transposes up by default; an option to transpose down.
  - Coupling: later (PR #205).
- **Algorithmic sequencer** (plan: `sc/PLAN-STEM-LIBRARY.md`, "Algo-Sequencer (Vorbild Torso T-1)"):
  - Can we build something like a Torso T-1?
  - Euclidean rhythms?
  - Texture randomness: real randomness / self-exciting point processes, or pseudo-random?
- **Machines** (`Claude outputs/todo-jojo.md`, `sc/PLAN-STEM-LIBRARY.md`): easy first (kick, drones), hard later
  (lead, bass); synths over samples; oversampling inside the harder machines.
- **alt-rebuild** epic: track 018-alt (ALT-style drone synth, LC + Launchpad pin matrix); backlog, 0 of 9 tasks.
- **multi-column-stems** PRD: stems over several columns; design stage, open questions only.

## 5. Tracks

- PR #204: 020-divine-twnty-nine (one LC, Launchkey pad colours, six perc voices).
- PR #179: 017-lsd-fx-2 stems (short-tail kick, bass grooves, open hats, shaker).
- PR #200: automations of 017-lsd-fx-2 (macros, bindings, rules; draft).
- **drop-buildup** epic: a Break button that picks a break length and a build-up figure. Backlog; written for the
  Strudel tracks, needs rescoping for SC.

## 6. Auto-perform, measuring and steering

- Auto-perform playback: jump to a chapter by clicking on it; play / pause.
- Reset to the track's defaults (a button, or when a track or an auto-perform starts).
- **auto-perform-steering** epic: measure per bar, then map, then steer (open and closed loop); backlog.
- Open PRs: #188 Tides dashboard, #161 energy diagram and spectrum (draft), #143 Tracks lab takes (draft).
- Plans: `docs/experiments/performance-lab/plan-add-moves.md`, `plan-later.md`.

## 7. Sets, visuals, video, LLM support

- **set-designer** epic: order stem tracks into a set, next track live; 1 of 5 tasks done.
- **panel-video** epic: film the Live panel while recording, export MP4; in progress (spike open).
- **vis-live-mapping** epic: dots follow knobs and loudness; 14 %. Written for the Strudel path, needs rescoping for SC.
- **llm-support** epic: click an element in the player, ask Claude to change it; backlog.
- Ideas, not planned (long text: `git show 1bd1438:docs/player-future.md`):
  - an LLM agent per phrase that reads the curve and the measured state and replans when a human grabs a control;
  - producer inputs beyond Guitar Pro: song form plus genre, note sheets (MusicXML, MIDI, ABC), a song name recalled
    by an LLM; needs a song model, a generator to a one-file track, a timeline for Chapter and Tension;
  - trajectory score: per-bar separation, a "good architecture" score, a crowd tap button, emotions from audience
    feedback, a link from the picture back to the controls;
  - direction: a beginner makes music on day one; an expert says what the music should do.
  - Principles: measure, then map, then steer; one virtual port (`LCXL3 Auto`, a human wins by moving last); one song
    model for every producer input; one file per track.

## 8. Housekeeping and legal

- **sc-migration** epic (64 %): launcher, ports of 001 / 002 / 016 and the tools / docs task still say in progress,
  although the Strudel tracks were removed on 2026-11-22. Check and close.
- `sc/PLAN-SC-ENGINE.md`: replaced by the sc-migration epic, which says to remove it.
- Small docs PR: remove retired stub pages (e.g. `docs/features/lab-boards.md`), trim Strudel history lines in
  CLAUDE.md.
- Clean up the repo; chat summaries and agent prompts go under `.claude/`.
- **code-license** PRD: the repo has no LICENSE file.
- PR #166: PRD for sample licence tracking and attribution.
