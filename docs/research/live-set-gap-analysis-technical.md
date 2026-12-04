# Live-set gap analysis: what the system lacks for a full live set

Audience: a music-tech engineer working on this codebase. Written 2026-12-02 from the point of view of a live
performer who has to play a full set on this rig tomorrow: SuperCollider engine, one or more Launch Control XL 3 (LC)
in DAW mode, a Launchkey MK4 25 (LK), the player.

Inputs: [composition-theory-technical.md](composition-theory-technical.md) (dimensions, §10 control kinds),
[live-performers-technical.md](live-performers-technical.md) (four acts, component model §6, gesture table §7). The repo
was read, not run: no tests, no player. Claims about the code cite files; where a claim is inferred it says so.

**Markers:** **[D]** read in the code or docs. **[I]** inferred (from code structure, the research, or common practice).

## Contents

1. Summary
2. The five target acts, as requirements
3. Where the system is already strong
4. Capability matrix
5. Per-artist verdicts
6. Roadmap (Now / Next / Later)
7. Open questions

---

## 1. Summary

The system is a very good **one-track instrument** and not yet a **set instrument**. Inside one track it already covers
most of what the research calls layers L1-L3 (material, arrangement, gestures): one column per stem with fader, filter
and sends (Böhmer's layout almost one to one), bar-quantised pattern switches, a global macro column (Fog, Thin,
Tension, Chapter, Break), a played voice on the Launchkey, and an unusually strong preparation toolchain (stem library,
designers, auto-perform, takes, offline render). What is missing is mostly **L4 (the set) and anything that comes from
outside the engine**: no seamless move from one track to the next, no audio input (so no live sampling or looping, no
external hardware), no state recovery after a crash, and no scene or mute layer on top of the per-column controls.

Blockers: (1) track-to-track transitions, (2) audio input / live sampling (only for the Fred again.. and KiNK styles),
(3) crash recovery with state. Everything else is major or nice.

---

## 2. The five target acts, as requirements

| Act | Archetype | What the set needs from us (from the research) |
|---|---|---|
| Yanamaste | Hardware/modular techno, ~1 h, ~14 segments of ~4 min, 147-150 BPM [D research §2] | Knob-twisting modulation (LFO rate/depth, decay), hypnotic sequences that change live, punchy 909 kick with pump, many segment changes without stopping |
| Fred again.. | Sampler-pad performer, re-builds songs live [research §3] | Voice memos / found vocals as core material, pads that play chops, held piano chords, extend loops and breaks, strip to vocal + piano and bring drums back, material sampled the same day, risk |
| Ben Böhmer | Ableton Session View, one fader per stem, scenes per section [research §4] | 8 stems per song on faders, filter + sends per channel, scenes (intro/drop/outro), a background drum-loop "fill" machine, a played lead synth, song-to-song continuity, stability |
| KiNK | 50/50 prepared/improvised hybrid, used a Launch Control XL [research §5] | Loops of own tracks plus live drum patterns made on the fly, launch/record loops, effect macros, DJ-like blends, slot length decides the ratio, reliability with few devices |
| Efdemin-style live techno | Composer-producer; long-form, hypnotic techno, interest in tuning systems and acoustic/modular sources [I: role brief; a web search in this pass found no first-hand rig source, so this profile is an assumption] | Long, slowly evolving tracks blended into one arc; modulation and timbre as the main tension axis (harmony mostly static, research composition §7); non-12-TET tuning as a colour; external modular / acoustic sources in the mix |

The composition research gives the control-kind rule the matrix uses: continuous dimensions on knobs/faders that act at
once, categorical ones on bar-quantised buttons, and structural ones as **time-scale logic** quantised to 8/16/32-bar
phrases (composition §10.1-10.3).

---

## 3. Where the system is already strong

Be honest about this before listing gaps; several "missing" features turned out to exist.

| Strength | Evidence |
|---|---|
| One column per layer, Böhmer-style: fader = Level, knob 1 Brightness (filter), knob 2 Space (room + echo send), knob 3 a named musical axis, button 1 Pattern, button 2 an add-on | `docs/features/live-tracks.md`, `sc/lib/stems.scd`, stem contract in `docs/features/stems.md` |
| 14 columns over two LC modes, several LCs sharing values, last move wins, fader pickup | `sc/lib/lcxl3-daw.scd`, `docs/features/controllers.md` |
| Knobs act at once on sounding notes (control buses), buttons at the bar, Chapter at the bar/phrase: exactly the §10 split of the composition research | `sc/lib/controls.scd`, `sc/lib/ce.scd` header, `chapterBars` in `sc/lib/stemtrack.scd` |
| A global macro column: Fog (all low-passes), Thin (all high-passes, a DJ-style isolator), Tension (a coordinated build macro: echo, room, filters, snare roll), Master/Wumms, Chapter, Break (low end out / back on the one) | `sc/lib/mixer.scd` (`ce_global`, `ce_strip`), every `*-frame.scd` |
| Fills and build gestures per column on button 2: Roll, Fill, Riser, Swell, Stutter, Ratchet, Burst, Echo throw, Drop out, Octave, Lift | `sc/stems/addons.json`, `sc/lib/addons.scd`, add-on table in `docs/features/stems.md` |
| Send effects per orbit: measured convolution reverbs, a click-free feedback delay, per-stem own echo | `sc/lib/mixer.scd` (`ce_reverb`, `ce_delay`), `ownDelay` in `sc/lib/setup.scd` |
| Swing per track and per layer; probability (`chance`), slow waves, Complexity layers on a knob | `sc/lib/stems.scd` l. ~358, `sc/lib/stemlayers.scd`, format 2 in `docs/features/stems.md` |
| A played voice: LK keys (instrument blends, or one of the track's columns via `lkKeys`), 16 drum-pad one-shots incl. spoken voice samples, pad-bank knobs (pitch, fog, thin, drive, spread, boost); keys and pads play at once, without the patterns' look-ahead | `sc/lib/lkkeys.scd`, `sc/lib/controls.scd` (`lkPlay`, `playNow`, `lkPadMods`), `sc/tracks/017-lsd-fx-2/017-lsd-fx-2-frame.scd`, `018-acid-tech-house-frame.scd` (`voice/*.flac` pads) |
| Safety: controllers go straight to SC, so a crash of the player or browser does not stop the music; a muted test mode | `tools/trajectory/sc-link.mjs` header, `CE_SC_MUTE` |
| Hardware feedback: DAW-mode LEDs dim with values, the LC screen shows column, control and value | `docs/reference/lcxl3-daw-mode.md` |
| Preparation: stem library with role/energy/genre metadata, Sample and Stem Designer, live stem swap, Tracks lab (story → sections → moves → lanes → steps), auto-perform, takes of every MIDI input, offline render of any scenario | `docs/features/stems.md`, `sound-lab.md`, `tracks-lab.md`, `auto-perform.md`, `tools/trajectory/README.md`, `sc/tools/render.scd` |
| Audience-reading aids: spectrum, a "set view" of the energy history (energy, punch, tension, 64 bands every 10 s, kept across track loads), projector visuals, master recording | `sc/lib/ui.scd` (`uiSetFrame`), `tools/trajectory/sc-link.mjs` (`setHistory`), `sc/ui/UI-REDESIGN.md` "Set view", `docs/features/visuals.md` |

---

## 4. Capability matrix

Severity: **blocker** = a set of that kind cannot be played; **major** = it can be played but a signature gesture is
missing or risky; **nice** = polish. Effort: **S** ≤ 1 day of agent work, **M** a few days, **L** an epic.

### 4.1 Material layer (L1)

| Capability | What the performer needs | What we have | Gap | Sev. | Eff. | Suggested approach |
|---|---|---|---|---|---|---|
| Stems per layer | Kick, perc, bass, chords, lead/hook, vocal, FX, atmos per track | 14 stems per track, library with roles incl. `fx`, `texture` (`sc/stems/`, `meta.role`) | No `vocal` role; vocals are pads or `sdSample` stems | nice | S | Add role `vocal` to the schema and loudness offsets (`stem.schema.json`, `stem-loudness.mjs`) |
| Found audio / voice memos | Drop a phone recording into a track the same day | `/add-sample`, `sc/samples/`, `repo:` paths; SC cannot read m4a (CLAUDE.md) | iPhone voice memos are m4a: a manual ffmpeg step; no "chop this file" tool | major (Fred) | S | `/add-sample` converts m4a → flac with ffmpeg (present on the machine) and optionally slices on onsets into a kit (`sample.kit`) |
| Sample chops playable chromatically / as a kit | Vocal chop across keys or pads | Pads: 16 fixed one-shots per track (`lkNote`); keys: instrument blends or a pitched JSON column | No pad banks (only 16 sounds per track), no choke groups, no "chop slices on keys" mode | major (Fred) | M | Frame option `lkPadBanks` (LK pad-bank buttons in LK DAW mode, surveyed in `midi-layouts/devices.md`); a `slices` kit mode for `lkKeys` |
| Kick / bass pump (sidechain) | 909 kick with "pumping" textures (Yanamaste), ducked bass | Emulated per stem: `sc/stems/sdNoise/noise-pump.scd`, `groove-rave-stab.scd` duck by envelope; no sidechain bus in `sc/lib/mixer.scd` | No real sidechain: each stem fakes it, no global depth control | major (techno) | S-M | A kick-triggered envelope bus written by the kick column at each hit; `ce_strip` gets `duck` (amount per stem, a frame default); one knob per track (row 3 of the kick, or Tension) |
| Tempo range | Techno 130-150 BPM | Tracks at 70-140 BPM (`*.track` `tempo`); genres.md techno 130-145 | No track above 140; Yanamaste plays 147-150 [D research] | nice | S | A material question, not a feature: make a 145+ track with the Track/Stem Designer |
| Tuning systems | Just intonation / other temperaments as a colour (Efdemin [I]) | 12-TET via `midicps`; fractional `transpose` on layers (`docs/features/stems.md`) | No tuning table per track or chapter | nice (major for Efdemin) | M | Frame key `tuning` (ratios or cents per scale degree, Scala import); `~ce.chordOf` and `pitch: scale/root/chord` map through it; Chapter can switch tunings |

### 4.2 Arrangement / scene layer (L2)

| Capability | What the performer needs | What we have | Gap | Sev. | Eff. | Suggested approach |
|---|---|---|---|---|---|---|
| Section change per column | Pattern variants per layer, at the bar | Button 1 Pattern, ≤ 3 on Mode 1 (CLAUDE.md) | – | – | – | Strong |
| Track-wide section (scene) | Böhmer's scenes: intro / drop / outro restore a whole texture | Chapter = harmony/mood only (`chordAt`, `chapterBars`); auto-perform scripts can restore states but are not live | No snapshot of all columns (patterns, levels, knobs) recalled live; TODO.md asks for "reset to track's default settings" | major | M | `scenes` in the frame (or captured live): a scene = pattern index + knob values per column + which columns are in; recall at the next phrase (like Chapter); faders stay with the hands (pickup) or the scene sets "in/out" only. Keys: Solo/Arm as scene-store/recall shift, the 16 bottom buttons as scene slots (both unused in DAW mode, `lcxl3-daw-mode.md`) |
| Mute / unmute | One press = layer out/in, at the bar | Fader to 0; Drop out add-on (hold) on some stems | No latching mute per column; Mute/Select passed to the UI "no job yet" (`lcxl3-daw-mode.md`) | major | S | Mute/Select held (or toggled) turns the bottom buttons into mute toggles for that LC's mode, applied at the next bar; LEDs red when muted; mute is a gate in `noteLevel` so it costs no CPU |
| Mute groups / solo | Cut all drums, solo the vocal | Break (low end out per `frame.break`) | Only one fixed group (low end) | nice | S | `groups` in the frame (role-based by default: drums, low end, harmony); a long press on Break picks the group |
| Break routine | Breakdown → build → drop on a phrase boundary, varied | Break toggle; Tension knob; riser add-ons. Epic `drop-buildup` (backlog, 0 %) | Build-ups need several hands; every drop sounds the same | major | M | Do `drop-buildup` (`.claude/epics/drop-buildup/epic.md`): pre-authored multi-parameter ramps to the next phrase (composition §10.3) |
| Loop extension | Extend a break or loop past its length (Fred, KiNK) | Patterns loop forever; Chapter waits | No "hold this bar / these 2 bars" over all columns | major | M | Global loop-hold: freeze every column's step position to the current 1/2/4-bar window (`steps.scd` reads `k` modulo window) on a column 8 shift gesture |

### 4.3 Performer gestures (L3), from the gesture table (performers §7)

| Gesture | Have | Gap | Sev. | Eff. | Approach |
|---|---|---|---|---|---|
| Mute / unmute a layer | Fader, Drop out | latching mute (see 4.2) | major | S | Mute/Select mode |
| Filter sweep | Brightness per column; Fog/Thin global | – | – | – | Strong |
| Send throw | Echo throw add-on, Space knob, Tension echo | no global "throw everything" | nice | S | Shift + Break = master echo throw |
| Loop / stutter (shortening loop) | Stutter (007), Ratchet, Roll per column | no master beat-repeat with shrinking length | major (KiNK, Fred) | M | A master FX synth after the strips: buffer the last bar, replay 1/2 → 1/4 → 1/8 quantised; on column 8 knob + Shift |
| Live sampling / resampling | none: `s.options.numInputBusChannels = 0` on purpose (`sc/engine.scd`, Bluetooth headset reason); master recording to disk only | blocker (Fred), major (KiNK) | L | See 4.6 |
| Play a part | LK keys and pads at once | no note-off (fixed length, `controllers.md`), no pitch bend, mod wheel = level only | major (Böhmer lead, Fred piano) | M | Note-off support in the LK driver (`inNote` already gets vel 0), sustain for held voices (`gate` arg on `sdSynthMod`/`sdSampleMod`), pitch bend → `transpose` bus |
| Pattern / sequence change on the fly | Pattern button, Complexity knob, chance | no live step editing (KiNK's TR-8 "patterns on the fly", Yanamaste's sequences) | major | M-L | LK pads as a 16-step editor for the selected column (LK DAW mode pad layout, `devices.md`); writes a live pattern into the column's pattern list; saved with a take |
| Modulation ride | Knob 3 per column, waves in format 2, Tension | rate/depth of a column's LFO is not a standard knob | nice | S | Stem Designer convention: a `Motion` knob on texture stems (009 noise pump already does it) |
| Fill / roll | Roll, Fill, Swell, Burst add-ons | – | – | – | Strong (Böhmer's drum-loop machine is covered) |
| Key change | Chapter (mood/scale), Chords button | no transpose of the whole track | nice | S | Frame `transpose` state; Chapter can carry a key; useful for set transitions |
| Tempo ride | none: tempo fixed per track (`TempoClock` from `track.bpm`) | no nudge / ride | nice (major in a set) | M | A tempo glide is in the set-engine plan; expose a ±% nudge on Shift + Track ◄ ► |
| Drop | Break 2nd press "all back on the one" | – | – | – | Strong |
| Breakdown | Break, faders | scenes would make it one press | major | M | Scenes |
| Transition / blend | none between tracks | blocker | L | 4.5 |
| Global macro | Fog, Thin, Tension, Wumms | – | – | – | Strong |

### 4.4 Set / energy-arc layer (L4)

| Capability | What the performer needs | What we have | Gap | Sev. | Eff. | Approach |
|---|---|---|---|---|---|---|
| A set file | Ordered tracks, flexible order, slot length | None: set 011 removed with Strudel (`docs/features/sets.md`); `set-designer` epic backlog, 20 % (only the spike done) | No set format, no set engine | blocker | L | Do `set-designer` 002-004 (`.claude/epics/set-designer/epic.md`) |
| Pick the next track live | Choose by crowd (KiNK), no fixed tracklist | Epic plans Mode 2 col 8 button 1 (CC 92) | The plan predates DAW mode: Track ◄ ► now report and are free | blocker (with the above) | S | Use Track ◄ ► for "pending next track" (see open question 1) |
| Energy planning | Peak placement, slot-length rule | Stem `meta.energy`, Tracks lab energy curves, set view history | No set-level energy plan or remaining-time view | nice | S-M | Set Designer shows track energy, a set clock and "10 minutes left" on the LC screen (KiNK asks promoters for a 10-minute warning) |

### 4.5 Transitions between tracks

| Need | Have | Gap | Sev. | Eff. | Approach |
|---|---|---|---|---|---|
| Next track enters while the current one plays, on a phrase | `/ce/load` stops what plays and starts at bar 0 (`sc/engine.scd` header); stem swap works per slot within a track (`~ce.swapSlot`), with a reload gap when strips differ | Every track change is a stop and a silent load | blocker | L | The epic's design is right: preload the next track's frame and sounds, swap column by column at bar lines (pad → bass → drums → lead), frame switch at the middle, tempo glide, strip crossfade instead of reload. Add a "DJ-style" alternative: keep the old track's drums running under the new harmony for N bars (KiNK, Böhmer's transition channel) |
| Tempo glide between tracks of different BPM | none | stems with echo times in beats, 16th grid while the tempo moves | major | M | Part of set-engine task 002; `ownDelay` already stores beats (`stemtrack.scd` l. 186-193), so echoes can follow |
| Key compatibility | Chapter moods per track | no key metadata per track | nice | S | `key` field in `.track`; the Set Designer warns about clashes |
| Transition FX | Riser add-ons, Tension | no dedicated transition column across tracks | nice | S | A set-level frame column (column 8 Mode 2 alias freed in sets) |

### 4.6 Live sampling and resampling

| Need | Have | Gap | Sev. | Eff. | Approach |
|---|---|---|---|---|---|
| Record the master or one column into a loop and replay it (KiNK loops, Fred re-builds) | Master to WAV on disk (`/ce/record`, `DiskOut`) | No buffer recording in the session, no looper | blocker (Fred), major (KiNK) | M | Internal resampler needs no input device: `RecordBuf` on the master bus or a column's strip bus into a 1/2/4/8-bar buffer at the next bar; playback as a "loop column" (a stem with `sample` = that buffer) or on LK pads |
| Mic / line in (voice, crowd, external synth) | Input deliberately off: `numInputBusChannels = 0`, an output-only device as `inDevice` (`sc/engine.scd` l. 40-49) | No audio input at all | blocker (Fred same-day material), major (Yanamaste/Efdemin hardware) | M | An opt-in input device setting (Settings, never Bluetooth); `SoundIn` into its own strip (column with Brightness/Space/Level), plus record-to-buffer as above |
| Same-day material into the set | `/add-sample` skill (agent workflow) | Not a performer workflow; needs the player restarted? [I: samples are loaded at track load, `setup.scd`] | major (Fred) | S-M | A "drop folder": files in `samples/today/` appear on a reserved pad bank at the next track load, converted and level-matched |

### 4.7 Hand-played elements

| Need | Have | Gap | Sev. | Eff. | Approach |
|---|---|---|---|---|---|
| A lead synth played live (Böhmer's Diva) | `lkKeys` plays a column's sound; knob 1 tone, mod wheel level | No note-off, no legato/mono glide, no pitch bend, no aftertouch; the LK's mod wheel is a level, not a modulation | major | M | Note-off + `gate`; a mono/legato option in `lkKeys`; pitch bend → transpose bus; mod wheel option "mod" (filter/vibrato) per frame |
| Chords held under a vocal (Fred) | Keys ring for a fixed knob length | same | major | M | same, plus a sustain input (a pedal if the device has a jack, else a held pad or button) [I: not measured] |
| Finger drumming | 16 pads, velocity, played at once | No note repeat, no pad bank, no quantise option | nice | S-M | LK note-repeat via its DAW-mode buttons; optional "quantise to 16th" for pads |
| Pads that latch loops | none | No clip-launch style pad | major (Fred) | M | Pads in "loop" bank start/stop resampled loops at the bar (4.6) |

### 4.8 Tempo and key handling

| Need | Have | Gap | Sev. | Eff. | Approach |
|---|---|---|---|---|---|
| One tempo per track | `tempo` in `.track` | – | – | – | – |
| Live nudge / ride | none | see 4.3 | nice | M | Shift + Track ◄ ► |
| Sync external gear (drum machine, modular) | none: no MIDI clock out/in found in `sc/lib` | External gear cannot follow the engine | major (Yanamaste, KiNK, Efdemin hybrids) | S-M | MIDI clock + start/stop out from `TempoClock` to a chosen port (latency-compensated by `s.latency`); clock-in is harder, defer |
| Transpose / key per chapter | moods per chapter | no global transpose | nice | S | 4.3 |

### 4.9 Safety net and reliability

| Need | Have | Gap | Sev. | Eff. | Approach |
|---|---|---|---|---|---|
| Music survives a UI crash | Yes: MIDI goes to SC directly | – | – | – | Strong |
| Recover from an engine crash | `sc-link.mjs` notes the exit and starts sclang again on the next load; the track starts at bar 0, every control at its default, faders need pickup [I from `setup.scd` `ccStart`, `engine.scd`] | No state restore; after a crash the room hears silence then a cold start | blocker | M | SC sends its CC state each bar (`/ce/ccs` already mirrors it to the page); sc-link keeps the last state and reloads with `cc … press …` args (the auto-perform start-at-bar path already does this, `docs/features/auto-perform.md`); auto-restart on exit while "live" |
| A groove that keeps playing whatever I do | All knobs at 0 sound good, gated columns, pickup | – | – | – | Strong (the research's "safety net" is a design rule here) |
| CPU headroom during a transition | Unmeasured; epic risk list names it | Two tracks' sounds + preload on an M2 Air | major | S | Measure early (set-engine 002); show CPU / late messages in the status strip |
| Device robustness | DAW-mode auto-return, mode query every 2 s, custom-mode fallback, cover the Mode button | Mode-press loses one press; LC stays in DAW mode after a crash (power cycle) | nice | – | Documented; keep |
| Panic | Stop | No "panic: free hanging notes, keep playing" | nice | S | Shift + Stop frees `src` group notes only |

### 4.10 Audience reading and visual feedback

| Need | Have | Gap | Sev. | Eff. | Approach |
|---|---|---|---|---|---|
| See where I am in the phrase | Status strip: tempo, harmony, chapter, phrase position (`UI-REDESIGN.md`); Chapter shows now/pending | Not on the LC screen | nice | S | Phrase countdown ("bar 6/8") on the LC stationary display line 3 |
| See the set's energy so far | Set view (four candidate views, not chosen yet) | No decision yet | nice | S | Pick one in rehearsal |
| Visuals for the audience | Visuals page, projector-ready | Show-design (city-specific visuals, Fred) out of scope | nice | – | – |
| Hear the room vs. headphones | Master out only (`ce_master` → out 1/2) | No cue / pre-listen bus to prepare the next track or a loop | major in a set | M | A cue output (outs 3/4) for the pending track's preview and for resampled loops |

### 4.11 Preparation workflow

| Need | Have | Gap | Sev. | Eff. | Approach |
|---|---|---|---|---|---|
| Build tracks from reusable parts | Stem library, designers, swap, Save as | – | – | – | Strong, best part of the system |
| Rehearse sections | Tracks lab: play from any bar; takes; check-replay | – | – | – | Strong |
| Rehearse a set | none | no set file | blocker (with 4.4) | L | Set Designer |
| Turn a good live take into a release (Yanamaste's live-to-studio direction) | Takes (MIDI) + offline render of a script | Master only; no multitrack | nice | M | Render per column (`sc/tools/render.scd` with one strip to a file) |

---

## 5. Per-artist verdicts: "can we play this set today?"

| Act | Verdict | Why it works | Missing pieces (1-3) |
|---|---|---|---|
| **Ben Böhmer** | **Partly** (closest fit) | One fader per stem, Brightness/Space per column, fills from add-ons, keys for a played part, stable | 1. Song-to-song transitions (set engine). 2. Scenes (intro/drop/outro recall). 3. A real played lead: note-off, legato, pitch bend |
| **KiNK** | **Partly** | Patterns, Complexity, add-ons and the global macros make a single track very playable; he used an LC XL; reliability rule matches ours | 1. Live looping / resampling. 2. Patterns made on the fly (step editing). 3. Track-to-track blends with a free choice of the next track |
| **Efdemin-style live techno** | **Partly** | Techno tracks at 134-140 BPM, Tension/Fog/Thin as timbre-led tension, long hypnotic grooves | 1. Long blends between tracks (set engine, tempo glide). 2. Tuning tables. 3. External sources: audio in + MIDI clock out |
| **Yanamaste** | **No** (a single ~4-min segment: yes) | Knob-twisting modulation and 909-style kicks exist | 1. 14 segments in an hour need seamless transitions. 2. Live sequence changes (step editing) and a real kick pump. 3. A 147-150 BPM track (material, not a feature) |
| **Fred again..** | **No** | Pads with voice samples exist; Break gives the strip-down-and-return gesture | 1. Audio input and a live sampler/looper. 2. Held piano/chords (note-off, sustain). 3. Pad banks, chops and loop-launch pads |

---

## 6. Roadmap (Now / Next / Later)

Ten items, ordered by how many acts they unblock per unit of effort.

### Now
1. **Set engine and live next-track pick** (L). Finish `set-designer` 002-003: preload, column-by-column transition,
   tempo glide, strip crossfade; next track on Track ◄ ►. Gaps 4.4, 4.5. Unblocks all five acts' set level.
2. **Crash recovery with state** (M). SC's control state mirrored to sc-link each bar; auto-restart and reload with
   `cc`/`press` args at the current phrase. Also gives TODO.md's "reset to defaults". Gap 4.9.
3. **Mute mode on Mute/Select** (S). Latching per-column mute at the next bar, red LEDs. Gap 4.2. Cheap, used by every act.

### Next
4. **Scenes** (M). Snapshot and recall of patterns, knobs and in/out per column at the next phrase; Solo/Arm + bottom
   buttons. Gap 4.2 (Böhmer, Fred's strip-down).
5. **Break routine / drop-buildup** (M). The backlog epic: pre-authored ramps to the phrase line. Gaps 4.2, 4.3.
6. **Playable keys** (M). Note-off, sustain/gate, legato option, pitch bend, mod wheel as modulation. Gap 4.7 (Böhmer, Fred).
7. **Master performance FX + sidechain** (M). Beat-repeat with shrinking length, global loop-hold, kick-driven duck bus.
   Gaps 4.1, 4.3 (KiNK, Yanamaste, Fred).

### Later
8. **Resampler and audio input** (L). Internal `RecordBuf` loops of the master or a column first (no device needed),
   then an opt-in input strip; loop pads and a cue output. Gap 4.6 (Fred, KiNK).
9. **Live step-sequencing on the Launchkey pads + MIDI clock out** (M-L). Gaps 4.3, 4.8 (KiNK, Yanamaste, external gear).
10. **Tuning tables per track/chapter** (M). Gap 4.1 (Efdemin).

---

## 7. Open questions

1. **Next-track control.** The set-designer epic chose Mode 2 column 8 button 1 (CC 92) because Track ◄ ► sent
   nothing in standalone mode. Since 2026-11-28 the LC runs in DAW mode and Track ◄ ► report (`lcxl3-daw-mode.md`).
   Revisit the decision before task 003?
2. **Audio input.** The engine closes the input on purpose (Bluetooth headsets switch to 16 kHz call mode). Is an
   opt-in input device on a wired interface acceptable, or should the first step be an internal resampler only?
3. **Whose act is this?** The roadmap order assumes a hybrid act between Böhmer and KiNK. If the goal is Fred again..
   style, item 8 moves to Now.
4. **Scenes vs. faders.** Should a scene move faders (and then fight the hardware's pickup) or only switch columns in
   and out and leave levels to the hands?
5. **Transition style.** Column by column (the epic) only, or also a DJ-style overlap of two full tracks for N bars?
   The second costs CPU on the M2 Air; it needs a measurement.
6. **Efdemin profile.** No first-hand source on his live rig was found in this pass; tuning and external-source needs
   are assumptions from the brief. Confirm before item 10 is planned.
7. **Launchkey DAW mode.** Pad banks, note repeat and step editing need the LK in DAW mode (surveyed, unused). Same
   approach as the LC (driver owns LEDs and buttons)?
