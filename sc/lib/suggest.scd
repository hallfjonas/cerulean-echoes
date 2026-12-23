// Pattern suggestions for the sequenced sounds of an instrument with a pattern bank (021; seqbank.scd). The instrument
// file asks for them with "suggest": { "energy": 5, "sounds": ["1:6", …] }: the energy to steer towards (0..10) and the
// slots that take part. Top button 7 (Suggest) makes four patterns for the targeted sound, best first. They sit behind
// the bank's 16 places (places 16-23, two sets of four), so stepping through the stored patterns never meets them and nothing is written
// to the file until Capture stores one. As every
// pattern on show, a suggestion plays only after Capture applied it.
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
// suggestion), how little it doubles the others' accents, and how much it differs from what plays now.
~ce.suggestMake = { |self, now, parents, others, energy, count|
	var current = self.suggestEnergy([now] ++ others);
	// a pattern keeps a few hits and one clear accent, however low the energy
	var least = now.count(_.notNil).min(3).max(2), loud = (now.reject(_.isNil).collect { |r| r[3] }.maxItem ? 0.5).min(0.5);
	var want = current + (energy - current).clip2(self.suggestStep), pool = [now] ++ parents, scored, picked = List[];
	scored = self.suggestCandidates.collect {
		var bar = if(0.5.coin) { now } { pool.choose };
		rrand(1, 4).do { bar = self.suggestChange(bar, pool) };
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
~ce.instSuggests = { |self, v| var s = self.track[\suggest];
	s.notNil and: { v.notNil } and: { v[\seqProfile].notNil } and: { s[\sounds].includes(v[\slot]) } };
// the place on show (or, with nothing browsed, the one that plays) is a suggestion
~ce.seqBankSuggested = { |self, col| self.seqBankPlace(col) >= self.seqBankPlaces };
~ce.seqBankLabel = { |self, place| if(place < self.seqBankPlaces) { "pattern %".format(place + 1) } {
	"suggestion %".format((place - self.seqBankPlaces) % self.suggestCount + 1) } };
// the latest suggestions' places: 16-19 or 20-23
~ce.suggestPlaces = { |self, col| var state = self.performSeqState(col), first = state[\suggestFirst] ? self.seqBankPlaces;
	(first..(first + self.suggestCount - 1)).select { |i| state[\variants][i].notNil } };
// the bar a sound plays now (a queued pattern counts already, one only shown does not)
~ce.instSuggestNow = { |self, v| var stem = self.instStem(v);
	self.instSuggestBar(v, self.performSeqState(stem)[\variants][self.seqBankQueued(stem)]) };
~ce.instSuggestBar = { |self, v, recipe| self.suggestBar(self.performSeqRender(self.instStem(v), v[\seqProfile], 0, recipe, true)) };
~ce.instSuggestOthers = { |self, v| self.track[\suggest][\sounds].collect { |slot| self.track.inst.bySlot[slot] }
	.select { |x| x.notNil and: { x !== v } and: { self.instOn(x) } }.collect { |x| self.instSuggestNow(x) } };
// Suggest pressed: shows the best of four new patterns; Capture applies it, as any pattern on show. Pressed again: shows
// the stored pattern the sound came from (it plays on if no suggestion was applied).
~ce.instSuggest = { |self|
	var v = self.instTarget, stem, state, bars;
	if(self.instSuggests(v).not) { self.status(v !? { |x| x[\name] } ? "", "no suggestions") } {
		stem = self.instStem(v); state = self.performSeqState(stem);
		if(self.seqBankSuggested(stem)) {
			self.seqBankBrowse(stem, state[\suggestHome] ? 0);
			self.status(v[\name], self.seqBankLabel(self.seqBankPlace(stem)) ++ if(state[\browsing].notNil) { ": Capture applies" } { "" })
		} {
			var queued = self.seqBankQueued(stem), size = self.seqBankPlaces + (2 * self.suggestCount);
			bars = self.suggestMake(self.instSuggestNow(v),
				self.seqBankUsed(stem).collect { |i| self.instSuggestBar(v, state[\stored][i]) },
				self.instSuggestOthers(v), self.track[\suggest][\energy], self.suggestCount);
			if(bars.isEmpty) { self.status(v[\name], "no suggestions") } {
				// a suggestion that plays keeps its place: the new ones take the other four
				var first = self.seqBankPlaces + if(queued.inclusivelyBetween(self.seqBankPlaces, self.seqBankPlaces + self.suggestCount - 1)) {
					self.suggestCount } { 0 };
				if(queued < self.seqBankPlaces) { state[\suggestHome] = queued };
				self.seqBankCancel(stem);
				state[\suggestFirst] = first;
				[\stored, \variants].do { |key| if(state[key].size < size) { state[key] = state[key] ++ (nil ! (size - state[key].size)) } };
				self.suggestCount.do { |i|
					// `written`: the bank neither saves nor overwrites them; Capture stores a copy (seqBankStore)
					var made = bars[i] !? { |bar| (preset: 0, controls: (), steps: (), rows: self.suggestRows(bar), written: true, fixed: true) };
					state[\stored][first + i] = made;
					state[\variants][first + i] = made !? { self.performSeqRecipeCopy(made) } };
				self.seqBankBrowse(stem, first);
				self.status(v[\name], self.seqBankLabel(first) ++ ": Capture applies") }
		};
		if(self.instSeqMode) { self.instEditRefresh((1..8)) } { self.lpRepaint };
		self.uiPush }
};
)
