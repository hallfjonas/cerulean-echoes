# Tides

A full-screen dashboard in the [player](player.md) (page **Tides**, `#tides`) that shows what SuperCollider plays right
now as one body of water seen from an angle. It is also the first sketch of how the live visuals could translate music
into a picture.

Each layer owns a band of depth: Energy at the back (the top edge is the horizon), then Tension, Drive, Groove, and Funk
at the front. Neighbouring bands blend into each other, so the water has no seams; nearer water is drawn larger.
The water is a simulated height field (a damped wave equation): each layer only pushes its own band, the waves
spread from there through the whole body, and when a layer falls to 0 its water slowly comes to rest (a few seconds).
It is lit from the upper left, by the slope of the surface, so it reads without the contour lines too.

## What it shows

| Layer | Plain meaning | How it is measured (0..1) | The water |
|---|---|---|---|
| Tension | expectation of a change | 0.55·Tension knob + 0.25·Thin knob + 0.2·Break on | a standing wave held across its band, faster and finer as it rises |
| Energy | how hard it hits | 0.6·master peak (−36..0 dB) + 0.4·mean of the spectrum; without sound: notes per bar / 32 | the far water is struck in a few places on every beat |
| Drive | forward push of kick and bass | 0.5·kick and bass notes per beat / 3 + 0.5·spectrum 20-135 Hz | a line of water pushed towards the front on every beat |
| Groove | how the rhythm locks and sways | 0.6·how alike the last two bars are + 0.4·16th slots used / 8 | a slow swell that sways with the beat, swung |
| Funk | off-beat looseness, syncopation | 1.6·share of notes on the off-beat 16ths × how busy the bar is | drops splash in on the off-beat 16ths and ring outwards |

Beside the water: each layer's value and its last two minutes, the formula ("how it is measured"), the master spectrum
and the stems that sound now, by their column names. Every value eases in (about half a second), so the water does not
jump.

## How to use

1. Open **Tides** in the sidebar.
2. Pick a track and a source:
   - **Live**: plays the track; you play it with the controllers (the faders start at 0, as on Live).
   - **Auto-perform**: plays one of the track's scripts or takes.
   - **Recording**: replays what made a recording: its script, or the take saved with it (a take saved on record
     stop belongs to the recording that started at the same time). A recording with nothing to replay is greyed out;
     the WAV itself is not analysed.
3. Press **Play**. Whatever plays, from this page, another page or the controllers, the dashboard follows it.
4. Untick a layer to hide its band; the others share the depth. **Projection** shows only the water over the whole
   window (full screen where the browser allows it); Esc leaves.
5. The sidebar's **Tides** section (also in Settings): **Labels** (names and values on the water), **Contour lines**
   and **Contour alpha** (how strongly the lines show), **Resolution** (rows of water, 16-192) and **Sampling** (how
   often each row samples the waves, every 1-16 px), **Damping** (how many seconds the water takes to come to rest, 1-30)
   and **Viscosity** (water to thick: small ripples die first and the waves round off). Kept between visits. More rows
   and finer sampling cost frames.

## How it works

- `tools/trajectory/tides.mjs` (no page code) reads the messages of `/sc/events`: the controls (`ccs`, `cc`), the
  notes, the beat clock, the master `spectrum` and `level`, the state's head line, and the layout's column names
  (a stem track's stems are named by slot, `s1_3`; the tags name them).
- `tides-water.mjs` (no page code) simulates the water at a fixed 100 steps a second, so it moves at the same speed at
  any frame rate.
- `tides-ui.mjs` draws the page; the play buttons use the player's own play and auto-perform actions.
- `GET /recording/<track>` lists a track's recordings with what replays them (`recording.mjs`).
- Tests: `tools/trajectory/tides.test.mjs`.

## Limits

- On a muted engine (`CE_SC_MUTE=1`, tests and agents) there is no spectrum or level: Energy falls back to the notes,
  Drive to the kick and bass notes.
- The layers are measured from controls and notes, not from the audio alone, so a WAV without its script or take
  cannot be shown.
- In a hidden or background window the browser stops drawing; the values catch up when it is shown again.

## Related

- [Tides versions](tides-versions.md): every feedback round, its cost, and how to roll back to a simpler one.
- [Visuals](visuals.md): the dots view of the stems.
- [Auto-perform](auto-perform.md): scripts and takes.
- [Space analyzer](space-analyzer.md): where a stem track's frequency space is crowded.
