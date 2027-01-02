# BPM crackle, measured (PR #212)

Turning 019's BPM knob crackled: every whole-BPM step sends a new echo time to every orbit echo, and the echo
(`ce_delay`, `sc/lib/mixer.scd`) jumped audibly. PR #212 changes only `ce_delay`. This note measures main against
#212 with a click counter, on renders made in CI (no local SuperCollider).

## Result

Run [50465128033](https://github.com/hallfjonas/cerulean-echoes/actions/runs/50465128033), artifact `crackle-wavs`
(8 WAVs, 16-bit, 45 s each, plus `scan.json`). "#212" = main with #212's branch merged in on the runner, so the only
difference is `sc/lib/mixer.scd` (#212's branch alone is many commits behind main; compared as it is, 019 was 3 dB
quieter for reasons that have nothing to do with the echo). Clicks are counted where the knob moves (6-7.5, 10-11.6,
14-23 and 26-33 s: each move plus a second of echo), at two floors (the quietest level a click must reach).

**Clean case: the echo alone on a 110 Hz sine** (a clean echo of a sine has no high end, so anything there is a click)

| render | loudest click | clicks ≥ -90 dBFS | clicks ≥ -80 dBFS |
|---|---:|---:|---:|
| main, BPM sweep | **-59.1 dBFS** | 134 | 94 |
| #212, BPM sweep | **-82.6 dBFS** | 25 | 0 |
| main / #212, steady tempo | - | 0 / 0 | 0 / 0 |

- The loudest click is **23.5 dB quieter** on #212. The sine plays at -12 dBFS, so #212's loudest click is about
  70 dB below it.
- The #212 count depends on the floor: all 25 lie between -82.6 and -89.9 dBFS, so at -80 there are none, at -85
  about six. They sit exactly where the echo reads its new time (every 0.1 s, plus two control blocks): the start of
  a crossfade.
- At a steady tempo both give no click and the same level (-10.8 dBFS).

**019 (bass line and pump pad, delay up): supporting evidence only, not part of the conclusion**

| render (clicks the steady render does not have within ±5 ms) | loudest | ≥ -90 dBFS | ≥ -80 dBFS |
|---|---:|---:|---:|
| main, sweep minus steady | -55.6 dBFS | 96 | 50 |
| #212, sweep minus steady | -57.2 dBFS | 35 | 25 |
| steady tempo, main / #212 (all clicks: note attacks) | -57.2 / -57.2 | 46 / 46 | 39 / 39 |

- #212 has fewer extra clicks while the knob moves. But most of the clicks left, in both, are not crackle: they last
  13-24 ms and repeat every echo period at the new tempo (e.g. 6.79, 7.08, 7.37, 7.67 s, the same on main and #212):
  echoes of note attacks that land at a new time because the echo time changed, so the steady render has nothing at
  that moment. The loudest "click" in both (-57.2 dBFS at 7.37 s) is one of these. Main's extra clicks are the short
  ones (2.7-5 ms), as in the clean case.
- At a steady tempo main and #212 give the same count, level (-29.6 dBFS RMS) and high end: the echo sounds as
  before, as far as these numbers can tell.
- One side effect to listen for: in the clean sweep #212's loudest sample is 1.8 dB higher than main's (-4.5 against
  -6.3 dBFS). A guess, not checked: during a 60 ms crossfade the two taps carry nearly the same signal, and an
  equal-power fade of two equal signals is up to 3 dB louder halfway: possibly a short swell on each tempo move.

## What to listen for (WAVs in the artifact)

1. `clean-sweep-main.wav` against `clean-sweep-pr212.wav`, 6-7.5 s (fast up) and 10-11.6 s (fast down): crackle on
   main, none on #212 (its ticks are about 70 dB below the sine).
2. The same pair, 14-23 s (slow up): main ticks on every step, #212 should glide quietly.
3. `real-sweep-main.wav` against `real-sweep-pr212.wav`, 6-8 s and 10-12 s: 019's echo with the knob moving.
4. `real-steady-main.wav` against `real-steady-pr212.wav`, anywhere (e.g. 0-6 s): should sound the same.
5. On #212, at each tempo move: a short swell in the echo (see above)?

## Method

- **Scan** (`tools/sc-port/crackle-scan.mjs`, no packages): high-pass at 6 kHz (4th order, over the whole file),
  level in 2.7 ms windows (the loudest channel). A click = a window 10 dB above both the loudest window of the 20 ms
  before it (so a buzzy note, which repeats its burst every pitch period, does not count) and the median of the
  second around it, and above the floor (-90 dBFS); windows closer than 10 ms are one click. `a.wav=b.wav` leaves
  out every click of `a` that `b` has within ±5 ms (the same render without the knob moves: the notes). Prints count,
  time, level and rise of each click; `--md` a table, `--floors` counts at several levels, `--windows` the count and
  the loudest inside given time ranges, `--save16` a 16-bit copy of the WAV.
- **Clean case** (`sc/tools/crackle-clean.scd`): a 110 Hz sine (fades in over 0.5 s) into one `ce_delay` (feedback
  0.45), only the echo written. A clean echo of a sine has no high end, so anything above 6 kHz is a click. The echo
  time follows the knob as in 019 (`liveBpm`: 0.75 beat at the new BPM, one `n_set` per knob message).
- **Real case:** `sc/tools/render.scd` with `019-lsd-opus.track`, bass line (1:4) and pump pad (2:1) at fader 0.7, the
  global Delay knob at 0.8 (everything into orbit 4's echo). The render's clock stays at 134 BPM; only the echo times
  follow the knob, which is what is measured.
- **Knob moves** (`tools/sc-port/scenarios/019-bpm-sweep.json`, made by `crackle-scan.mjs --make-scenarios`): one
  message per MIDI step, like a hand on the LC. 0-6 s steady 134; 6-6.5 s fast up to 154; 10-10.6 s fast down to 114;
  14-22 s slow up to 134; 26-32 s three slow wiggles 134 ↔ 138; then steady. `019-bpm-steady.json` is the same
  without moves. 24 bars (45 s with the tail).
- **CI job** (`.github/workflows/crackle-scan.yml`): runs by hand (Actions, crackle-scan, Run workflow; any two refs:
  branch, tag, SHA or pull/N/head) and on a pull request that changes the scan's own files. It stops with a message
  when the second ref is already part of the first (e.g. after #212 is merged). The numbers go to the job summary and as annotations; the
  WAVs to the artifact `crackle-wavs`.

## Should the scan become a CI check?

Recommendation: **not now; keep it a tool you run by hand.** The project's tests prove features and do not measure
sound; this scan measures sound. The clean case would make a good guard (deterministic, about a minute, no false
clicks at a steady tempo): a job on pull requests that change `sc/lib/mixer.scd` or `sc/lib/stemtrack.scd`, failing
when the clean sweep has a click louder than -70 dBFS. That is a rule change, so it is your call. The real case is too
noisy for a check (echoes of notes that move with the echo time count too); it stays evidence for a person to read.

## Not verified

- Nobody has listened yet; the numbers say "fewer and quieter clicks", not "no audible crackle".
- Only offline renders: live, knob messages arrive at the audio server with timing jitter, and the live clock follows
  the BPM too (the render's clock does not).
- One track (019), one echo setting (orbit 4, feedback 0.55) and one sine (110 Hz, feedback 0.45).
- After #212 is merged, the job stops on its default refs (the second is part of main): pass other refs by hand.
