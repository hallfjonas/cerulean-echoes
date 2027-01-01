// The drum machine (sc/tracks/031-drum-machine, docs/features/drum-machine.md): an instrument (instrument.scd) with
// "drumMachine": true. Columns 1-7 of the Launch Control are groups of two tracks; every track has its own steps
// (performseq.scd), level and on / off. Column 8 is all drums. One rule: what is short is held, only the sequencer latches.
//   Play       knobs 1-3 = Colour, Length, Reverb of the group; fader = its level; top / bottom button = track on / off,
//              at once, on release
//   a track button held and a knob turned     only that track: Colour, Length, Level (the release then switches nothing)
//   Novation button held                      knobs = Tune, Delay, Drive of the group; column 8: Swing, Delay, Drive
//   Page ▼                                    sequencer: the 16 buttons are the steps of one track, each column's knobs
//                                             Density, Variation, Steps of its track picked last; column 8 knob 1 Swing
//   Page ▼ held + a track button              the steps of that track
//   a step held and its column's knobs        Volume, Chance, Roll of that step
//   Page ▲                                    back to Play, always
//   column 8   Filter, Length, Reverb, level of everything; buttons held: Fill (clap and snare roll), Break (kick and
//              low out)
// A column of the file: (name, reverb: start value, variants: [(name, voice: a key of dmVoices, db, on) top, … bottom]).
// Each track is a stem of its own on one of the 14 slots, made here (dmStems), so it has a strip, a mute, room and echo.
// Group and track values add: 0.5 is neutral for Colour, Length and Tune.
(
// a track's sound: sound (sc/sounds), kind (how dmNotes plays it), short (one letter for the LC's screen), low (out in
// the Break), fill (rolls in the Fill); drums: [[file, semitones, pan] per degree of its hits]
~ce.dmVoices = (
	kick909: (kind: \kick, short: "K", low: true, body: 33, sweep: 24, decay: [0.08, 1.4], click: 0.7),
	kick808: (kind: \kick, short: "B", low: true, body: 31, sweep: 9, decay: [0.16, 3.2], click: 0.35),
	rumble: (kind: \low, short: "R", low: true, note: 33, decay: [0.05, 0.8], attack: 0.02, noise: 0.5),
	sub: (kind: \low, short: "S", low: true, note: 33, decay: [0.08, 1.1], attack: 0.008, noise: 0),
	congas: (kind: \sample, floor: 450, short: "C", drums: [["tr727/perc-04.wav", -2.8, -0.15], ["tr727/perc-04.wav", 0, -0.05], ["tr727/perc-04.wav", 4.5, 0.1]]),
	bongos: (kind: \sample, floor: 700, short: "B", drums: [["tr727/perc-03.wav", 0, 0.35], ["tr727/perc-02.wav", 0, -0.35]]),
	agogo: (kind: \sample, floor: 900, short: "A", drums: [["tr727/perc-01.wav", 0, 0.2], ["tr727/perc-00.wav", 0, 0.28]]),
	rim: (kind: \sample, floor: 700, short: "R", drums: [["tr909/rim-00.wav", 0, -0.2]]),
	clap: (kind: \sample, floor: 1300, short: "C", fill: true, drums: [["tr909/cp-00.wav", 0, 0]]),
	snare: (kind: \sample, floor: 900, short: "S", fill: true, drums: [["tr909/sd-00.wav", 0, 0]]),
	hatClosed: (kind: \sample, floor: 4500, short: "H", drums: [["tr909/hh-00.wav", 0, 0.1]]),
	hatOpen: (kind: \sample, floor: 4000, short: "O", chokedBy: true, drums: [["tr909/oh-00.wav", 0, 0.1]]),
	shaker: (kind: \sample, floor: 4500, short: "S", drums: [["tr727/sh-00.wav", 0, 0.2], ["tr727/sh-01.wav", 0, -0.1]]),
	ride: (kind: \sample, floor: 3000, short: "R", drums: [["tr909/rd-00.wav", 0, -0.2]])
);

// The steps every track starts with, in performseq.scd's rows [step, threshold, degree, velocity, hold, offset]: a
// threshold of 0 always plays, up to 0.5 leaves when Density goes down, above 0.5 comes when it goes up. The percussion
// is the repo's own (perc-trio.scd: the Rolling congas, bongos and agogo, the 3-2 clave; tops.scd: shaker, hats).
~ce.performSeqProfiles.putAll({
	var row = { |step, vel = 0.8, degree = 0, th = 0| [step, th, degree, vel, 1, 0] };
	var make = { |seed, rows, extra, vel = 0.8, degree = 0, variation = 0.5| (seed: seed, variation: variation, timing: false,
		anchor: (degree: degree, vel: vel, hold: 1, at: 0),
		hits: (rows ++ (extra ? [])).sort { |a, b| a[0] < b[0] }) };
	var ghosts = { |steps, vel, degree = 0| steps.collect { |s, i| row.(s, vel, degree, 0.55 + (0.4 * i / steps.size)) } };
	(
		kick909: make.(11, [0, 4, 8, 12].collect { |s| row.(s, 1) }, ghosts.([7, 15, 10], 0.45), 1),
		kick808: make.(12, [0, 4, 8, 12].collect { |s| row.(s, 1) }, ghosts.([14, 6, 11], 0.5), 1),
		rumble: make.(13, [0, 4, 8, 12].collect { |s| [row.(s + 1, 0.55, 0, 0.3), row.(s + 2, 0.9), row.(s + 3, 0.7)] }.flatten(1), nil, 0.9),
		sub: make.(14, [2, 6, 10, 14].collect { |s| row.(s, 0.9) }, ghosts.([3, 7, 11, 15], 0.6), 0.9),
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
	)
}.value);

// --- load ---
// before the stem track is made: a stem per track ("draft:<slot>"), top tracks on Mode 1's slots, bottom on Mode 2's
~ce.dmStems = { |self, json|
	json[\slots] = (); self.stemDrafts = ();
	(json[\columns] ? []).keep(7).do { |c, ci| (c[\variants] ? []).keep(2).do { |v, ri|
		var slot = "%:%".format(ri + 1, ci + 1), id = ("dm" ++ (ri + 1) ++ (ci + 1)).asSymbol, voice = v[\voice].asSymbol;
		var kind = (self.dmVoices[voice] ?? { Error("drum machine: no voice %".format(v[\voice])).throw })[\kind];
		v[\slot] = slot; v[\seqProfile] = voice.asString; v[\on] = v[\on].asString == "true";
		json[\slots][slot.asSymbol] = "draft:" ++ id;
		self.stemDrafts[id] = (format: 2, name: id.asString, parent: "../lib/drumvoice.scd", about: v[\name], voice: voice,
			meta: (displayName: v[\name], displayVersion: "", role: if([\kick, \low].includes(kind)) { "kick" } { "perc" }, genres: [], energy: 2, tags: [], harmony: "none"),
			sample: (name: (kick: "kick909Body", low: "drumLow", sample: "drumSample")[kind]), gain: 1, pitch: "none",
			code: "drumvoice.scd", frame: (swing: "false", tension: "false"), patterns: [(label: "1")],
			controls: (k1: (label: "Colour", about: "dark ↔ bright."), k2: (label: "Length", about: "short ↔ long."),
				k3: (label: "Level", about: "this track's level."), fader: (label: "Level", about: "this track's level."),
				b1: (label: "On", about: "on or off."), b2: (label: "On", about: "on or off.", mode: "hold")))
	} };
	json };

~ce.dmOf = { |self| self.track !? { |t| t[\inst] !? { |i| i[\dm] } } };
~ce.dmColumns = { |self| self.track.inst.columns };
~ce.dmCentre = { |self, x, zone = 0.02| if((x - 0.5).abs < zone) { 0.5 } { x } };
// keys of a column's values: the page, the layer under the held Novation button; of a track's: its button held
~ce.dmPage = [\colour, \length, \reverb];
~ce.dmLayer = [\tune, \delay, \drive];
~ce.dmTrackKeys = [\colour, \length, \level];
~ce.dmSeqKeys = [\activity, \humanize, \loopLength];
~ce.dmFresh = { |self, reverb = 0| (colour: 0.5, length: 0.5, reverb: reverb, tune: 0.5, delay: 0, drive: 0) };
// a track's level knob: 0.75 = 0 dB, up to +5 dB
~ce.dmGain = { |self, x| (x / 0.75).squared };

// --- values ---
// what a track sounds like now: its group, itself and all drums
~ce.dmSound = { |self, v| var d = self.dmOf, g = d[\groups][v[\ci]], a = d[\groups][7], t = d[\tracks][v[\slot]];
	(colour: self.dmCentre((g[\colour] + t[\colour] - 0.5).clip(0, 1)),
		length: self.dmCentre((g[\length] + t[\length] + a[\length] - 1).clip(0, 1)),
		tune: ((g[\tune] * 24) - 12).round, drive: (g[\drive] + a[\drive]).clip(0, 1),
		reverb: (g[\reverb] + a[\reverb]).clip(0, 1), delay: (g[\delay] + a[\delay]).clip(0, 1)) };
// the values that live on buses: room, echo, the filter of everything; the levels are instLevels
~ce.dmApply = { |self, columns, send| var d = self.dmOf, x = d[\groups][7][\colour] - 0.5;
	columns.do { |c| c[\variants].do { |v| var s = self.dmSound(v), col = self.instStem(v);
		self.setState(col.stateName(\room), 0.9 * s[\reverb].squared, send);
		self.setState(col.stateName(\echo), 0.8 * s[\delay].squared, send) } };
	// dark below the middle (every low-pass), thin above it (every high-pass); around the middle nothing
	[[400, x.neg], [401, x]].do { |p| self.setCC(p[0], ((p[1] - 0.04) / 0.46).clip(0, 1), send) } };

// the track that column c's knobs reach: one whose button is held
~ce.dmHeld = { |self, c| var held = self.dmOf[\held], i = c[\n] - 1;
	[held[i], held[i + 8]].reject(_.isNil).sort { |a, b| a[\at] > b[\at] }.first };
~ce.dmPicked = { |self, c| self.stepOn and: { self.stepVariant[\ci] == (c[\n] - 1) } };
// where a knob of column c goes now: [kind, key], nil = nowhere
~ce.dmTarget = { |self, c, k| var d = self.dmOf, all = c[\n] == 8;
	case
	{ self.stepOn and: { d[\pick].not } and: { self.stepHeld.notEmpty } } {
		if(self.dmPicked(c)) { [\step, self.performSeqLockKeys[k - 1]] } }
	{ self.stepOn.not and: { self.dmHeld(c).notNil } } { [\track, self.dmTrackKeys[k - 1]] }
	{ self.shiftOn } { [\group, if(all and: { k == 1 }) { \swing } { self.dmLayer[k - 1] }] }
	{ self.stepOn } { if(all) { if(k == 1) { [\group, \swing] } } { [\seq, self.dmSeqKeys[k - 1]] } }
	{ [\group, self.dmPage[k - 1]] } };
~ce.dmValue = { |self, c, k| var target = self.dmTarget(c, k), d = self.dmOf;
	switch(target !? { target[0] },
		\step, { self.performSeqLockValue(self.stepStem, self.stepVariant[\seqProfile], self.stepHeld[0], target[1]) },
		\track, { d[\tracks][self.dmHeld(c)[\variant][\slot]][target[1]] },
		\seq, { self.performSeqEditValue(self.instStem(self.instLast(c)), target[1]) },
		\group, { d[\groups][c[\n] - 1][target[1]] },
		{ 0 }) };
~ce.dmTurn = { |self, c, k, x, send| var target = self.dmTarget(c, k), d = self.dmOf;
	switch(target !? { target[0] },
		\step, { self.stepHeld.do { |step| self.stepState[\held][step][\used] = true;
			self.performSeqLock(self.stepStem, self.stepVariant[\seqProfile], step, target[1], x) } },
		\track, { var h = self.dmHeld(c); h[\used] = true;
			d[\tracks][h[\variant][\slot]][target[1]] = x;
			if(target[1] == \level) { self.instLevels(c, send) } },
		\seq, { self.performSeqEdit(self.instStem(self.instLast(c)), target[1], x) },
		\group, { d[\groups][c[\n] - 1][target[1]] = x;
			self.dmApply(if(c[\n] == 8) { self.dmColumns.keep(7) } { [c] }, send) });
	if([\step, \seq].includes(target !? { target[0] })) { self.stepSoon };
	if([\step, \track].includes(target !? { target[0] })) { self.dmScreensSoon } };

// names and values as the player reads them
~ce.dmNames = (colour: "Colour", length: "Length", reverb: "Reverb", tune: "Tune", delay: "Delay", drive: "Drive",
	level: "Level", swing: "Swing", activity: "Density", humanize: "Variation", loopLength: "Steps", vel: "Volume",
	chance: "Chance", repeats: "Roll");
~ce.dmKnobName = { |self, c, k| var target = self.dmTarget(c, k);
	case { target.isNil } { "-" } { c[\n] == 8 and: { target[1] == \colour } } { "Filter" } { self.dmNames[target[1]] } };
~ce.dmText = { |self, key, x, all = false| var signed = { |n| if(n > 0) { "+" ++ n } { n.asString } };
	switch(key,
		\colour, { var n = ((x - 0.5) * 200).round.asInteger;
			if(all) { if(n.abs <= 8) { "open" } { (if(n < 0) { "dark " } { "thin " }) ++ n.abs } } { signed.(n) } },
		\length, { signed.(((x - 0.5) * 200).round.asInteger) },
		\tune, { signed.(((x * 24) - 12).round.asInteger) ++ " st" },
		\level, { if(x <= 0.001) { "off" } { signed.(self.dmGain(x).ampdb.round(0.5)) ++ " dB" } },
		\loopLength, { (1 + (x * 15).round.asInteger).asString },
		\repeats, { (1 + (x * 3).round.asInteger).asString ++ "x" },
		{ (x * 100).round.asInteger.asString ++ "%" }) };
~ce.dmKnobText = { |self, c, k| var target = self.dmTarget(c, k);
	if(target.isNil) { "" } { self.dmText(target[1], self.dmValue(c, k), c[\n] == 8) } };
// whose sound a knob changes
~ce.dmScope = { |self, c, k| var target = self.dmTarget(c, k);
	switch(target !? { target[0] }, \step, { self.dmStepsHeld("step ", " steps held") }, \track, { "this track only" },
		\seq, { "steps" }, \group, { if(c[\n] == 8) { "all drums" } { "both tracks" } },
		{ if(self.stepOn and: { self.stepHeld.notEmpty }) { "use col % knobs".format(self.stepVariant[\ci] + 1) } { "" } }) };
~ce.dmStepsHeld = { |self, one, many| var held = self.stepHeld; if(held.size > 3 or: { held.size == 3 and: { held[1] > 8 } }) { held.size.asString ++ many } { one ++ held.collect(_ + 1).join(" ") } };
~ce.dmTitle = { |self, c, k| var target = self.dmTarget(c, k);
	switch(target !? { target[0] }, \step, { self.stepVariant[\name] }, \track, { self.dmHeld(c)[\variant][\name] },
		\seq, { self.instLast(c)[\name] }, { c[\name] }) };

// --- buttons ---
// a track button: on / off when it is let go, unless a knob turned meanwhile or it was held long
~ce.dmLongPress = 1;
~ce.dmTrackButton = { |self, c, ri, down| var v = c[\variants][ri], held = self.dmOf[\held], i = c[\n] - 1 + (8 * ri);
	if(v.notNil) { if(down) {
		// it is also the track that Page down opens
		c[\last] = v; self.stepState[\voice] = self.stepState[\voices].detectIndex { |x| x[0] === v };
		held[i] = (variant: v, used: false, at: Main.elapsedTime) } {
		var h = held[i];
		if(h.notNil and: { h[\variant] === v }) { held[i] = nil;
			if(h[\used].not and: { (Main.elapsedTime - h[\at]) < self.dmLongPress }) { self.instToggle(v);
				self.status(v[\name], if(self.instOn(v)) { "on" } { "off" }) } } };
		self.dmRefresh([c]) } };
// the sequencer on or off; nothing held survives the change
~ce.dmSeq = { |self, on| var s = self.stepState, d = self.dmOf;
	if(s[\on] != on) { s[\held] = (); s[\head] = nil; s[\on] = on; d[\held] = nil ! 16;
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
		{ d[\pick] } { d[\swallow].add(i); self.dmPick(self.dmColumns[i % 8], i div: 8); true }
		{ if(s[\held][i].isNil) { s[\held][i] = (at: Main.elapsedTime, used: false); self.dmRefresh }; true } } };

// --- notes ---
~ce.dmNotes = { |self, col, k| var d = self.dmOf, voice = self.dmVoices[col[\stem][\voice]], v = self.track.inst.bySlot[col[\slot]];
	var hits = self.performSeqHits(col, k, v[\seqProfile]), s, kit = self.kitOf(col), at, out;
	var fill = voice[\fill] == true and: { self.held(44) }, map = { |range, x| range[0] * ((range[1] / range[0]) ** x) };
	if(fill) { d[\fillFrom] = d[\fillFrom] ? k;
		if(hits.isEmpty) { hits = [(at: 0, hold: 1, degree: 0, vel: 0.3 + (0.5 * ((k - d[\fillFrom]) / 15).clip(0, 1)))] } } {
		if(voice[\fill] == true and: { self.held(44).not }) { d[\fillFrom] = nil } };
	if(hits.isEmpty or: { voice[\low] == true and: { self.held(52) } }) { [] } {
		s = self.dmSound(v);
		// the off 16ths later, by up to half a 16th
		at = { |x| if(k.asInteger.odd) { 0.5 * d[\groups][7][\swing] * (1 - x) } { 0 } };
		hits.collect { |hit, i| var start = hit[\at] + at.(hit[\at]);
			var next = hits[i + 1] !? { |h| h[\at] + at.(h[\at]) - start };
			switch(voice[\kind],
				\kick, { self.note(\kick909Body, (at: start, hold: next ?? { self.dmAhead(col, k, 32) - start }, amp: hit[\vel],
					body: voice[\body], tune: voice[\sweep], pitch: s[\tune], decay: map.(voice[\decay], s[\length]),
					attack: voice[\click] * s[\colour], drive: s[\drive], tone: kit[\tone])) },
				\low, { self.note(\drumLow, (at: start, hold: next ? 16, amp: hit[\vel], note: voice[\note] + s[\tune], colour: s[\colour],
					decay: map.(voice[\decay], s[\length]), attack: voice[\attack], noise: voice[\noise], drive: s[\drive], tone: kit[\tone])) },
				{ var drum = voice[\drums].clipAt(hit[\degree]);
					self.note(\drumSample, (at: start, hold: next ?? { self.dmChoke(col, voice, k) - start }, amp: hit[\vel], buf: self.sampleBuffers[drum[0]],
						tune: drum[1] + s[\tune], pan: drum[2], colour: s[\colour], length: s[\length], drive: s[\drive], tone: kit[\fog], floor: voice[\floor])) }) } } };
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
		{ i % 8 == 7 } { if(d[\pick]) { 0 } { if(self.held(44 + (i - 7))) { 3 } { 1 } } }
		{ v.isNil } { 0 }
		{ d[\pick] } { if(self.stepVariant === v) { 3 } { self.instColours[i % 8][self.instOn(v).binaryValue] } }
		{ d[\held][i].notNil } { 3 }
		// a solo (top) or mute (bottom) that waits for the bar
		{ c[if(i < 8) { \soloL } { \muteL }] !? { |l| l.pending != l.now } ? false } { if(i < 8) { 13 } { 5 } }
		{ self.instHeard(c).not } { 0 }
		{ self.instColours[i % 8][self.instOn(v).binaryValue] } } };
~ce.dmLeds = { |self, st| st.stepLed = st.stepLed ?? { nil ! 16 };
	self.dmButtonLeds.do { |c, i| if(st.stepLed[i] != c) { st.stepLed[i] = c; self.dawSend(st, { st.out.control(0, 37 + i, c) }) } } };
// knob colours by what they do: one per row in Play, blue under Novation, violet in the sequencer, white for one track
// or one step; no job = dark
~ce.dmKnobHues = (layer: [0, 80, 127], seq: [90, 0, 127], one: [110, 110, 110]);
~ce.dmKnobRgb = { |self, k, b| var c = self.dmColumns[(k - 13) % 8], row = (k - 13) div: 8, target = self.dmTarget(c, row + 1), base;
	if(target.isNil) { [0, 0, 0] } {
		base = case { [\step, \track].includes(target[0]) } { self.dmKnobHues[\one] } { self.shiftOn } { self.dmKnobHues[\layer] }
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
	{ self.stepOn and: { d[\pick] } } { ["pick a track", "now: " ++ self.stepVariant[\name], ""] }
	{ self.stepOn and: { self.stepHeld.notEmpty } } { var on = self.stepHeld, plays = self.stepView[\steps][on[0]];
		var value = { |i| var key = self.performSeqLockKeys[i]; self.dmText(key, self.performSeqLockValue(self.stepStem, self.stepVariant[\seqProfile], on[0], key)) };
		[self.stepVariant[\name] ++ " " ++ self.dmStepsHeld("", "x"), if(plays) { "on  vol " } { "off  vol " } ++ value.(0), "ch % roll %".format(value.(1), value.(2))] }
	{ held.notNil } { var t = d[\tracks][held[\variant][\slot]];
		[held[\variant][\name] ++ if(self.instOn(held[\variant])) { "  on" } { "  off" }, "level " ++ self.dmText(\level, t[\level]), "col% len%".format(self.dmText(\colour, t[\colour]), self.dmText(\length, t[\length]))] }
	{ self.shiftOn } { ["Tune Delay Drive", "All: knob 1 Swing", ""] }
	{ self.stepOn } { var view = self.stepView, steps = String.newFrom(16.collect { |i|
			case { i >= view[\length] } { $  } { view[\steps][i] } { $x } { $. } });
		["% 1-%".format(self.stepVariant[\name], view[\length]), steps.keep(8), steps.drop(8)] }
	{ [case { self.held(44) } { if(rolls.value.isEmpty) { "FILL: clap silent" } { "FILL" } } { self.held(52) } { "BREAK: no low end" }
			{ self.transport.playing != true } { "stopped  % bpm".format(self.track.bpm.round.asInteger) }
			{ self.dmColumns.every { |c| (c[\level] ? 0) <= 0.001 or: { c[\n] == 8 } } } { "raise a fader" }
			{ "play  % bpm".format(self.track.bpm.round.asInteger) }, row.(0), row.(1)] } };
// a fader: its level, or where it has to go first (pickup: it does nothing until it meets the level); why nothing sounds
~ce.dmFaderText = { |self, uid, c, k| var level = (self.val(k) * 100).round.asInteger, key = ("c" ++ k).asSymbol;
	var raw = self.pickRaw[uid] !? { |r| r[key] }, caught = self.faderMode == \jump or: { raw.isNil } or: { (self.caught[uid] !? { |r| r[key] }) == true };
	[c[\name], "Level " ++ level ++ "%", case
		{ caught.not } { (if(raw > self.val(k)) { "lower to " } { "raise to " }) ++ level ++ "%" }
		{ k == 12 } { "all drums" }
		{ self.instHeard(c).not } { "muted" }
		{ c[\variants].any { |v| self.instOn(v) }.not } { "both are off" }
		{ "both tracks" }] };
// lights and screen after something changed elsewhere (a mute at the bar, a tap in the view)
~ce.dmShow = { |self| self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on and: { self.drumRole(uid).not }) { self.surfLeds(uid); self.surfScreen(st) } };
	self.uiPush };
// while a knob or fader moves: at most ten times a second, the LC's screen is slow
~ce.dmScreensSoon = { |self| var d = self.dmOf, draw = { self.dmScreens; self.uiPush };
	if(self.dawThrottle <= 0 or: { self.server.isKindOf(Server).not }) { draw.value } { if(d[\soon] != true) { d[\soon] = true;
		SystemClock.sched(0.1, { d[\soon] = false; if(self.dmOf === d) { draw.value }; nil }) } } };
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
	var columnButton = self[\surfColumnButton], taken = Set[], mixChanged = self[\mixChanged], midiGone = self[\midiGone], kbdKey = self[\kbdKey], kbdButton = self[\kbdButton], setCC = self[\setCC], controlSet = self[\controlSet], letGo;
	var knobLook = self[\knobLook], dawValue = self[\dawValue], nameKnob = self[\dawNameKnob], rowName = self[\ctlRowName], json = track[\dmFile];
	track.inst[\dm] = (groups: 8.collect { |i| self.dmFresh(self.numOf((json[\columns][i] ? ())[\reverb] ? 0)) }, held: nil ! 16, pick: false, swallow: Set[], tracks: ());
	track.inst[\dm][\groups][7][\swing] = 0;
	track.inst[\shiftLayer] = (on: false);
	cols[7][\level] = 1;
	cols.do { |c| c[\variants].do { |v| track.inst[\dm][\tracks][v[\slot]] = (colour: 0.5, length: 0.5, level: 0.75) } };
	self.stepInit(track, cols.collect { |c| c[\variants] }.flatten.collect { |v| v[\slot].asString });
	build = track[\build];
	track[\build] = { |t, ce2| build.(t, ce2);
		(1..3).do { |k| self.onCC(self.instKnobCC(8, k), { |x, send| self.instKnob(cols[7], k, x, send) }) };
		self.onCC(12, { |x, send| cols[7][\level] = x; cols.keep(7).do { |c| self.instLevels(c, send) }; self.dmScreensSoon });
		// a solo or mute that took over shows at once
		cols.keep(7).do { |c| [\muteL, \soloL].do { |key| var l = c[key], atBar = l[\atBar];
			l[\atBar] = { |x, bar| var was = x.now, now = atBar.(x, bar); if(x.now != was) { self.dmShow }; now } } };
		// column 8's buttons are held, not stepped
		[44, 52].do { |cc| self.pressFns[cc] = [];
			self.onCC(cc, { |x| self.status(if(cc == 44) { "Fill" } { "Break" }, if(x > 0.5) { "on" } { "off" });
				self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on and: { mine.(self, uid) }) { self.surfLeds(uid); self.surfScreen(st) } }; self.uiPush }) } };
	// the start values of the buses (prepare sends the track's states)
	cols.keep(7).do { |c| c[\variants].do { |v| var g = track.inst[\dm][\groups][v[\ci]], col = track.columns[v[\slot]];
		track.states[col.stateName(\room)] = 0.9 * g[\reverb].squared } };

	// instrument.scd's questions, answered for groups of tracks
	self.instKnob = { |s, c, k, x, send| if(s.instQuiet != true) { s.dmTurn(c, k, x, send) } };
	self.instFader = { |s, c, x, send| if(s.instQuiet != true) { c[\level] = x; s.instLevels(c, send); s.dmScreensSoon } };
	self.instButton = { |s, c, which, x, send| if(s.instQuiet != true) { s.dmTrackButton(c, if(which == \b1) { 0 } { 1 }, x > 0.5) } };
	self.instLevels = { |s, c, send| var heard = s.instHeard(c).binaryValue, d = track.inst[\dm];
		c[\variants].do { |v| s.setCC(s.slotCCs(v[\slot])[\fader],
			(c[\level] ? 0) * cols[7][\level] * s.dmGain(d[\tracks][v[\slot]][\level]) * v[\gain] * heard, send) } };
	self.instDisplayValues = { |s, c| (1..3).collect { |k| s.dmValue(c, k) } ++ [c[\level] ? 0] };
	self.instPlayValues = { |s, c| s.dmPage.collect { |key| track.inst[\dm][\groups][c[\n] - 1][key] } ++ [c[\level] ? 0] };
	self.instRowName = { |s, c, row| case
		{ row.beginsWith("k") } { s.dmKnobName(c, row[1].digit) }
		{ row == "fader" } { "Level" }
		{ c[\variants][if(row == "b1") { 0 } { 1 }] !? { |v| v[\name] } } };
	self.ctlRowName = { |s, tags, m, col, row| if(s.track === track and: { col == 8 } and: { row.asString.beginsWith("k") }) {
		s.dmKnobName(cols[7], row.asString[1].digit) } { rowName.value(s, tags, m, col, row) } };
	self.instUi = { |s| var ui = instUi.value(s), d = track.inst[\dm];
		(1..3).do { |k| ui[\names][s.instKnobCC(8, k)] = s.dmKnobName(cols[7], k) };
		cols.keep(7).do { |c| var n = c[\n], name = { |ri| c[\variants][ri] !? { |v| v[\name] } ? "" };
			ui[\rows][("foundation:" ++ n).asSymbol] = [name.(0), name.(0)]; ui[\labels][44 + n] = name.(1);
			2.do { |ri| ui[\on][36 + n + (8 * ri)] = c[\variants][ri] !? { |v| s.instOn(v) } ? false } };
		ui[\inst][\held] = (0..15).select { |i| if(i % 8 == 7) { s.held(37 + i) } { d[\held][i].notNil } };
		ui[\inst][\drums] = (screen: s.dmScreen, steps: s.stepOn, pick: d[\pick], tune: s.shiftOn);
		if(d[\pick]) { ui[\inst][\step] = nil };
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
	self.stepLeds = { |s, st, view| if(track.inst[\dm][\pick]) { s.dmLeds(st) } { setup.value(s, st, view) } };
	// patterns on the steps' second layer are 030's (stepmode.scd): here the steps stay steps
	self.stepView = { |s| var stem = s.stepStem;
		(steps: s.performSeqPreview(stem, s.stepVariant[\seqProfile]).collect(_.notEmpty), length: s.performSeqLength(s.performSeqDraft(stem)[\controls])) };
	self.shiftSet = { |s, on| if(s.shiftOn != on) { track.inst[\shiftLayer][\on] = on; s.dmRefresh } };

	// the Launch Control: Novation held, Page ▼ / ▲; Track does nothing
	self.dawButton = { |s, uid, num, val| var name = s.dawButtons[num], down = val > 0;
		case
		{ mine.(s, uid).not } { dawButton.value(s, uid, num, val) }
		{ name == 'small' } { s.uiPress(name, down.binaryValue); s.shiftSet(down) }
		{ name == 'page-down' } { s.uiPress(name, down.binaryValue);
			if(down) { s.dmSeq(true) }; s.dmPickMode(down) }
		{ name == 'page-up' } { s.uiPress(name, down.binaryValue); if(down) { s.dmPickMode(false); s.dmSeq(false) } }
		{ ['track-left', 'track-right'].includes(name) } { s.uiPress(name, down.binaryValue) }
		{ dawButton.value(s, uid, num, val) } };
	// a press the held Solo or Mute took keeps its release too; every other release is the track's or the step's
	self.surfColumnButton = { |s, uid, num, val| var key = "% %".format(uid, num).asSymbol;
		case
		{ mine.(s, uid).not } { columnButton.value(s, uid, num, val) }
		{ val > 0 } { var took = columnButton.value(s, uid, num, val); if(took) { taken.add(key) }; took }
		{ taken.includes(key) } { taken.remove(key); true }
		{ false } };
	self.surfLeds = { |s, uid| if(mine.(s, uid).not) { surfLeds.value(s, uid) } {
		s.lcDaw[uid] !? { |st| if(st.state == \on) {
			s.dawSend(st, { st.out.control(0, 66, s.surfColours[\mute]); st.out.control(0, 65, s.surfColours[\arm]);
				[102, 103].do { |b| st.out.control(0, b, 0) };
				st.out.control(0, 106, if(s.stepOn) { 1 } { 3 }); st.out.control(0, 107, if(s.stepOn) { 3 } { 1 }) });
			if(s.stepOn) { s.stepState[\view] = s.stepView; s.stepLeds(st, s.stepState[\view]) } { s.dmLeds(st) } } } } };
	self.dawTopLed = { |s, st, k| if(mine.(s, st[\uid]).not) { topLed.value(s, st, k) } };
	self.dawTransportLeds = { |s| transport.value(s); if(s.track === track) { s.lcDaw.keysValuesDo { |uid, st|
		if(st.state == \on and: { mine.(s, uid) }) { s.dawSend(st, {
			st.out.control(0, 106, if(s.stepOn) { 1 } { 3 }); st.out.control(0, 107, if(s.stepOn) { 3 } { 1 }) }); s.surfScreen(st) } } } };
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

	[\instSolo, \instMute].do { |key| var was = self[key]; self[key] = { |s, c| was.value(s, c); s.dmShow } };
	self.mixChanged = { |s| mixChanged.value(s); if(s.track === track) { s.dmShow } };
	// an LC unplugged, or the control handed to the keys, while something was held: let go of it all
	letGo = { |s| s.lcDaw.keys.asArray.do { |uid| if(mine.(s, uid)) { [65, 66].do { |b| s.dawButton(uid, b, 0) } } };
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
			out[\start][\drums] = (groups: d[\groups], tracks: d[\tracks]) };
		out };
	self.applyStart = { |s, start, send| applyStart.value(s, start ? (), send);
		if(s.track === track) { var d = track.inst[\dm], saved = (start ? ())[\drums];
			var take = { |to, from| (from ? ()).keysValuesDo { |key, x| if(to[key].notNil) { to[key] = x.asFloat.clip(0, 1) } } };
			saved !? { (saved[\groups] ? []).do { |g, i| take.(d[\groups][i], g) };
				(saved[\tracks] ? ()).keysValuesDo { |slot, t| d[\tracks][slot] !? { |to| take.(to, t) } } };
			s.dmApply(cols.keep(7), send); cols.keep(7).do { |c| s.instLevels(c, send) }; s.dmRefresh } } };
)
