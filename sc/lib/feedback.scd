// Pattern feedback (docs/features/pattern-feedback.md): six patterns of one sound on the six pads of its Launchpad
// column, to be played, compared and ranked in the player (tools/trajectory/pattern-feedback.mjs). For an instrument with
// "seqGrid": true and "feedback": { slot: … } in its file.
//   /ce/feedback deal <JSON>   (round, slot, items: [6 patterns]): the column's pads become the six; nothing that plays
//                              changes. A sequenced sound's item: (name, rows: hit rows of performseq.scd); any other sound's:
//                              a pattern as in the instrument file's "patterns" (name, lines | rhythm …, joins, accents)
//   /ce/feedback stop          the pads are the column's sounds again; what plays goes on
//   /ce/feedback sounds        answers /ce/feedbacksounds <JSON>: what plays now (the model fits its patterns to it)
//   answers /ce/feedbackdealt <round> <error, "" = dealt>
// A pad: tap = that pattern from the next bar (at once if the sound is off); the one that plays = sound off.
// Two sets of six take turns, so a pattern that plays goes on when the next six arrive. Sequenced sounds keep them behind
// the bank's places and the suggestions (24-35: Record Arm stores one as the pad's own), the others behind their stem's patterns.
(
~ce.feedbackCount = 6;
~ce.feedbackFirst = ~ce.seqBankPlaces + (2 * ~ce.suggestCount);
~ce.feedbackOpen = { |self| self.track !? { |t| t[\inst] !? { |i| i[\feedback] } } };
~ce.isFeedbackPlace = { |self, place| place >= self.feedbackFirst };
// the place (or stem pattern) of pad 0
~ce.feedbackBase = { |self, v| if(v[\seqProfile].notNil) { self.feedbackFirst } { v[\feedbackFrom] } };
// the pattern that plays, or takes over at the bar line (next: true)
~ce.feedbackNow = { |self, v, next| var stem = self.instStem(v);
	if(v[\seqProfile].notNil) { if(next) { self.seqBankQueued(stem) } { self.performSeqState(stem)[\variant] ? 0 } } {
		if(next) { stem[\patLatch].pending } { stem[\patLatch].now } } };
// that pattern as a pad 0-5 of the open round, nil for any other
~ce.feedbackPad = { |self, fb, next| var i = self.feedbackNow(fb[\v], next) - fb[\first];
	if(i.inclusivelyBetween(0, fb[\names].size - 1)) { i } };

~ce.feedbackDeal = { |self, json|
	var data = self.jsonEvent(json.asString.parseJSON), t = self.track, v, stem, base, first, count = self.feedbackCount, items, old;
	v = t !? { t[\inst] !? { |i| i.bySlot[data[\slot].asSymbol] } };
	if(v.isNil or: { t[\feedback].isNil } or: { t[\feedback].includes(v[\slot]).not }) { Error("no pattern feedback for this sound").throw };
	old = t.inst[\feedback];
	if(old.notNil and: { old[\v] !== v }) { self.feedbackTidy(old[\v]) };
	stem = self.instStem(v); items = data[\items].keep(count);
	if(v[\seqProfile].isNil and: { v[\feedbackFrom].isNil }) { v[\feedbackFrom] = stem[\stem][\patterns].size };
	base = self.feedbackBase(v);
	first = base + if([true, false].any { |next| (self.feedbackNow(v, next) - base).inclusivelyBetween(0, count - 1) }) { count } { 0 };
	if(v[\seqProfile].notNil) { self.feedbackRows(stem, items, first) } { self.feedbackLines(stem, items, base, first) };
	t.inst[\feedback] = (v: v, col: v[\ci] + 1, first: first, round: data[\round].asString, names: items.collect { |x| x[\name].asString });
	self.instSetTarget(v);
	self.status(v[\name], "% patterns to compare".format(items.size));
	self.lpRepaint; self.uiPush
};
// a sequenced sound: behind the bank's places
~ce.feedbackRows = { |self, stem, items, first|
	var state = self.performSeqState(stem), size = self.feedbackFirst + (2 * self.feedbackCount), queued = self.seqBankQueued(stem);
	if(queued < self.seqBankPlaces) { state[\suggestHome] = queued };
	self.seqBankCancel(stem);
	[\stored, \variants].do { |key| if(state[key].size < size) { state[key] = state[key] ++ (nil ! (size - state[key].size)) } };
	self.feedbackCount.do { |i|
		var made = items[i] !? { |x| self.seqBankRead((rows: x[\rows])).putAll((fixed: true, written: true)) };
		state[\stored][first + i] = made;
		state[\variants][first + i] = made !? { self.performSeqRecipeCopy(made) } }
};
// any other sound: behind its stem's patterns; the stem code reads its lines again
~ce.feedbackLines = { |self, stem, items, base, first|
	var patterns = stem[\stem][\patterns].keep(base), later = stem[\stem][\patterns].drop(base), new, layers;
	new = (0..(self.feedbackCount - 1)).collect { |i| (items[i] ? items[0]).copy.put(\label, "take %".format(i + 1)) };
	if(later.isEmpty) { later = new ++ new };
	new.do { |p, i| later[first - base + i] = p };
	stem[\stem][\patterns] = patterns ++ later;
	stem[\pats] = stem[\stem][\patterns].collect { |p| self.stemPart(p) };
	layers = self.stemLayers(stem[\stem]);
	stem[\layers].do { |l, i| l[\pats] = layers[i][\pats] };
	[\lines, \seqs, \extras, \own, \rhythms, \stabs, \tables].do { |key| stem[\st].removeAt(key) }
};
// the pads of the column: down; their release does nothing
~ce.feedbackTap = { |self, i|
	var fb = self.feedbackOpen, v = fb[\v], stem = self.instStem(v), on = self.instOn(v), place = fb[\first] + i;
	if(i < fb[\names].size) {
		if(on and: { self.feedbackPad(fb, true) == i }) { self.instToggle(v); self.status(v[\name], "off") } {
			self.instCancel(v);
			if(v[\seqProfile].notNil) {
				self.performSeqSelectVariation(stem, place);
				// a silent sound takes it at once: it never starts with the pattern before
				if(on.not) { var state = self.performSeqState(stem); state.removeAt(\wantedVariant); state[\variant] = place; state[\redo] = true }
			} {
				stem[\patLatch].pending = place;
				if(on.not) { stem[\patLatch].now = place; stem[\patLatch].prev = place }
			};
			if(on.not) { self.instToggle(v) };
			self.instSelect(v);
			self.status(v[\name], fb[\names][i] ++ if(on) { " (next)" } { "" }) };
		if(self.instSeqMode) { self.instEditRefresh((1..8)) } { self.lpRepaint };
		self.uiPush }
};
~ce.feedbackIsPad = { |self, row, col| var fb = self.feedbackOpen; fb.notNil and: { col == fb[\col] } and: { row <= 6 } and: { self.instBankMode.not } };
// a sound whose six are gone keeps only a pattern that plays; a pattern only shown is dropped
~ce.feedbackTidy = { |self, v| if(v[\seqProfile].notNil) { self.seqBankCancel(self.instStem(v)) } { v.removeAt(\browsing) } };
~ce.feedbackStop = { |self| var fb = self.feedbackOpen;
	fb !? { self.track.inst.removeAt(\feedback); self.feedbackTidy(fb[\v]); self.lpRepaint; self.uiPush } };
// the six pads: bright = plays, pulsing = from the next bar, dim = waits; an empty one is dark
~ce.feedbackLeds = { |self, leds| var fb = self.feedbackOpen;
	fb !? {
		var colour = self.instColours[fb[\col] - 1], on = self.instOn(fb[\v]), now = self.feedbackPad(fb, false), next = self.feedbackPad(fb, true);
		6.do { |i| leds[self.lpNote(i + 1, fb[\col])] = case { i >= fb[\names].size } { [0, 0] }
			{ on and: { i == next } and: { next != now } } { [colour[1], 2] }
			{ on and: { i == now } } { [3, 0] } { [colour[0], 0] } } } };
// the row of the pad that plays, 0 without one; nil: v is not the sound compared
~ce.feedbackRow = { |self, v| var fb = self.feedbackOpen; if(fb.notNil and: { fb[\v] === v }) { self.feedbackPad(fb, false) !? { |i| i + 1 } ? 0 } };
// for the Live page and the feedback drawer
~ce.feedbackView = { |self| self.feedbackOpen !? { |fb| var on = self.instOn(fb[\v]);
	(round: fb[\round], slot: fb[\v][\slot], col: fb[\col], playing: if(on) { self.feedbackPad(fb, false) } ? -1,
		waiting: if(on and: { self.feedbackPad(fb, false) != self.feedbackPad(fb, true) }) { self.feedbackPad(fb, true) } ? -1) } };
// the 16 steps of a sound: a sequenced one's pattern, any other's as it last played them
~ce.feedbackSteps = { |self, v| if(v[\seqProfile].notNil) { self.instSuggestNow(v).collect(_.notNil) } { (0..15).collect { |i| (v[\played] ? [])[i] == true } } };
// what plays now: every sound that is on
~ce.feedbackSounds = { |self| var t = self.track;
	(sounds: t.inst.columns.collect { |c| c[\variants] }.flatten.select { |v| self.instOn(v) }.collect { |v|
		(slot: v[\slot] ? "", name: v[\name], column: t.inst.columns[v[\ci]][\name],
			steps: if(v[\slot].notNil) { self.feedbackSteps(v).collect { |on| if(on) { $x } { $. } }.join } { "" }) },
		mood: t[\moods] !? { |names| names[t.chapter.now] } ? "",
		chord: t[\uiChordAt] !? { |f| f.(t, TempoClock.default.bar.max(0)) } ? "") };
~ce.feedbackMessage = { |self, what, json|
	switch(what.asSymbol,
		\deal, { var error = "", round = "";
			{ round = json.asString.parseJSON["round"] ? ""; self.feedbackDeal(json) }.try { |e| error = e.errorString.replace("ERROR: ", "") };
			self.uiSend('/ce/feedbackdealt', round.asString, error) },
		\stop, { self.feedbackStop },
		\sounds, { self.uiSend('/ce/feedbacksounds', self.toJSON(if(self.track !? { |t| t[\inst].notNil } ? false) { self.feedbackSounds } { () })) })
};
)
