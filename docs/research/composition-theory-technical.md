# Decomposing music: a technical survey of composition theory

Audience: musicologists, composers, audio engineers. Purpose: a compact map of the dimensions along which music is
decomposed, by analysts and by producers, and what that map implies for a parametric live-performance instrument.
Numbered references `[n]` point to the list at the end. Where a claim is a convention rather than a finding (most
EDM arrangement lengths), it is marked as such.

## 1. Parameters of sound

Every musical event can be described by five orthogonal-ish parameters. They are the atoms every higher structure is
built from.

| Parameter | Physical correlate | Perceptual dimension | Musical carriers |
|---|---|---|---|
| Pitch | fundamental frequency f0 (and its harmonicity) | height, chroma (octave equivalence) | melody, harmony, register |
| Duration | onset-to-offset time, inter-onset interval (IOI) | length, rhythm, articulation | rhythm, meter, legato/staccato |
| Dynamics | amplitude / RMS level, envelope | loudness (phon/sone), accent | crescendo, accent, density of attacks |
| Timbre | spectral envelope, spectral centroid, attack transient, spectral flux, inharmonicity | brightness, roughness, "colour" | instrument choice, filter, synthesis parameters |
| Space | interaural differences, direct/reverberant ratio, early reflections, pre-delay | location, width, distance, room size | panning, reverb, delay, stereo image |

Notes:
- Timbre is a multidimensional residual ("everything that is not pitch, loudness, duration"); MDS studies consistently
  recover spectral centroid (brightness) and attack time as its main axes. In electronic music the filter cutoff is the
  most direct control of the brightness axis.
- Spectralism (Grisey, Murail; IRCAM, 1970s) promoted timbre from a by-product to the generator of form: Grisey's
  *Partiels* (1975) orchestrates a sonogram of a trombone E2 attack, partial by partial, and simulates ring
  modulation instrumentally [11][12]. This is the conceptual ancestor of treating the spectrum as a composable space.
- Space was a secondary parameter in common-practice notation; in studio and club music it is primary (reverb sends,
  delay throws, mono-vs-wide as a structural contrast).

## 2. Rhythm and meter

- **Pulse (tactus):** the isochronous beat a listener entrains to; in house and techno a four-on-the-floor kick at
  118-135 BPM makes the tactus explicit.
- **Meter:** a hierarchy of pulses (subdivision → beat → bar → hypermeter). GTTM formalises meter as a grid of beat
  strengths with well-formedness and preference rules [1]. Hypermeter (groups of 4/8/16 bars treated as "hyper-beats")
  is the bridge between meter and form, and is especially regular in EDM [3][4].
- **Subdivision:** duple (straight 16ths) vs. triple (triplets/shuffle); swing ratios between 1:1 and 2:1 sit on a
  continuum.
- **Syncopation:** events on metrically weak positions with the following strong position empty; quantifiable
  (e.g. Longuet-Higgins & Lee weights). Witek et al. found an inverted-U relation between syncopation and both
  wanting-to-move and pleasure: medium syncopation maximises groove [9]; replicated by Matthews et al. (2019) and
  Stupacher et al. (2022).
- **Polyrhythm / polymeter / metrical dissonance:** simultaneous incompatible periodicities (3:2, 3-against-4 loops
  of 3 sixteenths over a 4/4 grid). Butler describes EDM's "metrical dissonance" and ambiguity created by loops whose
  length does not divide the bar, and how listeners reinterpret the downbeat [3][4]. Krebs' grouping vs. displacement
  dissonance is the standard taxonomy.
- **Groove and microtiming:** Keil's "participatory discrepancies" thesis holds that small timing deviations create
  groove [8]. Evidence is mixed: random microtiming does not raise groove ratings, quantised versions often rate as
  high as performed ones, while systematic deviations (e.g. downbeat delays in swing) do matter, and sensitivity
  depends on expertise [8]. Event density and beat salience are more reliable groove predictors.

## 3. Melody

- **Motif:** the smallest recognisable, repeatable cell (2-6 notes; a rhythm plus an interval shape).
- **Phrase:** a unit ending in some degree of closure (cadence or rhythmic rest), typically 2-8 bars.
- **Contour:** the up/down shape independent of exact intervals (arch, inverted arch, ascending, descending); contour
  is more robust in memory than exact intervals.
- **Development techniques** (operations on a motif `M`):

| Operation | Transformation | Effect |
|---|---|---|
| Repetition | M, M | establishes identity, expectation |
| Varied repetition | M, M' (ornamented, rhythmic change) | sustains interest without loss of identity |
| Sequence | M transposed by step/interval | directed motion, often tension-building |
| Inversion | intervals mirrored | relatedness with contrast |
| Retrograde | time-reversed | (more conceptual than audible) |
| Augmentation / diminution | durations × k / ÷ k | slowing (weight) / speeding (urgency) |
| Fragmentation (liquidation) | M reduced to its head or tail, repeated | acceleration toward a cadence; the continuation of a sentence |
| Extension / interpolation | material inserted inside or after M | delays closure |

In loop-based electronic music the same operations act on patterns: a 1-bar riff liquidated to its first 16th note is
a classic build-up device.

## 4. Harmony

- **Pitch collections:** scales and modes (Ionian, Dorian, Phrygian, Aeolian, Mixolydian, Lydian, Locrian;
  pentatonic; harmonic/melodic minor). Mode choice is one of the cheapest global colour switches (Dorian minor is
  idiomatic in deep house; Phrygian in darker techno).
- **Chords:** tertian triads and seventh/ninth chords; quartal and cluster sonorities; power chords (dyads) in bass
  music.
- **Functional harmony:** chords grouped by role relative to the tonic: tonic (T, stable), predominant/subdominant
  (PD/S, departure), dominant (D, maximal tension resolving to T). A progression is a path T → PD → D → T.
- **Cadences:** authentic (V-I; perfect/imperfect), half (ends on V), plagal (IV-I), deceptive (V-vi). Cadences mark
  phrase ends and define the period (antecedent ends on a half cadence, consequent on an authentic one) [5].
- **Voice leading:** the motion of individual voices between chords; parsimonious (minimal) motion makes progressions
  smooth. Tymoczko models chords as points in orbifold spaces where common progressions are short paths [13].
- **Pedal point / ostinato bass:** a sustained or repeated pitch under changing harmonies; produces tension against
  the moving upper parts and resolution when they re-align.
- **Modal / drone harmony:** harmony as a static field (one chord or a modal vamp over a drone) rather than a goal-
  directed path. Most techno and much house is modal and vamp-based: tension comes from timbre, density and rhythm, not
  from dominant-tonic motion. Two-chord oscillations (i-VII, i-iv) are idiomatic.
- **Post-tonal tools:** pitch-class set theory (Forte 1973): sets reduced to prime forms, compared by interval-class
  vectors; equivalence under transposition and inversion [10]. Useful to classify chord *colours* independent of root.

## 5. Texture

- **Classical categories:** monophony (one line), heterophony (one line in simultaneous variants), homophony (melody +
  accompaniment, or homorhythmic chords), polyphony (independent lines).
- **Functional layers (popular music):** Moore's four layers: explicit beat layer, functional bass layer, melodic
  layer, harmonic filler layer [6]; Lavengood adds a *novelty layer* of timbrally salient, non-blending sounds (ear
  candy, hooks, effects) [7].
- **Foreground / middleground / background roles:** at any moment one layer is in focus (lead, hook) while others
  support. Arrangement is largely the management of which layer is foreground.
- **Layering and density:** number of simultaneously active layers and attacks per beat; the primary large-scale
  energy variable in EDM, where sections are defined by adding and removing loops rather than by new material [3].

## 6. Form and structure at every scale

### 6.1 Hierarchy of units

```
event (note/hit)
 └─ motif (1-2 bars)
     └─ phrase (2-8 bars; closure)
         └─ phrase group: period (antecedent + consequent) or sentence (presentation + continuation) [5]
             └─ section / theme (8-32 bars)
                 └─ form part (exposition, verse, chorus, breakdown, drop)
                     └─ movement / track
                         └─ cycle / album / DJ set [3]
```

### 6.2 Classical and popular forms

| Form | Scheme | Principle |
|---|---|---|
| Strophic | A A A | repetition with new text |
| Binary | ||: A :||: B :|| (rounded: A B A') | departure and (optional) return |
| Ternary | A B A | contrast and return |
| Rondo | A B A C A (B A) | recurring refrain, contrasting episodes [5] |
| Sonata | exposition (P, TR, S, closing) – development – recapitulation (– coda) | tonal conflict and resolution [5] |
| Theme and variations | A A' A'' … | constant structure, changing surface |
| Verse-chorus | intro – V – PC – C – V – PC – C – bridge – C – outro | lyric development vs. hook return |
| AABA (32-bar song) | 8+8+8+8 | statement, contrast (bridge), return |

### 6.3 Electronic dance music

- **Phrase grid:** 4/8/16/32-bar hypermetric units with changes on the phrase boundary; deviations are marked
  events [3]. The regularity is functional: DJs beat-match and mix at phrase boundaries.
- **Sections (convention, lengths vary by genre) [14][15]:**
  - *Intro* (16-32 bars, often drums only): a mixable surface for the DJ.
  - *Groove / main section*: full beat + bass, layers added every 8-16 bars.
  - *Breakdown*: kick and often bass removed, low-pass filtering of the pulse, harmonic/pad material foregrounded [16].
  - *Build-up*: increasing rhythmic density (snare rolls, note-repeat diminution), rising pitch (risers, sequence),
    increasing brightness (filter opening), high-pass on the bass, often a short silence before the downbeat [16].
  - *Drop*: the return of kick and bass on a phrase downbeat; the maximum-energy release [16].
  - *Outro* (16-32 bars): reduction toward drums only, mirror of the intro.
- **Butler's model:** EDM form operates through additive and subtractive layering of loops, with the break routine
  (breakdown – build – drop) as the main large-scale articulation, and form extending beyond the track into the DJ set
  [3][4].
- **Genre differences:** tech house and techno often use a long groove with one central break; big-room/EDM-pop uses
  two build-drop cycles; deep house often enters its groove after ~16 bars [14].

## 7. Tension and release (cross-cutting)

Tension is not a separate parameter but a *direction* applied to any of them. Meyer (1956) and Huron's ITPRA model
(Imagination, Tension, Prediction, Reaction, Appraisal) ground it in expectation: tension rises with uncertainty about
an anticipated outcome and its resolution is rewarded when prediction succeeds or is pleasurably violated [17].

| Domain | Tension increases with | Release |
|---|---|---|
| Harmonic | dissonance, dominant function, chromaticism, pedal against moving harmony, unresolved suspensions | cadence to tonic, consonance |
| Melodic | rising register, sequence upward, leaps, delay of the tonic | stepwise descent to a stable degree |
| Rhythmic | syncopation, polymeter, diminution (8ths → 16ths → 32nds), snare rolls, removal of the downbeat | re-aligned downbeat, return of the kick |
| Spectral / filter | rising high-pass / low-pass cutoff, rising resonance, noise risers, brightness | full-band spectrum, bass returns |
| Dynamic / density | crescendo, layer count, event density | drop to full energy, or subtractive breakdown |
| Spatial | widening, growing reverb tails, pre-drop dry gap | sudden mono/dry impact, or wide arrival |
| Formal | phrase extension, delay beyond the expected 16-bar boundary | arrival on the hypermetric downbeat |

Solberg & Dibben (2019) measured skin conductance and self-reports and found the drop is the moment listeners
associate with peak pleasure in EDM [16]. Tension in EDM is overwhelmingly built in the rhythmic, spectral and density
domains, with harmony mostly static.

## 8. Orchestration, arrangement and frequency-space roles

Orchestration assigns material to instruments (register, timbre, doubling); in production it also assigns material to
frequency bands so parts do not mask each other. Common engineering bands (approximate, genre-dependent):

| Band | Range | Typical role |
|---|---|---|
| Sub | ~20-60 Hz | kick fundamental, sub-bass; felt more than heard; usually mono |
| Bass | ~60-250 Hz | bassline body, kick punch; root of the harmony (Moore's functional bass layer) |
| Low-mid | ~250-800 Hz | warmth, chord body; masking zone ("mud") |
| Mid | ~800 Hz-4 kHz | leads, vocals, stabs, snare crack; foreground intelligibility |
| Presence / top | ~4-20 kHz | hats, cymbals, air, transient detail; brightness, width |

Arrangement principles: one foreground element per band at a time; complementary rhythm (call/response, interlocking
patterns); register separation; side-chain ducking to share the sub band between kick and bass.

## 9. Analytic frameworks and how they decompose music

| Framework | Unit of analysis | Decomposition | Strength | Limit |
|---|---|---|---|---|
| Schenkerian analysis [2] | voice-leading events | reduction: foreground → middleground → background (*Ursatz* = *Urlinie* over bass arpeggiation); surface as prolongation of a simple contrapuntal frame | explains long-range tonal coherence | tonal common practice only; normative |
| GTTM, Lerdahl & Jackendoff (1983) [1] | events in time | four hierarchies: grouping, metrical, time-span reduction (a head per span), prolongational reduction (tension/relaxation tree); well-formedness + preference rules | explicit, cognitively motivated, partly computable | tonal, homophonic bias; rules underdetermined |
| Formenlehre (Caplin et al.) [5] | phrase functions | sentence/period, beginning-middle-end functions, form types | precise vocabulary for phrase and form | classical repertoire |
| Pitch-class set theory, Forte [10] | pitch-class sets | prime forms, interval vectors, set-class relations | repertoire-neutral pitch description | ignores rhythm, register, timbre |
| Spectral analysis [11][12] | partials over time | sonogram / FFT: partial frequencies, amplitudes, envelopes; harmonic, stretched, compressed spectra | addresses timbre, works for any audio | not a theory of syntax by itself |
| Tagg, musematic analysis [18] | museme (minimal unit of musical meaning) | analysis object + interobjective comparison material (IOCM) + paramusical fields of connotation; validated by intersubjective and interobjective consistency | meaning and style connotation; popular music | labour-intensive; semiotic not structural |
| Butler, *Unlocking the Groove* (2006) [3][4] | loops, layers, bars | rhythm/meter of EDM from the bar to the DJ set; metrical dissonance, ambiguity, additive/subtractive layering, break routines | built for repetitive, layered, timbre-led music | focused on techno/house of its era |

### 9.1 Decomposition taxonomy

```
MUSIC
├─ Sound parameters (per event)
│   ├─ pitch ─ f0, register, tuning
│   ├─ duration ─ IOI, articulation
│   ├─ dynamics ─ level, envelope, accent
│   ├─ timbre ─ spectral centroid, attack, noise, harmonicity
│   └─ space ─ pan, width, depth (reverb/delay)
├─ Time organisation
│   ├─ pulse / tempo
│   ├─ meter ─ subdivision → beat → bar → hypermeter
│   ├─ rhythm ─ pattern, syncopation, density
│   ├─ polyrhythm / metrical dissonance
│   └─ microtiming ─ swing ratio, push/pull
├─ Pitch organisation
│   ├─ melody ─ motif → phrase; contour; development operations
│   ├─ harmony ─ scale/mode, chord, function, cadence, voice leading, pedal, drone
│   └─ post-tonal ─ set classes, spectra
├─ Simultaneity
│   ├─ texture ─ mono/hetero/homo/polyphony
│   ├─ layers ─ beat, bass, filler, melody, novelty
│   ├─ roles ─ foreground / background
│   └─ frequency bands ─ sub, bass, low-mid, mid, top
├─ Form (hierarchical grouping)
│   ├─ phrase → period/sentence → section → movement/track → set
│   └─ form types ─ strophic, binary, ternary, rondo, sonata, verse-chorus, EDM break routine
└─ Cross-cutting dynamics
    ├─ tension / release (harmonic, rhythmic, spectral, density, spatial, formal)
    └─ expectation (ITPRA), repetition vs. novelty
```

## 10. Implications for a parametric live-performance instrument

A controller exposes three kinds of handles. The mapping below sorts the dimensions above by which kind fits them,
based on how they behave perceptually (continuous scale vs. categorical) and on which time scale they are heard.

### 10.1 Continuous controls (knobs, faders, mod wheel; act at once)

Dimensions that are perceptually continuous and safe to move at any moment, including on sounding notes:
- Timbre/brightness: filter cutoff, resonance, drive, spectral tilt, envelope decay.
- Space: reverb send/size, delay feedback and send, stereo width, pan.
- Dynamics: layer level (fader), accent depth, side-chain depth.
- Microtiming: swing amount, humanise depth (keep it systematic, not random, per [8]).
- Probability/density within a fixed pattern (note probability, ratchet amount): continuous handle on a quasi-
  discrete dimension, useful for "complexity".
- Global macros: one knob driving several parameters along a tension axis (cutoff up + high-pass on bass + reverb up +
  density up). The research in §7 suggests a single tension macro is coherent, because the domains move together in
  practice.

Design constraint: every continuous control's zero position must already sound acceptable, and mappings should be
perceptually scaled (exponential for frequency, dB for level).

### 10.2 Discrete switches (buttons, pads; quantised to the next bar)

Categorical dimensions where intermediate values do not exist or sound wrong:
- Pattern / rhythm variant (a small set, e.g. ≤ 3 per button), fill on/off.
- Mode/scale, chord set, progression choice, octave/register.
- Layer mute/unmute (structural, unlike a level fader).
- Sound/preset selection; metre or polymeter toggle (e.g. 3-step loop over 4/4).
- One-shots (risers, impacts, drum hits) played on pads; these are events, not states.

Switches should change at the next bar (or beat for one-shots) so the change lands on the metrical grid.

### 10.3 Time-scale logic (bar / phrase / section)

Dimensions that only make sense as trajectories over hypermetric time:
- **Phrase-aligned changes:** structural events (layer entries, harmonic change, chapter/section switch) quantised to
  the next 8/16/32-bar boundary, because the listener's hypermetric expectation [1][3] is what makes them land.
- **Envelopes over time:** a build-up is a coordinated ramp over N bars (density diminution, filter opening, riser,
  high-pass on bass) ending on a phrase downbeat; a breakdown is the subtractive mirror. A single "Chapter" or "Break"
  trigger that runs a pre-authored multi-parameter ramp to the next phrase boundary is more musical than asking the
  performer to ride six knobs.
- **Harmonic rhythm:** progression steps tied to bars; cadential arrival tied to phrase ends.
- **Development over sections:** motif variation, pattern rotation and layer cycling at section rate so repetition
  does not become static (the novelty side of the repetition/novelty balance).
- **State memory:** pickup on faders and per-section snapshots so returning to a section (rondo-like refrain, second
  drop) restores its texture.

### 10.4 Summary matrix

| Dimension | Continuous | Discrete | Time-scale logic |
|---|---|---|---|
| Timbre / brightness | ✔ primary | preset choice | filter ramps in build-ups |
| Space | ✔ primary | – | delay throws on phrase ends |
| Level / density | ✔ fader, probability | mute | additive/subtractive layering per section |
| Rhythm | swing, probability | ✔ pattern variant | fills before phrase boundary; diminution in builds |
| Melody | – | ✔ motif / octave | development across sections |
| Harmony | – (avoid continuous pitch) | ✔ mode, chord set | ✔ harmonic rhythm, cadence at phrase end |
| Texture / roles | – | ✔ layer on/off | ✔ foreground rotation |
| Form | – | ✔ section trigger | ✔ quantised to 8/16/32 bars |
| Tension | ✔ macro | break trigger | ✔ build → drop envelopes |

## References

1. Lerdahl, F. & Jackendoff, R. (1983). *A Generative Theory of Tonal Music*. MIT Press. Overview:
   https://en.wikipedia.org/wiki/Generative_theory_of_tonal_music ; review by C. Deliège (1983), *Canadian University
   Music Review*: https://erudit.org/en/revue/cumr/1983/v/n4/1013901ar.pdf
2. Schenkerian analysis and structural levels: https://en.wikipedia.org/wiki/Schenkerian_analysis ;
   https://en.wikipedia.org/wiki/Structural_level ; Cadwallader & Gagné, *Analysis of Tonal Music*, ch. 6:
   https://music.arts.uci.edu/abauer/7.1/readings/Analysis_Tonal_Music_Ch_6.pdf
3. Butler, M. J. (2006). *Unlocking the Groove: Rhythm, Meter, and Musical Design in Electronic Dance Music*. Indiana
   University Press. https://search.worldcat.org/title/61162077 ; review (Journal of the Society for American Music):
   https://cambridge.org/core/journals/journal-of-the-society-for-american-music/article/unlocking-the-groove-rhythm-meter-and-musical-design-in-electronic-dance-music-by-mark-butler-bloomington-indiana-university-press-2006/035EDDB1BACAEADA710D05F8FFA8C499
4. Butler, M. J. (2001). "Turning the Beat Around: Reinterpretation, Metrical Dissonance, and Asymmetry in Electronic
   Dance Music." *Music Theory Online* 7.6. https://mtosmt.org/issues/mto.01.7.6/mto.01.7.6.butler.php
5. Gotham, M. et al. *Open Music Theory*, Form (sentence, period, binary, ternary, rondo, sonata):
   https://viva.pressbooks.pub/openmusictheory/part/form/ ;
   https://human.libretexts.org/Bookshelves/Music/Music_Theory/Open_Music_Theory_2e_(Gotham_et_al.)/03%3A_Form
6. Moore, A. F. (2012). *Song Means*, functional layers, as summarised in *Open Music Theory*, "Texture in Pop Music":
   https://viva.pressbooks.pub/openmusictheory/chapter/texture-in-pop-music/
7. Lavengood, M. (2020). "The Cultural Significance of Timbre Analysis: A Case Study in 1980s Pop Music, Texture, and
   Narrative." *Music Theory Online* 26.3. https://mtosmt.org/ojs/index.php/mto/article/view/515/79
8. Microtiming and groove: Kilchenmann & Senn (2015), *Frontiers in Psychology*:
   https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2015.01232/full ; Senn et al. (2016):
   https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2016.01487/pdf ; microtiming and swing in jazz
   (2022, *Communications Physics*): https://www.nature.com/articles/s42005-022-00995-z ; Keil's participatory
   discrepancies and expert body movement: https://pmc.ncbi.nlm.nih.gov/articles/PMC4542135
9. Witek, M. A. G. et al. (2014). "Syncopation, Body-Movement and Pleasure in Groove Music." *PLoS ONE* 9(4): e94446.
   https://ideas.repec.org/a/plo/pone00/0094446.html ;
   https://research.birmingham.ac.uk/en/publications/syncopation-body-movement-and-pleasure-in-groove-music/
10. Forte, A. (1973). *The Structure of Atonal Music*. Set classes, prime form, interval vector:
    https://en.wikipedia.org/wiki/List_of_set_classes ;
    https://viva.pressbooks.pub/openmusictheory/chapter/set-class-and-prime-form/
11. Grisey, *Partiels* (1975): https://en.wikipedia.org/wiki/Partiels ; Hasegawa, R. (2009). "Gérard Grisey and the
    'Nature' of Harmony": https://hasegawa.research.mcgill.ca/pdf/Hasegawa-Grisey_and_the_Nature_of_Harmony_2009.pdf
12. Spectral music overview: https://en.wikipedia.com/wiki/Spectralism ; Murail, "Target Practice":
    https://music.arts.uci.edu/abauer/5.4/readings/Murail_Target_Practice.pdf
13. Tymoczko, D. (2011). *A Geometry of Music*. Oxford UP. Summary: https://physicstoday.aip.org/news/good-music-unfolds-in-small-steps ;
    https://paw.princeton.edu/article/grand-unified-theory-music
14. EDM arrangement conventions (practitioner sources, not research): EDMProd Beatport analysis
    https://www.edmprod.com/beatport-analysis/ ; Cymatics https://cymatics.fm/blogs/production/edm-song-structure ;
    MusicRadar https://www.musicradar.com/how-to/3-successful-pop-and-edm-track-arrangement-structures-explained
15. Drop (music): https://www.wikipedia.com/wiki/Pop-drop
16. Solberg, R. T. & Dibben, N. (2019). "Peak Experiences with Electronic Dance Music: Subjective Experiences,
    Physiological Responses, and Musical Characteristics of the Break Routine." *Music Perception*.
    https://eprints.whiterose.ac.uk/id/eprint/145911/ ; EDM break routines and grouping:
    https://vbn.aau.dk/en/publications/edm-break-routines-grouping-percept-and-action-tendency/
17. Huron, D. (2006). *Sweet Anticipation: Music and the Psychology of Expectation*. MIT Press.
    https://mitpressbookstore.mit.edu/book/9780262582780 ; Meyer, L. B. (1956). *Emotion and Meaning in Music*.
18. Tagg, P. Musematic analysis and interobjective comparison: https://www.wikipedia.org/wiki/Philip_Tagg ;
    "Taking 'fun' seriously: Philip Tagg's musematic method": https://seer.ufu.br/index.php/artcultura/article/view/75975 ;
    Tagg, P. (2013). *Music's Meanings*. Mass Media Music Scholars' Press.
