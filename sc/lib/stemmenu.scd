// The stem menu (Browse, lcxl3-surface.scd): an armed column's replacements in three rows on the LC's screen,
// Category (the role), Stem, Version; the armed column's knobs 1-3 scroll them (each knob's travel is split into one
// zone per item, and the knob is sent to its item's zone), Track ◀ ▶ step the category, Page ▲ ▼ the stem. The menu
// opens on the playing stem, so a confirm without a turn changes nothing; the category "back" (first, after a swap)
// holds the stem that played before the slot's last swap (undo).
// Offered: library stems of the mode's kind (Mode 1: kick, perc, hats, clap, sub, bass; Mode 2: the rest), in the
// slot's harmony (the same `meta.harmony` as the playing stem, or none); the categories and stems closest to the
// playing stem first (role, energy, tags, genres, sample). Only stems that can take over the slot while the track
// plays (no ~ce.swapProblem) and that the track's frame can play (not in ~ce.stemMisfits) are offered; the others would
// need a reload or be silent.
// Confirm swaps at the next bar (~ce.swapSlot); resting on a version for menuRest seconds loads its sounds, so the
// swap lands on the bar. The library is read from sc/stems once per session (the fields of tools/stems/stem-index.mjs).
(
~ce.menuRest = 0.4;
~ce.stemLibrary = { |self| topEnvironment[\ceStemLibrary] ?? {
	var lib = (self.root +/+ "stems" +/+ "*" +/+ "*.stem").pathMatch.collect { |path|
		var stem = { self.readJSON(path) }.try { nil }, ref = path.drop(self.root.size + 7), name, m;
		stem !? { name = stem[\name].asString; m = name.findRegexp("^(.*)-([0-9]+)$");
			(ref: ref, name: name, about: stem[\about].asString, sample: stem[\sample][\name].asString,
				base: if(m.notEmpty) { m[1][1] } { name }, version: if(m.notEmpty) { m[2][1].asInteger } { 1 },
				role: stem[\meta][\role].asSymbol, energy: self.numOf(stem[\meta][\energy]).asInteger,
				tags: (stem[\meta][\tags] ? []).collect(_.asString), genres: (stem[\meta][\genres] ? []).collect(_.asString),
				harmony: (stem[\meta][\harmony] ? "none").asString, label: stem[\meta][\label] !? (_.asString),
				k3: stem[\controls][\k3][\label].asString.toLower) } }
		.reject(_.isNil);
	topEnvironment[\ceStemLibrary] = lib; lib } };
// the stems that fail in this track's frame (it has no function they call, they would be silent): the known failures
// that npm test checks (tools/sc-test/stem-frames-known.json, by track folder); {} for a track not listed
~ce.stemMisfits = { |self| var id = self.track !? { |t| t[\frameFile] } !? { |f| f.dirname.basename }, all;
	all = topEnvironment[\ceStemMisfits] ?? {
		var read = { self.readJSON(self.root.dirname +/+ "tools" +/+ "sc-test" +/+ "stem-frames-known.json") }.try { () };
		topEnvironment[\ceStemMisfits] = read; read };
	(id !? { |i| all[i.asSymbol] } ? ()) };
~ce.menuKind = { |self, role| if(self.lowRoles.includes(role)) { 1 } { 2 } };
~ce.menuScore = { |self, a, b|
	(if(a.role == b.role) { 100 } { 0 }) - (10 * (a.energy - b.energy).abs) + (5 * a.tags.count { |t| b.tags.includes(t) })
		+ (3 * a.genres.count { |g| b.genres.includes(g) }) + (if(a.sample == b.sample) { 2 } { 0 }) };
// a stem as the screen names it: its label or sample and its knob 3 (sdSynthMod punch)
~ce.menuStemName = { |self, e| "% %".format(e[\label] ?? { e[\sample] }, e[\k3] ? "") };
// the menu of a slot: categories (roles, "back" first after a swap) and the playing stem's place in them
~ce.menuOpen = { |self, slot, m|
	var t = self.track, col = t[\columns][slot], lib = self.stemLibrary, now, cands, roles, undo, menu, best, misfits;
	now = lib.detect { |e| e.ref == col[\stem][\ref] } ?? { (ref: col[\stem][\ref], name: col[\stem][\name].asString,
		role: col[\stem][\meta][\role].asSymbol, energy: self.numOf(col[\stem][\meta][\energy] ? 3).asInteger, tags: [],
		genres: [], sample: col[\stem][\sample][\name].asString, base: col[\stem][\name].asString, version: 1,
		harmony: (col[\stem][\meta][\harmony] ? "none").asString, k3: "") };
	cands = lib.select { |e| (self.menuKind(e.role) == slot.asString[0].digit)
		and: { (e.harmony == now.harmony) or: { e.harmony == "none" } } };
	if(cands.any { |e| e.ref == now.ref }.not) { cands = cands.add(now) };
	misfits = self.stemMisfits;
	cands = cands.select { |e| e.ref == now.ref or: { misfits[e.ref.asSymbol].isNil and: {
		({ self.swapProblem(slot, e.ref).isNil }.try { false }) == true } } };
	best = { |role| cands.select { |e| e.role == role }.collect { |e| self.menuScore(e, now) }.maxItem ? -inf };
	roles = cands.collect(_.role).asSet.asArray.sort { |a, b| var sa = best.(a), sb = best.(b);
		if(sa == sb) { a < b } { sa > sb } };
	undo = t[\undo][slot] !? { |ref| lib.detect { |e| e.ref == ref } ?? { (ref: ref, name: ref.basename, sample: ref.basename,
		base: ref.basename, version: 1, role: \back, k3: "") } };
	menu = (slot: slot, now: now, cands: cands, cats: (if(undo.notNil) { [\back] } { [] }) ++ roles, undo: undo,
		sel: [0, 0, 0], ok: (), groups: ());
	self.menuGo(menu, now);
	menu };
// the stems (groups of versions) of the current category, closest first; "back": the undo stem
~ce.menuStems = { |self, menu|
	var cat = menu.cats[menu.sel[0]];
	menu.groups[cat] ?? { var list, keys = List[], groups;
		if(cat == \back) { groups = [[menu.undo]] } {
			list = menu.cands.select { |e| e.role == cat }.collect { |e| (e: e, score: self.menuScore(e, menu.now)) }
				.sort { |a, b| if(a.score == b.score) { a.e.ref < b.e.ref } { a.score > b.score } }.collect(_.e);
			list.do { |e| if(keys.includes(e.base).not) { keys.add(e.base) } };
			groups = keys.collect { |k| list.select { |e| e.base == k }.sort { |a, b| a.version < b.version } } };
		menu.groups[cat] = groups; groups } };
~ce.menuVersions = { |self, menu| self.menuStems(menu)[menu.sel[1]] ? [] };
~ce.menuCurrent = { |self, menu| self.menuVersions(menu)[menu.sel[2]] };
// the rows' sizes: categories, stems, versions
~ce.menuSizes = { |self, menu| [menu.cats.size, self.menuStems(menu).size, self.menuVersions(menu).size] };
// show a stem: its category, stem and version
~ce.menuGo = { |self, menu, e|
	var cat = menu.cats.indexOf(e.role) ? 0, stems, s;
	menu.sel = [cat, 0, 0];
	stems = self.menuStems(menu);
	s = stems.detectIndex { |g| g.any { |v| v.ref == e.ref } } ? 0;
	menu.sel = [cat, s, (stems[s] ? []).detectIndex { |v| v.ref == e.ref } ? 0];
	self.menuRested(menu) };
// a row (0 category, 1 stem, 2 version) to item i; a new category or stem starts at its first item
~ce.menuSet = { |self, menu, row, i|
	var n = self.menuSizes(menu)[row], changed = false;
	if(n > 0) { i = i.clip(0, n - 1);
		if(menu.sel[row] != i) { menu.sel[row] = i; (2 - row).do { |r| menu.sel[row + 1 + r] = 0 }; self.menuRested(menu); changed = true } };
	changed };
~ce.menuStep = { |self, menu, row, dir| var n = self.menuSizes(menu)[row];
	if(n > 0) { self.menuSet(menu, row, (menu.sel[row] + dir) % n) } { false } };
// a knob (0-127) of row `row` picks the item of its zone (zones menuSense times narrower than the knob's range / n: the
// last item from 1 / menuSense of the way on); the knob position that shows the current item
~ce.menuKnob = { |self, menu, row, b| var n = self.menuSizes(menu)[row];
	if(n > 0) { self.menuSet(menu, row, (b / 128 * n * self.menuSense).floor.asInteger.clip(0, n - 1)) } { false } };
~ce.menuKnobValue = { |self, menu, row| var n = self.menuSizes(menu)[row].max(1); ((menu.sel[row] + 0.5) / n / self.menuSense).clip(0, 1) };
// can a stem take over the slot now? (cached per menu)
~ce.menuFits = { |self, menu, ref| menu.ok[ref.asSymbol] ?? {
	var ok = ({ self.swapProblem(menu.slot, ref).isNil }.try { false }) == true; menu.ok[ref.asSymbol] = ok; ok } };
// the stem a confirm swaps in: nil for the playing stem
~ce.menuChoice = { |self, menu| self.menuCurrent(menu) !? { |e|
	if(e.ref != menu.now.ref) { e.ref } } };
~ce.menuLines = { |self, menu|
	var e = self.menuCurrent(menu), cat = menu.cats[menu.sel[0]], sizes = self.menuSizes(menu);
	var pos = { |row| if(sizes[row] > 1) { " %/%".format(menu.sel[row] + 1, sizes[row]) } { "" } };
	[cat.asString ++ pos.(0), (if(e.isNil) { "-" } { self.menuStemName(e) }).keep(18 - pos.(1).size) ++ pos.(1),
		case { e.isNil } { "" } { e.ref == menu.now.ref } { "v% now".format(e.version) }
						{ "v% e%".format(e.version, e.energy) ++ pos.(2) }] };
// resting on a version loads its sounds (live only), so the swap lands on the bar
~ce.menuRested = { |self, menu|
	var ref = self.menuChoice(menu), at = Main.elapsedTime;
	menu.restAt = at;
	if(ref.notNil and: { self.server.isKindOf(Server) }) {
		SystemClock.sched(self.menuRest, { if(menu.restAt == at) { self.menuPreload(menu.slot, ref) }; nil }) } };
~ce.menuPreload = { |self, slot, ref|
	fork { { var col = self.stemColumn(self.loadStem(ref), slot, self.track), known = self.serverSounds;
		var fresh = col[\sounds].reject { |s| known.includes(s) }.asSet.asArray;
		if(fresh.notEmpty) { self.sendInit(self.soundMsgs(fresh)); known.addAll(fresh) } }.try { |e|
		"stem menu: preload of % failed: %".format(ref, e.errorString).warn } } };
// confirm: the swap waits for the next bar
~ce.menuSwap = { |self, slot, ref|
	var why = self.swapProblem(slot, ref);
	if(why.notNil) { self.status(slot, why) } {
		self.swapSlot(slot, ref);
		self.uiSend('/ce/act', 'swap', slot.asString, ref.asString);
		self.status(slot ++ " (next bar)", ref.asString.basename) } };
)
