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
| Top 4 **Seq** | Show sixteen steps for the selected sequenced hats or bass on the bottom two rows. Press again to close the grid. |
| Top 5 **Shift** | Hold for the secondary functions of the first two Launch Control rows. |
| Top 6 **Capture** | In Seq, copy the last played phrase into the variation selected by Cycle. |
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

Exit Mod for the stem grid and its Freeze and Shape rows. Top **Freeze** also works in Mod and Seq.

### Stem controls and step grid

Tap a stem pad to play or mute it. Hold a pad to edit its stem. In the browser, right-click to keep its controls open, or right-click it again to close them. With **Seq** open, tapping a stem still plays or mutes it. Hold the hats or bass pad to switch the step grid to that stem. Its pad pulses in its column colour, brighter when playing. Tap a step on rows 7–8 to add or remove a hit. Seq leaves the Launch Control assignments in place.

The labels in the table are the short names in the player. A slash separates the primary control from the control available while holding **Shift**. The player dims positions that the current stem cannot use.

| Launch Control row | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Shape | Steps | Pulses / Rotate | Cycle / Cycles | Div | Repeats / Ramp | Time / Pace | Voice / Style | Range / Phrase |
| Groove and notes | Vel / Chance | Accent / Groove | Gate | Timing / Nudge | Pitch / Harmony | Length / Quant | Channel / Out | Random / Rate |
| Stem sound | Volume | Reverb | Pan | Custom | Custom | Custom | Custom | Custom |

Use **Cycle** to queue Main, Sparse, Lift or Fill at the next bar. **Div** sets the time per step. **Time** sets the gap between repeats. **Timing** offsets alternating steps and **Nudge** offsets the whole pattern. The bass has **Gate** for held note duration and **Pitch** for transposition. **Volume** is a stem trim with unity at the midpoint. The faders continue to mix their columns. Column 8 returns to the global knobs when you leave stem edit. The frame's tempo and harmony controls still apply across the track.

On patchable textures, the custom slots include **Pan Rate** and **Pan Amt**. The existing texture room control is displayed as **Reverb**, including the amount of echo already linked to it on some stems. In the player, pause and use **Save as track** to save an instrument copy with the stem balances and variations.

The dimmed positions reserve space for Cycle count, Voicing and Style, Range and Phrase, Groove selection, Harmony, Length and Quantize, Channel and Output, and Random and Rate. The current profiles work with the existing note pools and variation slots.

### Sequencer design

Torso's T-1 groups step count, pulses, rotation and repeats as ways to shape a phrase while it plays. It calls note duration Sustain and puts it with groove controls. Here, use **Gate Length** for a note's held duration and a voice-specific **Decay** for the audible envelope. The sequencer should support both prepared phrases and patterns that grow during a set. Variations belong to each stem, so the rest of the track can keep playing as a bassline develops. [Torso T-1 hardware interface](https://docs.torsoelectronics.com/t1/what-is-the-t1/t1-overview/hardware-interface/) · [T-1 Sustain](https://docs.torsoelectronics.com/t1/parameter-reference/groove/sustain/) · [T-1 Cycles](https://docs.torsoelectronics.com/t1/core-concepts/cycles/)

**Activity** needs to suit its source. For kick, layer optional hits around the anchor. For clocked hats or bass, increase or reduce the generated onsets or the optional hits in a prepared phrase. For texture events, adjust their event rate and expose grid controls when the texture is clocked. In 030, kick Activity leaves the four anchors in place and raises up to two quieter pickup hits. Hats and bass support full step and variation editing.

Finish the next round in this order.

1. Rehearse the Seq grid, Shift and the Mod bank on hardware. Check that hat Pulses, bass Gate, stem Volume and texture pan are easy to find by touch.
2. Try the layout on a lead and a layered chord stem. Use those voices to work out Voicing, Harmony and independent instrument levels.
3. Add variation chains within a stem and a common way of shaping clocked and free texture events. Keep the existing LFO bank available for shared movement across stems.

## Code boundaries

- The track declares which lane accepts a patch, with an ID, a label, and defaults. 030 declares this directly in its instrument file. 019 builds the same lane declaration from its Launchkey pad bank.
- `sc/lib/live-patch.scd` owns the IDs, ranges, normalized values, and their translation to the mixer. A hardware mapping supplies a parameter ID. The browser sends the same ID through the player's action endpoint. The mixer applies pan and intensity continuously, while the event generator consults the Event rate route before emitting notes.
- `sc/lib/instrument-edit.scd` maps fixed physical knob positions to each stem’s supported controls. `sc/lib/performseq.scd` applies phrase edits at the bar line and keeps the existing 16th-note transport. `start.instrument` stores the instrument state and variation recipes. Stem Volume uses `start.parameters` alongside the existing named patch values.
- The 030 pilot uses four shared LFOs with seven route slots each. Routing an LFO into another LFO, timing between grid positions, and saving shared LFO routes with the exported instrument are candidates for the next slice. Use the 030 reply route as the first example for a future event-routing model.
