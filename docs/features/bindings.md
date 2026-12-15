# Bindings

A binding latches a signal onto one control, so the control moves without a hand on it. There are two kinds:

- **Fade**: the control goes to a value over a few bars, then stays there. A filter that opens over 16 bars.
- **LFO**: the control swings around where it is. A pulse on a column's Level, a slow drift on Space.

Bindings run in SuperCollider on the bar clock (`sc/lib/bindings.scd`), so they stay in time with the patterns, need
no screen and play in an offline render too. A hand on the control always wins.

## Make one on the LC

The binding page is on stem tracks. It shows every running binding and lets you make a new one.

1. Press the **small button** next to Solo/Arm to open the page. The screen says "touch a control".
2. **Touch a control**: turn a knob (on any page the column shows) or move a fader of columns 1-7. Column 8's knobs
   and fader (Fog, Thin, Tension, Master) also work while nothing is chosen yet. Touching a control only picks it;
   its value does not change. The screen names it.
3. **Track ◀ ▶** pick the kind: Fade or LFO.
4. **Column 8's three knobs** set the kind's settings, shown on screen line 3:
   - Fade: where it goes (0-127), how many bars (1-32), the curve (lin, ease-in, ease-out, exp)
   - LFO: the shape (sine, drift, steps), how far it swings (depth), how slow (rate, a quarter bar to 16 bars)
5. **Column 8's top button** (pulsing green) confirms. The binding starts at the next bar. The **bottom button**
   (pulsing red) cancels.
6. **Page ▲ ▼** step through every running binding: the ones you made, the track's standing ones and the ones a macro
   started. Line 2 of the screen gives its place and its control (`2/5 fog`), line 3 where it came from (`hand`,
   `track` or the macro's name) and its kind (`sine`, `ramp`). The control it moves pulses yellow: a knob's LED, or a
   fader's top button. **Mute/Select** releases the one shown; a released Fade stays where it is.
7. The small button again closes the page.

What you see while bindings run:

- A Fade turns the knob on every LC. A fader cannot move by itself: after a Fade, the fader picks the value up again
  when you meet it (pickup; Settings → Controllers → Faders can make it jump instead, [controllers](controllers.md)).
- A knob under an LFO shows its base value (where the hand left it), but its LED follows the swinging value, once
  per 16th: a slow LFO breathes slowly, a fast one flickers. A fader under an LFO pulses its top button.

## Hands win

- Move a control that a Fade is moving: the Fade stops there, and you have the control. This also works for a fader
  that has not picked up yet: touching it ends the Fade.
- Move a control that an LFO swings: you move the base, and the swing goes on around the new value.
- A second Fade on the same control replaces the first. LFOs on one control add up.
- At most 8 bindings made by hand, a script or a track run at once. A ninth is refused, with the reason on the
  screen. A [macro](macros.md)'s own bindings do not count; all together stop at 64.

## In a file or a script

A binding is a small JSON object:

| Field | For | Value |
|---|---|---|
| `target` | all | `"1:3 k1"` (column 3's knob 1, Mode 1), `"1:3 level"` (its fader), `"1:3 p2 k1"` (a page knob), `"fog"`, `"thin"`, `"tension"`, `"master"`, or `"cc 21"` |
| `source` | all | `ramp`, `sine`, `drift` (smoothed random), `steps` (random per step), `duck` (down on every cycle's start, curving back up: a sidechain), `gate` (down for every cycle's second half: a chop) |
| `mode` | all | `write` (ramp only, the default for ramp: the control moves) or `add` (on top of the base, the default for the others) |
| `to` | ramp | write: 0..1, `"+0.2"` / `"-0.2"` (from where it is), or `"default"` (the knob's default); add: -1..1, a swell on top |
| `over` | ramp | bars, or beats as `"3b"` |
| `curve` | ramp | `lin` (default), `ease-in`, `ease-out`, `exp`, `hold` (jumps at the end) |
| `depth` | sine, drift, steps, duck, gate | 0..1, how far it swings either way (a fraction of the control's range) |
| `rate` | sine, drift, steps, duck, gate | bars (or `"3b"`): one sine cycle, the time to a new drift value, one step |
| `phase` | sine, duck, gate | 0..1 |
| `seed` | drift, steps | a number; the same seed and start bar give the same values in every play and render |
| `until` | all | bars, `"release"` (until released) or `"never"` (not released by "release all"); a write ramp ends at its `over` |
| `quantize` | all | the grid it starts on, in bars (default 1: the next bar; 4: the next 4-bar phrase) |

```json
{ "target": "1:3 k1", "source": "ramp", "to": 0.8, "over": 8, "curve": "ease-in" }
{ "target": "fog", "source": "drift", "depth": 0.15, "rate": 2, "seed": 7 }
```

- **Standing bindings**: a stem track's `.track` file (or a hand-written track's Event) may list them under
  `bindings`. They start with the track at bar 0.
- **Auto-perform**: `{ "bar": 8, "bind": { … } }` starts one at the next bar. `{ "bar": 16, "release": "fog" }` ends
  the bindings on a target (`"all"`: every one). See [auto-perform](auto-perform.md).
- **Takes** keep every binding started or released on the LC as these steps, so a replay plays them again.
- `npm run check-stems` checks a track's `bindings`, and `node trajectory/check-perform.mjs` checks the bind steps.

## How it works (decisions)

- **Base and effective value.** Each control has a base value (where the hand, the default or a Fade left it) and an
  effective value (what plays). They differ only while an LFO runs. The synths, the strips and the notes read the
  effective value. The knob, its feedback and the screen show the base.
- **The signal (Q10)** is computed on the language side, 4 times per 16th, time-stamped with the notes, and smoothed by
  the control buses' own lag. Measured with 8 LFOs on a 14-stem track (009-house-2): about 0.6 ms per 16th, while a
  16th lasts about 121 ms at 124 BPM. A server-side signal is not needed for speed. It would also miss the controls
  that act through the language (a stem's knob code). The smoothness on a filter still needs a listen on the device.
- **Faders after a Fade (Q6)**: the value stays where the Fade ended, and the fader picks it up again.
- **A modulated control on the LC (Q11, engine side)**: the knob shows the base, and its LED follows the swinging value.
- **Cap (Q12)**: 8 running bindings.
- **Standing bindings (Q13)**: in this version, in track files.

## Debug log

Bindings write to the player's event log (`tools/trajectory/README.md`, Event log) as `src: sc` events with `text` and
`k` (the bar clock's 16th, `-1` before the first note); read them with `curl -s 'localhost:8766/log?kind=bind,bindwrite,bindhand'`.

| kind | when |
|---|---|
| `bind` | a binding starts, begins, is taken back by a hand, is released, or ends |
| `bindwrite` | every value a Fade writes (once per 16th) |
| `bindhand` | a control with a running binding is moved by anything but that binding (a hand, a script) |
