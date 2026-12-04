# How live electronic performers build and play their sets

Technical research for a live-electronic producer or music-tech engineer. Researched 2026-12-02 from public
interviews, gear write-ups and set listings (references at the end).

**Evidence markers:** **[D]** = documented in a cited source (number in brackets). **[I]** = inferred, either by
the author from the sources or from common practice in the genre, not stated by the artist. Vendor tutorial pages
(Production Music Live) and gear blogs (gearnews, Equipboard) are secondary sources and are marked as such.

## Contents

1. Scope and choice of artists
2. Yanamaste
3. Fred again..
4. Ben Böhmer (contrast 1: pre-arranged Ableton scene set)
5. KiNK (contrast 2: hybrid improviser)
6. Cross-artist synthesis: a component model of a live set
7. Performer gesture table
8. Live set vs. DJ set
9. Implications for a controller-driven live engine
10. References

---

## 1. Scope and choice of artists

| Artist | Archetype | Why included |
|---|---|---|
| Yanamaste | Hardware / modular techno live act | Required. Sound made on the instrument, little prepared audio |
| Fred again.. | Sampler-pad performer, live re-builder of his own songs, b2b culture | Required. Pop-scale crowds, vocal samples as core material |
| Ben Böhmer | Ableton Session View, stems in scenes, fader/knob controller per stem | Best-documented **stem-per-channel** mapping: closest to an LC XL 3 column layout |
| KiNK | Hybrid: loops of his own tracks + drum machine + synths, about 50/50 prepared/improvised | Best-documented **improvisation and audience-reading** philosophy; used a Novation Launch Control XL |

Two contrast acts instead of one: Böhmer sits at the "prepared" end, KiNK in the improvising middle,
Yanamaste and Fred again.. cover the hardware-modular and sampler-pad ends. Together they span the axis that matters
for product design: how much of the music exists before the gig.

**Identity caveat (Yanamaste):** the brief describes Yanamaste as "live-electronic / organic house". The only artist
of that name found in the press is **Irakli Danelia, a Georgian techno producer and modular-synth live act** (KHIDI
resident, Tbilisi) [1][2][3][4]. No organic-house act called Yanamaste turned up. Either the brief mixes him up with
someone else, or it means this artist and his genre label is off. This document describes the documented artist.

---

## 2. Yanamaste

### Background
- Real name Irakli Danelia, from Batumi, Georgia; resident at KHIDI, Tbilisi; releases on techno labels (named in
  sources: Mutual Rytm, VAULT, Lyree, HAYES, INNSIGNN) [D][1][5].
- Piano from age 6, later percussion, Georgian folk instruments and guitar; eight years as a dancer in a Georgian
  national folk ensemble; club culture from 16 [D][3]. Says his theory training helps him write "long melodies and
  sequences" [D][3].
- Built his modular system in Berlin, testing modules in shops such as Schneidersladen [D][2].
- Plays both DJ sets and live sets and treats them as different crafts [D][2][3].

### Building blocks of the tracks
- Documented sound elements: punchy **909-style kick**, "raw pumping textures" shaped with **LFOs**, **hypnotic
  sequences**, fat bass, sharp groove [D][2]; "twisted melodies", polyphonic chimes [D][4].
- Sound design on the modular, built from scratch; he says each sound is his and "cannot be exactly repeated" [D][2].
- Live sets feed releases: his *Evil* EP came from tracks he had been playing live [D][3]. → Material is developed
  on stage and fixed in the studio afterwards, the reverse of the usual direction [I from D].
- Tempo: an automated tracklist of his ADE 2024 live set lists his own tracks at **147–150 BPM** in various keys (C
  minor, E minor, D minor, F major...) [D][6]. Auto-ID tracklists are unreliable (the same listing also names other
  artists' tracks, which may be misidentification or a hybrid set) [I].

### Set structure
- ADE 2024 live set at H7, Amsterdam: about 56+ minutes, 14 identified segments, so roughly 4 minutes per segment
  [D][6]. → A track-to-track structure like a DJ set, not one long jam [I].
- No published set list method. "You always have to offer the listener something new" (as KHIDI resident) [D][2];
  podcast title "Offering something fresh to the listeners every time" [D][7].

### Rig and controller mapping
- **Documented:** a modular synthesizer system; he likes to "twist knobs and buttons"; "you can touch the instrument
  and feel every wave" [D][2][3].
- **Not documented:** module list, sequencer, mixer, whether a laptop/Ableton is in the chain, effects. The 2021
  Home of Sound podcast episode discusses how he prepares live sets, but its show notes are empty [7].
- **Inferred typical modular-techno rig** [I]: sequencer(s) driving voices; drum machine or drum modules for the 909
  kick; a mixer with per-voice faders and sends (reverb/delay); macro "performance" knobs = filter cutoff, LFO rate
  and depth, envelope decay, sequence length/probability.

### Live vs. prepared
- Sources say he "creates everything from scratch during his sets" [D, secondary][4]. Read with care: a blog's
  paraphrase. Likely meaning: sounds and sequences are patched and played live from prepared patches and pattern
  memory, not pre-rendered audio [I].
- Estimated ratio [I]: high live share in sound and arrangement, prepared share in sequences / patch ideas.

### Tension / release and audience-reading
- Tension through modulation, not drops: LFO-driven "pumping" textures, hypnotic repetition, sequences that "build
  and release tension" [D, secondary][4].
- Audience: for DJ sets he says you must "catch the beat, dynamics, and mood of the dancefloor" and follow it [D][3].
  Calls himself introverted [D][3].

**Evidence quality: thin.** Background and sound aesthetic are documented; rig, mapping and set procedure are not.

---

## 3. Fred again..

### Background
- UK producer (Fred Gibson); pop/dance producer and writer before his own project. First DAW: **Logic**, at 12, after
  a Boss eight-track recorder [D][8]. Long friendship and mentorship with Brian Eno [D][9].
- Known for the *Actual Life* series (2021–2022) and the *USB* project/tours; huge b2b sets with Four Tet and
  Skrillex; stadium show at LA Memorial Coliseum (2024) [D][10][11][12].

### Building blocks of the tracks
- **Found vocal material as the emotional core:** voice memos, social media clips, slam poetry, strangers met on the
  road (e.g. a construction worker in Atlanta), fan-suggested clips [D][10][8]. The *Actual Life* titles carry the
  date ranges in which the samples were collected [D][10].
- When a sample cannot say what he feels, he writes lyrics and sings over it [D][10].
- "We know that a sampler can be anything" [D][8]. Field recordings and iPhone Voice Memos go into tracks [D][8].
- Layers [I from D]: chopped vocal sample (hook) → piano/pad chords → drums (often UK garage / house swing) → bass →
  atmosphere / field recording. Some tracks have no kick at all [D][10].

### Set structure
- **Rebuilds songs live** rather than playing finished tracks: clips are triggered, stopped and recombined; loops and
  breaks are extended on the fly [D, secondary][13].
- Some sets drop the drum machine for **piano and vocals** [D][10].
- **Local material made the same day:** before some shows his videographer interviews fans in the queue; he turns their
  words into music and city-specific visuals [D][10]. "I want the music to feel like a collaborative diary, so I want
  the live show to feel the same" [D][10].
- Stadium show: "no set methodology" for the set list; the main concern was sequencing songs so he could move between
  six stage positions and keep momentum [D][12].
- **b2b sets:** with Four Tet and Skrillex (several multi-hour sets, e.g. Electric Brixton, Coachella 2023 closer)
  [D][14]; with Thomas Bangalter (Ally Pally, Feb 2026) they "prepared a one-off show just for tonight": a week in the
  studio building mash-ups and edits (e.g. his "Billie" vs. Daft Punk "Digital Love") and a USB of ideas to pick from
  as the night evolved [D][15][16]. USB002 tour (21 shows) released as a 108-hour continuous recording [D][17].

### Rig and controller mapping
- **Pads:** NI **Maschine+** (Boiler Room, Zane Lowe interview: "like an MPC but a modern one", 16 pads that can
  trigger any sound) [D][9]; **Akai MPC Live II** at Glastonbury 2023 [D][18]; duelling MPCs for a beat battle with
  Tony Friend at the Coliseum show [D][11].
- **DAW:** sources conflict. Logic is his documented production DAW [D][8]; a gear blog names Logic "or Ableton" and
  Push [D, secondary, inconsistent][13]. **No first-hand source found for Ableton Push in his live rig.** The brief's
  "Ableton/Push" premise is unconfirmed [I].
- Typical mapping, inferred from footage descriptions and pad-sampler practice [I]: pads = vocal chops, drum hits,
  chord stabs (finger-drummed live); sampler/DAW plays backing stems; a mic for MC/vocals [D, secondary][13]; piano.

### Live vs. prepared
- Prepared: stems and samples of his songs, chopped vocals loaded into pads, visuals, mash-ups for b2bs.
- Live: finger-drumming, which parts play, loop/break lengths, order, singing/piano, crowd material sampled that day.
- He insists on **risk**: electronic live performance needs "a sense of risk"; at the Fonda Theatre (LA, 2022) a
  glitching MPC dropped 16 bars of drums, which he took as proof that a human is performing [D][10].
- Estimated ratio [I]: about 50–60 % live (re-arrangement and pad playing) over prepared material.

### Tension / release and audience-reading
- Tension through **subtraction and the human voice**: strip to the vocal sample + piano, let the crowd sing, then the
  drums come back [I from D][10]. Extended breaks [D, secondary][13].
- Audience as co-author: fans send clips and videos; crowd interviews become music; visuals ask the audience to see
  themselves [D][10]. Stadium design goal: "nightclub sound", closeness of a club; walking between stages [D][11][12].

**Evidence quality: medium.** Material and philosophy well documented; exact software chain and mapping are not.

---

## 4. Ben Böhmer (contrast 1)

**Why picked:** German melodic-house producer (album *Breathing*, 2019) who says he "doesn't DJ" and only plays his
own music [D][19]. His published Ableton set and controller mapping is the clearest public example of
**one fader per stem, scenes per song section**, which maps almost one-to-one to an LC XL 3 column layout.
*Sources are Production Music Live pages accompanying a video of him explaining the set (Cercle 2020); PML sells
his project file, so treat it as secondary but artist-originated.*

### Building blocks
- Each song split into about eight elements: **kick, bass, synth, pads, vocals, hats, claps, FX** [D][20].
- Main synth: u-he **Diva**, played live [D][19].

### Set structure
- **Ableton Session View**: each track (channel) holds one element across all songs; **scenes** hold song sections
  (intro, drops, outro) [D][19]. Groups: one for **transitions**, one for **drum samples** [D][19].
- Starts every live set from a default template [D][20].
- Background **drum-loop machine**: eight drum loops run continuously; he raises them to add snare rolls, open hats,
  drum rolls to build tension [D][19][20].
- Tempo/key handling not documented. [I] Melodic house sits around 118–124 BPM; a Session View set usually either
  keeps one tempo or lets scenes set the tempo; key-compatible ordering is typical.

### Rig and controller mapping (documented)
| Controller | Role |
|---|---|
| 3 × Allen & Heath **Xone K2**, linked = 12 channels | Columns left to right: kick, bassline, claps/hats, vocals, Diva, transition, grooves, master. Faders = levels, knobs = channel filter/EQ and reverb/delay sends. No mouse. [D][19] |
| **Korg minilogue xd** | Used only as a MIDI controller; its knobs/faders mapped to Diva (its cutoff knob → Diva cutoff); keys play melodies [D][19] |
| **Akai Midimix** | Loop machine for the background drum loops [D][19] |
| **Eventide Space** pedal | Hardware reverb/delay/harmonizer; saves CPU, lowers crash risk; one pedal moves several parameters [D][19][20] |
| Master chain | Sum compression, EQ, limiter [D][19] |

- Knobs that are **not endless** are a feature: the end stop shows the exact amount [D][19].
- "I don't go crazy on effects" [D][20]. Not every knob is used [D][20].
- Equipboard (crowd-sourced) lists an Expressive E Osmose in later rigs [D, secondary][21].

### Live vs. prepared
- Prepared: all stems, scenes, mapping, loops. Live: which elements play, levels, filters, sends, live Diva melodies
  and improvisation over the existing material, transition timing [D][19]. He calls playing live a way "to rearrange
  and recreate my own music" [D][22].
- Estimated ratio [I]: about 20–30 % live (arrangement + one played synth), 70–80 % prepared audio.

### Tension / release
- Filter and send moves on the stem channels, drum-loop fills (snare rolls) from the loop machine, a dedicated
  transition channel (risers/sweeps) [D][19]. Emotional arc via melodic breakdowns typical of his genre [I].

---

## 5. KiNK (contrast 2)

**Why picked:** Bulgarian house/techno live act (Strahil Velchev), widely known for improvised, very physical
hybrid sets. He is unusually explicit about the prepared/improvised ratio, mapping by muscle memory, and reading the
room, and he used a **Novation Launch Control XL**.

### Building blocks and rig
- Rig "inspired by DJing", two parts: (1) **playback of loops from his own tracks** in Ableton, (2) **live
  improvisation on top** with outboard gear or Ableton [D][23].
- Gear (2015): Novation **Launch Control XL**, two Launchpad Minis, Numark Orbit, Akai LPD8, CME Xkey 25, Roland
  **TR-8**, Leploop synth/sequencer, Pioneer DJM-900 mixer, a wireless ring controller [D][23].
- Other routine: TR-8 as main beat, patterns made "on the fly"; synth loops recorded beforehand and played from
  CDJs/XDJs with hot cues; modular/analog synths patched live; **not synced to one MIDI clock** — beatmatched by
  ear [D][24].
- Launchpads to navigate the set and **launch or record loops** (live looping/resampling) [D][25].
- Effects routing designed for "more impact with fewer buttons and knobs" (macros) [D][25].

### Set structure, live vs. prepared
- "My set is probably 50 percent prepared and 50 percent improvised"; no fixed tracklist [D][25].
- Slot length sets the ratio: one hour → closer to a DJ set with improvised parts; two hours or more → much of it
  made in the moment [D][25].
- Later traded "some of the improvisational elements for more focused performance and fuller sound": studio-made
  parts replaced some live drum-machine solos [D][26]. Connecting "up to 10 different devices" was "very
  nerve-wracking"; he built a dedicated controller for stability [D][26].

### Audience-reading and set context
- Arrives an hour early to hear the acts before him and to connect with or break from them; ends deeper and softer
  to leave room for the next act; asks for a 10-minute warning [D][25].
- Balances improvisation against crowds that want specific tracks; improvised sets need time and a receptive crowd
  [D][25]. Notes shorter attention spans: crowds want "everything at once" [D][26].
- Open, visible setups let the audience watch the music being built step by step [D][25].

---

## 6. Cross-artist synthesis: a component model of a live set

Four layers, bottom to top. Every act has all four; they differ in **where the decisions are made** (studio vs.
stage).

```
L4  SET / ENERGY-ARC LAYER   order of tracks, slot length, peak placement, opening/closing, b2b hand-offs
L3  PERFORMANCE-GESTURE LAYER faders, knobs, pads, keys: mute, filter, send throw, fill, loop, play a part
L2  ARRANGEMENT / SCENE LAYER sections per track (intro, groove, break, build, drop, outro), scenes, patterns
L1  MATERIAL LAYER           stems/voices: kick, perc/hats, bass, chords/pads, lead/hook, vocal/sample, FX, atmos
```

| Layer | Yanamaste [I mostly] | Fred again.. | Ben Böhmer | KiNK |
|---|---|---|---|---|
| L1 material | Modular voices, 909 kick, LFO textures; synthesised live | Found vocals, piano, drums, field recordings; partly made the same day | 8 stems per song + Diva | Loops from own tracks, TR-8, live synths |
| L2 arrangement | Sequencer patterns, built live | Loose; songs re-built from clips, extended breaks | Fixed scenes (intro/drop/outro) | Loops chosen live, no fixed tracklist |
| L3 gestures | Knob twisting, modulation | Pad playing, vocals, piano, loop extension | Stem faders, filters, sends, Diva, drum fills | Pattern edits, looping, effect macros |
| L4 arc | ~4-min segments, ~1 h set | No fixed method; momentum + stage movement | Song by song, own catalogue | Set by slot length, previous act, crowd |
| Live share [I] | High | Medium–high | Low–medium | ~50 % (self-reported) |

**Recurring building blocks of a track (L1)**, all four acts: a **kick/foundation**, **percussion** (hats, claps),
**bass**, **harmony** (chords/pads), **lead/hook** (melody or vocal sample), **FX/transitions** (risers, sweeps,
reverb throws), **texture/atmosphere** (field recordings, noise). The vocal/hook layer carries identity (Fred
again..), the kick/bass layer carries the floor (Yanamaste, KiNK).

**What is prepared across all acts:** the sounds or stems, the controller mapping (built for muscle memory), the
safety net (a background loop or groove that keeps playing whatever the performer does: Böhmer's drum-loop machine,
KiNK's loops). **What is live:** which layers play, the timing of sections, effect amounts, fills, and at least one
"played" voice (keys, pads, a drum machine).

---

## 7. Performer gesture table

| Gesture | What happens musically | Typical control | Who documents it | Tension / release role |
|---|---|---|---|---|
| Mute / unmute a layer | Arrangement by subtraction/addition | Fader, mute button, clip stop/launch | Böhmer (stem faders) [D], Fred again.. (clip stop/launch) [D, sec.] | Removing kick/bass = tension; bringing back = release |
| Filter sweep | Darker/brighter, low-cut thins the mix | Knob (channel filter, macro) | Böhmer [D], KiNK (macros) [D] | High-pass up during a build; open at drop |
| Send throw (reverb/delay) | Tail of a sound hangs in space | Knob or button on a send | Böhmer (sends on K2, Eventide) [D] | End of phrase: throw, cut, drop |
| Loop / stutter | Repeat a bar or beat, shorter and shorter | Pad, loop length button | Fred again.. (extend loops) [D, sec.], KiNK (loop record) [D] | Shortening loop = classic build |
| Live sampling / resampling | Record what is playing, replay or chop | Pad, record button | KiNK [D], Fred again.. (crowd material, same day, studio-side) [D] | New material; surprise |
| Play a part | Melody, chords, finger-drummed beat | Keys, pads | Böhmer (Diva) [D], Fred again.. (pads, piano) [D] | Human, audible risk |
| Pattern / sequence change | New beat or sequence variant | Button, drum machine | KiNK (TR-8 on the fly) [D] | Variation within a track |
| Modulation ride | LFO rate/depth, envelope decay | Knob | Yanamaste (LFO textures) [D] | Slow build without changing notes |
| Fill / roll | Snare roll, open hats over the groove | Fader on a fill loop, pad | Böhmer (drum-loop machine) [D] | Last bars before a drop |
| Key change | New key, often with the next track | Choose next track / transpose | none documented [I] | Lift; mostly handled by track order |
| Tempo ride | Gradual BPM change | Tempo knob | none documented [I]; KiNK beatmatches by ear [D] | Rare in live sets; energy across the set |
| Drop | Full mix returns at once | Scene launch, all faders up, filter open | Böhmer (scenes "drops") [D] | Main release |
| Breakdown | Remove drums, leave harmony/vocal | Scene, mutes | Fred again.. (piano + vocals) [D], Böhmer [I] | Emotional peak, rest |
| Transition / blend | Next track enters while current fades | Transition channel, two scene groups, mixer | Böhmer (transition group) [D], KiNK (DJ-like) [D] | Keeps floor moving; can be a mini build |
| Global master / macro | Several parameters at once | One knob, effect pedal | KiNK [D], Böhmer (Eventide) [D] | Big gesture with one hand |

---

## 8. Live set vs. DJ set

| | DJ set | Live set |
|---|---|---|
| Unit of material | Finished stereo track (often others') | Parts of tracks: stems, voices, patterns (mostly own) |
| Main controls | Two or more decks, EQ, crossfader, filter | Per-layer faders/knobs, pads, keys, scenes |
| What can change | Order, blend, EQ, loops of a whole track | The track itself: which parts, how long, how they sound, new played parts |
| Typical risk | Low (trainwreck in a blend) | Higher (crashes, timing, cables: KiNK, Fred again..'s MPC glitch) [D] |
| Audience-reading | By selection | By selection **and** by re-arranging the current track |

The boundary is blurry. KiNK calls his rig "inspired by DJing" [D]; Fred again.. b2bs mix edits and mash-ups like a
DJ but plays pads [D]; Böhmer refuses to DJ and plays a stem set [D]. A practical definition [I]: **a set is live
when the performer changes the inside of a track, not only its order and blend.**

---

## 9. Implications for a controller-driven live engine [I]

Mapped to a Launch Control XL 3 + Launchkey MK4 25 setup:

- **One column per layer** (Böhmer's 12 K2 channels) is the proven core: fader = level, knob rows = filter/brightness
  and send/space, button = mute or pattern. Non-endless, value-showing knobs are valued [D, Böhmer].
- **A safety-net groove** that keeps playing whatever the performer does (Böhmer's background loops, KiNK's loops) lets
  the performer take risks.
- **One global column** for macros and transitions ("more impact with fewer knobs", KiNK) [D].
- **A played voice** (keys or pads) is what audiences read as "live": Böhmer's Diva, Fred again..'s pads, KiNK's
  TR-8. The Launchkey keys and drum pads cover this.
- **Section changes on bar/phrase boundaries** stand in for scene launches; slot length and crowd should be able to
  change the arc (KiNK's one-hour vs. two-hour rule).
- **Reliability is a feature**: KiNK cut devices and built one controller because ten connections were
  "nerve-wracking" [D].

---

## 10. References

1. set79, Yanamaste artist page. https://www.set79.com/dj/Yanamaste
2. Muno.pl, "Yanamaste: All factors influence me as a musician – interview", 23 Mar 2021.
   https://muno.pl/news/yanamaste-all-factors-influence-me-as-a-musician-interview/
3. Numéro Netherlands, "In conversation with Yanamaste".
   https://www.numeronetherlands.com/in-conversation-with/in-conversation-with-yanamaste
4. The Acid Mind Recordings, "Yanamaste: Sculpting the Future of Techno with Modular Mastery", Jan 2025.
   https://www.theacidmind.com/2025/01/yanamaste-sculpting-the-future-of-techno-with-modular-mastery/
5. edmdancedirectory, Yanamaste. https://edmdancedirectory.com/djs/yanamaste
6. set79, "Yanamaste [live] at Intercell x BCCO | ADE 2024" tracklist (auto-ID).
   https://www.set79.com/tracklist/soundcloud.com/intercell/yanamaste-live-at-intercell-x-bcco-ade-2024
7. Home of Sound podcast HoS 044: Yanamaste, 6 May 2021.
   https://creators.spotify.com/pod/profile/home-of-sound/episodes/HoS-044-Yanamaste---Offering-Something-Fresh-To-The-Listeners-Every-Time--KHIDI-And-Georgian-Techno--Just-Making-Music--Home-Of-Sound-e10al1f
8. MusicRadar, Fred again.. on his first DAW, 15 Oct 2024.
   https://www.musicradar.com/artists/that-was-the-beginning-of-the-greatest-love-affair-of-my-life-fred-again-on-how-swapping-a-boss-8-track-recorder-for-his-first-daw-ignited-his-passion-for-music-making
9. MusicRadar, Fred again.. Maschine / Brian Eno (Zane Lowe interview), 28 Oct 2022.
   https://musicradar.com/news/fred-again-maschine-brian-eno
10. Rolling Stone UK, "How Fred again.. made his heartfelt music feel like a collaborative diary", 6 May 2022.
    https://www.rollingstone.co.uk/music/fred-again-actual-life-interview-16307/
11. MusicRadar, Matt Mullen, Fred again.. stadium show, 3 Jul 2024. https://www.musicradar.com/news/fred-again-stadium
12. Rolling Stone Canada, Jeff Ihaza, "How Fred again.. pulled off his first-ever stadium show", 2 Jul 2024.
    https://ca.rollingstone.com/music/how-fred-again-pulled-off-his-first-ever-stadium-show/
13. gearnews, Marcus Schmahl, Fred again.. gear and sound (secondary; inconsistent on DAW).
    https://www.gearnews.com/fred-again-gear-sound-synths/
14. Loops (Substack), "Four Tet, Fred again.. & Skrillex was a perfect way to end Coachella".
    https://loops.substack.com/p/four-tet-fred-again-and-skrillex
15. Mixmag, full tracklist of Fred again.. b2b Thomas Bangalter at Alexandra Palace, 2026.
    https://mixmag.net/feature/this-is-the-full-tracklist-from-fred-again-and-thomas-bangalters-b2b-at-alexandra-palace
16. We Rave You, Fred again.. b2b Thomas Bangalter tracklist, Apr 2026.
    https://weraveyou.com/2026/04/fred-again-thomas-bangalter-b2b-tracklist/
17. Hypebeast, Fred again.. USB002 108-hour mix, Apr 2026.
    https://hypebeast.com/2026/4/fred-again-usb002-every-show-108-hours-3-oct-2025-27-feb-2026-mix-stream
18. MusicRadar, "Has Fred again.. switched from an NI Maschine+ to an Akai Pro MPC Live II?", 27 Jun 2023.
    https://www.musicradar.com/news/fred-again-glastonbury-ni-maschine-akai-mpc
19. Production Music Live, "Ben Böhmer explains how to play live with Ableton", 6 Sep 2020 (with video).
    https://www.productionmusiclive.com/blogs/news/ben-bohmer-explains-how-to-play-live-with-ableton
20. Production Music Live, "Explained: Ben Böhmer live setup in Ableton Session View".
    https://www.productionmusiclive.com/blogs/news/explained-ben-bohmer-live-setup-in-ableton-session-view
21. Equipboard, Ben Böhmer (crowd-sourced). https://equipboard.com/pros/ben-bohmer
22. Production Music Live, "Ben Böhmer how to play live with Ableton – setup explained (masterclass)".
    https://www.productionmusiclive.com/blogs/news/ben-bohmer-how-to-play-live-with-ableton-setup-explained-masterclass
23. DJ TechTools, Dan White, "How I Play: KiNK", 25 Oct 2015. https://djtechtools.com/2015/10/25/how-i-play-kink-interview
24. DJ TechTools, Dean Zulueta, "Routine: KiNK's live/DJ hybrid setup", 9 Feb 2015.
    https://djtechtools.com/2015/02/09/routine-kinks-live-dj-hybrid-setup/
25. Telekom Electronic Beats, "How to make an unforgettable live set according to KiNK", 20 Nov 2017.
    https://electronicbeats.net/kink-live-set-advice
26. Xceed / NIGHTMAG, Neshy Denton, "KiNK interview: the art of improvisation and live performance".
    https://xceed.me/blog/en/kink-interview/

**Not reachable / not used:** DJ Mag "KiNK: How I Play Live" (HTTP 403); Rolling Stone US Zane Lowe/MPC article
(redirect wall); YouTube set videos (not readable as text). Fred again.. Push/Ableton use and Yanamaste's rig remain
unverified.
