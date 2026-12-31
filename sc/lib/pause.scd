// Pause, Stop and the state they keep. The player asks SC for the state when it pauses or stops (engine.scd); the same
// JSON is what a track's "start" holds (docs/features/stems.md, "Start state") and what a load applies before the first note:
//   { slots: { '1:4': ref, … },                  the stems on the slots now (swaps included)
//     start: { cc: { '5': v, … },                knobs and faders
//              lk: { '21': v, … },               Launchkey knobs and the mod wheel
//              lkPads: { '40': { '6': v } },     Launchkey texture settings by pad note and knob
//              parameters: { 'wind.pan': v },    named patch parameters
//              press: { '37': n, … },            buttons with a function (patterns, Chapter): pressed n times
//              steps: { '1:1': { selected, variants } }, the step mode's voices (stepmode.scd)
//              page: { '1:3 p2 k1': v, … },      knobs of pages 2 and 3
//              mute: ['1:3', …], solo: [ … ] } }
(
~ce.pressCount = ();
// Keep the editable texture patch. Velocity owns its level when the pad is cued in a set.
~ce.lkPadConfigKnobs = { |self|
	self.lkPadEditor !? { |specs|
		var velocity = self.track[\frame][\lkPadVelocity] !? { |p| p[\knob] };
		((1..8) ++ specs.collect { |s| s[\knob] }).asSet.difference(Set[velocity])
	} ? if((self.track ? ())[\performanceLayout] == true) { Set[2, 3, 4] } { Set[] }
};
~ce.snapshot = { |self|
	var cc = (), lk = (), lkPads = (), press = (), page = (), knobs = self.lkPadConfigKnobs, mix = self.track !? { |t| t[\mix] }, slots = (), t = self.track ? (), start;
	// a mute or solo pressed and waiting for its bar line counts as done
	var effective = { |kind, applied| var a = applied.asArray.collect(_.asString).asSet,
		p = (mix !? { mix[\pend] } ? Set[]).select { |k| k.beginsWith(kind) }.collect { |k| k.drop(kind.size + 1) }.asSet;
		a.difference(p).union(p.difference(a)).asArray.sort };
	var differs = { |v, start| (v - (start ? 0)).abs > 0.0005 };
	(0..127).do { |c| if(self.ccAlias[c].isNil and: { self.isKnobCC(c) or: { self.isFaderCC(c) } }) {
		var v = self.cc[c] ? 0;
		if((t[\performanceLayout] == true or: { self.stepOn } or: { self.shiftOn }) and: { c.inclusivelyBetween(13, 36) }) {
			var n = ((c - 13) % 8) + 1, k = (c - 13) div: 8;
			v = self.instPlayValues(t.inst.columns[n - 1])[k]
		};
		if(differs.(v, (t[\ccStart] ? ())[c])) { cc[c.asSymbol] = v } } };
	([1] ++ (21..28)).do { |n| if(differs.(self.lkCC[n], (t[\lkStart] ? ())[n])) { lk[n.asSymbol] = self.lkCC[n] } };
	if(knobs.notEmpty) { self.lkPadSet.keysValuesDo { |note, values|
		var frame = t[\frame], defaults = frame[\lkPadDefaults] !? { frame.lkPadDefaults(note) } ? (0 ! 8), pad = ();
		values.keysValuesDo { |k, v|
			if(knobs.includes(k) and: { differs.(v, defaults[k - 1]) }) { pad[k.asSymbol] = v } };
		if(pad.size > 0) { lkPads[note.asSymbol] = pad } } };
	self.pressCount.keysValuesDo { |c, n| if((self.pressFns[c] ? []).notEmpty) { press[c.asSymbol] = n } };
	(self[\pageVal] ? ()).keysValuesDo { |id, v|
		var p = self.pageIdParse(id), start = p !? { self.knobStart(t, p[0], p[1], p[2]) };
		if(differs.(v, start !? { |k| k[\v] }) ) { page[id.asSymbol] = v } };
	(t[\slots] ? ()).keysValuesDo { |slot, ref| slots[slot.asSymbol] = ref };
	start = (cc: cc, lk: lk, lkPads: lkPads, parameters: self.patchSnapshot, press: press, page: page,
		mute: mix !? { effective.("mute", mix[\muted]) } ? [], solo: mix !? { effective.("solo", mix[\soloed]) } ? []);
	if(t[\performanceLayout] == true) { start[\instrument] = self.instPerformanceSnapshot };
	self.stepState !? { start[\steps] = self.stepSnapshot };
	(slots: slots, start: start)
};

// A start state (a track's "start", or a snapshot's): set before the first note. Presses replay the buttons, so a
// pattern or chapter is where it was; mutes and solos are pressed (they take over at the first bar line).
~ce.applyStart = { |self, start, send|
	start[\cc] !? (_.keysValuesDo { |c, v| self.setCC(c.asString.asInteger, v.asFloat.clip(0, 1), send) });
	start[\lk] !? (_.keysValuesDo { |n, v| self.setLkCC(n.asString.asInteger, v.asFloat.clip(0, 1), send) });
	start[\lkPads] !? { |pads|
		var knobs = self.lkPadConfigKnobs;
		pads.keysValuesDo { |note, values| var n = note.asString.asInteger;
			if((36..51).includes(n)) { values.keysValuesDo { |knob, v| var k = knob.asString.asInteger;
				if(knobs.includes(k)) { self.setLkPadValue(n, k, v.asFloat.clip(0, 1), send) } } } }
	};
	start[\parameters] !? (_.keysValuesDo { |id, v| self.setPatchParam(id, v.asFloat, send) });
	start[\press] !? (_.keysValuesDo { |c, n| n.asInteger.do { self.setCC(c.asString.asInteger, 1, send); self.setCC(c.asString.asInteger, 0, send) } });
	start[\page] !? (_.keysValuesDo { |id, v| self.setPage(id.asString, v.asFloat.clip(0, 1), send) });
	[\mute, \solo].do { |kind| start[kind] !? (_.do { |slot| self.mixPress(kind, slot.asString.asSymbol) }) };
	start[\steps] !? { |steps| self.stepRestore(steps) };
	self.track !? { |t| self.mixApply(t) };
};
)
