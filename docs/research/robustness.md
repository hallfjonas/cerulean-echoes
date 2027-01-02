# Robustness: what makes the live setup crash or glitch, and what guards it

Research note for task C1 of the 2026-12-19 overnight plan. It covers SuperCollider's own limits, the engine
(`sc/engine.scd`, `sc/lib/`), the player's link to it (`tools/trajectory/sc-link.mjs`, `engine-sc.mjs`) and the
player's event logs. Every outside claim has its source; claims about this repo name the file. The soak test that came
out of it is `tools/sc-soak/` (CI job `.github/workflows/soak.yml`); its first result is at the end.

Nothing here changes a sound. The guards below are proposals; several would change what is heard (marked **sound**)
and need the user's yes first.

## The 2026-12-18 "crash"

B2 (PR #226) traced it: not an SC crash but a stem error, `Float.odd` in a stem's code (slot b:4,
`sd-sample-mod-…-echo-throw-4`, event log 14:48), already fixed in aa2bd48; #226 adds a check-stems rule for it and a
guard for the fullscreen key (the two `requestFullscreen` page errors of 11:22). This note leaves those files alone.

## What the logs say

The player's real event logs are in the app's temp folder (`$TMPDIR/cerulean-echoes/`, here
`/var/folders/…/T/cerulean-echoes/`), not in `/tmp/claude-501/cerulean-echoes/` (agent and test runs only). The kinds
are `exit`, `error` (from the page or SC), `stemerror` and `ui-error`; `sc-exit`, `sc-error` and `page-error` do not exist.

- **Player sessions (24, all on 2026-12-18; older logs are gone, the temp folder is cleaned):** 24 `spawn` / 24 `exit`
  of sclang; 23 exits with code 0, one by SIGTERM (21:15, 37 s after a stop: the player's own quit or stale-engine
  cleanup, not a crash). 2 page errors (`requestFullscreen` is missing in the app's WebView, #226), 1 `stemerror` +
  1 `ui-error` (the Float.odd stem, #226). No server crash, no load error.
- **Agent and test runs (211 files):** 20 `stemerror` (`atBar` not understood, `pump-chords-colour-2` in slot 2:1:
  a stem in a frame that lacks what it needs, the #126 class, PR #224), 16 `port-taken`, nothing else.
- **The engine's own log** (`$TMPDIR/cerulean-sc-engine-57131.log`, the last session only, because `sc-link.mjs`
  opens it with `'w'` on every start): 48 `late` lines (bundles that reached the server after their time stamp, up
  to 0.622 s late with `s.latency = 0.2`: the language was about 0.8 s behind), and 8 × `PartConv Error: no
  spareblocks, amortisation not possible!` on loading 019-lsd-opus-lp. None of this reaches the event log.

So the logs show no crash, but two glitch sources that nobody saw (late bundles, a silent convolution) and a blind
spot: the server's messages are never logged.

## Ranked risks and guards

Ranked by what it costs on stage (silence > wrong sound > timing) times how likely it is. "Evidence" = seen in the
logs or the code, not only possible.

| # | Risk | Likelihood | Impact | Evidence | Proposed guard |
|---|---|---|---|---|---|
| 1 | A NaN in an echo or reverb silences the whole master until the next load | low, unknown | total silence | code | Sanitize at every effect input / strip output; report bad values |
| 2 | The server dies or sclang hangs: nobody restarts it | low | total silence | code | ServerQuit handler + heartbeat + restart in sc-link |
| 3 | The language falls behind: late bundles, flams, laggy LEDs | high | timing glitch | log: 48 × late, max 0.62 s | measure, then move heavy work off the play path |
| 4 | Server errors are invisible: no event, log overwritten | certain | slow diagnosis | log + code | sc-link logs server lines as events, keeps the previous log |
| 5 | The reverb's head convolution never runs (first ~20 ms of every room silent) | certain | wrong sound | log: 8 × PartConv Error | **sound**: a head FFT of at least 4 × blockSize, or no split |
| 6 | Real-time memory runs out: synths start silent | low now | partial silence | estimate | soak watches `alloc failed`; raise `memSize`; warn per track |
| 7 | A frame's own code throws outside a column: the whole track stops | low | silence (SC up) | code | catch frame hooks like columns; soak counts `ERROR` lines |
| 8 | Big OSC packets: macOS caps UDP datagrams (9216 bytes by default) | low | lost view state / load | outside source | measure sizes; split or file-pass big JSON |
| 9 | Node / buffer leaks over a long set | low | CPU creep, then dropouts | none yet | soak tracks synth counts; a free-check per sound |
| 10 | The wake watchdog restarts the track at bar 0 with default values | rare | lost state | code | reload with the last snapshot |
| 11 | Denormals on Apple Silicon are not flushed by scsynth | low | CPU cost (unverified) | outside source | none now; soak counts denormal windows |

### 1. NaN in a feedback path (echo, reverb) silences everything

`ce_master` (`sc/lib/mixer.scd`) runs `Sanitize` first, which replaces NaN, inf and denormals by 0 [Sanitize]. That
protects the speakers but works per sample on the *sum*: once one source is NaN, the sum is NaN and the master puts out
0, so one bad source silences the whole mix. The echo (`ce_delay`, two `CombL` lines with feedback) and the reverb
(`ce_reverb`, PartConv) sit before it and have no guard: a NaN that enters a `CombL` is written back into its own delay
line through the feedback and never leaves, so the master stays silent until the next load frees the node (`s.freeAll`
in `stopTrack`). Sources of a NaN: a sound's math at an extreme knob value (division by 0, `log` / `sqrt` / `pow` of a
negative number), a filter driven past its limits. The shared biquad (`~ce.biquad`, `sc/lib/sounds.scd`) clips its
frequency to 10 Hz … 0.49 × sample rate, so the common filter is safe; each sound's own math is not checked.

Guard: `Sanitize` on every strip output and on each effect's input (no change for finite values, so no sound change,
but it touches shared code: ask first). Report instead of hiding: `CheckBadValues` gives 1 for NaN, 2 for inf, 3 for a
denormal [CheckBadValues]; a `SendReply` when it is not 0 can go to the event log as `nan` with the stem. The soak test
does that on the master's input (before Sanitize) and output, and fails on any NaN or inf.

### 2. The server dies or sclang hangs, and nothing restarts it

`sc-link.mjs` restarts sclang only when it *exits* (`child.on('exit')`, the next load spawns again). Two cases are not
covered:

- **scsynth dies, sclang lives.** sclang notices: a local server's process exit posts "Server … exited with exit
  code" and the status watcher marks it not running, which runs `ServerQuit` [Server.sc `prOnServerProcessExit`,
  ServerStatus.sc `serverRunning_`]. `sc/engine.scd` registers nothing there, so the player still shows "ready", the next
  load waits in `s.sync` and times out after 60 s (`LOAD_TIMEOUT`), and nothing restarts.
- **sclang hangs** (an endless loop in a stem, a blocking call): no message ever comes back; a load times out; the
  process is never killed.

Guards: in `engine.scd`, `ServerQuit.add({ … }, s)` unless the engine itself quits: tell the player
(`/ce/log server-died`), boot again and load the current track with its last state. In `sc-link.mjs`, a heartbeat
(`/ce/ping` every 2 s, `/ce/pong` back): three missed answers = kill sclang (SIGKILL after SIGTERM) and spawn again;
the same after a load timeout. The existing watchdogs stay: SC ends itself when the player's process is gone
(`~cePlayerWatch`), and `stopStaleEngines` cleans up engines a killed player left behind.

### 3. The language falls behind: late bundles

scsynth prints `late <s>` when a time-stamped bundle arrives after its time [SC_CoreAudio.cpp, `PerformOSCPacket`].
The language stamps every note `s.latency` (0.2 s) ahead [ServerTiming]; a bundle 0.62 s late means the language
was about 0.8 s behind, so the notes of that moment came in a heap. All language work shares one interpreter: a load or
a stem swap while a track plays (reading files, building SynthDefs, `asBytes`, JSON) holds up the pattern clock for
that long. The wake watchdog (`~ceWake`) is the extreme case: more than 4 s behind = restart the track.

Guards: first measure (the soak prints the language's longest stall and the late count per track); then move heavy
work out of the play path: build a swapped stem's SynthDefs before the bar it takes over, keep compiled defs, avoid
big string work per beat. Send `late` lines to the event log (guard 4), so a stall is seen with its time.

### 4. Server errors are invisible

`sc-link.mjs` writes sclang's output (which carries the server's) to `cerulean-sc-engine-<port>.log` and opens it with
`'w'` at every start: the previous session's log is gone, and `FAILURE IN SERVER`, `late`, `alloc failed` or the
PartConv error never become events. That is why the plan's search for `sc-error` found nothing.

Guard: pipe sclang's stdout through sc-link (as the soak driver does), keep the file, and log lines that match
`FAILURE IN SERVER|late|alloc failed|exceeded|PartConv Error|exited with exit code` as `sc-server` events (throttled:
a count per kind per second). Keep the previous log as `.1`. Keep the event logs out of the temp folder, so they
survive more than a day (the 2026-12-01 … 17 logs are gone).

### 5. The reverb's head convolution never runs (sound)

`ce_reverb` splits each impulse response into a head (convolved with `fftSize = 2 × blockSize` = 128, "no delay") and
a tail (2048). PartConv needs at least one spare block: it computes `blocksperpartition = (fftSize / 2) / blockSize`
and `spareblocks = blocksperpartition − 1`; when that is below 1 it prints "PartConv Error: no spareblocks,
amortisation not possible!", sets its output to zero and stops [PartitionedConvolution.cpp, `PartConv_Ctor`]. With
fftSize 128 and blockSize 64 that is 0, so both head convolutions of every orbit output silence: the first ~20 ms of
every room (the head is `tailSize / 2 − blockSize` = 960 samples) has never been heard, and the comment's "no pre-delay"
does not hold. The 8 errors in the log are 4 orbits × 2 channels of 019-lsd-opus-lp.

Guard (**sound**, the user decides, since it adds early reflections that were never heard): a head FFT of at least
4 × blockSize (256: one spare block, 64 samples of its own latency, which the tail's offset would absorb), or a plain
FIR for the 960-sample head, or no split. The soak lists this error as "known" instead of failing on it.

### 6. Real-time memory

`memSize = 65536` (kB, 64 MB; the default is 8 MB, and too little is "a common cause of 'exception in real time: alloc
failed' errors" [ServerOptions]). Delay lines and PartConv take their memory from this pool: a delay line rounds
its length up to the next power of two [DelayUGens.cpp, `DelayUnit_AllocDelayLine`], so one `ce_delay` (2 lines ×
2 channels × 2 s at 48 kHz → 131072 samples each) needs about 2 MB; PartConv allocates its accumulation buffer
(partitions × fftSize floats) with `RTAlloc` [PartitionedConvolution.cpp], about 0.75 MB per second of impulse response
for a stereo tail. 019's four rooms add up to about 22 s of impulse response, so roughly 17 MB plus the echoes: inside
64 MB, but a frame with more rooms or long echoes per stem (`ownDelay`) gets closer. A failed allocation leaves that
UGen silent and prints "alloc failed".

Guard: the soak fails on `alloc failed`; a load-time estimate in `setup.scd` (impulse-response seconds and delay lines)
that warns above half the pool; raising `memSize` to 256 MB costs only RAM.

The other limits fit with room: `numBuffers 2048` (each sample is one buffer, each room 8), `maxNodes 4096`,
`numWireBufs 256` (the limit of a SynthDef's complexity, fixed after boot [ServerOptions]). The soak tracks the synth
count per track (start, max, end) to catch notes that never end.

### 7. Frame code that throws outside a column

A column whose code throws goes quiet and is reported (`slotStep` → `columnFailed`, `/ce/stemerror`,
`sc/lib/stemtrack.scd`): the others play on. Frame hooks (chapters, `onCC` functions, Launchkey and Launchpad
handlers) run without that net: an error in a pattern routine ends that routine, and if it is the track's `Ppar` stream
the whole track stops while SC stays up. B2's check-stems rule (#226) catches one kind of such bug before it plays.

Guard: wrap frame hooks in the same `try` and report as `stemerror`-like `frameerror`; the soak counts `ERROR:` lines as
warnings so new kinds show up.

### 8. OSC packet size

The player and SC talk OSC over UDP. On macOS the default `net.inet.udp.maxdgram` is 9216 bytes, which caps datagrams of
programs that do not raise their socket's send buffer [OpenJDK JDK-8239355]; scsynth raises its own buffers
[SC_ComPort.cpp]. The big messages here are SC → player JSON (`/ce/layout`, `/ce/state`, `/ce/snapshot`), sent by
`uiSend` inside a `try`, so an oversized one would vanish without a word; player → SC `/ce/load` carries a slots JSON of
about 1 kB. SynthDefs go twice: once through `SynthDef.add` (which writes defs above ~16 kB to a file and loads them
from there [SynthDef.sc, `doSend`]) and once raw as `/d_recv` in `sendInit` (no size check; harmless while `add` works).
Unverified: whether the 9216 cap applies to sclang's and Node's sockets on the user's macOS (the sandbox hides
`sysctl`).

Guard: a test that measures the largest `/ce/layout` and `/ce/snapshot` of every track; above ~8 kB, split or pass a file.

### 9. Leaks over a long set

`s.newAllocators` on every load reuses buffer, bus and node numbers (`sc/engine.scd`), which keeps the counts bounded.
Buffers above the new track's highest number stay allocated (sample memory, not the real-time pool) until something
reuses them. The soak's synth counts per track (load, peak, end of 50 s) are the first data; see its result below.

### 10. The wake watchdog restarts with defaults

After sleep the watchdog clears the server queue and reloads the current track (`loadTrack(current, currentSlots)`)
without the knob values or button states it had. Guard: reload with the last snapshot (`lib/pause.scd`), as Resume does.

### 11. Denormals on Apple Silicon

scsynth sets flush-to-zero and denormals-are-zero on x86 (SSE) and 32-bit ARM (VFP) only; there is no 64-bit ARM
branch [SC_World.cpp, `sc_SetDenormalFlags`], so on the M2 denormals stay denormals. Whether that costs CPU on Apple
Silicon is unverified. `Sanitize` at the master clears them at the output. The soak counts quarter seconds with
denormals before the master (on the CI's x86 they are flushed, so the count matters only for a Mac run).

## What already guards well

- Player gone → SC ends (`~cePlayerWatch`, `kill -0` every 3 s); orphaned engines are killed before a start
  (`staleEngines`).
- Sleep → the wake watchdog clears the server queue (`/clearSched`, removes every scheduled bundle
  [Server-Command-Reference]) and restarts the track.
- Asynchronous loads are ordered: files and SynthDefs, `sync`, spectra (`b_gen`), `sync`, then the synths
  (`~ce.sendInit`); `/sync` answers only when every earlier asynchronous command is done [Server-Command-Reference].
- A failing column goes quiet alone (`columnFailed`); a failed swap leaves the slot as it was (`/ce/swapError`).
- UDP losses of control values are repaired (`settle` in sc-link sends the last value again after 150 ms).
- Master: Sanitize, 25 Hz high-pass, mono lows, limiter at −1 dBFS.

## The soak test

`tools/sc-soak/soak.mjs` (driver, acts as the player) and `tools/sc-soak/soak.scd` (loads `sc/engine.scd` unchanged
and adds watchers). For every stem track (`sc/tracks/*/*.track`, 18) it loads the track with the faders up (into the
muted bus, `CE_SC_MUTE=1`), then for `SOAK_SECONDS` (default 50) sends: a knob or fader move every 80 ms (mostly a walk,
one in five a jump to 0 or 1), a button press every 3 s, a tempo change every 10 s (70-170 BPM, through
`~ce.liveBpm` as 019's BPM knob does), a stem swap every 15 s (a random library stem into a random slot, never one
`tools/sc-test/stem-frames-known.json` lists as failing in that frame), a Launchkey pad every 2 s, a Launchkey knob
every 5 s, and one pause / resume. The events depend only on the seed and the track, so a failure repeats with
`SOAK_SEED`.

It fails on: sclang or the server ending, sclang not answering a report or not ending cleanly after `/ce/quit`, the
server missing its status pings (`unresponsive`) or the NaN monitor reporting less than 80 % of its expected 4 windows
a second (a hung server), `FAILURE IN SERVER` (except a late `/n_set` to a node that already ended), `alloc failed` or
an exceeded limit, a NaN / inf before or after the master, a load error or timeout, and, in CI, no sclang or no
tracks. Warnings: stem errors, swap errors, language `ERROR:` lines, the wake watchdog, late bundles; with
`SOAK_STRICT=1` (a dispatch input) stem errors and language errors during play fail too, except those an allowlist
(`SOAK_ALLOW`) names. Known (counted, not failing): the PartConv error (risk 5). Peak levels are printed as
information only: levels are set by ear, and nothing passes or fails on them.

CI: `.github/workflows/soak.yml`, nightly at 03:30 and by `workflow_dispatch` (seconds, seed and strict as inputs),
three shards of six tracks (about 6 min of soak each; longer seconds per track are cut to fit the job's 25 min), not on
ordinary pull requests: only one that changes the soak, `tools/trajectory/osc.mjs` or `sc/engine.scd`.
The summary goes to the log, the job's step summary and annotations.

### Result (CI run 50495029053, seed 1, 50 s per track, PR #232)

The job was started by its `pull_request` trigger (paths: the workflow, `tools/sc-soak/`, `tools/trajectory/osc.mjs`,
`sc/engine.scd`), standing in for `workflow_dispatch`, which GitHub offers only once the workflow is on the default
branch. Three earlier runs of the first versions (50468021661, 50493005268, 50493822321) passed the same way.

**Passed on all three shards: 18 stem tracks, 12 294 events, no crash, no hung server, no server error, no NaN or
inf** before or after the master (204 of 204 expected monitor windows on every track). Per track (from the job
annotations; the peak column is information only, see above):

| shard | track | load ms | swaps live / reload | CPU peak / avg % | synths load → max → end | late | peak before master |
|---|---|---|---|---|---|---|---|
| 1 | 001-groove | 463 | 1 / 2 | 28.0 / 21.6 | 87 → 103 → 60 | 0 | 1.71 |
| 1 | 008-groove-techno | 484 | 0 / 3 | 48.3 / 39.4 | 108 → 171 → 133 | 0 | 1.39 |
| 1 | 009-house-3 | 1152 | 1 / 2 | 29.1 / 23.6 | 94 → 111 → 85 | 0 | 3.38 |
| 1 | 016-grroove-opus | 580 | 0 / 3 | 42.3 / 36.1 | 90 → 132 → 95 | 0 | 1.44 |
| 1 | 017-lsd-fx-2 | 568 | 1 / 2 | 27.1 / 21.6 | 59 → 73 → 63 | 0 | 1.71 |
| 1 | 019-lsd-opus-lp | 660 | 0 / 3 | 52.8 / 42.5 | 103 → 145 → 114 | 31 (max 0.072 s) | 0.86 |
| 2 | 002-groove | 490 | 2 / 1 | 28.9 / 24.2 | 83 → 106 → 106 | 0 | 1.78 |
| 2 | 009-house | 1421 | 0 / 3 | 34.8 / 23.3 | 92 → 171 → 107 | 13 | 5.40 |
| 2 | 009-house-lp | 1525 | 0 / 3 | 24.9 / 19.8 | 93 → 110 → 78 | 38 | 3.12 |
| 2 | 017-groove-lsd | 752 | 0 / 3 | 34.9 / 30.2 | 91 → 129 → 76 | 0 | 1.10 |
| 2 | 018-acid-tech-house | 709 | 2 / 1 | 32.9 / 26.5 | 80 → 113 → 87 | 0 | 1.74 |
| 2 | 090-stem-demo | 405 | 0 / 3 | 26.6 / 5.3 | 12 → 14 → 12 | 0 | 0.59 |
| 3 | 007-ambient | 707 | 1 / 2 | 57.5 / 45.1 | 78 → 177 → 120 | 0 | 1.50 |
| 3 | 009-house-2 | 1452 | 0 / 3 | 37.1 / 26.2 | 83 → 161 → 87 | 0 | 1.32 |
| 3 | 010-ambient-house | 666 | 0 / 3 | 32.4 / 25.5 | 69 → 102 → 91 | 0 | 0.49 |
| 3 | 017-lsd-fx | 650 | 1 / 2 | 24.6 / 21.2 | 49 → 60 → 49 | 0 | 1.61 |
| 3 | 019-lsd-opus | 599 | 1 / 2 | 47.6 / 41.3 | 80 → 134 → 94 | 0 | 2.48 |
| 3 | 091-soft-tom-demo | 498 | 0 / 3 | 30.5 / 7.2 | 12 → 17 → 16 | 0 | 0.65 |

Every track also took 5 tempo changes, 0 stem errors, 0 swap errors; the language's longest stall during play was
0.034 s. What it shows:

- **No crash path found** under random controls, tempo changes and pause / resume, on Linux with a dummy audio driver.
- **The PartConv error appears in all three shards** (38 / 36 / 32 per shard, 106 in all). That *every* stem track's
  reverb head is silent follows from the code (`sc/lib/setup.scd`: every orbit gets a head with `headSize = 2 × bs`),
  not from the soak's numbers, which are per shard.
- **Late bundles on 3 of 18 tracks** (31, 38, 13; at most 0.072 s), while the language's longest tick delay during
  play stayed under 0.035 s. *Inference, not measured:* they come from the load and the first bars after it, not from
  stalls during play (the late count runs from the load on, the stall count only from the end of the load).
- **Synth counts:** on 12 of 18 tracks the count at the end is above the count 2 s after the load (up to +42 on
  007-ambient), on 6 it is below. 50 s cannot tell held notes and long tails from a slow leak; a longer run (a dispatch
  with more seconds) would.
- **Gaps of the soak itself:** only 10 of 54 swaps took over live (44 needed a reload, since random library stems
  rarely fit the slot's kind), so live swaps are lightly covered; a next step is to swap stems of the slot's own kind.
  The CI runner is Linux x86 with a dummy driver: no denormals (flushed there), no real audio device, no macOS UDP
  limits. A soak on the Mac itself would cover those.

## Sources

- [PartitionedConvolution.cpp] SuperCollider source, `PartConv_Ctor`:
  https://github.com/supercollider/supercollider/blob/develop/server/plugins/PartitionedConvolution.cpp
- [ServerOptions] https://doc.sccode.org/Classes/ServerOptions.html
- [CheckBadValues] https://doc.sccode.org/Classes/CheckBadValues.html
- [Sanitize] https://doc.sccode.org/Classes/Sanitize.html
- [Server-Command-Reference] https://doc.sccode.org/Reference/Server-Command-Reference.html
- [ServerTiming] https://doc.sccode.org/Guides/ServerTiming.html
- [Server] https://doc.sccode.org/Classes/Server.html (`unresponsive`, `pingsBeforeConsideredDead`)
- [Server.sc, ServerStatus.sc] `prOnServerProcessExit`, `serverRunning_` → `ServerQuit.run`:
  https://github.com/supercollider/supercollider/blob/develop/SCClassLibrary/Common/Control/Server.sc,
  https://github.com/supercollider/supercollider/blob/develop/SCClassLibrary/Common/Control/ServerStatus.sc
- [SC_CoreAudio.cpp] the `late %.9f` message:
  https://github.com/supercollider/supercollider/blob/develop/server/scsynth/SC_CoreAudio.cpp
- [SC_World.cpp] `sc_SetDenormalFlags`: https://github.com/supercollider/supercollider/blob/develop/server/scsynth/SC_World.cpp
- [DelayUGens.cpp] `DelayUnit_AllocDelayLine`: https://github.com/supercollider/supercollider/blob/develop/server/plugins/DelayUGens.cpp
- [SC_ComPort.cpp] socket buffer sizes: https://github.com/supercollider/supercollider/blob/develop/server/scsynth/SC_ComPort.cpp
- [SynthDef.sc] `doSend` size check: https://github.com/supercollider/supercollider/blob/develop/SCClassLibrary/Common/Audio/SynthDef.sc
- [OpenJDK JDK-8239355] macOS `net.inet.udp.maxdgram` default 9216: https://bugs.openjdk.org/browse/JDK-8239355
