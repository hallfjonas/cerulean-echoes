# Rehearsal: automations on one LC

Device rehearsal for epic `automations-lc` (task 003). Tick a box when it works as written; write what is wrong next
to the line, it feeds the feedback round. Every macro and page is described in the
[macro manual](../../../docs/features/macro-manual.md): read a page's guide there before you play it.

## 0. Setup
- [ ] One LC XL 3 connected, Launchkey optional. Player started from `Cerulean Echoes.app` of this checkout
      (`curl -s localhost:8766/identity` names this branch)
- [ ] A stem track loaded: 017-lsd-fx-2 (richest) or 018-acid-tech-house (masterless). Play, faders up, a groove running
- [ ] Record on (key R) so the rehearsal can be listened to again; Save take on record stop on

## 1. Pages and lights
- [ ] Page ▲ goes Ride → Build & drop → Break & return → Pattern; Page ▼ goes back
- [ ] The screen names page and mode (`Ride M1`); Track ◀ ▶ switches the bank
- [ ] On the pattern page every column button is white (top as bright as its fader); yellow soloed, red muted, dark silent
- [ ] Every macro button lights in its intent colour (orange build, red hit, pink peak, yellow pattern, green in, blue out,
      cyan calm, blue-purple colour, white reset); Swap is its own blue, LFO light pink: purple and pink tell apart
- [ ] A pressed macro flashes while it waits for its bar, then its colour travels start → end; an open macro breathes
- [ ] The Live view shows the same bank and colours

## 2. Start, stop, configure
- [ ] Tap a macro: it starts at the next bar (or phrase for the phrase macros). The start follows the release: tap
      latency feels fine
- [ ] Tap it again: stops; a returning macro puts its controls back
- [ ] The screen counts a running macro (`drop 5/8`); open macros show `on`
- [ ] Hold a macro button, turn column 8 knob 1: length cycles own, 1, 2, 4, 8, 16, 32 bars (Shuffl, RegPat and the Pats
      also `open`); knob 2: intensity (the Pats and RegPat: every 1-8 bars). The knobs show the values. Holding never
      starts the macro; a tap does with those values
- [ ] Intensity: Pump at 100 %, then at 30 %: the duck goes from deep to barely there
- [ ] The macro keeps its own length and intensity for the next tap; another macro is unaffected
- [ ] Without a held button the two knobs are Fog and Thin as always

## 3. Ride page (does the description match what you hear?)
Mode 1:
- [ ] Spin (017: only congas 1:5 and clap 1:7 up, their Space knob near 30 %): the reverb tail grows and shrinks every
      2 bars, each its own phase; clearly audible at 100 %, subtle at 40 %
- [ ] Wander (017: pad 2:1 and lead 2:3 alone): brightness and space wander, the two apart; plainly at 100 %
- [ ] Pump (017: kick 1:1 with pad 2:1 and chords 2:2, the rest down): the pad and chords duck on every kick and swell
      back; the kick stays solid. Add hats 1:6: they pump too; add bass 1:4: it does not
- [ ] Shuffl: the drums' button 2 add-ons (fill, long hats, roll) play for 4 bars, then stop; with knob 1 at `open` they
      play until you press Shuffl again
- [ ] RegPat: drums and texture step their pattern together every 4 bars; knob 2 at 1 or 2 bars: faster; `open` keeps it going
- [ ] KckPat / BasPat / DrmPat / AllPat: the group's pattern button steps at the start and 8 bars later (AllPat every 4)
- [ ] LvlSet: on the Ride page move faders (nothing changes, the Live view shows a line where each sits), press LvlSet:
      the levels glide there (a thin line shows the target); a fader left alone stays
- [ ] KckCut / BasCut / DrmCut: cut on the phrase line or thrown into Space; second press brings them back
- [ ] KckCut, then LvlSet with the kick fader up: the kick stays out until KckCut is pressed again, then comes in at its new level

Mode 2:
- [ ] Call: lead and texture take turns every 2 bars, both back at the end
- [ ] Call groups: hold Call, touch knob 1 of two stems and knob 2 of another: the screen lists `1 … 2 …`; tap: group 1
      plays, group 2 is out, then they swap; stems in no group play on
- [ ] Call, still holding: Fog sets the length (try open), Thin the turn (`turn 1`); tap again: everyone back next bar
- [ ] Octave: bass and lead button 2 (octave, lift)
- [ ] Swell: Space up and back down, low end dry; hats and perc audibly wetter at the top (now up to +55 %)
- [ ] Breath: pads and texture rise and fall in turns
- [ ] Morph: row 3 drifts on every stem above the low end
- [ ] Tide: Brightness waves, stems out of phase (now ±30 %); the knob LEDs on the LC and dots on the Live view's knobs
      move with it, the arcs stay at your values (same for Swell, Pump, Spin, Wander, your LFOs)
- [ ] LvlSet (Mode 2 stems), PadPat / MelPat / FxPat, PadCut / MelCut / FxCut as in Mode 1

Faders:
- [ ] Settings → Faders offers jump and pickup only; it acts on the pattern page
- [ ] On a macro page a fader never changes the sound; back on the pattern page with pickup it waits to meet its level

## 4. Build & drop
Each at two lengths (own, then 16 or 4 bars) and two intensities (100 %, 50 %):
- [ ] Three drops: Drop, Drop+, and one of Hammer / Surge / Gap. Each lands on the one
- [ ] Two build-ups: Build (8 bars) and one of Tense / Roll / Riser. The colour heats toward the drop
- [ ] A full run: Tense or Drone 16 bars out, Build 8 out, Roll or Vortx for the last 4, Drop, Open or Climax to hold
- [ ] Stutr, Rush, Burst in the last bar before a drop
- [ ] Build: everything snaps back exactly on the one with a crash; Tension rises by 0.4 from where it was
- [ ] Riser: hold it, touch knob 1 of one stem, knob 3 of another: `long … short …`; tap it. The long stem rises
  from the start, the short one only in the last 2 bars; both land on the one. Without picks: the texture rises
- [ ] Drone the same way, at 50 % and at 100 % (the picked stems' Level all the way up)
- [ ] An LFO or swell on Fog (Rush, Stutr …): the Live view's Fog arc swings with it, in the accent colour
- [ ] Peak (open) holds until pressed again; Reset (Break & return, Mode 2) clears everything afterwards

## 5. Break & return
- [ ] Strip down: HatsOn, LastK, Peel, SoloPd, SoloLd
- [ ] Sit in a break: Hush, Cathed, Under, BrkDwn, Veil, Glow, Float
- [ ] Movement inside a break: Dive, Wash, Echo, Haze, Gate
- [ ] Back: Stack, Layer, Dawn, Fade+, Lift
- [ ] Ends: Fade-, Outro
- [ ] Reset: knobs to defaults, mutes and Break off, bindings released

## 6. Swap (bottom-right button)
- [ ] Hold Swap, turn a column's knobs 1-3: the screen shows Category, Stem, Version; the other columns keep sounding
- [ ] Release: the stem swaps at the next bar. Release without turning: nothing changes
- [ ] The button above Swap pulses red and cancels; the category "back" returns the stem before the last swap
- [ ] With two LCs: each has its own hold; a swap armed on the other LC moves as in Browse
- [ ] Bindings on the swapped column end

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

## 7b. Ride bottom row and the Knobs page
- [ ] Ride M1's bottom row: KckCut BasCut DrmCut PadCut MelCut FxCut side by side; AllPat, Shuffle, RegPat on Ride M2
- [ ] Page ▲ after Break & return: `Knobs M1`; the buttons are the mode's controls (Brightness, Space, each stem's knob 3,
  Low cut, Pan, Echo); Track ▶: `Knobs M2` lists Mode 2's
- [ ] Hold Echo: each stem's knob 3 lights at its echo, every other stem knob is dark; column 8 unchanged
- [ ] Turn a lit knob 3: Echo moves and stays there after letting go; the knob's own control (Punch …) keeps its sound
- [ ] Hold Punch: it shows on knob 3 again (from the background); turn it: Punch back, Echo to the background
- [ ] Hold Space and turn knob 1 or 3 of a stem: nothing happens (Space sits on knob 2)
- [ ] Swap that stem: its knobs are its own again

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
- [ ] Settings → Controllers → Knob menus: at 130 % (default) Swap's menu and a held macro's knobs step faster than at
      100 %; 200 % faster still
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
