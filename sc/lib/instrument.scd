// Instruments (PRD coupled-instrument, step A): sc/tracks/<id>/<id>.instrument is a stem track file (the fields of a
// .track, sc/lib/stemtrack.scd: name, tempo, frame, chapters, slots, backing, fx, start) plus the instrument's layout:
//   columns  [ (name, variants: [ (name, slot | pad, on, knobs) … ]) … ]   the 8 columns of the LC and the Launchpad,
//            left to right; a column's variants sit on the Launchpad rows 1-6, counted from the top. A variant is a stem
//            column of the track (slot: '1:1' … '2:7', or 'b:n', a backing stem) or one of the frame's pad voices (pad:
//            the Launchkey pad note whose voice it plays, the frame's padNotes); on: true = it plays from the start;
//            knobs: which of a stem's own knobs the column's Colour, Space and Complexity turn ({ "colour": "k1" … };
//            a pad voice: ~ce.instPadKnobs)
//   level    every column's Level at the start (0..1)
// ~ce.loadTrack (stemtrack.scd) loads a .instrument path with ~ce.loadInstrument.
//
// The instrument owns the Launch Control (step A2): its stems move off the LC's numbers (CC + 256, ~ce.instShift, so
// no LC control reaches a stem directly) and the LC plays the instrument:
//   faders 1-6 (CC 5-10)   global sound: Fog, Thin, Resonance (a peak at Fog's edge, ce_instRes), Space, Echo, Tension
//   knobs, columns 1-7     page 1: Level, Density, Complexity; page 2: Colour, Space, the stem's own third knob (of the
//                          variant focused last); in edit focus: the focused variant's own three knobs
//   top button             mute the column (at the next bar); in edit focus: the focused stem's own button 1
//   bottom button          the knob page (lit on page 2); in edit focus: the focused stem's own button 2
//   column 8               Chapter, Break (the frame's); knobs and fader free
// Level = the column's level: every variant plays at Level × its own gain (a stem's fader, a pad voice's Level knob).
// Density (middle = as written): a stem's notes are thinned out below the middle and doubled on the next 16th (quieter)
// above it, by chance per note (~ce.rand, so a take replays the same); a pad voice: its Frequency. Colour, Space and
// Complexity nudge each variant's own knob named in `knobs` (a pad voice's: ~ce.instPadKnobs) by as much as the column
// knob moves (they start in the middle, the stems at their own start values).
// The Launchpad (sc/lib/launchpad-x.scd; virtual: sc/ui/instrument.html):
//   tap a variant          on / off: a slot by its mute (at the next bar, as the LC's mute), a backing stem by its
//                          fader, a pad voice as a Launchkey pad tap (~ce.lkToggle, from the next bar)
//   hold a variant + turn the column's knob 1: that variant's gain (the knob shows it while held)
//   long press (≥ ~ce.lpHoldSeconds; virtual: right-click)   edit focus on that variant: it pulses; a tap on it ends
//                          the focus (it never switches it off)
// Lights (~ce.instLeds): a variant that plays stands bright in its column's colour, one waiting for the bar flashes,
// the focused one pulses, one that is off is dim; rows 7 (freeze) and 8 (coupling) are lit dim, the round buttons dark.
(
~ce.lpHoldSeconds = 0.4;
~ce.instShift = 256;
// a pad voice's knobs (the frame's lkPadKnobNames, 1-8) for the column's jobs, and its own three in edit focus
~ce.instPadKnobs = (density: 2, complexity: 4, colour: 8, space: 7, own: [3, 5, 6]);
// a column's colours on the Launchpad: [off, on] palette numbers (Launchpad X manual p. 12)
~ce.instColours = [[7, 5], [11, 9], [15, 13], [23, 21], [39, 37], [47, 45], [55, 53], [1, 3]];
// Resonance: a peak at the edge of Fog's low-pass (16 kHz at Fog 0 down to ~1 kHz at 1), up to +12 dB, narrower as it rises
~ce.defs[\ce_instRes] = SynthDef(\ce_instRes, { |in, fog = 0, res = 0|
	var f = (16000 * (0.06 ** fog.lag(0.05))).clip(60, 16000), r = res.lag(0.05);
	ReplaceOut.ar(in, BPeakEQ.ar(In.ar(in, 2), f, 1 - (0.8 * r), 12 * r)) });

~ce.loadInstrument = { |self, path, slots|
	var ce = self, json = self.readJSON(path), shift = self.instShift, slotCCs = self[\slotCCs], track, cols, level;
	var start, cc, mute, build, step, held = (), lkLeds = self[\lkLeds], mixChanged = self[\mixChanged];
	var column = { |c, ci| (name: c[\name] ? "", n: ci + 1, page: 1, density: 0.5,
		vals: [[level, 0.5, 0.5], [0.5, 0.5, 0]], variants: (c[\variants] ? []).keep(6).collect { |v|
			(name: v[\name] ? "", ci: ci, slot: v[\slot] !? { |s| s.asSymbol }, pad: v[\pad] !? { |p| p.asInteger },
				on: v[\on] == true, playing: v[\on] == true, gain: 1.0,
				knobs: (v[\knobs] ? ()).collect { |k| k.asSymbol }) }) };
	// the stems' CCs move up (a fresh core per load, sc/engine.scd: the next track gets the plain numbers back)
	self.cc = 0 ! (256 + shift);
	self.slotCCs = { |s, slot| var c = slotCCs.value(s, slot);
		if("12".includes(slot.asString[0])) { c.collect { |x| x + shift } } { c } };
	json[\ccCount] = 256 + shift;
	track = self.loadStemTrack(path, slots, json);
	level = (json[\level] ? 0.75).asFloat;
	cols = (json[\columns] ? []).keep(8).collect(column);
	if(cols.size < 8) { cols = cols ++ (cols.size..7).collect { |ci| column.((), ci) } };
	// the start: every slot variant's fader at the column's level, the ones not on muted; a backing stem's fader is its
	// on / off; the column knobs (silent: ccStart) at Level and the middle; the faders down
	start = (track.start ? ()).copy; cc = (start[\cc] ? ()).copy; mute = (start[\mute] ? []).copy;
	cols.do { |c| c[\variants].do { |v| v[\slot] !? { |s| var f = self.slotCCs(s)[\fader];
		if(track.backing[s].notNil) { cc[f.asSymbol] = if(v[\on]) { level } { 0 } } {
			cc[f.asSymbol] = level; if(v[\on].not) { mute = mute.add(s.asString) } } } } };
	(1..7).do { |n| (1..3).do { |k| track.ccStart[self.instKnobCC(n, k)] = [level, 0.5, 0.5][k - 1] } };
	(5..12).do { |f| track.ccStart[f] = 0 };
	track.start = start.put(\cc, cc).put(\mute, mute);
	track.inst = (columns: cols, level: level);
	track.tagLines = self.instTags(track);
	// Density acts on every stem variant's notes, after the stem made them
	step = track[\slotStep];
	track[\slotStep] = { |t, slot, k| ce.instDense(t, slot, k, step.(t, slot, k)) };
	build = track[\build];
	track[\build] = { |t, ce2| build.(t, ce2); ce.instBuild(t); ce2.lpRepaint };
	track[\lpPress] = { |t, row, col, vel| ce.instVariant(row, col) !? { |v| var c = cols[col - 1];
		held[ce.lpNote(row, col)] = (vel: vel, at: Main.elapsedTime);
		c[\held] = (v: v, turned: false); ce.instShow(c) } };
	track[\lpRelease] = { |t, row, col| var c = cols[col - 1];
		held.removeAt(ce.lpNote(row, col)) !? { |press| ce.instVariant(row, col) !? { |v|
			var turned = c[\held] !? { |h| h[\turned] } ? false;
			if(c[\held] !? { |h| h[\v] === v } ? false) { c[\held] = nil; ce.instShow(c) };
			case
			{ turned } { }
			{ (Main.elapsedTime - press[\at]) >= ce.lpHoldSeconds } { ce.instFocus(c, v) }
			{ c[\focus] === v } { ce.instFocus(c, nil) }
			{ ce.instToggle(v) } } } };
	// the virtual Launchpad's right-click: edit focus on (or off) at once
	track[\lpFocus] = { |t, row, col| ce.instVariant(row, col) !? { |v| var c = cols[col - 1];
		ce.instFocus(c, if(c[\focus] === v) { nil } { v }) } };
	track[\lpLeds] = { |t| ce.instLeds };
	track[\lpView] = { |t| (name: t.name, columns: cols.collect { |c| (name: c[\name], variants: c[\variants].collect { |v| v[\name] }) },
		rows: ["", "", "", "", "", "", "freeze", "coupling"], top: ["impulse", "dice", "", "", "", "", "", ""]) };
	track[\uiCols] = { |t, ce2| ce.instUi };
	// the lights follow what changes elsewhere: a mute that waited for the bar, a Launchkey pad; the LC view's mutes are
	// the columns' (the stems' own mutes are the variants' on / off, shown on the Launchpad)
	self.mixChanged = { |s| mixChanged.value(s); s.lpRepaint };
	self.lkLeds = { |s| lkLeds.value(s); s.lpRepaint };
	self.mixUi = { |s, m| s.instMix };
	track
};
~ce.instKnobCC = { |self, n, k| [12, 20, 28][k - 1] + n };
~ce.instSend = { |self| { |m| self.server.sendMsg(*m) } };
// the instrument's control lines: the frame's (Mode 1), the same again for Mode 2 (its CCs are aliases of Mode 1's)
~ce.instTags = { |self, track|
	var own = File.readAllString(track[\frameFile]).split($\n).select { |l| l.beginsWith("// @") };
	["// @layout % (instrument)".format(track.name)] ++ own ++ own.select { |l| "^// @(ctl|col) 16:".matchRegexp(l) }
		.collect { |l| l.replace("@ctl 16:", "@ctl 2:").replace("@col 16:", "@col 2:") }
		++ own.select { |l| l.beginsWith("// @mode 16 ") }.collect { |l| l.replace("@mode 16 Mode 1", "@mode 2 Mode 2") } };

// Build (after the frame's): the column controls, the pad voices that start on, Resonance
~ce.instBuild = { |self, t|
	t.inst.columns.do { |c| var n = c[\n];
		c[\variants].do { |v| if(v[\on] and: { v[\pad].notNil }) { self.lkOn[v[\pad]] = true } };
		if(n <= 7) {
			c[\muteL] = self.latch(1, 0, { |i| self.instLevels(c, self.instSend); self.uiPush });
			(1..3).do { |k| self.onCC(self.instKnobCC(n, k), { |v, send| self.instKnob(c, k, v, send) }) };
			self.onPress(36 + n, { self.instB1(c) });
			self.onCC(44 + n, { |v, send| self.instB2(c, v, send) }) };
		self.instLevels(c, nil) };
	t.global[\resonance] !? { |r| self.server.sendMsg(\s_new, \ce_instRes, self.server.nextNodeID, 0, self.groups.master,
		\in, self.masterIn, \fog, self.ccMap(t.global.fog), \res, self.ccMap(r)) };
};

// a column's level reaches its variants: Level × the variant's gain, 0 while the column is muted
~ce.instLevels = { |self, c, send| var t = self.track;
	var lv = c[\vals][0][0] * if(c[\muteL] !? { |l| l.now == 1 } ? false) { 0 } { 1 };
	c[\variants].do { |v| var g = lv * v[\gain];
		case
		{ v[\pad].notNil } { self.lkPadSet[v[\pad]] = (self.lkPadSet[v[\pad]] ? ()).put(1, g) }
		{ v[\slot].isNil } { }
		{ t.backing[v[\slot]].notNil } { self.setCC(self.slotCCs(v[\slot])[\fader], if(v[\playing]) { g } { 0 }, send) }
		{ self.setCC(self.slotCCs(v[\slot])[\fader], g, send) } } };

// A column knob (k 1-3) turned: a held variant's gain, the focused variant's own knob, or the page's job
~ce.instKnob = { |self, c, k, v, send|
	var vals, d;
	case
	{ self.instQuiet == true } { }
	{ k == 1 and: { c[\held].notNil } } { c[\held][\v][\gain] = v; c[\held][\turned] = true; self.instLevels(c, send) }
	{ c[\focus].notNil } { self.instOwnSet(c[\focus], k, v, send) }
	{ c[\page] == 2 and: { k == 3 } } { self.instLast(c) !? { |x| self.instOwnSet(x, 3, v, send) } }
	{
		vals = c[\vals][c[\page] - 1]; d = v - vals[k - 1]; vals[k - 1] = v;
		if(c[\page] == 1) { switch(k,
			1, { self.instLevels(c, send) },
			2, { c[\density] = v; self.instNudge(c, \density, d, send) },
			3, { self.instNudge(c, \complexity, d, send) }) } {
			self.instNudge(c, [\colour, \space][k - 1], d, send) } };
	if(self.instQuiet != true) { self.uiPush } };
// a job's knob of every variant of a column moved by d: a pad voice's (instPadKnobs), a stem's own (its `knobs`)
~ce.instNudge = { |self, c, job, d, send|
	c[\variants].do { |v| case
		{ v[\pad].notNil } { var k = self.instPadKnobs[job];
			self.lkPadSet[v[\pad]] = (self.lkPadSet[v[\pad]] ? ()).put(k, (self.lkPadValue(v[\pad], k) + d).clip(0, 1)) }
		{ v[\slot].notNil and: { v[\knobs][job].notNil } } { var cc = self.slotCCs(v[\slot])[v[\knobs][job]];
			cc !? { self.setCC(cc, (self.val(cc) + d).clip(0, 1), send) } } } };
// a variant's own knob k (1-3): a stem's k1-k3, a pad voice's instPadKnobs.own
~ce.instOwnSet = { |self, v, k, x, send| case
	{ v[\pad].notNil } { var pk = self.instPadKnobs[\own][k - 1]; self.lkPadSet[v[\pad]] = (self.lkPadSet[v[\pad]] ? ()).put(pk, x) }
	{ v[\slot].notNil } { self.setCC(self.slotCCs(v[\slot])[[\k1, \k2, \k3][k - 1]], x, send) } };
~ce.instOwnGet = { |self, v, k| case
	{ v[\pad].notNil } { self.lkPadValue(v[\pad], self.instPadKnobs[\own][k - 1]) }
	{ v[\slot].notNil } { self.val(self.slotCCs(v[\slot])[[\k1, \k2, \k3][k - 1]]) }
	{ 0 } };
~ce.instStem = { |self, v| v !? { v[\slot] !? { |s| self.track.columns[s] ?? { self.track.backing[s] } } } };
~ce.instOwnName = { |self, v, k| case
	{ v.isNil } { "" }
	{ v[\pad].notNil } { (self.track[\lkPadKnobNames] ? [])[self.instPadKnobs[\own][k - 1] - 1] ? "" }
	{ self.instStem(v) !? { |col| col[\stem][\controls][[\k1, \k2, \k3][k - 1]][\label] } ? "" } };
// the variant whose own third knob page 2 turns: the one focused last, else the column's first
~ce.instLast = { |self, c| c[\last] ?? { c[\variants][0] } };
// what a column's three knobs show now (the LC rings, the LC view): set without acting (instQuiet)
~ce.instShown = { |self, c| var shown = case
	{ c[\focus].notNil } { (1..3).collect { |k| self.instOwnGet(c[\focus], k) } }
	{ c[\page] == 2 } { c[\vals][1].copy.put(2, self.instLast(c) !? { |x| self.instOwnGet(x, 3) } ? 0) }
	{ c[\vals][0].copy };
	c[\held] !? { |h| shown.put(0, h[\v][\gain]) }; shown };
~ce.instShow = { |self, c| if(c[\n] <= 7) { var send = self.instSend;
	self.instQuiet = true;
	protect { self.instShown(c).do { |x, i| self.setCC(self.instKnobCC(c[\n], i + 1), x, send) } } { self.instQuiet = false };
	self.uiPush } };
~ce.instKnobName = { |self, c, k| case
	{ k == 1 and: { c[\held].notNil } } { c[\held][\v][\name] ++ " level" }
	{ c[\focus].notNil } { self.instOwnName(c[\focus], k) }
	{ c[\page] == 2 } { if(k == 3) { self.instOwnName(self.instLast(c), 3) } { ["Colour", "Space"][k - 1] } }
	{ ["Level", "Density", "Complexity"][k - 1] } };

// Buttons: top = mute (focus: the stem's button 1), bottom = the page (focus: the stem's button 2)
~ce.instB1 = { |self, c| var col = c[\focus] !? { |f| self.instStem(f) };
	if(col.notNil) { col.pressB1 } {
		c[\muteL].pending = 1 - c[\muteL].pending;
		self.status(c[\name], if(c[\muteL].pending == 1) { "mute (next bar)" } { "on (next bar)" }) };
	self.uiPush };
~ce.instB2 = { |self, c, v, send| var f = c[\focus];
	case
	{ f.notNil and: { f[\slot].notNil } } { self.setCC(self.slotCCs(f[\slot])[\b2], v, send) }
	{ v > 0.5 } { c[\page] = 3 - c[\page]; self.status(c[\name], "page " ++ c[\page]); self.instShow(c) } };
~ce.instFocus = { |self, c, v|
	c[\focus] = v; v !? { c[\last] = v };
	self.status(c[\name], v !? { |x| "focus " ++ x[\name] } ? "focus off");
	self.instShow(c); self.lpRepaint };

// Density on a stem variant's notes at 16th k: below the middle fewer, above it some doubled a 16th later at half their
// level (by chance per note, the same in every replay); the stem's other messages pass
~ce.instDense = { |self, t, slot, k, out|
	var c = t.inst.columns.detect { |x| x[\variants].any { |v| v[\slot] == slot } }, d = c !? { |x| x[\density] } ? 0.5;
	var seed = (slot.asString.hash % 97) / 97, note = { |n| n.isKindOf(Event) and: { n[\instrument].notNil } };
	case
	{ (d - 0.5).abs < 0.01 } { out }
	{ d < 0.5 } { out.select { |n| note.(n).not or: { self.rand((k + (n[\at] ? 0)) / 16 + seed) < (d * 2) } } }
	{ out ++ out.select { |n| note.(n) and: { (n[\at] ? 0) < 1 } and: { self.rand((k + (n[\at] ? 0) + 0.5) / 16 + seed) < ((d - 0.5) * 2) } }
		.collect { |n| n.copy.put(\at, (n[\at] ? 0) + 1).put(\post, (n[\post] ? 1) * 0.5) } } };

~ce.instVariant = { |self, row, col| self.track[\inst] !? { |i| i.columns[col - 1] !? { |c| c[\variants][row - 1] } } };
// a variant plays (or will at the next bar: the mute's press is pending)
~ce.instOn = { |self, v| var t = self.track;
	case
	{ v[\pad].notNil } { self.lkOn[v[\pad]].notNil }
	{ v[\slot].isNil } { false }
	{ t.backing[v[\slot]].notNil } { v[\playing] }
	{ t.mix.muted.includes(v[\slot]).not } };
~ce.instPending = { |self, v| v[\slot].notNil and: { self.track.mix.pend.includes("mute " ++ v[\slot]) } };
~ce.instToggle = { |self, v|
	var t = self.track;
	case
	{ v[\pad].notNil } { self.lkToggle(v[\pad], self.lkOn[v[\pad]].isNil) }
	{ v[\slot].isNil } { }
	{ t.backing[v[\slot]].notNil } { v[\playing] = v[\playing].not; self.instLevels(t.inst.columns[v[\ci]], self.instSend) }
	{ self.mute(v[\slot]) };
	self.lpRepaint };
// every lit pad: the variants (on: bright, waiting for the bar: flashing, focused: pulsing, off: dim) and rows 7-8
// dim under a column with variants
~ce.instLeds = { |self| var leds = ();
	self.track.inst.columns.do { |c, ci| var colour = self.instColours[ci];
		c[\variants].do { |v, ri| leds[self.lpNote(ri + 1, ci + 1)] = case
			{ self.instPending(v) } { [colour[1], 1] }
			{ c[\focus] === v } { [if(self.instOn(v)) { colour[1] } { colour[0] }, 2] }
			{ self.instOn(v) } { [colour[1], 0] } { [colour[0], 0] } };
		if(c[\variants].notEmpty) { [7, 8].do { |r| leds[self.lpNote(r, ci + 1)] = [1, 0] } } };
	leds };

// The LC view (sc/ui/index.html, ~ce.uiState): button 1 shows mute / muted (focus: the stem's pattern), button 2 its
// page (lit on page 2; focus: the stem's button 2), the knobs their names now; the mutes are the columns'
~ce.instUi = { |self| var rows = (), names = (), labels = (), on = (), t = self.track;
	t.inst.columns.do { |c| var n = c[\n], col = self.instStem(c[\focus]);
		if(n <= 7) {
			rows[("foundation:" ++ n).asSymbol] = if(col.notNil and: { col[\pats].notNil }) {
				var l = col[\patLatch], p = col[\pats]; [p[l.now] !? { |x| x[\label] } ? "", p[l.pending] !? { |x| x[\label] } ? ""] } {
				var m = ["mute", "muted"]; [m[c[\muteL].now], m[c[\muteL].pending]] };
			(1..3).do { |k| names[self.instKnobCC(n, k)] = self.instKnobName(c, k) };
			labels[44 + n] = if(c[\focus].notNil) { col !? { col[\stem][\controls][\b2][\label] } ? "focus" } { "page " ++ c[\page] };
			on[44 + n] = c[\page] == 2 } };
	(rows: rows, names: names, labels: labels, on: on) };
~ce.instMix = { |self| var t = self.track, cols = t.inst.columns.select { |c| c[\muteL].notNil };
	(mix: (muted: cols.select { |c| c[\muteL].now == 1 }.collect { |c| "1:" ++ c[\n] },
		soloed: [], pending: cols.select { |c| c[\muteL].now != c[\muteL].pending }.collect { |c| "mute 1:" ++ c[\n] }),
		pages: []) };
)
