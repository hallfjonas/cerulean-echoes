# Sound quality: the best free samples and effects for SuperCollider

> Plan. Built: 2.1 and 2.7 (branch `feat/club-output`); the rest is not built yet. Related: `sc/PLAN-STEM-LIBRARY.md` (machine table), `docs/features/sound-lab.md` (ideas
> for playing the new plugin sounds), `docs/features/sample-designer.md`, `sc/samples/CREDITS.md`.

## Summary

**Goal:** every stem sounds as good as possible **on its own**, because the stems are randomized, swapped and
modulated live. To get there, replace the weak samples and effects with the best **free** sources for SuperCollider.

1. **Engine fixes (no downloads):** a fixed 48 kHz sample rate in the player, less harshness on bright notes, levels
   evened out on import (section 2).
2. **Better samples:** drums with several variations per hit, a better free piano, keep the good orchestral sets
   (section 3).
3. **Better effects:** install two free plugin packs (sc3-plugins, mi-UGens), then a better reverb, tape and filters
   (sections 2.3 and 4).
4. **Judge by ear, twice:** first each sample on its own, old and new back to back at the same loudness; then in the
   mix, with the Stem Designer against one track (009). Only a winner in both goes into every track.

## 1. Where we stand (2026-11-22)

Most of the material came over from Strudel 1:1, so it carries Strudel's limits:

| Area | Now | Problem |
|---|---|---|
| Drum machines | `tr909/808/707/727`: one 16-bit / 44.1 kHz one-shot per sound (tidal-drum-machines) | one sample per hit = machine-gun effect; no velocity, no round robin; some unknown sources |
| GM sounds | `gm/*`: WebAudioFont soundfont zones | the weakest sources in the repo (small, old General MIDI sets) |
| Piano | `houseKeys`: VCSL Steinway, one velocity layer (vl3), one round robin, zones only F#3–E4 | far stretched outside that range; same timbre at every velocity |
| Reverb | `ir/orbit-*.wav`: measured superdough noise reverbs (the measuring script is retired, the files stay) | a generic noise tail, no real room; fixed, so Space can only blend it |
| Synth code | `.fold2` / `.tanh` / `Latch.ar` without oversampling, `LFTri.ar` at audio rate | aliasing (harsh, inharmonic fizz) on bright or high notes |
| Engine | `sc/live.scd` (IDE start) is fixed at 48 kHz; `sc/engine.scd` (the player) still has `sampleRate = nil` (follows the audio device) | in the player, 44.1 kHz files get resampled when the device runs at 48 kHz; results can differ per machine |

The orchestral (VSCO 2, SSO), Rhodes, vibraphone and Strat sets are fine as a base.

## 2. Quick wins (engine and existing sounds)

1. **Fix the sample rate** at 48 kHz in `sc/engine.scd` too (`sc/live.scd` already is), and convert new samples to
   48 kHz on import (one step in `/add-sample`). Built (engine): 48 kHz, and a device that refuses it (44.1 kHz only,
   a Bluetooth headset at 16 kHz) gets a second start at its own rate with a warning. Open: the import step.
2. **Anti-aliasing for drive and folding:** run the nonlinear part at a higher rate, or use band-limited versions:
   - `.tanh` / `.fold2` in the `drive` block and in `bassPluck`, `softTom`, …: oversample the shaper (candidates
     in 4.3) or at least low-pass before and after it;
   - `LFTri.ar` as an audio oscillator → `VarSaw.ar(freq, 0, 0.5)` or a band-limited triangle.
   - `LeakDC.ar(x)` with its default coefficient (0.995) is a high-pass at about 38 Hz at 48 kHz: it takes weight
     off a bass fundamental. `bassPluck` and `softTom` use it after their drive (`modalPerc` on its output).
     `LeakDC.ar(x, 0.999)` moves it to about 8 Hz. One line per sound, but it changes their sound: agree first.
3. **Better reverb:** the noise IRs stay for now. Direction: high-quality algorithmic SC reverbs (e.g. `Greyhole` /
   `JPverb`, 4.1), so Space can move the room live (size, decay, damping), not only blend a fixed tail. Needs
   sc3-plugins (6.3); candidates researched with sources first, then compared by ear against the current IRs on one
   track (009). Measured real rooms (free sets: OpenAIR, Voxengo IR pack; both CC/free) stay the alternative: they would
   keep the partitioned convolution in `sc/lib/mixer.scd` and change only the files. Shared sound: decide with the maintainers.
4. **Round robins and velocity layers** wherever a sample set has them: sdSample picks a file per note at random
   from a list instead of one file. The cheapest gain for drums and keys.
5. **Level per stem:** loudness-normalize samples on import (LUFS per one-shot or phrase), so that `gain` only has to
   correct taste, not source differences.
6. **Gentle bus processing:** the master limiter already exists. A soft saturation/glue stage on the drum and the
   music buses before it makes randomized stems sit together better.
7. **Club output (safety, one PR, listened to together):** standard protection for a club sound system, all in
   `sc/lib/mixer.scd` unless noted. Changes every track slightly.
   - Low cut (~150 Hz) on the reverb and delay inputs: kick, sub and bass are mono, but their Space send puts stereo
     energy into the sub range today. One filter per return (`~ce.hpf`), the stems stay as they are.
   - Master: a deep high-pass (~25 Hz) and `LeakDC` (removes DC offset, a constant shift that wastes headroom and
     clicks at starts and stops).
   - Master: mono below ~100 Hz, by high-passing only the side (stereo difference) signal.
   - Master: a blow-up guard before the limiter (`Sanitize`, if our SC version has it): replaces invalid values from
     an exploding filter with silence.
   - The limiter stays (ceiling -1 dBFS; it should hardly act, if it does the track is too loud).
   - With 2.1 (48 kHz in the player) and a choice of the audio output in the player settings (today: the Mac's
     default output).
   Built as planned, with two changes: `Sanitize` comes **first** in the master (a NaN that reaches a filter breaks
   it for good), and no `LeakDC` (its default cuts at about 38 Hz at 48 kHz, into the kick; the 25 Hz high-pass
   removes DC as well). Numbers in `~ce` (`ce.scd`): `safety` (0 = all off, for an A/B; render scenario
   `"safety": 0`), `fxLowCut` (150 Hz; to be judged by ear on the pads' room). The audio output choice is left for
   later (setup, not sound).
   Later, as the library grows: `~ce.checkSound` measures a sound's side energy below ~120 Hz and warns (the `mono:`
   key is only declared today, not enforced).

## 3. Better sources per role (free only)

| Role | Replace / add | Free sources |
|---|---|---|
| Drum machines | one-shots with many hits per sound (velocity + variations) | still to find (documented license) |
| Acoustic drums, percussion | multisampled kits | VCSL (CC0, we already use it), Freesound (check license per file) |
| Piano | several velocity layers, full range | Salamander Grand (CC-BY), Pianobook |
| Orchestral | — | VSCO 2 CE (have it), more articulations from it |
| Synth sounds | synthesis in SC instead of samples | plugin packs in 4.1–4.2 |

Rule (as for riffs): find, don't invent. Prefer documented sources with a license we can write into `CREDITS.md`.

## 4. Plugins to bring in

All are server plugins (UGens): install once on every machine that plays (download the macOS build, put it into
`Platform.userExtensionDir`, recompile). `npm test` / `verify-sc` should skip a sound whose UGen is missing, with a
clear message, so a machine without the plugin still loads the other tracks.

### 4.1 sc3-plugins (community collection)
Useful parts: `DFM1` (analog-style filter with drive), `MoogLadder` / `RLPFD`, `Greyhole` / `JPverb` (good
algorithmic reverbs, an alternative to the IRs), `AnalogTape` / `AnalogVintageDistortion` (in the `AnalogTapeModel`
set of sc3-plugins), `Decimator`.

### 4.2 mi-UGens (Volker Böhm, ports of Mutable Instruments modules)
Not Tidal; plain UGens. The ones that matter for us:

| UGen | Module | What it gives us | Machine in `PLAN-STEM-LIBRARY.md` |
|---|---|---|---|
| `MiPlaits` | Plaits | 16 synthesis models in one voice (VA, waveshaping, FM, grains, additive, wavetable, chords, speech, string, modal, bass/snare/hat drums) | Texture, FM, Wavetable, Drum Voice, Kick, Würfel (one engine knob = a new idea) |
| `MiRings` | Rings | resonator (modal, string, FM bell) driven by any input | Texture, plucks, bells, metallic percussion |
| `MiClouds` | Clouds | granular freeze / texture | FX: granular freeze; Sampler (vocal pads) |
| `MiElements` | Elements | bowed / blown / struck physical model | Texture, Balsam voices |
| `MiBraids` | Braids | older macro oscillator, many raw shapes | Mono-Bass, Lead |
| `MiRipples`, `MiWarps`, `MiVerb` | Ripples filter, Warps cross-mod, Clouds/Rings reverb | analog-sounding LP, cross modulation, a reverb with character | Poly, FX |

These cover a large part of the machine table with tested, musical sounds, instead of building each one from scratch.
How they would appear on the controller (Sample Designer blocks, stem columns, randomizing) is in
`docs/features/sound-lab.md`, "Ideas: plugin blocks (not built)".

### 4.3 Researched 2026-11-27: reverbs, anti-aliasing, Faust
What the sources say; nothing tested here yet. "Not confirmed" = the search found no source.

**Reverbs (for 2.3).** No head-to-head comparison found, so the ear test decides.
- `NHHall` (sc3-plugins, NHUGens): algorithmic, modulated allpass loop, adjustable stereo spread, infinite hold
  ([source](https://sources.debian.org/src/supercollider-sc3-plugins/3.13.0~repack-1/source/NHUGens/nh_hall.hpp)).
- `JPverb` (sc3-plugins, DEINDUGens): modelled on the chorused sound of vintage Lexicon and Alesis units, made for
  synthetic sources rather than realistic rooms; `Greyhole` is its sibling
  ([JPverb docs](https://javadoc.io/static/de.sciss/scalacolliderugens-plugins_2.11/1.19.0/de/sciss/synth/ugen/JPverb.html)).
- `GVerb` (built into SC): room size, reverb time, damping, spread
  ([docs](https://docs.supercollider.online/Classes/GVerb.html)).
- Faust's reverb library lists JPverb, Greyhole, Freeverb, Dattorro and zita-rev1 (a free FDN reverb by Fons
  Adriaensen) ([reverbs.lib](https://faustlibraries.grame.fr/libs/reverbs/),
  [zita-rev1](https://dsprelated.com/freebooks/pasp/Zita_Rev1.html)).
- Candidates for the ear test: NHHall, JPverb, Greyhole; zita-rev1 (via Faust) only if none of them passes.

**Anti-aliasing (for 2.2).**
- SC core has no oversampling, and many core oscillators are not band-limited
  ([Tour of UGens](https://depts.washington.edu/dxscdoc/Help/Guides/Tour_of_UGens.html)).
- `portedplugins` (Mads Kjeldgaard, GPL-3, install `Plugins.installPlugin("portedplugins")` or a release):
  `AnalogVintageDistortion` (oversampling up to ×16), `AnalogTape` (oversampling), `LockhartWavefolder` (anti-aliased
  folder), `VAKorg35` (virtual-analog Korg35 filter)
  ([repo](https://github.com/madskjeldgaard/portedplugins),
  [AnalogVintageDistortion](https://doc.sccode.org/Classes/AnalogVintageDistortion.html)).
- `DADAA` (Robbie Lyman): anti-derivative anti-aliased distortions ([repo](https://github.com/robbielyman/DADAA)).
- Background: oversampling is the standard baseline against aliasing in waveshaping; 8× at 44.1 kHz was generally
  enough for distortion in the tests of Kahles et al. 2019
  ([paper](https://acris.aalto.fi/ws/portalfiles/portal/34665796/ELEC_Kahles2019_Oversampling_JAES.pdf)).

**Faust (a language for audio DSP).**
- `faust2supercollider` ships with Faust and compiles a `.dsp` file into an SC plugin (`.scx` plus a class file); it
  needs SC's plugin headers ([CCRMA](https://ccrma.stanford.edu/realsimple/faust/Using_FAUST_SuperCollider.html)).
- Its virtual-analog library `vaeffects.lib` has `moog_vcf` (self-oscillating at the top of its range) and
  `diodeLadder`; the Faust examples include Korg35 filters and a Sallen-Key one-pole low-pass
  ([vaeffects](https://faustlibraries.grame.fr/libs/vaeffects/), [examples](https://faustdoc.grame.fr/examples/filtering)).
- Apple Silicon: found only a 2021 workaround that forces an x86 build
  ([gist](https://gist.github.com/madskjeldgaard/8e484b88ee16df3d9ab9b180480a043c)); a native build is not confirmed.
  Test once before relying on it.
- Use it only for a block no SC plugin covers (e.g. an analog filter for `018-alt` if `DFM1`, `MoogLadder` and
  `VAKorg35` are not close enough). Each Faust plugin is a build step and an install on every machine.
- **When to check Faust again:** only for one of SC's two limits, and only if no ready plugin covers it:
  - feedback patched in SC (`LocalIn` / `LocalOut`, buses) is delayed by one block (64 samples, about 1.3 ms at
    48 kHz): audio-rate self-modulation, cross-modulation with feedback, a filter feedback path built from separate
    UGens. Feedback inside one UGen (e.g. `MoogLadder`'s resonance) is not affected. A server block size of 1 fixes it
    but costs a lot of CPU.
  - hard nonlinearities (saturation, folding) alias, and SC core has no oversampling (portedplugins above first).
  Slow modulation (LFOs, envelopes, the 018-alt pin matrix) is not affected by either.

### 4.4 Researched 2026-12-28: the TR-1000 sound set (voices, samples, effects)
Target: the drum voices and effects of a Roland TR-1000 (overview: `docs/reference/tr-1000/tr-1000-verstehen.pdf`,
German). Direction: synthesis where a good SC voice exists, samples as placeholders for the rest, each judged with
`tools/sound-compare/` (section 5). Nothing below is tested here yet.

**Voices already synthesized in SC**

| Voice | In SC | Note |
|---|---|---|
| 808, all ten | SC-808 (Yoshinosuke Horiuchi): synthesized after the original circuit, free, code meant to be edited; an Advanced version costs $29 ([Gearnews](https://www.gearnews.com/sc-808-a-free-tr-808-drum-machine-built-on-code-and-running-on-supercollider/), [rekkerd](https://rekkerd.org/?p=160805)) | no license stated in these articles: check before it goes into a public repo; we would take only its voices, not its GUI or MIDI set-up |
| 808-style kick, snare, hat | `MiPlaits` engines 13-15: analog bass drum, analog snare, analog hi-hat ([Tidal docs](https://tidalcycles.org/docs/reference/mi-ugens-plaits)); Mutable's code calls them "808 bass drum model, revisited" (MIT) | mi-UGens are planned anyway (4.2) |
| simple kick, snare, hat, clap | SuperDirt synths (`superkick` …, [walkthrough](https://bzoennchen.github.io/supercollider-book/chapters/sounddesign/cookbook/superdirt.html)), sccode kits | learning material, not emulations |
| 909 kick, snare, toms, rim, clap | no SC emulation found; a 909 kick rebuilt from the schematics in Reaktor serves as a blueprint ([NI user library](https://www.native-instruments.com/reaktor-community/reaktor-user-library/entry/show/9877/)) | build ourselves |
| 606, CR-78 | nothing found | build ourselves or samples |
| 707, 727, 909 hats and cymbals | sample-based in the original machines | samples |

Circuit models for deeper work: 808 bass drum ([Werner et al., DAFx-14](https://dafx14.fau.de/papers/dafx14_kurt_james_werner_a_physically_informed,_ci.pdf)),
808 cymbal ([ICMC 2014](https://speech.di.uoa.gr/ICMC-SMC-2014/images/VOL_2/1453.pdf)).

**Drum-machine samples** (rule from section 3: free, documented license; only redistributable files go into git)
- Now: `tidal-drum-machines` one-shots, one file per hit (`sc/samples/CREDITS.md`).
- Redistributable candidates: `oramics/sampled` (CR-78, TR-505, TR-909 "Detroit", LinnDrum; a license per instrument
  in its SOURCES.md, to check) ([repo](https://github.com/oramics/sampled)); WaivOps EDM-TR9 / EDM-TR8, CC BY 4.0,
  but loops, so rather reference recordings than one-shots ([Gearspace](https://gearspace.com/board/electronic-music-instruments-and-electronic-music-production/1433181-free-open-source-tr-909-tr-808-audio-datasets.html)).
- Free, but "use in music, do not redistribute": keep outside git, as local references for the ear test and sound
  matching. E.g. Echo Sound Works TR-909 (60 samples) ([page](https://www.echosoundworks.com/free909samples)),
  BVKER 909 (110 hits) ([page](https://bvker.com/free-909-samples/)), sampletopia Analog Drums Vol. 1 (multisampled
  808) ([page](https://www.sampletopia.org/2021/08/analog-drums-vol-1.html?m=1)), MusicRadar SampleRadar packs (no
  redistribution, [example](https://www.musicradar.com/music-tech/samples/sampleradar-503-free-obscure-drum-machine-samples)).

**Effects of the TR-1000 and SC candidates.** The TR-1000 has a compressor and filter per instrument, reverb (6
types), delay (4), master effects (crusher, filter, isolator, saturator, pitch delay, flanger, vinyl sim, …) and an
analog state-variable filter with drive ([Roland](https://www.roland.com/global/products/tr-1000/)).

| Effect | Ours now | Candidates |
|---|---|---|
| Reverb | measured superdough noise IRs (`ce_reverb`) | NHHall, JPverb, Greyhole (4.3), `MiVerb` (4.2), zita-rev1 via Faust |
| Delay | `CombL` feedback delay (`ce_delay`), nothing in the loop | dub/tape delay: `DelayC` in a `LocalIn` loop with high- and low-pass and soft saturation in the loop, slow time wobble (wow); `AnalogTape` / `AnalogChew` (portedplugins) for tape colour; the Feedback quark; sccode ["Dub Echo"](https://sccode.org/1-h) as a start |
| Filter (analog FX) | `LPF` / `HPF` | `VALadder`, `VADiodeFilter`, `VAKorg35` (portedplugins), `DFM1`, `MoogLadder` (sc3-plugins); no ready OTA state-variable filter found as a UGen (Faust `vaeffects` if needed) |
| Drive, saturator | `.tanh` / `.distort`, no oversampling | `AnalogVintageDistortion` (oversampling), DADAA (2.2, 4.3) |
| Compressor, sidechain | `Limiter` on the master | `Compander` (core; its control input does sidechain) |
| Crusher | `Latch` | `Decimator` (sc3-plugins) |
| Isolator | none | three bands from core filters (`BLowShelf` / `BPeakEQ` / `BHiShelf`, or an LPF/HPF split) |
| Flanger, pitch delay | modulated `DelayC` / `CombC` (`sc/lab/samples/machine.scd`) | core is enough; `PitchShift` for pitch delay |
| Vinyl sim | none | no ready UGen found: `AnalogLoss` / `AnalogChew` (portedplugins) plus `Dust` crackle and a band limit |

"Best" is not decided anywhere: the sources give no head-to-head comparisons, so the ear test with the tool in
section 5 decides.

### 4.5 Filters, reverb and delay as built today (read from the code 2026-12-28)
Ground truth for any change here; the candidates are in 4.3 and 4.4. Changing any of these changes every track:
agree first (CLAUDE.md rules), build it as an A/B switch like `~ce.safety`, decide by ear.

**Filters.** Almost every filter is one function, `~ce.biquad` (`sc/lib/sounds.scd`): an RBJ cookbook biquad
(12 dB/octave) on `SOS`, rebuilt from WebAudio so SC sounds like Strudel (Q in dB for low- and high-pass).

| Where | What it does | Built with |
|---|---|---|
| Fog (global column) | no filter of its own: `ce_global` (`sc/lib/mixer.scd`) writes a factor (1 down to 0.06, Tension opens it again) to a bus that multiplies every reading sound's low-pass cutoff (`~ce.cutoff`) | the sounds' own low-pass |
| Thin (global column), a stem's own Thin | high-pass on every channel strip: the sound's own high-pass, or 30 Hz, times up to 16.7, at most 5 kHz | `ce_strip`, `~ce.hpf` |
| A superdough voice (`~ce.sdFx`) | low-pass (Brightness row, Fog) → high-pass (Thin) → band-pass → pan, superdough's order | `~ce.lpf`, `~ce.thinHpf`, `~ce.bpf` (WebAudio band-pass, linear Q) |
| `sdSamplePh` | a notch after the panner | its own `SOS` |
| Effect inputs, master | high-pass before reverb and delay (`fxLowCut`), 25 Hz high-pass and mono bass in the master | `~ce.hpf` |
| Single sounds (`bassPluck`, `softTom`, `modalPerc`) | their own colour | core `LPF`, `BPF`, `CombC`, `LeakDC` |
| Not sound | mic input (`sc/engine.scd`), the loudness meter of the UI (`sc/lib/ui.scd`) | core `HPF`, `BHiShelf`, `BPF` |

Weak points: a direct-form biquad does not like fast cutoff moves (zipper noise, instability at high resonance), and
Fog and Brightness are exactly such moves live; neutral and digital, no saturation or analog resonance; 12 dB/octave
is gentle for a DJ-style sweep. Candidates: `VALadder`, `VADiodeFilter`, `VAKorg35`, `VAOnePoleFilter`
(portedplugins, zero-delay feedback after Zavalishin: stable under fast modulation, analog behaviour), `DFM1`
(overdrive, self-oscillation), `MoogLadder` (sc3-plugins), `MoogFF` (core, no plugin). A careful first step: only
Fog's low-pass and Thin's high-pass on a zero-delay-feedback filter, as an A/B switch.

**Filters to add (after the TR-1000 and the Elektron Analog Heat).** The Analog Heat has a multimode filter with 7
types (low-pass 2 and 1 pole, band-pass, high-pass 1 and 2 pole, notch, peak), a filter drive (Dirt), a left/right
cutoff offset (Frequency Pan), an envelope follower and an LFO on the cutoff, and a 2-band EQ whose settings follow
the drive circuit. The TR-1000 has a multimode filter or a 4-band EQ per instrument, an analog state-variable filter
with drive on the sum and an isolator (3-band kill EQ) among its master effects.

| Filter | Use | In SC |
|---|---|---|
| Multimode state-variable filter (LP / BP / HP / notch / peak, morphable) | per stem and on the sum, like both machines | no ready UGen found; Faust `ve.svf` via faust2supercollider (Apple Silicon not confirmed, 4.3) or a ladder in another mode; check `VALadder`'s filter types first |
| Filter drive | the Heat's Dirt: grit inside the filter | `DFM1` (input gain), `VALadder` with drive before it |
| Stereo cutoff offset | the Heat's Frequency Pan: width from the filter | core: two filters, cutoff × 2^(±offset) |
| Envelope follower and LFO on the cutoff | filter that breathes with the groove | core: `Amplitude.kr` / a tempo-synced LFO onto the cutoff bus |
| Isolator (3-band kill EQ) | DJ-style: take the lows, mids or highs out of a group | core: Linkwitz-Riley crossover (two `LPF` / `HPF` in series per band, flat when summed) |
| 2-band EQ (shelves) | the Heat's EQ, "warmth" on the sum | core `BLowShelf`, `BHiShelf` |
| 4-band EQ per stem | the TR-1000's per-instrument EQ | core `BLowShelf`, `BPeakEQ` ×2, `BHiShelf` |

Order: first the stable ladder for Fog / Brightness (above), then the isolator and the shelves (core, no plugin),
then the multimode filter with drive and its modulation (env follower, LFO, stereo offset) as a block for the
global controller.

**Global "Heat" machine (proposal 2026-12-28).** An insert on the master sum, after reverb and delay, before the
limiter, owned by the global controller. Chain, after the Elektron Analog Heat:

1. Input gain.
2. Drive with selectable circuit, oversampled: saturation, overdrive, fuzz, wavefolder, bitcrusher.
3. Multimode filter (LP / BP / HP / notch / peak) with its own drive and a stereo cutoff offset.
4. 2-band EQ (low and high shelf).
5. Dry/wet and output level, loudness-compensated so more drive does not just mean louder.
6. Modulation: envelope follower and tempo-synced LFO, each assignable to cutoff or drive.

Controller sketch, 16 knobs, everything direct, no menus:

| Row | Knobs |
|---|---|
| top | drive, circuit, cutoff, resonance, filter type, stereo offset, dry/wet, level |
| bottom | low shelf, high shelf, env amount, env response, LFO amount, LFO rate, isolator low, isolator high |

Buttons: bypass and quick circuit switching.

**TR clone effects (proposal 2026-12-28).** Per voice, like the TR-1000: a multimode filter or a 4-band EQ, set via
the Variation knob or a Shift layer (the LC rows already hold tune, decay, variation); light drive and bitcrush per
voice, mostly for snare and hats. Drum bus: transient shaper (kick, snare) → glue compressor → group filter with
drive (the one planned for the LC) → isolator → sends to reverb and delay. The kick also feeds sidechain ducking for
bass and pads; that lives on the other stems' strips, not in the drum machine.

Split of roles: the drum bus makes the drums cohere, the Heat shapes the whole sum, so no two filters do the same
job. If only one bus filter should sit on the LC, the Heat filter can move entirely to the global controller.

**Reverb (`ce_reverb`).** Partitioned convolution (`PartConv`, IR split into a small head and a big tail, so no
pre-delay) with impulse responses measured from Strudel's reverb: generated noise with a decay, not a room; one
file per room size (0.6 to 6.5), one per orbit. Live only the send moves (Space, Tension); size, decay and damping
are baked into the file. Weak points: generic, no room character, cannot be shaped live. Candidates: `JPverb`
(Lexicon/Alesis-style, chorused, size, decay and damping live), `Greyhole` (diffuse, delay-like, ambient), `NHHall`
(stereo spread, infinite hold), `MiVerb`; or real room IRs (OpenAIR, Voxengo), which keep the convolution but stay
fixed.

**Delay (`ce_delay`).** One `CombL` (a delay with feedback, superdough's delay); a new time crossfades two lines
over 60 ms, so nothing clicks. Live: time, feedback, send; a high-pass at the input. Weak points: every repeat sounds
the same (nothing in the feedback loop: no filter, no saturation), no ping-pong, no tape character: clean but sterile,
above all for dub techno. Candidates: a dub/tape delay built from `DelayC` in a feedback loop with high- and
low-pass, soft saturation and a slow time wobble (no plugin; sccode "Dub Echo" as a start), `AnalogTape` /
`AnalogChew` in the loop for tape colour, a cross-fed ping-pong, `Greyhole` for pads. Biggest gain for the least
work: the dub delay.

## 5. How to compare

- **Sample by sample:** old and new back to back, at the same loudness: `tools/sound-compare/` (built 2026-12-28,
  README there). `render-oneshots.scd` renders SC voices offline, `compare.py` matches loudness and onset and writes a
  page with both players, a blind mode, level and spectrum plots and distances. Later maybe a page in Labs.
- **In the mix:** the Stem Designer, the new version against the current one, played against 009.

## 6. Order (proposal)

1. Quick wins 2.1, 2.2, 2.4 (no new dependencies).
2. The sample-by-sample comparison (5).
3. Install sc3-plugins, mi-UGens and portedplugins on both machines; a check in `verify-sc` for missing UGens.
4. Better reverb (2.3), drum and piano sample upgrade (3).
5. New synth voices from the mi-UGens in the Sound Lab; one Stem Designer round against 009 with Plaits candidates.

## Open questions
- Which machines do we play on (both Macs?), and are we fine with installing plugins on each?
- Which algorithmic reverb replaces the Strudel-measured IRs (kept for now, 2.3), and does it pass by ear on every track?
