# Tides: versions and how to roll back

How the [Tides](tides.md) page was built, one feedback round at a time. Every round is a commit on `feat/track-tides`
with a tag `tides/<n>-<name>`. The tags keep each version reachable even after the PR is squash-merged. The latest
round is the most complex and costs the most CPU; the earlier ones are simpler and cheaper.

## Where it came from

1. A research briefing on live electronic sets broke "the whole track" into layers: key, mood, tension, energy,
   drive, groove, funk.
2. **Track Tides**, a static artifact by a "techy, mathy designer", drew five of them (Tension, Energy, Drive,
   Groove, Funk) as dancing bodies of water. Its source, `docs/research/track-tides.html`, is not in git.
3. Feedback: *"Make this more interactive. Use the whole screen; think dashboard more than homepage; tie it back to
   our software; include a track / recording / auto-perform selector and map those into the provided dashboard in
   real-time; it is also the vision for live-visual translation."* Decisions taken then: a player page; a hybrid of
   controls and sound for the measurements; a recording replays its take.

## The rounds

| Tag | Commit | Feedback | What changed | Cost |
|---|---|---|---|---|
| `tides/1-lanes` | e7f7240 | the request above | Player page `#tides`. Model `tides.mjs` reads `/sc/events`: knobs, notes, beat, spectrum, level. Five separate water lanes drawn from formulas (the artifact's surfaces), cards with sparklines, spectrum and stems, Projection, `GET /recording/<track>`. | Lowest: 5 lanes × one formula per point; no simulation. |
| `tides/2-sea` | d18ff2b | "more towards visualization than state-feedback"; 3D, Energy at the back, Tension below it, Funk at the front; "waves of a body of water looking from an angle"; projection without black bars | One sea in perspective, 64 rows painted back to front. Each layer owns a band of depth, and neighbouring bands blend. Projection covers the window and hides the sidebar. | Low: 64 rows × W/4 points, about 2 formulas per point. |
| `tides/3-options` | 730d592 | sidebar options: labels, contour lines / contour alpha | Tides section in the sidebar and Settings: Labels, Contour lines, Contour alpha. | Same as 2. |
| `tides/4-shading` | 8703b49 | water barely visible without contour lines: "add shading" | Each row's fill is a 48-stop gradient, lit by the slope along the row and by the crest height. | Same as 2, plus 48 gradient stops per row. |
| `tides/5-resolution` | fcc8242 | "control the resolution and the sampling rate" | Sliders Resolution (16-192 rows) and Sampling (every 1-16 px). | Set by the user: 160 rows every 2 px drew about 27 fps in the test pane. |
| `tides/6-simulation` | dedefac | "jumping around a bit… not really a high-resolution visual of a body of moving water"; "when a layer drops to 0 the water should slowly come to rest" | `tides-water.mjs`: a damped wave equation on a 264 × 144 height field, 90 steps/s. Layers push their band: Energy strikes, Drive line pushes, Tension standing wave, Groove swell, Funk drops with droplets. Shading uses the surface normal. Fixes the jumps: phases had been `frequency(value) × seconds since load`. | Simulation about 5-8 % of one core; about 67 fps at 96 rows every 3 px. |
| `tides/7-damping-viscosity` | d60419d | "the damping rate should be another parameter"; "a parameter for viscosity" | Sliders Damping (rests in 1-30 s) and Viscosity (water to thick). To keep viscosity stable, the wave speed sits below the grid's limit, at 100 steps/s. | Simulation slightly more per step (a third buffer); about 60 fps at 96 rows every 3 px. |

Size of the page code per round: `tides-ui.mjs` grew from 275 lines (1) to 310 (5). At 6 it shrank to 244 lines and
`tides-water.mjs` (116) took over the drawing formulas; it is 125 lines at 7.

## Trade-offs

- **1-5: formulas.** Every point of the water is a formula of time and the layer values. It is cheap and stateless,
  but a value change shifts the phase, so the water jumps. The water also stops dead when a value drops, instead of
  coming to rest.
- **6-7: simulation.** The water has state (height and velocity), so it moves continuously and comes to rest on its
  own. The price is a fixed CPU cost even when nothing changes. The look depends on tuned constants: wave speed,
  damping, push strengths.
- Rows and sampling (from 5 on) set the drawing cost in every version. Rows × points per row are the dominant cost of
  drawing.

## Rolling back

Try an older version without touching the branch, using a second worktree. One player runs at a time (port 8766):

```bash
git worktree add .claude/worktrees/tides-5 tides/5-resolution
```

```bash
open -n ".claude/worktrees/tides-5/Cerulean Echoes.app"
```

Make an older version the state of the branch without rewriting history: revert everything after it, as new commits.

```bash
git revert --no-edit tides/5-resolution..HEAD
```

Settings saved by a later version, such as Damping and Viscosity, are ignored by an earlier one.
