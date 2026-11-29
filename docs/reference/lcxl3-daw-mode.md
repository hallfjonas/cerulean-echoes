# Launch Control XL 3: standalone mode and DAW mode

What the LC XL 3 sends in its two operating modes, what we measured, and what switching our setup to DAW mode would
mean. Source: Novation, *Launch Control XL 3 Programmer's Reference Guide* v1.0
([PDF](https://fael-downloads-prod.focusrite.com/customer/prod/downloads/launch_control_xl_3_programmer_s_reference_guide-pdf_en.pdf)),
page numbers below refer to it.

## Summary
- Today every track uses the LC XL 3 in **standalone (MIDI) mode** with two custom modes. In this mode the **Track ◄ ►,
  Page ▲ ▼, Record, Play, Solo/Arm and Mute/Select buttons send nothing**. Measured on 2026-11-21, and confirmed by the
  guide (p. 7). Novation Components cannot assign them in a custom mode.
- In **DAW mode** the LC adds two DAW pages (Mixer, Control). On a DAW page **every control** reports on `DAW Out`
  (Page, Track, Solo/Arm, Mute/Select, Record, Play, Shift, the 16 bottom buttons, knobs, faders), **every LED** takes
  a colour from the host, and the host can write on the **screen**. Measured on 2026-11-23 (below).
- DAW mode **with a custom mode active** is not enough: Page, Track, Solo/Arm and Mute/Select still send nothing and
  the custom-mode buttons keep their stored colours. Only Record, Play, Shift and the small button (CC 104) report.
- Since 2026-11-28 the SC engine runs every LC in DAW mode (below, "How the player runs the LC"); the custom modes
  are the fallback.

## Measured in standalone mode (2026-11-21)
Monitor: `sc/tools/midi-trace.scd` (every message from every MIDI input, with its port).
Device `LCXL3` (the colour LC), ports `MIDI Out` and `DAW Out`.

| Action | Seen |
|---|---|
| Knob, Mode 1 (row 2, columns 1 and 2) | CC 21 / CC 22, channel 1, `MIDI Out` |
| Knob, Mode 2 (row 1, column 1) | CC 61 (13 + 48), channel 1, `MIDI Out` |
| Track ◄ ►, Page ▲ ▼ in Mode 1 and Mode 2 | nothing, on either port; no change on the device |
| Components connecting | identity request / reply (sysex), no button data |

Novation Components: Track and Page cannot be selected in the custom mode editor.

## Standalone mode (what the guide says)
- The device powers up in standalone mode. The `DAW` interface is unused (p. 7).
- *"The Page, Track, Record, Play, Solo/Arm and Mute/Select buttons are unused in this mode. Shift and Mode provide
  access to menus and extended functionality, the rest of the surface output is configurable in … Components"* (p. 7).

## DAW mode (what the guide says)
| Topic | Detail | Page |
|---|---|---|
| Enable | note `9F 0C 7F` or sysex `F0 00 20 29 02 15 02 7F F7`, sent to the device's DAW port | 8 |
| Disable | note `9F 0C 00` or sysex `F0 00 20 29 02 15 02 00 F7` | 8 |
| On exit | the host should disable DAW mode to return the device to standalone | 9 |
| Spare buttons | *"all buttons, and surface elements not belonging to performance features (such as the Custom Modes) … report on the DAW In/Out interface only"*; buttons as CCs on channel 1, encoders and faders on channel 16, Shift on channel 7 | 9 |
| Modes | DAW Mixer and DAW Control are added next to Custom Modes 1-16 | 9 |
| Mode report / select | channel 7, CC 30: 1 = DAW Mixer, 2 = DAW Control, 6-9 = Custom 1-4, 18-29 = Custom 5-16; reported when the mode changes on the device, and settable by the host | 10, 17 |
| Encoders | absolute by default; each row can be relative (CC 69 / 72 / 73 on channel 7) | 10 |
| Faders | "DAW Fader Pickup" feature control (CC 70) | 17 |
| LEDs | colour per control (CC to the control's index, or RGB sysex) | 11-12 |
| Screen | configurable displays, text fields, a 128 × 64 bitmap | 13-15 |
| LED RGB | `01 53 <index> <R> <G> <B>` (0-127 each) for buttons and knob LEDs; the engine dims a knob LED with its value, as the custom modes do | 12 |
| Display targets | 05h-24h (5-36) = the temporary display of a fader / knob (its CC index), 35h = stationary display, 36h = global temporary display | 13 |
| Display config | `04 <target> <config>`: bits 0-4 arrangement (1 = name + text value, 2 = title + name + text value, 4 = name + the device's own number), bit 6 = shown by the device on every change, bit 5 = on touch (Shift + turn); 00h cancels, 7Fh shows | 13-14 |
| Display text | `06 <target> <field> <ascii>`, ASCII 20h-7Eh | 14 |
| Display timeout | ch 7 CC 113, 0-99 in tenths of a second (at least 1 s) | 17 |
| DIN out | no MIDI from the DIN outputs in DAW mode (we use USB only) | 8 |

Button numbers (the device picture on p. 9, confirmed by the tests): Page ▲ / ▼ 106 / 107, Track ◀ / ▶ 103 / 102,
Record 118, Play 116, Solo/Arm 65, Mute/Select 66, the small button next to Solo/Arm 104, Shift ch 7 CC 63 (Mode has no
CC); bottom buttons 37-44 / 45-52, knobs 13-36, faders 5-12 (the same numbers as our Mode 1).

## How the player runs the LC
Driver `sc/lib/lcxl3-daw.scd` (the custom-mode path: `sc/lib/lcxl3-custom.scd`, shared parts: `sc/lib/controls.scd`).

| Part | What happens |
|---|---|
| Connect (also plugged in later, 2 s scan) | `9F 0C 7F` to `DAW In`, Mixer page (ch 7 CC 30 = 1), device fader pickup off (CC 70 = 0), display timeout (CC 113); the LC's mode report starts it. No report within a second or no `DAW In`: DAW mode off again, the LC plays through its custom mode |
| Input | knobs and faders ch 16, bottom buttons ch 1, into today's control ids (CC 5-100): Mode 2 = + 48, column 8 through its alias; knob value scaling and fader pickup as in the custom modes |
| Mode per device | Page ▲ = next mode, Page ▼ = previous, wrapping round (Mode 1 = foundation, Mode 2 = colour; names from the track's `@mode` tags); a switch hands the faders over and sends the knobs their values in the new mode |
| Knob feedback | ch 16 on `DAW In`, with the device's numbers (Mode 2: − 48); never ch 1 (there CC 13-36 colour the knob LEDs) |
| LEDs | the custom modes' colours (knob rows 5 / 9 / 13, top buttons 25, bottom buttons 37); a knob LED as bright as its value, a top button as bright as its column's fader in the LC's mode (RGB sysex, down to 8 % at 0); Page ▲ / ▼ lit (palette 3); Play 21 playing / 23 stopped; Record 7 idle, pulsing 5 (ch 3) while recording |
| Screen | stationary display: track name, the mode's name, and on line 3 another LC that is off its page; a knob or fader's temporary display (config 62h: title, name, value): the column's name, the `@ctl` name + value, the column's button 2 (`b2: lift`). A move's value text and LED brightness go out at most every 30 ms, the latest only (the LC lags behind a stream of sysex) |
| Play, Record | the panel passes the press to the player, also while stopped: Play starts the track (stopped) or stops it, Record arms recording (key R; stopped: it starts with the next Play) |
| Other buttons | Track, Solo/Arm, Mute/Select, Shift, CC 104: passed to the UI as presses, no job yet |
| Mode press | auto-return on the mode report, a mode query every 2 s, the custom-mode port still plays while away; an LC away longer than a bar shows `off its page` |
| Persistent settings | encoder curve (CC 121) and global channel (CC 100) asked on start, set once if they differ |
| Player | the MIDI panel lists each LC once with its mode (`mode 1 · foundation`, `custom mode` in a custom mode); the Live view names the LCs on each mode. Auto-perform and takes are unchanged (OSC, same control ids) |
| Quit (engine exit, `ShutDown`) | `9F 0C 00`: the LC reports CC 30 = 6 and is in Custom Mode 1. After a crash: power cycle |
| Muted runs (`CE_SC_MUTE`, tests) | never switch a device or send it anything |
| Other programs (strudel.cc, Components) | never open the DAW port: the LC stays in its custom mode |

## Decisions
Made with the user while the engine moved to DAW mode (epic `lcxl3-daw-mode`, 2026-11-24 to 2026-11-29).

- **Switch first, jobs later** (2026-11-24): the move to DAW mode kept every track playing and feeling as before;
  jobs for the new buttons, LEDs and the screen were to come with the next plan. The rehearsal (2026-11-29) asked for
  a first set at once: Page ▲ / ▼ step through the modes and wrap, Play starts / stops, Record arms recording, top
  buttons as bright as their column's fader (the faders have no motor: after a mode switch the LEDs show where the new
  mode's faders sit), mode names from the track's `@mode` tags (foundation / colour, not player names), and the
  column's name and button 2 on the temporary display.
- **One driver per device kind** (2026-11-28): `lcxl3-daw`, `lcxl3-custom`, `launchkey-mk4` in `sc/lib/`; a driver
  turns MIDI into the engine's controls and the engine's output (knob positions, LEDs, screen) into MIDI. A new
  controller is a new driver.
- **Control ids stay the CC numbers 5-100** for knobs, faders and bottom buttons, so takes, auto-perform scripts, the
  web view and `@ctl` texts did not change. The other buttons go to the UI as named presses (`page-up`, `play`, …).
- **Knob value scaling, fader pickup and the mode-switch fader handover** stay as in the custom modes, behind the
  driver interface. The device's own fader pickup (CC 70) stays off: the engine does its own. Relative encoders: not
  used (only if a later plan needs them).
- **Mode per device, kept by the engine:** two LCs can be on different modes. Mode 2 = CC + 48 in the driver, column 8
  through the track's aliases.
- **Mode-press defence in layers** (the Mode button cannot be locked, guide pp. 16-17): auto-return on the mode report
  (measured back within 7 ms, only the press made with Mode is lost; a report equal to the wanted page is the LC's
  echo and is ignored, so a stream of reports cannot loop), a repaint after the return as a cheap safety net, the
  custom-mode port kept as the fallback while away, the mode query every 2 s as a watchdog, every custom slot loaded
  with the two modes, and a cover on the Mode button for gigs. Mode alone (the mode picker) is invisible to the host:
  that is why the cover and the loaded slots stay.
- **The engine is the only thing that talks to the LCs;** muted runs (`CE_SC_MUTE`, tests) never enable DAW mode or
  send anything to a device, so agents never move a user's controller.
- **Fallback first, deprecation after the rehearsal** (2026-11-28): the custom modes and their `.syx` files stay. After
  the approved two-LC rehearsal they are fallback only (`DEPRECATION.md`, 2026-11-29).
- **Screen and LED updates are coalesced** (rehearsal 2026-11-29): the LC falls behind a stream of sysex, so a move's
  value text and LED brightness go out at most every 30 ms, the latest value only.

## Risks and fixes
| Risk | Live impact | Fix |
|---|---|---|
| A press of Mode + a bottom button moves the LC to a custom mode | high, on stage | auto-return on the CC 30 report: back within 7 ms, costs only that press (measured 2026-11-28); see "Decisions" |
| Player or engine crashes without disabling: the device stays in DAW mode | low: custom modes keep working; the next power-up is standalone | disable on every exit; power cycle as manual reset |
| Fader pickup in DAW mode changes how faders report after a jump | none while off (default, measured 2026-11-28) | the engine sends CC 70 = 0 on connect |
| Custom-mode controls do not keep sending on `MIDI Out` in DAW mode | none: measured, they keep sending once a custom mode is selected (CC 30 = 6) | — |

## Measured in DAW mode (2026-11-23)
Device `LCXL3` (the foundation LC), five runs of a test script (`midi-trace.scd` plus messages to `DAW In`); one LC.

| Situation | Seen |
|---|---|
| Enable (`9F 0C 7F` to `DAW In`) | the LC jumps to a DAW page by itself; knobs and faders report on `DAW Out` ch 16, the track hears nothing |
| ch 7 CC 30 = 6 sent right after enabling | back in Custom Mode 1: knobs on `MIDI Out` as before (with DAW mode still on) |
| Mode + bottom button on the device | reported on `DAW Out` ch 7 CC 30 (Custom 1 = 6, Custom 2 = 7), plus CC 31 with the same value (meaning unknown) |
| Custom mode + DAW mode: Record, Play, Shift, CC 104 | report on `DAW Out` (buttons ch 1, press 127 / release 0; Shift ch 7 CC 63) |
| Custom mode + DAW mode: Page, Track, Solo/Arm, Mute/Select | **nothing**, pressed twice, slowly |
| Custom mode + DAW mode: LEDs | Record / Play colourable; custom-mode buttons keep their stored colours (palette CC and RGB sysex) |
| DAW page (CC 30 = 1 Mixer, = 2 Control; both the same) | every button reports (bottom 37-52, Page, Track, Solo/Arm, Mute/Select), press and release; knobs ch 16 13-36, faders ch 16 5-12 |
| DAW page: LEDs | every button and knob LED takes the palette colour sent (ch 1 CC <index> <colour>) |
| Screen | `F0 00 20 29 02 15 04 35 62 F7` (stationary display, three lines), `… 06 35 <field> <ascii> F7` per line, `… 04 35 7F F7` shows it: works |
| Disable (`9F 0C 00`) | the LC reports CC 30 = 6 and is back in Custom Mode 1 |

## Measured in DAW mode (2026-11-28)
Both LCs (the colour LC, `LCXL3 1`) and the Launchkey MK4 25, two runs of `sc/tools/lcxl3-daw-test.scd` (epic
`lcxl3-daw-mode`, task 001). The player pressed Play for the next phase and Record for "yes"; the log has every
message with its port and a time in ms.

| Question | Answer |
|---|---|
| Knob feedback on a DAW page | works: the host sent ch 16 CC 13 / 14 / 15 = 127 / 0 / 64, the first turn reported 126 / 1 / 65 (continues from the host's value, no jump) |
| DAW Fader Pickup (ch 7 CC 70) | default **off** (query reply 0, both LCs). On: fader 1 sent nothing until it passed the host's value (64; first report 65). Off: reports from the first move. The engine keeps it off (sends CC 70 = 0 on connect) |
| Which DAW page | Mixer (1) and Control (2) behave the same (every button, knob and fader reports, LEDs, screen); the engine uses **Mixer (1)** |
| Page ▲ / ▼, Track ◀ / ▶ | report on both pages (ch 1 CC 106 / 107, 103 / 102, press 127, release 0) and do not move the LC to another page or mode: free for Mode 1 / Mode 2 |
| Custom-mode colours | the `.syx` files store the same colours in both modes: knob rows 5 / 9 / 13, top buttons 25, bottom buttons 37 (palette indices). Painted on the DAW page (ch 1 CC <index> <colour>) they look the same as Custom Mode 1 and 2 (flipped every 4 s). Mode 1 and Mode 2 have no colour difference today |
| LED flash / pulse | possible on buttons and knob LEDs (not in the LC guide; the Launchkey guide's scheme): ch 2 CC <index> <colour> flashes between the static colour and that colour, ch 3 CC <index> <colour> pulses |
| Mode alone (tapped, held 3 s) | nothing reported, nothing changes on the LC |
| Mode + bottom button | reported at once on ch 7 CC 30 (top button 1 = 6, top button 2 = 7, bottom button 2 = 23) with CC 31 (usually the same value, once 18 next to 23). The button pressed with Mode is not sent as a press |
| Auto-return (CC 30 = 1 sent as soon as the report arrives) | the LC confirms with CC 30 = 1 within 3-7 ms; LEDs and screen text stay (no repaint needed, a repaint does no harm); later presses all arrive (5 of 5 taps, three times) |
| Moves while Mode is held | fader and knob moves report at once on DAW Out while Mode is held, with or without a following button: nothing lost, nothing delayed |
| Host sets CC 30 | the LC answers with a CC 30 report of the same value: an auto-return must ignore reports equal to the page it wants |
| Shift + Mode | opens the custom-mode settings menu (merge settings) also in DAW mode; Shift reports (ch 7 CC 63), no mode report; encoder curve and global channel unchanged |
| Mode query (ch 8 CC 30) | answered in DAW mode, on a DAW page and in a custom mode (reply ch 7 CC 30), both LCs: the watchdog can use it |
| Other queries in DAW mode | answered without `9F 0B 7F`: CC 70 = 0, CC 121 (encoder curve) = 1 medium, CC 100 (global channel) = 0 (ch 1); CC 113 (display timeout) = 40 (4 s) only after `9F 0B 7F` |
| Second LC | `LCXL3 1` behaves the same (queries, pages, flash / pulse, Mode + button, auto-return, moves while Mode is held) |
| Disable (`9F 0C 00`) | both LCs report CC 30 = 6 (Custom Mode 1) |

Mode-press defence on the device (018 playing, both LCs, `sc/tools/midi-trace.scd` beside the player, 2026-11-28):
the watchdog's query is answered every 2 s with CC 30 = 1; Mode + a button reported CC 30 = 6 and the LC was back on
the Mixer page 7 ms later. Mode alone (a tap) opens the LC's mode picker: the bottom buttons turn blue and pick a
mode, knobs and faders keep playing, and nothing is reported (the mode query still answers 1), so the host cannot
see it. Mode again closes it; a button picks a mode, which the auto-return undoes (that press is lost).

Setting from the host (phase `settings`, both LCs, 2026-11-28): ch 7 CC 121 = 2 and CC 100 = 1 took effect at once
(a query right after answered 2 / 1), and 1 / 0 set them back; a set sends no report by itself, only the query
answers. Not tested: whether the Shift + Mode menu can change them.

Repeat the test (another LC, new firmware): `sc/tools/lcxl3-daw-test.scd` (phase list and run command in its header;
`CE_DAW_TEST_ONLY` picks phases, `CE_DAW_TEST_LC` one LC). It switches the LCs (and the Launchkey for its phases)
into DAW mode, shows on the LC's screen what to do, and switches every device back at the end.

## Phase 2 surface: assumptions to measure (epic `lc-extended-controls`, task 001)
The surface layer (`sc/lib/lcxl3-surface.scd`) was built before device time. It uses the values below; each is one
constant in `sc/lib/lcxl3-surface.scd` (`~ce.surfColours`, `~ce.surfChan`), so a measurement that disagrees is a
one-line change. Measure with `sc/tools/lcxl3-daw-test.scd`, phases `touch`, `pulse`, `mode-leds`, `menu-text`:

```
CE_DAW_TEST_ONLY=touch,pulse,mode-leds,menu-text /Applications/SuperCollider.app/Contents/MacOS/sclang sc/tools/lcxl3-daw-test.scd | tee spike.log
```

| Question | Assumed (not measured yet) | Based on |
|---|---|---|
| Flash (a press waiting for the bar) | ch 2 CC <index> <palette colour> | measured 2026-11-28 (flash) |
| Pulse (the edited or armed column) | ch 3 CC <index> <palette colour>; the device's own speed | measured 2026-11-28 (pulse), speed not judged |
| Edit: target's top button | pulses in its role hue (palette, `surfColours.roles`) | FR19 |
| Browse: armed column | button 1 pulses green (21), button 2 pulses red (5) | FR19 |
| Mute/Select LED | Select = 3 (white), Mute = 5 (red), static ch 1 | DAW page LEDs take any palette colour (2026-11-23) |
| Solo/Arm LED | Arm = 45 (blue), Solo = 13 (yellow), static ch 1 | same |
| Small button (CC 104) | off (Macro is phase 3) | same |
| Knob touch (targeting T1) | not used: the surface needs no touch | — |
| Screen lines | three lines of up to 18 characters (path, item, meta) | stationary display (2026-11-23) |
| 128 × 64 bitmap list | not used | its sysex is not measured |

Checklist for the device session (both LCs, write the answers here with the date):
- [ ] `touch`: touching knob 1 and knob 9 without turning reports something (port, channel, CC)? If yes, T1 can be added.
- [ ] `pulse`: column 1 top button pulses blue; column 2 button 1 pulses green and button 2 red; column 3 top button
  flashes yellow on its green. Speed comfortable at 129 BPM?
- [ ] `mode-leds`: Mute/Select shows white and red, Solo/Arm blue and yellow, alternating every 2 s; small button lit.
- [ ] `menu-text`: all three lines readable, how many characters fit per line.
- [ ] Bitmap: worth a list view? (guide pp. 13-15; needs its own script).
