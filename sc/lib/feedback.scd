// Pattern feedback (docs/features/pattern-feedback.md): new patterns on a Launchpad column, to be played, layered and compared
// in the player (tools/trajectory/pattern-feedback.mjs). For an instrument with "seqGrid": true and "feedback": { slot: … }.
//   /ce/feedback deal <JSON>       first every pad of the column goes off, at once. Then, by what the JSON holds:
//                                  (round, slot, items: [6 patterns])    pads: the six pads are six patterns of that sound
//                                  (round, items: [(slot, …) …])         a column: each sound keeps its pad and gets its pattern; an item
//                                                                        with params is a new sound on that pad, new: (setup …) for all of them
//                                  play: true                            and all of it plays
//                                  only: [pads, 0 = the top one]         just these change, new sounds only: the others stay as they are and
//                                                                        play on. An item (own: true, name) is the pad's own sound
//   /ce/feedback swap <JSON>       (round, item: (slot, …), new)         one pad of the open column, from the next bar; the others play on
//                                  (round, slot: new:…, pads: [slots], items …)          new sounds: feedback-sounds.scd
//                                  A sequenced sound's item: (name, rows: hit rows of performseq.scd); any other sound's: a
//                                  pattern as in the instrument file's "patterns" (name, lines | rhythm …, joins, accents)
//   /ce/feedback together 0 | 1    six pads: 0 = a tap plays that pattern alone, 1 = a tap adds it or takes it out
//   /ce/feedback play 0 | 1        every pad off / on
//   /ce/feedback current <col>     every column can have a round open; this is the one that play and the view are about (else the last dealt)
//   /ce/feedback picking 0 | 1     1: Shift + tap picks pads for the next Generate, shown in the view's picked: (on, pads: [(col, rows) …])
//   /ce/feedback pick <JSON>       (col, rows: [0 = the top one])       of this column these pads are picked, no others; col 0: none anywhere
//   /ce/feedback stop              the pads are the column's sounds again; what plays goes on
//   /ce/feedback sounds            answers /ce/feedbacksounds <JSON>: what plays now (the model fits its patterns to it)
//   /ce/feedback render <JSON>     plays new sounds into a file, to master them: feedback-render.scd
//   /ce/feedback knobs             answers /ce/feedbackknobs <JSON>: [(id, knobs) …] of the new sounds whose knobs the user turned while they played alone
//   answers /ce/feedbackdealt <round> <error, "" = dealt>
// Six pads of one sound: a tap acts from the next bar (at once if the sound is off); the last one taken out = sound off.
// Patterns that play together are one pattern for the sound: on a step where several have a hit, the loudest one plays.
// It sits in one of two places that take turns, so the bar that plays is never rewritten: a sequenced sound's behind the
// bank's places and the suggestions (24, 25: Record Arm stores it as the pad's own), any other's behind its stem's patterns.
(
~ce.feedbackPlaces = 2;
~ce.feedbackFirst = ~ce.seqBankPlaces + (2 * ~ce.suggestCount);
~ce.feedbackOpen = { |self| self.track !? { |t| t[\inst] !? { |i| i[\feedback] } } };
~ce.feedbackRounds = { |self| self.track !? { |t| t[\inst] !? { |i| i[\feedbacks] } } ? [] };
~ce.feedbackAt = { |self, col| self.feedbackRounds.detect { |fb| fb[\col] == col } };
~ce.isFeedbackPlace = { |self, place| place >= self.feedbackFirst };
~ce.feedbackBase = { |self, v| if(v[\seqProfile].notNil) { self.feedbackFirst } { v[\feedbackFrom] } };
// which of the two places plays, or takes over at the bar line (next: true); nil: another pattern of the sound
~ce.feedbackPlace = { |self, v, next| var stem = self.instStem(v), i;
	i = if(v[\seqProfile].notNil) { if(next) { self.seqBankQueued(stem) } { self.performSeqState(stem)[\variant] ? 0 } } {
		if(next) { stem[\patLatch].pending } { stem[\patLatch].now } };
	i = i - self.feedbackBase(v);
	if(i.inclusivelyBetween(0, self.feedbackPlaces - 1)) { i } };
// the pads (0-5) heard now, or from the next bar; many: every pad is a sound of its own (a column, new sounds)
~ce.feedbackPads = { |self, fb, next = false| case
	{ fb[\many] } { (0..(fb[\vs].size - 1)).select { |i| self.instOn(fb[\vs][i]) } }
	{ self.instOn(fb[\v]) } { self.feedbackPlace(fb[\v], next) !? { |i| fb[\sets][i] } ? [] }
	{ [] } };

~ce.feedbackDeal = { |self, json|
	var data = self.jsonEvent(json.asString.parseJSON), t = self.track, items = data[\items], one = data[\slot].notNil, new = data[\pads].notNil, only = data[\only] !? { |x| x.collect(_.asInteger) }, vs, fb, stays;
	var find = { |slot, guest = false| var v = t !? { t[\inst] !? { |i| i.bySlot[slot.asSymbol] } };
		if(v.isNil or: { t[\feedback].isNil } or: { guest.not and: { t[\feedback].includes(v[\slot]).not } }) { Error("no pattern feedback for this sound").throw };
		v };
	vs = case
		{ new } { data[\pads].keep(items.size).collect { |slot| t.inst.bySlot[slot.asSymbol] ?? { Error("no pad plays " ++ slot).throw } } }
		{ one } { [find.(data[\slot])] }
		{ items.collect { |x| find.(x[\slot], x[\params].notNil) } };
	if(vs.any { |v| v[\ci] != vs[0][\ci] }) { Error("the sounds are not one column's").throw };
	self.feedbackAt(vs[0][\ci] + 1) !? { |old| if(only.isNil or: { old[\new].not }) { self.feedbackTidy(old) } };
	// the column starts silent, without the sounds of the round before; with only, the pads that stay play on
	stays = vs.select { |v, i| only.notNil and: { only.includes(i).not } and: {
		if(items[i][\own].notNil) { v[\guest].isNil } { v[\guest].notNil and: { v[\guest][\id] == items[i][\id].asString } } } };
	stays.do { |v| v[\guest] !? { |guest| guest.removeAt(\leaving) } };
	t.inst.columns[vs[0][\ci]][\variants].do { |v| if(stays.includes(v).not and: { only.isNil or: { vs.includes(v) } }) { if(self.instOn(v)) { self.instToggle(v) }; self.feedbackUnguest(v) } };
	fb = (column: one.not, new: new, many: new or: { one.not }, slot: data[\slot], vs: vs, v: vs[0], col: vs[0][\ci] + 1, round: data[\round].asString, names: items.collect { |x| x[\name].asString },
		items: items, sets: [[], []]);
	if(one.not) { vs.do { |v, i| if(items[i][\params].notNil) { self.feedbackGuest(v, items[i], data[\new]) } {
		self.feedbackPut(v, items[i], items[i][\name].asString, true) } } };
	fb[\play] = data[\play].asString == "true";
	if(new) { vs.do { |v, i| if(items[i][\own].isNil and: { stays.includes(v).not }) { self.feedbackGuest(v, items[i], data) } } };
	t.inst[\feedbacks] = self.feedbackRounds.reject { |x| x[\col] == fb[\col] } ++ [fb];
	t.inst[\feedback] = fb;
	self.feedbackFocus(vs[only !? { only[0] } ? 0]);
	self.instSetTarget(vs[only !? { only[0] } ? 0]);
	self.status(t.inst.columns[vs[0][\ci]][\name], if(one) { "% % to compare".format(items.size, if(new) { "sounds" } { "patterns" }) } { "a new column" });
	self.lpRepaint; self.uiPush;
	fb
};
// one pad of the open column; done: called when it is set
~ce.feedbackSwap = { |self, json, done|
	var data = self.jsonEvent(json.asString.parseJSON), item = data[\item], fb = self.feedbackRounds.detect { |x| x[\round] == data[\round].asString }, name = item[\name].asString, i, v, guest;
	if(fb.isNil or: { fb[\column].not }) { Error("this column is not on the pads").throw };
	i = fb[\vs].detectIndex { |x| x[\slot] == item[\slot].asSymbol } ?? { Error("no pad plays " ++ item[\slot]).throw };
	v = fb[\vs][i];
	fb[\names][i] = name;
	if(item[\params].notNil) {
		guest = self.feedbackMake(v, item, data[\new]);
		self.feedbackLevels([v], {
			// closed meanwhile: it goes with its pad, as the others
			if(self.feedbackAt(fb[\col]) !== fb) { guest[\leaving] = true };
			if(self.instOn(v)) { v[\guestNext] = guest } { if(guest[\leaving] != true) { self.feedbackSeat(v, guest) } };
			self.uiPush; done.value }, [guest])
	} {
		if(self.instOn(v)) { if(v[\guest].notNil) { v[\guestNext] = \none } { v.removeAt(\guestNext) } } { self.feedbackUnguest(v) };
		self.feedbackPut(v, item, name, self.instOn(v).not);
		self.uiPush; done.value }
};
// A pattern into the place that does not play; from the next bar, or at once (now: true, for a sound that is off: it never
// starts with the pattern before). Its place, 0 or 1.
~ce.feedbackPut = { |self, v, item, label, now|
	var stem = self.instStem(v), place;
	self.instCancel(v);
	if(v[\seqProfile].isNil and: { v[\feedbackFrom].isNil }) { v[\feedbackFrom] = stem[\stem][\patterns].size };
	place = 1 - (self.feedbackPlace(v, false) ? 1);
	if(v[\seqProfile].notNil) { self.feedbackRows(stem, item, place, label) } { self.feedbackLines(stem, item, self.feedbackBase(v), place, label) };
	self.feedbackSelect(v, place, now);
	place
};
~ce.feedbackSelect = { |self, v, place, now| var stem = self.instStem(v), i = self.feedbackBase(v) + place;
	if(v[\seqProfile].notNil) {
		self.performSeqSelectVariation(stem, i);
		if(now) { var state = self.performSeqState(stem); state.removeAt(\wantedVariant); state[\variant] = i; state[\redo] = true }
	} { stem[\patLatch].pending = i; if(now) { stem[\patLatch].now = i; stem[\patLatch].prev = i } } };
// a sequenced sound: behind the bank's places
~ce.feedbackRows = { |self, stem, item, place, label|
	var state = self.performSeqState(stem), size = self.feedbackFirst + self.feedbackPlaces, queued = self.seqBankQueued(stem), made;
	var complexity = self.track.inst.bySlot[stem[\slot]][\seqProfile] == \bass;   // its rows join by the Complexity knob
	if(queued < self.seqBankPlaces) { state[\suggestHome] = queued };
	[\stored, \variants].do { |key| if(state[key].size < size) { state[key] = state[key] ++ (nil ! (size - state[key].size)) } };
	made = self.seqBankRead((rows: item[\rows])).putAll((fixed: complexity.not, variation: 0, written: true, take: label));
	state[\stored][self.feedbackFirst + place] = made;
	state[\variants][self.feedbackFirst + place] = self.performSeqRecipeCopy(made)
};
// any other sound: behind its stem's patterns; the stem code reads its lines again
~ce.feedbackLines = { |self, stem, item, base, place, label|
	var patterns = stem[\stem][\patterns], made = item.copy.put(\label, label), layers;
	if(patterns.size == base) { patterns = patterns ++ [made, made] } { patterns = patterns.copy.put(base + place, made) };
	stem[\stem][\patterns] = patterns;
	stem[\pats] = patterns.collect { |p| self.stemPart(p) };
	layers = self.stemLayers(stem[\stem]);
	stem[\layers].do { |l, i| l[\pats] = layers[i][\pats] };
	[\lines, \seqs, \extras, \own, \rhythms, \stabs, \tables].do { |key| stem[\st].removeAt(key) }
};
// Several patterns of one sound as one: on each step the loudest hit
~ce.feedbackMerge = { |self, items|
	if(items.size == 1) { items[0] } { if(items[0][\rows].notNil) { self.feedbackMergeRows(items) } { self.feedbackMergeLines(items) } } };
~ce.feedbackMergeRows = { |self, items| var best = nil ! 16;
	items.do { |x| x[\rows].do { |row| var step = row[0].asInteger;
		if(best[step].isNil or: { row[3].asFloat > best[step][3].asFloat }) { best[step] = row } } };
	items[0].copy.put(\rows, best.reject(_.isNil)) };
// Lines are strings of one token per 16th, "~" = no hit, the bars in < [ ] >: the 16th i of every line comes from the item
// that hits hardest there. Lines beyond the pattern's steps (ghost notes, silent) are the first item's.
~ce.feedbackMergeLines = { |self, items|
	var steps = items[0][\accents].size, marks = "<[]>", key = [\rhythm, \lines].detect { |k| items[0][k].notNil }, winner;
	var core = { |token| token.reject { |c| marks.includes(c) } };
	var strings = { |x| case { x.isString } { [x] } { x.isKindOf(SequenceableCollection) } { x.collect { |y| strings.(y) }.flatten(1) } { [] } };
	var tokens = { |item, k| strings.(item[k]).collect { |line| line.split($ ) }.flatten(1).collect { |x| core.(x) } };
	var cells = items.collect { |item| tokens.(item, key) };
	var rebuild = { |x, all, count| case
		{ x.isString } { x.split($ ).collect { |token| var i = count[0], own = core.(token); count[0] = i + 1;
			if(i < steps) { token.select { |c| "<[".includes(c) } ++ all[winner[i]][i] ++ token.select { |c| "]>".includes(c) } } { token }
		}.join(" ") }
		{ x.isKindOf(SequenceableCollection) } { x.collect { |y| rebuild.(y, all, count) } } { x } };
	var out = items[0].copy;
	winner = steps.collect { |i| var hits = (0..(items.size - 1)).select { |n| cells[n][i] != "~" };
		if(hits.isEmpty) { 0 } { hits.maxItem { |n| items[n][\accents][i].asFloat } } };
	[\lines, \rhythm, \notes].do { |k| items[0][k] !? { |x| out[k] = rebuild.(x, items.collect { |item| tokens.(item, k) }, [0]) } };
	[\accents, \joins].do { |k| out[k] = steps.collect { |i| items[winner[i]][k][i] } };
	out
};
// these pads of the open round play, no others
~ce.feedbackPlay = { |self, fb, pads|
	var v = fb[\v], on = self.instOn(v), now, label;
	if(fb[\new]) {
		fb[\vs].do { |x, i| if(self.instOn(x) != pads.includes(i)) { self.instToggle(x) } };
		if(pads.notEmpty) { self.instSetTarget(fb[\vs][pads.last]) };
		self.status(self.track.inst.columns[v[\ci]][\name], if(pads.isEmpty) { "off" } { fb[\names][pads].join(" + ") })
	} { if(pads.isEmpty) { if(on) { self.instToggle(v) }; self.status(v[\name], "off") } {
		now = if(on) { self.feedbackPlace(v, false) };
		label = "take " ++ pads.collect { |i| i + 1 }.join("+");
		if(now.notNil and: { fb[\sets][now] == pads }) { self.instCancel(v); self.feedbackSelect(v, now, false) } {
			fb[\sets][self.feedbackPut(v, self.feedbackMerge(fb[\items][pads]), label, on.not)] = pads };
		if(on.not) { self.instToggle(v) };
		self.instSelect(v);
		self.status(v[\name], if(pads.size == 1) { fb[\names][pads[0]] } { label } ++ if(on) { " (next)" } { "" }) } };
	if(self.instSeqMode) { self.instEditRefresh((1..8)) } { self.lpRepaint };
	self.uiPush
};
// the pads of the column: down; their release does nothing
~ce.feedbackTap = { |self, i, col| var fb = self.feedbackAt(col), pads = self.feedbackPads(fb, true);
	if(i < fb[\names].size) { self.feedbackPlay(fb, case
		{ pads.includes(i) and: { self[\feedbackTogether] == true or: { pads.size == 1 } } } { pads.reject { |x| x == i } }
		{ self[\feedbackTogether] == true } { (pads ++ [i]).sort } { [i] }) } };
~ce.feedbackAll = { |self, on, round| (round ?? { self.feedbackOpen }) !? { |fb|
	if(fb[\column]) { fb[\vs].do { |v| if(self.instOn(v) != on) { self.instToggle(v) } }; self.lpRepaint; self.uiPush } {
		self.feedbackPlay(fb, if(on) { (0..(fb[\names].size - 1)) } { [] }) } } };
// the six pads of one sound (a column's pads stay what they are)
~ce.feedbackIsPad = { |self, row, col| var fb = self.feedbackAt(col);
	fb.notNil and: { fb[\column].not } and: { row <= 6 } and: { self.instBankMode.not } };
// --- the pads the next Generate replaces ---
~ce.feedbackPick = { |self, row, col| var rows = (self.track[\inst][\feedbackPicked] ? ())[col] ? [], i = row - 1;
	if(self.instVariant(row, col).notNil) {
		self.feedbackPickRows(col, if(rows.includes(i)) { rows.reject { |x| x == i } } { (rows ++ [i]).sort }) } };
~ce.feedbackPickRows = { |self, col, rows| var inst = self.track[\inst];
	inst[\feedbackPicked] = if(col < 1) { () } { (inst[\feedbackPicked] ? ()).copy.put(col, rows) };
	self.lpRepaint; self.uiPush };
~ce.feedbackIsPick = { |self, row, col| self[\feedbackPicking] == true and: { self.track.inst[\shift] == true } and: { row <= 6 } and: { col <= 7 } };
~ce.feedbackPicked = { |self| var x = self.track.inst[\feedbackPicked] ? ();
	(on: self[\feedbackPicking] == true, pads: (1..7).select { |col| (x[col] ? []).notEmpty }.collect { |col| (col: col, rows: x[col]) }) };
// what was only shown on the grid is dropped
// a new sound that plays goes on until its pad goes off (instToggle), the others leave at once
~ce.feedbackTidy = { |self, fb| fb[\vs].do { |v| case
	{ self.instOn(v).not } { if(v[\guest].notNil) { self.feedbackUnguest(v) } { self.instCancel(v) } }
	{ v[\guest].notNil or: { v[\guestNext].notNil } } { [v[\guest], v[\guestNext]].do { |guest| if(guest.isKindOf(Dictionary)) { guest[\leaving] = true } } }
	{ self.instCancel(v) } } };
~ce.feedbackStop = { |self| var all = self.feedbackRounds; if(all.notEmpty) {
	[\feedback, \feedbacks].do { |k| self.track.inst.removeAt(k) }; all.do { |fb| self.feedbackTidy(fb) }; self.lpRepaint; self.uiPush } };
// the six pads: bright = plays, pulsing = changes at the next bar, dim = waits; an empty one is dark
~ce.feedbackLeds = { |self, leds| var picked = self.feedbackPicked;
	self.feedbackRounds.do { |fb| if(fb[\column].not) {
		var colour = self.instColours[fb[\col] - 1], now = self.feedbackPads(fb), next = self.feedbackPads(fb, true);
		6.do { |i| leds[self.lpNote(i + 1, fb[\col])] = case { i >= fb[\names].size } { [0, 0] }
			{ now.includes(i) != next.includes(i) } { [colour[1], 2] }
			{ now.includes(i) } { [3, 0] } { [colour[0], 0] } } } };
	// picked for the next Generate: pulsing white
	if(picked[\on]) { picked[\pads].do { |x| x[\rows].do { |i| leds[self.lpNote(i + 1, x[\col])] = [3, 2] } } } };
// the row of the first pad that plays, 0 without one; nil: v is not the sound compared
~ce.feedbackRow = { |self, v| var fb = self.feedbackAt(v[\ci] + 1);
	if(fb.notNil and: { fb[\many].not } and: { fb[\v] === v }) { self.feedbackPads(fb)[0] !? { |i| i + 1 } ? 0 } };
// for the Live page and the feedback drawer: the pads heard now and from the next bar
~ce.feedbackView = { |self| self.feedbackOpen !? { |fb|
	(rounds: self.feedbackRounds.collect { |x| (round: x[\round], col: x[\col], slot: x[\slot] ? "") }, round: fb[\round], slot: fb[\slot], col: fb[\col], together: self[\feedbackTogether] == true,
		rows: if(fb[\column]) { fb[\vs].collect { |v| self.track.inst.columns[v[\ci]][\variants].indexOf(v) } } { (0..(fb[\names].size - 1)) },
		playing: self.feedbackPads(fb), next: self.feedbackPads(fb, true)) } };
// the 16 steps of a sound: a sequenced one's pattern, any other's as it last played them
~ce.feedbackSteps = { |self, v| if(self.instSequenced(v)) { self.instSuggestNow(v).collect(_.notNil) } { (0..15).collect { |i| (v[\played] ? [])[i] == true } } };
// what plays now: every sound that is on; guests: the new sound on each pad that has one
~ce.feedbackSounds = { |self| var t = self.track;
	(guests: t.inst.columns.collect { |c| c[\variants] }.flatten.select { |v| v[\guest].notNil }.collect { |v| (slot: v[\slot], id: v[\guest][\id]) },
		sounds: t.inst.columns.collect { |c| c[\variants] }.flatten.select { |v| self.instOn(v) }.collect { |v|
		(slot: v[\slot] ? "", name: self.instPadName(v), column: t.inst.columns[v[\ci]][\name],
			steps: if(v[\slot].notNil) { self.feedbackSteps(v).collect { |on| if(on) { $x } { $. } }.join } { "" }) },
		mood: t[\moods] !? { |names| names[t.chapter.now] } ? "",
		chord: t[\uiChordAt] !? { |f| f.(t, TempoClock.default.bar.max(0)) } ? "") };
~ce.feedbackMessage = { |self, what, json|
	switch(what.asSymbol,
		\deal, { var error = "", round = "", fb, answer = { self.uiSend('/ce/feedbackdealt', round.asString, error) };
			{ round = json.asString.parseJSON["round"] ? ""; fb = self.feedbackDeal(json) }.try { |e| error = e.errorString.replace("ERROR: ", "") };
			if(fb.isNil) { answer.value } {
				self.feedbackLevels(fb[\vs].select { |v| v[\guest].notNil }, {
					if(fb[\play] and: { self.feedbackAt(fb[\col]) === fb }) { self.feedbackAll(true, fb) };
					answer.value }) } },
		\swap, { var round = "", answer = { |error = ""| self.uiSend('/ce/feedbackdealt', round.asString, error) };
			{ round = json.asString.parseJSON["round"] ? ""; self.feedbackSwap(json, { answer.value }) }.try { |e| answer.(e.errorString.replace("ERROR: ", "")) } },
		\together, { self[\feedbackTogether] = json.asInteger == 1; self.uiPush },
		\play, { self.feedbackAll(json.asInteger == 1) },
		\current, { self.feedbackAt(json.asInteger) !? { |fb| self.track.inst[\feedback] = fb; self.lpRepaint; self.uiPush } },
		\picking, { self[\feedbackPicking] = json.asInteger == 1; self.track !? { |t| t[\inst] !? { |i| i.removeAt(\feedbackPicked); self.lpRepaint; self.uiPush } } },
		\pick, { var data = self.jsonEvent(json.asString.parseJSON); self.track !? { |t| t[\inst] !? {
			self.feedbackPickRows(data[\col].asInteger, (data[\rows] ? []).collect(_.asInteger)) } } },
		\stop, { self.feedbackStop },
		\render, { var id = "", answer = { |error, found| self.uiSend('/ce/feedbackrendered', id.asString, error, self.toJSON(found ? ())) };
			{ id = json.asString.parseJSON["id"] ? ""; self.feedbackRender(json, answer) }.try { |e| answer.(e.errorString.replace("ERROR: ", "")) } },
		\knobs, { self.uiSend('/ce/feedbackknobs', self.toJSON(if(self.track !? { |t| t[\inst].notNil } ? false) { self.feedbackTurned } { [] })) },
		\sounds, { self.uiSend('/ce/feedbacksounds', self.toJSON(if(self.track !? { |t| t[\inst].notNil } ? false) { self.feedbackSounds } { () })) })
};
)
