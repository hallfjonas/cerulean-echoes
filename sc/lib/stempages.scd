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
~ce.stripState = (thin: \sThin, pan: \sPan, echo: \sEcho, room: \room);
// a page's strip value as its state bus takes it (room: as a stem's own Reverb knob, stems.scd knobValues)
~ce.stripValue = { |self, strip, v| if(strip == \room) { 0.9 * v } { v } };
// the reverb of a stem whose page has it, nil without
~ce.pageRoom = { |self, col| var at; (col[\pages] ? []).do { |g, i| g[\knobs].do { |k, j|
	if(k[\strip] == \room) { at = self.stripValue(\room, (self[\pageVal] ? ())[self.pageId(col[\slot], i + 2, j + 1)] ? k[\default]) } } }; at };
// The stem that has pages on a slot. pagesAll (an instrument with a Shift layer, shiftlayer.scd): backing and fx stems too
~ce.pageCol = { |self, slot, track| var t = track ? self.track;
	(t[\columns] ? ())[slot] ?? { if(self.pagesAll == true) { (t[\backing] ? ())[slot] } } };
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
~ce.pageIdParse = { |self, id| var m = id.asString.findRegexp(
	if(self.pagesAll == true) { "^([12]:[1-7]|[bf]:[1-8]) p([23]) k([1-3])$" } { "^([12]:[1-7]) p([23]) k([1-3])$" });
	if(m.notEmpty) { [m[1][1].asSymbol, m[2][1].asInteger, m[3][1].asInteger] } };
~ce.pageMap = { |self, k, v|
	if(k[\exp] and: { k[\lo] > 0 }) { k[\lo] * ((k[\hi] / k[\lo]) ** v) } { k[\lo] + ((k[\hi] - k[\lo]) * v) } };
~ce.pageValue = { |self, slot, page, n|
	var id = self.pageId(slot, page, n);
	self.pageVal[id] ?? { self.pageKnob(self.pageCol(slot), page, n) !? { |k| k[\default] } } ? 0 };

// Where a knob starts: (v, from: \track | \stem); page 1 knob n is the stem's control k<n>
~ce.knobStart = { |self, track, slot, page, n|
	var col = self.pageCol(slot, track), own = track[\defaults] !? { |d| d[slot] }, k;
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
	track.columns.keysValuesDo { |slot, col| self.pagesStart(track, slot, col, { |name, v| track.states[name] = v }) };
	if(self.pagesAll == true) { track.backing.keysValuesDo { |slot, col|
		self.pagesStart(track, slot, col, { |name, v| track.states[name] = v }) } };
	self.stemSlots.do { |slot| track.columns[slot] !? { |col| (1..3).do { |n|
		track.ccStart[col[\ccs][[\k1, \k2, \k3][n - 1]]] = self.knobStart(track, slot, 1, n)[\v] } } } };
// the page 2-3 values and strip states of a column (at a load or a swap); state: { |name, v| } sets a state
~ce.pagesStart = { |self, track, slot, col, state|
	self.stripNeutral.keysValuesDo { |s, v| state.(col.stateName(s), v) };
	(2..self.pageCount(col)).do { |page| (1..3).do { |n| self.pageKnob(col, page, n) !? { |k|
		var v = self.knobStart(track, slot, page, n)[\v];
		self.pageVal[self.pageId(slot, page, n)] = v;
		k[\strip] !? { |s| state.(col.stateName(self.stripState[s]), self.stripValue(s, v)) } } } } };

// A page knob to a value (0..1) from anywhere (an LC, the web view, a script, a reset): its strip state, the UI, every
// LC that shows it. Returns false for an id the track does not have.
~ce.setPage = { |self, id, v, send|
	var p = self.pageIdParse(id), col = p !? { self.pageCol(p[0]) }, k = p !? { self.pageKnob(col, p[1], p[2]) };
	if(k.isNil) { false } {
		id = id.asString; v = v.clip(0, 1);
		self.pageVal[id] = v;
		k[\strip] !? { |s| self.setState(col.stateName(self.stripState[s]), self.stripValue(s, v), send) };
		self.uiSend('/ce/page', id, v);
		self.uiSend('/ce/act', 'knob', id, v);
		self[\surfPageOut] !? { if(self.track[\columns][p[0]].notNil) { self.surfPageOut(p[0], p[1], p[2], v) } };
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
		self.uiSend('/ce/act', 'reset', slot.asString, page);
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
// page, swap slot ref
~ce.act = { |self, kind, args, send|
	send = send ? { |m| self.server.sendMsg(*m) };
	switch(kind.asSymbol,
		\knob, { self.setPage(args[0].asString, args[1].asFloat, send) },
		\mute, { self.mute(args[0].asSymbol) },
		\solo, { self.solo(args[0].asSymbol) },
		\reset, { self.resetPage(args[0].asSymbol, args[1].asInteger, send) },
		\swap, { self.menuSwap(args[0].asSymbol, args[1].asString) },
		\key, { self.kbdKey(args[0].asSymbol, args[1].asInteger) },
		\keybtn, { self.kbdButton(args[0].asInteger, args[1].asInteger, args[2].asInteger) },
		\lktarget, { self.lkTargetToggle(args[0].asInteger) },
		\param, { self.setPatchParam(args[0], args[1].asFloat, send) },
		\lforoute, { self.bankSetRoute(args[0].asInteger, args[1].asInteger, args[2], args[3],
			(args[4].asFloat * 2) - 1, args[5].asInteger > 0, send) },
		\lkpad, { self.lkPadEdit(args[0].asInteger, args[1].asInteger, args[2].asFloat, send) },
		\control, { },   // engine.scd ce_host_control takes it, also while nothing plays
		{ "unknown act %".format(kind).warn }) };
)
