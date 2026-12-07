// Pause, Stop and the state they keep. The player asks SC for the state when it pauses or stops (engine.scd); the same
// JSON is what a track's "start" holds (docs/features/stems.md, "Start state") and what a load applies before the first note:
//   { slots: { '1:4': ref, … },                  the stems on the slots now (swaps included)
//     start: { cc: { '5': v, … },                knobs and faders (the bases, not what a binding adds)
//              lk: { '21': v, … },               Launchkey knobs and the mod wheel
//              press: { '37': n, … },            buttons with a function (patterns, Chapter): pressed n times
//              page: { '1:3 p2 k1': v, … },      knobs of pages 2 and 3
//              mute: ['1:3', …], solo: [ … ],
//              macros: { config: { name: { lengthPos, intensity, everyPos } }, lfo: { rate, depth, shape },
//                        running: [ { name, length (bars or 'open'), intensity } ] },   what the macro buttons hold
//              bind: [ binding spec, … ] } }    the bindings running now (not the track's standing ones)
(
~ce.pressCount = ();
~ce.snapshot = { |self|
	var cc = (), lk = (), press = (), page = (), mix = self.track !? { |t| t[\mix] }, slots = (), t = self.track ? ();
	var macroConfig = (), running = [], bind = [];
	// a mute or solo pressed and waiting for its bar line counts as done
	var effective = { |kind, applied| var a = applied.asArray.collect(_.asString).asSet,
		p = (mix !? { mix[\pend] } ? Set[]).select { |k| k.beginsWith(kind) }.collect { |k| k.drop(kind.size + 1) }.asSet;
		a.difference(p).union(p.difference(a)).asArray.sort };
	var differs = { |v, start| (v - (start ? 0)).abs > 0.0005 };
	(0..127).do { |c| if(self.ccAlias[c].isNil and: { self.isKnobCC(c) or: { self.isFaderCC(c) } }) {
		var v = self.baseOf(c);
		if(differs.(v, (t[\ccStart] ? ())[c])) { cc[c.asSymbol] = v } } };
	([1] ++ (21..28)).do { |n| if(differs.(self.lkCC[n], (t[\lkStart] ? ())[n])) { lk[n.asSymbol] = self.lkCC[n] } };
	self.pressCount.keysValuesDo { |c, n| if((self.pressFns[c] ? []).notEmpty) { press[c.asSymbol] = n } };
	(self[\pageVal] ? ()).keysValuesDo { |id, v|
		var p = self.pageIdParse(id), start = p !? { self.knobStart(t, p[0], p[1], p[2]) };
		if(differs.(v, start !? { |k| k[\v] }) ) { page[id.asSymbol] = v } };
	(t[\slots] ? ()).keysValuesDo { |slot, ref| slots[slot.asSymbol] = ref };
	(self[\macroConfig] ? ()).keysValuesDo { |name, c|
		if({ self.macroConfigDefault(name).not }.try { false }) {
			macroConfig[name] = (lengthPos: c[\lengthPos], intensity: c[\intensity], everyPos: c[\everyPos]) } };
	(self[\macroRuns] ? []).do { |r| if(r.state != \armed and: { r.state != \done }) {
		running = running.add((name: r.name, length: if(r.endK.isNil) { "open" } { r.length }, intensity: r.intensity)) } };
	(self[\bindings] ? []).do { |b| if(b.state != \done and: { b[\macro].isNil } and: { b.standing != true }) {
		bind = bind.add(b.json.parseJSON) } };
	(slots: slots, start: (cc: cc, lk: lk, press: press, page: page,
		mute: mix !? { effective.("mute", mix[\muted]) } ? [],
		solo: mix !? { effective.("solo", mix[\soloed]) } ? [],
		macros: (config: macroConfig, lfo: self[\lfoConfig] ? (), running: running), bind: bind))
};

// A start state (a track's "start", or a snapshot's): set before the first note. Presses replay the buttons, so a
// pattern or chapter is where it was; mutes and solos are pressed (they take over at the first bar line).
~ce.applyStart = { |self, start, send|
	start[\cc] !? (_.keysValuesDo { |c, v| self.setCC(c.asString.asInteger, v.asFloat.clip(0, 1), send) });
	start[\lk] !? (_.keysValuesDo { |n, v| self.setLkCC(n.asString.asInteger, v.asFloat.clip(0, 1), send) });
	start[\press] !? (_.keysValuesDo { |c, n| n.asInteger.do { self.setCC(c.asString.asInteger, 1, send); self.setCC(c.asString.asInteger, 0, send) } });
	start[\page] !? (_.keysValuesDo { |id, v| self.setPage(id.asString, v.asFloat.clip(0, 1), send) });
	[\mute, \solo].do { |kind| start[kind] !? (_.do { |slot| self.mixPress(kind, slot.asString.asSymbol) }) };
	self.track !? { |t| self.mixApply(t) };
	start[\macros] !? { |m|
		m[\config] !? (_.keysValuesDo { |name, c|
			self.macroConfig[name.asSymbol] = (lengthPos: c[\lengthPos], intensity: c[\intensity], everyPos: c[\everyPos]) });
		m[\lfo] !? { |l| if(l[\rate].notNil) { self.lfoConfig = (rate: l[\rate], depth: l[\depth], shape: l[\shape]) } };
		m[\running] !? (_.do { |r| self.macroStart(r[\name].asSymbol, r[\length], r[\intensity], true) }) };
	start[\bind] !? (_.do { |spec| self.bindStart(spec, false) });
};
)
