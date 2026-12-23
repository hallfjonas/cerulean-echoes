// Frame of 021 (021-launchpad-awakening.instrument): the 030 texture machine's frame with Fog and Thin swapped on
// column 8 (Fog on knob 3, Thin on the fader); Home goes to the start mood (Tight) and chord 1; build sits on top button
// 6 (Note), because the step grid takes rows 7 and 8. Everything else is 030's; the control texts are 021's own.
// @mode 16 Mode 1 — Layers
// @col 16:1 1 low
// @col 16:2 2 tops
// @col 16:3 3 bass
// @col 16:4 4 melody
// @col 16:5 5 harmony
// @col 16:6 6 events
// @col 16:7 7 atmosphere
// @col 16:8 8 Global
// @ctl 16:1.k1 Kicks | kick ↔ 909 kick, never silent.
// @ctl 16:1.k2 Ghost | the ghost kicks' volume.
// @ctl 16:1.k3 Sub | the sub's volume.
// @ctl 16:1.fader Level | the active sound's level; all start at 0.
// @ctl 16:1.b1 Patterns | list on Launchpad column 8; held: double kicks.
// @ctl 16:1.b2 Mute | held: the column is silent.
// @ctl 16:2.k1 Brightness | every sound: dull ↔ bright.
// @ctl 16:2.k2 Space | every sound: dry ↔ reverb.
// @ctl 16:2.k3 Complexity | the clap: main hits ↔ rolls.
// @ctl 16:2.fader Level | the active sound's level; all start at 0.
// @ctl 16:2.b1 Patterns | list on Launchpad column 8; held: 16th fill.
// @ctl 16:2.b2 Mute | held: the column is silent.
// @ctl 16:3.k1 Brightness | every sound of the column: dull ↔ bright.
// @ctl 16:3.k2 Complexity | every sound: as written ↔ more hits.
// @ctl 16:3.k3 Variation | seq bass: same bar ↔ accents, timing move.
// @ctl 16:3.fader Level | the active sound's level; all start at 0.
// @ctl 16:3.b1 Patterns | list on Launchpad column 8; held: next pattern.
// @ctl 16:3.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl 16:4.k1 Brightness | every sound of the column: dull ↔ bright.
// @ctl 16:4.k2 Complexity | every sound: as written ↔ more hits.
// @ctl 16:4.k3 Echo | every sound: dry ↔ echo.
// @ctl 16:4.fader Level | the active sound's level; all start at 0.
// @ctl 16:4.b1 Patterns | list on Launchpad column 8; held: next pattern.
// @ctl 16:4.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl 16:5.k1 Brightness | every sound of the column: dull ↔ bright.
// @ctl 16:5.k2 Complexity | every sound: as written ↔ more hits.
// @ctl 16:5.k3 Echo | every sound: dry ↔ echo.
// @ctl 16:5.fader Level | the active sound's level; all start at 0.
// @ctl 16:5.b1 Patterns | list on Launchpad column 8; held: next pattern.
// @ctl 16:5.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl 16:6.k1 Knob 1 | the sound's own; ticks, metal, glitch: Rate.
// @ctl 16:6.k2 Knob 2 | the sound's own; ticks, metal, glitch: Cluster.
// @ctl 16:6.k3 Knob 3 | the sound's own; ticks, metal, glitch: Space.
// @ctl 16:6.fader Level | the active sound's level; all start at 0.
// @ctl 16:6.b1 Patterns | list on Launchpad column 8; held: next pattern.
// @ctl 16:6.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl 16:7.k1 Knob 1 | the sound's own; hiss Rate, riser/birds/dove Tone.
// @ctl 16:7.k2 Knob 2 | hiss Cluster, riser Length, birds Calls, dove Motion.
// @ctl 16:7.k3 Knob 3 | the sound's own; hiss, riser, birds, dove: Space.
// @ctl 16:7.fader Level | the active sound's level; all start at 0.
// @ctl 16:7.b1 Patterns | list on Launchpad column 8; held: next pattern.
// @ctl 16:7.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl g.k1 Tension | echo and hall up, strings rise, a snare roll.
// @ctl g.k2 Echo | dry ↔ a dotted-8th echo on everything.
// @ctl g.k3 Fog | clear ↔ muffled: every low-pass down.
// @ctl g.fader Thin | full ↔ thin: every high-pass up.
// @ctl g.b1 Chapter | the next of six moods, at the next bar.
// @ctl g.b2 Break | 1st: low end out. 2nd: all back on the one.
(
var frame;
~ce.fogOnKnob = true;
// the second progression's chords, two bars each: 1 1 1 7 (in Tight, F phrygian: Fm, then E♭m; no major chord)
~ce.moreProgs = [["1–7", [0, 0, 0, -1]]];
frame = (thisProcess.nowExecutingPath.dirname +/+ "../030-texture-machine/030-texture-machine-frame.scd").load;
~ce.fogOnKnob = nil;
~ce.moreProgs = nil;
frame[\homeMood] = 1;
frame[\topBuild] = true;
frame[\lpLabels] = (pads: ["mood", "home", "3", "4", "5", "6", "", ""], side: ["echo", "fog", "", "", "", "", "", ""]);
frame
)
