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
| Top 3 **Mod** | Open or close the modulation panel in the spectrum's area. The controller panels keep their size. |
| Side 3 **Couple** | Toggle Ticks → Metal replies. |
| Side 4 **Dove LFO** | Bypass or enable the new route. This keeps the chosen destination, speed, and strength. |
| Side 5 **Pan** | Toggle the existing Shimmer pan route. |
| Side 6 **Drift** | Toggle the existing Ticks and Metal pan route. |
| Side 7 **Filter** | Toggle the Sea Wind filter route. |

Cue **Dove** in Atmosphere, bring up the Atmosphere fader, and open **Mod**. The route has three destinations. **Pan** sweeps the stereo position around the base Pan setting. **Intensity** shapes the amplitude of the sounding texture without increasing its peak level. **Event rate** thins the texture's candidate onsets on their existing grid. At zero Strength it passes every candidate.

## Code boundaries

- The track declares which lane accepts a patch, with an ID, a label, and defaults. 030 declares this directly in its instrument file. 019 builds the same lane declaration from its Launchkey pad bank.
- `sc/lib/live-patch.scd` owns the IDs, ranges, normalized values, and their translation to the mixer. A hardware mapping supplies a parameter ID. The browser sends the same ID through the player's action endpoint. The mixer applies pan and intensity continuously, while the event generator consults the Event rate route before emitting notes.
- The pilot uses a single sine LFO per patched voice. General routing between voices, timing between grid positions, saving frozen phrases as named variations, and **Save as track** for instruments are candidates for the next slice. Use the 030 reply route as the first example for a future event-routing model.
