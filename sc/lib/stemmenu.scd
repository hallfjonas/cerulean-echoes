// The stem menu (Browse, lcxl3-surface.scd): an armed column's replacements, on the LC's screen in three lines (path,
// item, meta). Offered: library stems of the mode's kind (Mode 1: kick, perc, hats, clap, sub, bass; Mode 2: the
// rest), in the slot's harmony (the same `meta.harmony` as the stem it replaces, or none), that can take over the slot
// while the track plays (~ce.swapProblem is nil; asked when an item is shown, an item that cannot is skipped). The
// items closest to the playing stem come first (role, energy, tags, genres, sample). The first item keeps the playing
// stem (confirm = no change); the second is the stem that played before the slot's last swap (undo). The tree is one setting, ~ce.menuTree, to try on the device:
//   \m1 role › sound › version   Track ▶ goes into an item, ◀ back up; Page ▲ ▼ step through a level
//   \m2 one ranked list          Page ▲ ▼ only
//   \m3 facets                   Track ◀ ▶ pick role, energy, genre, tag or the list; Page ▲ ▼ its value (any first)
// Confirm takes the item shown (at a level above a version: its first version) and swaps at the next bar
// (~ce.swapSlot); resting on an item for menuRest seconds loads its sounds, so the swap lands on the bar.
// The library is read from sc/stems once per session (the same fields as tools/stems/stem-index.mjs).
(
~ce.menuTree = \m1;
~ce.menuRest = 0.4;
~ce.stemLibrary = { |self| topEnvironment[\ceStemLibrary] ?? {
	var lib = (self.root +/+ "stems" +/+ "*" +/+ "*.stem").pathMatch.collect { |path|
		var stem = { self.readJSON(path) }.try { nil }, ref = path.drop(self.root.size + 7), name, m;
		stem !? { name = stem[\name].asString; m = name.findRegexp("^(.*)-([0-9]+)$");
			(ref: ref, name: name, about: stem[\about].asString, sample: stem[\sample][\name].asString,
				base: if(m.notEmpty) { m[1][1] } { name }, version: if(m.notEmpty) { m[2][1].asInteger } { 1 },
				role: stem[\meta][\role].asSymbol, energy: self.numOf(stem[\meta][\energy]).asInteger,
				tags: (stem[\meta][\tags] ? []).collect(_.asString), genres: (stem[\meta][\genres] ? []).collect(_.asString),
				harmony: (stem[\meta][\harmony] ? "none").asString, label: stem[\meta][\label] !? (_.asString)) } }
		.reject(_.isNil);
	topEnvironment[\ceStemLibrary] = lib; lib } };
// a stem as the screen names it: its label or sample and its version (congas727 v2)
~ce.menuShort = { |self, e| "% v%".format(e[\label] ?? { e[\sample] } ?? { e[\name] }, e[\version] ? 1) };
~ce.menuKind = { |self, role| if(self.lowRoles.includes(role)) { 1 } { 2 } };
~ce.menuScore = { |self, a, b|
	(if(a.role == b.role) { 100 } { 0 }) - (10 * (a.energy - b.energy).abs) + (5 * a.tags.count { |t| b.tags.includes(t) })
		+ (3 * a.genres.count { |g| b.genres.includes(g) }) + (if(a.sample == b.sample) { 2 } { 0 }) };
// the menu of a slot on an LC in mode m
~ce.menuOpen = { |self, slot, m|
	var t = self.track, col = t[\columns][slot], lib = self.stemLibrary, now, cands, undo, menu;
	now = lib.detect { |e| e.ref == col[\stem][\ref] } ?? { (name: col[\stem][\name].asString, role: col[\stem][\meta][\role].asSymbol,
		energy: self.numOf(col[\stem][\meta][\energy] ? 3).asInteger, tags: [], genres: [], sample: "",
		harmony: (col[\stem][\meta][\harmony] ? "none").asString) };
	cands = lib.select { |e| (e.ref != col[\stem][\ref]) and: { self.menuKind(e.role) == (slot.asString[0].digit) }
		and: { (e.harmony == now.harmony) or: { e.harmony == "none" } } };
	cands = cands.sort { |a, b| var sa = self.menuScore(a, now), sb = self.menuScore(b, now);
		if(sa == sb) { a.ref < b.ref } { sa > sb } };
	undo = t[\undo][slot] !? { |ref| (ref: ref, undo: true, name: lib.detect { |e| e.ref == ref } !? { |e| self.menuShort(e) } ? ref) };
	menu = (slot: slot, tree: self.menuTree, cands: cands, undo: undo, level: 0, index: [0, 0, 0], facet: (),
		ok: (), now: now);
	self.menuFix(menu, 1);
	menu };
// the items of the menu's current level: (text, ref | group of versions)
~ce.menuItems = { |self, menu|
	var c = menu.cands, undo = [(text: "keep " ++ self.menuShort(menu.now), refs: [], keep: true)]
		++ (menu.undo !? { |u| [(text: "back to " ++ u.name, refs: [u.ref], undo: true)] } ? []);
	var group = { |list, key| var keys = List[]; list.do { |e| if(keys.includes(e[key]).not) { keys.add(e[key]) } };
		keys.collect { |k| list.select { |e| e[key] == k } } };
	var versions = { |list| list.collect { |e| (text: "v% %".format(e.version, e.about), refs: [e.ref], e: e) } };
	switch(menu.tree,
		\m2, { undo ++ versions.(c) },
		\m3, { if(menu.level < 4) { self.menuFacetValues(menu, menu.level).collect { |v|
			(text: v !? { |x| x.asString } ? "any", value: v) } } { undo ++ versions.(self.menuFacetList(menu)) } },
		{ case
			{ menu.level == 0 } { undo ++ group.(c, \role).collect { |g| (text: g[0].role.asString, refs: g.collect(_.ref)) } }
			{ menu.level == 1 } { group.(self.menuRoleList(menu), \base).collect { |g|
				(text: g[0].label ?? { g[0].sample }, refs: g.collect(_.ref)) } }
			{ versions.(self.menuSoundList(menu)) } })
};
~ce.menuRoleList = { |self, menu| var item = self.menuItemsAt(menu, 0);
	menu.cands.select { |e| item.refs.includes(e.ref) } };
~ce.menuSoundList = { |self, menu| var item = self.menuItemsAt(menu, 1);
	menu.cands.select { |e| item.refs.includes(e.ref) } };
~ce.menuItemsAt = { |self, menu, level| var was = menu.level, items, i;
	menu.level = level; items = self.menuItems(menu); menu.level = was;
	i = menu.index[level].clip(0, (items.size - 1).max(0)); items[i] ? (refs: []) };
~ce.menuFacets = [\role, \energy, \genre, \tag];
~ce.menuFacetValues = { |self, menu, f|
	var key = self.menuFacets[f], vals = List[];
	menu.cands.do { |e| (switch(key, \role, { [e.role] }, \energy, { [e.energy] }, \genre, { e.genres }, { e.tags }))
		.do { |v| if(vals.includes(v).not) { vals.add(v) } } };
	[nil] ++ vals.asArray };
~ce.menuFacetList = { |self, menu| menu.cands.select { |e| self.menuFacets.every { |key|
	var v = menu.facet[key];
	v.isNil or: { switch(key, \role, { e.role == v }, \energy, { e.energy == v }, \genre, { e.genres.includes(v) },
		{ e.tags.includes(v) }) } } } };
~ce.menuCurrent = { |self, menu|
	if(menu.tree == \m3 and: { menu.level < 4 }) {
		var v = menu.facet[self.menuFacets[menu.level]], list = self.menuFacetList(menu);
		(text: "% (%)".format(v ? "any", list.size), refs: list.collect(_.ref)) } {
		var items = self.menuItems(menu); items[menu.index[menu.level.min(2)].clip(0, (items.size - 1).max(0))] } };
// can a stem take over the slot now? (cached per menu)
~ce.menuFits = { |self, menu, ref| menu.ok[ref.asSymbol] ?? {
	var ok = ({ self.swapProblem(menu.slot, ref).isNil }.try { false }) == true; menu.ok[ref.asSymbol] = ok; ok } };
// the item shown moves past items whose stems cannot take over (dir: the way it was moving)
~ce.menuFix = { |self, menu, dir|
	var items = self.menuItems(menu), n = items.size, i = menu.index[menu.level.min(2)], tries = 0;
	var fine = { |it| it.isNil or: { it[\keep] == true } or: { (menu.tree == \m3) and: { menu.level < 4 } }
		or: { it[\refs].any { |r| self.menuFits(menu, r) } } };
	if(n > 0) { while { fine.(items[i.clip(0, n - 1)]).not and: { tries < n } } { i = (i + dir) % n; tries = tries + 1 } };
	menu.index[menu.level.min(2)] = if(n > 0) { i.clip(0, n - 1) } { 0 };
	self.menuRested(menu) };
~ce.menuMove = { |self, menu, dir|
	var items = self.menuItems(menu), n = items.size.max(1), l = menu.level.min(2);
	if(menu.tree == \m3 and: { menu.level < 4 }) {
		var vals = self.menuFacetValues(menu, menu.level), key = self.menuFacets[menu.level];
		var i = (vals.indexOf(menu.facet[key]) ? 0) + dir;
		menu.facet[key] = vals.wrapAt(i) } {
		menu.index[l] = (menu.index[l] + dir) % n;
		self.menuFix(menu, dir) } };
~ce.menuLevel = { |self, menu, dir|
	var top = switch(menu.tree, \m2, { 0 }, \m3, { 4 }, { 2 }), into = (menu.level + dir).clip(0, top);
	if(into != menu.level) {
		if(dir > 0 and: { menu.tree == \m1 }) { var cur = self.menuCurrent(menu);
			if(cur.notNil and: { cur[\undo] != true } and: { cur[\keep] != true }) { menu.level = into; menu.index[into] = 0; self.menuFix(menu, 1) } } {
			menu.level = into; if(menu.tree == \m3 and: { into == 4 }) { menu.index[2] = 0; self.menuFix(menu, 1) } } } };
// the stem the menu would swap in now
~ce.menuChoice = { |self, menu| self.menuCurrent(menu) !? { |it| it[\refs] !? { |refs| refs.detect { |r| self.menuFits(menu, r) } } } };
~ce.menuLines = { |self, menu|
	var cur = self.menuCurrent(menu), e = self.menuChoice(menu) !? { |r| menu.cands.detect { |c| c.ref == r } };
	var path = switch(menu.tree,
		\m2, { "swap " ++ menu.slot },
		\m3, { if(menu.level < 4) { self.menuFacets[menu.level].asString } {
			self.menuFacets.collect { |k| menu.facet[k] }.reject(_.isNil).collect(_.asString).join(" ") ?? { "all" } } },
		{ ([menu.slot.asString] ++ menu.level.collect { |l| self.menuItemsAt(menu, l)[\text] }).join(" > ") });
	[path.asString.keep(18), if(cur.isNil) { "nothing fits" } { cur[\text].asString },
		if(e.isNil) { if(cur.notNil and: { cur[\keep] == true }) { "no change" } { "" } } {
			"e% % v%".format(e.energy, e.harmony, e.version) }] };
// resting on an item loads its sounds (live only), so the swap lands on the bar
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
