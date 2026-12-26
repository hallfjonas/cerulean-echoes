// Frame of the 030 texture machine (030-texture-machine.instrument, sc/lib/instrument.scd): a copy of 019-lsd-opus's
// frame (2026-12-18), so 019's stems (the same .stem files on the same slots, its synth coupling, start values, chord
// progressions) and its Launchkey pad voices (Birds, Dove = 019's "Wind", Metal, Drone …) play here as they do in 019;
// 019 itself stays untouched. The instrument owns the Launch Control: its stems sit on CCs + 256, each LC column 1-7
// plays the sound pressed last in its Launchpad column with that sound's own knobs, level, Pattern and button 2
// (sc/lib/instrument.scd). Column 8 is global: knobs Tension, Echo, Thin, fader Fog, buttons Chapter, Break (no
// global Space or Resonance here for now). 019's Wumms, Tune and BPM sit on CCs no controller sends (400-402, at their
// start values); Mode 2 is Mode 1 (aliases); no LC surface (no stem menu, Edit: the Launchpad picks the sounds;
// the instrument keeps the held Solo/Arm and Mute/Select itself). A pad voice starts on the next 16th (019: the next
// bar), its rhythmic FX on the bar's grid, so a Launchpad or Launchkey tap is heard at once; its level × its
// variant's gain (the instrument's db, ~ce.instPadGain).
// One LC page: the @ctl lines are Mode 1's (an LC in Mode 2 does the same: aliases). The other comments are 019's.
// Launchpad column 8 (lpPad8, engine rows from the top): 1 mood (the next one, at the next bar; as Chapter), 2 home (the
// first mood, at the next bar), 3-6 chord 3 / 4 / 5 / 6 (the root of every harmonic layer moves to that degree at the
// next bar and stays, on top of the pump pads' progression; the lit pad again: back to chord 1), 7 free, 8 build
// (held: Tension rises to full over 8 bars; let go: back within a bar). Round side buttons (lpSide): 1 echo throw
// (held: everything into the global echo), 2 fog sweep (held: Fog closes over 2 beats; let go: opens again). The holds
// never move a control: Fog, Echo and Tension play from CCs of their own (global: 403-405 = the knob or the hold's
// ramp, whichever is higher, instStep), so the knobs and the fader stay as they are (and keep the fader's pickup).
// The pump pads' button 1 (Chords) steps 019's progressions (one chord per 2 bars); the first one is chord 1 only, so
// nothing changes by itself until Chords or a chord pad is pressed.
// Frame of the 019 LSD opus stem track (019-lsd-opus.track): 017-lsd-fx-2's foundation with 016-grroove-opus's colours.
// The track starts in F Tight (phrygian). Every column plays degrees of the chord root (progressions, button 1 of the
// pump pad, one chord per 2 bars, plus the chord pads, rootAt) in the mood's scale, moved by the bass synth's Tune:
// frame.degMidi.
// Format: sc/lib/stemtrack.scd.
// Chapter = the mood, all on F: Dark (minor), Tight (phrygian), Warm (dorian), Eastern (phrygian dominant), Bare (minor
// pentatonic: 5 steps, so a degree counts in steps of the scale), Edge (locrian); it switches at the next bar.
// @mode 16 Mode 1 — Layers
// @col 16:1 1 low
// @col 16:2 2 tops
// @col 16:3 3 bass
// @col 16:4 4 melody
// @col 16:5 5 harmony
// @col 16:6 6 events
// @col 16:7 7 atmosphere
// @col 16:8 8 Global
// @ctl 16:1.k1 Knob 1 | the active sound's own first knob.
// @ctl 16:1.k2 Knob 2 | the active sound's own second knob.
// @ctl 16:1.k3 Knob 3 | the active sound's own third knob.
// @ctl 16:1.fader Level | the active sound's level; all start at 0.
// @ctl 16:1.b1 Pattern | the active sound's next pattern; Solo held: solo.
// @ctl 16:1.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl 16:2.k1 Knob 1 | the active sound's own first knob.
// @ctl 16:2.k2 Knob 2 | the active sound's own second knob.
// @ctl 16:2.k3 Knob 3 | the active sound's own third knob.
// @ctl 16:2.fader Level | the active sound's level; all start at 0.
// @ctl 16:2.b1 Pattern | the active sound's next pattern; Solo held: solo.
// @ctl 16:2.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl 16:3.k1 Knob 1 | the active sound's own first knob.
// @ctl 16:3.k2 Knob 2 | the active sound's own second knob.
// @ctl 16:3.k3 Knob 3 | the active sound's own third knob.
// @ctl 16:3.fader Level | the active sound's level; all start at 0.
// @ctl 16:3.b1 Pattern | the active sound's next pattern; Solo held: solo.
// @ctl 16:3.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl 16:4.k1 Knob 1 | the active sound's own first knob.
// @ctl 16:4.k2 Knob 2 | the active sound's own second knob.
// @ctl 16:4.k3 Knob 3 | the active sound's own third knob.
// @ctl 16:4.fader Level | the active sound's level; all start at 0.
// @ctl 16:4.b1 Pattern | the active sound's next pattern; Solo held: solo.
// @ctl 16:4.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl 16:5.k1 Knob 1 | the sound's own; drone, shimmer: Tone.
// @ctl 16:5.k2 Knob 2 | the sound's own; drone Motion, shimmer Length.
// @ctl 16:5.k3 Knob 3 | the sound's own; drone, shimmer: Space.
// @ctl 16:5.fader Level | the active sound's level; all start at 0.
// @ctl 16:5.b1 Pattern | the active sound's next pattern; Solo held: solo.
// @ctl 16:5.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl 16:6.k1 Knob 1 | the sound's own; ticks, metal, glitch: Rate.
// @ctl 16:6.k2 Knob 2 | the sound's own; ticks, metal, glitch: Cluster.
// @ctl 16:6.k3 Knob 3 | the sound's own; ticks, metal, glitch: Space.
// @ctl 16:6.fader Level | the active sound's level; all start at 0.
// @ctl 16:6.b1 Pattern | the active sound's next pattern; Solo held: solo.
// @ctl 16:6.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl 16:7.k1 Knob 1 | the sound's own; hiss Rate, riser/birds/dove Tone.
// @ctl 16:7.k2 Knob 2 | hiss Cluster, riser Length, birds Calls, dove Motion.
// @ctl 16:7.k3 Knob 3 | the sound's own; hiss, riser, birds, dove: Space.
// @ctl 16:7.fader Level | the active sound's level; all start at 0.
// @ctl 16:7.b1 Pattern | the active sound's next pattern; Solo held: solo.
// @ctl 16:7.b2 Button 2 | the active sound's own button 2; Mute held: mute.
// @ctl g.k1 Tension | echo and hall up, strings rise, a snare roll.
// @ctl g.k2 Echo | dry ↔ a dotted-8th echo on everything.
// @ctl g.k3 Thin | full ↔ thin: every high-pass up.
// @ctl g.fader Fog | clear ↔ muffled: every low-pass down.
// @ctl g.b1 Chapter | the next of six moods, at the next bar.
// @ctl g.b2 Break | 1st: low end out. 2nd: all back on the one.
(
// column 8: knobs Tension, Echo, Thin, fader Fog (fogOnKnob, set by 021's frame: Fog and Thin change places)
var ce = ~ce, bpm = 134, beat = 60 / bpm, globalKnobs = ce.instGlobalCCs ? [20, 28, 36];
var tensionCC = globalKnobs[0], delayCC = globalKnobs[1], fogKnob = ce[\fogOnKnob] == true, thinCC = if(fogKnob) { 12 } { globalKnobs[2] },
	fogCC = if(fogKnob) { globalKnobs[2] } { 12 }, bpmCC = 402, tuneCC = 401;
// the drum pads: notes by pad column (top row, bottom row), when each running pad started, the note kit, levels (dB)
var padTop = [40, 41, 42, 43, 48, 49, 50, 51], padBottom = [36, 37, 38, 39, 44, 45, 46, 47], padStarts = (), padLater = (), padKit;
var bankVoices = ().putPairs([40, \ticks, 41, \metal, 46, \shimmer, 49, \wind]);
var padDb = [18, 23.5, -3.5, 7, 9, 10, 15, 10, 23.5, 8, 4.5, 6.5, -3.5, -2.5, 11.5, 14.5];
// a pad's room at Space 0, by pad column (019's Space defaults: rhythmic FX 0.2, one-shots 0.4, soundscapes 0.7)
var padRoom = [0.2, 0.2, 0.4, 0.4, 0.4, 0.7, 0.7, 0.7].collect { |s| 0.1 + (0.85 * s) };
// the pad voices' own knobs 2-4 (the LC's knobs 1-3) by kind: a rhythmic FX or a short one-shot (hit), a long one-shot
// (Braaam, Crash rev: no cluster), the riser, a moving soundscape, shimmer, birds
var padKinds = (hit: ["Rate", "Cluster", "Space"], long: ["Rate", "-", "Space"], rise: ["Tone", "Length", "Space"],
	scape: ["Tone", "Motion", "Space"], shimmer: ["Tone", "Length", "Space"], birds: ["Tone", "Calls", "Space"]);
// each pad's kind by note (36-51, as lkPadNames)
var padKind = [\hit, \hit, \long, \hit, \hit, \hit, \rise, \hit, \hit, \scape, \shimmer, \scape, \long, \scape, \scape, \birds];
var moods = [(name: "Dark", steps: [0, 2, 3, 5, 7, 8, 10]), (name: "Tight", steps: [0, 1, 3, 5, 7, 8, 10]),
	(name: "Warm", steps: [0, 2, 3, 5, 7, 9, 10]),
	// phrygian dominant, minor pentatonic, locrian
	(name: "Eastern", steps: [0, 1, 4, 5, 7, 8, 10]), (name: "Bare", steps: [0, 3, 5, 7, 10]),
	(name: "Edge", steps: [0, 1, 3, 5, 6, 8, 10])];
var beatNames = ["Beat on", "Beat off"];
// 019's progressions (the pump pads' Chords button): the root's degree offset per 2 bars
var progs = [[0, 0, 0, 0], [0, 0, -2, -2], [0, 3, 0, 3], [0, -2, -3, -2], [0, 2, 3, 2], [0, 0, 4, 3], [3, 3, 0, 0], [0, 5, 3, 4]] ++ (ce[\moreProgs] ? []).collect(_[1]);
var progNames = ["1", "1–6", "1–4", "1–6–5–6", "1–3–4–3", "1–5–4", "4–1", "1–6–4–5"] ++ (ce[\moreProgs] ? []).collect(_[0]);   // moreProgs: a frame built on this one adds its own (021)
// the chord pads (column 8, rows 3-6): by chord (1, 3-6) the root's degree offset (the old progressions' offsets: 3 =
// +2, 4 = +3, 5 = -3, 6 = -2; 5 and 6 below the root, so the bass stays low); chord 1 = 0
var chordRoots = [nil, 0, nil, 2, 3, -3, -2];
// the holds (column 8's build, the side buttons): the control they sit on, the CC the sound reads (global), the ramp up
// and down in 16ths (0: at once)
var holds = (tension: (fader: tensionCC, cc: 405, up: 128, down: 16), fog: (fader: fogCC, cc: 403, up: 8, down: 8),
	echo: (fader: delayCC, cc: 404, up: 0, down: 0));
var coupleDepthCC = 406, lfoDepthCC = 407, lfoRateCC = 408, coupleOnCC = 409, lfoOnCC = 410;
var panDepthCC = 411, panRateCC = 412, panOnCC = 413;
var replyLevelCC = 414, metalPatternCC = 415, eventDepthCC = 416, eventRateCC = 417, eventTargetCC = 418;
var textureLfoHz = { |tempo, rate| var bars = 16 * (0.25 ** rate), bps = (bpm + ((tempo - 0.5) * 40).round) / 60;
	bps / (4 * bars) };
var eventPan = { |depth, rate, target, lane| var selected = (target * 3).round, hz = 0.025 * (24 ** rate);
	var on = ((selected |==| lane) + (selected |==| 3)).clip(0, 1);
	0.5 + (SinOsc.kr(hz) * 0.4 * depth * Lag.kr(on, 0.05)) };
var padColours = [["7", [0, 2, 4, 6]], ["9", [0, 2, 4, 6, 8]], ["Fourths", [0, 3, 6, 9]], ["Fifths", [0, 4, 8]]];
var anyChord = ~ce.chordOf("Fm7", "f1", "c4 eb4 f4 ab4", "f g ab bb c db eb");
(
chapterBars: 1,
masterless: true,
surface: false,
// Fog, Echo and Tension: the CCs of the holds (the control or the hold's ramp, whichever is higher; instStep); no
// global Space here (dropped for now)
global: (fog: holds[\fog][\cc], thin: thinCC, delay: holds[\echo][\cc], tension: holds[\tension][\cc], wumms: 400,
	tune: tuneCC, bpm: bpmCC),
// the holds' CCs start at 0 (sc/lib/instrument.scd: a frame's ccStart)
ccStart: ().put(403, 0).put(404, 0).put(405, 0),
// The instrument copies these into the track before prepare, only when it enables the rehearsal texture patch.
textureCcStart: ().putPairs([coupleDepthCC, 0.75, lfoDepthCC, 0.7, lfoRateCC, 0.5, coupleOnCC, 0, lfoOnCC, 0,
	panDepthCC, 0.6, panRateCC, 0.35, panOnCC, 0, replyLevelCC, 0.3, metalPatternCC, 1,
	eventDepthCC, 0.6, eventRateCC, 0.35, eventTargetCC, 0]),
textureEditCcs: (filterDepth: lfoDepthCC, filterRate: lfoRateCC, panDepth: panDepthCC, panRate: panRateCC,
	driftDepth: eventDepthCC, driftRate: eventRateCC),
textureMaps: (
	// The control buses keep moving between note onsets, through long envelopes and across overlapping notes.
	textureSeaLfo: (ccs: [bpmCC, lfoDepthCC, lfoRateCC, lfoOnCC], fn: { |tempo, depth, rate, on|
		2 ** (LFTri.kr(textureLfoHz.(tempo, rate)) * 1.5 * depth * Lag.kr(on > 0.5, 0.05)) }),
	textureShimmerPan: (ccs: [bpmCC, panDepthCC, panRateCC, panOnCC], fn: { |tempo, depth, rate, on|
		0.5 + (SinOsc.kr(textureLfoHz.(tempo, rate)) * 0.4 * depth * Lag.kr(on > 0.5, 0.05)) }),
	textureTicksPan: (ccs: [eventDepthCC, eventRateCC, eventTargetCC], fn: { |depth, rate, target| eventPan.(depth, rate, target, 1) }),
	textureMetalPan: (ccs: [eventDepthCC, eventRateCC, eventTargetCC], fn: { |depth, rate, target| eventPan.(depth, rate, target, 2) })
),
// Mode 2 = Mode 1
aliases: ().putPairs((53..100).collect { |c| [c, c - 48] }.flatten),
padColours: padColours,
build: { |frame, track, ce|
	frame[\track] = track;
	ce.onCC(bpmCC, { |v, send| ce.liveBpm(track, (bpm + ((v - 0.5) * 40)).round, send) });
	if(track[\texturePatch] == true) { frame.textureBuild(track) };
	// 019's progressions (the pump pads' Chords, nextChords) and the chord (1, or a chord pad's 3-6), from the next bar
	track.prog = ce.latch(1, 0, { |i| ce.status("Pads", progNames[i]); ce.uiPush });
	track.chordL = ce.latch(1, 1, { |c| ce.status("Chord", c); ce.uiPush });
	track.colour = ce.latch(1, 0, { |i| ce.status("Colour", padColours[i][0]); ce.uiPush });
	ce.cycleButton(ce.slotCCs('2:1')[\b2], padColours.size, { |s| track.colour.pending = s });
	// Chapter (column 8's button 1) steps the moods from the one waiting, as the mood pad does (the stem track's own
	// counter would not know the pads)
	ce.pressFns[ce.stemGlobal[\chapter]] = [{ frame.instMood(track, track.chapter.pending + 1) }];
	// the holds: released; a move of their control reaches its CC at once
	track.holds = ();
	holds.keysValuesDo { |name, h| track.holds[name] = (on: false, r: 0, phase: \idle, k0: nil, from: 0);
		ce.onCC(h[\fader], { |v, send| frame.holdApply(track, name, send) }) };
	// the view's line: the chord now
	track[\uiChordAt] = { |t, bar| "chord " ++ t.chordL.now };
},
// the degree in the mood's scale from F<oct>, moved by the bass synth's Tune; octaves wrap (every scale.size degrees),
// also below
degMidi: { |frame, deg, oct, mood| var st = deg.ceil.asInteger, steps = moods[mood].steps;
	(12 * (oct + 1)) + 5 + (frame[\track] !? { |t| ce.bassTune(t) } ? 0) + steps[st % steps.size] + (12 * (st / steps.size).floor) },
// (slots unchanged by the Launchpad regroup: harmony column = 2:1 pump pads, 2:2 strings, 2:3 / 2:4 the stabs)
// the stabs (2:3, 2:4) play in a bar unless Vanish (the stab synth's job, 2:3 row 3) left it out: rand at the bar
// start, up to 85 % of the bars; the blips play in the bars they leave while a stab's fader (2:3 / 2:4) is up
stabHere: { |frame, track, b| track.ce.rand(b) >= (0.85 * track.ce.synthKnobs(track, "stab-synth")[\vanish]) },
stabGap: { |frame, track, b| frame.stabHere(track, b).not and: { max(track.ce.val(track.ce.slotCCs('2:3')[\fader]), track.ce.val(track.ce.slotCCs('2:4')[\fader])) > 0 } },
// the chord root's degree offset in bar b: 019's progression (one chord per 2 bars) plus the chord pad's (chord 1 = 0)
rootAt: { |frame, track, b| (track[\prog] !? { |l| progs[l.atBar(b)][(b / 2).floor % 4] } ? 0)
	+ (track[\chordL] !? { |l| chordRoots[l.atBar(b)] } ? 0) },
nextChords: { |frame, track| var l = track.prog;
	l.pending = (l.pending + 1) % progs.size; track.ce.status("Pads (next)", progNames[l.pending]) },
// the pump pads' button 1 in the view (sc/lib/instrument.scd, instPatterns): [progression now, next]
chordRow: { |frame, track| [progNames[track.prog.now], progNames[track.prog.pending]] },
chordAt: { |frame, track, bar| anyChord },
uiHead: { |frame, track, ce|
	var pend = { |now, next| if(now == next) { [now] } { [now, next] } };
	[["Chapter"] ++ pend.("F " ++ moods[track.chapter.now].name, "F " ++ moods[track.chapter.pending].name),
	 ["Chord"] ++ pend.("chord " ++ track.chordL.now, "chord " ++ track.chordL.pending),
	 ["Colour"] ++ pend.(padColours[track.colour.now][0], padColours[track.colour.pending][0]),
	 ["Break"] ++ pend.(beatNames[track.breakL.now], beatNames[track.breakL.pending])]
},
// column 8's buttons in the view: Chapter shows the mood (now, next), Break its name, lit while the low end is out
uiGlobal: { |frame, track, ce| var br = track.breakL;
	(b1: ["F " ++ moods[track.chapter.now].name, "F " ++ moods[track.chapter.pending].name],
		b2: ["Break"] ++ if(br.now != br.pending) { [if(br.pending == 1) { "Break on" } { "Break off" }] } { [] },
		b2on: br.pending == 1) },
orbits: (1: (ir: "ir/orbit-1.6.wav", delay: [0.75 * beat, 0.3]), 2: (ir: "ir/orbit-4.wav", delay: [0.75 * beat, 0.58]),
	3: (ir: "ir/orbit-2.6.wav", delay: [0.25 * beat, 0.45]), 4: (ir: "ir/orbit-6.5.wav", delay: [0.75 * beat, 0.55])),
// the global Echo (column 8's knob 2 and the echo throw): every column into orbit 4, a dotted 8th echo of its own
// (and a 6.5 s hall no control opens here), whatever the column's own room and echo
globalOrbit: 4,
// state buses: room and echo amounts the language derives from knobs (columns whose Space is scaled, echo throws);
// each drum pad's room and echo (its Space, padNotes)
states: { var e = (lkLevel: 0, lkBright: 0.5);
	(36..51).do { |n| var c = padTop.indexOf(n) ?? { padBottom.indexOf(n) };
		e[("lkRoom" ++ n).asSymbol] = padRoom[c]; e[("lkEcho" ++ n).asSymbol] = 0 };
	e }.value,
samples: ["tr909/bd-01.wav", "tr909/oh-00.wav", "tr909/hh-00.wav",
	// the Launchkey's drum pads: metal, the crash and wind (017-lsd-fx-2's)
	"dirt/metal-00.wav", "tr909/cr-00.wav", "dirt/wind-00.wav"],

stems: [
	// the drum pads' FX: one lane per pad (019: per pad column), its room and echo from that pad's Space (padNotes)
	(name: \lk, sounds: [\sdSampleMod, \sdSynthMod, \sdNoise], tensionEcho: false, thin: false,
		lanes: (36..51).collect { |n| (name: ("n" ++ n).asSymbol, orbit: 1, level: 1.0, roomR: ("lkRoom" ++ n).asSymbol,
			echoSend: ("lkEcho" ++ n).asSymbol, panMap: switch(n, 40, { \textureTicksPan }, 41, { \textureMetalPan },
				46, { \textureShimmerPan })) },
		// a note a whole 16th or more ahead (a riser's sweep, a burst) waits here for its own 16th (padLater): sent at
		// once, a few long risers fill the server's queue of timed messages and every later note is dropped
		notes: { |k| var tr = ce.track, out = List[];
			padKit = padKit ?? { ce.grooveKit };
			ce.bankStep(k, out);
			padStarts.keys.do { |n| if(ce.lkOn[n].isNil) { padStarts.removeAt(n) } };
			ce.lkOn.keysDo { |n| var start = padStarts[n] ?? { var s = k.ceil; padStarts[n] = s; s };
				if(k >= start) { tr[\frame].padNotes(tr, n, k - start, k).do { |x| var at = x[\at] ? 0;
					var t = (k + at.floor).asInteger;
					if(x[\instrument].notNil and: { at >= 1 }) { padLater[t] = (padLater[t] ? List[]).add([n, x.put(\at, at.frac)]) }
						{ out.add(x) } } } };
			padLater.keys.select { |t| t < k }.do { |t| padLater.removeAt(t) };
			(padLater.removeAt(k.asInteger) ? []).do { |nx| if(ce.lkOn[nx[0]].notNil) { out.add(nx[1]) } };
			if(tr[\texturePatch] == true) { out.addAll(tr[\frame].textureReplies(tr, k, out)) };
			// the holds' ramps and the Launchpad's lights at a bar line (frame.instStep)
			out.addAll(tr[\frame].instStep(tr, k));
			out }),
],
// LAUNCHPAD column 8 and the round side buttons (sc/lib/instrument.scd hands them here): names for the view
lpLabels: (pads: ["mood", "home", "3", "4", "5", "6", "", "build"], side: ["echo", "fog", "", "", "", "", "", ""]),
textureSideLabels: { |frame, track|
	if(track.livePatches.notEmpty) { ["echo", "fog", "couple", "dove lfo", "pan", "drift", "filter", ""] } {
		["echo", "fog", "couple", "lfo", "pan", "drift", "", ""] }
},
// a pad of column 8 (row 1-8 from the top) pressed (down true) or let go
lpPad8: { |frame, track, row, down|
	case
	{ row == 8 } { frame.instHold(track, \tension, down) }
	{ down.not } { }
	{ row == 1 } { frame.instMood(track, track.chapter.pending + 1) }
	// home: the first mood; a frame with homeMood (021) goes there and back to chord 1
	{ row == 2 } { frame.instMood(track, frame[\homeMood] ? 0);
		frame[\homeMood] !? { track.chordL.pending = 1; ce.lpRepaint } }
	{ row.inclusivelyBetween(3, 6) } { frame.instChord(track, row) } },
// a round side button (n 1-8 from the top)
lpSide: { |frame, track, n, down|
	case
	{ n == 1 } { frame.instHold(track, \echo, down) }
	{ n == 2 } { frame.instHold(track, \fog, down) }
	{ (track[\texturePatch] == true) and: { down and: { n == 4 and: { ce.lfoBank.notNil } } } } {
		ce.bankToggleRoute(0, 0, ce.instSend)
	}
	{ (track[\texturePatch] == true) and: { down and: { n == 4 and: { track.livePatches.notEmpty } } } } {
		ce.patchToggle(\wind, ce.instSend)
	}
	{ (track[\texturePatch] == true) and: { down and: { n.inclusivelyBetween(3, 5) or: { n == 7 and: { track.livePatches.notEmpty } } } } } {
		var cc = if(n == 7) { lfoOnCC } { [coupleOnCC, lfoOnCC, panOnCC][n - 3] };
		ce.setCC(cc, (ce.val(cc) <= 0.5).binaryValue, ce.instSend)
	}
	{ (track[\texturePatch] == true) and: { down and: { n == 6 } } } {
		ce.setCC(eventTargetCC, ((ce.val(eventTargetCC) * 3).round == 0).binaryValue, ce.instSend) }
},
lpTexture: { |frame, track| if(track[\texturePatch] == true) {
	(couple: ce.val(coupleOnCC) > 0.5, lfo: ce.val(lfoOnCC) > 0.5, couplingDepth: ce.val(coupleDepthCC),
		lfoDepth: ce.val(lfoDepthCC), lfoRate: ce.val(lfoRateCC), pan: ce.val(panOnCC) > 0.5,
		panDepth: ce.val(panDepthCC), panRate: ce.val(panRateCC), drift: (ce.val(eventTargetCC) * 3).round > 0)
} },
// column 8's and the side buttons' lights: lit = active, flashing = waiting for the bar (a chord pad: arriving or leaving)
lpLeds8: { |frame, track| var leds = (), c = ce.instColours[7], ch = track[\chapter], cl = track[\chordL];
	var lit = { |on, wait| [c[on.binaryValue], wait.binaryValue] };
	// before the build (no latches yet): dark
	if(cl.notNil and: { ch.notNil }) {
		leds[ce.lpNote(1, 8)] = lit.(false, ch.pending != ch.now);
		leds[ce.lpNote(2, 8)] = lit.(ch.now == (frame[\homeMood] ? 0),
			(ch.pending == (frame[\homeMood] ? 0)) and: { ch.pending != ch.now });
		// 021: build is top button 6 (instrument.scd)
		if(frame[\topBuild] == true) { leds[ce.lpCC(\top, 6)] = lit.(track.holds[\tension][\on], false) };
		(3..6).do { |d| leds[ce.lpNote(d, 8)] = lit.(cl.now == d, (cl.pending == d) != (cl.now == d)) };
		leds[ce.lpNote(8, 8)] = lit.(track.holds[\tension][\on], false);
		leds[ce.lpCC(\side, 1)] = lit.(track.holds[\echo][\on], false);
		leds[ce.lpCC(\side, 2)] = lit.(track.holds[\fog][\on], false) };
	frame.lpTexture(track) !? { |patch|
		leds[ce.lpCC(\side, 3)] = lit.(patch[\couple], false);
		if(track.livePatches.notEmpty) {
			var routed = ce.lfoBank !? { |bank| bank[\sources][0][\routes][0] !? { |r| r[\enabled] } };
			leds[ce.lpCC(\side, 4)] = lit.(routed ? (ce.patchValue(\wind, \enabled) == 1), false);
			leds[ce.lpCC(\side, 7)] = lit.(patch[\lfo], false)
		} { leds[ce.lpCC(\side, 4)] = lit.(patch[\lfo], false) };
		leds[ce.lpCC(\side, 5)] = lit.(patch[\pan], false);
		leds[ce.lpCC(\side, 6)] = lit.(patch[\drift], false) };
	leds },
textureBuild: { |frame, track|
	var toggle = ce[\lkToggle];
	track[\textureReply] = (ticks: 0);
	ce.onCC(coupleDepthCC, { |v| if(v <= 0) { frame.textureClear(track) }; ce.lpUi });
	ce.onCC(coupleOnCC, { |v|
		if(v <= 0.5) { frame.textureClear(track) };
		ce.lpRepaint
	});
	[lfoOnCC, panOnCC, eventTargetCC].do { |cc| ce.onCC(cc, { ce.lpRepaint }) };
	[lfoDepthCC, lfoRateCC, panDepthCC, panRateCC, eventDepthCC, eventRateCC].do { |cc| ce.onCC(cc, { ce.lpUi }) };
	ce[\lkToggle] = { |engine, note, on|
		toggle.value(engine, note, on);
		if(on.not and: { [40, 41].includes(note.asInteger) }) { frame.textureClear(track) }
	}
},
textureClear: { |frame, track| var state = track[\textureReply];
	state[\ticks] = 0;
	state.removeAt(\next)
},
// Respond to the actual audible Ticks onsets, including delayed clusters after they reach their scheduled 16th.
textureReplies: { |frame, track, k, notes|
	var state = track[\textureReply], depth = ce.val(coupleDepthCC), level = 0.8 * ce.val(replyLevelCC), replies = [];
	var canReply = { |step| step >= ((state[\last] ? -4) + 4) };
	if((ce.val(coupleOnCC) > 0.5) and: { depth > 0 } and: {
		[40, 41].every { |n| ce.lkOn[n].notNil and: { ce.lkPadValue(n, 1) * ce.instPadGain(n) > 0 } }
	}) {
		var next = state.removeAt(\next), onsets;
		if(next == k and: { level > 0 and: { canReply.(k) } }) {
			var gain = (ce.lkPadValue(41, 1) / 0.8).squared;
			state[\last] = k;
			replies = frame.padShot(track, 1, 0, k, 0.3, 4, 0, false).collect { |note|
				note.put(\lane, \n41).put(\tag, "metal reply").put(\post, frame.padPost(41, level, gain)) }
		};
		onsets = notes.select { |note| (note[\lane] == \n40) and: {
			note[\instrument].notNil and: { ((note[\amp] ? 1) * (note[\post] ? 1)) > 0 } } };
		onsets.collect { |note| note[\at] ? 0 }.asSet.size.do {
			state[\ticks] = (state[\ticks] + 1) % 4;
			if(state[\ticks] == 0 and: { canReply.(k + 1) and: { ce.hash3(40, 41, k) < depth } }) {
				state[\next] = k + 1 }
		}
	} { frame.textureClear(track) };
	replies
},
// the mood i (wraps) from the next bar
instMood: { |frame, track, i| var l = track.chapter;
	l.pending = i % moods.size; ce.status("Chapter (next)", moods[l.pending].name); ce.uiPush; ce.lpRepaint },
// a progression by its name in progNames, in its mood, from the next bar
instProgression: { |frame, track, name, mood| var i = progNames.indexOfEqual(name.asString);
	if(i.notNil and: { i != track.prog.pending }) {
		track.prog.pending = i;
		moods.detectIndex { |m| m.name == mood.asString } !? { |m| frame.instMood(track, m) } } },
// a chord pad (3-6): that chord from the next bar; the chord playing now again: back to chord 1
instChord: { |frame, track, d| var l = track.chordL;
	l.pending = if(l.now == d) { 1 } { d }; ce.status("Chord (next)", l.pending); ce.uiPush; ce.lpRepaint },
// a hold pressed or let go: its ramp starts at the next 16th (instStep); one without a ramp (up 0) acts at once
instHold: { |frame, track, name, down| var h = holds[name], s = track.holds[name];
	s[\on] = down; s[\phase] = if(down) { \up } { \down }; s[\k0] = nil;
	if(h[\up] == 0) { s[\r] = down.binaryValue; s[\phase] = \idle; frame.holdApply(track, name, ce.instSend) };
	ce.lpRepaint },
// the hold's CC: its control or the ramp, whichever is higher (sent only when it changes)
holdApply: { |frame, track, name, send| var h = holds[name], v = max(ce.val(h[\fader]), track.holds[name][\r]);
	if(ce.cc[h[\cc]] != v) { ce.cc[h[\cc]] = v; send.([\c_set, ce.ccIndex(h[\cc]), v]) } },
// every 16th k: the running ramps (four steps per 16th: up from where the hold's CC is to full, down to nothing), as
// messages of the step; at a mood or chord change (the bar line) the Launchpad lit anew
instStep: { |frame, track, k| var out = List[], now = [track.chapter.now, track.chordL.now];
	holds.keysValuesDo { |name, h| var s = track.holds[name];
		var up = s[\phase] == \up;
		if(s[\phase] != \idle) {
			if(s[\k0].isNil) { s[\k0] = k; s[\from] = if(up) { max(s[\r], ce.val(h[\fader])) } { s[\r] } };
			[0, 0.25, 0.5, 0.75].do { |j| var p = ((k - s[\k0] + j) / h[if(up) { \up } { \down }]).clip(0, 1);
				s[\r] = if(up) { s[\from] + ((1 - s[\from]) * p) } { s[\from] * (1 - p) };
				frame.holdApply(track, name, { |m| out.add((msg: m, at: j)) }) };
			if(up.not and: { s[\r] <= 0 }) { s[\phase] = \idle } } };
	if(track[\lpLit] != now) { track[\lpLit] = now; ce.lpRepaint };
	out.asArray },
// LAUNCHKEY MK4 25 (optional): its keys play nothing here (step A: one LC page, no keys); its drum pads play the
// pad voices below, as the Launchpad does.
// The drum pads: 8 pad columns of FX, two variants each (top row, bottom row): columns 1-2 fast rhythmic FX, 3-5
// one-shots (riser, Braaam, lsd-fx-2's metal, accents and radio through their keys hooks, ~ce.fxPad; the crash), 6-8
// soundscapes that run continuously. A tap turns a pad on (here: from the next 16th) at a Level from the tap's
// velocity (lkPadVelocity: 40-80 %) and makes it the knobs' target; the next tap turns it off and hands the knobs back
// to the keys; a long press targets a pad without turning it on or off, and the buttons beside the knobs step the
// target through the keys and the playing pads (lkPadToggle, sc/lib/controls.scd). While a pad is the target, the
// Launchkey knobs 1-4 set its own Level (silent at 0; unity at 80 %) and its own three knobs (the LC's knobs 1-3 when
// it is its Launchpad column's active sound), by its kind (padKinds; ~ce.lkPadKnobName): a rhythmic FX or a short
// one-shot Rate (more hits between its grid's, up to 4×, at most one per 16th), Cluster (each hit 2-6 hits in 16ths and
// 32nds, falling; as lsd-drops-2's Cluster), Space; Braaam and Crash rev Rate, -, Space; the riser Tone, Length (2 ... 4
// bars), Space; a soundscape Tone, Motion (its slow wave: 8 bars ... 2 bars), Space; shimmer Tone, Length (each note
// longer), Space; birds Tone, Calls (2 ... 4 species), Space. Every knob starts at 0 = 019's sound at its defaults;
// Space: from the pad's room up to a big room and an echo (its own lane). Knobs 5-8: no job (~ce.lkPadValue, kept
// until the next load). The pads light up on a Launchkey in DAW mode (lkPadColours).
lkPadToggle: true,
lkPadKnobNames: ["Level", "Rate", "Cluster", "Space", "-", "-", "-", "-"],
// a pad's knob names: Level, its kind's three, the free ones
lkPadKnobName: { |frame, n, k| if(k.inclusivelyBetween(2, 4)) { padKinds[padKind[n - 36]][k - 2] } { if(k == 1) { "Level" } { "-" } } },
lkPadVelocity: (knob: 1, from: 0.4, to: 0.8),
// by note (36-51): bottom row 36-39 + 44-47, top row 40-43 + 48-51
lkPadNames: ["Glitch", "Hiss", "Braaam", "Accents", "Ticks", "Metal", "Riser", "Clank",
	"Morse", "Drone", "Shimmer", "Rumble", "Crash rev", "Wind", "Static", "Birds"],
lkPadColours: [[7, 5], [7, 5], [11, 9], [11, 9], [7, 5], [7, 5], [11, 9], [11, 9],
	[11, 9], [47, 45], [47, 45], [47, 45], [11, 9], [47, 45], [47, 45], [47, 45]],
padPost: { |frame, n, post, gain| post * padDb[n - 36].dbamp * gain * ce.instPadGain(n) },
// what a running pad plays at 16th k (rel: 16ths since it started), with its knobs; the notes go to its own lane
padNotes: { |frame, track, n, rel, k|
	var top = padTop.indexOf(n), c = top ?? { padBottom.indexOf(n) }, row = if(top.notNil) { 0 } { 1 }, kind = padKind[n - 36];
	var knob = { |i| ce.lkPadValue(n, i) }, cat = [0, 0, 1, 1, 1, 2, 2, 2][c];
	var patternGain = if(track[\texturePatch] == true and: { n == 41 }) { ce.val(metalPatternCC) } { 1 };
	var gain = (knob.(1) / 0.8).squared * patternGain, k1 = knob.(2), k2 = knob.(3), space = knob.(4);
	var lane = ("n" ++ n).asSymbol, voice = bankVoices[n], msgs = List[], notes, extra = if(kind == \hit) { (k2 * 5).round.asInteger } { 0 };
	// its grid in 16ths (019's at Frequency 0.5): a rhythmic FX every beat, a one-shot every 2 bars, the riser its
	// Length (2 ... 4 bars)
	var period = case { kind == \rise } { 16 * (2 + (k2 * 2).round.asInteger) } { cat == 0 } { 4 } { 32 };
	// a rhythmic FX on the bar's grid (it may start on any 16th), a one-shot from its start; Rate adds hits between
	var fire = frame.padFire(if(cat == 0) { k } { rel }, period, if(kind == \rise) { 0 } { k1 }, n);
	// Space: from the pad's room (019's) up to a big room, and an echo up to 0.85 (019's Echo knob); at once
	[["lkRoom", padRoom[c] + ((0.95 - padRoom[c]) * space)], ["lkEcho", 0.85 * space]].do { |x|
		var st = (x[0] ++ n).asSymbol;
		if(ce.stateVal[st] != x[1]) { ce.stateVal[st] = x[1]; msgs.add((msg: [\c_set, ce.stateBus[st], x[1]])) } };
	notes = case
		{ gain == 0 or: { ce.instPadGain(n) <= 0 } } { [] }
		{ voice.notNil and: { ce.patchEventAllows(voice, k).not or: { ce.bankAllows(voice, k).not } } } { [] }
		{ cat == 2 } { frame.padScape(track, c, row, rel, k, k1, k2) }
		{ fire } { frame.padShot(track, c, row, k, 0.3, period, if(kind == \rise) { k1 } { 0 }, extra == 0) }
		{ [] };
	notes = (if(notes.isKindOf(Event)) { notes[\notes] } { notes } ? []).reject { |x| x.isNil };
	// Cluster: the hit's notes again, extra times, each a 32nd or a 16th after the one before, each 0.7 × as loud
	if(fire and: { extra > 0 }) { var hits = notes.select { |x| x[\instrument].notNil }, at = 0;
		notes = notes ++ extra.collect { |j| at = at + if(ce.rand((k * 0.29) + (j * 0.13) + (n * 0.017)) < 0.65) { 0.5 } { 1 };
			hits.collect { |x| x.copy.put(\at, (x[\at] ? 0) + at).put(\post, (x[\post] ? 1) * (0.7 ** (j + 1))) } }.flatten };
	notes.do { |x| if(x[\instrument].notNil) {
		x[\lane] = lane; x[\post] = frame.padPost(n, x[\post] ? 1, gain) } };
	notes ++ msgs
},
// a hit at pos (16ths) on the grid (period); Rate adds hits between: on the grid's 8ths over the knob's first half (up to
// 2× as many), on its 16ths over the second half (up to 4×), at random (the same every pass), at most one per 16th
padFire: { |frame, pos, period, rate, n| var r = ce.rand((pos * 0.37) + (n * 0.011) + 0.5);
	case
	{ (pos % period) == 0 } { true }
	{ (period >= 2) and: { (pos % (period / 2)) == 0 } } { r < (2 * rate).clip(0, 1) }
	{ (period >= 4) and: { (pos % (period / 4)) == 0 } } { r < ((2 * rate) - 1).clip(0, 1) }
	{ false } },
// a rhythmic FX or a one-shot, fired on its grid (cx: complexity, fixed at 0.3; period: its grid in 16ths; tone: the
// riser's Tone; single: no Cluster, so 019's random 32nd doubling of a hit stays, which a Cluster replaces)
padShot: { |frame, track, c, row, k, cx, period, tone = 0, single = true|
	var kit = padKit, root = frame.degMidi(0, 3, track.chapter !? { |l| l.now } ? 0), r = { |x| ce.rand((k * 0.71) + x) };
	var lp = { |lo, hi| (lpOn: 1, bright: 0.6, lo: lo, hi: hi, tone: kit[\tone]) }, out = List[];
	switch((c * 2) + row,
		0, { var m = root + 36 + [0, 7, 12, 3, 10][(r.(1) * (1 + (cx * 4))).floor.asInteger];
			out.add(kit[\syn].(\sine, m, 0.25, lp.(5000, 18000) ++ (hold: 1, fmi: 0.5 + cx, fmh: 3) ++ kit[\adsr].(0.001, 0.05, 0, 0.02)));
			if(single and: { r.(2) < cx }) { out.add(kit[\syn].(\sine, m + 12, 0.15, lp.(5000, 18000) ++ (hold: 1, at: 0.5, fmi: 0.5, fmh: 3)
				++ kit[\adsr].(0.001, 0.04, 0, 0.02))) } },
		1, { var m = root + 24 + (r.(3) * 24).round;
			(1 + (cx * 3).floor).do { |i| out.add(kit[\syn].(\square, m + (5 * i), 0.1, lp.(3000, 12000) ++ (hold: 1, at: i * 0.25)
				++ kit[\adsr].(0.001, 0.03, 0, 0.01))) } },
		2, { var rate = 1.5 + (2 * r.(4));
			out.add(kit[\smp].("dirt/metal-00.wav", "metal", 0.3, lp.(3000, 18000) ++ (hp: 600, hold: 1, rate: rate,
				pan: 0.3 + (0.4 * r.(5))) ++ kit[\adsr].(0.001, 0.08, 0, 0.03), \sdSampleMod));
			if(single and: { r.(6) < cx }) { out.add(kit[\smp].("dirt/metal-00.wav", "metal", 0.2, lp.(3000, 18000) ++ (hp: 600, hold: 1,
				at: 0.5, rate: rate * 0.75) ++ kit[\adsr].(0.001, 0.06, 0, 0.03), \sdSampleMod)) } },
		3, { (if(single and: { r.(7) < cx }) { [0, 0.5] } { [0] }).do { |a| out.add(kit[\noise].(1, 0.25, (hold: 1, at: a,
			bp: 3000 + (6000 * r.(8 + a)), bpq: 3, pan: 0.5 + (0.3 * (r.(9) - 0.5))) ++ kit[\adsr].(0.002, 0.04, 0, 0.02))) } },
		4, { var bars = (period / 16).clip(1, 4), n = 16 * bars, l = lp.(2000, 16000) ++ (bright: 0.5 + (0.5 * tone)), b = 2 ** tone;
			n.do { |s| var p = s / n, t = s / 16;
				out.add(kit[\noise].(0, 0.1 + (0.9 * p * p), l ++ (at: s, hold: 1, bp: 300 * (25 ** p) * b, bpq: 1.5,
					pan: 0.5 + ((0.2 + (0.25 * p)) * sin(2pi * t * (2 + (6 * p))))) ++ kit[\adsr].(0.03, nil, 1, 0.12)));
				out.add(kit[\noise].(0, 0.5 * p, l ++ (at: s, hold: 1, bp: 6000 * ((1 / 12) ** p) * b, bpq: 7,
					pan: 0.5 - (0.3 * sin(2pi * t * 3))) ++ kit[\adsr].(0.03, nil, 1, 0.12)));
				if(cx > 0.3) { out.add(kit[\syn].(\sawtooth, root + (12 * p), 0.06 * p * cx, l ++ (at: s, hold: 1)
					++ kit[\adsr].(0.01, nil, 1, 0.05))) } } },
		5, {
			// Braaam: a huge chord on F (F1, F2 detuned, C3 or G3, the tritone B2), the filter opening slowly, driven, over
			// a sine boom that falls onto F1; Complexity above half: brighter and a fifth up
			var bright = cx > 0.5, env = ce.sdADSR(0.08, 1.2, 0.6, 2.5), fe = ce.sdADSR(0.3, 1.5, nil, nil, [0.005, 0.14, 0, 0.1]);
			var t = root - 24 - 29, cut = if(bright) { 4000 } { 1400 };
			var common = (lpOn: 1, lo: cut, hi: cut, tone: 1, hold: 16, lpenv: 2, la: fe[0], ld: fe[1], ls: fe[2], lr: fe[3], shape: 0.5);
			[[2, 29, 0.5, -1], [2, 41.15, 0.4, 0.3], [2, 40.85, 0.4, 0.7], [3, if(bright) { 55 } { 48 }, 0.18, -1], [2, 47, 0.2, -1]].do { |x|
				out.add(ce.note(\sdSynthMod, common ++ (wave: x[0], freq: (x[1] + t).midicps, amp: 0.5 * x[2], pan: x[3], a: env[0],
					d: env[1], s: env[2], r: env[3], thinF: kit[\thin], tag: ["", "", "sawtooth", "square"][x[0]], g: 0.5 * x[2], midi: x[1] + t))) };
			out.add(ce.note(\sdSynthMod, common ++ (wave: 0, freq: (29 + t).midicps, amp: 0.45, penv: 12, pa: 0.001, pd: 0.4,
				ps: 0.001, pr: 0.01, a: 0.005, d: 1.5, s: 0, r: 2.5, thinF: kit[\thin], tag: "sine", g: 0.45, midi: 29 + t))) },
		6, { out.addAll(ce.fxPad('f:1', if(cx > 0.5) { 0 } { 1 }, 60, 1)[\notes] ? []) },
		7, { out.addAll(ce.fxPad('f:3', 0, root + if(cx > 0.5) { 24 } { 12 }, 1)[\notes] ? []) },
		8, { out.add(kit[\smp].("tr909/cr-00.wav", "rolandtr909_cr", 0.54, lp.(4000, 18000) ++ (rate: -0.6, hold: -1),
			\sdSampleMod)) },
		9, { out.addAll(ce.fxPad('f:2', if(cx > 0.5) { 0 } { 1 }, root, 1)[\notes] ? []) });
	out.asArray
},
// a soundscape at 16th k: it plays all the time and moves with a slow wave (pos: 16ths since it started); rnd wobbles
// it, cx adds layers (both fixed: 0 and 0.3). tone: its Tone (0 = 019's sound, up = brighter: the low-pass opens, the
// band-passes rise, the sines get overtones); k2: its own second knob, by kind (padKinds): Motion (the slow wave: one
// cycle per 8 bars, as 019's at Frequency 0.5, to 2 bars), shimmer's Length (each note up to 4 x as long), birds' Calls
// (2 species, as 019's, to 4)
padScape: { |frame, track, c, row, pos, k, tone, k2|
	var kit = padKit, root = frame.degMidi(0, 3, track.chapter !? { |l| l.now } ? 0), out = List[], rnd = 0, cx = 0.3;
	var cycle = [8, 4, 2][(k2 * 2.99).floor] * 16, x = (pos / cycle) % 1, w = ce.sine(x), cm = 6 ** tone;
	var wob = rnd * (ce.rand((k * 0.31) + c) - 0.5), bar = (pos % 16) == 0, beat = (pos % 4) == 0;
	switch((c * 2) + row,
		10, { if(bar) { out.add(kit[\smp].("dirt/wind-00.wav", "wind", 1.36 * (0.6 + (0.4 * w)), (rate: (0.45 + (0.1 * w) + (0.05 * wob)) * (1 + (0.5 * tone)),
				hold: -1, pan: 0.5 + (0.3 * sin(2pi * x * 3))), \sdSampleMod)) };
			if(cx > 0.6 and: { (pos % 16) == 8 }) { out.add(kit[\smp].("dirt/wind-00.wav", "wind", 0.9 * cx, (rate: 0.6 + (0.1 * wob),
				hold: -1, pan: 0.5 - (0.3 * sin(2pi * x * 3))), \sdSampleMod)) };
			out.add(kit[\noise].(0, 0.1 * (0.5 + (0.5 * w)), (hold: 1, bp: 300 * (12 ** (w + (0.3 * wob)).clip(0, 1)) * (4 ** tone),
				bpq: 1.5, pan: 0.5 + (0.3 * sin(2pi * x * 3))) ++ kit[\adsr].(0.06, nil, 1, 0.12)));
			if(cx > 0.4) { out.add(kit[\noise].(1, 0.06 * cx, (hold: 1, bp: 7000 + (3000 * w), bpq: 4, pan: 0.5 - (0.3 * sin(2pi * x * 2))))
				++ kit[\adsr].(0.06, nil, 1, 0.12)) } },
		11, { if(bar) { var lp = (lpOn: 1, bright: 0, lo: 200 + (1400 * w), hi: 200 + (1400 * w), tone: kit[\tone], hold: 16, cutMul: cm);
			out.add(kit[\syn].(\sawtooth, root - 12 + (wob * 0.5), 0.08, lp ++ kit[\adsr].(0.6, nil, 1, 1.2)));
			out.add(kit[\syn].(\sine, root - 24, 0.12, lp ++ kit[\adsr].(0.6, nil, 1, 1.2)));
			if(cx > 0.4) { out.add(kit[\syn].(\sawtooth, root - 5, 0.05, lp ++ kit[\adsr].(0.8, nil, 1, 1.2))) };
			if(cx > 0.75) { out.add(kit[\syn].(\sine, root, 0.05, lp ++ (fmi: 2 * cx, fmh: 1.5) ++ kit[\adsr].(0.8, nil, 1, 1.2))) } } },
		12, { var crack = ce.rand(k * 0.53 + 7);
			out.add(kit[\noise].(1, 0.05 * (0.4 + (0.6 * crack)) * (1 + (cx * 2 * (crack > 0.85).binaryValue)),
				(hold: 1, bp: 2500 * (3 ** tone), bpq: 4) ++ kit[\adsr].(0.01, nil, 1, 0.05)));
			if(bar) { out.add(kit[\syn].(\sine, root + 36, 0.04, (lpOn: 1, bright: 0.5 + (0.5 * tone), lo: 3000, hi: 12000, tone: kit[\tone],
				hold: 16, penv: 2 * (w - 0.5) + wob, pa: 0.5, pd: 1.5, ps: 1) ++ kit[\adsr].(0.3, nil, 1, 0.5))) } },
		13, { if(beat) { (if(cx > 0.5) { 2 } { 1 }).do { |i| var m = root + 36 + [0, 3, 5, 7, 10, 12][(ce.rand(k + i + 0.21) * 6).floor.asInteger];
			out.add(kit[\syn].(\sine, m + (12 * i), 0.07, (lpOn: 1, bright: 0.5 + (0.5 * tone), lo: 5000, hi: 16000, tone: kit[\tone],
				hold: 4 + (12 * k2), at: i * 2, pan: ce.rand(k + i + 0.77), vib: 4, vibmod: 0.2, fmi: 2.5 * tone, fmh: 2)
				++ kit[\adsr].(0.4, nil, 1, 2.0 + (2 * k2)))) } } },
		14, {
			// Birds: Calls sets how many species call (2 ... 4), each its own call, on its own cycle and side: a
			// falling trill, rising warbler chirps, a short song, a rising whistle
			var m = root + 36, call = { |n, g, len, at, pan, args| out.add(kit[\syn].(\sine, n, g, (lpOn: 1, bright: 0.6 + (0.4 * tone), lo: 3000,
				hi: 16000, tone: kit[\tone], hold: len, at: at, pan: pan, pa: 0.001, ps: 0, pr: 0.01, fmi: 1.2 * tone, fmh: 2.01) ++ args
				++ kit[\adsr].(0.004, nil, 1, 0.03))) };
			(2 + (k2 * 2).round.asInteger).do { |sp| var per = [24, 20, 40, 28][sp], pan = [0.7, 0.18, 0.82, 0.4][sp];
				if((((pos + (sp * 5)) % per) == 0) and: { ce.rand((k * 0.13) + sp) < 0.8 }) { switch(sp,
					0, { 6.do { |i| call.(m + 14 - i, 0.05, 0.3, i * 0.5, pan, (penv: 7, pd: 0.03)) } },
					1, { 4.do { |i| call.(m + 12 + [0, 3, 7, 10][(ce.rand((k * 0.37) + i + sp) * 4).floor.asInteger], 0.04, 0.4,
						i * 0.75, pan, (penv: -12, pd: 0.04, fmi: 0.6, fmh: 2.01)) } },
					2, { [0, 4, 7, 4].do { |d, i| call.(m + d, 0.07, 0.8, i, pan, (penv: 3, pd: 0.06)) } },
					3, { call.(m + 7, 0.07, 2, 0, pan, (penv: -10, pd: 0.25)) }) } } },
		15, { if(bar) { out.add(kit[\noise].(0, 0.5, (lpOn: 1, bright: 0, lo: 150 + (150 * w), hi: 150 + (150 * w), tone: kit[\tone],
				hold: 16, cutMul: cm) ++ kit[\adsr].(0.5, nil, 1, 1)));
			out.add(kit[\syn].(\sine, root - 24, 0.2, (hold: 16) ++ kit[\adsr].(0.5, nil, 1, 1))) };
			if(cx > 0.5 and: { beat }) { out.add(kit[\syn].(\sine, root - 24, 0.15 * cx, (hold: 2, penv: 4, pd: 0.1)
				++ kit[\adsr].(0.005, 0.3, 0, 0.1))) } });
	out.asArray
},
)
)
