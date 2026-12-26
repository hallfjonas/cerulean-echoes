# Pattern feedback

Claude writes six patterns for one sound, you play them on the Launchpad beside the rest of the track, rank them and say
what you think. The next six use what you said. A second mode, Compete, lets the best ones play against each other.
Works on `021-launchpad-awakening` (any instrument whose file has a `"feedback"` block).

## How to use it

You need Claude Code on the same computer, signed in once (`claude` in the Terminal). There is no key to set up; it uses
your own account's quota.

1. Press Play, then **Pattern feedback** in the Live sidebar. It opens on the sound you tapped last.
2. Pick a column and a sound. All six patterns are played by that one sound, so you compare patterns, not sounds.
3. Set Energy, Groove and Mood (0 to 10, 5 is neutral) and write a short instruction if you like.
4. **Generate 6**. The six pads of the column become the six patterns. Nothing that plays changes.
5. Tap a pad: its pattern plays from the next bar (at once if the sound was off). Tap the one that plays: sound off. The
   other columns play on, and so do the column's other sounds.
6. Click the rank boxes, best first. Write a note on a pattern or on the whole group. **Save round**. Starting the next six
   saves too.
7. **Compete** takes six from the better half of your ranked patterns of this sound. Same pads, same ranking.

Closing the drawer gives the pads back; the pattern that plays goes on. Record Arm stores a pattern of a sequenced sound as
one of the pad's own. Patterns of the other bass and melody sounds cannot be stored on a pad yet, but they stay in the history.

| Column | Sounds |
| --- | --- |
| low | kick, ghost, sub |
| tops | closed hat, open hat, shaker, low perc, mid perc |
| bass | all six |
| melody | all six |
| harmony | saw stab, acid stab |

Not included: the clap, strings, pump pads and pump sub, events and atmosphere.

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
- `K = max(48, 200 / (rounds played + 1))`: new patterns move fast, settled ones slowly

So beating strong patterns brings more points than beating weak ones, and losing to a weak one costs more. In a first round
of six the winner goes to 1100 and the last to 900.

- A pattern you leave unranked counts as below every ranked one. Two unranked ones are not compared.
- Notes never change a score; they only go to Claude.
- Saving a round again replaces its old ranking.
- Generated rounds only compare new patterns with each other, so 1100 from a weak round is not yet as good as 1100 from a
  strong one. Compete is what makes the scores comparable.

Compete draws from the top half (at least 12 patterns, or all). A higher score makes a pattern likelier
(`exp((score - best) / 200)`), x 2 if it was compared only once, x 0.3 if it was in the last round, x 0.5 for each pattern
already drawn that it has met before. It needs six ranked patterns. The sliders have no effect there.

## Where it is kept

`~/Documents/cerulean-echoes/pattern-feedback/<track>.jsonl`, outside the repo and shared by every copy of the player. Lines are
only ever added: a round (settings, instruction, the six patterns) or a rating (order, notes). Scores are computed from it
each time, so the formula can change later without losing anything. Delete the file to start over.

## Know this

- Soft hits of a bass pattern leave first when Complexity goes below the middle; at 50 % and above all of it plays. Melody and
  harmony patterns play as written at any Complexity.
- Blips and lead blips answer in every second bar only.
- Settings by environment: `CE_CLAUDE_BIN`, `CE_CLAUDE_MODEL` (default `claude-opus-5-6`), `CE_FEEDBACK_DIR`.

## For another instrument

Add `"feedback": { "<slot>": { … } }` to the `.instrument` file: `form` (how the stem reads its lines: `rows` for a sequenced
sound, else as in `tools/trajectory/pattern-feedback-core.mjs`), `role` (what the sound does, for Claude), and the rules `steps` (16 or 32),
`notes` (allowed scale degrees), `must`, `avoid` (steps of a bar) and `max` hits.

## Code

`tools/trajectory/pattern-feedback-core.mjs` (rules, scores, draw, prompt), `pattern-feedback.mjs` (routes, history, Claude),
`pattern-feedback-ui.mjs` (drawer), `sc/lib/feedback.scd` (pads).

Related: [Controllers](controllers.md), [Player](player.md)
