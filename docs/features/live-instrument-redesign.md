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
| Top 4 **Seq** | Open the phrase for the focused sequenced hats or bass. Press again to leave Seq. |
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

### Sound and Seq

Tap a stem pad to play or stop it. Hold it to edit **Sound**. In the browser, right-click a stem pad to keep its controls open and right-click it again to close them. To enter **Seq** on hardware, hold the sequenced hats or bass pad and press top button 4. In the browser, right-click that stem and then click **Seq**.

| Launch Control row | Sound | Seq |
| --- | --- | --- |
| 1 · Rhythm | Activity, Steps, Rotate, Repeats, Chance, Accent, Swing | Same positions and values |
| 2 · Detail | HPF, LPF, Pan, Pan Speed, Pan Depth, Reverb, Delay | Division, Repeat Spacing, Timing, Gate Length, Register, Voicing, Cycle |
| 3 · Stem | Volume first, then voice controls. Piano, Organ and Marimba are the planned House Chords example. | Same positions and values |
| Column 8 and faders | Global controls and column mix | Same assignments |

Volume starts at the midpoint, which plays the stem at its authored level. The lower half fades to silence and the upper half adds up to 3 dB. The column fader keeps mixing the whole column. Global stays in column 8 for this controller profile and can move to another surface later.

In 030, the sequenced hats and bass use the rhythm row. Gate Length works on bass. The texture pads have direct Pan, Pan Speed and Pan Depth. Existing voice controls appear where the stem supplies a usable binding. A texture’s combined room and echo control is labeled Space. The panel dims unassigned positions, including the planned dedicated filters and the advanced Seq controls beyond Repeat Spacing and Gate Length. 030 keeps its current global controls, including its masterless mix.

In Seq, Launchpad rows 1–2 show the sixteen steps. Tapping one adds or removes it from the selected variation. Row 8 selects **Main**, **Sparse**, **Lift**, or **Fill**. Tap to queue one for the next bar. Hold a variation pad to capture the most recently played phrase into that slot. Freeze holds the sounding phrase while you edit. Release Freeze to hear the pending changes. In the player, pause and use **Save as track** to save an instrument copy with the stem balances and variations.

### Sequencer design

Torso's T-1 groups step count, pulses, rotation and repeats as ways to shape a phrase while it plays. It calls note duration Sustain and puts it with groove controls. Here, use **Gate Length** for a note's held duration and a voice-specific **Decay** for the audible envelope. The sequencer should support both prepared phrases and patterns that grow during a set. Variations belong to each stem, so the rest of the track can keep playing as a bassline develops. [Torso T-1 hardware interface](https://docs.torsoelectronics.com/t1/what-is-the-t1/t1-overview/hardware-interface/) · [T-1 Sustain](https://docs.torsoelectronics.com/t1/parameter-reference/groove/sustain/) · [T-1 Cycles](https://docs.torsoelectronics.com/t1/core-concepts/cycles/)

**Activity** needs to suit its source. For kick, layer optional hits around the anchor. For clocked hats or bass, increase or reduce the generated onsets or the optional hits in a prepared phrase. For texture events, adjust their event rate and expose grid controls when the texture is clocked. In 030, kick Activity leaves the four anchors in place and raises up to two quieter pickup hits. Hats and bass support full step and variation editing.

Finish the next round in this order.

1. Rehearse switching Sound, Seq and Mod on hardware. Check that hat Activity, bass Gate Length, per-stem Volume and texture pan are easy to find by touch.
2. Connect consistent filters and sends, and add Division and pitch controls where the voice can use them. Try the same layout on one lead and a layered chord stem with independent instrument levels.
3. Add variation chains within a stem and a common way of shaping clocked and free texture events. Keep the existing LFO bank available for shared movement across stems.

## Code boundaries

- The track declares which lane accepts a patch, with an ID, a label, and defaults. 030 declares this directly in its instrument file. 019 builds the same lane declaration from its Launchkey pad bank.
- `sc/lib/live-patch.scd` owns the IDs, ranges, normalized values, and their translation to the mixer. A hardware mapping supplies a parameter ID. The browser sends the same ID through the player's action endpoint. The mixer applies pan and intensity continuously, while the event generator consults the Event rate route before emitting notes.
- `sc/lib/instrument-edit.scd` maps fixed physical knob positions to each stem’s supported controls. `sc/lib/performseq.scd` applies phrase edits at the bar line and keeps the existing 16th-note transport. `start.instrument` stores the instrument state and variation recipes. Stem Volume uses `start.parameters` alongside the existing named patch values.
- The 030 pilot uses four shared LFOs with seven route slots each. Routing an LFO into another LFO, timing between grid positions, and saving shared LFO routes with the exported instrument are candidates for the next slice. Use the 030 reply route as the first example for a future event-routing model.
