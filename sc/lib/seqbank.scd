// The pattern bank and permanent step grid of an instrument with "seqGrid": true (021). Every sequencer target has 16
// places: the written patterns first, then the player's own. A place holds (rows: performseq.scd's hit rows, controls,
// steps: tapped steps). An edit waits in a draft until Send applies it to the working copy, which plays; the stored
// one stays until Store adds or overwrites one. The player's own patterns are written to "<instrument>-patterns.json" beside the instrument file.
(
~ce.seqBankPlaces = 16;
// rows: [step, threshold, degree, velocity, hold, offset (, shaker, decay)]
~ce.seqRows = { |self, steps, vel = 1, hold = 1, at = 0| steps.collect { |s| [s, 0, 0, vel, hold, at] } };
// a figure as in the drum stems: 16 characters, a digit = scale degree, "." = rest
~ce.seqFigure = { |self, figure, vel = 0.6, late = 0| figure.as(Array).collect { |c, s|
	if(c != $.) { [s, 0, c.digit, if(s % 4 == 0) { vel * 1.2 } { vel }, 1, if(s.odd) { late } { 0 }] } }.reject(_.isNil) };
[
	\kick, ~ce.seqRows([0, 4, 8, 12]),
	\ghostOff, [], \ghost4, ~ce.seqRows([3, 7, 11, 15]), \ghost34, ~ce.seqRows([2, 3, 6, 7, 10, 11, 14, 15]),
	\ghost3, ~ce.seqRows([2, 6, 10, 14]),
	// the sub after the kick: straight, or with the fifth or the third of the scale on beat 4; syncopated
	\subStraight, ~ce.seqRows([1, 5, 9, 13], 1, 3), \subFifth, ~ce.seqRows([1, 5, 9], 1, 3) ++ [[13, 0, 4, 1, 3, 0]],
	\subThird, ~ce.seqRows([1, 5, 9], 1, 3) ++ [[13, 0, 2, 1, 3, 0]],
	\subSyncopated, ~ce.seqRows([1, 5, 9], 1, 3) ++ ~ce.seqRows([13, 15]),
	// the open hats of the four hat patterns
	\openStraight, ~ce.seqRows([2, 6, 10, 14], 0.68),
	\openGroove, [2, 6, 10, 11, 14].collect { |s| [s, 0, 0, 0.72, 2, 0, 0, 0.17] },
	\openSparse, ~ce.seqRows([6, 14], 0.72),
	\openOffbeat, ~ce.seqRows([2, 6, 10, 14], 0.72) ++ [[15, 0.4, 0, 0.3, 1, 0.12]],
	\shakeStraight, (0..15).collect { |s| [s, 0, 0, [0.42, 0.28, 0.66, 0.3][s % 4], 1, 0] },
	// the shaker of 019-lsd-opus's Groove
	\shakeGroove, [[3, 0.49], [6, 0.9], [10, 0.5], [11, 0.49], [14, 0.9]].collect { |x|
		[x[0], 0, 0, x[1], 1, if(x[0].odd) { 0.12 } { 0 }] },
	\shakeSparse, ~ce.seqRows([2, 6, 10, 14], 0.7), \shakeOffbeat, ~ce.seqRows([2, 3, 6, 7, 10, 11, 14, 15], 0.55),
	\lowStraight, ~ce.seqFigure("0.....2.4...0.2."), \lowGroove, ~ce.seqFigure("...0..2..04...0.", 0.6, 0.16),
	\lowSparse, ~ce.seqFigure("0...........0.2."), \lowOffbeat, ~ce.seqFigure("..0...2...0...4."),
	\midStraight, ~ce.seqFigure(".4..4..4.4..4..4", 0.6, 0.1), \midGroove, ~ce.seqFigure("...4.......2..0.", 0.6, 0.16),
	\midSparse, ~ce.seqFigure("....4.......4..."), \midOffbeat, ~ce.seqFigure("..4...4...4...4."),
	// Only in the sets of an LC column's button 1 (the instrument file's "sets"; suggest.scd), not among a pad's own places.
	// the fifth sub, pushed: the fifth comes early, short on beat 2 and long before the bar line
	\subGroove, [[1, 0, 0, 1, 3, 0], [5, 0, 0, 0.9, 2, 0], [7, 0, 4, 0.8, 1, 0.1], [9, 0, 0, 1, 3, 0], [14, 0, 4, 0.95, 2, 0]],
	// the seq bass of 021's second progression, by Complexity (Density): two off-beats, a syncopated line in the middle,
	// rolling 16ths off the kick at the top; only the chord's root, silent on 10 and 13 where the acid line leaves it
	\bassSecond, [[2, 0, 0, 0.62, 0.8, 0], [6, 0, 0, 0.62, 0.8, 0], [9, 0.15, 0, 0.43, 0.7, 0], [3, 0.3, 0, 0.5, 0.7, 0], [14, 0.45, 0, 0.62, 0.8, 0],
		[7, 0.6, 0, 0.5, 0.7, 0], [11, 0.6, 0, 0.5, 0.7, 0], [5, 0.75, 0, 0.43, 0.7, 0], [15, 0.75, 0, 0.5, 0.7, 0], [1, 0.9, 0, 0.43, 0.7, 0]],
	\hatEighths, (0, 2 .. 14).collect { |s| [s, 0, 0, if(s % 4 == 0) { 0.6 } { 0.5 }, 1, 0] },
	// open hat and shaker on the off-beats, each with its own soft hits between
	\openSlight, ~ce.seqRows([2, 6, 10, 14], 0.7) ++ [[11, 0, 0, 0.35, 1, 0.1, 0, 0.1]],
	\shakeSlight, ~ce.seqRows([2, 6, 10, 14], 0.62) ++ ~ce.seqRows([7, 15], 0.34, 1, 0.1),
	// the two percussion pads answer each other, never on the same step
	\lowBusy, ~ce.seqFigure("0..2..0...4..2..", 0.6, 0.1), \midBusy, ~ce.seqFigure(".4...4.4....4..4", 0.55, 0.1)
].pairsDo { |name, rows| ~ce.performSeqProfiles[name] = (seed: 19, variation: 1, hits: rows) };
// the written patterns of each target; the first one plays when its pad is switched on, so it is never the empty one
~ce.seqBankNames = (kick: [\kick], ghost: [\ghost4, \ghost34, \ghost3, \ghostOff],
	sub: [\subStraight, \subFifth, \subThird, \subSyncopated],
	hat: [\hat, \hatGroove, \hatSparse, \hatOffbeat, \hatEighths], openHat: [\openStraight, \openGroove, \openSparse, \openOffbeat],
	shaker: [\shakeStraight, \shakeGroove, \shakeSparse, \shakeOffbeat],
	percLow: [\lowStraight, \lowGroove, \lowSparse, \lowOffbeat], percMid: [\midStraight, \midGroove, \midSparse, \midOffbeat],
	bass: [\bass]);
// a target's own name in seqBankNames plays from the plain profile when no bank is set up (other tracks' frames)
~ce.seqBankNames.keysValuesDo { |target, names|
	~ce.performSeqProfiles[target] ?? { ~ce.performSeqProfiles[target] = ~ce.performSeqProfiles[names[0]] } };
// a step added by a tap on an empty step
~ce.performSeqProfiles[\kick][\anchor] = (degree: 0, vel: 1, hold: 1, at: 0);
~ce.performSeqProfiles[\ghost4][\anchor] = (degree: 0, vel: 1, hold: 1, at: 0);
~ce.performSeqProfiles[\subStraight][\anchor] = (degree: 0, vel: 1, hold: 2, at: 0);

// sets up a column's bank; `own` = the stored patterns of its target (place → pattern), from the file
~ce.seqBankInit = { |self, col, profile, own|
	var state = self.performSeqState(col), stored = nil ! self.seqBankPlaces;
	// bass keeps its Density and Variation knobs; every other target plays its rows as written
	var fixed = profile != \bass;
	self.seqBankNames[profile].do { |name, i|
		stored[i] = (preset: 0, controls: (), steps: (), rows: self.performSeqProfiles[name][\hits], written: true,
			fixed: fixed) };
	(own ? ()).keysValuesDo { |key, saved| var place = key.asString.asInteger;
		// a place the track has taken since: the next empty one
		if(place >= 0 and: { stored[place].notNil }) {
			place = (place..(self.seqBankPlaces - 1)).detect { |i| stored[i].isNil and: { own[i.asString.asSymbol].isNil } } ? self.seqBankPlaces };
		if(place < self.seqBankPlaces and: { place >= 0 }) {
			stored[place] = self.seqBankRead(saved).putAll((fixed: fixed, written: false)) } };
	state[\bank] = true;
	state[\stored] = stored;
	state[\variants] = stored.collect { |p| p !? { self.performSeqRecipeCopy(p) } };
	state[\variant] = 0;
	state.removeAt(\wantedVariant);
	self.seqBankCancel(col);
	state[\redo] = true
};
// a pattern as JSON gives it back (numbers may come as strings)
~ce.seqBankRead = { |self, saved|
	var controls = (), steps = ();
	(saved[\controls] ? ()).keysValuesDo { |key, value|
		if(self.performSeqEditKeys.includes(key)) { controls[key] = value.asString.asFloat.clip(0, 1) } };
	(saved[\steps] ? ()).keysValuesDo { |key, value| steps[key] = value.asString.asInteger.clip(0, 1) };
	(preset: 0, controls: controls, steps: steps, rows: (saved[\rows] ? []).collect { |row|
		var r = row.collect { |x| x !? { x.asString.asFloat } }; r[0] = r[0].asInteger.clip(0, 15); r })
};
~ce.seqBankUsed = { |self, col| var state = self.performSeqState(col);
	(0..(self.seqBankPlaces - 1)).select { |i| state[\variants][i].notNil } };
// the place that plays, or takes over at the bar line
~ce.seqBankQueued = { |self, col| var state = self.performSeqState(col); state[\wantedVariant] ? state[\variant] ? 0 };
// the place the grid shows: a browsed one (not playing until it is confirmed), else the one that plays
~ce.seqBankPlace = { |self, col| self.performSeqState(col)[\browsing] ?? { self.seqBankQueued(col) } };
~ce.seqBankDirty = { |self, col, place|
	var state = self.performSeqState(col), i = place ?? { self.seqBankPlace(col) };
	var working = state[\variants][i], stored = state[\stored][i];
	// a suggestion (suggest.scd) is always something to store
	working.notNil and: { i >= self.seqBankPlaces or: { working[\controls] != stored[\controls] }
		or: { working[\steps] != stored[\steps] } }
};
// What the grid shows can differ from what plays: another place (state[\browsing]), or an edit (state[\draft], a copy of
// the shown place's pattern). Both wait for seqBankConfirm (the Send buttons).
~ce.seqBankPending = { |self, col| var state = self.performSeqState(col); state[\browsing].notNil or: { state[\draft].notNil } };
// Show another pattern without playing it; an edit that was not applied is dropped
~ce.seqBankBrowse = { |self, col, place|
	var state = self.performSeqState(col);
	if(place != self.seqBankPlace(col)) { state.removeAt(\draft) };
	state[\browsing] = if(place != self.seqBankQueued(col)) { place }
};
// change the shown pattern: edit.(recipe) changes a copy; an edit taken back leaves nothing to apply
~ce.seqBankEdit = { |self, col, edit|
	var state = self.performSeqState(col), playing = state[\variants][self.seqBankPlace(col)];
	var draft = state[\draft] ?? { self.performSeqRecipeCopy(playing) };
	edit.(draft);
	state[\draft] = if((draft[\controls] != playing[\controls]) or: { draft[\steps] != playing[\steps] }) { draft }
};
// back to the pattern that plays
~ce.seqBankCancel = { |self, col| var state = self.performSeqState(col); state.removeAt(\browsing); state.removeAt(\draft) };
// play what the grid shows from the next bar; true if there was something to confirm
~ce.seqBankConfirm = { |self, col|
	var state = self.performSeqState(col), pending = self.seqBankPending(col), place = self.seqBankPlace(col), queued = state[\wantedVariant];
	if(pending) {
		// a pattern that still waited for the bar line gives way, without its edits
		if(queued.notNil and: { queued != place }) { state[\stored][queued] !? { |p| state[\variants][queued] = self.performSeqRecipeCopy(p) } };
		state.removeAt(\draft) !? { |draft| state[\variants][place] = draft };
		state.removeAt(\browsing);
		self.performSeqSelectVariation(col, place) };
	pending
};
// show the next (dir 1) or previous (-1) pattern; from a suggestion, the next suggestion
~ce.seqBankStep = { |self, col, dir|
	var used = if(self.seqBankSuggested(col) and: { self.seqBankSet(col).isNil } and: { self.isFeedbackPlace(self.seqBankPlace(col)).not }) { self.suggestPlaces(col) } { self.seqBankUsed(col) };
	// from a set's pattern or a compared one (feedback.scd): on from the stored one the sound came from
	var now = used.indexOf(self.seqBankPlace(col)) ?? { used.indexOf(self.performSeqState(col)[\suggestHome]) } ? 0;
	self.seqBankBrowse(col, used.wrapAt(now + dir))
};
// something to store: an edit on the grid, one that plays already, or a suggestion (suggest.scd)
~ce.seqBankStorable = { |self, col| var state = self.performSeqState(col), stored = state[\stored][self.seqBankPlace(col)];
	var shown = self.performSeqDraft(col);
	self.seqBankSuggested(col) or: { shown[\controls] != stored[\controls] } or: { shown[\steps] != stored[\steps] } };
// Store the edited pattern in the next empty place. An edit that plays already plays on from there, and the pattern it
// started from returns to its stored form; an edit not sent yet still waits to be sent.
// Returns the new place, nil when there is nothing to store or every place is full.
~ce.seqBankStore = { |self, col|
	var state = self.performSeqState(col), from = self.seqBankPlace(col), draft = state[\draft];
	var to = (0..(self.seqBankPlaces - 1)).detect { |i| state[\stored][i].isNil };
	if(to.notNil and: { self.seqBankStorable(col) }) {
		var copy = self.performSeqRecipeCopy(draft ? state[\variants][from]).put(\written, false);
		state[\stored][to] = copy;
		state[\variants][to] = self.performSeqRecipeCopy(copy);
		if(self.seqBankPending(col)) { self.seqBankCancel(col); state[\browsing] = to } {
			state[\variants][from] = self.performSeqRecipeCopy(state[\stored][from]);
			if(state[\wantedVariant].notNil) { state[\wantedVariant] = to } { state[\variant] = to } };
		to
	}
};
// true if one of the player's own patterns took the edit
~ce.seqBankOverwrite = { |self, col|
	var state = self.performSeqState(col), i = self.seqBankPlace(col), draft = state[\draft];
	if(self.seqBankStorable(col) and: { state[\stored][i][\written] != true }) {
		state[\stored][i] = self.performSeqRecipeCopy(draft ? state[\variants][i]);
		// a pattern that does not play takes it at once; the one that plays, when it is sent
		if(draft.notNil and: { state[\browsing].notNil }) { state[\variants][i] = state.removeAt(\draft) };
		true } { false }
};
~ce.seqBankRevert = { |self, col|
	var state = self.performSeqState(col), i = self.seqBankPlace(col);
	state[\variants][i] = self.performSeqRecipeCopy(state[\stored][i]);
	state[\redo] = true
};
// the player's own patterns of a column, place → pattern
~ce.seqBankOwn = { |self, col| var state = self.performSeqState(col), out = ();
	state[\stored].do { |p, i| if(p.notNil and: { p[\written] != true }) {
		out[i.asString.asSymbol] = (rows: p[\rows], controls: p[\controls], steps: p[\steps]) } };
	out
};
// the playing place and its unsaved edit, for a saved track state (an edit of any other pattern ends at the bar line)
~ce.seqBankSnapshot = { |self, col| var drafts = (), i = self.seqBankQueued(col);
	// a suggestion is gone after a reload: the stored pattern it started from
	if(i >= self.seqBankPlaces) { i = self.performSeqState(col)[\suggestHome] ? 0 };
	if(self.seqBankDirty(col, i)) { var p = self.performSeqState(col)[\variants][i];
		drafts[i.asString.asSymbol] = (controls: p[\controls], steps: p[\steps]) };
	(selected: i, drafts: drafts)
};
~ce.seqBankRestore = { |self, col, saved|
	var state = self.performSeqState(col), selected = (saved[\selected] ? 0).asString.asInteger;
	(saved[\drafts] ? ()).keysValuesDo { |key, draft| var p = state[\variants][key.asString.asInteger];
		p !? { var read = self.seqBankRead(draft); p[\controls] = read[\controls]; p[\steps] = read[\steps] } };
	if(state[\variants][selected].notNil) { state[\variant] = selected };
	state.removeAt(\wantedVariant);
	self.seqBankCancel(col);
	state[\redo] = true
};
// the 16th k of a banked column: a queued pattern or an applied edit takes over at the bar line. The pattern
// that was left goes back to its stored form: only Store keeps an edit
~ce.seqBankHits = { |self, col, k, profile|
	var state = self.performSeqState(col), bar = (k / 16).floor.asInteger, newBar = state[\bar] != bar, wanted;
	if(newBar) { wanted = state.removeAt(\wantedVariant); wanted !? { var left = state[\variant] ? 0;
		if(left != wanted) { state[\stored][left] !? { |p| state[\variants][left] = self.performSeqRecipeCopy(p) } };
		state[\variant] = wanted } };
	if(newBar or: { state[\redo] == true }) {
		var recipe = state[\variants][state[\variant]];
		var controls = self.performSeqEditDefaults.copy.putAll(recipe[\controls]);
		state[\redo] = false;
		state[\bar] = bar;
		state[\phrase] = self.performSeqRender(col, profile, bar, recipe);
		state[\clockPhrase] = self.performSeqClockPhrase(state[\phrase], bar, controls)
	};
	wanted !? { self[\performSeqChanged] !? { |changed| changed.(self, col, \variation) } };
	state[\clockPhrase][k % 16]
};
)
