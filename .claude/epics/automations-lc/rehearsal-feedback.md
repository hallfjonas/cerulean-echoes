## General feedback
- *cut, should all be in the bottom row next to each other
- add a new macros page with brightness, space, punch, complexity, ... all of these things; hold + turn a stems knob assigns that filter/effect to that knob; the other effect survives but lives in the background of the stem; discoverability: if such a button is pressed, all knob LEDs that already implement this light up and show the resp. value; not-applicable knobs show no color; each stem can only apply it once; if a stem already implements it (but its in the background), we have to think what to do -- propose something here; list all elements on a macro page that apply to at least one stem in the set of stems of that LC mode; don't allow overriding the global knobs for now
-

# Rehearsal: automations on one LC

Device rehearsal for epic `automations-lc` (task 003). Tick a box when it works as written; write what is wrong next
to the line, it feeds the feedback round. Every macro and page is described in the
[macro manual](../../../docs/features/macro-manual.md): read a page's guide there before you play it.

## 0. Setup
- [x] One LC XL 3 connected, Launchkey optional. Player started from `Cerulean Echoes.app` of this checkout
      (`curl -s localhost:8766/identity` names this branch)
- [x] A stem track loaded: 017-lsd-fx-2 (richest) or 018-acid-tech-house (masterless). Play, faders up, a groove running
- [x] Record on (key R) so the rehearsal can be listened to again; Save take on record stop on

## 1. Pages and lights
- [x] Page ▲ goes Ride → Build & drop → Break & return → Pattern; Page ▼ goes back
- [x] The screen names page and mode (`Ride M1`); Track ◀ ▶ switches the bank
- [x] Every button lights in its intent colour (orange build, red hit, pink peak, yellow pattern, green in, blue out,
      cyan calm, purple colour, white reset); Swap is its own blue, LFO light pink (not the deep pink of the peak macros)
- [x] A pressed macro flashes while it waits for its bar, then its colour travels start → end; an open macro breathes
- [x] The Live view shows the same bank and colours

## 2. Start, stop, configure
- [x] Tap a macro: it starts at the next bar (or phrase for the phrase macros). The start follows the release: tap
      latency feels fine
- [x] Tap it again: stops; a returning macro puts its controls back
- [x] The screen counts a running macro (`drop 5/8`); open macros show `on`
- [x] Hold a macro button, turn column 8 knob 1: length cycles own, 1, 2, 4, 8, 16, 32 bars; knob 2: intensity. The knobs
      show the values. Holding never starts the macro; a tap does with those values
- [x] The macro keeps its own length and intensity for the next tap; another macro is unaffected
- [x] Without a held button the two knobs are Fog and Thin as always

## 3. Ride page (does the description match what you hear?)
Mode 1:
- [x] Spin: Space circles round the drums, each stem its own phase; second tap stops it
- [x] Wander: Brightness and Space drift, stems apart
- [x] Pump: everything above the low end ducks on every beat; kick, sub, bass solid
- [x] Shuffl: drum button 2 add-ons (roll, fill, open hats) fire once; pattern stays
- [x] OddPat: drums and texture change pattern every 3 bars, off the 4-bar grid
- [x] KckPat / BasPat / DrmPat / AllPat: patterns step on the phrase
- [x] KckSet / BasSet / DrmSet: press, move faders, press again: levels glide; column 8 knob 3 sets the glide while armed
- [x] KckCut / BasCut / DrmCut: cut on the phrase line or thrown into Space; second press brings them back

Mode 2:
- [x] Call: lead and texture take turns every 2 bars, both back at the end
- [x] Octave: bass and lead button 2 (octave, lift)
- [x] Swell: Space up and back down, low end dry
- [x] Breath: pads and texture rise and fall in turns
- [x] Morph: row 3 drifts on every stem above the low end
- [x] Tide: Brightness waves, stems out of phase
- [x] PadSet / MelSet / FxSet, PadPat / MelPat / FxPat, PadCut / MelCut / FxCut as in Mode 1

## 4. Build & drop
Each at two lengths (own, then 16 or 4 bars) and two intensities (100 %, 50 %):
- [x] Three drops: Drop, Drop+, and one of Hammer / Surge / Gap. Each lands on the one
- [x] Two build-ups: Build (8 bars) and one of Tense / Roll / Riser. The colour heats toward the drop
- [x] A full run: Tense or Drone 16 bars out, Build 8 out, Roll or Vortx for the last 4, Drop, Open or Climax to hold
- [x] Stutr, Rush, Burst in the last bar before a drop
- [x] Peak (open) holds until pressed again; Reset (Break & return, Mode 2) clears everything afterwards

## 5. Break & return
- [x] Strip down: HatsOn, LastK, Peel, SoloPd, SoloLd
- [x] Sit in a break: Hush, Cathed, Under, BrkDwn, Veil, Glow, Float
- [x] Movement inside a break: Dive, Wash, Echo, Haze, Gate
- [x] Back: Stack, Layer, Dawn, Fade+, Lift
- [x] Ends: Fade-, Outro
- [x] Reset: knobs to defaults, mutes and Break off, bindings released

## 6. Swap (bottom-right button)
- [x] Hold Swap, turn a column's knobs 1-3: the screen shows Category, Stem, Version; the other columns keep sounding
- [x] Release: the stem swaps at the next bar. Release without turning: nothing changes
- [x] The button above Swap pulses red and cancels; the category "back" returns the stem before the last swap
- [?] With two LCs: each has its own hold; a swap armed on the other LC moves as in Browse
- [?] Bindings on the swapped column end

## 7. LFO button (Build & drop M1 and Break & return M1, top left)
- [ ] Hold LFO: the screen shows `LFO sine 4 bars 20%`; column 8 knobs 1-3 show Rate, Depth, Shape
- [ ] Turn them: Rate 1/4 bar to 32 bars, Depth 0-50 %, Shape in five zones; the screen follows
- [ ] Still holding, move a stem's knob 1: the knob does not move, an LFO starts at the next bar, the screen names it
- [ ] Same for knob 2, knob 3 and the Level fader. After letting go the fader needs to meet its value again (pickup)
- [ ] Change the setting, then move another control: it gets the new setting; the first LFO is unchanged
- [ ] Move the first control again with the setting changed: its LFO is replaced, not doubled
- [ ] Release the button: nothing starts or stops
- [ ] The 9th LFO at once is refused with a message (cap of 8)
- [ ] A macro's LFO on the same control (Tide on Brightness) keeps running beside yours
- [ ] Fader 8 (Master) and column 8 knobs act as the setting, not as targets

## 8. Binding page (small button)
- [ ] It lists every running binding with its source (hand, track, macro name); Page ▲ / ▼ pick one
- [ ] The shown control pulses; Mute/Select releases the binding and the control returns to its base
- [ ] A sine on a column's Level, seen and released from the LC
- [ ] Your LFOs from section 7 are listed and can be released

## 9. Auto-perform and takes
- [ ] An auto-perform script with macro steps plays them at the right bars (`node trajectory/check-perform.mjs` first)
- [ ] A take recorded on the LC replays with its macros, Swap and LFOs; `node trajectory/check-replay.mjs <track>`

## 10. Player
- [ ] Hovering a macro button in the Live view shows its summary in the sidebar; Swap and LFO show their tooltip
- [ ] A click on a macro button starts it with its configured length and intensity

## 11. Keyboard or Launch Control (Live sidebar, Control)
- [ ] With the LC plugged in, Control shows Launch Control; arrows and `[` `]` `\` do nothing; the LC drives
- [ ] Pick Keyboard: the LC screen says `keyboard control`, its buttons and knobs do nothing; ↑ ↓ continue from the
      LC's macro page and mode
- [ ] Pick Launch Control: the LC continues from where the keys were; the colours match the Live view
- [ ] Unplug the LC: Control switches to Keyboard by itself, Launch Control greys out; plug it back in: the LC drives
- [ ] With two LCs: unplugging one keeps LC control, unplugging both hands over to the keys

## 12. After the session
- [ ] `npm test`, `npm run verify-sc`, `npm run path-lint` (in `tools/`); report the test duration
- [ ] The SC tests written for this epic (configure, binding page, Swap, LFO) have run in CI
- [ ] Fill in the feedback list below, then the next round

## Feedback list (second round)
| Where | What felt wrong or missing | Idea |
|---|---|---|
| | | |

## Feedback list (third round, Break & return and the peak macros)
| Where | What felt wrong or missing | Done |
|---|---|---|
| Peak / Rave | very similar | Rave out of the banks; Peak stays |
| Open | not clear what it does | it opens Fog and Thin, which start at 0: out of the banks |
| Reset | powerful, belongs everywhere | button 8 (above Swap) on every page and mode |
| HatsOn | does not turn off | a stop now takes back every macro's mutes and solos; HatsOn is open by default, a length ends it |
| LastK | everything but the kick off, Stack could not bring it back | Stack brings in stems a solo silenced; LastK sits with Outro as a set ending |
| SoloPd / SoloLd | cue time instead of intensity | knob 2 is the cue: own, 1, 2, 4, 8 bars (HatsOn too) |
| Peel | pick the stems and their order; fade or drop | hold, touch the stems' knobs in order; knob 2: drop / fade (fade: each after the one before) |
| Hush, Fade+, Fade- | target specific stems | hold, touch the stems' knobs: they act on those together; Fade- mutes them with their Level back |
| Cathed, Under, Glow, Radio | boring, or one control does it | out of the banks |
| Wash, Haze | 100 % should take Space all the way up | 100 % takes Space to the top (Haze climbs, then jumps) |
| Echo | default too short | 2 bars, the tail fades over 1 |
| Layer vs Stack | both needed? | the same move at another pace: Layer out of the banks |
| Outro vs Fade- | both needed? | Fade- now fades picked stems; Outro is the end of the set |
| BrkDwn, Veil, Float, Gate | fun / OK / super nice / sometimes nice | kept |
