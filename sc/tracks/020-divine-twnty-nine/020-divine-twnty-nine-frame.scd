// Frame of the 020 divine twnty nine stem track (020-divine-twnty-nine.track), a prototype: 019-lsd-opus for one Launch
// Control and the Launchkey. Mode 1 (the LC): kick, rumble, sub (one bass synth, ~ce.bassSynth), soft toms, congas,
// tops. The colours are on the Launchkey pads: pad columns 1-3 the bass pads (top: Sub, Acid, 019's groove bass) and
// the lead pads (bottom: Pluck, Saws, 019's FM loop); Sub, Acid, Pluck and Saws are synths the frame plays (padSynth,
// Genre a critical knob: techno, trance, house); column 4 the pump pad (2:1) and the JX strings (2:2). The groove
// bass (2:3), the FM loop (2:5) and column 4 are Mode 2 columns a pad drives (padSync); columns 5-8 019's FX. The LC
// never needs Mode 2; the acid stab (2:4) and the blips (2:6) stay for the keys.
// Columns 7 and 8 are global in both modes (Mode 2's CCs are aliases): column 7 Wumms, Echo, Complexity, Tension
// (fader), Tempo reset, Riser; column 8 Fog, Space, Gate, Thin (fader), Chapter, Break. The Novation Button (next to
// Solo/Arm) toggles critical knob mode (criticalKnobs, CC 105-110), the knobs that must not move by accident: column 7
// Tune, Genre, Swing; column 8 BPM, Chords, Master trim.
// The track starts in F Tight (phrygian). Every column plays degrees of the chord root (progressions, button 1 of the
// pump pad, one chord per 2 bars) in the mood's scale, moved by the bass synth's Tune: frame.degMidi, rootAt.
// Format: sc/lib/stemtrack.scd.
// Wumms (column 7's knob 1) is not a volume: kick, rumble, sub and bass read it per note; no master fader. Chapter = the mood, all on F: Dark (minor), Tight (phrygian), Warm (dorian); it switches at the next bar.
// @col 16:7 7 Global
// @col 2:7 7 Global
// @col 16:8 8 Global
// @col 2:8 8 Global
// @ctl 16:7.k1 Wumms | more low end, punch and drive.
// @ctl 2:7.k1 Wumms | more low end, punch and drive.
// @ctl 16:7.k2 Echo | dry ↔ dotted-8th echo on everything.
// @ctl 2:7.k2 Echo | dry ↔ dotted-8th echo on everything.
// @ctl 16:7.k3 Complexity | every column busier: knobs, pads, cplx steps.
// @ctl 2:7.k3 Complexity | every column busier: knobs, pads, cplx steps.
// @ctl 16:7.fader Tension | density: strings up, echo, reverb, a snare roll.
// @ctl 2:7.fader Tension | density: strings up, echo, reverb, a snare roll.
// @ctl 16:7.b1 Tempo reset | BPM and Tune back to the start.
// @ctl 2:7.b1 Tempo reset | BPM and Tune back to the start.
// @ctl 16:7.b2 Riser | a riser that peaks on the next 8-bar phrase.
// @ctl 2:7.b2 Riser | a riser that peaks on the next 8-bar phrase.
// @ctl g.k1 Fog | clear ↔ muffled (all low-passes down).
// @ctl g.k2 Space | as it is ↔ a big hall on everything.
// @ctl g.k3 Gate | off ↔ 8th chop ↔ 16th chop on everything.
// @ctl g.fader Thin | full ↔ thin (all high-passes up).
// @ctl g.b1 Chapter | mood: dark → tense → warm, at the next bar.
// @ctl g.b2 Break | 1st: low end out. 2nd: all back on the one.
// @lk level Keys Level | mod wheel: volume of the keys, apart from the column's fader.
// @lk k1 Level | every pad: silent ↔ as hit ↔ twice as loud.
// @lk k2 Complexity | every pad: as set ↔ busiest.
// @lk k3 Brightness | every pad: darker ↔ brighter.
// @lk k4 Decay | bass and lead synths: shorter ↔ longer.
// @lk k5 Drive | synths drive, FX crush: less ↔ more.
// @lk k6 Echo | synths and FX: less ↔ more echo.
// @lk k7 Space | every pad: drier ↔ more room.
// @lk k8 Octave | bass and lead synths: an octave down ↔ up.
(
var ce = ~ce, bpm = 134, beat = 60 / bpm, fogCC = 20, tensionCC = 11, bpmCC = 106, tuneCC = 105;
// critical knob mode (the Novation Button): device CC of columns 7 and 8 (Mode 1, Mode 2) → its critical CC
var genreCC = 107, chordsCC = 108, swingCC = 109, trimCC = 110, cxCC = 35, gateCC = 36, gateWas = 0;
var criticalKnobs = (19: 105, 20: 106, 27: 107, 28: 108, 35: 109, 36: 110, 67: 105, 68: 106, 75: 107, 76: 108, 83: 109, 84: 110);
// the drum pads: notes by FX column (top row, bottom row; 019's columns 1-8, set one pad to the right: the first pad
// column holds the bass and lead pads), when each running pad started, the note kit, each FX's level (dB, by id)
var padTop = [41, 42, 43, 48, 49, 50, 51, 40], padBottom = [37, 38, 39, 44, 45, 46, 47, 36], padStarts = (), padLater = (), padKit;
var idDb = [1.5, 10.5, 4, 15, 10, -8.5, 4, -1.5, -8.5, 12, -7.5, -1.5, 4, -2, 3, -4];
// a stem pad plays a Mode 2 column; an FX pad plays one of its variants, each a list of 019's FX (ids: pad column × 2
// + row: 0 Ticks, 1 Glitch, 2 Metal, 3 Hiss, 4 Riser, 6 Clank, 7 Accents, 9 Morse, 11 Drone, 12 Static, 13 Shimmer,
// 14 Birds, 15 Rumble)
var stemPads = (43: '2:1', 39: '2:2', 42: '2:3', 38: '2:5');
var fxPads = (48: [[0], [1], [0, 1]], 44: [[2], [6], [2, 6]], 49: [[3], [7], [3, 7]], 45: [[9], [14], [9, 14]],
	50: [[12]], 46: [[13]], 51: [[15]], 47: [[11]]);
var fxPadVariants = (48: ["Ticks", "Glitch", "Both"], 44: ["Metal", "Clank", "Both"], 49: ["Hiss", "Accents", "Both"],
	45: ["Morse", "Birds", "Both"]);
// the synth bass pads (top row) and lead pads (bottom row) of pad columns 1-2: a synth each, on its own lane, in its
// octave
var synthPads = (40: (i: 0, bass: true, oct: 1, db: -7), 41: (i: 1, bass: true, oct: 2, db: -4),
	36: (i: 3, bass: false, oct: 4, db: 3), 37: (i: 4, bass: false, oct: 4, db: 4.5));
// their 4-bar phrases by genre (techno, trance, house), a bar each: a main motif, its answer, the motif, a turn back;
// 16 steps, a digit the degree of the chord root, "-" holds the note before, "." a rest, "+" the chord (degrees 0, 2,
// 4). Complexity plays every note (busy), the notes on 8ths (as written) or on beats and the 8th before (sparse)
var bassFigs = [[".00.0.00.00.0.03", ".00.0.00.00.0.04", ".33.3.33.33.3.32", ".00.0.00.44.4.75"],
	["..07..07..07..07", "..07..07..07..07", "..29..29..29..29", "..18..18..47..47"],
	["0..0.7..0..3.4..", "0..0.7..0..4.3..", "3..3.9..3..5.4..", "0..0.7..4.3.2.0."]];
var leadFigs = [["0-.3.0..5-.3.0..", "0-.3.0..7-.5.3..", "0-.3.0..5-.3.0..", "4-.3.2..0---...."],
	["7.4.2.4.7.4.9-7-", "8.5.3.5.8.5.9-8-", "7.4.2.4.7.4.2-4-", "5.4.2.0.4---2---"],
	["..+..+....4.5.4.", "..+..+....2.4.2.", "..+..+....4.5.7-", "5-4-2-0-..+....."]];
// the note of a phrase at step s of bar b for Complexity cx (0-2): [char, length in 16ths] or nil
var phraseAt = { |bar, s, cx| var c = bar[s], len = 1;
	if(c != $. and: { c != $- } and: { (cx >= 2) or: { if(cx == 1) { s.even } { (s % 4 == 0) or: { s % 8 == 6 } } } }) {
		while { (s + len < 16) and: { bar[s + len] == $- } } { len = len + 1 }; [c, len] } };
var genreNames = ["Techno", "Trance", "House"];
// the knobs of a stem pad: knob → the column's control (knob 1 = its fader, knob 3 = Variant: its pattern)
var stemKnobs = (2: \k3, 4: \k1, 5: \k2), riser = (on: false, start: nil, bars: 0);
var moods = [(name: "Dark", steps: [0, 2, 3, 5, 7, 8, 10]), (name: "Tight", steps: [0, 1, 3, 5, 7, 8, 10]),
	(name: "Warm", steps: [0, 2, 3, 5, 7, 9, 10])];
var beatNames = ["Beat on", "Beat off"];
var progs = [[0, 0, 0, 0], [0, 0, -2, -2], [0, 3, 0, 3], [0, -2, -3, -2], [0, 2, 3, 2], [0, 0, 4, 3], [3, 3, 0, 0], [0, 5, 3, 4]];
var progNames = ["1", "1–6", "1–4", "1–6–5–6", "1–3–4–3", "1–5–4", "4–1", "1–6–4–5"];
var padColours = [["7", [0, 2, 4, 6]], ["9", [0, 2, 4, 6, 8]], ["Fourths", [0, 3, 6, 9]], ["Fifths", [0, 4, 8]]];
var anyChord = ~ce.chordOf("Fm7", "f1", "c4 eb4 f4 ab4", "f g ab bb c db eb");
(
chapterBars: 1,
masterless: true,
global: (fog: fogCC, thin: 12, tension: tensionCC, wumms: 19, delay: 27, space: 28, tune: tuneCC, bpm: bpmCC,
	complexity: cxCC, swing: swingCC),
aliases: (67: 19, 75: 27, 83: cxCC, 59: tensionCC, 91: 43),
criticalKnobs: criticalKnobs,
// the pump pad's and the strings' Tension maps read Tension (CC 11), not CC 36 (Gate here)
mapsFollowTension: true,
// the mix (offline renders, loudness of each pad alone at a full hit): the LC's kick and sub 3 dB up, the pads 5 dB
// down (all 16 pads at a full hit with the Launchkey Level up stay under the whole LC); bass pads 8 dB under the sub,
// leads a dB under those, chords and strings (Tension up) a little lower, FX lower, textures lowest;
// the stem slots by slotGains, the synth pads by db, the FX by idDb
slotGains: ('1:1': 3.dbamp, '1:3': 3.dbamp, '2:3': 4.dbamp, '2:5': -6.5.dbamp, '2:1': 1.dbamp, '2:2': -1.5.dbamp),
criticalNames: (105: "Tune", 106: "BPM", 107: "Genre", 108: "Chords", 109: "Swing", 110: "Master trim"),
padColours: padColours,
build: { |frame, track, ce|
	frame[\track] = track;
	ce.onCC(bpmCC, { |v, send| ce.liveBpm(track, (bpm + ((v - 0.5) * 40)).round, send) });
	ce.onCC(43, { |v, send| if(v > 0.5) { ce.setCC(bpmCC, 0.5, send); ce.setCC(tuneCC, 0.5, send) } });
	track.prog = ce.latch(1, 0, { |i| ce.status("Pads", progNames[i]); ce.uiPush });
	ce.uiRows['colour:1'] = (latch: track.prog, names: progNames);
	track.colour = ce.latch(1, 0, { |i| ce.status("Colour", padColours[i][0]); ce.uiPush });
	ce.cycleButton(93, padColours.size, { |s| track.colour.pending = s });
	riser.on = false; riser.start = nil;
	// Genre goes round: techno → trance → house → techno (~ce.knobTurn)
	ce.endless.add(genreCC);
	ce.onCC(genreCC, { |v| ce.status("Genre", genreNames[(((v * 127).round % 127) / 127 * 3).floor.asInteger.min(2)]) });
	ce.onCC(chordsCC, { |v| var i = (v * progs.size).floor.asInteger.min(progs.size - 1);
		if(track.prog.pending != i) { track.prog.pending = i; ce.status("Chords (next)", progNames[i]) } });
	// Master trim: the output level before the limiter, as the engine has it at 75 %: 0 = 18 dB down, 100 % = 6 dB up
	ce.onCC(trimCC, { |v, send| send.([\n_set, ce.masterNode, \trimDb, ce.trimDb + ((v - 0.75) * 24)]) });
	ce.onPress(51, { riser.on = riser.on.not; riser.start = nil; ce.status("Riser", if(riser.on) { "next phrase" } { "off" }) });
},
// the degree in the mood's scale from F<oct>, moved by the bass synth's Tune; octaves wrap, also below
degMidi: { |frame, deg, oct, mood| var st = deg.ceil.asInteger;
	(12 * (oct + 1)) + 5 + (frame[\track] !? { |t| ce.bassTune(t) } ? 0) + moods[mood].steps[st % 7] + (12 * (st / 7).floor) },
// the acid stab (2:4) plays in a bar unless Vanish (the stab synth's job, at its default here) left it out: rand at the
// bar start, up to 85 % of the bars; the blips play in the bars it leaves while its fader (CC 56) is up
stabHere: { |frame, track, b| track.ce.rand(b) >= (0.85 * track.ce.synthKnobs(track, "stab-synth")[\vanish]) },
stabGap: { |frame, track, b| frame.stabHere(track, b).not and: { track.ce.val(56) > 0 } },
rootAt: { |frame, track, b| progs[track.prog.atBar(b)][(b / 2).floor % 4] },
nextChords: { |frame, track| var l = track.prog;
	l.pending = (l.pending + 1) % progs.size; track.ce.status("Pads (next)", progNames[l.pending]) },
chordAt: { |frame, track, bar| anyChord },
uiHead: { |frame, track, ce|
	var pend = { |now, next| if(now == next) { [now] } { [now, next] } };
	[["Chapter"] ++ pend.("F " ++ moods[track.chapter.now].name, "F " ++ moods[track.chapter.pending].name),
	 ["Colour"] ++ pend.(padColours[track.colour.now][0], padColours[track.colour.pending][0]),
	 ["Break"] ++ pend.(beatNames[track.breakL.now], beatNames[track.breakL.pending]), ["Keys", ce.lkColumnLabel]]
},
uiGlobal: { |frame, track, ce| (b1: ["F " ++ moods[track.chapter.now].name, "F " ++ moods[track.chapter.pending].name],
	b2: [beatNames[track.breakL.now], beatNames[track.breakL.pending]], b2on: track.breakL.pending == 1) },
orbits: (1: (ir: "ir/orbit-1.6.wav", delay: [0.75 * beat, 0.3]), 2: (ir: "ir/orbit-4.wav", delay: [0.75 * beat, 0.58]),
	3: (ir: "ir/orbit-2.6.wav", delay: [0.25 * beat, 0.45]), 4: (ir: "ir/orbit-6.5.wav", delay: [0.75 * beat, 0.55])),
// the global Space (column 8 knob 2) and Echo (column 7 knob 2): every column into orbit 4, a 6.5 s hall and a dotted
// 8th echo of its own, whatever the column's own room and echo
globalOrbit: 4,
// state buses: room and echo amounts the language derives from knobs (columns whose Space is scaled, echo throws)
states: { var e = (lkLevel: 0, lkBright: 0.5);
	[0.27, 0.27, 0.44, 0.44, 0.44, 0.7, 0.7, 0.7].do { |r, i| e[("lkRoom" ++ (i + 1)).asSymbol] = r; e[("lkEcho" ++ (i + 1)).asSymbol] = 0;
		e[("lkCrush" ++ (i + 1)).asSymbol] = 0 };
	6.do { |i| e[("synRoom" ++ (i + 1)).asSymbol] = 0.27; e[("synEcho" ++ (i + 1)).asSymbol] = 0; e[("synCrush" ++ (i + 1)).asSymbol] = 0 };
	e }.value,
samples: ["tr909/bd-01.wav", "tr909/oh-00.wav", "tr909/hh-00.wav", "tr909/rim-00.wav",
	// the Launchkey's drum pads: metal, the crash and wind (017-lsd-fx-2's)
	"dirt/metal-00.wav", "tr909/cr-00.wav", "dirt/wind-00.wav"],

stems: [
	// the drum pads' FX: one lane per pad column, its room and echo from the Space of the pad that plays (padNotes)
	(name: \lk, sounds: [\sdSampleMod, \sdSynthMod, \sdNoise], tensionEcho: false, thin: false,
		lanes: (1..8).collect { |c| (name: ("c" ++ c).asSymbol, orbit: 1, level: 1.0, roomR: ("lkRoom" ++ c).asSymbol,
			echoSend: ("lkEcho" ++ c).asSymbol, crush: ("lkCrush" ++ c).asSymbol) }
			++ (1..6).collect { |i| (name: ("s" ++ i).asSymbol, orbit: 1, level: 1.0, roomR: ("synRoom" ++ i).asSymbol,
				echoSend: ("synEcho" ++ i).asSymbol, crush: ("synCrush" ++ i).asSymbol) },
		// a note a whole 16th or more ahead (a riser's sweep, a burst) waits here for its own 16th (padLater): sent at
		// once, a few long risers fill the server's queue of timed messages and every later note is dropped
		// The Riser (column 7 button 2, CC 51) rides here too: its 4-bar sweep starts so that it peaks on the next 8-bar
		// phrase at least 4 bars away, on lane 3, louder with Tension; a second press drops what is left of it
		notes: { |k| var tr = ce.track, out = List[], send = { |m| out.add((msg: m)) };
			var later = { |key, x| var at = x[\at] ? 0, t = (k + at.floor).asInteger;
				if(x[\instrument].notNil and: { at >= 1 }) { padLater[t] = (padLater[t] ? List[]).add([key, x.put(\at, at.frac)]) }
					{ out.add(x) } };
			padKit = padKit ?? { ce.grooveKit };
			tr[\frame].padSync(tr, send);
			// Gate (column 8 knob 3): up to half a chop of 8ths, past half of 16ths, deeper as it turns. The depth goes out
			// on every step (a change never waits for the next chop), and a step that switches the gate on or off also
			// opens the chop, so the level never sticks at a closed or a leftover depth
			ce.val(gateCC) !? { |gv| var six = gv > 0.5, depth = (gv * 2).min(1), switched = (gv > 0) != (gateWas > 0);
				if(gv > 0 or: { gateWas > 0 }) { out.add((msg: [\n_set, ce.masterNode, \gate, depth]
					++ if(six or: { k.even } or: { switched }) { [\t_step, 1, \gateLen, (if(six) { 0.5 } { 1 }) * 15 / tr.bpm] } { [] })) };
				gateWas = gv };
			if(riser.on and: { riser.start.isNil } and: { k % 16 == 0 }) {
				riser.start = ((((k / 16) + 4) / 8).ceil * 8 - 4) * 16 };
			if(riser.on and: { riser.start == k }) { tr[\frame].padShot(tr, 2, 0, k, 0.5, 64).do { |x|
				if(x[\instrument].notNil) { x[\lane] = \c3; x[\post] = (x[\post] ? 1) * 0.56 * idDb[4].dbamp
					* (1 + ce.val(tensionCC)) };
				later.(\riser, x) } };
			if(riser.on and: { riser.start.notNil } and: { k >= (riser.start + 64) }) {
				riser.on = false; riser.start = nil; ce.status("Riser", "landed") };
			padStarts.keys.do { |n| if(ce.lkOn[n].isNil) { padStarts.removeAt(n) } };
			ce.lkOn.keysDo { |n| var start = padStarts[n] ?? { var s = (k / 16).ceil * 16; padStarts[n] = s; s };
				if(k >= start) { tr[\frame].padNotes(tr, n, k - start, k).do { |x| later.(n, x) } } };
			padLater.keys.select { |t| t < k }.do { |t| padLater.removeAt(t) };
			(padLater.removeAt(k.asInteger) ? []).do { |nx|
				if(if(nx[0] == \riser) { riser.on } { ce.lkOn[nx[0]].notNil }) { out.add(nx[1]) } };
			out }),
],
// the Launchkey's start values: the mod wheel at a third, the key tone neutral
// the Launchkey's start values: the mod wheel at a third, the pad knobs neutral (Complexity as set)
lkStart: (1: 0.34, 21: 0.5, 22: 0, 23: 0.5, 24: 0.5, 25: 0.5, 26: 0.5, 27: 0.5, 28: 0.5),
// LAUNCHKEY MK4 25 (optional; live: sc/lib/controls.scd calls these). The keys play one Mode 2 column (lkKeys,
// sc/lib/stemtrack.scd; every one has a keys hook in its code, the FM mallets loop, 2:5, at the start): a second player on the
// keys, the first one shaping the column on the Launch Control. Its knobs and buttons reach the keys, its fader does
// not (it keeps playing its own hits). The keys play the FM loop, the mod wheel (CC 1) is their level. The knobs
// 1-8 act on every pad at once (lkPadTarget: false; padKnob): Level, Complexity, Brightness, Decay, Drive, Echo,
// Space, Octave; a pad's own knob values come from the tap (Level) and its defaults.
lkKeys: (slots: ['2:1', '2:2', '2:3', '2:4', '2:5', '2:6'], start: '2:5', pan: false,
	level: \lkLevel, tone: \lkBright),
lkPadTarget: false,
lcPages: 1,
lkCtl: { |ce, num, v, send|
	switch(num,
		// the keys as loud as the lead pads with the mod wheel up (1.7 times the wheel)
		1, { ce.setState(\lkLevel, 1.7 * v, send) });
	if((21..28).includes(num)) { ce.track !? { |t| t[\frame].padGlobal(t, send) } }
},
// a pad's knob i as it plays: its own value with the Launchkey knob of the same job on top (knob 1 Level: × 0 … 2,
// knob 2 Complexity: lifted towards busiest, knobs 3-7 Brightness, Decay, Drive, Echo, Space: ± half, on the pad
// knobs that do that job)
padKnob: { |frame, n, i| var v = ce.lkPadValue(n, i), lk = { |j, d| ce.lkCC[20 + j] ? d }, job;
	job = case
		{ synthPads[n].notNil } { (4: 3, 5: 4, 6: 5, 7: 6, 8: 7)[i] }
		{ fxPads[n].notNil } { (5: 5, 6: 6, 7: 7)[i] }
		{ stemPads[n].notNil } { var c = ce.track[\columns][stemPads[n]][\stem][\controls];
			if(i == 4 and: { c[\k1][\label] == "Brightness" }) { 3 } { if(i == 5 and: { c[\k2][\label] == "Space" }) { 7 } } };
	case
		{ i == 1 } { (v * 2 * lk.(1, 0.5)).min(1) }
		{ i == 2 } { var g = lk.(2, 0); v + (g * (1 - v)) }
		{ job.notNil } { (v + lk.(job, 0.5) - 0.5).clip(0, 1) }
		{ v } },
// a Launchkey knob turned: every stem pad's column and every playing pad's lane follow at once
padGlobal: { |frame, track, send|
	// not before the columns started (the start values come in first)
	if(track[\prog].notNil and: { track[\columns].every { |c| c[\patLatch].notNil } }) { frame.padSync(track, send) };
	ce.lkOn.keysDo { |n| frame.padStates(n).do { |x| if(ce.stateVal[x[0]] != x[1]) { ce.stateVal[x[0]] = x[1];
		send.([\c_set, ce.stateBus[x[0]], x[1]]) } } } },
// the lane states of a synth or FX pad: [state, value] (Echo, Space; an FX pad's Crush)
padStates: { |frame, n| var knob = { |i| frame.padKnob(n, i) };
	case
		{ synthPads[n].notNil } { var i = synthPads[n][\i] + 1;
			[[("synEcho" ++ i).asSymbol, 0.85 * knob.(7)], [("synRoom" ++ i).asSymbol, 0.1 + (0.85 * knob.(8))]] }
		{ fxPads[n].notNil } { var c = (padTop.indexOf(n) ?? { padBottom.indexOf(n) }) + 1;
			[[("lkRoom" ++ c).asSymbol, 0.1 + (0.85 * knob.(7))], [("lkEcho" ++ c).asSymbol, 0.85 * knob.(6)],
				[("lkCrush" ++ c).asSymbol, knob.(5)]] }
		{ [] } },
// The drum pads. Stem pads (stemPads) play a Mode 2 column: a tap turns it on, its Level (knob 1, set by how hard the
// tap hits: 0-100 %, lkPadVelocity; on every pad) is the column's fader, knob 2 its row 3,
// knob 4 / 5 its rows 1 / 2, knob 3 (Variant) its pattern at the next bar; on the pump pad knob 6 is the chord colour
// (padSync). FX pads
// (fxPads) play 019's FX: knob 2 Complexity (more layers and hits), knob 3 Variant (which FX, or two together), then
// Burst, Crush, Echo, Space, Resonance as in 019; Crush, Echo and Space act on the pad column's lane. A tap turns a
// pad on and makes it the knobs' target, the next tap turns it off; a long press targets it without starting it, the
// buttons beside the knobs step the target (lkPadToggle, sc/lib/controls.scd).
lkPadToggle: true,
lkPadVelocity: (knob: 1, from: 0, to: 1),
padKnobName: { |frame, n, k| var col = stemPads[n] !? { |s| ce.track[\columns][s] }, lab = { |kk| col[\stem][\controls][kk][\label] };
	if(synthPads[n].notNil) { ["Level", "Complexity", "Octave", "Brightness", "Decay", "Drive", "Echo", "Space"][k - 1] } {
	if(col.isNil) { ["Level", "Complexity", "Variant", "Burst", "Crush", "Echo", "Space", "Resonance"][k - 1] } {
		["Level", lab.(\k3), "Variant", lab.(\k1), lab.(\k2),
			if(stemPads[n] == '2:1') { "Colour" } { "–" }, "–", "–"][k - 1] } } },
// the latches a stem pad's knobs pick: [latch, choices, knob]
padLatches: { |frame, track, slot| var col = track[\columns][slot];
	if(slot == '2:1') { [[col[\patLatch], col[\pats].size, 3], [track.colour, padColours.size, 6]] } {
		col !? { [[col[\patLatch], col[\pats].size, 3]] } ? [] } },
// a knob turned on a pad acts at once: a stem pad's column follows it, an FX pad's Crush, Echo and Space (knobs 5-7)
// move its lane
padTurn: { |frame, track, n, k, v, send|
	if(synthPads[n].notNil) { if(k >= 7) { var st = ((if(k == 7) { "synEcho" } { "synRoom" }) ++ (synthPads[n][\i] + 1)).asSymbol;
		var x = if(k == 7) { 0.85 * v } { 0.1 + (0.85 * v) }; ce.stateVal[st] = x; send.([\c_set, ce.stateBus[st], x]) } } {
	if(stemPads[n].notNil) { frame.padSync(track, send) } {
		if([5, 6, 7].includes(k) and: { fxPads[n].notNil }) { var c = (padTop.indexOf(n) ?? { padBottom.indexOf(n) }) + 1;
			var st = (["lkCrush", "lkEcho", "lkRoom"][k - 5] ++ c).asSymbol, x = [v, 0.85 * v, 0.1 + (0.85 * v)][k - 5];
			ce.stateVal[st] = x; send.([\c_set, ce.stateBus[st], x]) } } } },
// every 16th: each stem pad's column follows its pad (fader at 0 while the pad is off)
padSync: { |frame, track, send|
	stemPads.keysValuesDo { |n, slot| var ccs = ce.slotCCs(slot), on = ce.lkOn[n].notNil;
		var lv = if(on) { (frame.padKnob(n, 1) / 0.8).min(1) } { 0 };
		if(track[\columns][slot].notNil) {
			if(ce.val(ccs[\fader]) != lv) { ce.setCC(ccs[\fader], lv, send) };
			stemKnobs.keysValuesDo { |i, kk| var v = frame.padKnob(n, i); if(ce.val(ccs[kk]) != v) { ce.setCC(ccs[kk], v, send) } };
			frame.padLatches(track, slot).do { |x| var idx = (ce.lkPadValue(n, x[2]) * x[1]).floor.asInteger.min(x[1] - 1);
				if(x[0].pending != idx) { x[0].pending = idx } } } } },
// a pad's knob values until turned: a stem pad's from its column now, an FX pad's Space by its kind
lkPadDefaults: { |frame, n| var slot = stemPads[n], track = ce.track, out = [0, 0.5, 0, 0, 0, 0, 0.3, 0], ccs;
	if(synthPads[n].notNil) { out = [0, 0.85, 0.5, 0.5, 0.4, 0, 0, 0.2] };
	if(slot.notNil and: { track.notNil }) { ccs = ce.slotCCs(slot);
		out = [0, ce.val(ccs[\k3]), 0, ce.val(ccs[\k1]), ce.val(ccs[\k2]), 0, 0, 0];
		frame.padLatches(track, slot).do { |x| out[x[2] - 1] = (x[0].pending + 0.5) / x[1] } };
	if([46, 47, 50, 51].includes(n)) { out[6] = 0.7 };
	out },
// by note (36-51): bottom row 36-39 + 44-47, top row 40-43 + 48-51
lkPadNames: ["Pluck", "Saws", "FM loop", "Strings", "Sub", "Acid", "Groove bass", "Pump pad",
	"Metal", "Signals", "Shimmer", "Drone", "Clicks", "Noise", "Static", "Thunder"],
// bass red, leads yellow, chords green, FX orange, textures blue
lkPadColours: [[15, 13], [15, 13], [15, 13], [23, 21], [7, 5], [7, 5], [7, 5], [23, 21],
	[11, 9], [11, 9], [47, 45], [47, 45], [11, 9], [11, 9], [47, 45], [47, 45]],
// what a running FX pad plays at 16th k (rel: 16ths since it started): its variant's FX, each on its 019 grid; the
// notes go to the pad column's lane
padNotes: { |frame, track, n, rel, k| if(synthPads[n].notNil) { frame.padSynth(track, n, k) } {
	var variants = fxPads[n], c = padTop.indexOf(n) ?? { padBottom.indexOf(n) }, knob = { |i| frame.padKnob(n, i) };
	var gain = (knob.(1) / 0.8).squared, cx = ce.complexityLift(knob.(2)), burst = 1 + (knob.(4) * 7).round.asInteger, crush = knob.(5);
	var echo = knob.(6), space = knob.(7), res = knob.(8), cut = 300 * (20 ** ce.sine(k / 32));
	var lane = ("c" ++ (c + 1)).asSymbol, msgs = List[], notes = List[], ids;
	if(variants.notNil) {
		ids = variants[(knob.(3) * variants.size).floor.asInteger.min(variants.size - 1)];
		frame.padStates(n).do { |x| var st = x[0];
			if(ce.stateVal[st] != x[1]) { ce.stateVal[st] = x[1]; msgs.add((msg: [\c_set, ce.stateBus[st], x[1]])) } };
		if(gain > 0) { ids.do { |id| var oc = id div: 2, row = id % 2, cat = [0, 0, 1, 1, 1, 2, 2, 2][oc];
			var period = [4, 32, 1][cat], fire = (rel % period) == 0, these;
			these = case
				{ cat == 2 } { frame.padScape(track, oc, row, rel, k, cx, 0, cx) }
				{ fire } { frame.padShot(track, oc, row, k, cx, period) }
				{ [] };
			these = (if(these.isKindOf(Event)) { these[\notes] } { these } ? []).reject { |x| x.isNil };
			if(fire and: { cat < 2 }) { these = these ++ (burst.min(period) - 1).collect { |j|
				these.select { |x| x[\instrument].notNil }.collect { |x| x.copy.put(\at, (x[\at] ? 0) + j + 1) } }.flatten };
			these.do { |x| if(x[\instrument].notNil) {
				x[\lane] = lane; x[\post] = (x[\post] ? 1) * idDb[id].dbamp * gain;
				if(res > 0) { x.putAll((lpOn: 1, bright: 0, lo: (x[\lo] ? cut).min(cut), hi: (x[\lo] ? cut).min(cut), lpq: 1 + (14 * res))) } } };
			notes.addAll(these) } } };
	notes ++ msgs } },
// a bass or lead pad at 16th k: the global Genre (a critical knob, endless) picks techno, trance or house figures and leans
// the sound (techno darker and shorter, trance brighter and longer, house rounder), Complexity (knob 2, lifted by the
// global one; high until turned) busy, as written or sparse, Octave (knob 3) down, as is, up; Brightness, Decay and
// Drive shape the synth, Echo and Space the pad's lane
padSynth: { |frame, track, n, k|
	var p = synthPads[n], knob = { |i| frame.padKnob(n, i) }, b = (k / 16).floor, s = k % 16, i = p[\i], kit = padKit ?? { padKit = ce.grooveKit; padKit };
	var gain = (knob.(1) / 0.8).squared, cx = (ce.complexityLift(knob.(2)) * 3).floor.asInteger.min(2);
	var g = (((ce.val(genreCC) * 127).round % 127) / 127 * 3).floor.asInteger.min(2), oct = p[\oct] + (knob.(3) * 3).floor.asInteger.min(2) - 1
		+ ((ce.lkCC[28] ? 0.5) * 3).floor.asInteger.min(2) - 1;
	var bright = knob.(4), dec = knob.(5), drive = knob.(6), lane = ("s" ++ (i + 1)).asSymbol, out = List[];
	var hit = phraseAt.((if(p[\bass]) { bassFigs } { leadFigs })[g][b % 4], s, cx), mood = track.chapterAt(b);
	var c = hit !? { hit[0] } ? $., lean = [0.75, 1.25, 1][g];
	var len = if(hit.notNil and: { hit[1] > 1 }) { hit[1] - 0.2 } { if(p[\bass]) { [0.8, 0.9, 2][g] } { [1, 1.5, 2][g] } };
	var acc = if(s % 4 == 2) { 1 } { 0.8 };
	frame.padStates(n).do { |x| var st = x[0];
		if(ce.stateVal[st] != x[1]) { ce.stateVal[st] = x[1]; out.add((msg: [\c_set, ce.stateBus[st], x[1]])) } };
	if(gain > 0 and: { c != $. }) {
		(if(c == $+) { [0, 2, 4] } { [c.digit] }).do { |d|
			var m = frame.degMidi(d + frame.rootAt(track, b), oct, mood), amp = gain * acc * p[\db].dbamp;
			var base = (lpOn: 1, bright: bright, tone: kit[\tone], hold: len, lane: lane, shape: 0.7 * drive);
			var syn = { |wave, mm, gg, args, env| out.add(kit[\syn].(wave, mm, gg * amp, base ++ args ++ kit[\adsr].(*env))) };
			switch(i,
				0, { syn.(\sine, m, 0.9, (lo: 120, hi: 1500 * lean), [0.003, 0.1 + (0.5 * dec), 0.6, 0.05]);
					syn.(\triangle, m, [0.15, 0.2, 0.35][g], (lo: 120, hi: 1500 * lean), [0.003, 0.1 + (0.5 * dec), 0.6, 0.05]) },
				1, { syn.(\sawtooth, m, 0.55, (lo: 140, hi: 2400 * lean, lpq: 7, lpenv: 3 * acc, la: 0.002, ld: 0.05 + (0.3 * dec),
					ls: 0, lr: 0.05), [0.002, 0.2, 0.8, 0.03]) },
				3, { syn.(\square, m, 0.25, (lo: 400, hi: 6000 * lean, lpenv: 3, la: 0.001, ld: 0.04 + (0.3 * dec), ls: 0, lr: 0.05,
						pan: 0.42), [0.001, 0.1 + (0.4 * dec), 0, 0.05]);
					syn.(\sawtooth, m + 12, 0.1, (lo: 400, hi: 6000 * lean, pan: 0.58), [0.001, 0.08 + (0.3 * dec), 0, 0.05]) },
				4, { [-0.15, 0, 0.15].do { |dt, j| syn.(\sawtooth, m + dt, 0.16, (lo: 800, hi: 9000 * lean, pan: 0.3 + (0.2 * j)),
					[0.005, 0.2 + (0.6 * dec), 0.5, 0.1]) } }) } };
	out },
// a rhythmic FX or a one-shot, fired on its grid (cx: complexity, fixed at 0.3; period: its grid in 16ths)
padShot: { |frame, track, c, row, k, cx, period|
	var kit = padKit, root = frame.degMidi(0, 3, track.chapter !? { |l| l.now } ? 0), r = { |x| ce.rand((k * 0.71) + x) };
	var lp = { |lo, hi| (lpOn: 1, bright: 0.6, lo: lo, hi: hi, tone: kit[\tone]) }, out = List[];
	switch((c * 2) + row,
		0, { var m = root + 36 + [0, 7, 12, 3, 10][(r.(1) * (1 + (cx * 4))).floor.asInteger];
			out.add(kit[\syn].(\sine, m, 0.25, lp.(5000, 18000) ++ (hold: 1, fmi: 0.5 + cx, fmh: 3) ++ kit[\adsr].(0.001, 0.05, 0, 0.02)));
			if(r.(2) < cx) { out.add(kit[\syn].(\sine, m + 12, 0.15, lp.(5000, 18000) ++ (hold: 1, at: 0.5, fmi: 0.5, fmh: 3)
				++ kit[\adsr].(0.001, 0.04, 0, 0.02))) } },
		1, { var m = root + 24 + (r.(3) * 24).round;
			(1 + (cx * 3).floor).do { |i| out.add(kit[\syn].(\square, m + (5 * i), 0.1, lp.(3000, 12000) ++ (hold: 1, at: i * 0.25)
				++ kit[\adsr].(0.001, 0.03, 0, 0.01))) } },
		2, { var rate = 1.5 + (2 * r.(4));
			out.add(kit[\smp].("dirt/metal-00.wav", "metal", 0.3, lp.(3000, 18000) ++ (hp: 600, hold: 1, rate: rate,
				pan: 0.3 + (0.4 * r.(5))) ++ kit[\adsr].(0.001, 0.08, 0, 0.03), \sdSampleMod));
			if(r.(6) < cx) { out.add(kit[\smp].("dirt/metal-00.wav", "metal", 0.2, lp.(3000, 18000) ++ (hp: 600, hold: 1,
				at: 0.5, rate: rate * 0.75) ++ kit[\adsr].(0.001, 0.06, 0, 0.03), \sdSampleMod)) } },
		3, { (if(r.(7) < cx) { [0, 0.5] } { [0] }).do { |a| out.add(kit[\noise].(1, 0.25, (hold: 1, at: a,
			bp: 3000 + (6000 * r.(8 + a)), bpq: 3, pan: 0.5 + (0.3 * (r.(9) - 0.5))) ++ kit[\adsr].(0.002, 0.04, 0, 0.02))) } },
		4, { var bars = (period / 16).clip(1, 4), n = 16 * bars, l = lp.(2000, 16000) ++ (bright: 0.5);
			n.do { |s| var p = s / n, t = s / 16;
				out.add(kit[\noise].(0, 0.1 + (0.9 * p * p), l ++ (at: s, hold: 1, bp: 300 * (25 ** p), bpq: 1.5,
					pan: 0.5 + ((0.2 + (0.25 * p)) * sin(2pi * t * (2 + (6 * p))))) ++ kit[\adsr].(0.03, nil, 1, 0.12)));
				out.add(kit[\noise].(0, 0.5 * p, l ++ (at: s, hold: 1, bp: 6000 * ((1 / 12) ** p), bpq: 7,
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
// a soundscape at 16th k: it plays all the time and moves with a slow wave (one cycle per 16 bars at Frequency 0 to
// 2 bars at 1; pos: 16ths since it started plus Offset); rnd wobbles it, cx adds layers (both fixed: 0 and 0.3)
padScape: { |frame, track, c, row, pos, k, f, rnd, cx|
	var kit = padKit, root = frame.degMidi(0, 3, track.chapter !? { |l| l.now } ? 0), out = List[];
	var cycle = [16, 8, 4, 2][(f * 3.99).floor] * 16, x = (pos / cycle) % 1, w = ce.sine(x);
	var wob = rnd * (ce.rand((k * 0.31) + c) - 0.5), bar = (pos % 16) == 0, beat = (pos % 4) == 0;
	switch((c * 2) + row,
		10, { if(bar) { out.add(kit[\smp].("dirt/wind-00.wav", "wind", 1.36 * (0.6 + (0.4 * w)), (rate: 0.45 + (0.1 * w) + (0.05 * wob),
				hold: -1, pan: 0.5 + (0.3 * sin(2pi * x * 3))), \sdSampleMod)) };
			if(cx > 0.6 and: { (pos % 16) == 8 }) { out.add(kit[\smp].("dirt/wind-00.wav", "wind", 0.9 * cx, (rate: 0.6 + (0.1 * wob),
				hold: -1, pan: 0.5 - (0.3 * sin(2pi * x * 3))), \sdSampleMod)) };
			out.add(kit[\noise].(0, 0.1 * (0.5 + (0.5 * w)), (hold: 1, bp: 300 * (12 ** (w + (0.3 * wob)).clip(0, 1)),
				bpq: 1.5, pan: 0.5 + (0.3 * sin(2pi * x * 3))) ++ kit[\adsr].(0.06, nil, 1, 0.12)));
			if(cx > 0.4) { out.add(kit[\noise].(1, 0.06 * cx, (hold: 1, bp: 7000 + (3000 * w), bpq: 4, pan: 0.5 - (0.3 * sin(2pi * x * 2))))
				++ kit[\adsr].(0.06, nil, 1, 0.12)) } },
		11, { if(bar) { var lp = (lpOn: 1, bright: 0, lo: 200 + (1400 * w), hi: 200 + (1400 * w), tone: kit[\tone], hold: 16);
			out.add(kit[\syn].(\sawtooth, root - 12 + (wob * 0.5), 0.08, lp ++ kit[\adsr].(0.6, nil, 1, 1.2)));
			out.add(kit[\syn].(\sine, root - 24, 0.12, lp ++ kit[\adsr].(0.6, nil, 1, 1.2)));
			if(cx > 0.4) { out.add(kit[\syn].(\sawtooth, root - 5, 0.05, lp ++ kit[\adsr].(0.8, nil, 1, 1.2))) };
			if(cx > 0.75) { out.add(kit[\syn].(\sine, root, 0.05, lp ++ (fmi: 2 * cx, fmh: 1.5) ++ kit[\adsr].(0.8, nil, 1, 1.2))) } } },
		12, { var crack = ce.rand(k * 0.53 + 7);
			out.add(kit[\noise].(1, 0.05 * (0.4 + (0.6 * crack)) * (1 + (cx * 2 * (crack > 0.85).binaryValue)),
				(hold: 1, bp: 2500, bpq: 4) ++ kit[\adsr].(0.01, nil, 1, 0.05)));
			if(bar) { out.add(kit[\syn].(\sine, root + 36, 0.04, (lpOn: 1, bright: 0.5, lo: 3000, hi: 12000, tone: kit[\tone],
				hold: 16, penv: 2 * (w - 0.5) + wob, pa: 0.5, pd: 1.5, ps: 1) ++ kit[\adsr].(0.3, nil, 1, 0.5))) } },
		13, { if(beat) { (if(cx > 0.5) { 2 } { 1 }).do { |i| var m = root + 36 + [0, 3, 5, 7, 10, 12][(ce.rand(k + i + 0.21) * 6).floor.asInteger];
			out.add(kit[\syn].(\sine, m + (12 * i), 0.07, (lpOn: 1, bright: 0.5, lo: 5000, hi: 16000, tone: kit[\tone], hold: 4,
				at: i * 2, pan: ce.rand(k + i + 0.77), vib: 4, vibmod: 0.2) ++ kit[\adsr].(0.4, nil, 1, 2.0))) } } },
		14, {
			// Birds: Frequency sets how many species call (1 ... 4), each its own call, on its own cycle and side: a
			// falling trill, rising warbler chirps, a short song, a rising whistle
			var m = root + 36, call = { |n, g, len, at, pan, args| out.add(kit[\syn].(\sine, n, g, (lpOn: 1, bright: 0.6, lo: 3000,
				hi: 16000, tone: kit[\tone], hold: len, at: at, pan: pan, pa: 0.001, ps: 0, pr: 0.01) ++ args
				++ kit[\adsr].(0.004, nil, 1, 0.03))) };
			(1 + (f * 3.99).floor.asInteger).do { |sp| var per = [24, 20, 40, 28][sp], pan = [0.7, 0.18, 0.82, 0.4][sp];
				if((((pos + (sp * 5)) % per) == 0) and: { ce.rand((k * 0.13) + sp) < 0.8 }) { switch(sp,
					0, { 6.do { |i| call.(m + 14 - i, 0.05, 0.3, i * 0.5, pan, (penv: 7, pd: 0.03)) } },
					1, { 4.do { |i| call.(m + 12 + [0, 3, 7, 10][(ce.rand((k * 0.37) + i + sp) * 4).floor.asInteger], 0.04, 0.4,
						i * 0.75, pan, (penv: -12, pd: 0.04, fmi: 0.6, fmh: 2.01)) } },
					2, { [0, 4, 7, 4].do { |d, i| call.(m + d, 0.07, 0.8, i, pan, (penv: 3, pd: 0.06)) } },
					3, { call.(m + 7, 0.07, 2, 0, pan, (penv: -10, pd: 0.25)) }) } } },
		15, { if(bar) { out.add(kit[\noise].(0, 0.5, (lpOn: 1, bright: 0, lo: 150 + (150 * w), hi: 150 + (150 * w), tone: kit[\tone],
				hold: 16) ++ kit[\adsr].(0.5, nil, 1, 1)));
			out.add(kit[\syn].(\sine, root - 24, 0.2, (hold: 16) ++ kit[\adsr].(0.5, nil, 1, 1))) };
			if(cx > 0.5 and: { beat }) { out.add(kit[\syn].(\sine, root - 24, 0.15 * cx, (hold: 2, penv: 4, pd: 0.1)
				++ kit[\adsr].(0.005, 0.3, 0, 0.1))) } });
	out.asArray
},
)
)
