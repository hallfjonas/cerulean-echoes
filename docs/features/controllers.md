# Controllers

## What it is

The live tracks are played with MIDI controllers: faders and knobs on one or two Novation Launch Control XL 3 (LC),
and keys, drum pads, a mod wheel and knobs on a Novation Launchkey MK4 25. MIDI is the signal a controller sends when
you move something. Every control sends a number from 0 to 127.

## When to use it

- Before you play a live track: to know what is plugged in and what each device does.
- When you load the control names onto the LC so its small display shows them.

## How

**Launch Control XL 3**
- Plug in one or two. The track finds every device with `LCXL3` in its name. No renaming is needed.
- Every LC gets the full layout. Mode 1 = the foundation (beat and bass), Mode 2 = the colour (chords and melodies).
  Column 8 is global in both modes. Every track uses the same controls; what each one does in a track shows in the
  player's Live page.
- In the player the LC runs in DAW mode: the player switches it on by itself, no Components work and no mode press.
  **Page ▲ / ▼ step through the modes** (next / previous, wrapping round; with two modes each switches to the other),
  each LC on its own (one can play Mode 1, the other Mode 2). The modes are named after the track's modes (Mode 1 =
  foundation, Mode 2 = colour).
- LEDs: the buttons and knob LEDs have the custom modes' colours. A knob LED glows brighter the higher its value; a
  top button glows as bright as its column's fader in that LC's mode, so after a mode switch you see where the
  faders of the new mode sit. Page ▲ / ▼ are lit, Play is green while the track plays, Record pulses red while it
  records.
- **Play** starts the track (stopped), resumes it (paused) or stops it; **Record** arms recording like key R.
- Screen: the track name and the mode's name; while a knob or fader moves: the column's name, the control's name and
  value, and the column's button 2 (`b2: lift`). On a stem track the surface below changes some of this.
- The player's MIDI panel lists each LC once with its mode (`mode 1 · foundation`); the Live view names the LCs on each
  mode next to its title. Quit the player: the LC is back in Custom Mode 1.
- The custom modes are the fallback, for other programs and an LC that lands in one: load
  `midi-layouts/lcxl3-mode1.syx` / `-mode2.syx` into Novation Components, slot 1 and slot 2. In a custom mode the
  slot picks the mode, and the panel shows the LC with `custom mode`.
- The Mode button cannot be locked. If
  Mode and another button are pressed together, the LC leaves its page; the player brings it back at once (that one
  press is lost) and asks every LC its mode every 2 s. An LC away longer than a bar shows "off its page" in the
  player's device list and on the other LC's screen.
- Mode alone opens the LC's mode picker: the bottom buttons turn blue and do nothing for the track, knobs and faders
  still play. The player cannot see it. Press Mode again to close it (pressing a bottom button also works: the LC
  comes back, that press is lost).
- For gigs: load the two `.syx` files into every custom slot (odd slots = Mode 1, even slots = Mode 2), so an LC
  that lands in a custom mode still plays the track, and cover the Mode button (tape or a cap).

**Surface on stem tracks** (every stem track; a hand-written track keeps Page ▲ / ▼ = mode and Pattern only)
- **Buttons.** Live by default: button 1 Pattern, button 2 add-on. **Hold Solo/Arm + button 1** solos a column, **hold
  Mute/Select + button 2** mutes it, both at the next bar. **Track ◀ ▶ switch Mode 1 / 2.** Solo/Arm always shines
  blue, Mute/Select red.
- **Macro banks.** Page ▲ / ▼ step the column buttons from Pattern to macro bank 1 and back: in a bank each of the
  16 buttons (column 8 too) starts a macro at the next bar, again stops it ([macros.md](macros.md)). The last page,
  Knobs, puts any of a stem's controls on its main knobs: hold a control's button and turn a lit knob.
- **Shift + button 2** selects a column for Edit (its knobs). A stem is swapped from a macro page: hold Swap (below).
- **Edit** (the column's bottom button pulses): Page ▲ / ▼ step the column's knob page (page 1 = the stem's three
  controls, page 2-3 = knob groups: Strip = low cut / pan / echo, filter, drive, envelope, rhythm), Track ◀ ▶ move to
  another column, Shift + Track ◀ sets the page back to its defaults, Shift + Track ▶ steps every column's page. The
  column keeps its page after Edit. The three knobs pulse between dark and their value's brightness; the screen shows
  each knob's name and a bar of its value across its range. Shift + button 2 again leaves.
- **Stem swap** (Browse, only while Swap is held on a macro page): the screen shows Category, Stem, Version (each stem's
  `displayName` and `displayVersion`) of the closest replacements, scrolled by the knobs 1-3 of the column you turn (Track ◀ ▶ = category, Page ▲ / ▼ = stem).
  Letting go of Swap confirms (swap at the next bar; on the playing stem nothing changes); the button above Swap pulses
  red and cancels. The category "back" holds the stem before the last swap. Only stems that fit the slot while the
  track plays and that the track's frame can play are offered.
- **Colours.** On the pattern page every column button is white. Top button: white as bright
  as its fader, yellow while soloed, dark while silent (muted, or another column soloed), flashing while a solo waits for
  the bar. Bottom button: white, red while muted, flashing while a mute waits. The small button (CC 104) has no LED; it opens the [binding page](bindings.md).
- Knob LEDs: one colour per row, brightness = value. Other schemes are in `~ce.knobColours`.
- Facts about the device: [lcxl3-daw-mode.md](../reference/lcxl3-daw-mode.md).

**Launchkey MK4 25** (optional)
- Keys play a sound that fits the track (a pad, a piano or a Rhodes).
- Drum pads (channel 10, notes 36 to 51) play 16 one-shot sounds: voice samples, hits, percussion.
- Mod wheel = the level of the keys, multiplied by the master. At 0 the keys are silent: move it up first.
- Knobs 1 to 8 = the sound of the keys and the one-shots. They mean the same in every track.
- If it is missing, its part stays silent.

**No controller**
- Use [auto-perform](auto-perform.md). It plays into a virtual controller named `LCXL3 Auto`. Its name contains
  `LCXL3`, so the track treats it like a real LC.

## Good to know

- **Last moved wins.** If two controllers move the same control, the one you touched last sets the value. Button
  presses count from all of them. Agree who plays which page.
- **Faders** have no motor, so after a mode switch, a macro or a binding a fader can sit away from its level. What a
  move does depends on the LC's page (every LC fader, Master too; the Launchkey mod wheel always has pickup):
  - **Pattern page**: Settings → Controllers → **Faders** picks it.
    - **pickup** (default): the fader does nothing until it meets the level, then takes over.
    - **jump**: the level jumps to the fader on the first move.
  - **Macro pages** (Ride, Build & drop, Break & return): always **set-point**. A move changes nothing in the sound,
    it only sets where the level should go; **LvlSet** glides every stem of the mode there in one press. Back on the
    pattern page with pickup, a fader you moved there waits to meet its level again.
  - The Live view shows three marks on a fader: the level (the filled bar), where a running glide takes it (a thin
    line inside) and where the physical fader sits when it is away from the level (a line across).
- **LFOs and swells** (a macro's, or your own from the LFO button) leave the value you set alone and swing around it.
  The knob's LED follows the swing on the LC; in the Live view the knob's arc and the fader's fill follow the swing (in
  the accent colour), and a tick on the knob's rim or a line across the fader marks your value.
- **Knob menus**: how far a knob turns per choice in the menus (a held macro's or LFO's knobs, Swap, the binding page):
  Settings → Controllers → **Knob menus**, 130 % by default (100 %: the choices spread over the knob's whole range).
- Controls not moved yet read their default (0 unless the stem or track says otherwise), and every stem must already sound good there.
- The keys have no note-off: each note rings for a fixed length that a knob sets, whatever time you hold the key.
- After renaming a device in macOS or plugging in a new one, restart Chrome fully, or the browser still sees the old
  names.
- Everything stays silent if no LC is found; the console shows a warning.
- If the player crashes, the LC can stay in DAW mode: switch it off and on again.
- The Launchkey has two ports. Only `Launchkey MK4 25 MIDI Out` is used, not the `DAW` one.

Detail: [midi-layouts/devices.md](../../midi-layouts/devices.md).

## Related

- [Live tracks](live-tracks.md): what the rows and columns mean
- [Player](player.md), [auto-perform](auto-perform.md)
- [Glossary](../reference/glossary.md)
