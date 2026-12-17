# Live mode

## What it is

Live mode is playing a track by hand. You open a track in the [player](player.md), press Play, and shape the sound with
the knobs, faders and buttons of a Launch Control XL 3 (LC). This page is the guide to everything you can do there. It
is written for the stem tracks (the tracks with a `.track` file, like 018-acid-tech-house). Older hand-written tracks
have fewer features; the page says where.

You do not need a controller to try it: the Live page in the player has the same controls on screen, and
[auto-perform](auto-perform.md) can play a track for you.

## The big picture

```
   Launch Control XL 3          Player (Live page)              SuperCollider
   knobs, faders, buttons  -->  shows what you do        -->    makes the sound
   screen + lights         <--  (the same controls)      <--    (the track)
```

- The LC is the instrument. Its screen and lights show what is going on.
- The Live page shows the same thing on your computer. You can click and drag there too.
- Every LC you plug in gets the full layout. Two LCs share all values: the last move wins.

## The layout of the LC

A track has 8 columns. Columns 1 to 7 are the parts of the music (kick, bass, hats, pad, and so on). Column 8 is
global: it changes everything at once.

```
          col 1   col 2   col 3   col 4   col 5   col 6   col 7  | col 8 (global)
 knob 1   (   )   (   )   (   )   (   )   (   )   (   )   (   )  | (Fog)
 knob 2   (   )   (   )   (   )   (   )   (   )   (   )   (   )  | (Thin)
 knob 3   (   )   (   )   (   )   (   )   (   )   (   )   (   )  | (Tension)
 fader     | |     | |     | |     | |     | |     | |     | |    |  | | Master
 button 1 [    ]  [    ]  [    ]  [    ]  [    ]  [    ]  [    ]  | [Chapter]
 button 2 [    ]  [    ]  [    ]  [    ]  [    ]  [    ]  [    ]  | [Break]
```

The same rows mean the same thing in every track:

| Control | What it does |
|---|---|
| Fader | How loud this part is |
| Knob 1, 2, 3 | The sound of the part. Each stem names its own three knobs (for example Brightness, Space, Octave). |
| Button 1 (top) | Next pattern, at the next bar |
| Button 2 (bottom) | A special move while held (a riser, an echo throw), or whatever the part names it |

Things happen on the beat. A pattern change waits for the next bar. A knob changes the sound at once.

## Two pages: Mode 1 and Mode 2

Mode 1 is the foundation (beat and bass). Mode 2 is the colour (chords and melodies). Both use columns 1 to 7.

```
   Mode 1 (foundation)   <-- Track ◀  Track ▶ -->   Mode 2 (colour)
   kick  perc  hats  clap  sub  bass                 keys  chords  pad  lead  texture  fx
```

- Press **Track ◀** or **Track ▶** to switch. Each LC has its own mode, so one person can play Mode 1 and another
  Mode 2.
- Column 8 works in both modes.

## Start, stop, record

- **Play** starts or resumes the track, or stops it while it plays. It is green while the track plays.
- **Record** saves what you play as a sound file (it pulses red while it records). Recordings go to `recordings/`.
- **Audience mic** (Settings): pick a mic and the recording also catches the room (the crowd, the cheers), mixed with
  the music. You don't hear it unless you press **Mon** (use headphones: on speakers it can howl). Set its Level so the
  meter moves but stays out of the red. The mic button next to Record (lit while a mic is on) opens the same choice in
  the sidebar, and with a mic: Level, **M** (mute: no mic in the recording), **S** (solo: only the mic in the
  recording), **Mon** and its meter. If the mic starts to howl (feedback), the player cuts out just that ringing
  frequency and the monitor plays on; only if that does not stop it does Mon switch itself off. Set the mic's gain on
  your audio interface low enough that the meter stays out of the red with Level in the middle.
- Everything starts quiet. Raise the master fader in column 8 first.

## Column buttons: Pattern, solo and mute

```
   Pattern (the start)                    held Solo/Arm / Mute/Select
   +--------+                             +--------+
   | button1| next pattern                | button1| hold Solo/Arm: SOLO this part
   | button2| special move (add-on)       | button2| hold Mute/Select: MUTE this part
   +--------+                             +--------+
```

- **Mute** silences a part. **Solo** keeps only that part (the others go quiet). Both happen at the next bar, so
  they stay in time. While they wait, the button flashes.
- Do it again to bring a muted part back, or to end the solo.
- **Page ▲ / ▼** switch between Mode 1 and Mode 2.
- **Shift + button 1** of a column arms it for a stem swap (see [Swap a stem](#swap-a-stem)).

### What the lights tell you

```
   Top button (above the fader)            Bottom button
   white, as bright as its fader           white  = playing
                                           red    = muted
                                           flash  = a mute is waiting for the bar
   yellow = soloed                         pulse  = you are editing this part
   dark   = silent (muted, or others solo)
   flash  = a solo is waiting for the bar
```

Every button is white unless muted or soloed.

## More knobs per part: pages

Every part has more than three knobs. They are on **pages**. You always start on page 1.

```
   page 1   the three knobs of the stem (Brightness, Space, ...)
   page 2   a group of extra knobs, for example Strip: low cut, pan, echo
   page 3   another group, for example Filter, Drive, Envelope or Rhythm
```

Groups of extra knobs:

| Group | What the knobs do |
|---|---|
| Strip | Take away low tones (low cut), move left or right (pan), send to echo |
| Filter | Open or close the sound, and how sharp the filter is |
| Drive | Make the sound rougher or louder |
| Envelope | How fast each note starts and how long it fades |
| Rhythm | Play fewer notes (hits), swing the off-beats |

### Edit: choose the page of a part

**Shift + button 2** of a column starts **Edit** for that part. Its bottom button pulses.

```
   in Edit:
   Page ▲ / ▼               next / previous page of this part
   Track ◀ / ▶              move to the next part
   Shift + Track ◀          put this page back to its defaults
   Shift + Track ▶          step the page of every part
   Shift + button 2 again   leave Edit
```

- The three knobs of the part pulse (from dark to their set brightness).
- The screen shows the names of the three knobs and a bar for each value:

```
   +------------------+
   | lowcut [==#------]|     # = where the knob is
   | pan    [====#----]|     the bar is the range of the knob
   | echo   [#--------]|
   +------------------+
```

- The part **keeps its page** when you leave Edit. The knobs of that page stay yours in Play.
- A knob starts at its **default**. A default is where a knob sounds good. A track can set its own defaults, and a
  reset takes the knob back there.

## Swap a stem

A stem is one part as a file (for example "kick 909 punch"). You can swap a part for another stem while the track plays.

**Shift + button 1** of a column **arms** it. The screen shows the swap menu, and the part's knobs scroll it:

```
   +------------------+
   | kick 2/6         |   knob 1   Category   (kick, perc, hats, ... or "back")
   | 909 kick 1/3     |   knob 2   Stem       (its display name; the closest ones first)
   | gap 2/2          |   knob 3   Version    (its display version; "now" on the playing one)
   +------------------+
```

- Turn a knob to move through its row. A new category starts at its first stem.
- You can also use **Track ◀ / ▶** (category) and **Page ▲ / ▼** (stem).
- The menu opens on the stem that plays now ("now"). The category **back** holds the stem you had before your last swap,
  so you can undo.
- **Button 1** of the armed column confirms (it pulses). The new stem starts at the next bar. If you did not change
  anything, nothing happens.
- **Button 2** of the armed column (it pulses red), or a tap on Solo/Arm, leaves without a change.
- Only stems that fit the part while the track plays, and that the track's frame can play, are listed.
- The track file never changes. On the Live page you can **Save as** a new track with the stems that play (and with the
  knob positions: "Save as with knobs").

## The global column (column 8)

| Control | Name | What it does |
|---|---|---|
| Knob 1 | Fog | clear to muffled |
| Knob 2 | Thin | full to thin (low tones fade) |
| Knob 3 | Tension | a build-up: more echo and room, filters open |
| Fader | Master | the volume of everything |
| Button 1 | Chapter | the next mood or chord progression |
| Button 2 | Break | first press: the low end goes out; second press: all back |

## The screen of the LC

```
   Play:    track name          Edit:    names + bars of      Swap:    category
            mode name                    the 3 knobs                   stem
            (notes)                                                    version
```

- When you move a knob or fader in Play, the screen shows the part's name, the knob's name and its value.
- When you are away from your page, another LC shows "off its page".

## Launchkey MK4 25 (optional)

- **Keys** play a sound that fits the track.
- **Drum pads** play 16 one-shot sounds.
- **Mod wheel** is the volume of the keys. At 0 the keys are silent: move it up first.
- **Knobs 1 to 8** shape the keys and the one-shots.

## Computer keyboard

The computer keyboard is one more Launch Control. It has its own mode and Edit part, like a second LC, and
works with the same rules. Click the Live page (or the player) first so the keys reach it.

**Keyboard or Launch Control.** Only one of them drives at a time. Pick which one in **Settings → Control**:
- The first track you load decides: with a Launch Control plugged in, the LC drives, else the keyboard. The keys do
  nothing while the LC drives, and Alt + click is a plain click.
- Change it there at any time, also while nothing plays; the next track keeps it.
- With **Keyboard**, the LC's screen says `keyboard control` and its buttons, knobs and faders do nothing.
- Plugging an LC in or out never changes the choice. With **Launch Control** and no LC plugged in, nothing drives
  the surface: pick **Keyboard**.
- A switch hands over the knob pages and the mode, so the new side goes on where the other one was. Held buttons
  and Edit end. The LC's faders need to meet their values again (pickup).

| Key | LC button | What it does |
|---|---|---|
| ← → | Track ◀ ▶ | Mode 1 / 2; in Edit the next part; in the swap menu the category |
| ↑ ↓ | Page ▲ ▼ | Mode 1 / 2; in Edit the next page of knobs; in the swap menu the stem |
| Shift (hold) | Shift | Shift for the next click (Shift + click on button 1 arms a swap) |
| `[` (hold) | Solo/Arm | Click button 1 of a part to solo it |
| `]` (hold) | Mute/Select | Click button 2 of a part to mute it |

- **Edit:** Alt + click on a part's button 2 starts Edit (on the LC: Shift + button 2). Then ↑ ↓ and ← → work as in Edit above.
- A strip at the bottom left of the Live page shows what the keyboard holds and the screen's lines whenever it is not in Play.
- The keys do not touch the piano keys of the Launchkey row (A W S E …): arrows, Shift, `[` and `]` are free.
- Letting go of the window (clicking elsewhere) lets go of every held key.

## No controller? Use the Live page

- Click and drag the controls on the Live page. The page shows the pages, mutes, solos, Edit and Swap of your LC.
  The [computer keyboard](#computer-keyboard) steps the pages and holds Solo and Mute.
- Click a part's name to open the stem drawer and swap a stem with the mouse.
- [Auto-perform](auto-perform.md) plays a script of moves. A script can turn page knobs, mute, solo, reset a page and
  swap a stem too. A **take** records what you play, so you can play it again.

## Quick start

1. Open a stem track in the player and press Play. Raise the master fader (column 8).
2. Bring in a part with its fader. Turn its three knobs. Press button 1 for the next pattern.
3. Hold **Mute/Select** and press the hats' button 2. Do it again to bring them back.
4. **Shift + button 2** on a column. Press Page ▲ to see more knobs. Turn them. Leave with Shift + button 2.
5. **Shift + button 1** on a column and turn its knob 2 to see other stems. Button 1 swaps.

## Good to know

- Last move wins, if two controllers move the same control.
- Knobs and faders in Mode 2 are separate from Mode 1. Moving a fader in one mode does not move it in the other.
- A fader has pickup: after a mode switch, a fader does nothing until you move it to the value it has. Settings →
  Controllers → Faders changes this ([controllers](controllers.md)).
- Solo and mute wait for the bar on purpose. If nothing seems to happen, wait one bar.
- If the LC shows no lights or the wrong page, press Mode again or restart the player.

## Related

- [Controllers](controllers.md): setting up the LC and Launchkey
- [Stems](stems.md): the stem files, pages and defaults
- [Live tracks](live-tracks.md): the tracks and what their rows mean
- [Player](player.md): the Live page and settings
- [Auto-perform](auto-perform.md): play without hardware
- [LC DAW mode](../reference/lcxl3-daw-mode.md): measured facts about the device
