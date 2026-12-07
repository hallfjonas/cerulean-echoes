// Knob pages and knob defaults of stem columns (docs/features/stems.md, Pages and Defaults).
// Page 1 is a stem's three controls (CC 13-36 / 61-84). Pages 2-3 hold knob groups from sc/stems/knob-groups.json,
// named by the stem's `pages` (none: page 2 = Strip). A page knob has the id '<slot> p<page> k<knob>' ('1:3 p2 k1');
// its value (0..1) lives in ~ce.pageVal. How it acts, by its template:
//   strip: thin | pan | echo   the column's mixer strip (state buses <stem>_sThin / _sPan / _sEcho): at once
//   param + op + range         every note of the column: scale (× the note's own value), add, set; from the next note
//   engine: hits | swing       every note of the column: hits plays fewer of them, swing makes the off 16ths later
// A knob starts at its default: the track's `defaults` (only for the stem the track file names), else the stem's
// (a control's `default`, a page's `defaults`), else the template's, else 0 (~ce.knobStart).
(
~ce.knobGroups = { |self| self[\knobGroupLib] ?? {
	var lib = self.readJSON(self.root +/+ "stems" +/+ "knob-groups.json"); self[\knobGroupLib] = lib; lib } };
~ce.stripState = (thin: \sThin, pan: \sPan, echo: \sEcho);
~ce.stripNeutral = (sThin: 0, sPan: 0.5, sEcho: 0);
~ce.kebab = { |self, text| text.asString.toLower.collect { |c| if(c.isAlphaNum) { c } { $- } }
	.split($-).reject(_.isEmpty).join("-") };

// The pages 2-3 of a stem: (group, label, about, hue, knobs: [(name, label, about, default, strip | engine | param …)])
~ce.stemPages = { |self, stem|
	var lib = self.knobGroups[\groups];
	(stem[\pages] ? ["strip"]).collect { |p|
		var name = (if(p.isString) { p } { p[\group] }).asSymbol, own = if(p.isString) { () } { p[\defaults] ? () };
		lib[name] !? { |g| (group: name, label: g[\label].asString, about: g[\about].asString, hue: g[\hue].asSymbol,
			knobs: g[\knobs].collect { |k| var kn = k[\name].asSymbol;
				(name: kn, label: k[\label].asString, about: k[\about].asString,
					default: self.numOf(own[kn] ? k[\default] ? 0), strip: k[\strip] !? (_.asSymbol),
					engine: k[\engine] !? (_.asSymbol), param: k[\param] !? (_.asSymbol), op: (k[\op] ? "set").asSymbol,
					lo: self.numOf(k[\range] !? { |r| r[0] } ? 0), hi: self.numOf(k[\range] !? { |r| r[1] } ? 1),
					exp: k[\curve] == "exp") }) } }.reject(_.isNil)
};
~ce.pageCount = { |self, col| 1 + (col !? { |c| c[\pages] } ? []).size };
~ce.pageKnob = { |self, col, page, n| col !? { |c| c[\pages] } !? { |ps| ps[page - 2] } !? { |g| g[\knobs][n - 1] } };
~ce.pageId = { |self, slot, page, n| "% p% k%".format(slot, page, n) };
~ce.pageIdParse = { |self, id| var m = id.asString.findRegexp("^([12]:[1-7]) p([23]) k([1-3])$");
	if(m.notEmpty) { [m[1][1].asSymbol, m[2][1].asInteger, m[3][1].asInteger] } };
~ce.pageMap = { |self, k, v|
	if(k[\exp] and: { k[\lo] > 0 }) { k[\lo] * ((k[\hi] / k[\lo]) ** v) } { k[\lo] + ((k[\hi] - k[\lo]) * v) } };
~ce.pageValue = { |self, slot, page, n|
	var id = self.pageId(slot, page, n);
	self.pageBase[id] ?? { self.pageVal[id] } ?? { self.pageKnob(self.track[\columns][slot], page, n) !? { |k| k[\default] } } ? 0 };

// Where a knob starts: (v, from: \track | \stem); page 1 knob n is the stem's control k<n>
~ce.knobStart = { |self, track, slot, page, n|
	var col = track[\columns][slot], own = track[\defaults] !? { |d| d[slot] }, k;
	if(col.notNil and: { col[\stem][\ref] != (track[\fileSlots] ? ())[slot] }) { own = nil };
	own = own ? ();
	if(page == 1) {
		var kk = [\k1, \k2, \k3][n - 1], c = col[\stem][\controls][kk];
		(own[kk] ?? { own[self.kebab(c[\label]).asSymbol] }) !? { |v| (v: self.numOf(v), from: \track) }
			?? { (v: self.numOf(c[\default] ? 0), from: \stem) } } {
		k = self.pageKnob(col, page, n);
		k !? { own[("p" ++ page ++ "." ++ k[\name]).asSymbol] !? { |v| (v: self.numOf(v), from: \track) }
			?? { (v: k[\default], from: \stem) } } }
};

// Load: every knob of every page at its start value; the strip states of every column
~ce.pagesLoad = { |self, track|
	self.pageVal = self[\pageVal] ? Dictionary.new;
	self.knobLayout = ();
	track.columns.keysValuesDo { |slot, col| self.pagesStart(track, slot, col, { |name, v| track.states[name] = v }) };
	self.stemSlots.do { |slot| track.columns[slot] !? { |col| (1..3).do { |n|
		track.ccStart[col[\ccs][[\k1, \k2, \k3][n - 1]]] = self.knobStart(track, slot, 1, n)[\v] } } } };
// the page 2-3 values and strip states of a column (at a load or a swap); state: { |name, v| } sets a state
~ce.pagesStart = { |self, track, slot, col, state|
	self.stripNeutral.keysValuesDo { |s, v| state.(col.stateName(s), v) };
	(2..self.pageCount(col)).do { |page| (1..3).do { |n| self.pageKnob(col, page, n) !? { |k|
		var v = self.knobStart(track, slot, page, n)[\v];
		self.pageVal[self.pageId(slot, page, n)] = v;
		k[\strip] !? { |s| state.(col.stateName(self.stripState[s]), v) } } } } };

// The knob layout of a column (the LC's FX & LFO page, lcxl3-surface.scd): which of its controls sits where. Place 0-2 is
// main knob 1-3 (page 1), place 3 × (page - 1) + n - 1 is knob n of page 2-3: the background. A control is named by its
// home place: \k1 \k2 \k3 (the stem's own controls, values on the column's CCs) or \p2k1 … (page knobs, values in
// pageVal). Moving a control moves no value. A load or a swap puts every control of the column home.
~ce.knobLayout = ();
~ce.knobHomes = { |self, col| [\k1, \k2, \k3] ++ (2..self.pageCount(col)).collect { |p|
	(1..3).collect { |n| "p%k%".format(p, n).asSymbol } }.flatten };
~ce.knobPlaces = { |self, slot| var col = self.track !? { |t| t[\columns] !? { |c| c[slot] } };
	col !? { self.knobLayout[slot] ?? { self.knobHomes(col) } } };
~ce.knobPlaceOf = { |self, page, n| (3 * (page - 1)) + n - 1 };
// the row (1-3) of a place: its main knob, or the knob it sits on in its page
~ce.knobRow = { |self, place| place % 3 + 1 };
// a control of a column by its home: (home, label, v, k: (label), and cc: its CC, or id, page, n: its page knob); nil
// for an empty page knob
~ce.knobControl = { |self, slot, home|
	var col = self.track[\columns][slot], s = home.asString;
	if(s[0] == $k) { var cc = col[\ccs][home], c = col[\stem][\controls][home], label = c !? { c[\label].asString } ? s;
		(home: home, label: label, cc: cc, v: self.baseOf(cc), page: 1, n: s[1].digit, k: (label: label)) } {
		var page = s[1].digit, n = s[3].digit, k = self.pageKnob(col, page, n);
		k !? { (home: home, label: k[\label], id: self.pageId(slot, page, n), page: page, n: n, k: k,
			v: self.pageValue(slot, page, n)) } } };
// the place of the column's control called `label` (its first, if two share the name), or nil
~ce.knobFind = { |self, slot, label| self.knobPlaces(slot) !? { |places|
	places.detectIndex { |home| (self.knobControl(slot, home) !? { |c| c[\label] }) == label } } };
// the controls a mode's columns have (Mode 1: 1:1-1:7), main knobs first, each name once; the FX & LFO page's buttons
~ce.knobNames = { |self, mode| var names = List[], cols = (1..7).collect { |c| "%:%".format(mode, c).asSymbol }
	.select { |slot| self.knobPlaces(slot).notNil };
	(0..cols.collect { |slot| self.knobPlaces(slot).size }.maxItem ? -1).do { |place| cols.do { |slot|
		var col = self.track[\columns][slot], home = self.knobHomes(col)[place];
		home !? { self.knobControl(slot, home) !? { |c| if(names.includesEqual(c[\label]).not) { names.add(c[\label]) } } } } };
	names.asArray };
// bring the control at a background place forward onto its row's main knob; the control there takes its place
~ce.knobForward = { |self, slot, place| var places = self.knobPlaces(slot).copy, row = self.knobRow(place) - 1, was;
	if(place >= 3) { was = places[row]; places[row] = places[place]; places[place] = was; self.knobLayout[slot] = places } };

// A page knob to a value (0..1) from anywhere (an LC, the web view, a script, a reset, a write binding): its strip
// state, the UI, every LC that shows it. v is the base value (bindings.scd). Returns false for an id the track does
// not have.
~ce.setPage = { |self, id, v, send|
	var p = self.pageIdParse(id), col = p !? { self.track[\columns] !? { |c| c[p[0]] } }, k = p !? { self.pageKnob(col, p[1], p[2]) };
	if(k.isNil) { false } {
		var eff;
		id = id.asString; v = v.clip(0, 1); eff = v;
		self.bindHand(id.asSymbol);
		if(self.pageBase[id].notNil) { self.pageBase[id] = v; eff = self.bindOn(id.asSymbol, v) };
		self.pageVal[id] = eff;
		k[\strip] !? { |s| self.setState(col.stateName(self.stripState[s]), eff, send) };
		self.uiSend('/ce/page', id, v);
		if(self.bindWriting != true) { self.uiSend('/ce/act', 'knob', id, v) };
		self[\surfPageOut] !? { self.surfPageOut(p[0], p[1], p[2], v) };
		true }
};
// Back to default: every knob of a slot's page at its start value at once (page 1: its CCs)
~ce.resetPage = { |self, slot, page, send|
	var col = self.track[\columns][slot.asSymbol];
	slot = slot.asSymbol;
	send = send ? { |m| self.server.sendMsg(*m) };
	col !? { var from = Set[], text;
		(1..3).do { |n| self.knobStart(self.track, slot, page, n) !? { |s| from.add(s[\from]);
			if(page == 1) { self.setCC(col[\ccs][[\k1, \k2, \k3][n - 1]], s[\v], send) } {
				self.setPage(self.pageId(slot, page, n), s[\v], send) } } };
		text = if(from.includes(\track)) { "track default" } { "default" };
		if(self.macroActing != true) { self.uiSend('/ce/act', 'reset', slot.asString, page) };
		self.status(slot, "page % to %".format(page, text));
		self.lcDaw.do { |st| st.surf !? { |sf| if(sf.target == slot) { self.surfTell(st, text) } } } } };

// The page knobs that act on notes (param, engine), applied to the notes of 16th k of a column; neutral ones skipped
~ce.pageInputs = ();
~ce.inputsOf = { |self, instr| self.pageInputs[instr] ?? {
	var desc = SynthDescLib.global[instr], e = (names: Set[], defaults: ());
	desc !? { desc.controls.do { |c| c.name !? { |nm| e.names.add(nm.asSymbol); e.defaults[nm.asSymbol] = c.defaultValue } } };
	self.pageInputs[instr] = e; e } };
~ce.pageNotes = { |self, col, notes, k|
	var acts = List[], slot = col[\slot];
	(col[\pages] ? []).do { |g, i| g[\knobs].do { |kn, j| if(kn[\strip].isNil) {
		var v = self.pageVal[self.pageId(slot, i + 2, j + 1)] ? kn[\default], m = self.pageMap(kn, v);
		var neutral = case
			{ kn[\engine] == \hits } { v >= 1 }
			{ kn[\engine].notNil } { m <= 0 }
			{ kn[\op] == \scale } { (m - 1).abs < 1e-4 }
			{ kn[\op] == \add } { m.abs < 1e-6 }
			{ false };
		if(neutral.not) { acts.add([kn, v, m]) } } } };
	if(acts.isEmpty) { notes } {
		notes.select { |n|
			var keep = true;
			if(n.isKindOf(Event) and: { n[\instrument].notNil }) {
				var in = self.inputsOf(n[\instrument]);
				acts.do { |a| var kn = a[0], m = a[2], p = kn[\param], base;
					case
					{ kn[\engine] == \hits } { keep = keep and: {
						self.rand((k + (n[\at] ? 0)) / 16 + (slot.asString.hash % 97 / 97)) < a[1] } }
					{ kn[\engine] == \swing } { if(k.odd and: { (n[\at] ? 0) < 0.5 }) { n[\at] = (n[\at] ? 0) + m } }
					{ in.names.includes(p) } {
						base = n[p] ?? { in.defaults[p] };
						if(base.isNumber or: { kn[\op] == \set }) { n[p] = switch(kn[\op],
							\scale, { base * m }, \add, { (base + m).clip(0, 0.95) }, { m }) } } } };
			keep } }
};
// /ce/load's numbers for slots (13 = '1:3') and page knobs (1321 = '1:3 p2 k1')
~ce.slotOfCode = { |self, n| "%:%".format(n div: 10, n % 10).asSymbol };
~ce.pageIdOfCode = { |self, n| self.pageId(self.slotOfCode(n div: 100), n div: 10 % 10, n % 10) };
// what a player did on the LC surface, from a script or the web view: knob id v, mute slot, solo slot, reset slot
// page, swap slot ref, bind json, release what (bindings.scd), macro json (name, length, intensity), unmacro name
// (macros.scd)
~ce.act = { |self, kind, args, send|
	send = send ? { |m| self.server.sendMsg(*m) };
	switch(kind.asSymbol,
		\knob, { self.setPage(args[0].asString, args[1].asFloat, send) },
		\mute, { self.mute(args[0].asSymbol) },
		\solo, { self.solo(args[0].asSymbol) },
		\reset, { self.resetPage(args[0].asSymbol, args[1].asInteger, send) },
		\swap, { self.menuSwap(args[0].asSymbol, args[1].asString) },
		\bind, { self.bindStart(args[0].asString) },
		\release, { self.bindRelease(args[0].asString) },
		\macro, { var x = self.jsonEvent(args[0].asString.parseJSON), m = self.macros !? { |ms| ms[x[\name].asSymbol] };
			// a Set macro arms on one act and confirms on the next, as the two presses on the LC
			if(m.notNil and: { m[\set].notNil }) { self.macroPress(x[\name]) } {
				self.macroStart(x[\name], x[\length], x[\intensity], false, nil, x[\every], x[\groups],
					(cue: x[\cue], fade: x[\fade])) } },
		\unmacro, { self.macroStop(args[0].asString) },
		\key, { self.kbdKey(args[0].asSymbol, args[1].asInteger) },
		\keybtn, { self.kbdButton(args[0].asInteger, args[1].asInteger, args[2].asInteger) },
		\keyknob, { self.kbdKnob(args[0].asInteger, args[1].asInteger, args[2].asInteger) },
		\control, { self.controlSet(args[0].asSymbol) },
		{ "unknown act %".format(kind).warn }) };
)
