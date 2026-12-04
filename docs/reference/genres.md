# Genres

One definition per genre. The folder under `tracks/` is the genre's name (`tracks/<genre>/NNN-<name>/`). A track belongs to
the genre whose "must have" list it meets and whose "must not have" list it avoids. Humans and agents use the same test.

Status: **draft for agreement**. A definition is agreed when the people who play and listen to this music have read it in
this PR and accepted it. Until then, the numbers are the ones the existing tracks already use.

## How to read a definition

- **Definition**: one sentence, what the genre is.
- **Tempo**: beats per minute (BPM) the genre plays at. "Bar" means one 4/4 measure.
- **Set arc**: the energy of a set in this genre, start to end. The macro pages ([macros](../features/macros.md)) are the
  same in every genre; the arc says in which order a set turns them.
- **Must have**: features a track in this genre has.
- **Must not have**: features that move a track out of this genre, with the genre it belongs to instead.
- **Tracks here**: the repo tracks in this genre.
- **Listen**: references in [listening-list.md](listening-list.md).

## Ambient

- **Definition**: slow, soft music of pads and drones, with little or no steady beat. Mood: calm, dreamy, spacious.
- **Tempo**: about 60–80 BPM, or no fixed pulse.
- **Must have**: pads or drones that hold for many bars; slow changes of colour; soft, sparse percussion, if any.
- **Must not have**: a kick on every beat (four-on-the-floor). That is ambient house.
- **Tracks here**: 007-ambient ([stem track](../../sc/tracks/007-ambient/)) (D, about 70 BPM, three moods).
- **Listen**: see the Ambient section of [listening-list.md](listening-list.md).

## Ambient House

- **Definition**: house-tempo dance music with the warm, open sound of ambient: melodic, airy, organic percussion.
- **Tempo**: about 115–125 BPM.
- **Must have**: a four-on-the-floor kick (a kick on every beat); warm pads or keys that carry the melody; organic
  percussion (shakers, hats, rims, not hard claps); room for air, so not dense in every bar.
- **Must not have**: a groove driven by a bass line and piano chords (that is house); a dark, hypnotic loop (that is techno).
- **Tracks here**: 010-ambient-house ([stem track](../../sc/tracks/010-ambient-house/), D minor, 120 BPM).
- **Listen**: Harmon, Kiasmos, David August (Ambient House section).

## House

- **Definition**: dance music with a steady four-on-the-floor kick, a groovy bass line and piano chords, dry and bright
  in sound. Mood: happy, jazzy, playful.
- **Tempo**: about 118–128 BPM.
- **Set arc**: low, raising, flat, falling, raising, high, break, drop (or anti-drop), climax, down. The classic
  build-and-release shape: tension rises to a break, the drop releases it.
- **Must have**: four-on-the-floor kick; bass line with groove; house piano chords (also 8-bar progressions); a lighter,
  playful melody on flute-like or bright sounds; a dry sound (little reverb on the drums).
- **Must not have**: long pads and no bass groove (ambient house); a dark, minimal loop at 130+ BPM (techno).
- **Tracks here**: 009-house ([stem track](../../sc/tracks/009-house/), A minor, 124 BPM); 001-groove ([stem track](../../sc/tracks/001-groove/), 80s groove house: disco / boogie and
  rave colours, D dorian, 124 BPM); 018-acid-tech-house ([stem track](../../sc/tracks/018-acid-tech-house/), acid tech
  house: funky bass, synth keys, shakers, F minor, 129 BPM).
- **Listen**: Sarah Wild, Fusion 2025 (the main reference for 009, with its tracklist).

## Techno

- **Definition**: fast, hypnotic dance music built on a driving kick and a repeating loop, with dark, minimal sound.
- **Tempo**: about 130–145 BPM.
- **Set arc**: as groove techno.
- **Must have**: driving kick on every beat; a loop that repeats and changes slowly; dark percussion and synth textures;
  few melodic notes, the loop carries the track.
- **Must not have**: a groove that rolls and swings with warm keys (groove techno); bright piano chords and a playful
  melody (house); soft pads with no hard kick (ambient).
- **Listen**: Yanamaste, Marie Montexier (Techno section).

## Groove Techno

- **Definition**: techno that moves the body rather than hits it. Smooth, bouncy and warm, with a raving lift: a steady
  kick, a fast groovy hat and wooden rhythm instruments that bounce, a stab as the theme, and an answer that drifts off.
  Mood: cool, curious, peaceful, raving.
- **Tempo**: about 130–140 BPM (to agree; 008 is 140).
- **Set arc**: high, groove, fun, break, confused, groove, mysterious, high, groove, ease, fun, high groove, drop. The
  energy starts high and stays there: the set moves by mood, not by build-ups, and the one drop is the end.
- **Scoring**: each stem below is scored 0–100% against its line. Reference: 008-groove-techno ([stem track](../../sc/tracks/008-groove-techno/)),
  scored at 50% overall.

### Stems

- **Kick, rumble, sub**: a steady four-on-the-floor kick with a soft, round attack and a sub that fills the body, not the
  ear. Motion is smooth. Must not be hard, in-your-face or dark (the duffi-techno kick). Reference: 90%.
- **Bass**: a short, sparse bass figure in the same register and position as Mode 2 (the bass that the player moves with),
  with a slightly nicer sound. Played less often: a seasoning, not a constant line. Reference: 30%.
- **Clap / wooden rhythm**: no clap. A fast, warm, wooden rhythm (wood blocks, rims, marimba-like pulses) that bounces
  and sounds cool and raving. Must be clearly separable from the hats in rhythm and stereo position. Reference: 0%.
- **Hats**: two layers. A fast, groovy closed hat and an open hat, each in its own rhythm and position. Never both
  overwhelming at once. Reference: 50% (the rhythm is good; the open hat and the groovy fast hat are missing).
- **Percussion**: a syncopated percussion pattern that drives the groove. The pattern is right. The sound that lands on
  every third step (the `~ ~ x ~` hit) does not sound good and must change. Reference: 90%.
- **Pads and strings**: warm, slow, consolidated into one pad and one strings layer. They come in with the density (the
  more the track builds, the more they enter), not from the start. Reference: nice as they are, to consolidate.
- **Stab**: the main instrument and the theme of the track. The stab decides what comes in, what stays and what varies.
  It vanishes and surprises, so the listener remembers it. Must be playable live with knobs. Reference: 100%, needs live
  performance attention.
- **Answer**: enters where the stab leaves. Curious and peaceful: it makes you stretch and come back, then drifts off.
  Reference: 100%.
- **Accent percussion**: short, random, high-pitched one-shots that support the groove but run in a much slower period
  than the groove. They surprise now and then and barely repeat (think Yanamaste). Reference: 10%, a full remake.
- **FX**: risers, sweeps and tails at the points of change. The concept is good; the current sounds are poor. Needs a
  good cue in the track. Reference: 50%.

- **Must not have**: a bare, minimal loop with no harmonic colour (techno); a playful house piano or flute-like melody over
  a bass groove (house); a dark, heavy kick as the main drive.
- **Tracks here**: 008-groove-techno ([stem track](../../sc/tracks/008-groove-techno/), F, 140 BPM).
- **Listen**: add references here when agreed (the Groove Techno section of [listening-list.md](listening-list.md) is
  still empty).

## EDM

- **Definition**: festival electronic dance music: big builds, a drop, bright lead sounds and a high, uplifting energy.
- **Tempo**: about 120–130 BPM (to agree).
- **Must have**: a build (rising tension, sweeps, fills) that resolves in a drop; a loud, bright lead; a four-on-the-floor
  or sidechain-style pumping rhythm; a played melody from a Guitar Pro source, as written.
- **Must not have**: a slow, soft feel without a drop (ambient house); no lead and no build (house or techno).
- **Tracks here**: 012-edm-snippet none any more (deleted 2026-11-20; git history keeps it).

## Classical

- **Definition**: a notated, composed piece played as written, with acoustic-sounding voices and no electronic dance beat.
- **Tempo**: as written in the score (the track follows the tempo map of the Guitar Pro file).
- **Must have**: a composed score as source (Guitar Pro MIDI); melodic lines and harmony that follow the score; no
  four-on-the-floor kick.
- **Must not have**: a dance groove or an electronic beat driving the piece (any dance genre).
- **Tracks here**: 013-hope-for-niklas none any more (deleted 2026-11-20; git history keeps it).

## Rock

- **Definition**: band music with guitars, bass and drums: overdriven guitars, a steady beat, a clear song form.
- **Tempo**: about 100–115 BPM for slow rock.
- **Must have**: distorted or overdriven guitar; a bass line in half notes or riffs; a live-band drum kit (kick, snare,
  hats, crash, toms); a song form with verse, chorus and a final section.
- **Must not have**: a four-on-the-floor kick as the main pulse (house, techno, EDM); no guitar or bass voice.
- **Tracks here**: 015-slow-rock none any more (deleted 2026-11-20; git history keeps it).

## Not genres

- Sets (several tracks played in one piece) take the genre of their tracks; they have no genre of their own. The old
  Strudel set 011 and the historic tracks 000–006 were removed with sc-migration 010 (git history).

## Choosing between neighbours

Check in this order and stop at the first match:

1. Classical: the source is a composed score and there is no dance beat.
2. Rock: guitars and a live drum kit drive the piece, no four-on-the-floor kick.
3. Groove techno: smooth steady kick, fast groovy hats and wooden rhythm, a stab as theme, 130–140 BPM.
4. Techno: a driving kick, a repeating dark loop, 130 BPM or more, with no warm harmonic colour.
5. EDM: a build that resolves in a drop, with bright leads.
6. House: four-on-the-floor kick, bass groove, piano chords, 118–128 BPM.
7. Ambient house: four-on-the-floor kick, warm pads and air, 115–125 BPM, sparse melody.
8. Ambient: no steady kick, slow pulse or none, pads and drones.

If a track fits two genres, name the one that matches the first rule above and say what it borrows from the other in its
`feedback.md`.

## To agree (open questions for the readers of this PR)

- Tempo ranges: are 118–128 for house and 115–125 for ambient house the right bands, or should they overlap less?
- EDM tempo: 120–130, or 128–140?
- Groove techno tempo: 130–140, or wider up to 145 (techno's range)?
- Groove techno stem targets: are the reference percentages (kick 90%, clap replaced, hats 50%, stab 100%) the right starting
  scores, and is the clap-to-wooden-rhythm swap the agreed direction?
- Does groove techno need a listening reference of its own? The Groove Techno section of the listening list is empty.
- Does rock need a separate "heavy" or "ballad" label, or is slow rock enough?
- Is "ambient house" one word or two in the folder names (`ambient-house` stays unless agreed otherwise)?

## Changing a definition

A change to a definition goes through a PR to this file. Tracks are not moved between genres in the same PR; a move is a
separate PR with the track's new folder.
