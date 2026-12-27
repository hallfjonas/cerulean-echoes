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
- The player’s **Controllers** list shows each LC’s current mode. Turn a knob to see which controller moved. If two
  controllers report the same name, the list identifies their inputs separately by port and ID. Quit the player to
  return the LC to Custom Mode 1.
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
- **Page ▲ / ▼** switch Mode 1 / 2 too.
- **Shift + button 1** arms a column for a stem swap, **Shift + button 2** selects it for Edit (its knobs).
- **Edit** (the column's bottom button pulses): Page ▲ / ▼ step the column's knob page (page 1 = the stem's three
  controls, page 2-3 = knob groups: Strip = HPF / pan / delay, filter, drive, envelope, rhythm), Track ◀ ▶ move to
  another column, Shift + Track ◀ sets the page back to its defaults, Shift + Track ▶ steps every column's page. The
  column keeps its page after Edit. The three knobs pulse between dark and their value's brightness; the screen shows
  each knob's name and a bar of its value across its range. Shift + button 2 again leaves.
- **Stem swap** (Browse; the armed column's buttons pulse): the screen shows Category, Stem, Version (each stem's
  `displayName` and `displayVersion`) of the closest replacements, scrolled by the armed column's knobs 1-3 (Track ◀ ▶
  = category, Page ▲ / ▼ = stem). Button 1 confirms (swap at the next bar; on the playing stem nothing changes), button 2
  or a tap of Solo/Arm leaves. The category "back" holds the stem before the last swap. Only stems that fit the slot while the
  track plays and that the track's frame can play are offered.
- **Colours.** Every column button is white. Top button: white as bright
  as its fader, yellow while soloed, dark while silent (muted, or another column soloed), flashing while a solo waits for
  the bar. Bottom button: white, red while muted, flashing while a mute waits.
- Knob LEDs: one colour per row, brightness = value. Other schemes are in `~ce.knobColours`.
- Facts about the device: [lcxl3-daw-mode.md](../reference/lcxl3-daw-mode.md).

**Launchkey MK4 25** (optional)
- Keys play a sound that fits the track (a pad, a piano or a Rhodes).
- Drum pads (channel 10, notes 36 to 51) play 16 one-shot sounds: voice samples, hits, percussion.
- Mod wheel = the level of the keys, multiplied by the master. At 0 the keys are silent: move it up first.
- Knobs 1 to 8 = the sound of the keys and the one-shots. They mean the same in every track.
- If it is missing, its part stays silent.

**Launchpad X / mini MK3** (optional, for tracks that play it)
- The engine switches it to Programmer mode. At every song start it does so again and sends all colours. A track plays it with its own hooks (`lpPress`, `lpLeds`, `lpView`,
  `sc/lib/launchpad-x.scd`); a stem track's frame can bring them (`sc/lib/stemtrack.scd`). The instrument
  (`sc/lib/instrument.scd`) is the main way to play it; what every Launchpad track shares is in `sc/lib/lp-grid.scd`.
- The round top buttons mean the same in every track that uses them: 1 impulse, 2 freeze, 3 mod (the LFO bank),
  4 seq (the pattern knobs; 16 steps on rows 7 and 8), 5 shift (hold), 6 capture, 7 suggest. What is printed
  on a Launchpad X, left to right: ▲ ▼ ◀ ▶ Session Note Custom Capture MIDI, so shift is **Session** and capture is
  **Note**, suggest is **Custom**; Capture MIDI has no job. An instrument with a permanent step
  grid (021) uses 1 and 2 for the previous / next pattern instead, and 6 (Note) for build. The view shows only the ones a track uses.
- `021-launchpad-awakening`: the Launchpad track. It plays like `030-sequencer-rehearsal` (stems as variants, mod, the
  LFO bank) and the Launchkey knobs 1 to 7 follow the sound you tapped or selected last on the Launchpad (its three
  knobs, then its page knobs), as `019-lsd-opus-lp` did for its stems. A drum pad that has the knobs keeps them. An
  instrument turns this on with `"lkFollow": true`.
- 021's **step grid** (`"seqGrid": true`): rows 7 and 8 always show the 16 steps of the pad tapped last, with a running
  light. Shift + tap picks a pad without switching it (with the pattern feedback drawer open: marks it for new sounds). Kick, ghost, closed hat, open hat, shaker, low perc, mid perc,
  sub and the seq bass are sequenced: tap a step to add or remove it. Any other pad shows what
  it last played. Seq opens the pattern knobs of the pad on the grid; while it is on, a pad without a sequencer only plays
  and the grid stays. Top buttons 1 / 2 (▲ / ▼), and Cycle on the LC
  with Seq on, show the pad's other patterns. For the pump sub and the clap they step the patterns of their stem, shown
  by name in the status line.
- **Nothing on the grid plays before you send it.** Another pattern, a tapped step and a turned pattern knob only change
  the grid; the old pattern plays on. This is an *active change*: its pad pulses, and it stays active while you work on
  other pads, until you send or cancel it. The pad on the grid is white. The buttons on the right:

  | Button (printed) | Job | Light |
  |---|---|---|
  | Send A | sends the change of the pad on the grid: it plays from the next bar | pulses: something to send |
  | Send B | sends every active change, all from the same bar | pulses: any pad has one |
  | Stop Clip | cancels the change of the pad on the grid (Shift + tap picks a pad without switching it); held with nothing to cancel, it drops an edit that plays but is not stored | bright: something to cancel |
  | Record Arm | stores what the grid shows as a new pattern of that pad, sent or not | flashes: something to store |

- With **Pattern feedback** open in the player, the pads of one column are new sounds with a pattern each, or six patterns of one sound: tap one
  to play it from the next bar, alone or together with the others; with Column chosen there, every pad has one stem of a drawn column and a tap switches it on or off ([Pattern feedback](pattern-feedback.md)).
- The same buttons with Shift (Session) held keep their older jobs: Send A couple, Send B dove LFO, Stop Clip pan.
- **Your own patterns:** every sequenced pad has 16 places; Record Arm fills the next empty one. Storing never changes what
  you hear. Only storing keeps an edit: sending another pattern drops it at the bar line. Shift + Record Arm overwrites
  one of your own patterns, never the track's. They are written to
  `021-launchpad-awakening-patterns.json` beside the instrument file (commit it to keep them).
- **Suggest** (top button 7, printed Custom) shows four new patterns for the sequenced pad on the grid. ▲ / ▼ step them.
  As any pattern on the grid, one plays only when you send it (Send A), and Record Arm stores it as your own. Suggest
  again shows the stored pattern the sound came from; once more, four new ones.
- **Button 1 of an LC column** (a tap) opens the column's patterns on the Launchpad's right column, from calm at the top to
  busy; it changes nothing else. The button turns yellow. While the list is open, mood, home and the chords are not
  there: tap the same button to get them back, or another column's button for that column's list.
- **Tap a pattern** in the right column: every pad of the column shows its part, also those that are off. The pattern on
  show pulses, the one that plays is bright. **Send B** plays it from the next bar; Send A or Stop Clip decide one pad.
  A tap on the pattern that plays takes the pick back. A pad stays off until you tap it. ▲ / ▼ go to a pad's own patterns.
- The lists are in the instrument file (a column's `"sets"`: name, then slot → pattern name from `sc/lib/seqbank.scd`, or
  a stem's own pattern label; at most 6). `"startSet": 3` starts the track on the third one (low 3, tops 4):

  | Low | Kick | Ghost | Sub |
  |---|---|---|---|
  | 3 fifth | 4/4 | 3 | fifth |
  | 3 straight | 4/4 | 3 | straight |
  | 4 straight | 4/4 | 4 | straight |
  | 4 fifth | 4/4 | 4 | fifth |
  | 3+4 straight | 4/4 | 3+4 | straight |
  | 3+4 groove | 4/4 | 3+4 | groove: a short early fifth on beat 2, a long one before the bar line |

  | Tops | Closed hat | Open hat | Shaker | Clap | Low and mid perc |
  |---|---|---|---|---|---|
  | sparse (the start) | 8ths | off-beat | off-beat | 2 and 4 | sparse |
  | groove | 8ths | off-beat, slight groove | off-beat, its own slight groove | 2 and 4 | groove |
  | busy | 8ths | off-beat, slight groove | off-beat, its own slight groove | groove | busy |
  | 16ths | soft 16ths, accents off the beat | off-beat | 16ths | groove | straight |

  Bass, melody and harmony have two **progressions** each, `prog 1` and `prog 2`: not a rise in energy but two tracks to
  play with the same low and tops. Within one, every sound fits every other, so bring them in and out in any grouping.

  | | prog 1 (the start) | prog 2 (darker) |
  |---|---|---|
  | Mood, chords | Tight, F all the time | Tight, 8 bars: Fm for six, E♭m for two; no major chord |
  | Bass | each sound's own first line | sparse to rolling by Complexity (below): only the chord's root, silent where the acid line leaves it |
  | Melody | short loops against the bar, answers at its end | an octave lower: a slow line around the semitone above the root, the mallets fall A♭ G♭ F, few blips |
  | Harmony | the off-beat stab, strings F minor to D♭ | one or two stabs a bar in the bass's gaps, low strings that end on a semitone rub |

  The chords and the mood belong to the whole track: they go to the progression that was sent last, in whichever of the
  three columns, so nothing clashes while you change column by column. The sub moves with the chords; its pattern stays.
  In the instrument file a set's `"chords"` (a name in the frame's list of progressions) and `"mood"` say where; the
  lines of prog 2 are in its `"patterns"`: slot → patterns this track adds behind the stem's own.

  Events and atmosphere have six each, 1 calm to 6 busy: their own patterns sorted by hits per bar and how hard they
  are. Metal hits, accents and swirl have hardly any difference in energy, so their order says little. One-shot voices
  (drone, shimmer, hiss …) have one pattern and are in no list.
- **Complexity** (knob 2 of bass and melody) works on every pad, in both progressions: at 0 the line as written, then more
  16ths join bit by bit, up to a full roll. A new hit repeats the note before it, softer; the basses also get octave ghosts,
  the blips carry on into the empty bars on the chord there. In the instrument file: `"fill": true` for a sound without a
  Complexity of its own, `"fill": "more"` on top of its own, `"reach"`: how many 16ths the repeats go on.
  The basses of prog 2 have no repeats but a line of their own at every setting: low = one to three notes a bar, a
  different figure per sound; middle (the start) = a syncopated groove; full = rolling 16ths off the kick (ten or eleven a bar). They stay on the chord's root: the semitones are the melody's
  and harmony's job, two of them side by side in the bass, or in its echo, sound wrong. In the
  file: `"joins"`, per 16th the Complexity from which it plays, and `"accents"`, how hard. On bass the knob starts at 50 %
  and every sound follows it directly (`"start"` in the column's `"knobs"`), so full is full on all six.
- **Held** (0.4 s), button 1 does its older job: double time (low), the fill (tops), the active sound's next pattern (the
  others).
- How a suggestion is made (`sc/lib/suggest.scd`): small random changes to the pad's own patterns, ranked. For the tops the
  ranking steers to the energy in the instrument file (`"suggest": { "energy": 5, "sounds": [...] }`, 0 to 10); kick,
  ghost, sub and seq bass stay about as busy as they are. The kick keeps its hits on the beat, ghost and sub stay off the
  kick's steps. Energy counts hits, how hard they are and how many steps they use; faders and knobs do not count. Being
  random, a replayed take suggests other patterns.
- 021's low column: one kick pad for both kicks (LC knob 1 mixes kick ↔ 909 kick, never silent), ghost, sub, pump sub.
  It starts at 40 %. Knobs 2 and 3 are the volumes of ghost and sub, 10 % and 20 % at the start; all four pads start on. While a sub
  plays, the kicks are short: their long tail and the sub are different notes and would flutter against each other. Button 1 held: a kick on
  every 8th (a tap: the patterns). Button 2 held: mute. Ghost patterns: 4, 3+4, 3, off (the start: 4). Sub patterns: straight (the start), fifth on beat 4,
  third on beat 4, syncopated.
- 021's levels: every pad's `db` in the instrument file sets it against the kick, measured alone at its default knobs
  with the column fader up (loudest 0.4 s, in LU below the kick): subs 3, bass 5 to 8, clap and percussion 6 to 9, melody
  6 to 10, hats 7 to 10 (by pattern), harmony 6 to 9, events 9 to 10, atmosphere 9 to 12 (the riser 5).
  Melody and harmony of prog 2 keep the levels and notes approved by ear (commit f4b274e): ask before changing them.
  A pattern of the file's `"patterns"` can have its own `db` on top (prog 2's basses, measured at Complexity 50 %).
  With every pad of columns 1 to 5 on, the peak stays below the limiter.
- 021's percussion is in tune: the congas and echo bongos are recordings, moved to F, A♭ or C (the notes of the chord)
  from their measured pitch.
- 021's tops column: closed hat, open hat, shaker, clap, low perc, mid perc (all on at the start except the clap; nothing outside low and tops plays).
  Knobs 1 to 3: Brightness and Space for every sound, Complexity for the clap. Button 1 held: swung 16ths on top (a tap: the patterns).
  Button 2 held: mute. The percussion's blend (tumbao, talk, full) and the clap's (clap, snare, rim) are on the held
  pad and on Launchkey knob 3.
- In column 8, Fog is on knob 3 and Thin on the fader (030 has them the other way round); Home returns to the start
  mood and chord 1; build is top button 6 (Note). All of these still switch at the next bar.
- The LC knobs of 021's bass, melody and harmony columns: Brightness on knob 1 and, on bass and melody,
  Complexity on knob 2, for every sound of the column by the same turn (harmony's knob 2 has no job, its lines stay as written); knob 3 is Echo on all three (the
  seq bass's Variation is on the held pad). A sound without a Complexity of
  its own (FM bass, lead blips, acid 303, italo arp) gets one from the instrument (`"fill": true`): its
  last hit comes back, softer and short, on more and more 16ths, and full 16ths add an octave. The drone and shimmer pads
  have Brightness only.
  An instrument's column names its knobs with `"knobs"` (`sc/lib/instrument.scd`); a stem's knob goes round with
  `"endless": true` (`docs/features/stems.md`).
- Auto-perform and takes play and record the Launchpad too (`lp` steps,
  `tools/trajectory/perform/script-format-v2.md`).
- Such a track's Live page shows one LC page and the Launchpad side by side, the Launchpad square and as high as the
  LC; under them the Launchkey, the spectrum and the set view. The panels are named by their job (the LC by its
  mode's name, the Launchpad by the track's `title`, the Launchkey `keys`). The on-screen Launchpad sends what the
  device sends, so it plays without one.
- Try it: `009-house-lp` (009-house-3 with a Launchpad whose pads only light up).
- `019-lsd-opus-lp`: 019 for three devices. The LC plays Mode 1. Launchpad columns 1 to 6 are the Mode 2 stems: row 1
  starts or stops the stem at the next bar, rows 2 to 8 pick its pattern; the pad pressed last makes its stem the
  active one. The Launchkey knobs 1 to 7 are all controls of the active stem (its three knobs, Level, Low cut, Pan,
  Delay; the view shows their names), knob 8 the key pan; the keys play the active stem if it can play keys (the acid stab, the
  mallets), else they stay on the last one that can. A frame names such changing
  knobs with `lkKnobNames`.

**No controller**
- Use [auto-perform](auto-perform.md). It plays into a virtual controller named `LCXL3 Auto`. Its name contains
  `LCXL3`, so the track treats it like a real LC.

## Optional Drums controller in 030

In `030-sequencer-rehearsal`, open **Controllers** in the Live sidebar. Turn a knob on the second Launch Control and
choose **Drums** beside the entry marked **last moved**. The first LC and Launchpad keep working as the Main rig.

The drum bank is Kick, 909 Kick, Seq Hats, 909 Clap, Congas, Swung 16ths, Metal Hits, and Accents, left to right.
Top buttons cue the stems. Faders adjust individual stem Volume within the existing Main mix, with pickup. Knob rows
use Activity, Tone, and Reverb or Space wherever the stem supplies those controls. Bring up the Main group faders
to hear the corresponding drum stems.

The player remembers the chosen MIDI input in this browser independently of saved tracks. With one available LC, it
works as Main. Connecting the saved second input restores the drum bank at the current gains. If the computer gives
the controller a different MIDI input ID, identify the input again and select Drums. Choosing **Main** clears the saved
Drums assignment.

## Good to know

- **Last moved wins.** If two controllers move the same control, the one you touched last sets the value. Button
  presses count from all of them. Agree who plays which page.
- **Faders** have no motor, so after a mode switch a fader can sit away from its level. Settings → Controllers →
  **Faders** picks what a move does (every LC fader, Master too; the Launchkey mod wheel always has pickup):
  - **pickup** (default): the fader does nothing until it meets the level, then takes over. The Live view marks where
    the physical fader sits while it is away (a line across the fader).
  - **jump**: the level jumps to the fader on the first move.
- **Knob menus**: how far a knob turns per choice in the menus (the stem swap menu):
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
