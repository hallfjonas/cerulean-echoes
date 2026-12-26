// Pattern suggestions for the sequenced sounds of an instrument with a pattern bank (021; seqbank.scd). The instrument
// file asks for them with "suggest": { "energy": 5, "sounds": ["1:6", …] }: the energy to steer towards (0..10) and the
// slots it counts (the tops); every other sequenced sound stays about as busy as it is. Top button 7 (Suggest) makes four
// patterns for the targeted sound, best first. They sit behind
// the bank's 16 places (places 16-23, two sets of four), so stepping through the stored patterns never meets them and nothing is written
// to the file until the store button (Record Arm) stores one.
// As every pattern on show, a suggestion plays only once it is sent (Send A / Send B).
// A pattern here is its bar as heard: 16 entries, each a hit row of performseq.scd or nil.
(
~ce.suggestCount = 4;
~ce.suggestCandidates = 50;
~ce.suggestStep = 1.5;        // how far one suggestion may move the energy
~ce.suggestFull = 24;         // sum of the velocities in one bar that counts as full

// how busy a list of patterns is together, 0..10: 70 % how many hits and how hard, 30 % how many of the 16 steps are
// used. Faders and knobs do not count.
~ce.suggestEnergy = { |self, bars|
	var sum = 0, used = Set[];
	bars.do { |bar| bar.do { |row, step| row !? { sum = sum + row[3]; used.add(step) } } };
	(7 * (sum / self.suggestFull).min(1)) + (3 * used.size / 16)
};
// a rendered bar (performSeqRender) as a pattern: the first hit of each step
~ce.suggestBar = { |self, phrase| phrase.collect { |hits, step| hits[0] !? { |h|
	[step, 0, h[\degree] ? 0, h[\vel], h[\hold], h[\at]] ++ if(h[\decay].notNil) { [h[\shaker] ? 0, h[\decay]] } { [] } } } };
~ce.suggestRows = { |self, bar| bar.reject(_.isNil) };
// 0 = the same bar, 1 = nothing in common
~ce.suggestDistance = { |self, a, b|
	var apart = 0, all = 0;
	16.do { |i| var x = a[i] !? { |r| r[3] } ? 0, y = b[i] !? { |r| r[3] } ? 0;
		apart = apart + (x - y).abs; all = all + max(x, y) };
	if(all > 0) { apart / all } { 0 }
};
// how much of a bar falls on the strong hits of the other sounds, 0..1
~ce.suggestDoubling = { |self, bar, others|
	var on = 0, sum = 0;
	bar.do { |row, step| row !? { sum = sum + row[3];
		if(others.any { |o| o[step].notNil and: { o[step][3] >= 0.6 } }) { on = on + row[3] } } };
	if(sum > 0) { on / sum } { 0 }
};
// a hit moved or copied to a step: it takes the timing of the pattern's hits on the same side of the swing
~ce.suggestPut = { |self, bar, row, step, vel|
	var like = bar.detect { |r| r.notNil and: { r[0] % 2 == (step % 2) } };
	bar[step] = row.copy.put(0, step).put(3, vel ? row[3]).put(5, like !? { |r| r[5] } ? 0)
};
// one small change: add, drop or move a hit, change an accent, or borrow half a bar from another pattern
~ce.suggestChange = { |self, bar, parents|
	var out = bar.copy, used = (0..15).select { |i| bar[i].notNil }, free = (0..15).select { |i| bar[i].isNil };
	var from = used.choose, half;
	switch([\add, \drop, \move, \accent, \borrow].choose,
		\add, { if(from.notNil and: { free.notEmpty }) {
			self.suggestPut(out, bar[from], free.choose, (bar[from][3] * rrand(0.5, 0.9)).clip(0.2, 0.9)) } },
		// the quieter of two goes; two hits always stay
		\drop, { if(used.size > 2) { out[[from, used.choose].minItem { |i| bar[i][3] }] = nil } },
		\move, { if(from.notNil) { var to = (from + [1, -1].choose) % 16;
			if(bar[to].isNil) { out[from] = nil; self.suggestPut(out, bar[from], to) } } },
		\accent, { if(from.notNil) { out[from] = bar[from].copy.put(3, (bar[from][3] * [0.6, 1.5].choose).clip(0.2, 0.9)) } },
		\borrow, { half = [0, 8].choose; parents.choose !? { |p| 8.do { |i| out[half + i] = p[half + i] } } });
	out
};
// Up to `count` new bars for one sound, best first. now: its bar; parents: its other patterns; others: the bars of the
// sounds that play beside it; energy: the target. A bar scores by how close it brings the energy (at most suggestStep per
// suggestion; nil: as it is), how little it doubles the others' accents, and how much it differs from what plays now.
// keep: steps that stay as they are now, every other hit is a soft one (the kick's four). avoid: steps that stay empty.
~ce.suggestMake = { |self, now, parents, others, energy, count, keep, avoid|
	var current = self.suggestEnergy([now] ++ others);
	// a pattern keeps a few hits and one clear accent, however low the energy
	var least = now.count(_.notNil).min(3).max(2), loud = (now.reject(_.isNil).collect { |r| r[3] }.maxItem ? 0.5).min(0.5);
	var want = current + ((energy ? current) - current).clip2(self.suggestStep), pool = [now] ++ parents, scored, picked = List[];
	scored = self.suggestCandidates.collect {
		var bar = if(0.5.coin) { now } { pool.choose };
		rrand(1, 4).do { bar = self.suggestChange(bar, pool) };
		if(keep.notNil) { bar = bar.collect { |r, i| if(keep.includes(i)) { now[i] } { r !? { r.copy.put(3, r[3].min(0.6)) } } } };
		if(avoid.notNil) { bar = bar.collect { |r, i| if(avoid.includes(i)) { nil } { r } } };
		(bar: bar, score: ((self.suggestEnergy([bar] ++ others) - want).abs / self.suggestStep)
			+ (0.5 * self.suggestDoubling(bar, others))
			+ (2 * (0.3 - self.suggestDistance(bar, now)).max(0)))
	}.select { |c| c[\bar].count(_.notNil) >= least and: { c[\bar].any { |r| r.notNil and: { r[3] >= loud } } } and: { self.suggestDistance(c[\bar], now) > 0 } }
		.sort { |a, b| a[\score] <= b[\score] };
	// the four differ from each other; if too few do, closer ones fill up
	[0.25, 0.1, 0.001].do { |apart| scored.do { |c|
		if(picked.size < count and: { picked.every { |p| self.suggestDistance(p[\bar], c[\bar]) >= apart } }) { picked.add(c) } } };
	picked.asArray.sort { |a, b| a[\score] <= b[\score] }.collect { |c| c[\bar] }
};

// --- the Launchpad's side (instrument-grid.scd) ---
// the targeted sound takes suggestions
~ce.instSuggests = { |self, v| self.track[\suggest].notNil and: { v.notNil } and: { self.instSequenced(v) } };
// the place on show (or, with nothing browsed, the one that plays) is a suggestion
~ce.seqBankSuggested = { |self, col| self.seqBankPlace(col) >= self.seqBankPlaces };
// the name of the shown pattern if it came from a column's set and sits behind the bank's places
~ce.seqBankSet = { |self, col| self.performSeqState(col)[\stored][self.seqBankPlace(col)] !? { |p| p[\setName] } };
~ce.seqBankLabel = { |self, place, col| var set = col !? { self.performSeqState(col)[\stored][place] !? { |p| p[\setName] } };
	case { place < self.seqBankPlaces } { "pattern %".format(place + 1) }
	{ self.isFeedbackPlace(place) } { col !? { self.performSeqState(col)[\stored][place] !? { |p| p[\take] } } ? "take" } { set.notNil } { "column pattern" } {
	"suggestion %".format((place - self.seqBankPlaces) % self.suggestCount + 1) } };
// the latest suggestions' places: 16-19 or 20-23
~ce.suggestPlaces = { |self, col| var state = self.performSeqState(col), first = state[\suggestFirst] ? self.seqBankPlaces;
	(first..(first + self.suggestCount - 1)).select { |i| state[\variants][i].notNil } };
// the bar a sound plays now (a queued pattern counts already, one only shown does not)
~ce.instSuggestNow = { |self, v| var stem = self.instStem(v);
	self.instSuggestBar(v, self.performSeqState(stem)[\variants][self.seqBankQueued(stem)]) };
~ce.instSuggestBar = { |self, v, recipe| self.suggestBar(self.performSeqRender(self.instStem(v), v[\seqProfile], 0, recipe, true)) };
// the bar a sound's grid shows, sent or not
~ce.instSuggestShown = { |self, v| self.instSuggestBar(v, self.performSeqDraft(self.instStem(v))) };
// The sounds that play beside v and are steered with it: the counted ones (tops), or every other sequenced one.
~ce.instSuggestCounted = { |self, v| self.track[\suggest][\sounds].includes(v[\slot]) };
~ce.instSuggestOthers = { |self, v| var counted = self.instSuggestCounted(v);
	self.instSeqVariants.select { |x| x !== v and: { self.instOn(x) } and: { self.instSuggestCounted(x) == counted } }
		.collect { |x| self.instSuggestNow(x) } };
// Four new patterns for a sequenced sound, the best one on show; its place, nil without any. The kick keeps its beats,
// ghost and sub stay off the kick's steps.
~ce.instSuggestFor = { |self, v|
	var stem = self.instStem(v), state = self.performSeqState(stem), now = self.instSuggestNow(v), profile = v[\seqProfile];
	var queued = self.seqBankQueued(stem), pitch, kick;
	var beats = { |bar| (0..15).select { |i| bar[i].notNil } };
	var keep = if(profile == \kick) { beats.(now).select { |i| i % 4 == 0 } };
	var avoid = if([\ghost, \sub].includes(profile)) {
		kick = self.instSeqVariants.detect { |x| x[\seqProfile] == \kick };
		kick !? { beats.(self.instSuggestShown(kick)) } };
	var bars = self.suggestMake(now, self.seqBankUsed(stem).collect { |i| self.instSuggestBar(v, state[\stored][i]) },
		self.instSuggestOthers(v), if(self.instSuggestCounted(v)) { self.track[\suggest][\energy] }, self.suggestCount, keep, avoid);
	if(bars.notEmpty) {
		pitch = state[\variants][queued][\controls][\pitch];
		self.seqBankShow(stem, bars.collect { |bar| var made = (preset: 0, controls: (), steps: (), rows: self.suggestRows(bar), fixed: profile != \bass);
			pitch !? { made[\controls][\pitch] = pitch }; made }) }
};
// Puts up to four patterns behind the bank's places and shows the first; its place
~ce.seqBankShow = { |self, stem, patterns|
	var state = self.performSeqState(stem), queued = self.seqBankQueued(stem), size = self.seqBankPlaces + (2 * self.suggestCount);
	// one that plays keeps its place: the new ones take the other four
	var first = self.seqBankPlaces + if(queued.inclusivelyBetween(self.seqBankPlaces, self.seqBankPlaces + self.suggestCount - 1)) {
		self.suggestCount } { 0 };
	if(queued < self.seqBankPlaces) { state[\suggestHome] = queued };
	self.seqBankCancel(stem);
	state[\suggestFirst] = first;
	[\stored, \variants].do { |key| if(state[key].size < size) { state[key] = state[key] ++ (nil ! (size - state[key].size)) } };
	self.suggestCount.do { |i|
		// `written`: the bank neither saves nor overwrites them; storing makes a copy (seqBankStore)
		var made = patterns[i] !? { |p| p.copy.put(\written, true) };
		state[\stored][first + i] = made;
		state[\variants][first + i] = made !? { self.performSeqRecipeCopy(made) } };
	self.seqBankBrowse(stem, first);
	first
};
// --- An LC column's button 1 opens the column's patterns on the Launchpad's column 8: its "sets" in the instrument file,
// calm to busy from the top. A tap on one shows it on every pad it names (an active change each, Send B sends all). ---
// A set: a name and a pattern per slot, a sequenced sound's profile (seqbank.scd) or any other sound's own stem pattern.
// Sounds it does not name stay as they are.
~ce.instSetSounds = { |self, set, func| set.keysValuesDo { |slot, name| self.track.inst.bySlot[slot] !? { |v| func.(v, name.asString) } } };
// the open column (nil: column 8 plays mood, home and chords); the same column again closes it
~ce.instOpenSets = { |self, c|
	var inst = self.track.inst;
	inst[\setsOf] = if(inst[\setsOf] !== c and: { c[\sets].notNil }) { c };
	self.status(c[\name], case { inst[\setsOf].notNil } { "patterns on column 8" } { c[\sets].isNil } { "no patterns" } { "patterns closed" });
	self.lcDaw.do { |st| if(st.state == \on) { (5..11).do { |k| self.dawTopLed(st, k) } } };
	self.lpRepaint; self.uiPush
};
~ce.instSetPick = { |self, i|
	var c = self.track.inst[\setsOf], set = c[\sets][i];
	set !? {
		c[\picked] = set;
		self.instSetSounds(set, { |v, name| self.instShowNamed(v, name) });
		self.status(c[\name], set[\name] ++ if(self.instSetIs(set, true)) { "" } { ": not sent" });
		if(self.instSeqMode) { self.instEditRefresh((1..8)) } { self.lpRepaint };
		self.uiPush }
};
// a sound plays the pattern of that name (playing: true; one that waits for the bar line counts) or shows it (false)
~ce.instShows = { |self, v, name, playing| var stem = self.instStem(v), place;
	if(v[\seqProfile].notNil) {
		place = if(playing) { self.seqBankQueued(stem) } { self.seqBankPlace(stem) };
		(playing or: { self.performSeqState(stem)[\draft].isNil }) and: { (self.seqBankNames[v[\seqProfile]][place] ? "").asString == name
			or: { (self.performSeqState(stem)[\stored][place][\setName] ? "") == name } }
	} { stem[\stem][\patterns][if(playing) { stem[\patLatch].pending } { v[\browsing] ? stem[\patLatch].pending }][\label] == name }
};
// every sound of the set does
~ce.instSetIs = { |self, set, playing| var all = true;
	self.instSetSounds(set, { |v, name| all = all and: { self.instShows(v, name, playing) } }); all };
// A set with "chords" (and their "mood") is a progression: the first pad of it that is sent moves the chords of the whole
// track there, so the bass, melody and harmony columns stay on the same chords whatever set each of them plays.
~ce.instSetChords = { |self, v|
	var t = self.track, set = t.inst.columns[v[\ci]][\picked];
	if(set !? { set[\chords].notNil and: { set[v[\slot]].notNil } and: { self.instShows(v, set[v[\slot]].asString, false) } } ? false) {
		t[\frame].instProgression(t, set[\chords], set[\mood]) }
};
// [the set that plays, the set on show], nil without one
~ce.instSetsNow = { |self, c| [true, false].collect { |playing| c[\sets].detectIndex { |set| self.instSetIs(set, playing) } } };
// column 8 while a column is open: in that column's colour, bright = plays, pulsing = on show and not sent
~ce.instSetLeds = { |self, leds| self.track.inst[\setsOf] !? { |c|
	var colour = self.instColours[c[\n] - 1], now = self.instSetsNow(c);
	6.do { |i| leds[self.lpNote(i + 1, 8)] = case { c[\sets][i].isNil } { [0, 0] }
		{ i == now[0] } { [colour[1], 0] } { i == now[1] } { [colour[1], 2] } { [colour[0], 0] } } } };
// a column with "startSet": n starts on its nth set
~ce.instSetsStart = { |self| self.track.inst.columns.do { |c| if(c[\startSet].notNil) {
	self.instSetSounds(c[\sets][c[\startSet] - 1], { |v, name| var stem = self.instStem(v), latch = stem[\patLatch];
		if(v[\seqProfile].notNil) { self.seqBankNames[v[\seqProfile]].indexOf(name.asSymbol) !? { |place|
			self.performSeqState(stem)[\variant] = place } } {
			stem[\stem][\patterns].detectIndex { |p| p[\label] == name } !? { |i| latch.now = i; latch.pending = i } } }) } } };
~ce.instShowNamed = { |self, v, name|
	var stem = self.instStem(v), place, queued;
	if(v[\seqProfile].notNil) {
		// one of the pad's own places if it is there, else behind them
		place = self.seqBankNames[v[\seqProfile]].indexOf(name.asSymbol);
		queued = self.seqBankQueued(stem);
		case
		{ place.notNil } { self.seqBankCancel(stem); self.seqBankBrowse(stem, place) }
		// it plays already
		{ self.performSeqState(stem)[\stored][queued][\setName] == name } { self.seqBankCancel(stem) }
		{ self.seqBankShow(stem, [(preset: 0, controls: (), steps: (), rows: self.performSeqProfiles[name.asSymbol][\hits], fixed: v[\seqProfile] != \bass,
			setName: name)]) }
	} {
		place = stem[\stem][\patterns].detectIndex { |p| p[\label] == name };
		v[\browsing] = if(place != stem[\patLatch].pending) { place } }
};
// Suggest pressed: shows the best of four new patterns; sent as any pattern on show. Pressed again: shows
// the stored pattern the sound came from (it plays on if no suggestion was sent).
~ce.instSuggest = { |self|
	var v = self.instTarget, stem, state, first;
	if(self.instSuggests(v).not) { self.status(v !? { |x| x[\name] } ? "", "no suggestions") } {
		stem = self.instStem(v); state = self.performSeqState(stem);
		if(self.seqBankSuggested(stem) and: { self.seqBankSet(stem).isNil }) {
			self.seqBankBrowse(stem, state[\suggestHome] ? 0);
			self.status(v[\name], self.seqBankLabel(self.seqBankPlace(stem), stem) ++ if(state[\browsing].notNil) { ": not sent" } { "" })
		} {
			first = self.instSuggestFor(v);
			self.status(v[\name], if(first.isNil) { "no suggestions" } { self.seqBankLabel(first) ++ ": not sent" })
		};
		if(self.instSeqMode) { self.instEditRefresh((1..8)) } { self.lpRepaint };
		self.uiPush }
};
)
