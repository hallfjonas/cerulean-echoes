# Live-set gap analysis v2: the abstraction ladder

Analysed commit: **0723f94** (tip of `claude/macro-music-4f962b`, PR #185 → #184 → #168 → #157 incl. merged #159 →
`main`), plus the newer automations PRD on `plan/automations` (PR #164). Written 2026-12-03. Read-only: no tests, no
player, no device.

Supersedes the roadmap of [live-set-gap-analysis-technical.md](live-set-gap-analysis-technical.md) (v1), which was
written against a stale `main` and missed the in-flight phase 2 surface (#159), bindings (#168) and macros
(#184/#185). The research inputs are unchanged: [live-performers-technical.md](live-performers-technical.md) (cited as
"perf §n") and [composition-theory-technical.md](composition-theory-technical.md) ("comp §n").

**Markers:** **[D]** read in code, docs or a PR body. **[I]** inferred.

## Contents

1. Summary and verdict on the thesis
2. Delta table: v1 gaps on the stack
3. The abstraction ladder
4. Where macros stop being enough
5. Per-artist verdicts
6. Roadmap (Now / Next / Later)
7. Open questions

---

## 1. Summary and verdict on the thesis

**The thesis:** our layers (column/stem, pattern, chapter, global column) match those of professional acts, but the
pros' abstractions are bigger ("few controls, big effect": one gesture moves many parts), and macros are the biggest
step in that direction.

**Verdict: mostly right about the layers, half right about macros.**

- **Agreed: the layers match.** Böhmer's one-channel-per-element layout with filter and sends (perf §4), KiNK's
  pattern changes and effect routing for "more impact with fewer buttons and knobs" (perf §5), and the composition
  rule that structural changes are time-scale logic on the phrase (comp §10.3) all have a counterpart on the stack.
- **Agreed: macros are the biggest single step so far.** comp §10.3 says it almost word for word: "a single trigger
  that runs a pre-authored multi-parameter ramp to the next phrase boundary is more musical than asking the performer
  to ride six knobs". Bank 1 (`sc/macros/`, #184, tuned in #185) does exactly that, by role, so one file works in every
  stem track [D].
- **Pushback 1: the pros' biggest abstraction is state, not choreography.** Böhmer's "drop" is a scene launch: a stored
  texture recalled on one press (perf §4, §7 row Drop). Our macros are verbs relative to the current state ("Thin up
  0.6, Brightness +0.3"). There is no noun: no "the chorus-2 texture" to return to. `end: return` restores only what
  the macro itself moved, and Reset goes to defaults, not to a chosen state (`docs/features/macros.md`) [D].
- **Pushback 2: the pros' big effects come mostly from material, not parameters.** Böhmer's transition channel and
  drum-loop machine are prepared audio (perf §4); KiNK and Fred again.. launch and record loops (perf §3, §5). A
  macro moves controls of stems that already play; it cannot add a sound that is not there, nor capture one
  (`s.options.numInputBusChannels = 0`, `sc/engine.scd:50`; no `RecordBuf` anywhere in `sc/lib`) [D].
- **Pushback 3: macros stop at the track's frame.** Both automations PRDs put "macros that change the frame (harmony,
  chapters as a structure)" out of scope, and the set-mode PRD makes "frame changes mid-set" out of scope (decision
  D3, #157). So the ladder is capped one rung below where Böhmer, Yanamaste and Fred again.. work: song to song, key to
  key [D].
- **Pushback 4: for hypnotic techno the big lever is modulation, not macros.** Yanamaste's tension comes from "LFO-driven
  pumping textures" and repetition, "not drops" (perf §2). Bindings (#168) are the step that serves that style; the
  genre's set arc in `docs/reference/genres.md` (0723f94) "moves by mood, not by build-ups" [D].

Net: macros are the right rung to be building now, and the stack builds it well. The next rungs (scene, set) need
different abstractions: stored state, material swap with frame change, and a plan over the hour.

---

## 2. Delta table: v1 gaps and roadmap items on the stack

Status: **closed** (built on the stack), **partly**, **plan only** (in a PRD/epic, no code), **open** (nothing).
"Device" = not yet tried on the LC.

| v1 item (section) | Status | Evidence on the stack |
|---|---|---|
| Mute / unmute per column (4.2, roadmap 3) | **closed** | Held Mute/Select + button 2, at the next bar, red LED (#159; `sc/lib/lcxl3-surface.scd`, `docs/features/controllers.md`) |
| Solo / mute groups (4.2) | **partly** | Solo per column (#159); role-group mutes only inside macros (`"mute": "drums"`, Breakdown, Kick out; #184). No live group mute key |
| Scenes: snapshot and recall (4.2, roadmap 4) | **open** | Substitutes only: Reset macro (to defaults), track `defaults` (#159), "Save as with knobs" (to a file), macro `end: return` |
| Break routine / drop-buildup (4.2, roadmap 5) | **closed (v1), device pending** | Build-up, Drop, Breakdown, Filter dive, Tension rise (#184, tuned #185). Gaps: length / intensity knobs (epic 3), Build-up cannot chain into Drop (#185 finding 4). `.claude/epics/drop-buildup/` still on disk, to be removed per the PRD |
| Modulation ride (4.3) | **closed, device pending** | Bindings: Fade and LFO (sine, drift, steps) on any control, LC prototype page (#168, `sc/lib/bindings.scd`); Wander, Pulse macros; Envelope / Rhythm knob pages (#159) |
| Global send throw (4.3) | **closed** | Echo throw macro (#184/#185) |
| Pattern change on the fly (4.3) | **partly** | Pattern cycle macro (#184); live step editing still open |
| Loop extension / loop-hold (4.2) | **open** | nothing in `sc/lib/steps.scd` |
| Master beat-repeat (4.3) | **open** | – |
| Sidechain / kick duck (4.1) | **partly (faked)** | Pulse macro gates upper levels per beat; a Pump macro is proposed in #185; no duck bus in `sc/lib/mixer.scd` |
| Live stem swap (4.5 context) | **closed for same-strip stems** | Stem menu Category / Stem / Version, undo, at the next bar (#159, `sc/lib/stemmenu.scd`); `~ce.swapProblem` still refuses a different strip (`sc/lib/stemtrack.scd`) |
| Set engine / track-to-track transitions (4.4, 4.5, roadmap 1) | **plan only, reframed** | set-mode PRD (#157, draft): a set = start configuration + stem pool, any-stem swaps with strip crossfade; supersedes the set-designer PRD/epic (backlog, 20 %). Frame changes mid-set out of scope |
| Next-track pick on Track ◄ ► (4.4) | **obsolete** | Track ◄ ► now switch Mode 1/2 (#159); the next "track" becomes the next stem from the pool |
| Tempo ride / glide (4.3, 4.5, 4.8) | **plan only** | set-mode FR14-15 (tempo on the Macro page), automations "Tempo glide" macro kind (#164). No tempo control in `sc/lib` |
| Key change / transpose (4.3, 4.8) | **open, partly ruled out** | Frame changes out of scope in set-mode and automations |
| Crash recovery with state (4.9, roadmap 2) | **open** | `tools/trajectory/sc-link.mjs:270` logs the exit; no state replay. Now also needs running bindings and macros |
| Panic (4.9) | **open** | Reset macro is a soft reset, not a hanging-note panic |
| CPU headroom (4.9) | **partly** | Measured for bindings (8 LFOs ≈ 0.6 ms / 16th) and Wander (≈ 3 ms / 16th) (#168, #184); crossfade cost unmeasured |
| Club-safe output (new) | **in flight** | #162: 48 kHz, mono low end, effect low cut, `Sanitize` |
| Phrase / progress on the LC (4.10) | **partly** | Running macro colour travels start → end, flashes while waiting (#184); no phrase countdown |
| Set energy planning (4.4) | **partly (doc)** | Set arcs per genre in `docs/reference/genres.md` (0723f94); energy diagram #161 (draft); external monitor #160 (draft) |
| Playable keys: note-off, sustain, bend (4.7, roadmap 6) | **open** | `docs/features/controllers.md`: "The keys have no note-off" |
| Audio input / resampler / loop pads (4.6, roadmap 8) | **open** | `sc/engine.scd:50` input off; no `RecordBuf` |
| Same-day material (4.1, 4.6) | **partly** | `/add-sample` documents the m4a → flac ffmpeg step (`.claude/skills/add-sample/SKILL.md`); agent workflow, not a performer one |
| Pad banks / chops (4.1) | **open** | – |
| Step editing on LK pads, MIDI clock out (4.3, 4.8, roadmap 9) | **open** | – |
| Tuning tables (4.1, roadmap 10) | **open** | – |
| Cue output (4.10) | **plan only (later)** | set-mode Q6 |
| Vocal role (4.1) | **open** | no `vocal` in `sc/stems/stem.schema.json` |
| Takes / scripts carry the new layers (4.11) | **closed** | Takes and auto-perform carry bind / release / macro / stop (#168, #184); `check-perform`, `npm run check-macros` |

**Count:** of v1's 3 "Now" items, one is closed (mute), one is reframed and still plan only (set engine), one is
untouched (crash recovery). Of the 4 "Next" items, drop-buildup is closed in a first version, scenes and playable keys
are open, master FX is mostly open.

---

## 3. The abstraction ladder

Each rung bundles the one below: one control at rung n moves many things at rung n-1.

| Rung | What one gesture moves | What the pros use | What the stack has | Gap |
|---|---|---|---|---|
| **R0 Parameter** | one value | Yanamaste's knob twisting: cutoff, LFO rate/depth, decay (perf §2, [I] rig) | 3 knobs per column + 2 knob pages (Strip, Filter, Drive, Envelope, Rhythm), defaults per stem/track (#159, `sc/stems/knob-groups.json`) | none worth naming |
| **R1 Channel / column** | one layer: level, tone, space, pattern, in/out | Böhmer: 12 K2 channels, fader + filter/EQ + sends (perf §4) | Column = stem: fader, Brightness, Space, row 3, Pattern, add-on; mute / solo at the bar; stem swap (#159) | group mute key outside macros; swap across strips (set-mode FR4) |
| **R2 Modulation source** | one control over time, hands-free | Yanamaste's LFO textures (perf §2); Ableton clip envelopes [I] | Bindings: Fade, LFO (sine, drift, steps), hands win, standing bindings in `.track` (#168) | LC page is a prototype; "Follow" (control as source) only planned (#164) |
| **R3 Continuous macro** | many parameters on one knob, held by the hand | KiNK's effect routing "more impact with fewer buttons and knobs" (perf §5); Böhmer's Eventide pedal "one pedal moves several parameters" (perf §4) | Column 8: Fog (all low-passes), Thin (all high-passes), Tension (echo, room, filters, snare roll), Master (`sc/lib/mixer.scd`) | fixed set of three; no user-made macro knob (needs Follow / a mapping layer) |
| **R4 Gesture macro (timed)** | many parts over N bars, one press | composition: build-up as coordinated ramp to the phrase (comp §10.3); Böhmer's fills and transition risers (perf §4); DJ-style beat-repeat [I] | **Macros**: 16 moves in bank 1, by role, length / intensity, `return` / `chain` / `open`, phrase quantise (#184, #185) | length / intensity on knobs (epic 3), build → drop chain, bank 2, macro lab; engine findings 1-3 in #185; not device-tested |
| **R5 Coupled parts** | one event sets off answers elsewhere | implicit in pros' pre-built scenes and racks [I] | – | Event rules ("on drop → Fog 0", "on kick mute → hats step"): epic 4 in #164, plan only |
| **R6 Section / scene** | the whole texture to a stored state, on the phrase | Böhmer: Session View scenes intro / drop / outro (perf §4); Fred again.. clip launch (perf §3); "per-section snapshots" (comp §10.3 State memory) | Chapter (harmony / mood only, `chapterBars`); Reset (to defaults) | **No scene**: no capture and recall of in/out + pattern + knobs |
| **R7 Track / material** | the material itself: a new song, a new stem set | Böhmer song by song; Yanamaste ~14 segments of ~4 min in several keys (perf §2); KiNK loops of own tracks (perf §5) | Same-strip swaps per slot (#159); set-mode: any stem from a pool, strip crossfade (plan, #157) | frame (harmony, chapters) fixed for the whole set by decision D3; no track hand-over |
| **R8 Set / energy arc** | the hour: order, peak, slot length | KiNK: slot length sets the ratio, 10-minute warning, reads the act before (perf §5); Fred again..: sequence for momentum (perf §3) | Set arcs per genre as text (`genres.md`, 0723f94); set view history; auto-perform scripts (fully scripted, not steerable) | no set plan the performer steers: arc → suggested next move, set clock, remaining time |
| *Side axis: capture* | new material during the show | KiNK loop record, Fred again.. same-day material (perf §3, §5) | master WAV to disk only | input and resampler (v1 4.6) |
| *Side axis: played voice* | a human part | Böhmer's Diva, Fred again..'s pads and piano (perf §9) | LK keys and pads, fixed note length | note-off, sustain, bend (v1 4.7) |

Reading the table:

- **R0-R2 are done** to pro level, R2 pending device tests.
- **R3 is fixed, not extensible.** Fog / Thin / Tension are good macro knobs, but a performer cannot build their own.
  Pros live on these (Ableton rack macros are the standard tool [I]). The PRD's "Follow" source is the cheapest way
  there.
- **R4 is the new rung, and it is good.** Targets by role make it a library, not per-track work; hands win keeps the
  risk the research asks for (perf §3, Fred again..'s "sense of risk").
- **R5 is a step the pros mostly do not have** as a live tool [I]. It is valuable because it makes the track react,
  but it does not replace R6.
- **R6 is the missing rung in the middle.** It is what turns "a track" into "a song with sections" on stage, and it is
  what Böhmer's drop is.
- **R7-R8 are capped by decisions**, not by missing work: the stem-pool set keeps one frame.

---

## 4. Where macros stop being enough

| Need | Why a macro does not reach it | What does |
|---|---|---|
| Return to a texture (second drop sounds like the first) | A macro is relative; it does not know the drop's texture, only how to move from here | Scenes (R6): capture now, recall at the phrase; a macro step `scene` can then point at one |
| Move between tracks | Out of scope in both automations PRDs; set-mode keeps the frame | A frame hand-over in sets (harmony / chapters of the next track at a phrase), or a "next start configuration" (set-mode Q5) |
| Key / harmony arc over an hour | Chapter steps within one track's chapter list; frame fixed | Same as above; Yanamaste's segments are in several keys (perf §2) |
| New material (loops, voice, crowd) | A macro moves existing controls only | Resampler, input strip, loop pads |
| A played, human part | Macros are timed recipes | Playable keys (note-off, sustain), LK step entry |
| Variety across a set | 16 fixed moves; variants only via length / intensity, which have no knob yet | epic 3 knobs; seeded variation per start (today Wander and Pulse share one seed across targets, #185 finding 3) |
| Safety | Running macros and bindings add state a crash loses | Crash recovery that replays CC state, bindings and running macros |
| Fast access under pressure | In a bank layer, Pattern, Chapter and Break are off the buttons (column 8 is a macro too); the Shift + column 8 quick start was dropped (Q2, #164) | Device test; maybe keep Break / Chapter fixed in every layer |

---

## 5. Per-artist verdicts: "can we play this set?"

| Act | v1 | v2 | What changed | Missing (1-3) |
|---|---|---|---|---|
| **Ben Böhmer** | Partly | **Partly, closer** | Mute / solo, knob pages, Build-up / Breakdown / Echo throw macros give his filter-send-fill vocabulary in one press | 1. Scenes (intro / drop / outro recall). 2. Song-to-song with a frame change. 3. A played lead: note-off, legato, bend |
| **KiNK** | Partly | **Partly, closer** | Macros are his "more impact with fewer buttons" (perf §5); pattern cycle; LC-native | 1. Loop record / resampling. 2. Patterns made on the fly (step entry). 3. A free, DJ-like next-track choice (set-mode pool helps; frame stays) |
| **Efdemin-style** [I profile] | Partly | **Partly, closest to yes** | Bindings (drift, slow LFOs), Tension rise, Wander; the techno set arc "moves by mood" with one drop (`genres.md`) fits a one-frame stem-pool set | 1. Tempo glide and long blends (plan only). 2. Tuning tables. 3. External sources: audio in, MIDI clock out |
| **Yanamaste** | No (one segment yes) | **No (one segment: yes, better)** | LFO bindings cover his modulation; Kick out, Drop for segment turns | 1. ~14 segments in several keys need frame changes in a set. 2. Live sequence edits and a real kick duck. 3. 147-150 BPM material |
| **Fred again..** | No | **No** | Breakdown / Strip-down give the strip-to-piano gesture | 1. Audio input and a live sampler / looper. 2. Held chords (note-off, sustain). 3. Pad banks, chops, loop-launch pads |

---

## 6. Roadmap (Now / Next / Later), building the ladder upward

Ten items. **In flight** = an open PR exists.

### Now: finish R2-R4 on the device
1. **Land bindings and macros** (in flight: #168, #184, #185). Device test of the prototype page, bank colours, every
   macro by ear (renders carry no room / echo, #185). Fix #185 engine findings 1-4 (enter / leave counts fader-0
   columns; `master` on masterless tracks; per-target seeds; `return` + `chain`).
2. **Variants on the knobs: epic 3 `automations-lc`** (plan: #164). `length` and `intensity` on the knobs turns 16
   moves into 16 families; decide on the device whether Break / Chapter stay reachable in a bank layer.
3. **Scenes (R6)** (not planned yet). Capture the current in/out, pattern and page-knob state per column; recall at
   the next phrase; a macro step `scene`; faders by pickup or in/out only (v1 Q4). Reuses `defaults`, Reset and the
   `return` machinery.

### Next: R3, R5, safety, R7
4. **Crash recovery with state** (open). SC state each bar → sc-link → restart and reload with CC, presses, bindings
   and running macros. More urgent now that macros and bindings hold state.
5. **Event rules and Follow** (plan: #164 epic 4). Rules couple parts (R5); Follow gives user-made macro knobs (R3).
6. **Set mode phase 3** (plan: #157 set-mode PRD). Any-stem swaps with strip crossfade, tempo glide, back to start;
   **plus reopen D3** as a frame hand-over at a phrase (see question 2).

### Later: material, voice, the hour
7. **Resampler and input** (open). Internal `RecordBuf` loops of the master or a column first, then an opt-in input
   strip; loop pads.
8. **Playable keys and LK step entry** (open). Note-off, sustain, bend; pads as a step editor.
9. **Set plan (R8)** (open; doc base 0723f94, #161). The genre arc as a timeline of sections that offers the next
   scene / macro on the LC, a set clock and remaining time.
10. **Efdemin / Yanamaste extras** (open). Tuning tables, MIDI clock out, a kick duck bus.

---

## 7. Open questions

1. **Scenes or more macros?** Is the next rung a scene (a stored state, a noun) or a second macro bank (more verbs)?
   This analysis says scenes. Should a scene be captured live (store on a held button) or only written ahead?
2. **Frame changes in a set.** D3 keeps harmony and chapters fixed for the whole set. That fits techno's mood arc but
   not the house arc in `genres.md` (low → climax → down), Böhmer's songs, or Yanamaste's keys. Reopen as a frame
   hand-over at a phrase?
3. **Who plays the arc?** `genres.md` says the set arc is "the order the macros play the set in". By hand from banks,
   or scripted (auto-perform) with hands on top? The answer decides whether R8 is a guide on the LC or a script.
4. **Access under pressure.** In a macro bank, Pattern, Chapter and Break are off the buttons. Keep column 8's
   Chapter / Break fixed in every layer, or decide after the device test?
5. **Macro knobs (R3).** Do you want user-made continuous macro knobs (Follow), or are Fog / Thin / Tension enough?
6. **Target act** (from v1, still open). The order above assumes a Böhmer-KiNK hybrid; a Fred again.. target moves
   item 7 to Now.
7. **Audio input** (from v1): opt-in wired input acceptable, or internal resampler only?
8. **Efdemin profile** (from v1): still no first-hand rig source; tuning and external sources remain assumptions.
