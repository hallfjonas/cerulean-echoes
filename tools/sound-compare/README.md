# Sound compare: synthesis against samples

A small tool to judge a SuperCollider voice against a sample (or any two one-shots) at the same loudness:
numbers and plots to point the ears, and a listening page with a blind mode. Plan: `sc/PLAN-SOUND-QUALITY.md`,
section 5 ("Sample by sample").

## Use

1. Render the SC voices (non-real-time, no audio device needed):

   ```
   sclang tools/sound-compare/render-oneshots.scd <defs.scd> <jobs.json> <out-dir>
   ```

   `defs.scd` returns an Array of SynthDefs (each writes to `out` and frees itself); `jobs.json` lists the renders:
   `[{ "name": "kick-short", "def": "cmpKick909", "dur": 1.2, "args": { "decay": 0.3 } }]`.
   Output: `<out-dir>/<name>.wav`, 48 kHz float.

2. Compare (in `tools/`, with the Python of `sc-port`, which has numpy, scipy, soundfile and pyloudnorm):

   ```
   sc-port/.venv/bin/python sound-compare/compare.py <pairs.json> <out-dir>
   ```

   `pairs.json`: `{ "title": "...", "pairs": [{ "label": "Kick", "reference": "sc/samples/tr909/bd-01.wav",
   "candidate": "renders/kick-short.wav" }] }`. Relative paths: next to `pairs.json` first, then the repo root.

3. Open `<out-dir>/report.html`. Listen in blind mode first (the two players swap at random and are called x and
   y), then reveal and look at the plots.

Example (a plain kick and hat against the TR-909 samples in `sc/samples/tr909/`):

```
sclang tools/sound-compare/render-oneshots.scd tools/sound-compare/example/defs.scd \
  tools/sound-compare/example/jobs.json tools/sound-compare/example/renders
cd tools && sc-port/.venv/bin/python sound-compare/compare.py sound-compare/example/pairs.json /tmp/sound-compare
```

## What it measures

Both sounds are made mono, 48 kHz, start at the onset and are matched to -18 LUFS (RMS for very short sounds).

| Number | Meaning |
|---|---|
| attack | onset to the loudest moment (ms) |
| decay -20 / -40 db | loudest moment until 20 / 40 dB quieter (ms) |
| centroid | the spectrum's centre of mass (Hz), a rough brightness |
| env diff | mean distance of the two level curves while either is audible (dB) |
| spec diff | mean distance of the average spectra in sixth-octave bands (dB) |
| stft diff | multi-resolution STFT distance (log magnitude, three window sizes), the usual sound-matching measure; 0 = identical |
| spec shift | Wasserstein distance of the two spectra over log frequency: how far the energy has to move, in octaves |

The numbers never decide on their own: the ear test does (plan, summary point 4: alone, then in the mix).

## Next step (not built)

Sound matching: search the parameters of a voice so that it comes closest to a sample (minimize `stft diff` with a
derivative-free optimizer such as CMA-ES, rendering with `render-oneshots.scd`). Works best for kicks, toms and
snares; metallic sounds are harder.
