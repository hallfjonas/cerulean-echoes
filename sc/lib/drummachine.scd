// The drum machine (sc/tracks/031-drum-machine, docs/features/drum-machine.md): an instrument (instrument.scd) with
// "drumMachine": true. Columns 1-7 of the Launch Control are groups of two tracks; every track has its own steps
// (performseq.scd), level and on / off. Column 8 is all drums. One rule: what is short is held, only the two pages latch.
//   Play       knobs 1-3 = Colour, Decay, Reverb of one track of the column: the one that is on; both on: the one pressed last
//              (its button is lighter); fader = the level of both; a track button = a run while held
//   Mute held   track buttons = on / off, knobs 1 and 2 = the two tracks' levels;   Solo held: a track alone
//   a track button held and a knob turned     that track, also one that is off (its run ends)
//   Novation button held                      knobs = Tune, Delay, Drive of that track; column 8: Tune, BPM, Comp
//   Page ▲                                    the patterns, again: Play. The first six buttons = a pattern for every track, knobs 1
//                                             and 2 = the pattern of the column's top and bottom track
//   Page ▼                                    the steps, again: Play; held + a track button: the steps of that track
//   the steps                                 16 buttons = steps of one track, Track ◀ ▶ = another track; knobs: Density,
//                                             Variation, Steps; column 8: Swing
//   a step held and a column's knobs          Volume, Chance, Roll of that step
//   column 8   Reverb, Delay, LPF, the fader HPF, of everything (both filters open at their bottom); buttons held: Fill (clap and snare roll), Break (kick and
//              low out)
// A column of the file: (name, reverb: start value, variants: [(name, voice: a key of dmVoices, db, on) top, … bottom]).
// Each track is a stem of its own on one of the 14 slots, made here (dmStems), so it has a strip, a mute, room and echo.
// Every track has all its values for itself; those of column 8 add to them. 0.5 is neutral for Colour, Decay, Tune, Punch and Body.
// The kick's knobs: Punch (the first 20 ms), Decay, Body (the 200 ms after them); with Novation Tune, Colour, Drive.
(
// a track's sound: sound (sc/sounds), kind (how dmNotes plays it), short (one letter for the LC's screen), low (out in
// the Break), fill (rolls in the Fill); drums: [[file, semitones, pan] per degree of its hits]
~ce.dmVoices = (
	kick909: (kind: \kick, run: 2, short: "K", low: true, body: 33, sweep: 24, decay: [0.1, 1.1], click: 0.7),
	kick808: (kind: \kick808, run: 2, short: "B", low: true, decay: [0.1, 1.2, 3.7], click: 0.3),   // the real one's Decay knob: its ends and its middle
	rumble: (kind: \rumble, code: "drumrumble.scd", room: 0.35, short: "R", low: true, note: 33, decay: [0.12, 0.75]),
	sub: (kind: \low, short: "S", low: true, note: 33, decay: [0.08, 1.1], attack: 0.008, noise: 0),
	// drums of a sample: [file, semitones, pan, seconds of silence it starts with] per degree; the rest are drumSample's
	congas: (kind: \sample, short: "C", set: (level: 1.0, centre: 250, peak: 0.012, low: 90, ring: 213, ringAmp: 0.3, ext: 1), drums: [["tr727/perc-04.wav", -2.8, -0.15, 0.019], ["tr727/perc-04.wav", 0, -0.05, 0.019], ["tr727/perc-04.wav", 4.5, 0.1, 0.019]]),
	bongos: (kind: \sample, short: "B", set: (level: 1.0, centre: 550, peak: 0.01, low: 150, ring: 500, ringAmp: 0.25, ext: 0.45), drums: [["tr727/perc-03.wav", 0, 0.35, 0.009], ["tr727/perc-02.wav", 0, -0.35, 0.009]]),
	agogo: (kind: \sample, short: "A", set: (level: 1.0, centre: 2000, peak: 0.02, low: 400, ring: 1048, ringAmp: 0.14, ext: 0.7), drums: [["tr727/perc-01.wav", 0, 0.2, 0.019], ["tr727/perc-00.wav", 0, 0.28, 0.019, 1420]]),
	rim: (kind: \sample, short: "R", set: (level: 1.0, centre: 700, peak: 0.008, low: 120, ring: 485, ringAmp: 0.16, ext: 0.3), drums: [["tr909/rim-00.wav", 0, -0.2, 0]]),
	clap: (kind: \clap, short: "C", fill: true),
	snare: (kind: \snare, short: "S", fill: true),
	hatClosed: (kind: \sample, short: "H", set: (level: 0.99, centre: 6000, peak: 0.008, low: 500, tailAmp: 0.9, ext: 0.3), tail: "tr909/oh-00.wav", drums: [["tr909/hh-00.wav", 0, 0.1, 0]]),
	hatOpen: (kind: \sample, run: 2, short: "O", chokedBy: true, set: (level: 1.0, centre: 7000, peak: 0.015, low: 400, lift: 14), drums: [["tr909/oh-00.wav", 0, 0.1, 0]]),
	shaker: (kind: \sample, short: "S", set: (level: 1.0, centre: 7000, peak: 0.03, low: 800, hiss: 0.5, ext: 0.3), drums: [["tr727/sh-00.wav", 0, 0.2, 0], ["tr727/sh-01.wav", 0, -0.1, 0]]),
	ride: (kind: \sample, short: "R", set: (level: 1.0, centre: 6000, peak: 0.02, low: 300, lift: 14), drums: [["tr909/rd-00.wav", 0, -0.2, 0]])
);

// The steps every track starts with, in performseq.scd's rows [step, threshold, degree, velocity, hold, offset]: a
// threshold of 0 always plays, up to 0.5 leaves when Density goes down, above 0.5 comes when it goes up. The percussion
// is the repo's own (perc-trio.scd: the Rolling congas, bongos and agogo, the 3-2 clave; tops.scd: shaker, hats).
// the patterns every track comes with; each keeps its own changes
~ce.dmPatterns = ["House", "Tech", "2step", "Break", "Elec", "Latin"];
~ce.performSeqProfiles.putAll({
	var row = { |step, vel = 0.8, degree = 0, th = 0| [step, th, degree, vel, 1, 0] };
	var make = { |seed, rows, extra, vel = 0.8, degree = 0, variation = 0.5| (seed: seed, variation: variation, timing: false,
		anchor: (degree: degree, vel: vel, hold: 1, at: 0),
		hits: (rows ++ (extra ? [])).sort { |a, b| a[0] < b[0] }) };
	var ghosts = { |steps, vel, degree = 0| steps.collect { |s, i| row.(s, vel, degree, 0.55 + (0.4 * i / steps.size)) } };
	// A written pattern: one letter per 16th, A B C = degree 0 1 2 loud, a b c = soft (leaves first when Density goes down)
	var read = { |text, vel, ghostRows| var rows = List[];
		text.do { |ch, i| if(ch != $.) { var loud = ch.isUpper; rows.add(row.(i, if(loud) { vel } { vel * 0.55 }, "abc".indexOf(ch.toLower), if(loud) { 0 } { 0.3 })) } };
		(rows.asArray ++ ghostRows.reject { |g| rows.any { |r| r[0] == g[0] } }).sort { |a, b| a[0] < b[0] } };
	var all = (
		kick909: make.(11, [0, 4, 8, 12].collect { |s| row.(s, 1) }, ghosts.([7, 15, 10], 0.45), 1),
		kick808: make.(12, [0, 4, 8, 12].collect { |s| row.(s, 1) }, ghosts.([14, 6, 11], 0.5), 1),
		rumble: make.(13, [0, 4, 8, 12].collect { |s| [row.(s + 1, 0.55, 0, 0.3), row.(s + 2, 0.9), row.(s + 3, 0.7)] }.flatten(1), nil, 0.9),
		sub: make.(14, [0, 4, 8, 12].collect { |s| row.(s, 0.9) }, ghosts.([14, 6, 10, 2], 0.6), 0.9),   // with the kick: softer and fuller
		congas: make.(15, [[2, 2, 0.75], [3, 1, 0.55], [6, 0, 0.75], [9, 1, 0.55], [11, 2, 0.6], [14, 0, 0.75]].collect { |x|
			row.(x[0], x[2], x[1], if([3, 9].includes(x[0])) { 0.35 } { 0 }) }, ghosts.([5, 13, 7, 1, 15], 0.28, 1), 0.7, 1),
		bongos: make.(16, [row.(3, 0.85, 1), row.(11, 0.75, 0)], ghosts.([6, 14, 7, 10], 0.5, 1), 0.8, 1),
		agogo: make.(17, [[0, 0], [2, 1], [4, 0], [7, 1], [8, 0], [10, 1], [12, 0]].collect { |x|
			row.(x[0], 0.7, x[1], if([2, 8].includes(x[0])) { 0.3 } { 0 }) }, ghosts.([14, 5], 0.5, 1), 0.7),
		rim: make.(18, [0, 3, 6, 10, 12].collect { |s| row.(s, 0.8) }, ghosts.([14, 8], 0.5), 0.8),
		clap: make.(19, [4, 12].collect { |s| row.(s, 0.9) }, ghosts.([7, 15, 11], 0.35), 0.9),
		snare: make.(20, [4, 12].collect { |s| row.(s, 0.85) }, ghosts.([7, 15, 9, 2], 0.35), 0.85),
		hatClosed: make.(21, (0..15).reject { |s| s % 4 == 2 }.collect { |s| row.(s, [0.6, 0.35, nil, 0.45][s % 4], 0, [0.25, 0.45, nil, 0.1][s % 4]) },
			nil, 0.6, 0, 0.8),
		hatOpen: make.(22, [2, 6, 10, 14].collect { |s| row.(s, 0.8) }, ghosts.([7, 15, 11], 0.4), 0.8),
		shaker: make.(23, (0..15).collect { |s| row.(s, [0.5, 0.3, 0.9, 0.35][s % 4], (s % 4 == 2).binaryValue.bitXor(1),
			[0.2, 0.4, 0, 0.3][s % 4]) }, nil, 0.7, 0, 0.8),
		ride: make.(24, [0, 2, 4, 6, 8, 10, 12, 14].collect { |s| row.(s, if(s % 4 == 2) { 0.8 } { 0.5 }, 0, if(s % 4 == 2) { 0 } { 0.3 }) }, nil, 0.7)
	);
	// patterns 2-6 of every track, in the order of dmPatterns; the same number on every track makes one groove
	(
		kick909: ["A...A...A..aA...", "A.........A.....", "A.A.......A.....", "A..A..A...A.....", "A...A...A...A.a."],
		kick808: ["A.......A.......", "A......A..A.....", "A..A......A..A..", "A..A..A...A...A.", "A..A..A.A..A..A."],
		rumble: ["..aA..aA..aA..aA", "...A.....A.a....", ".......A....aA..", "....A.......A.a.", "..A...A...A...A."],
		sub: [".aAa.aAa.aAa.aAa", "A..A..a...A..a..", "A.a.......A..A..", "A..A..A...a..A..", "A..a..A.A..a..A."],
		congas: ["..C...A...C...AA", "...c..A....c..A.", "..c.A.a...c.A.a.", "...C...A...C..AA", "..C...AA..C...Ab"],
		bongos: [".......B......bA", "..b..A....b..A..", "...b..A...b.bA..", "......BA......BA", "B.abB.abB.abB.AA"],
		agogo: ["A..a..A..a..A.b.", "..B...A...B..A..", "A.....B...A.....", "A.ABA.ABA.ABA.AB", "A.AbB.A.AbB.A.Ab"],
		rim: ["..a..a..a..a..a.", "...A..a..A....a.", "..a....A..a....a", "...a...a...a..a.", "..A.A...A..A..A."],
		clap: ["............A...", "....A.......A..a", "....A.......A...", "....A.......A...", "....A.......A.a."],
		snare: ["....a..a....a.a.", "....A..a....A..a", "....A..a.a..A..a", "....A.......A.aa", "...a..a....a..a."],
		hatClosed: ["A.A.A.A.A.A.A.A.", "..A.a.A...A.a.Aa", "A.A.A.A.A.A.A.Aa", "A.aAA.aAA.aAA.aA", "Aa.aAa.aAa.aAa.a"],
		hatOpen: ["..A...A...A...A.", "......A.......A.", "..............A.", "......A.........", "..A...A...A...A."],
		shaker: ["aaAaaaAaaaAaaaAa", "A.aAA.aAA.aAA.aA", "A.a.A.a.A.a.A.a.", "..A...A...A...A.", "AaaAAaaAAaaAAaaA"],
		ride: ["..A...A...A...A.", "A..A..A.A..A..A.", "A.A.A.AaA.A.A.Aa", "A...A...A...A...", "A.AaA.AaA.AaA.Aa"]
	).keysValuesDo { |key, texts| var p = all[key], vel = p[\anchor][\vel], extra = p[\hits].select { |r| r[1] > 0.5 };
		p[\grooves] = [p[\hits]] ++ texts.collect { |t| read.(t, vel, extra) } };
	all
}.value);

// --- load ---
// before the stem track is made: a stem per track ("draft:<slot>"), top tracks on Mode 1's slots, bottom on Mode 2's
~ce.dmStems = { |self, json|
	json[\slots] = (); self.stemDrafts = (); self.sounds[\drumDuck] ?? { self.loadSound(\drumDuck) };
	(json[\columns] ? []).keep(7).do { |c, ci| (c[\variants] ? []).keep(2).do { |v, ri|
		var slot = "%:%".format(ri + 1, ci + 1), id = ("dm" ++ (ri + 1) ++ (ci + 1)).asSymbol, voice = v[\voice].asSymbol;
		var kind = (self.dmVoices[voice] ?? { Error("drum machine: no voice %".format(v[\voice])).throw })[\kind];
		v[\slot] = slot; v[\seqProfile] = voice.asString; v[\on] = v[\on].asString == "true";
		json[\slots][slot.asSymbol] = "draft:" ++ id;
		self.stemDrafts[id] = (format: 2, name: id.asString, parent: "../lib/drumvoice.scd", about: v[\name], voice: voice,
			meta: (displayName: v[\name], displayVersion: "", role: if([\kick, \kick808, \low, \rumble].includes(kind)) { "kick" } { "perc" }, genres: [], energy: 2, tags: [], harmony: "none"),
			sample: (name: (kick: "kick909Body", kick808: "kick808", low: "drumLow", sample: "drumSample", clap: "drumClap", snare: "drumSnare", rumble: "drumRumble")[kind]), gain: 1, pitch: "none",
			code: self.dmVoices[voice][\code] ? "drumvoice.scd", frame: (swing: "false", tension: "false"), patterns: self.dmPatterns.collect { |p| (label: p) },
			controls: (k1: (label: "Colour", about: "dark ↔ bright."), k2: (label: "Decay", about: "short ↔ long."),
				k3: (label: "Level", about: "this track's level."), fader: (label: "Level", about: "this track's level."),
				b1: (label: "On", about: "on or off."), b2: (label: "On", about: "on or off.", mode: "hold")))
	} };
	json };

~ce.dmOf = { |self| self.track !? { |t| t[\inst] !? { |i| i[\dm] } } };
~ce.dmColumns = { |self| self.track.inst.columns };
~ce.dmCentre = { |self, x, zone = 0.02| if((x - 0.5).abs < zone) { 0.5 } { x } };
// keys of a column's values: the page, the layer under the held Novation button; of a track's: its button held
// column 8 is the bus (drumbus.scd): Filter, Comp, and Drive under Novation; the Low column has Duck for the Reverb
~ce.dmPage = [\colour, \length, \reverb];
~ce.dmPageKey = { |self, c, k| case { c[\n] == 8 } { [\reverb, \delay, \lpf][k - 1] } { c[\n] == 1 } { [\punch, \length, \weight][k - 1] }
	{ c[\n] == 2 and: { k == 3 } } { \duck } { self.dmPage[k - 1] } };
~ce.dmLayer = [\tune, \delay, \drive];
~ce.dmLayerKey = { |self, c, k| case { c[\n] == 8 } { [\tune, \bpm, \comp][k - 1] } { c[\n] == 1 } { [\tune, \colour, \drive][k - 1] } { self.dmLayer[k - 1] } };
~ce.dmSeqKeys = [\activity, \humanize, \loopLength];
~ce.dmFresh = { |self, reverb = 0| (colour: 0.5, length: 0.5, reverb: reverb, tune: 0.5, delay: 0, drive: 0, comp: 0, duck: 0.2, lpf: 0, bpm: 0.5, punch: 0.5, weight: 0.5, level: 0.75) };
// a track's level knob: 0.75 = 0 dB, up to +5 dB
// heard: on, and no other track solo
~ce.dmHeard = { |self, v| var solo = self.dmOf[\solo]; self.instOn(v) and: { solo.isEmpty or: { solo.includes(v[\slot]) } } };
~ce.dmGain = { |self, x| (x / 0.75).squared };

// --- values ---
// semitones of a Tune knob: an octave both ways; kick and low a fourth both ways (41 to 73 Hz from their A: below it no
// speaker follows, above it it is no bass any more)
// (the Tune of all drums: half an octave both ways, every key is in reach)
~ce.dmTune = { |self, ci, x| (((x - 0.5) * 2) * if(ci == 7) { 6 } { if(ci <= 1) { 5 } { 12 } }).round };
// Drive knobs go this far into the clippers (1 = about 20 dB, which was too much; 0.6 = about 12)
~ce.dmDrive = 0.6;
// what a track sounds like now: itself and all drums
~ce.dmSound = { |self, v| var d = self.dmOf, a = d[\groups][7], t = d[\tracks][v[\slot]];
	(colour: self.dmCentre(t[\colour]), length: self.dmCentre(t[\length]), punch: self.dmCentre(t[\punch]), weight: self.dmCentre(t[\weight]),
		tune: self.dmTune(v[\ci], t[\tune]) + self.dmTune(7, a[\tune]), drive: t[\drive] * self.dmDrive, duck: t[\duck],
		reverb: (t[\reverb] + a[\reverb]).clip(0, 1), delay: (t[\delay] + a[\delay]).clip(0, 1)) };
// the values that live on buses: room, echo, the filter of everything; the levels are instLevels
~ce.dmApply = { |self, columns, send| var a = self.dmOf[\groups][7];
	columns.do { |c| c[\variants].do { |v| var s = self.dmSound(v), col = self.instStem(v);
		// the rumble lives from its own room
		self.setState(col.stateName(\room), 0.9 * (self.dmVoices[col[\stem][\voice]][\room] ? 0).max(s[\reverb].squared), send);
		self.setState(col.stateName(\echo), 0.8 * s[\delay].squared, send) } };
	[[403, \lpf], [404, \comp]].do { |p| self.setCC(p[0], a[p[1]], send) }; self.setCC(405, self.dmColumns[7][\level], send);
	// whole beats per minute around the file's tempo
	self.track[\dmBpm] !? { |base| var bpm = (base + ((a[\bpm] - 0.5) * 40)).round; if(bpm != self.track.bpm) { self.liveBpm(self.track, bpm, send) } } };

// the track that column c's knobs reach: one whose button is held
~ce.dmHeld = { |self, c| var held = self.dmOf[\held], i = c[\n] - 1;
	[held[i], held[i + 8]].reject(_.isNil).sort { |a, b| a[\at] > b[\at] }.first };
// whose values column c's knobs are: the held track, the only one that is on, else the one pressed last
~ce.dmFocus = { |self, c| var held = self.dmHeld(c), on;
	if(held.notNil and: { self.stepOn.not }) { held[\variant] } { on = c[\variants].select { |v| self.instOn(v) };
		if(on.size == 1) { on[0] } { if(c[\variants].includes(c[\last])) { c[\last] } { c[\variants][0] } } } };
// where a knob of column c goes now: [kind, key], nil = nowhere
~ce.dmTarget = { |self, c, k| var d = self.dmOf, all = c[\n] == 8;
	case
	// Mute held = the mixer: knob 1 the top track's level, knob 2 the bottom one's
	{ d[\mod] == \mute } { if(all.not and: { k <= 2 } and: { c[\variants][k - 1].notNil }) { [\mix, k - 1] } }
	{ self.stepOn and: { d[\pick].not } and: { self.stepHeld.notEmpty } } { if(all.not) { [\step, self.performSeqLockKeys[k - 1]] } }
	{ self.shiftOn } { [if(all) { \group } { \track }, self.dmLayerKey(c, k)] }
	{ d[\pats] } { if(all.not and: { k <= 2 } and: { c[\variants][k - 1].notNil }) { [\pattern, k - 1] } }
	{ self.stepOn } { if(all) { if(k == 1) { [\group, \swing] } } { [\seq, self.dmSeqKeys[k - 1]] } }
	{ [if(all) { \group } { \track }, self.dmPageKey(c, k)] } };
~ce.dmValue = { |self, c, k| var target = self.dmTarget(c, k), d = self.dmOf;
	switch(target !? { target[0] },
		\step, { self.performSeqLockValue(self.stepStem, self.stepVariant[\seqProfile], self.stepHeld[0], target[1]) },
		\track, { d[\tracks][self.dmFocus(c)[\slot]][target[1]] },
		\mix, { d[\tracks][c[\variants][target[1]][\slot]][\level] },
		\pattern, { self.instStem(c[\variants][target[1]])[\patLatch].pending / (self.dmPatterns.size - 1) },
		\seq, { self.performSeqEditValue(self.instStem(self.instLast(c)), target[1]) },
		\group, { d[\groups][7][target[1]] },
		{ 0 }) };
~ce.dmTurn = { |self, c, k, x, send| var target = self.dmTarget(c, k), d = self.dmOf;
	switch(target !? { target[0] },
		\step, { self.stepHeld.do { |step| self.stepState[\held][step][\used] = true;
			self.performSeqLock(self.stepStem, self.stepVariant[\seqProfile], step, target[1], x) } },
		\mix, { d[\tracks][c[\variants][target[1]][\slot]][\level] = x; self.instLevels(c, send) },
		\pattern, { self.dmPattern([self.instStem(c[\variants][target[1]])], (x * (self.dmPatterns.size - 1)).round.asInteger) },
		\track, { var h = self.dmHeld(c), v = self.dmFocus(c);
			if(h.notNil) { h[\used] = true; self.dmRunLet(h[\variant], true) };
			d[\tracks][v[\slot]][target[1]] = x; self.dmApply([c], send) },
		\seq, { self.performSeqEdit(self.instStem(self.instLast(c)), target[1], x) },
		\group, { d[\groups][7][target[1]] = x; self.dmApply(self.dmColumns.keep(7), send) });
	if([\step, \seq].includes(target !? { target[0] })) { self.stepSoon };
	if([\step, \track, \mix].includes(target !? { target[0] })) { self.dmScreensSoon } };

// the pattern of these stems (nil: of every track), from the next bar
~ce.dmPattern = { |self, stems, n| var all = stems ?? { self.stepState[\voices].collect { |v| self.instStem(v[0]) } }, new = all.any { |stem| stem[\patLatch].pending != n };
	all.do { |stem| stem[\patLatch].pending = n };
	// a button sets the knobs too; a knob that turns is left alone
	if(new) { self.dmRefresh(if(stems.isNil) { self.dmColumns.keep(7) } { [] }) } };
// the pattern that every track has (nil: they differ)
~ce.dmGroove = { |self| var all = self.stepState[\voices].collect { |v| self.instStem(v[0])[\patLatch].pending }; if(all.every { |n| n == all[0] }) { all[0] } };
// the page of the patterns on or off; nothing held survives the change
~ce.dmPats = { |self, on| var d = self.dmOf;
	if(d[\pats] != on) { if(on) { self.dmPickMode(false); self.dmSeq(false) };
		d[\pats] = on; d[\held] = nil ! 16; self.dmRunsLet; self.status(if(on) { "Patterns" } { "Play" }, ""); self.dmRefresh } };
// names and values as the player reads them
~ce.dmNames = (colour: "Colour", length: "Decay", reverb: "Reverb", tune: "Tune", delay: "Delay", drive: "Drive",
	level: "Level", comp: "Comp", lpf: "LPF", bpm: "BPM", duck: "Duck", swing: "Swing", activity: "Density", humanize: "Variation", loopLength: "Steps", vel: "Volume",
	chance: "Chance", repeats: "Roll", punch: "Punch", weight: "Body");
~ce.dmKnobName = { |self, c, k| var target = self.dmTarget(c, k);
	case { target.isNil } { "-" } { target[0] == \mix } { "Level" ++ [" top", " low"][target[1]] } { target[0] == \pattern } { "Pattern" } { self.dmNames[target[1]] } };
~ce.dmText = { |self, key, x, all = false, ci = 7| var signed = { |n| if(n > 0) { "+" ++ n } { n.asString } };
	switch(key,
		\lpf, { if(x <= 0.02) { "open" } { (x * 100).round.asInteger.asString ++ "%" } },
		\bpm, { self.track.bpm.round.asInteger.asString },
		\colour, { signed.(((x - 0.5) * 200).round.asInteger) },
		\length, { signed.(((x - 0.5) * 200).round.asInteger) },
		\punch, { signed.(((x - 0.5) * 200).round.asInteger) },
		\weight, { signed.(((x - 0.5) * 200).round.asInteger) },
		\tune, { signed.(self.dmTune(ci, x).asInteger) ++ " st" },
		\level, { if(x <= 0.001) { "off" } { signed.(self.dmGain(x).ampdb.round(0.5)) ++ " dB" } },
		\loopLength, { (1 + (x * 15).round.asInteger).asString },
		\pattern, { self.dmPatterns[(x * (self.dmPatterns.size - 1)).round.asInteger] },
		\repeats, { (1 + (x * 3).round.asInteger).asString ++ "x" },
		{ (x * 100).round.asInteger.asString ++ "%" }) };
~ce.dmKnobText = { |self, c, k| var target = self.dmTarget(c, k);
	if(target.isNil) { "" } { self.dmText(switch(target[0], \mix, { \level }, \pattern, { \pattern }, { target[1] }), self.dmValue(c, k), c[\n] == 8, c[\n] - 1) } };
// whose sound a knob changes
~ce.dmScope = { |self, c, k| var target = self.dmTarget(c, k);
	switch(target !? { target[0] }, \step, { self.dmStepsHeld("step ", " steps held") }, \track, { if(c[\variants].every { |v| self.instOn(v) }) { "press: the other" } { c[\name] } },
		\seq, { "steps" }, \mix, { "this track only" }, \pattern, { "from next bar" }, \group, { "all drums" },
		{ if(self.stepOn and: { self.stepHeld.notEmpty }) { "" } { "" } }) };
~ce.dmStepsHeld = { |self, one, many| var held = self.stepHeld; if(held.size > 3 or: { held.size == 3 and: { held[1] > 8 } }) { held.size.asString ++ many } { one ++ held.collect(_ + 1).join(" ") } };
~ce.dmTitle = { |self, c, k| var target = self.dmTarget(c, k);
	switch(target !? { target[0] }, \step, { self.stepVariant[\name] }, \track, { self.dmFocus(c)[\name] },
		\seq, { self.instLast(c)[\name] }, \mix, { c[\variants][target[1]][\name] }, \pattern, { c[\variants][target[1]][\name] }, { c[\name] }) };

// --- buttons ---
// a track button in Play: a run, for as long as it is held (at least to the next beat); a track that is off comes in for
// it and leaves again. Turned a knob meanwhile: that is this track's own sound, and the run ends
~ce.dmLongPress = 1;
~ce.dmTrackButton = { |self, c, ri, down| var v = c[\variants][ri], d = self.dmOf, i = c[\n] - 1 + (8 * ri);
	// the page of the patterns: one for every track
	if(d[\pats]) { if(down and: { i < self.dmPatterns.size }) { self.dmPattern(nil, i); self.status(self.dmPatterns[i], "all tracks") } } { if(v.notNil) { if(down) {
		// it is also the track that Page opens
		c[\last] = v; self.stepState[\voice] = self.stepState[\voices].detectIndex { |x| x[0] === v };
		if(d[\held][i].isNil) { d[\held][i] = (variant: v, used: false, at: Main.elapsedTime); self.dmRun(v) } } {
		d[\held][i] = nil; self.dmRunLet(v) };
		self.dmRefresh([c]) } } };
~ce.dmRun = { |self, v| var runs = self.dmOf[\runs], r = runs[v[\slot]], off = self.instOn(v).not;
	// pressed again while the last one still ends: it goes on
	if(r.notNil) { r[\let] = false; r[\now] = false } { if(self.transport.playing) {
		runs[v[\slot]] = (from: nil, let: false, off: off); if(off) { self.instToggle(v) } } } };
~ce.dmRunLet = { |self, v, now = false| var r = self.dmOf[\runs][v[\slot]];
	r !? { r[\let] = true; r[\now] = now; if(self.transport.playing.not) { self.dmRunEnd(v) } } };
~ce.dmRunEnd = { |self, v| var r = self.dmOf[\runs].removeAt(v[\slot]);
	if(r.notNil and: { r[\off] } and: { self.instOn(v) }) { self.instToggle(v); self.dmRefresh([self.dmColumns[v[\ci]]]) } };
~ce.dmRunsLet = { |self| self.dmOf[\runs].keys.asArray.do { |slot| self.dmRunLet(self.track.inst.bySlot[slot], true) } };
// does the run play in this 16th? Ends it when it is over
~ce.dmRunning = { |self, v, k| var r = self.dmOf[\runs][v[\slot]];
	if(r.isNil) { false } { r[\from] = r[\from] ? k;
		if(r[\let] and: { r[\now] == true or: { k >= ((((r[\from] + 2) div: 4) + 1) * 4) } }) {
			// its last notes sound a little later than they are made
			if(self.dawThrottle <= 0 or: { self.server.isKindOf(Server).not }) { self.dmRunEnd(v) } {
				if(r[\ends] != true) { r[\ends] = true; SystemClock.sched(self.server.latency ? 0.2, {
					if(self.dmOf !? { |d| d[\runs][v[\slot]] === r } ? false) { r[\ends] = false; if(r[\let]) { self.dmRunEnd(v) } }; nil }) } };
			false } { true } } };
// Mute or Solo held and a track button: that track off or on, solo or not, at once
~ce.dmModButton = { |self, mod, i| var c = self.dmColumns[i % 8], v = c[\variants][i div: 8], d = self.dmOf;
	v !? { if(mod == \mute) { var r = d[\runs][v[\slot]];
			if(r.notNil and: { r[\off] }) { r[\off] = false } { self.instToggle(v) };
			if(self.instOn(v)) { c[\last] = v };
			self.status(v[\name], if(self.instOn(v)) { "on" } { "off" }) } {
			if(d[\solo].includes(v[\slot])) { d[\solo].remove(v[\slot]) } { d[\solo].add(v[\slot]) };
			self.dmColumns.keep(7).do { |x| self.instLevels(x, self.instSend) } };
		self.dmRefresh } };
// the sequencer on or off; nothing held survives the change
~ce.dmSeq = { |self, on| var s = self.stepState, d = self.dmOf;
	if(on) { d[\pats] = false };
	if(s[\on] != on) { s[\held] = (); s[\head] = nil; s[\on] = on; d[\held] = nil ! 16; self.dmRunsLet;
		self.status(if(on) { "Steps" } { "Play" }, if(on) { self.stepVariant[\name] } { "" }); self.dmRefresh } };
~ce.dmPick = { |self, c, ri| var v = c[\variants][ri], s = self.stepState;
	v !? { c[\last] = v; s[\held] = (); s[\head] = nil;
		s[\voice] = s[\voices].detectIndex { |x| x[0] === v };
		self.status("Steps", v[\name]); self.dmRefresh } };
~ce.dmPickMode = { |self, on| var d = self.dmOf; if(d[\pick] != on) { d[\pick] = on; self.stepState[\held] = (); self.dmRefresh } };
// a column button while the sequencer is on (setCC asks first, stepmode.scd): a track to pick, else a step
~ce.dmTakes = { |self, cc, x| var s = self.stepState, d = self.dmOf, i = cc - 37, press;
	if(i < 0 or: { i > 15 }) { false } { case
		{ x <= 0.5 } { press = s[\held].removeAt(i);
			case
			{ d[\swallow].includes(i) } { d[\swallow].remove(i); press !? { self.dmRefresh }; true }
			// pressed in Play: a track's, Fill's or Break's own release
			{ press.isNil } { false }
			{ if(press[\used].not and: { (Main.elapsedTime - press[\at]) < self.dmLongPress }) {
					self.performSeqTap(self.stepStem, self.stepVariant[\seqProfile], i) };
				self.dmRefresh; true } }
		{ s[\on].not } { false }
		{ d[\pick] } { d[\swallow].add(i); d[\picked] = true; self.dmPick(self.dmColumns[i % 8], i div: 8); true }
		{ if(s[\held][i].isNil) { s[\held][i] = (at: Main.elapsedTime, used: false); self.dmRefresh }; true } } };

// --- notes ---
// dB of the kicks' Punch and Body at the ends of their knobs (~ce.kickShape, sounds.scd)
~ce.dmPunch = { |self, s| (s[\punch] - 0.5) * 2 * 9 };
~ce.dmWeight = { |self, s| (s[\weight] - 0.5) * 2 * 9 };
// more Punch or Body makes it louder: this share of it is taken back from the whole stroke
~ce.dmShapeLoud = { |self, s, share| (self.dmPunch(s).max(0) + self.dmWeight(s).max(0)) * share };
~ce.dmNotes = { |self, col, k| var d = self.dmOf, voice = self.dmVoices[col[\stem][\voice]], v = self.track.inst.bySlot[col[\slot]];
	var hits = self.performSeqHits(col, k, v[\seqProfile]), s, kit = self.kitOf(col), at, dark, light, out;
	var run = self.dmRunning(v, k), fill = voice[\fill] == true and: { self.held(44) }, map = { |range, x| if(range.size == 3) { if(x < 0.5) { range[0] * ((range[1] / range[0]) ** (x * 2)) } { range[1] * ((range[2] / range[1]) ** (x * 2 - 1)) } } { range[0] * ((range[1] / range[0]) ** x) } };
	if(fill) { d[\fillFrom] = d[\fillFrom] ? k;
		if(hits.isEmpty) { hits = [(at: 0, hold: 1, degree: 0, vel: 0.3 + (0.5 * ((k - d[\fillFrom]) / 15).clip(0, 1)))] } } {
		if(voice[\fill] == true and: { self.held(44).not }) { d[\fillFrom] = nil } };
	// the run: every 16th (kicks and the open hat every 8th), its own hits stay, the others fill in softer, the degrees go round
	if(run and: { hits.isEmpty } and: { (k.asInteger % (voice[\run] ? 1)) == 0 }) { var n = (voice[\drums] ? [0]).size, step = k.asInteger % 16;
		hits = [(at: 0, hold: 1, degree: [0, 1, 2, 1, 0, 2, 1, 2][step % 8] % n, vel: (self.performSeqAnchor(v[\seqProfile])[\vel]) * if(voice[\run].notNil) { 0.85 } { [0.8, 0.5, 0.72, 0.58][step % 4] })] };
	if(hits.isEmpty or: { voice[\low] == true and: { self.held(52) } }) { [] } {
		s = self.dmSound(v); dark = ((0.5 - s[\colour]) * 2).max(0); light = ((s[\colour] - 0.5) * 2).max(0);
		// the off 16ths later, by up to half a 16th
		at = { |x| if(k.asInteger.odd) { 0.5 * d[\groups][7][\swing] * (1 - x) } { 0 } };
		out = hits.collect { |hit, i| var start = hit[\at] + at.(hit[\at]);
			var next = hits[i + 1] !? { |h| h[\at] + at.(h[\at]) - start };
			switch(voice[\kind],
				\kick, { self.note(\kick909Body, (at: start, hold: next ?? { self.dmAhead(col, k, 32) - start },
					// long and driven would be louder: taken back
					amp: hit[\vel] * ((2 * (s[\length] - 0.5).max(0) * 2) + (2.5 * s[\drive]) + self.dmShapeLoud(s, 0.3)).neg.dbamp,
					body: voice[\body], tune: voice[\sweep] * (1 + (0.04 * s[\tune])), pitch: s[\tune], decay: map.(voice[\decay], s[\length]),
					// Colour dark: the low-pass closes to 130 Hz; bright: more of the sample's click
					hi: 14000 * ((130 / 14000) ** dark), attack: (voice[\click] * 0.7 * (1 - dark)) + ((1.15 - (voice[\click] * 0.7)) * light),
					punch: self.dmPunch(s), weight: self.dmWeight(s), drive: s[\drive], tone: kit[\tone])) },
				// one drum that rings on (kick808ring.scd): a hit strikes it, nothing cuts it. Colour is the 808's Tone knob; dark closes a
				// low-pass too. Without the plugin: the older kick, each hit cuts the one before
				\kick808, { var old = d[\kick808Bus].isNil or: { self.kick808Plugin.not }, drive = s[\drive];
					var args = (at: start, amp: ((2 * (s[\length] - 0.5).max(0) * 2) + (7.5 * drive) + self.dmShapeLoud(s, 0.55)).neg.dbamp, pitch: s[\tune],
						decay: map.(voice[\decay], s[\length]), drive: drive, tone: kit[\tone]);
					if(old) { self.note(\kick808, args.putAll((hold: next ?? { self.dmAhead(col, k, 32) - start }, amp: args[\amp] * hit[\vel],
						hi: 14000 * ((110 / 14000) ** dark), attack: (voice[\click] * (1 - dark)) + ((0.75 - voice[\click]) * light), click: 2500 * (3 ** light)))) } {
						self.note(\kick808Hit, args.putAll((bus: d[\kick808Bus], set: d[\kick808Set], accent: hit[\vel], bright: s[\colour], punch: self.dmPunch(s), weight: self.dmWeight(s),
							hi: 14000 * ((110 / 14000) ** dark.squared)))) } },
				\low, { self.note(\drumLow, (at: start, hold: next ? 16, amp: hit[\vel], note: voice[\note] + s[\tune], colour: s[\colour],
					decay: map.(voice[\decay], s[\length]), attack: voice[\attack], noise: voice[\noise], drive: s[\drive],
					duck: s[\duck], duckBus: self.ccIndex(406), tone: kit[\tone])) },
				\rumble, { self.note(\drumRumble, (at: start, hold: next ? 16, amp: hit[\vel], note: voice[\note] + s[\tune], colour: s[\colour],
					decay: map.(voice[\decay], s[\length]), drive: s[\drive], duck: s[\duck], duckBus: self.ccIndex(406), tone: kit[\tone])) },
				\sample, { var drum = voice[\drums].clipAt(hit[\degree]), args = (at: start, hold: next ?? { self.dmChoke(col, voice, k) - start }, amp: hit[\vel],
						buf: self.sampleBuffers[drum[0]], tail: self.sampleBuffers[voice[\tail] ? drum[0]], skip: drum[3], tune: drum[1] + s[\tune], pan: drum[2],
						colour: s[\colour], length: s[\length], drive: s[\drive], tone: kit[\fog]).putAll(voice[\set]);
					drum[4] !? { |hz| args[\ring] = hz };
					self.note(\drumSample, args) },
				{ self.note(if(voice[\kind] == \clap) { \drumClap } { \drumSnare }, (at: start, hold: next ? 32, amp: hit[\vel],
					colour: s[\colour], length: s[\length], tune: s[\tune], drive: s[\drive], tone: kit[\fog])) }) };
		// a kick that is heard pushes the low end down (drumDuck)
		if([\kick, \kick808].includes(voice[\kind]) and: { self.val(self.slotCCs(v[\slot])[\fader]) > 0.001 } and: { self.dmHeard(v) }) {
			out = out ++ hits.collect { |hit| self.note(\drumDuck, (at: hit[\at] + at.(hit[\at]), hold: 1, amp: 1, bus: self.ccIndex(406))) } };
		out } };

// 16ths from step k to the track's next hit, its swing included; beyond the bar the loop goes on
~ce.dmAhead = { |self, col, k, max| var state = self.performSeqState(col), phrase = state[\clockPhrase], len = state[\loopLen] ? 16, step = k.asInteger % 16;
	var hits = { |i| var n = step + i; while { n > 15 } { n = n - len }; phrase[n] };
	if(phrase.isNil) { max } { (1..max).detect { |i| hits.(i).notEmpty } !? { |i|
		var at = hits.(i)[0][\at]; i + at + if((k.asInteger + i).odd) { 0.5 * self.dmOf[\groups][7][\swing] * (1 - at) } { 0 } } ? max } };
// 16ths until the closed hat of the same column cuts the open one (only while the closed hat plays), else 32
~ce.dmChoke = { |self, col, voice, k| var closed = if(voice[\chokedBy] == true) { self.track.inst.bySlot[("1:" ++ col[\slot].asString[2]).asSymbol] };
	if(closed.notNil and: { self.instOn(closed) }) { self.dmAhead(self.instStem(closed), k, 32) } { 32 } };

// --- the Launch Control's lights and screen, the view ---
// button colours: a track on = its column's colour, off = the same dim, held = white, its group not heard = dark
~ce.dmButtonLeds = { |self| var d = self.dmOf;
	16.collect { |i| var c = self.dmColumns[i % 8], v = c[\variants][i div: 8];
		case
		{ i % 8 == 7 } { if(d[\pick] or: { d[\mod].notNil }) { 0 } { if(self.held(44 + (i - 7))) { 3 } { 1 } } }
		{ d[\pats] and: { d[\mod].isNil } } { if(i >= self.dmPatterns.size) { 0 } { if(self.dmGroove == i) { 9 } { 11 } } }
		{ v.isNil } { 0 }
		{ d[\pick] } { if(self.stepVariant === v) { 3 } { self.instColours[i % 8][self.instOn(v).binaryValue] } }
		{ d[\held][i].notNil } { 3 }
		// Solo held: the solo tracks white
		{ d[\mod] == \solo and: { d[\solo].includes(v[\slot]) } } { 3 }
		{ self.instOn(v) and: { self.dmHeard(v).not } } { 1 }
		// both on: the one the knobs belong to is lighter
		{ c[\variants].every { |x| self.instOn(x) } and: { self.dmFocus(c) === v } } { self.instColours[i % 8][1] - 1 }
		{ self.instColours[i % 8][self.instOn(v).binaryValue] } } };
~ce.dmLeds = { |self, st| st.stepLed = st.stepLed ?? { nil ! 16 };
	self.dmButtonLeds.do { |c, i| if(st.stepLed[i] != c) { st.stepLed[i] = c; self.dawSend(st, { st.out.control(0, 37 + i, c) }) } } };
// knob colours by what they do: one per row in Play, blue under Novation, violet in the sequencer, white for one track
// or one step; no job = dark
~ce.dmKnobHues = (layer: [0, 80, 127], seq: [90, 0, 127], one: [110, 110, 110]);
~ce.dmKnobRgb = { |self, k, b| var c = self.dmColumns[(k - 13) % 8], row = (k - 13) div: 8, target = self.dmTarget(c, row + 1), base;
	if(target.isNil) { [0, 0, 0] } {
		base = case { [\step, \mix].includes(target[0]) or: { target[0] == \track and: { self.dmHeld(c).notNil } } } { self.dmKnobHues[\one] } { target[0] == \pattern } { [127, 60, 0] } { self.shiftOn } { self.dmKnobHues[\layer] }
			{ self.stepOn } { self.dmKnobHues[\seq] } { self.dawKnobRgb[row] };
		(base * (self.dawLedFloor + ((1 - self.dawLedFloor) * b / 127))).round.asInteger } };
// three lines of at most 18 characters. Play: the two rows of buttons as they lie there, a capital = heard, a small letter =
// on but silent (fader down, muted, another column solo), a dash = off. Steps: the two rows of buttons again
~ce.dmScreen = { |self| var d = self.dmOf, held = d[\held].reject(_.isNil).sort { |a, b| a[\at] > b[\at] }.first;
	var heard = { |v| self.val(self.slotCCs(v[\slot])[\fader]) > 0.001 };
	var row = { |ri| self.dmColumns.keep(7).collect { |c| c[\variants][ri] !? { |v| var short = self.dmVoices[self.instStem(v)[\stem][\voice]][\short];
		case { self.instOn(v).not } { "-" } { heard.(v) } { short } { short.toLower } } ? " " }.join(" ") };
	var rolls = { self.dmColumns.keep(7).collect { |c| c[\variants] }.flatten.select { |v| self.instOn(v) and: { heard.(v) } and: { self.dmVoices[self.instStem(v)[\stem][\voice]][\fill] == true } } };
	case
	{ d[\mod] == \mute } { ["MUTE tap a track", "knob 1 top level", "knob 2 low level"] }
	{ d[\mod] == \solo } { ["SOLO tap a track", if(d[\solo].isEmpty) { "no solo" } { "% solo".format(d[\solo].size) }, ""] }
	{ self.stepOn and: { d[\pick] } } { ["tap a track", "now " ++ self.stepVariant[\name], if(d[\cycle] == true) { "let go: Play" } { "" }] }
	{ self.stepOn and: { self.stepHeld.notEmpty } } { var on = self.stepHeld, plays = self.stepView[\steps][on[0]];
		var value = { |i| var key = self.performSeqLockKeys[i]; self.dmText(key, self.performSeqLockValue(self.stepStem, self.stepVariant[\seqProfile], on[0], key)) };
		[self.stepVariant[\name] ++ " " ++ self.dmStepsHeld("", "x"), if(plays) { "on  vol " } { "off  vol " } ++ value.(0), "ch % roll %".format(value.(1), value.(2))] }
	{ d[\pats] and: { self.shiftOn.not } } { var n = self.dmGroove, row = { |ri| self.dmColumns.keep(7).collect { |c| c[\variants][ri] !? { |v| self.instStem(v)[\patLatch].pending + 1 } ? " " }.join(" ") };
		["all: " ++ if(n.isNil) { "mixed" } { self.dmPatterns[n] }, row.(0), row.(1)] }
	{ held.notNil } { var t = d[\tracks][held[\variant][\slot]];
		[held[\variant][\name] ++ if(self.instOn(held[\variant])) { "  on" } { "  off" }, "level " ++ self.dmText(\level, t[\level]), "knobs: only this"] }
	{ self.shiftOn } { ["Tune Delay Drive", "Kick: Colour", "All: Tune BPM Comp"] }
	{ self.stepOn } { var view = self.stepView, steps = String.newFrom(16.collect { |i|
			case { i >= view[\length] } { $  } { view[\steps][i] } { $x } { $. } });
		[self.stepVariant[\name] ++ " " ++ if(view[\length] == 16) { self.dmPatterns[self.stepStem[\patLatch].pending] } { "/" ++ view[\length] }, steps.keep(8), steps.drop(8)] }
	{ [case { self.held(44) } { if(rolls.value.isEmpty) { "FILL: clap silent" } { "FILL" } } { self.held(52) } { "BREAK: no low end" }
			{ self.transport.playing != true } { "stopped  % bpm".format(self.track.bpm.round.asInteger) }
			{ self.dmColumns.every { |c| (c[\level] ? 0) <= 0.001 or: { c[\n] == 8 } } } { "raise a fader" }
			{ "play  % bpm".format(self.track.bpm.round.asInteger) }, row.(0), row.(1)] } };
// a fader: its level, or where it has to go first (pickup: it does nothing until it meets the level); why nothing sounds
~ce.dmFaderText = { |self, uid, c, k| var level = (self.val(k) * 100).round.asInteger, key = ("c" ++ k).asSymbol;
	var raw = self.pickRaw[uid] !? { |r| r[key] }, caught = self.faderMode == \jump or: { raw.isNil } or: { (self.caught[uid] !? { |r| r[key] }) == true };
	[c[\name], if(k == 12) { "HPF " ++ self.dmText(\lpf, self.val(k)) } { "Level " ++ level ++ "%" }, case
		{ caught.not } { (if(raw > self.val(k)) { "lower to " } { "raise to " }) ++ level ++ "%" }
		{ k == 12 } { "all drums" }
		{ c[\variants].any { |v| self.instOn(v) }.not } { "both are off" }
		{ c[\variants].any { |v| self.dmHeard(v) }.not } { "other track solo" }
		{ "both tracks" }] };
// lights and screen after something changed elsewhere (a mute at the bar, a tap in the view)
~ce.dmShow = { |self| self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on and: { self.drumRole(uid).not }) { self.surfLeds(uid); self.surfScreen(st) } };
	self.uiPush };
// a step's Volume, Chance and Roll stand on every column: the others follow the one that turned
~ce.dmStepSync = { |self| if(self.stepOn and: { self.stepHeld.notEmpty }) { self.instQuiet = true;
	protect { self.dmColumns.keep(7).do { |c| (1..3).do { |k| var cc = self.instKnobCC(c[\n], k), x = self.dmValue(c, k);
		if((self.val(cc) - x).abs > 0.0001) { self.setCC(cc, x, self.instSend) } } } } { self.instQuiet = false } } };
// while a knob or fader moves: at most ten times a second, the LC's screen is slow
~ce.dmScreensSoon = { |self| var d = self.dmOf, draw = { self.dmStepSync; self.dmScreens; self.uiPush };
	if(self.dawThrottle <= 0 or: { self.server.isKindOf(Server).not }) { draw.value } { if(d[\soon] != true) { d[\soon] = true;
		SystemClock.sched(0.1, { d[\soon] = false; if(self.dmOf === d) { draw.value }; nil }) } } };
// Page: both lit, ▲ bright in the patterns, ▼ in the steps; Track: lit where it works
~ce.dmPageLeds = { |self, st| [102, 103].do { |b| st.out.control(0, b, if(self.stepOn) { 3 } { 0 }) }; [[106, self.dmOf[\pats]], [107, self.stepOn]].do { |b| st.out.control(0, b[0], if(b[1]) { 3 } { 1 }) } };
~ce.dmScreens = { |self| self.lcDaw.do { |st| if(st.state == \on and: { self.drumRole(st[\uid]).not }) { self.surfScreen(st) } } };
// after a change of state: the knobs' values and colours, buttons, screen, view. columns: only these knobs
~ce.dmRefresh = { |self, columns| var send = self.instSend;
	self.instQuiet = true;
	protect { (columns ?? { self.dmColumns }).do { |c| (1..3).do { |k| self.setCC(self.instKnobCC(c[\n], k), self.dmValue(c, k), send) } }
	} { self.instQuiet = false };
	self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on and: { self.drumRole(uid).not }) {
		(13..36).do { |k| self.dawLed(st, k, (self.val(k) * 127).round.asInteger.clip(0, 127)) };
		self.surfLeds(uid); self.surfScreen(st) } };
	self.lpRepaint; self.uiPush };

// --- hooks (at load, instrument.scd) ---
~ce.dmInit = { |self, track| var cols = track.inst.columns, build = track[\build], applyStart = self[\applyStart];
	var snapshot = self[\snapshot], instUi = self[\instUi], lpView = track[\lpView], setup, mine = { |s, uid| s.track === track and: { s.drumRole(uid).not } };
	var dawButton = self[\dawButton], surfLeds = self[\surfLeds], surfScreen = self[\surfScreen], topLed = self[\dawTopLed], transport = self[\dawTransportLeds];
	var columnButton = self[\surfColumnButton], taken = Set[], mixChanged = self[\mixChanged], midiGone = self[\midiGone], kbdKey = self[\kbdKey], kbdButton = self[\kbdButton], setCC = self[\setCC], controlSet = self[\controlSet], letGo, stepRestore = self[\stepRestore];
	var surfShift = self[\surfShift], knobLook = self[\knobLook], dawValue = self[\dawValue], nameKnob = self[\dawNameKnob], rowName = self[\ctlRowName], json = track[\dmFile];
	track.inst[\dm] = (groups: { self.dmFresh } ! 8, held: nil ! 16, pick: false, swallow: Set[], tracks: (), runs: (), solo: Set[], mod: nil, pats: false);
	track.inst[\dm][\groups][7][\swing] = 0;
	track.inst[\shiftLayer] = (on: false);
	cols[7][\level] = 0;   // the HPF: open
	track[\dmBpm] = track.bpm;
	cols.do { |c| c[\variants].do { |v| track.inst[\dm][\tracks][v[\slot]] = self.dmFresh(self.numOf((json[\columns][v[\ci]] ? ())[\reverb] ? 0)) } };
	self.stepInit(track, cols.collect { |c| c[\variants] }.flatten.collect { |v| v[\slot].asString });
	// the 808 kick is one drum that rings on, after its hits in the same group (they strike it)
	if(self.sounds[\kick808Hit].isNil) { self.loadSound(\kick808Hit) };
	track[\insert] = { |ce2, node| var dm = track.inst[\dm], kick = cols.collect { |c| c[\variants] }.flatten.collect(_[\slot]).detect { |slot| track.columns[slot][\stem][\voice] == \kick808 };
		dm[\kick808Bus] = nil;
		[[\s_new, \ce_drumBus, node.(), 0, self.groups.master, \bus, self.masterIn, \lpf, self.ccMap(403), \comp, self.ccMap(404), \hpf, self.ccMap(405)]]
			++ if(kick.notNil and: { self.kick808Plugin }) {
				dm[\kick808Bus] = self.server.audioBusAllocator.alloc(1); dm[\kick808Set] = self.server.controlBusAllocator.alloc(8);
				[[\c_setn, dm[\kick808Set], 8, 0.5, 1, 0.9, 0, 14000, 0, 0, 0],
					[\s_new, \ce_kick808Ring, node.(), 1, self.groups.src, \in, dm[\kick808Bus], \set, dm[\kick808Set], \out, self.stemBus[("s" ++ kick.asString.replace(":", "_")).asSymbol][\main]]] } { [] } };
	build = track[\build];
	track[\build] = { |t, ce2| build.(t, ce2);
		(1..3).do { |k| self.onCC(self.instKnobCC(8, k), { |x, send| self.instKnob(cols[7], k, x, send) }) };
		self.onCC(12, { |x, send| cols[7][\level] = x; self.setCC(405, x, send); self.dmScreensSoon });
		// column 8's buttons are held, not stepped
		[44, 52].do { |cc| self.pressFns[cc] = [];
			self.onCC(cc, { |x| self.status(if(cc == 44) { "Fill" } { "Break" }, if(x > 0.5) { "on" } { "off" });
				self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on and: { mine.(self, uid) }) { self.surfLeds(uid); self.surfScreen(st) } }; self.uiPush }) } };
	// the start values of the buses (prepare sends the track's states)
	cols.keep(7).do { |c| c[\variants].do { |v| var g = track.inst[\dm][\tracks][v[\slot]], col = track.columns[v[\slot]];
		track.states[col.stateName(\room)] = 0.9 * (self.dmVoices[col[\stem][\voice]][\room] ? 0).max(g[\reverb].squared) } };

	// instrument.scd's questions, answered for groups of tracks
	self.instKnob = { |s, c, k, x, send| if(s.instQuiet != true) { s.dmTurn(c, k, x, send) } };
	self.instFader = { |s, c, x, send| if(s.instQuiet != true) { c[\level] = x; s.instLevels(c, send); s.dmScreensSoon } };
	self.instButton = { |s, c, which, x, send| if(s.instQuiet != true) { s.dmTrackButton(c, if(which == \b1) { 0 } { 1 }, x > 0.5) } };
	self.instLevels = { |s, c, send| var d = track.inst[\dm];
		c[\variants].do { |v| s.setCC(s.slotCCs(v[\slot])[\fader],
			(c[\level] ? 0) * s.dmGain(d[\tracks][v[\slot]][\level]) * v[\gain] * (d[\solo].isEmpty or: { d[\solo].includes(v[\slot]) }).binaryValue, send) } };
	self.instDisplayValues = { |s, c| (1..3).collect { |k| s.dmValue(c, k) } ++ [c[\level] ? 0] };
	self.instPlayValues = { |s, c| (1..3).collect { |k| (if(c[\n] == 8) { track.inst[\dm][\groups][7] } { track.inst[\dm][\tracks][s.dmFocus(c)[\slot]] })[s.dmPageKey(c, k)] } ++ [c[\level] ? 0] };
	self.instRowName = { |s, c, row| case
		{ row.beginsWith("k") } { s.dmKnobName(c, row[1].digit) }
		{ row == "fader" } { if(c[\n] == 8) { "HPF" } { "Level" } }
		{ c[\variants][if(row == "b1") { 0 } { 1 }] !? { |v| v[\name] } } };
	self.ctlRowName = { |s, tags, m, col, row| if(s.track === track and: { col == 8 } and: { row.asString.beginsWith("k") }) {
		s.dmKnobName(cols[7], row.asString[1].digit) } { rowName.value(s, tags, m, col, row) } };
	self.instUi = { |s| var ui = instUi.value(s), d = track.inst[\dm];
		(1..3).do { |k| ui[\names][s.instKnobCC(8, k)] = s.dmKnobName(cols[7], k) };
		cols.keep(7).do { |c| var n = c[\n], name = { |ri| c[\variants][ri] !? { |v| v[\name] } ? "" };
			ui[\rows][("foundation:" ++ n).asSymbol] = [name.(0), name.(0)]; ui[\labels][44 + n] = name.(1);
			2.do { |ri| ui[\on][36 + n + (8 * ri)] = c[\variants][ri] !? { |v| s.instOn(v) } ? false } };
		if(d[\pats] and: { d[\mod].isNil }) { var groove = s.dmGroove;
			cols.keep(7).do { |c| var n = c[\n], name = s.dmPatterns[n - 1] ? "";
				ui[\rows][("foundation:" ++ n).asSymbol] = [name, name]; ui[\labels][44 + n] = "";
				ui[\on][36 + n] = groove == (n - 1); ui[\on][44 + n] = false;
				// whose pattern a knob is
				if(s.shiftOn.not) { 2.do { |ri| c[\variants][ri] !? { |v| ui[\names][s.instKnobCC(n, ri + 1)] = v[\name] } } } } };
		ui[\inst][\held] = (0..15).select { |i| if(i % 8 == 7) { s.held(37 + i) } { d[\held][i].notNil } };
		// both on: the track the knobs belong to
		ui[\inst][\focus] = if(d[\pats]) { [] } { cols.keep(7).select { |c| c[\variants].every { |v| s.instOn(v) } }.collect { |c| c[\n] - 1 + (8 * c[\variants].indexOf(s.dmFocus(c))) } };
		ui[\inst][\drums] = (screen: s.dmScreen, steps: s.stepOn, patterns: d[\pats], pick: d[\pick], tune: s.shiftOn, mod: d[\mod], playing: s.transport.playing);
		if(d[\pick] or: { d[\mod].notNil }) { ui[\inst][\step] = nil };
		ui[\inst][\step] !? { |step| step[\pattern] = nil };
		ui };
	// no Launchpad here (it goes with a second LC for the melodic tracks): dark, its pads do nothing; the view draws the
	// whole Launch Control instead (instrument.html, lcOnly)
	track[\lpView] = { |t| lpView.(t).put(\lcOnly, true) };
	track[\lpLeds] = { |t| () };
	[\lpPress, \lpRelease, \lpButton, \lpFocus, \lpCancel].do { |key| track[key] = nil };
	// the step mode's entries (stepmode.scd)
	self.stepSet = { |s, on| s.dmSeq(on) };
	self.stepTakes = { |s, cc, x| s.dmTakes(s.ccAlias[cc] ? cc, x) };
	self.stepVoice = { |s, dir| if(s.stepOn) { var all = s.stepState[\voices], v = all.wrapAt(s.stepState[\voice] + dir)[0];
		s.dmPick(cols[v[\ci]], cols[v[\ci]][\variants].indexOf(v)) } };
	self.stepShow = { |s| if(s.stepOn) { s.stepState[\view] = s.stepView;
		s.lcDaw.keysValuesDo { |uid, st| if(st.state == \on and: { mine.(s, uid) }) { s.surfLeds(uid); s.surfScreen(st) } } } };
	setup = self[\stepLeds];
	self.stepLeds = { |s, st, view| if(track.inst[\dm][\pick] or: { track.inst[\dm][\mod].notNil }) { s.dmLeds(st) } { setup.value(s, st, view) } };
	// six patterns a track (dmPatterns), each with its own changes
	self.performSeqVariants = { |s, col| var state = s.performSeqState(col);
		if(state[\variants].isNil) { state[\variants] = { (preset: 0, controls: (), steps: ()) } ! s.dmPatterns.size };
		state[\variants] };
	self.stepRestore = { |s, saved| stepRestore.value(s, saved);
		s.stepState[\voices].do { |v| saved[v[0][\slot]] !? { |x| var l = s.instStem(v[0])[\patLatch]; l.pending = (x[\selected] ? 0).asInteger.clip(0, s.dmPatterns.size - 1); l.now = l.pending } } };
	// patterns on the steps' second layer are 030's (stepmode.scd): here the steps stay steps
	self.stepView = { |s| var stem = s.stepStem;
		(steps: s.performSeqPreview(stem, s.stepVariant[\seqProfile]).collect(_.notEmpty), length: s.performSeqLength(s.performSeqDraft(stem)[\controls])) };
	self.shiftSet = { |s, on| if(s.shiftOn != on) { track.inst[\shiftLayer][\on] = on; s.dmRefresh } };

	// the Launch Control: Novation, Mute, Solo held; Page ▲ the patterns and back, Page ▼ the steps and back, held + a
	// track button: that track's steps; Track ◀ ▶ in the steps: the track before or after
	self.dawButton = { |s, uid, num, val| var name = s.dawButtons[num], down = val > 0;
		case
		{ mine.(s, uid).not } { dawButton.value(s, uid, num, val) }
		{ name == 'small' } { s.uiPress(name, down.binaryValue); s.shiftSet(down) }
		{ name == 'page-up' } { s.uiPress(name, down.binaryValue); if(down) { s.dmPats(track.inst[\dm][\pats].not) } }
		{ name == 'page-down' } { var d = track.inst[\dm]; s.uiPress(name, down.binaryValue);
			if(down) { d[\cycle] = s.stepOn; d[\picked] = false; s.dmSeq(true); s.dmPickMode(true); s.dmScreens } {
				if(d[\pick]) { s.dmPickMode(false); if(d[\cycle] and: { d[\picked].not }) { s.dmSeq(false) } } } }
		{ ['track-left', 'track-right'].includes(name) } { s.uiPress(name, down.binaryValue);
			if(down) { s.stepVoice(if(name == 'track-right') { 1 } { -1 }) } }
		{ [\solo, \mute].includes(name) } { var d = track.inst[\dm]; s.uiPress(name, down.binaryValue);
			if(down) { d[\mod] = name; s.stepState[\held] = (); s.dmRefresh } { if(d[\mod] == name) { d[\mod] = nil; s.dmRefresh } } }
		{ dawButton.value(s, uid, num, val) } };
	// a press that the held Solo or Mute took keeps its release too; every other release is the track's or the step's
	self.surfColumnButton = { |s, uid, num, val| var key = "% %".format(uid, num).asSymbol;
		case
		{ mine.(s, uid).not } { columnButton.value(s, uid, num, val) }
		{ val > 0 } { var mod = track.inst[\dm][\mod]; if(mod.notNil) { taken.add(key); s.dmModButton(mod, num - 37) }; mod.notNil }
		{ taken.includes(key) } { taken.remove(key); true }
		{ false } };
	self.surfLeds = { |s, uid| if(mine.(s, uid).not) { surfLeds.value(s, uid) } {
		s.lcDaw[uid] !? { |st| if(st.state == \on) {
			s.dawSend(st, { st.out.control(0, 66, s.surfColours[\mute]); st.out.control(0, 65, s.surfColours[\arm]);
				s.dmPageLeds(st) });
			if(s.stepOn) { s.stepState[\view] = s.stepView; s.stepLeds(st, s.stepState[\view]) } { s.dmLeds(st) } } } } };
	self.dawTopLed = { |s, st, k| if(mine.(s, st[\uid]).not) { topLed.value(s, st, k) } };
	self.dawTransportLeds = { |s| transport.value(s); if(s.track === track) { s.lcDaw.keysValuesDo { |uid, st|
		if(st.state == \on and: { mine.(s, uid) }) { s.dawSend(st, {
			s.dmPageLeds(st) }); s.surfScreen(st) } } } };
	self.knobLook = { |s, st, k, b| if(mine.(s, st[\uid])) { (rgb: s.dmKnobRgb(k, b)) } { knobLook.value(s, st, k, b) } };
	self.surfScreen = { |s, st| if(mine.(s, st[\uid]).not or: { s.controlNow == \keyboard }) { surfScreen.value(s, st) } {
		var lines = s.dmScreen.collect { |l| l.asString.keep(18) };
		if(st.screen != lines and: { st.state == \on }) {
			s.dawSysex(st, [4, 0x35, 0x62]);
			lines.do { |l, i| s.dawText(st, 0x35, i, l) };
			s.dawSysex(st, [4, 0x35, 0x7F]) };
		st.screen = lines } };
	// a moving knob or fader: whose sound, what and how much, how far it reaches. A line goes out when it changed, so a
	// change of state sends nothing for the 32 controls nobody touches
	self.dawNameKnob = { |s, uid, k| if(mine.(s, uid).not) { nameKnob.value(s, uid, k) } { var st = s.lcDaw[uid];
		st.shown = st.shown ? (); st.shown[k] = nil ! 3; s.dawSysex(st, [4, k, 0x62]); s.dawValue(uid, k) } };
	self.dawValue = { |s, uid, k| if(mine.(s, uid).not) { dawValue.value(s, uid, k) } { var st = s.lcDaw[uid], c = cols[s.dawCol(k) - 1];
		var row = ((k - 13) div: 8) + 1, lines = if(k <= 12) { s.dmFaderText(uid, c, k) } {
			[s.dmTitle(c, row), "% %".format(s.dmKnobName(c, row), s.dmKnobText(c, row)), s.dmScope(c, row)] };
		st.shown = st.shown ? (); if(st.shown[k].isKindOf(Array).not) { st.shown[k] = nil ! 3 };
		[0, 2, 1].do { |f| if(st.shown[k][f] != lines[f]) { st.shown[k][f] = lines[f];
			s.dawSysexSoon(st, (\text ++ k ++ "_" ++ f).asSymbol, s.dawTextBytes(k, f, lines[f])) } } } };

	// Shift held and a knob or fader moved: the LC shows its texts and sends nothing. So they have to lie there already: the
	// press sends those that changed since they were last shown
	self.surfShift = { |s, uid, down| surfShift.value(s, uid, down); if(down and: { mine.(s, uid) }) { (5..36).do { |k| s.dawValue(uid, k) } } };
	self.mixChanged = { |s| mixChanged.value(s); if(s.track === track) { s.dmShow } };
	// an LC unplugged, or the control handed to the keys, while something was held: let go of it all
	letGo = { |s| s.lcDaw.keys.asArray.do { |uid| if(mine.(s, uid)) { [65, 66].do { |b| s.dawButton(uid, b, 0) } } }; s.dmRunsLet; track.inst[\dm][\mod] = nil;
		track.inst[\dm][\held] = nil ! 16; track.inst[\dm][\swallow] = Set[]; s.stepState[\held] = (); taken.clear;
		(37..52).do { |cc| setCC.value(s, cc, 0, s.instSend) };
		s.dmPickMode(false); s.shiftSet(false); s.dmRefresh };
	self.midiGone = { |s, uid| if(mine.(s, uid) and: { s.lcDaw[uid].notNil }) { letGo.(s) }; midiGone.value(s, uid) };
	self.controlSet = { |s, which| if(s.track === track and: { which.asSymbol != s.controlNow }) { letGo.(s) }; controlSet.value(s, which) };
	// the view's mouse is a Launch Control of its own, next to a real one (elsewhere the keys wait for control)
	self.kbdKey = { |s, name, down| if(s.track !== track) { kbdKey.value(s, name, down) } { var num = s.dawButtons.findKeyForValue(name);
		s.kbdLc;
		case { [\play, \record].includes(name) } { s.uiPress(name, down) }
		{ num.notNil } { s.dawButton(s.kbdUid, num, if(down > 0) { 127 } { 0 }) } } };
	self.kbdButton = { |s, num, val, m| if(s.track !== track) { kbdButton.value(s, num, val, m) } {
		s.kbdLc;
		if(num.inclusivelyBetween(37, 52) and: { s.surfColumnButton(s.kbdUid, num, val).not }) { s.setCC(num, (val > 0).binaryValue, s.instSend) } } };

	// pause, stop, start: the knobs of every state live here, not on the LC's CCs
	self.snapshot = { |s| var out = snapshot.value(s), d = track.inst[\dm];
		if(s.track === track) { (13..36).do { |cc| out[\start][\cc].removeAt(cc.asSymbol) };
			// a track that is only in for a run is off
			d[\runs].keysValuesDo { |slot, run| if(run[\off]) { out[\start][\mute] = (out[\start][\mute] ? []).asArray ++ [slot.asString] } };
			out[\start][\drums] = (groups: d[\groups], tracks: d[\tracks], solo: d[\solo].asArray.collect(_.asString)) };
		out };
	self.applyStart = { |s, start, send| applyStart.value(s, start ? (), send);
		if(s.track === track) { var d = track.inst[\dm], saved = (start ? ())[\drums];
			var take = { |to, from| (from ? ()).keysValuesDo { |key, x| if(to[key].notNil) { to[key] = x.asFloat.clip(0, 1) } } };
			saved !? { (saved[\groups] ? []).do { |g, i| take.(d[\groups][i], g) };
				(saved[\tracks] ? ()).keysValuesDo { |slot, t| d[\tracks][slot] !? { |to| take.(to, t) } } };
			saved !? { d[\solo] = (saved[\solo] ? []).collect(_.asSymbol).asSet };
			s.dmApply(cols.keep(7), send); cols.keep(7).do { |c| s.instLevels(c, send) }; s.dmRefresh } } };
)
