// Instruments (PRD coupled-instrument, step A): sc/tracks/<id>/<id>.instrument is a stem track file (the fields of a
// .track, sc/lib/stemtrack.scd: name, tempo, frame, chapters, slots, backing, fx, start) plus the instrument's layout:
//   columns  [ (name, variants: [ (name, slot | pad, on, knobs) … ]) … ]   the 8 columns of the LC and the Launchpad,
//            left to right; a column's variants sit on the Launchpad rows 1-6, counted from the top. A variant is a stem
//            column of the track (slot: '1:1' … '2:7', or 'b:n', a backing stem) or one of the frame's pad voices (pad:
//            the Launchkey pad note whose voice it plays, the frame's padNotes); on: true = it plays from the start;
//            knobs: which of a stem's own knobs Colour, Space and Complexity turn ({ "colour": "k1" … }; a pad voice:
//            ~ce.instPadKnobs)
//   level    every column's Level at the start (0..1)
// ~ce.loadTrack (stemtrack.scd) loads a .instrument path with ~ce.loadInstrument.
//
// The instrument owns the Launch Control (step A2): its stems move off the LC's numbers (CC + 256, ~ce.instShift, so
// no LC control reaches a stem directly) and the LC plays the instrument:
//   faders 1-6 (CC 5-10)   global sound: Fog, Thin, Resonance (a peak at Fog's edge, ce_instRes), Space, Echo, Tension
//   knobs, columns 1-7     the column's Level, Density, Complexity; in adjust mode: the adjusted variant's (below)
//   button 1               Pattern: the next pattern of the column's last-touched variant (its stem's button 1, at the
//                          next bar; a pad voice has none); held Solo/Arm + button 1: solo the column (at the next bar)
//   button 2               Adjust: adjust mode on the column's last-touched variant (again: off); held Mute/Select +
//                          button 2: mute the column (at the next bar)
//   column 8               Chapter, Break (the frame's); knobs and fader free
// Last-touched (~ce.instLast): the column's variant pad pressed last, else its first playing variant.
// Held Solo/Arm and Mute/Select (DAW CC 65 / 66 of an LC, or the computer keys) are kept per device here, as the stem
// tracks' surface (lcxl3-surface.scd) does; the surface is off on an instrument (its frame: surface: false). While one
// is held, the other column buttons do nothing.
// Level = the column's level: every variant plays at Level × its own gain (a stem's fader, a pad voice's Level knob).
// Density (middle = as written): a stem's notes are thinned out below the middle and doubled on the next 16th (quieter)
// above it, by chance per note (~ce.rand, so a take replays the same); a pad voice: its Frequency. Each variant has a
// Density of its own; the column knob moves every variant's by as much as it turns. Complexity nudges each variant's
// own knob named in `knobs` (a pad voice's: ~ce.instPadKnobs) the same way (the knobs start in the middle).
// Adjust mode (one variant at a time, ~ce.instAdjustKnob): the 21 knobs of columns 1-7 edit only that variant
//   column 1      Level (its gain), Density (its own), Complexity (its `knobs` complexity knob)
//   column 2      Colour, Space (its `knobs` colour and space knobs)
//   columns 3-5   its own knobs: a stem's page 1 (k1-k3), page 2 and page 3 (stempages.scd); a pad voice's Offset,
//                 Crush, Echo on column 3
// A knob without a job there has no name and does nothing; columns 6-7 are free. Adjust mode ends with the same pad's
// long press (or right-click), button 2 of its column, or adjust mode on another variant; the knobs then show the
// columns' values again.
// The Launchpad (sc/lib/launchpad-x.scd; virtual: sc/ui/instrument.html):
//   tap a variant          on / off at once: a slot by its mute (a muted stem keeps playing at gain 0, so it comes
//                          back on the beat), a backing stem by its fader (from its next note), a pad voice as a
//                          Launchkey pad tap (~ce.lkToggle; the frame starts it on the next 16th)
//   hold a variant + turn the column's knob 1: that variant's gain (the knob shows it while held)
//   long press (≥ ~ce.lpHoldSeconds; virtual: right-click)   adjust mode on that variant (it pulses); again: off
//   column 8, side buttons the frame's (optional): lpPad8: { |frame, track, row, down| } a pad of column 8 pressed /
//                          let go; lpSide: { |frame, track, n, down| } a round side button (n 1-8 from the top);
//                          lpLeds8: { |frame, track| } → their lights (number → [colour, channel]); lpLabels: (pads:
//                          [8 names of column 8, from the top], side: [8 names of the side buttons]) for the view;
//                          ccStart: (cc: value) start values of CCs only the frame sets
// Lights (~ce.instLeds): a variant that plays stands bright in its column's colour, one that is off is dim, the
// adjusted one pulses; rows 7-8 of columns 1-7 and the top buttons are dark (no job yet); column 8 and the side
// buttons as the frame lights them.
(
~ce.lpHoldSeconds = 0.4;
~ce.instShift = 256;
// a pad voice's knobs (the frame's lkPadKnobNames, 1-8) for the jobs, and its own three in adjust mode (column 3)
~ce.instPadKnobs = (density: 2, complexity: 4, colour: 8, space: 7, own: [3, 5, 6]);
~ce.instJobNames = (density: "Density", complexity: "Complexity", colour: "Colour", space: "Space");
// a column's colours on the Launchpad: [off, on] palette numbers (Launchpad X manual p. 12)
~ce.instColours = [[7, 5], [11, 9], [15, 13], [23, 21], [39, 37], [47, 45], [55, 53], [1, 3]];
// Resonance: a peak at the edge of Fog's low-pass (16 kHz at Fog 0 down to ~1 kHz at 1), up to +12 dB, narrower as it rises
~ce.defs[\ce_instRes] = SynthDef(\ce_instRes, { |in, fog = 0, res = 0|
	var f = (16000 * (0.06 ** fog.lag(0.05))).clip(60, 16000), r = res.lag(0.05);
	ReplaceOut.ar(in, BPeakEQ.ar(In.ar(in, 2), f, 1 - (0.8 * r), 12 * r)) });

~ce.loadInstrument = { |self, path, slots|
	var ce = self, json = self.readJSON(path), shift = self.instShift, slotCCs = self[\slotCCs], track, cols, level;
	var start, cc, mute, build, step, held = (), lkLeds = self[\lkLeds], mixChanged = self[\mixChanged], applyStart = self[\applyStart];
	var dawButton = self[\dawButton], columnButton = self[\surfColumnButton], ctlName = self[\ctlName], mods = (), swallow = Set[];
	var column = { |c, ci| (name: c[\name] ? "", n: ci + 1, vals: [level, 0.5, 0.5], variants: (c[\variants] ? []).keep(6).collect { |v|
		(name: v[\name] ? "", ci: ci, slot: v[\slot] !? { |s| s.asSymbol }, pad: v[\pad] !? { |p| p.asInteger },
			on: v[\on] == true, playing: v[\on] == true, gain: 1.0, density: 0.5,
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
	(track[\frame][\ccStart] ? ()).keysValuesDo { |c, v| track.ccStart[c.asInteger] = v };
	track.start = start.put(\cc, cc).put(\mute, mute);
	// adjust: the variant in adjust mode (nil: none); bySlot: a stem variant by its slot (Density)
	track.inst = (columns: cols, level: level, bySlot: ());
	cols.do { |c| c[\variants].do { |v| v[\slot] !? { |s| track.inst.bySlot[s] = v } } };
	track.tagLines = self.instTags(track);
	// Density acts on every stem variant's notes, after the stem made them
	step = track[\slotStep];
	track[\slotStep] = { |t, slot, k| ce.instDense(t, slot, k, step.(t, slot, k)) };
	build = track[\build];
	track[\build] = { |t, ce2| build.(t, ce2); ce.instBuild(t); ce2.lpRepaint };
	track[\lpPress] = { |t, row, col, vel| if(col == 8) { ce.instPad8(t, row, true) } { ce.instVariant(row, col) !? { |v|
		var c = cols[col - 1];
		held[ce.lpNote(row, col)] = (vel: vel, at: Main.elapsedTime);
		c[\last] = v; c[\held] = (v: v, turned: false); ce.instShow(c) } } };
	track[\lpRelease] = { |t, row, col| var c = cols[col - 1];
		if(col == 8) { ce.instPad8(t, row, false) };
		held.removeAt(ce.lpNote(row, col)) !? { |press| ce.instVariant(row, col) !? { |v|
			var turned = c[\held] !? { |h| h[\turned] } ? false;
			if(c[\held] !? { |h| h[\v] === v } ? false) { c[\held] = nil; ce.instShow(c) };
			case
			{ turned } { }
			{ (Main.elapsedTime - press[\at]) >= ce.lpHoldSeconds } { ce.instAdjustToggle(v) }
			{ ce.instToggle(v) } } } };
	// the virtual Launchpad's right-click: adjust mode on (or off) at once
	track[\lpFocus] = { |t, row, col| ce.instVariant(row, col) !? { |v| cols[col - 1][\last] = v; ce.instAdjustToggle(v) } };
	// the round side buttons: the frame's
	track[\lpButton] = { |t, where, n, down| if(where == \side) { t[\frame][\lpSide] !? { |f| f.(t[\frame], t, n, down) } } };
	track[\lpLeds] = { |t| ce.instLeds };
	// the view's names: column 8's and the side buttons' from the frame (lpLabels)
	track[\lpView] = { |t| var lb = t[\frame][\lpLabels] ? ();
		(name: t.name, columns: cols.collect { |c, ci| (name: c[\name], variants: if(ci == 7 and: { lb[\pads].notNil }) { lb[\pads] } {
			c[\variants].collect { |v| v[\name] } }) },
		rows: "" ! 8, top: ["impulse", "dice", "", "", "", "", "", ""], side: lb[\side] ?? { "" ! 8 }) };
	track[\uiCols] = { |t, ce2| ce.instUi };
	// the lights follow what changes elsewhere: a mute that waited for the bar, a Launchkey pad; the LC view's mutes are
	// the columns' (the stems' own mutes are the variants' on / off, shown on the Launchpad)
	self.mixChanged = { |s| mixChanged.value(s); s.lpRepaint };
	self.lkLeds = { |s| lkLeds.value(s); s.lpRepaint };
	// the start's mutes take over at once (pause.scd) without a mixChanged: lights anew, else they flash on
	self.applyStart = { |s, st, send| applyStart.value(s, st, send); s.lpRepaint };
	self.mixUi = { |s, m| s.instMix };
	// held Solo/Arm and Mute/Select per device (lcxl3-daw.scd hands every LC's and the keys' named buttons here); a
	// column button while one is held: solo (button 1) or mute (button 2) the column, the rest does nothing; its release
	// is swallowed too. Without a held modifier the buttons go on as before (the surface is off: their CCs).
	self.dawButton = { |s, uid, num, val| var name = s.dawButtons[num];
		if([\solo, \mute].includes(name)) { if(val > 0) { mods[uid] = name } { if(mods[uid] == name) { mods.removeAt(uid) } } };
		dawButton.value(s, uid, num, val) };
	self.surfColumnButton = { |s, uid, num, val| var n = (num - 37) % 8 + 1, key = "% %".format(uid, num), m = mods[uid];
		case
		{ val <= 0 and: { swallow.includes(key) } } { swallow.remove(key); true }
		{ val <= 0 or: { m.isNil } or: { n > 7 } } { columnButton.value(s, uid, num, val) }
		{ swallow.add(key);
			if(num <= 44) { if(m == \solo) { s.instSolo(cols[n - 1]) } } { if(m == \mute) { s.instMute(cols[n - 1]) } };
			true } };
	// the LC's knob displays (columns 1-7) carry the knobs' names now (adjust mode, a held pad), not the @ctl tags
	self.ctlName = { |s, tags, m, k| var col = s.dawCol(k);
		if(k >= 13 and: { col <= 7 } and: { s.track === track }) {
			var name = s.instKnobName(cols[col - 1], (k - 13) div: 8 + 1); if(name.isEmpty) { "-" } { name } } {
			ctlName.value(s, tags, m, k) } };
	track
};
~ce.instKnobCC = { |self, n, k| [12, 20, 28][k - 1] + n };
~ce.instSend = { |self| { |m| self.server.sendMsg(*m) } };
// the instrument's control lines: the frame's, Mode 1 only (one LC page; the LC view then shows one panel)
~ce.instTags = { |self, track|
	["// @layout % (instrument)".format(track.name)]
		++ File.readAllString(track[\frameFile]).split($\n).select { |l| l.beginsWith("// @") } };

// Build (after the frame's): the column controls, the pad voices that start on, Resonance
~ce.instBuild = { |self, t| var cols = t.inst.columns;
	cols.do { |c| var n = c[\n];
		c[\variants].do { |v| if(v[\on] and: { v[\pad].notNil }) { self.lkOn[v[\pad]] = true } };
		if(n <= 7) {
			c[\muteL] = self.latch(1, 0, { |i| self.instLevels(c, self.instSend); self.uiPush });
			c[\soloL] = self.latch(1, 0, { |i| cols.do { |x| self.instLevels(x, self.instSend) }; self.uiPush });
			(1..3).do { |k| self.onCC(self.instKnobCC(n, k), { |v, send| self.instKnob(c, k, v, send) }) };
			self.onPress(36 + n, { self.instB1(c) });
			self.onPress(44 + n, { self.instB2(c) }) };
		self.instLevels(c, nil) };
	t.global[\resonance] !? { |r| self.server.sendMsg(\s_new, \ce_instRes, self.server.nextNodeID, 0, self.groups.master,
		\in, self.masterIn, \fog, self.ccMap(t.global.fog), \res, self.ccMap(r)) };
};

// a column's level reaches its variants: Level × the variant's gain; 0 while the column is muted, or while another
// column is soloed and this one is not
~ce.instLevels = { |self, c, send| var t = self.track, on = { |l| l !? { |x| x.now == 1 } ? false };
	var solo = t.inst.columns.any { |x| on.(x[\soloL]) };
	var lv = c[\vals][0] * if(on.(c[\muteL]) or: { solo and: { on.(c[\soloL]).not } }) { 0 } { 1 };
	c[\variants].do { |v| var g = lv * v[\gain];
		case
		{ v[\pad].notNil } { self.lkPadSet[v[\pad]] = (self.lkPadSet[v[\pad]] ? ()).put(1, g) }
		{ v[\slot].isNil } { }
		{ t.backing[v[\slot]].notNil } { self.setCC(self.slotCCs(v[\slot])[\fader], if(v[\playing]) { g } { 0 }, send) }
		{ self.setCC(self.slotCCs(v[\slot])[\fader], g, send) } } };

// A column knob (k 1-3) turned: a held variant's gain, the adjusted variant's knob (adjust mode), or the column's job
~ce.instKnob = { |self, c, k, v, send|
	var d, a = self.instAdjusted;
	case
	{ self.instQuiet == true } { }
	{ k == 1 and: { c[\held].notNil } } { c[\held][\v][\gain] = v; c[\held][\turned] = true; self.instLevels(c, send) }
	{ a.notNil } { self.instAdjustKnob(a, c[\n], k) !? { |x| x[\set].(v, send); self.instSync } }
	{
		d = v - c[\vals][k - 1]; c[\vals][k - 1] = v;
		switch(k,
			1, { self.instLevels(c, send) },
			2, { self.instNudge(c, \density, d, send) },
			3, { self.instNudge(c, \complexity, d, send) }) };
	if(self.instQuiet != true) { self.uiPush } };
// a job's knob of every variant of a column moved by d: a pad voice's (instPadKnobs), a stem's Density (its own) or
// its own knob (its `knobs`)
~ce.instNudge = { |self, c, job, d, send|
	c[\variants].do { |v| case
		{ v[\pad].notNil } { var k = self.instPadKnobs[job];
			self.lkPadSet[v[\pad]] = (self.lkPadSet[v[\pad]] ? ()).put(k, (self.lkPadValue(v[\pad], k) + d).clip(0, 1)) }
		{ v[\slot].isNil } { }
		{ job == \density } { v[\density] = (v[\density] + d).clip(0, 1) }
		{ v[\knobs][job].notNil } { var cc = self.slotCCs(v[\slot])[v[\knobs][job]];
			cc !? { self.setCC(cc, (self.val(cc) + d).clip(0, 1), send) } } } };
~ce.instStem = { |self, v| v !? { v[\slot] !? { |s| self.track.columns[s] ?? { self.track.backing[s] } } } };
// the name of a variant's own knob k (1-3): a stem's k1-k3, a pad voice's instPadKnobs.own
~ce.instOwnName = { |self, v, k| case
	{ v.isNil } { "" }
	{ v[\pad].notNil } { (self.track[\lkPadKnobNames] ? [])[self.instPadKnobs[\own][k - 1] - 1] ? "" }
	{ self.instStem(v) !? { |col| col[\stem][\controls][[\k1, \k2, \k3][k - 1]] !? { |x| x[\label] } } ? "" } };
// the column's last-touched variant: its pad pressed last, else its first playing variant (nil: none)
~ce.instLast = { |self, c| c[\last] ?? { c[\variants].detect { |v| self.instOn(v) } } };

// Adjust mode: the variant whose knobs the LC edits (nil: none)
~ce.instAdjusted = { |self| self.track !? { |t| t[\inst] !? { |i| i[\adjust] } } };
~ce.instAdjust = { |self, v| var i = self.track.inst;
	i[\adjust] = v;
	v !? { i.columns[v[\ci]][\last] = v };
	self.status("Adjust", v !? { |x| x[\name] } ? "off");
	self.instShowAll; self.instLcNames; self.lpRepaint };
~ce.instAdjustToggle = { |self, v| self.instAdjust(if(self.instAdjusted === v) { nil } { v }) };
// the knob of column n (1-7), row k (1-3) in adjust mode on variant v: (name, get: { }, set: { |x, send| }), nil = none
~ce.instAdjustKnob = { |self, v, n, k|
	case
	{ n == 1 and: { k == 1 } } { (name: "Level", get: { v[\gain] }, set: { |x, send|
		v[\gain] = x; self.instLevels(self.track.inst.columns[v[\ci]], send) }) }
	{ n <= 2 } { self.instJobKnob(v, [[nil, \density, \complexity], [\colour, \space, nil]][n - 1][k - 1]) }
	{ self.instPageKnob(v, n - 2, k) } };
// a job's knob of one variant: a pad voice's instPadKnobs, a stem's own Density, a stem's knob named in its `knobs`
~ce.instJobKnob = { |self, v, job| var name = job !? { self.instJobNames[job] };
	case
	{ job.isNil } { nil }
	{ v[\pad].notNil } { self.instPadKnob(v, self.instPadKnobs[job], name) }
	{ v[\slot].isNil } { nil }
	{ job == \density } { (name: name, get: { v[\density] }, set: { |x, send| v[\density] = x }) }
	{ (v[\knobs][job] !? { |kn| self.slotCCs(v[\slot])[kn] }) !? { |cc| self.instCCKnob(cc, name) } } };
// a stem's own knobs, page p (1: k1-k3 at its CCs; 2-3: its page knobs, stempages.scd); a pad voice's own three (page 1)
~ce.instPageKnob = { |self, v, page, k| var slot = v[\slot];
	case
	{ v[\pad].notNil } { if(page == 1) { self.instPadKnob(v, self.instPadKnobs[\own][k - 1], nil) } }
	{ slot.isNil } { nil }
	{ page == 1 } { var name = self.instOwnName(v, k);
		if(name.notEmpty) { self.instCCKnob(self.slotCCs(slot)[[\k1, \k2, \k3][k - 1]], name) } }
	{ page <= 3 } { (self.track.columns[slot] !? { |col| self.pageKnob(col, page, k) }) !? { |kn|
		var id = self.pageId(slot, page, k);
		(name: kn[\label], get: { self.pageValue(slot, page, k) }, set: { |x, send| self.setPage(id, x, send) }) } } };
~ce.instCCKnob = { |self, cc, name| (name: name, get: { self.val(cc) }, set: { |x, send| self.setCC(cc, x, send) }) };
~ce.instPadKnob = { |self, v, pk, name| (name: name ?? { (self.track[\lkPadKnobNames] ? [])[pk - 1] ? "" },
	get: { self.lkPadValue(v[\pad], pk) },
	set: { |x, send| self.lkPadSet[v[\pad]] = (self.lkPadSet[v[\pad]] ? ()).put(pk, x) }) };

// what a column's three knobs show now (the LC rings, the LC view): set without acting (instQuiet); changed: only the
// knobs whose value differs (after an adjust-mode turn: two knobs may move the same thing)
~ce.instShown = { |self, c| var a = self.instAdjusted, shown = if(a.notNil) {
		(1..3).collect { |k| self.instAdjustKnob(a, c[\n], k) !? { |x| x[\get].value } ? 0 } } { c[\vals].copy };
	c[\held] !? { |h| shown.put(0, h[\v][\gain]) }; shown };
~ce.instShow = { |self, c, push = true, changed = false| if(c[\n] <= 7) { var send = self.instSend;
	self.instQuiet = true;
	protect { self.instShown(c).do { |x, i| var cc = self.instKnobCC(c[\n], i + 1);
		if(changed.not or: { (self.val(cc) - x).abs > 1e-6 }) { self.setCC(cc, x, send) } } } { self.instQuiet = false };
	if(push) { self.uiPush } } };
~ce.instShowAll = { |self| self.track.inst.columns.do { |c| self.instShow(c, false) }; self.uiPush };
~ce.instSync = { |self| self.track.inst.columns.do { |c| self.instShow(c, false, true) } };
// every LC in DAW mode: the knob displays of columns 1-7 anew (their names change with adjust mode)
~ce.instLcNames = { |self| self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on) {
	(13..35).do { |k| if(self.dawCol(k) <= 7) { self.dawNameKnob(uid, k) } } } } };
~ce.instKnobName = { |self, c, k| var a = self.instAdjusted;
	case
	{ k == 1 and: { c[\held].notNil } } { c[\held][\v][\name] ++ " level" }
	{ a.notNil } { self.instAdjustKnob(a, c[\n], k) !? { |x| x[\name] } ? "" }
	{ ["Level", "Density", "Complexity"][k - 1] } };

// Buttons: 1 = the last-touched variant's pattern, 2 = adjust mode (held modifiers: loadInstrument)
~ce.instB1 = { |self, c| var v = self.instLast(c), col = self.instStem(v);
	case
	{ v.isNil } { self.status(c[\name], "nothing playing") }
	{ col.notNil } { col.pressB1 }
	{ self.status(v[\name], "no patterns") };
	self.uiPush };
// button 2: adjust mode off when the adjusted variant is this column's, else on the column's last-touched variant
~ce.instB2 = { |self, c| var a = self.instAdjusted, v = self.instLast(c);
	case
	{ a.notNil and: { a[\ci] == (c[\n] - 1) } } { self.instAdjust(nil) }
	{ v.isNil } { self.status(c[\name], "nothing to adjust") }
	{ self.instAdjust(v) };
	self.uiPush };
~ce.instMute = { |self, c| c[\muteL] !? { |l| l.pending = 1 - l.pending;
	self.status(c[\name], if(l.pending == 1) { "mute (next bar)" } { "on (next bar)" }); self.uiPush } };
~ce.instSolo = { |self, c| c[\soloL] !? { |l| l.pending = 1 - l.pending;
	self.status(c[\name], if(l.pending == 1) { "solo (next bar)" } { "solo off (next bar)" }); self.uiPush } };

// Density on a stem variant's notes at 16th k: below the middle fewer, above it some doubled a 16th later at half their
// level (by chance per note, the same in every replay); the stem's other messages pass
~ce.instDense = { |self, t, slot, k, out|
	var d = t.inst.bySlot[slot.asSymbol] !? { |v| v[\density] } ? 0.5;
	var seed = (slot.asString.hash % 97) / 97, note = { |n| n.isKindOf(Event) and: { n[\instrument].notNil } };
	case
	{ (d - 0.5).abs < 0.01 } { out }
	{ d < 0.5 } { out.select { |n| note.(n).not or: { self.rand((k + (n[\at] ? 0)) / 16 + seed) < (d * 2) } } }
	{ out ++ out.select { |n| note.(n) and: { (n[\at] ? 0) < 1 } and: { self.rand((k + (n[\at] ? 0) + 0.5) / 16 + seed) < ((d - 0.5) * 2) } }
		.collect { |n| n.copy.put(\at, (n[\at] ? 0) + 1).put(\post, (n[\post] ? 1) * 0.5) } } };

// a pad of column 8 pressed (down) or let go: the frame's job (lpPad8)
~ce.instPad8 = { |self, t, row, down| t[\frame][\lpPad8] !? { |f| f.(t[\frame], t, row, down) } };
~ce.instVariant = { |self, row, col| self.track[\inst] !? { |i| i.columns[col - 1] !? { |c| c[\variants][row - 1] } } };
// a variant plays
~ce.instOn = { |self, v| var t = self.track;
	case
	{ v[\pad].notNil } { self.lkOn[v[\pad]].notNil }
	{ v[\slot].isNil } { false }
	{ t.backing[v[\slot]].notNil } { v[\playing] }
	{ t.mix.muted.includes(v[\slot]).not } };
~ce.instToggle = { |self, v|
	var t = self.track;
	case
	{ v[\pad].notNil } { self.lkToggle(v[\pad], self.lkOn[v[\pad]].isNil) }
	{ v[\slot].isNil } { }
	{ t.backing[v[\slot]].notNil } { v[\playing] = v[\playing].not; self.instLevels(t.inst.columns[v[\ci]], self.instSend) }
	{ self.instMuteNow(v[\slot]) };
	self.lpRepaint };
// a stem variant's mute flips at once (not at the next bar as the stem tracks' mute, stemtrack.scd): its strip's gain;
// the stem plays on muted, so it comes back on the beat. A press still waiting for the bar is dropped (the pad shows
// the state as it is now). Echoed as a mute act (a take replays it at the next bar).
~ce.instMuteNow = { |self, slot| var t = self.track, m = t.mix;
	if(t.columns[slot].notNil) {
		m.pend.remove("mute " ++ slot);
		if(m.muted.includes(slot)) { m.muted.remove(slot) } { m.muted.add(slot) };
		self.uiSend('/ce/act', \mute, slot.asString);
		self.mixMsgs(t, slot).do { |e| self.server.sendMsg(*e[\msg]) };
		self.mixChanged } };
// every variant's pad: on bright, off dim, the adjusted one pulsing (rows 7-8: dark, no job yet); column 8 and the
// side buttons: the frame's (lpLeds8)
~ce.instLeds = { |self| var leds = (), a = self.instAdjusted, t = self.track;
	t.inst.columns.do { |c, ci| var colour = self.instColours[ci];
		c[\variants].do { |v, ri|
			leds[self.lpNote(ri + 1, ci + 1)] = [colour[self.instOn(v).binaryValue], if(a === v) { 2 } { 0 }] } };
	t[\frame][\lpLeds8] !? { |f| leds.putAll(f.(t[\frame], t)) };
	leds };

// The LC view (sc/ui/instrument.html, ~ce.uiState):
//   rows      foundation:<n> → [pattern now, pattern next] of the column's last-touched stem ("" for a pad voice)
//   names     knob CC → its name now (adjust mode, a held pad); "" = no job
//   labels    button 2 (CC 44 + n) → "adjust";  on: button 2 → true while the column's variant is in adjust mode
//   inst      last: the row (1-6) of each column's last-touched variant, 0 = none; adjust: [column, row] of the
//             variant in adjust mode (absent when none)
// The mutes and solos are the columns' (~ce.instMix: mix.muted / soloed "1:<n>", pending "mute 1:<n>" / "solo 1:<n>").
~ce.instUi = { |self| var rows = (), names = (), labels = (), on = (), t = self.track, a = self.instAdjusted, inst;
	t.inst.columns.do { |c| var n = c[\n], col = self.instStem(self.instLast(c));
		if(n <= 7) {
			rows[("foundation:" ++ n).asSymbol] = if(col.notNil and: { col[\pats].notNil }) {
				var l = col[\patLatch], p = col[\pats]; [p[l.now] !? { |x| x[\label] } ? "", p[l.pending] !? { |x| x[\label] } ? ""] } {
				["", ""] };
			(1..3).do { |k| names[self.instKnobCC(n, k)] = self.instKnobName(c, k) };
			labels[44 + n] = "adjust";
			on[44 + n] = a.notNil and: { a[\ci] == (n - 1) } } };
	inst = (last: t.inst.columns.collect { |c| self.instLast(c) !? { |v| c[\variants].indexOf(v) + 1 } ? 0 });
	a !? { inst[\adjust] = [a[\ci] + 1, t.inst.columns[a[\ci]][\variants].indexOf(a) + 1] };
	(rows: rows, names: names, labels: labels, on: on, inst: inst) };
~ce.instMix = { |self| var t = self.track, cols = t.inst.columns.select { |c| c[\muteL].notNil }, key = { |c| "1:" ++ c[\n] };
	(mix: (muted: cols.select { |c| c[\muteL].now == 1 }.collect(key),
		soloed: cols.select { |c| c[\soloL].now == 1 }.collect(key),
		pending: cols.select { |c| c[\muteL].now != c[\muteL].pending }.collect { |c| "mute " ++ key.(c) }
			++ cols.select { |c| c[\soloL].now != c[\soloL].pending }.collect { |c| "solo " ++ key.(c) }),
		pages: []) };
)
