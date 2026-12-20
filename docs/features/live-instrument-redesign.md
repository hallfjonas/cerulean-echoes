# Live instrument redesign

The pilot uses one parameter system in 019 and 030. A named setting such as `wind.pan` reaches a mixer strip through the same command whether it comes from a browser control, a hardware knob, or a saved track. Both tracks still use their own voices and patterns. The SuperCollider clock and note scheduler play those patterns as before.

## Try it in 019

- Start either 019 version. Tap a Launchkey texture pad or Shift-click it in the Live view to edit it without starting it.
- Edit **Pan**, **Speed**, and **Strength** in the fixed area under the Launchkey. Launchkey knobs 5 and 8 control Strength and Pan for the selected pad.
- Pause and choose **Save as track**. Open the saved track and cue the same pad. The track restores its pan settings independently of the physical encoder positions.

The player's start block stores strip settings in `parameters` by name. Existing `lkPads` start blocks can still supply pad-knob values. When both forms specify a parameter, the named value takes precedence.

## Try it in 030

Open `030-sequencer-rehearsal`.

| Launchpad button | Action |
| --- | --- |
| Top 2 **Freeze** | Queue Freeze or Release for the focused sequenced hats or bass. The button flashes while the change waits for the bar. |
| Top 3 **Mod** | Open or close the shared LFO bank. The controller panels keep their size. |
| Side 3 **Couple** | Toggle Ticks → Metal replies. |
| Side 4 **Dove LFO** | Toggle LFO 1, route 1. This slot starts assigned to Dove Pan. |
| Side 5 **Pan** | Toggle the existing Shimmer pan route. |
| Side 6 **Drift** | Toggle the existing Ticks and Metal pan route. |
| Side 7 **Filter** | Toggle the Sea Wind filter route. |

Cue **Dove** and **Shimmer**, then raise Atmosphere and Harmony. Open **Mod**.

- Launchpad row 7 selects one of four LFOs. The leftmost Launch Control column then sets Shape, Speed, and Strength with its three knobs. Its fader still mixes the Low column. The browser selects Free or Sync clock and shows the rate in Hz or bars.
- Launchpad row 8 toggles the selected LFO's seven routes. Route 1 starts assigned to Dove Pan at +40%. Route 2 starts assigned to Shimmer Pan at −25%. Enable both to hear one source move the two sounds in opposite directions.
- In the browser, choose a route slot, stem, parameter, and signed amount. Pan sweeps around the base Pan setting. Intensity shapes the amplitude within the existing peak. Event rate thins candidate hits on the existing grid. A route has its own bypass.
- **Save patch** and **Recall patch** keep one LFO bank setup per track in the player's browser storage.

Exit Mod for the normal Freeze and Shape rows. Top **Freeze** remains accessible in Mod.

## Code boundaries

- The track declares which lane accepts a patch, with an ID, a label, and defaults. 030 declares this directly in its instrument file. 019 builds the same lane declaration from its Launchkey pad bank.
- `sc/lib/live-patch.scd` owns the IDs, ranges, normalized values, and their translation to the mixer. A hardware mapping supplies a parameter ID. The browser sends the same ID through the player's action endpoint. The mixer applies pan and intensity continuously, while the event generator consults the Event rate route before emitting notes.
- The 030 pilot uses four shared LFOs with seven route slots each. Routing an LFO into another LFO, timing between grid positions, saving frozen phrases as named variations, and **Save as track** for instruments are candidates for the next slice. Use the 030 reply route as the first example for a future event-routing model.
