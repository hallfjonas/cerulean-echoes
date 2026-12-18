// Frame of 019-lsd-opus-lp (019-lsd-opus-lp.track): 019-lsd-opus's frame for three devices (epic texture-machine, A1).
// LC: Mode 1 as in 019 (foundation, columns 7 and 8 global). LAUNCHPAD: columns 1-6 are the Mode 2 stems (2:1-2:6);
// row 1 starts / stops the column's stem (its mute, at the next bar) and makes it the active stem; rows 2-8 pick its
// pattern (the pump pad: its progression) at the next bar and make it active too. Columns 7-8 and the round buttons
// have no job. LAUNCHKEY: knobs 1-7 are every control of the active stem, the same layout for every stem: 1 Level (its
// fader), 2-4 its three knobs (as on the LC), 5-7 its strip (Low cut, Pan, Delay); knob 8 the key pan; the keys
// play the active stem if it can (2:4 acid stab, 2:5
// mallets), else stay on the last one that can; the drum pads as in 019.
// The Mode 2 stems start muted at Level 75 %, the FM mallets loop (2:5) active.
// 019-lsd-opus's notes follow.
// 019 LSD opus stem track (019-lsd-opus.track): 017-lsd-fx-2's foundation with 016-grroove-opus's colours.
// Mode 1: kick, rumble, sub (one bass synth: their nine knobs are nine jobs that act on all three, ~ce.bassSynth), the
// bass line, congas and hats. Mode 2: the pump pad (progressions and colours, opus) and the JX strings, the fifth stab
// (opus) and the acid dub stab (lsd-fx-2), the FM mallets loop (the lead synth) and the counter blips (opus).
// Columns 7 and 8 are global in both modes (Mode 2's CCs are aliases): column 7 Wumms, Delay, Tune, Tension (fader),
// Reset; column 8 Fog, Reverb, BPM, Thin (fader), Chapter, Break.
// The track starts in F Tight (phrygian). Every column plays degrees of the chord root (progressions, button 1 of the
// pump pad, one chord per 2 bars) in the mood's scale, moved by the bass synth's Tune: frame.degMidi, rootAt.
// Format: sc/lib/stemtrack.scd.
// Wumms (column 7's knob 1) is not a volume: kick, rumble, sub and bass read it per note; no master fader. Chapter = the mood, all on F: Dark (minor), Tight (phrygian), Warm (dorian); it switches at the next bar.
// offers: fr.degMidi/3 fr.padColours fr.padNotes/4 fr.padScape/8 fr.padShot/6 fr.rootAt/2 fr.stabGap/2 fr.stabHere/2 tr.colour tr.prog
// @col 16:7 7 Global
// @col 2:7 7 Global
// @col 16:8 8 Global
// @col 2:8 8 Global
// @ctl 16:7.k1 Wumms | more low end, punch and drive.
// @ctl 2:7.k1 Wumms | more low end, punch and drive.
// @ctl 16:7.k2 Delay | dry ↔ dotted-8th delay on everything.
// @ctl 2:7.k2 Delay | dry ↔ dotted-8th delay on everything.
// @ctl 16:7.k3 Tune | the root F: 4 semitones down ↔ 4 up.
// @ctl 2:7.k3 Tune | the root F: 4 semitones down ↔ 4 up.
// @ctl 16:7.fader Tension | density: strings up, delay, reverb, a snare roll.
// @ctl 2:7.fader Tension | density: strings up, delay, reverb, a snare roll.
// @ctl 16:7.b1 Reset | BPM and Tune back to the start.
// @ctl 2:7.b1 Reset | BPM and Tune back to the start.
// @ctl g.k1 Fog | clear ↔ muffled (all low-passes down).
// @ctl g.k2 Reverb | as it is ↔ a big hall on everything.
// @ctl g.k3 BPM | 114 ↔ 154; the middle is 134.
// @ctl g.fader Thin | full ↔ thin (all high-passes up).
// @ctl g.b1 Chapter | mood: dark → tense → warm, at the next bar.
// @ctl g.b2 Break | 1st: low end out. 2nd: all back on the one.
// @lk level Keys Level | mod wheel: volume of the keys, apart from the column's fader.
// @lk k1 Level | the active Launchpad stem's level.
// @lk k2 Stem 1 | the active Launchpad stem's first knob.
// @lk k3 Stem 2 | the active Launchpad stem's second knob.
// @lk k4 Stem 3 | the active Launchpad stem's third knob.
// @lk k5 Low cut | the active Launchpad stem: full ↔ thin.
// @lk k6 Pan | the active Launchpad stem: left ↔ right.
// @lk k7 Delay | the active Launchpad stem: dry ↔ echo.
// @lk k8 Key Pan | keys: all in the middle ↔ low keys left, high keys right Starts at 100 %.
(
var ce = ~ce, bpm = 134, beat = 60 / bpm, fogCC = 20, tensionCC = 11, bpmCC = 36, tuneCC = 35;
// the drum pads: notes by pad column (top row, bottom row), when each running pad started, the note kit, levels (dB)
var padTop = [40, 41, 42, 43, 48, 49, 50, 51], padBottom = [36, 37, 38, 39, 44, 45, 46, 47], padStarts = (), padLater = (), padKit;
var padDb = [18, 23.5, -3.5, 7, 9, 10, 15, 10, 23.5, 8, 4.5, 6.5, -3.5, -2.5, 11.5, 14.5] - 6;   // all 6 dB down (2026-12-18)
var moods = [(name: "Dark", steps: [0, 2, 3, 5, 7, 8, 10]), (name: "Tight", steps: [0, 1, 3, 5, 7, 8, 10]),
	(name: "Warm", steps: [0, 2, 3, 5, 7, 9, 10])];
var beatNames = ["Beat on", "Beat off"];
var progs = [[0, 0, 0, 0], [0, 0, -2, -2], [0, 3, 0, 3], [0, -2, -3, -2], [0, 2, 3, 2], [0, 0, 4, 3], [3, 3, 0, 0], [0, 5, 3, 4]];
var progNames = ["1", "1–6", "1–4", "1–6–5–6", "1–3–4–3", "1–5–4", "4–1", "1–6–4–5"];
var padColours = [["7", [0, 2, 4, 6]], ["9", [0, 2, 4, 6, 8]], ["Fourths", [0, 3, 6, 9]], ["Fifths", [0, 4, 8]]];
var anyChord = ~ce.chordOf("Fm7", "f1", "c4 eb4 f4 ab4", "f g ab bb c db eb");
// the Launchpad: its columns 1-6 are these slots; the active one (the Launchkey knobs and keys) and the column colours
// [off, on] (Launchpad X palette, launchpad-x.scd)
var lpSlots = ['2:1', '2:2', '2:3', '2:4', '2:5', '2:6'], active = '2:5';
var lpColours = [[7, 5], [11, 9], [15, 13], [23, 21], [39, 37], [47, 45]];
// the active stem's controls on the Launchkey knobs 1-7, one layout for every stem: Level, its k1-k3, its page knobs
// (Low cut, Pan, Delay): (name, about, cc | page id)
var lkJobs = { |track| var col = track.columns[active], jobs = List[];
	col !? { var c = col[\stem][\controls];
		[\fader, \k1, \k2, \k3].do { |kk| jobs.add((name: c[kk][\label].asString, about: c[kk][\about].asString, cc: col[\ccs][kk])) };
		(ce.pageCount(col) - 1).do { |i| var page = i + 2; (1..3).do { |n| ce.pageKnob(col, page, n) !? { |k|
			jobs.add((name: k[\label], about: k[\about], page: ce.pageId(active, page, n))) } } } };
	jobs.keep(7) };
var lkJobValue = { |j| if(j[\cc].notNil) { ce.val(j[\cc]) ? 0 } { ce.pageVal[j[\page]] ? 0 } };
// the Launchkey knobs 1-7 show the active stem's values (the device's encoders take them over)
var lkSync = { |track| var jobs = lkJobs.(track);
	(1..7).do { |i| var v = jobs[i - 1] !? { |j| lkJobValue.(j) } ? 0;
		ce.lkCC[20 + i] = v; ce.lkKnobOut(20 + i, v); ce.uiSend('/ce/lkcc', 20 + i, v) } };
// a column's pattern choices on rows 2-8: the pump pad's progressions (its Chords), else the stem's patterns
var lpChoices = { |track, slot| var col = track.columns[slot];
	(if(col.isNil) { [] } { if(col[\stem][\controls][\b1][\label] == "Chords") { progNames } { col[\pats].collect { |p| p[\label].asString } } }).keep(7) };
var lpLatch = { |track, slot| var col = track.columns[slot];
	col !? { if(col[\stem][\controls][\b1][\label] == "Chords") { track.prog } { col[\patLatch] } } };
var lpActivate = { |track, slot| if(slot != active) {
	active = slot;
	if(ce.lkColumnPlayable(track.columns[slot])) { track[\lkKeysSlot] = slot };
	lkSync.(track);
	ce.status("Active", track.columns[slot][\stem][\meta][\displayName] ? slot);
	ce.uiPush } };
(
chapterBars: 1,
masterless: true,
global: (fog: fogCC, thin: 12, tension: tensionCC, wumms: 19, delay: 27, space: 28, tune: tuneCC, bpm: bpmCC),
aliases: (67: 19, 75: 27, 83: tuneCC, 59: tensionCC, 91: 43),
padColours: padColours,
build: { |frame, track, ce|
	frame[\track] = track;
	ce.onCC(bpmCC, { |v, send| ce.liveBpm(track, (bpm + ((v - 0.5) * 40)).round, send) });
	ce.onCC(43, { |v, send| if(v > 0.5) { ce.setCC(bpmCC, 0.5, send); ce.setCC(tuneCC, 0.5, send) } });
	track.prog = ce.latch(1, 0, { |i| ce.status("Pads", progNames[i]); ce.uiPush });
	ce.uiRows['colour:1'] = (latch: track.prog, names: progNames);
	track.colour = ce.latch(1, 0, { |i| ce.status("Colour", padColours[i][0]); ce.uiPush });
	ce.cycleButton(93, padColours.size, { |s| track.colour.pending = s });
	// the Launchpad's lights follow the bar's mutes and patterns; the Launchkey knobs the active stem once the start is set
	{ var mc = ce[\mixChanged], up = ce[\uiPush];
		ce.mixChanged = { |s| mc.value(s); s.lpRepaint };
		ce.uiPush = { |s| up.value(s); if(s.track === track) { s.lpRepaint } } }.value;
	track[\lkKeysSlot] = active;
	SystemClock.sched(0.3, { if(ce.track === track) { lkSync.(track); ce.lpRepaint }; nil });
},
// the degree in the mood's scale from F<oct>, moved by the bass synth's Tune; octaves wrap, also below
degMidi: { |frame, deg, oct, mood| var st = deg.ceil.asInteger;
	(12 * (oct + 1)) + 5 + (frame[\track] !? { |t| ce.bassTune(t) } ? 0) + moods[mood].steps[st % 7] + (12 * (st / 7).floor) },
// the stabs (2:3, 2:4) play in a bar unless Vanish (the stab synth's job, 2:3 row 3) left it out: rand at the bar
// start, up to 85 % of the bars; the blips play in the bars they leave while a stab's fader (CC 55 / 56) is up
stabHere: { |frame, track, b| track.ce.rand(b) >= (0.85 * track.ce.synthKnobs(track, "stab-synth")[\vanish]) },
stabGap: { |frame, track, b| frame.stabHere(track, b).not and: { max(track.ce.val(55), track.ce.val(56)) > 0 } },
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
// the global Space (column 8 knob 2) and Delay (column 7 knob 2): every column into orbit 4, a 6.5 s hall and a dotted
// 8th echo of its own, whatever the column's own room and echo
globalOrbit: 4,
// state buses: room and echo amounts the language derives from knobs (columns whose Space is scaled, echo throws)
states: { var e = (lkLevel: 0, lkBright: 0.5);
	[0.27, 0.27, 0.44, 0.44, 0.44, 0.7, 0.7, 0.7].do { |r, i| e[("lkRoom" ++ (i + 1)).asSymbol] = r; e[("lkEcho" ++ (i + 1)).asSymbol] = 0;
		e[("lkCrush" ++ (i + 1)).asSymbol] = 0 };
	e }.value,
samples: ["tr909/bd-01.wav", "tr909/oh-00.wav", "tr909/hh-00.wav",
	// the Launchkey's drum pads: metal, the crash and wind (017-lsd-fx-2's)
	"dirt/metal-00.wav", "tr909/cr-00.wav", "dirt/wind-00.wav"],

stems: [
	// the drum pads' FX: one lane per pad column, its room and echo from the Space of the pad that plays (padNotes)
	(name: \lk, sounds: [\sdSampleMod, \sdSynthMod, \sdNoise], tensionEcho: false, thin: false,
		lanes: (1..8).collect { |c| (name: ("c" ++ c).asSymbol, orbit: 1, level: 1.0, roomR: ("lkRoom" ++ c).asSymbol,
			echoSend: ("lkEcho" ++ c).asSymbol, crush: ("lkCrush" ++ c).asSymbol) },
		// a note a whole 16th or more ahead (a riser's sweep, a burst) waits here for its own 16th (padLater): sent at
		// once, a few long risers fill the server's queue of timed messages and every later note is dropped
		notes: { |k| var tr = ce.track, out = List[];
			padKit = padKit ?? { ce.grooveKit };
			padStarts.keys.do { |n| if(ce.lkOn[n].isNil) { padStarts.removeAt(n) } };
			ce.lkOn.keysDo { |n| var start = padStarts[n] ?? { var s = (k / 16).ceil * 16; padStarts[n] = s; s };
				if(k >= start) { tr[\frame].padNotes(tr, n, k - start, k).do { |x| var at = x[\at] ? 0;
					var t = (k + at.floor).asInteger;
					if(x[\instrument].notNil and: { at >= 1 }) { padLater[t] = (padLater[t] ? List[]).add([n, x.put(\at, at.frac)]) }
						{ out.add(x) } } } };
			padLater.keys.select { |t| t < k }.do { |t| padLater.removeAt(t) };
			(padLater.removeAt(k.asInteger) ? []).do { |nx| if(ce.lkOn[nx[0]].notNil) { out.add(nx[1]) } };
			out }),
],
// the Launchkey's start values: the mod wheel at a third, the key tone neutral
lkStart: (1: 0.34, 28: 1),
// LAUNCHKEY MK4 25 (optional; live: sc/lib/controls.scd calls these). The keys play one Mode 2 column (lkKeys,
// sc/lib/stemtrack.scd; every one has a keys hook in its code, the FM mallets loop, 2:5, at the start): a second player on the
// keys. Here (019-lsd-opus-lp) the keys play the active Launchpad stem if it can, its knobs (Launchkey knobs 1-7) reach the
// keys, its fader does not; the mod wheel (CC 1) is the keys' level, knob 8 (CC 28) the key pan spread; while a drum
// pad is the knobs' target, knobs 1-8 shape that pad instead (padNotes).
// 019-lsd-opus-lp: no knob picks the keys' column (cc nil): the keys play the active Launchpad stem
lkKeys: (slots: ['2:1', '2:2', '2:3', '2:4', '2:5', '2:6'], start: '2:5',
	level: \lkLevel, tone: \lkBright),
lkCtl: { |ce, num, v, send|
	if(num == 1) { ce.setState(\lkLevel, v, send) };
	if((21..27).includes(num)) { ce.track !? { |t| lkJobs.(t)[num - 21] !? { |j|
		if(j[\cc].notNil) { ce.setCC(j[\cc], v, send) } { ce.setPage(j[\page], v, send) } } } } },
// the Launchkey knobs' names (and abouts) for the view and the device's screen: the active stem's, knob 8 the key pan
lkKnobNames: { |frame, track| var jobs = lkJobs.(track);
	(1..7).collect { |i| jobs[i - 1] !? { |j| [j[\name], j[\about]] } ? ["", ""] }
		++ [["Key Pan", "keys: all in the middle ↔ low keys left, high keys right."]] },
// THE LAUNCHPAD (launchpad-x.scd): columns 1-6 = lpSlots; row 1 on / off (at the next bar), rows 2-8 the pattern
lpPress: { |frame, track, row, col, vel| var slot = lpSlots[col - 1];
	slot !? { if(track.columns[slot].notNil) {
		if(row == 1) { ce.mute(slot) } {
			var l = lpLatch.(track, slot), names = lpChoices.(track, slot);
			if(l.notNil and: { (row - 2) < names.size }) { l.pending = row - 2;
				ce.status(slot.asString ++ " (next)", names[row - 2]) } };
		lpActivate.(track, slot);
		// a Launchpad press hands the Launchkey knobs back from a drum pad (its target) to the active stem; the pad plays on
		if(ce.lkTarget.notNil) { ce.lkTargetSet(nil); lkSync.(track) };
		ce.lpRepaint } } },
// row 1: on bright, off dim, waiting for the bar flashing, the active one pulsing; rows 2-8: the patterns dim, the one
// that plays bright, the next one flashing
lpLeds: { |frame, track| var leds = (), m = track.mix;
	lpSlots.do { |slot, i| var c = lpColours[i], l = lpLatch.(track, slot), on = m.muted.includes(slot).not;
		var pend = m.pend.includes("mute " ++ slot);
		if(track.columns[slot].notNil) {
			leds[ce.lpNote(1, i + 1)] = case
				{ pend } { [c[1], 1] }
				{ slot == active } { [if(on) { c[1] } { 3 }, 2] }
				{ [c[on.binaryValue], 0] };
			lpChoices.(track, slot).do { |name, p| leds[ce.lpNote(p + 2, i + 1)] = case
				{ l.notNil and: { l.pending == p } and: { l.now != p } } { [c[1], 1] }
				{ l.notNil and: { l.now == p } } { [c[1], 0] }
				{ [c[0], 0] } } } };
	leds },
lpView: { |frame, track| (title: "stems · on / off, patterns",
	columns: lpSlots.collect { |slot| var col = track.columns[slot];
		(name: col !? { col[\stem][\meta][\displayName] } ? "", variants: [col !? { |c| (c[\stem][\meta][\displayName] ? slot).asString } ? ""]
			++ lpChoices.(track, slot)) },
	rows: "" ! 8, top: "" ! 8, side: "" ! 8) },
// The drum pads: 8 pad columns of FX, two variants each (top row, bottom row): columns 1-2 fast rhythmic FX, 3-5
// one-shots (riser, Braaam, lsd-fx-2's metal, accents and radio through their keys hooks, ~ce.fxPad; the crash), 6-8
// soundscapes that run continuously. A tap turns a pad on (it loops from the next bar) at a Level from the tap's
// velocity (lkPadVelocity: 40-80 %) and makes it the knobs' target; the next tap turns it off and hands the knobs back
// to the keys; a long press targets a pad without turning it on or off, and the buttons beside the knobs step the
// target through the keys and the playing pads (lkPadToggle, sc/lib/controls.scd). While a pad is the target, the
// Launchkey knobs set its own Level (silent at 0; unity at 80 %), Frequency (how often it plays; a soundscape: how fast
// it moves), Offset (where in the bar), Burst (each hit of a rhythmic FX or one-shot repeated on the next 16ths: 1 ...
// 8 hits, at most its grid), Crush (bit and rate reduction), Delay, Reverb (room), Resonance (a resonant low-pass
// sweeping over 2 bars); Crush, Delay and Reverb act on its pad column's lane, so both pads of a column share them
// (~ce.lkPadValue, kept until the next load; lkPadDefaults until turned). The pads light up on a Launchkey in DAW mode
// (lkPadColours).
lkPadToggle: true,
lkPadKnobNames: ["Level", "Frequency", "Offset", "Burst", "Crush", "Delay", "Reverb", "Resonance"],
lkPadVelocity: (knob: 1, from: 0.4, to: 0.8),
// a pad's knob values until turned: Space by its category (rhythmic FX, one-shots, soundscapes)
lkPadDefaults: { |frame, n| var c = padTop.indexOf(n) ?? { padBottom.indexOf(n) };
	[0, 0.5, 0, 0, 0, 0, [0.2, 0.2, 0.4, 0.4, 0.4, 0.7, 0.7, 0.7][c], 0] },
// by note (36-51): bottom row 36-39 + 44-47, top row 40-43 + 48-51
lkPadNames: ["Glitch", "Hiss", "Braaam", "Accents", "Ticks", "Metal", "Riser", "Clank",
	"Morse", "Drone", "Shimmer", "Rumble", "Crash rev", "Wind", "Static", "Birds"],
lkPadColours: [[7, 5], [7, 5], [11, 9], [11, 9], [7, 5], [7, 5], [11, 9], [11, 9],
	[11, 9], [47, 45], [47, 45], [47, 45], [11, 9], [47, 45], [47, 45], [47, 45]],
// what a running pad plays at 16th k (rel: 16ths since it started), with its knobs; the notes go to its column's lane
padNotes: { |frame, track, n, rel, k|
	var top = padTop.indexOf(n), c = top ?? { padBottom.indexOf(n) }, row = if(top.notNil) { 0 } { 1 };
	var knob = { |i| ce.lkPadValue(n, i) }, cat = [0, 0, 1, 1, 1, 2, 2, 2][c];
	var gain = (knob.(1) / 0.8).squared, f = knob.(2), off = (knob.(3) * 15).round.asInteger;
	var burst = 1 + (knob.(4) * 7).round.asInteger, crush = knob.(5), echo = knob.(6), space = knob.(7);
	var res = knob.(8), cut = 300 * (20 ** ce.sine(k / 32)), lane = ("c" ++ (c + 1)).asSymbol, msgs = List[], notes;
	var period = switch(cat, 0, { [16, 8, 4, 2, 1][(f * 4.99).floor] }, 1, { [128, 64, 32, 16, 8, 4][(f * 5.99).floor] }, { 1 });
	var fire = ((rel - off) % period) == 0;
	if(rel % 16 == 0) { [["lkRoom", 0.1 + (0.85 * space)], ["lkEcho", 0.85 * echo], ["lkCrush", crush]].do { |x|
		var st = (x[0] ++ (c + 1)).asSymbol;
		if(ce.stateVal[st] != x[1]) { ce.stateVal[st] = x[1]; msgs.add((msg: [\c_set, ce.stateBus[st], x[1]])) } } };
	notes = case
		{ gain == 0 } { [] }
		{ cat == 2 } { frame.padScape(track, c, row, rel + off, k, f, 0, 0.3) }
		{ fire } { frame.padShot(track, c, row, k, 0.3, period) }
		{ [] };
	notes = (if(notes.isKindOf(Event)) { notes[\notes] } { notes } ? []).reject { |x| x.isNil };
	if(fire and: { cat < 2 }) { notes = notes ++ (burst.min(period) - 1).collect { |j|
		notes.select { |x| x[\instrument].notNil }.collect { |x| x.copy.put(\at, (x[\at] ? 0) + j + 1) } }.flatten };
	notes.do { |x| if(x[\instrument].notNil) {
		x[\lane] = lane; x[\post] = (x[\post] ? 1) * padDb[n - 36].dbamp * gain;
		if(res > 0) { x.putAll((lpOn: 1, bright: 0, lo: (x[\lo] ? cut).min(cut), hi: (x[\lo] ? cut).min(cut), lpq: 1 + (14 * res))) } } };
	notes ++ msgs
},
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
