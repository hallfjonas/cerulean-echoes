# Soak test

Every stem track (`sc/tracks/*/*.track`) plays headless on the real engine while a driver acts as the player and moves
random controls, presses buttons, changes the tempo, swaps stems, fires Launchkey pads and pauses once. It finds
crashes, server errors and NaNs; it changes no sound. Background and the first results: `docs/research/robustness.md`.

- `soak.mjs`: the driver (the player's side of the OSC link, the plan of events, the summary).
- `soak.scd`: loads `sc/engine.scd` unchanged and adds watchers (NaN monitor on the master, server status, stalls).
- `soak.test.mjs`: tests of the driver's pure parts (part of `npm test`).
- CI: `.github/workflows/soak.yml`, nightly and by hand (Actions → soak → Run workflow: seconds, seed, strict).

Run it locally only when no other `sclang` runs (it boots its own server, muted):

    cd tools && SOAK_SECONDS=20 SOAK_TRACKS=009-house-2 node sc-soak/soak.mjs

`node sc-soak/soak.mjs --plan` prints the tracks and the first events without starting anything. Settings (environment):
`SOAK_SECONDS`, `SOAK_SHARD` (`2/3`), `SOAK_SEED`, `SOAK_TRACKS`, `SOAK_STRICT=1` (stem errors and language errors
during play fail), `SOAK_ALLOW` (a regular expression of language errors that never fail), `SOAK_BUDGET` (seconds for
the whole run). Peak levels in the summary are information only; levels are set by ear.
