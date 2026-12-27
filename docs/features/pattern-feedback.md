# Pattern feedback

Claude writes six stems (a new sound and its pattern each) or six patterns for one sound you pick, you play them on the Launchpad beside the rest of the track, rank them and say
what you think. The next six use what you said. A second mode, Compete, lets the best ones play against each other.
Works on `021-launchpad-awakening` and the tracks made from it, `022-…` (any instrument whose file has a `"feedback"` block).

## How to use it

You need Claude Code on the same computer, signed in once (`claude` in the Terminal). There is no key to set up; it uses
your own account's quota.

1. Press Play, then **Pattern feedback** in the Live sidebar. It opens on the sound you tapped last.
2. Pick a column and a sound. **New sounds**, the first choice on tops, bass, melody and harmony, gives every pad a sound of its own.
   With one of the column's own sounds, that sound plays all six, so you compare patterns only.
3. Set Energy, Groove and Mood (0 to 10, 5 is neutral) and write a short instruction if you like.
4. **Generate 6**. When Claude is done, every pad of the column goes off and the six pads become the six patterns. The
   other columns play on.
5. Tap a pad: its pattern plays from the next bar (at once if the sound was off). Tap the one that plays: sound off.
6. **Together** instead of **One at a time**: a tap adds a pattern to those that play, or takes it out. **Play all** starts all
   six. One sound plays one note at a time, so where several patterns hit the same step, the loudest one plays.
7. Two or more play: **Goes together** or **Clashes** keeps that group. It is independent of the ranking.
8. Click the rank boxes, best first. **=** gives a tie with the last rank. **+** and **−** move a ranked one, first into a
   tie with its neighbour, then past it. Write a note on a pattern or on the whole group. **Save round**. Starting the next six
   saves too. After saving, each card shows its new score and what this round changed (+38, −12).
9. Changed your mind later? **Scores** at the bottom lists every ranked pattern of the sound; + and − move one a place up or down.
10. **Compete** takes six from the better half of your ranked patterns of this sound. Same pads, same ranking.

### New ones on some pads only

While the drawer is open on Pad, **Shift + click** a pad on the screen (Shift on the computer keyboard), or hold Shift (Session) on the Launchpad and tap it: the
pad is marked and pulses white. The buttons above Generate show the same marks. **Generate 2 of 6** then replaces only the marked
pads, with your sliders and instruction as always. The others stay as they are and play on; Claude is told what they are.

- **Ranking**: all pads of the column are in the round, so there are always the same number to compare. A new stem that stayed
  keeps its score from round to round. The column's own sounds can be ranked too: each has one entry and one score. Scores
  belong to this column of this track.
- The marks stay after Generate, so pressing it again replaces the same pads once more. **Clear marks** goes back to all pads.
- **Several columns**: mark pads on tops, bass, melody and harmony together; Generate makes all of them with the same sliders and
  instruction. Claude gets one request per column, all at the same time, so it costs one round per column. Claude is told which other
  columns change, but not what is written for them. If one request fails, the other columns still get theirs.
- Each column keeps its own round and ranking. The buttons above the cards (tops, bass …) switch between the columns that have
  a round on the pads. Every column's round stays there until the drawer closes or that column gets a new one.
- With one of the column's own sounds (six patterns of it) this works once six patterns are on the pads.
- **Compete** does the same with stems you ranked before: **Draw 2 of 6** puts two of the better half on the marked pads, never one that is
  on the pads already. It asks nobody and costs nothing.
- Compete and drawn columns never use the column's own sounds from such a round.

**Pad / Column** switches between single stems and whole columns.

## Whole columns

**Draw column** puts one stem you have heard on every pad of the column and plays all of them: new sounds, and patterns of the
column's own sounds on their own pads. Never the same stem or sound twice. It asks nobody and costs nothing. The column needs twice
as many heard stems as it has pads: 12 for tops, bass and melody, 8 for harmony, 6 for low (kick, ghost, sub).

- **Swap** changes one pad from the next bar, the others play on. With an empty field the scores choose, at random but the better
  ones likelier; what you already refused beside the same stems does not come back. With words, Claude picks one of the 12
  likeliest stems or writes a new one, which joins the column's stems.
- **Back** takes the last swap back. **Keep column** saves the column; **Kept columns** lists them with their scores.
- A swap alone changes no score. Keep says the column is better than each version you swapped away, Back says the one before was
  better. "Goes together" and "Clashes" work on any pads that play.
- Whole columns cannot compete yet.

A column's score is 1000 + the sum of three parts, in the points of the stems' scores:

- what each stem adds in company. It starts at a quarter of what its own score is above or below 1000, because great alone is not
  great in company. The stem's own score never changes here.
- how well each pair fits. It starts below 0 when both hit the same steps in the same register (masking, at most 25 points). How much
  masking costs is learned too.
- what only this exact column explains.

After every verdict the player looks for the values that explain all verdicts while straying as little as possible from where they
start (a maximum of likelihood minus squared distance; usual distances 30 per stem, 15 per pair, 40 per column). So a verdict on one
column also says something about every column that shares stems with it. A draw goes over the pads six times and picks each stem
given the others with `exp(worth / 10)`: 10 points better is 2.7 times likelier. The numbers come from a simulation, not from
your ears yet.

Closing the drawer gives the pads back; the pattern that plays goes on. Record Arm stores a pattern of a sequenced sound as
one of the pad's own. Patterns of the other bass and melody sounds, and new sounds, cannot be stored on a pad yet, but they stay in the history.

| Column | Sounds |
| --- | --- |
| low | kick, ghost, sub |
| tops | closed hat, open hat, shaker, low perc, mid perc |
| bass | all six |
| melody | all six |
| harmony | saw stab, acid stab |

Not included: the clap, strings, pump pads and pump sub, events and atmosphere.

## New sounds

Claude does not write code. It sets the knobs of the Sample Designer's machine (`sc/lab/samples/machine.scd`): two oscillators,
filter, envelope, LFO, chorus and drive on bass, melody and harmony; tone, noise, click, envelope, filter and drive on tops. The player
holds every value to a safe range: a bass stays low-pass with one oscillator on the note, tunings are octaves and fifths, the drum
tone stays above the kick.

- Each new sound borrows one pad of the column with its volume, reverb and echo. The pad's own sound comes back when the drawer
  is closed and the new one goes off. Harmony has four such pads, so it gets four stems; low has no new sounds.
- **Mastered.** The louder sound nearly always wins a comparison, and a dull one never shows what it can do. So before a new stem
  gets its pad, SuperCollider plays the whole stem into a file at nine Brightness settings (two to five seconds, faster than real
  time, nobody hears it) and the player listens to it. It takes the Brightness nearest to where the knob starts at which the sound
  is as bright as the column's sounds usually are (`tone`), then sets the level by the loudest moment and the average together, with peaks at
  -3 dB at most. Each stem is measured once; its numbers are in the history. If the file cannot be made, one hit is measured instead.
- **Best knobs for each pad.** Every new stem has knob values of its own: Brightness from the mastering, Space, Echo and Complexity
  from Claude. Press a pad and the column's knobs, on the screen and on every Launch Control, show its values. Turn a knob and
  that pad takes the value; the others move the same share of the way, so they keep their differences. Turn it
  while one pad plays alone and the value is kept for that stem: it comes back in Compete, and Claude is told you set it. Your
  value always wins over a measured or suggested one. When the new sound goes, the column has its own knob values again.
- **Global knobs.** Fog and Tension move the filter too; Thin, volumes, chapter and chords work as usual.
- On harmony each hit plays root, fifth and octave, so no chord turns major.
- New sounds have their own list of scores per column. The history keeps the whole sound with its pattern, so Compete brings
  the same stem back. The machine has no samples and no FM, so it does not reach every kind of sound.

## What Claude is told

Each request is built anew: the sound and its rules, tempo and genre, the steps of what plays beside it, your settings and
instruction, and from the history of this sound the 8 best and 5 worst patterns with their scores and notes, the last 12
rounds with ranking and notes, plus the last 8 notes on other sounds. With a history it is asked for four patterns that follow your
taste and two surprises. Your instruction outranks the settings, the settings outrank the history.

The player checks every answer. The kick keeps its four, ghost, sub and basses stay off the kick, basses play the root
only, and a pattern you already heard is thrown out and asked for once more. "Learning" means a better request each
time; no model is trained.

## How the scores work

Every pattern starts at 1000. Each sound has its own list, so a hat never competes with a bass. A saved ranking counts as
every pair in it at once:

- expected result of A against B: `E = 1 / (1 + 10^((B - A) / 400))`, on the scores before the round
- A's change: `K / (n - 1) x sum over the others of (result - E)`, result 1 = ranked above, 0 = below
- a tie is a draw: result 0.5 for both, so two equal patterns stay equal and a weak one gains on a strong one
- `K = max(48, 200 / (rounds played + 1))`: new patterns move fast, settled ones slowly

So beating strong patterns brings more points than beating weak ones, and losing to a weak one costs more. In a first round
of six the winner goes to 1100 and the last to 900.

- A pattern you leave unranked counts as below every ranked one. Two unranked ones are not compared.
- Notes never change a score; they only go to Claude.
- Saving a round again replaces its old ranking.
- + and − in Scores put a pattern one point above or below the one it passes; later rounds go on from there.
- Generated rounds only compare new patterns with each other, so 1100 from a weak round is not yet as good as 1100 from a
  strong one. Compete is what makes the scores comparable.

Compete draws from the top half (at least 12 patterns, or all). A higher score makes a pattern likelier
(`exp((score - best) / 200)`), x 2 if it was compared only once, x 0.3 if it was in the last round, x 0.5 for each pattern
already drawn that it has met before. It needs six ranked patterns. The sliders have no effect there.

## What it costs

Claude Code reports tokens and a price with every answer. **This round** shows them for the round on the cards. **Cost** at the bottom
of the drawer adds them up for the track: today, this month, in all.

- The dollars are Claude Code's estimate at list price, not a bill. With a Claude subscription, rounds normally come out of
  the plan's usage; with an API key they are charged. Your account page has the real numbers.
- Tokens in include the ones read from Claude's cache, which are cheaper. The price takes that into account.
- A round that failed counts too. If a request ended without a report (it took over 3 minutes and was stopped), the round says "not
  all known". Rounds from before this was built say "not recorded".
- Compete asks nobody and costs nothing. The request grows with the history of a sound up to a limit: the best and worst
  patterns, 12 rounds and 8 notes.

## The data: a graph of patterns

Three kinds of things, all rebuilt from the history file:

- **Pattern** (a node): an id, its sound, its hits, its score and notes. It keeps its id in every column, so everything said about it adds up.
- **Group**: any set of patterns heard together, with "goes together" or "clashes". It is kept whole, because three patterns
  can work although no pair of them says so. The last word on the same set counts.
- **Neighbours** (an edge between two patterns), worked out from the groups: in a group that goes together every pair gets
  one good vote; a clash is shared by its pairs, since one of them may be the reason.
  `fit = (good - clash) / (good + clash + 1)`, from -1 to 1, near 0 while little is known.

A pattern can be great alone and wrong in company, so score and fit stay two numbers. Claude is told the last groups of a
sound or column in both modes.

What is meant to come next, and why this shape carries it:

1. **Columns compete.** Six columns on six pads, one tap plays a whole column. Ranking and ties work as they are; each pair of
   columns is one more verdict for the score above.
2. **Embedding.** The graph only knows pairs that were heard. To guess the others, each pattern becomes a short list of numbers
   (how hard each of the 16 steps is hit, how full, how syncopated, how high): patterns that sound alike get close lists, and
   an unheard pair is judged by the nearest heard pairs. The hits are in every node, so this can be added later without
   asking you anything again. It needs some hundred marked pairs to beat a simple rule, so it is not built yet.

## Knobs

(For new sounds each pad has its own values, see above.) Every pattern follows the knobs of its column and the global ones as the track's own patterns do: Brightness, Space, Echo,
volumes, Thin, Fog, Tension, Chapter and chords act on the sound or on its scale. **Complexity** is part of the pattern: on
bass (starts at 50 %) and melody (starts at 0) Claude says for each hit from which position it plays. Where it did not, the
player adds soft echoes above the start, and on bass takes the softer half out below it. Faint bars on a card are hits that
join above the start. On tops Complexity moves the clap only, and harmony has no Complexity knob, as in the rest of the track.

## Where it is kept

`~/Documents/cerulean-echoes/pattern-feedback/<track>.jsonl`, outside the repo and shared by every copy of the player. Lines are
only ever added: a round (settings, instruction, the patterns; `only`: the pads that got new ones), a rating (ranks, notes), a move (+ or −), a group (which patterns, does it fit), a swap, back or keep of a column, what the mastering heard of a stem (`heard`), the knobs you turned for one (`knobs`), or a cost (tokens by kind, dollars, model, worked or failed). Scores are computed from it
each time, so the formula can change later without losing anything. Delete the file to start over.

## Know this

- Blips and lead blips answer in every second bar only.
- Settings by environment: `CE_CLAUDE_BIN`, `CE_CLAUDE_MODEL` (default `claude-opus-5-6`), `CE_FEEDBACK_DIR`.

## For another instrument

Add `"feedback": { "<slot>": { … } }` to the `.instrument` file: `form` (how the stem reads its lines: `rows` for a sequenced
sound, else as in `tools/trajectory/pattern-feedback-core.mjs`), `role` (what the sound does, for Claude), and the rules `steps` (16 or 32),
`notes` (allowed scale degrees), `register` (Hz where the sound mostly is, an estimate, for masking), `must`, `avoid` (steps of a bar) and `max` hits. For new sounds the key is `"new:<column>"` with `"form": "sound"`, `column`, `setup`
(`synth` or `drum`), `octave`, `chord` (degrees each hit plays), `break` (true: silent in the Break) and `level` (dB of a hit: about 2 dB
below what the column's own sounds reach) and `tone` (Hz from, to: how bright the column's sounds are, the middle of what the ear hears; 021's
come from measuring its own sounds).

## Tracks with generated sounds of their own

A pad can hold a generated sound for good. In the `.instrument` file its variant keeps the `slot` (the sound uses that slot's strip) and gets
the sound's name and `made`: `id` (the stem in the history), `params`, `hits`, `size`, `gain`, `knobs` (where the column's knobs go when you tap it), and
`setup`, `octave`, `chord`, `break`, `level` as in the `"feedback"` block. When a feedback round ends, the pad has this sound again.
`"feedbackTrack": "021-launchpad-awakening"` lets the track go on with that track's history: the pads keep their scores, and what you rank there counts here too.
Its columns with `made` pads have no `"feedback"` entries for the slots, only the `new:` one.

- `022-a-basalt-wire`: bass and melody as they stood on the pads on 2026-12-27; Basalt Reese, Cellar Knock, Reese Drag, Gravel Clav, Muffled Wire and Dull Wire play from the start.
- `022-b-best-of`: the six best scores of bass and of melody on that day, best on top; starts like 021, with low and tops.
- `022-c-suggested`: picked to fit together. Bass: Reese Drag, Jet Undertow, Turbine Low, Hollow Knock and Iron String were marked as going together, Vault
  Knock with three of them. Melody: Gravel Clav, Tarred Wire and Bog Marimba were marked as going together; Long Mallet, Tar Acid and
  Iron Gong add other sounds. Reese Drag, Hollow Knock, Gravel Clav and Tarred Wire play from the start.

## Code

`tools/trajectory/pattern-feedback-core.mjs` (rules, scores, draw, prompt), `pattern-feedback-columns.mjs` (whole columns), `pattern-feedback-sounds.mjs` (new sounds: ranges, what
Claude is told about the machine), `pattern-feedback-master.mjs` (listens to the file: Brightness and level), `pattern-feedback-cost.mjs` (tokens and dollars), `pattern-feedback.mjs` (routes, history, Claude),
`pattern-feedback-ui.mjs` (drawer), `sc/lib/feedback.scd` (pads), `sc/lib/feedback-sounds.scd` (new sounds on the pads, their knobs), `sc/lib/feedback-render.scd` (plays them into the file).

Related: [Controllers](controllers.md), [Player](player.md)
