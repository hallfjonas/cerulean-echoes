# Macros

A macro is a move of the whole track on one press: a drop, a build-up, a breakdown, a slow fade. It is a short
recipe of timed steps: Fades and LFOs ([bindings](bindings.md)), mutes, Break, pattern presses, a reset. Every button
of a bank is a different kind of move. Length and intensity give the variants.

Macros run in SuperCollider on the bar clock (`sc/lib/macros.scd`), so they land on the bar, need no screen and play
in an offline render too. A hand on a control still wins: it takes that control back, and the rest of the macro goes
on.

## Play them on the LC (stem tracks)

1. In Play, press **Page ▲**. The column buttons switch from Pattern to **macro bank 1**: the screen says "macros 1",
   and every button lights in the colour of its intent. The player's Live view shows the bank too. **Page ▼** (or Page ▲ again, it wraps round) goes back to Pattern.
2. **Press a button.** Its macro starts at the next bar; Build-up, Breakdown and Pattern cycle wait for the next
   4-bar phrase, so they end on a phrase line too. The button flashes while it waits; while it
   runs, its colour travels from start to end. The screen names it.
3. **Press it again** to stop it. Its Fades and LFOs end. A macro that returns (Build-up, Filter dive, Echo throw,
   Breakdown) puts the controls it moved back where they were.
4. Most macros end by themselves. **Wander** and **Pulse** run until you press them again.

In a bank, **Track ◀ ▶** still switch Mode 1 / 2, and **Shift + button 1 / 2** of columns 1-7 still arm a swap or
edit a column. Held Solo/Arm and Mute/Select act on the column buttons only in the Pattern layer. A hand-written
track has no banks: there Page ▲ / ▼ switch the mode, as before.

## Bank 1

| | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
|---|---|---|---|---|---|---|---|---|
| Top: big moves | Build-up | Drop | Breakdown | Kick out | Filter dive | Echo throw | Strip-down | Reset |
| Bottom: slow / running | Fade in | Fade out | Entrance | Pattern cycle | Wander | Swell | Pulse | Tension rise |

| Macro | Length | What it does |
|---|---|---|
| Build-up | 8, on the phrase | Thin, Tension and every Brightness rise; all snap back on the one |
| Drop | 2 | Break: the beat goes out for a bar and lands back on the one |
| Breakdown | 8, on the phrase | Drums and kick out, Space up above the low end; Fog comes in and opens again; everything back at the end |
| Kick out | 4 | Only the kick leaves, and comes back at the end |
| Filter dive | 2 + 2 | Fog dives in and every Brightness goes down, then all opens up again |
| Echo throw | 1 | Space thrown up for a bar on every stem but the low end, cut on the one |
| Strip-down | 4 | The stems leave one by one, texture first, kick last |
| Reset | 1 | Every knob to its default, mutes, solos and Break off, bindings and macros released |
| Fade in / Fade out | 8 | The master fades in (to 0.8) or out, in even steps of loudness |
| Entrance | 4 | Muted stems come in one by one, kick first |
| Pattern cycle | 16, on the phrase | Every pattern button but the chords' steps on every 4 bars |
| Wander | open | Brightness and Space drift gently around where they are (seeded: the same every play) |
| Swell | 8 | Space swells up and back down; the low end stays dry |
| Pulse | open | The levels above the low end jump on every beat, like a gate; kick and bass stay steady |
| Tension rise | 16 | Tension climbs slowly and stays |

Colours by intent, what the move does to the energy:

| Intent | Colour | Macros |
|---|---|---|
| up | amber → red | Build-up, Tension rise, Fade in, Entrance |
| hit | red → white | Drop |
| down | blue → deep blue | Breakdown, Kick out, Strip-down, Fade out |
| colour | violet → magenta | Filter dive, Echo throw, Wander, Swell, Pulse |
| pattern | green | Pattern cycle |
| reset | white | Reset |

A button shows its start colour. While its macro waits for the bar it flashes; while it runs, its colour travels from
start to end, so you see how far along it is (a Build-up turns red as it nears the drop). An open macro (Wander,
Pulse) breathes in its start colour instead.

## In the player

The Live view follows the LC: while an LC is on a macro bank, that mode's panel says "macros 1" and its buttons show
the bank's macros in their colours, filled while they run. A click starts or stops a macro, like the button on the LC.

## Length and intensity

A start can take a **length** (bars) and an **intensity** (0..1). Every time in the macro scales with the length (an
LFO's speed does not). Intensity scales how far it moves: a Fade goes that part of the way from where the control is
to its target, an LFO swings that much of its depth. From the LC a macro starts at its own length and full
intensity; the knobs for both come with the next epic.

## Targets by role

A step names stems by role, so one macro works in every track:

- a slot: `1:3`; every stem: `all`
- a role: `kick`, `sub`, `bass`, `perc`, `hats`, `clap`, `keys`, `chords`, `pad`, `lead`, `texture`, `fx`
- a role group: `low` (kick, sub, bass), `drums` (perc, hats, clap), `harmony` (keys, chords, pad), `lead`, `texture`
  (texture, fx)

A binding's target is the word and a row: `drums k1`, `all level`, `pad k2`. Column 8's `fog`, `thin`, `tension`,
`master` work as in a binding; on a track without a master fader (masterless, such as 018) `master` means every
column's Level. A role the track does not have is skipped.

## The file

One macro per file, `sc/macros/<name>.macro` (JSON). `sc/macros/banks.json` lists the banks: up to 16 names each, top
row first. The engine reads them again on every load, so an edit plays at the next load.

| Field | Value |
|---|---|
| `name` | what the screen shows (1-14 characters) |
| `intent` | `up`, `hit`, `down`, `colour`, `pattern`, `reset`: what it does to the energy (the colour) |
| `length` | bars, at intensity 1; the steps' `at` count in this length |
| `steps` | the steps, below |
| `end` | `stay` (default), `return` (Fades go back where they started, over `returnOver` bars; 0 = on the bar) or `chain` (then `chain`: a macro started when this one ends) |
| `open` | `true`: runs until stopped |
| `quantize` | the grid it starts on, in bars (default 1: the next bar) |
| `about` | one line for people |

A step has `at` (bars from the start, default 0), optional `every` (repeat every N bars until the macro ends) and one
of:

| Step | Value |
|---|---|
| `bind` | a binding ([bindings](bindings.md)) whose target may name stems by role |
| `mute`, `unmute`, `solo`, `unsolo` | a slot or role: set, not toggled (a muted stem stays muted) |
| `break` | `on` / `off` |
| `chapter` | `next` |
| `press` | `<slots> b1` or `<slots> b2`: the pattern button or button 2 of those stems |
| `enter`, `leave` | `one`: the next muted stem comes in, or the next playing one goes out |
| `reset` | `all` |
| `release` | a target or `all`: bindings that are not the macro's own end |
| `macro` | another macro's name: it starts |

Presses, mutes and Break act at the bar a step names, like a hand's press just before that bar line.

```json
{ "name": "Kick out", "intent": "down", "length": 4,
  "steps": [{ "at": 0, "mute": "kick" }, { "at": 4, "unmute": "kick" }] }
```

Check the library with `npm run check-macros` (in `tools/`).

## In a script or a take

- **Auto-perform**: `{ "bar": 8, "macro": "drop", "length": 2, "intensity": 0.5 }` starts a macro at the next bar
  (length and intensity optional); `{ "bar": 16, "stop": "wander" }` stops one (`"all"`: every one). See
  [auto-perform](auto-perform.md). A script started from a later bar drops the macros before it.
- **Takes** keep every macro started or stopped on the LC as these steps; the macro's own mutes and Fades are not
  recorded, so a replay plays the macro again.
- `node trajectory/check-perform.mjs` checks the macro steps.

## How it works

- A macro's bindings do not count against the cap of 8 bindings made by hand; all bindings together stop at 64.
  Wander on a 14-stem track runs 28 LFOs: about 3 ms of language time per 16th (a 16th lasts about 121 ms at 124 BPM).
- Events go to the player's event log as `macro` (start, each step, end).
