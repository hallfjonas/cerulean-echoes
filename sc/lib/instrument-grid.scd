// The Launchpad side of an instrument with "seqGrid": true (021; sc/lib/seqbank.scd is its pattern bank). Rows 7 and 8
// always show the 16 steps of the targeted sound (inst[\target]: the pad tapped last): a sequencer target's pattern,
// else the steps it last played, dimmed. Top buttons 1 / 2 show the target's next / previous pattern
// without playing it; the side buttons send, cancel and store it (instGridSides).
(
~ce.instGrid = { |self| self.track !? { |t| t[\seqGrid] } ? false };
~ce.instTarget = { |self| self.track.inst[\target] };
~ce.instSeqVariants = { |self| self.track.inst.columns.collect { |c| c[\variants] }.flatten.select { |v| v[\seqProfile].notNil } };
// its steps are the sequencer's (not while a new sound plays on its pad, feedback-sounds.scd)
~ce.instSequenced = { |self, v| v[\seqProfile].notNil and: { v[\guest].isNil } };
~ce.instBankFile = { |self| self[\seqBankFile] ?? { self.track[\seqBankFile] } };
~ce.instBankLoad = { |self| var path = self.instBankFile, saved;
	if(path.notNil and: { File.exists(path) }) {
		{ saved = self.readJSON(path) }.try { |e| ("Stored patterns not read: " ++ path ++ " " ++ e.errorString).warn } };
	self.instSeqVariants.do { |v| var stem = self.instStem(v);
		self.seqBankInit(stem, v[\seqProfile], saved !? { (saved[\targets] ? ())[self.instVariantId(v)] }) }
};
~ce.instBankSave = { |self| var path = self.instBankFile, targets = ();
	path !? {
		self.instSeqVariants.do { |v| var own = self.seqBankOwn(self.instStem(v));
			if(own.notEmpty) { targets[self.instVariantId(v)] = own } };
		File.use(path, "w", { |f| f.write(self.toJSON((format: 1, targets: targets))) }) }
};
// after the instrument's build: banks, the kick's and ghost's hits, the fill's sound silent, the running light
~ce.instGridBuild = { |self, t|
	var kick = t.inst.columns.collect { |c| c[\variants] }.flatten.detect { |v| v[\seqProfile] == \kick };
	var frame = t[\frame], step = frame[\instStep];
	self.instBankLoad;
	self.instSeqVariants.do { |v| var stem = self.instStem(v), profile = v[\seqProfile];
		if(profile == \ghost) { stem[\seqHits] = { |k| self.performSeqHits(stem, k, \ghost) } };
		if(profile == \sub) { stem[\seqHits] = { |k| var phrase = self.performSeqHits(stem, k, \sub);
			// one note at a time: a hit ends where the next one starts
			if(phrase.notEmpty) { var bar = self.performSeqState(stem)[\clockPhrase], step = (k % 16).asInteger;
				var gap = (1..16).detect { |i| bar.wrapAt(step + i).notEmpty };
				phrase = phrase.collect { |hit, i| var next = phrase[i + 1];
					hit.copy.put(\gap, if(next.notNil) { next[\at] } { gap + bar.wrapAt(step + gap)[0][\at] } - hit[\at]) } };
			phrase } };
		if(profile == \kick) {
			var hits = { |k| var h = self.performSeqHits(stem, k, \kick);
				if(h.isEmpty and: { t.inst[\double] == true } and: { k % 2 == 0 }) {
					[self.performSeqProfiles[\kick][\anchor]] } { h } };
				// a sub plays: the kicks leave the low end to it
				stem[\shortTail] = { self.instSubOn };
			stem[\seqHits] = hits;
			// the twin (the 909 kick) plays the same hits
			v[\twin] !? { |slot| var twin = t.columns[slot];
				twin[\stemCode] = { |col, k| hits.(k).collect { |hit|
					(at: hit[\at], dur: if(self.instSubOn) { 1 } { if(t.inst[\double] == true) { 2 } { 4 } }, t: k / 16, note: 0, vel: hit[\vel]) } } } }
	};
	self.instSetsStart;
	t.inst[\target] = kick ?? { self.instSeqVariants.first };
	t.inst.fillSlot !? { |slot| var cc = self.slotCCs(slot);
		self.onCC(cc[\fader], { |x, send| t.backing[slot].refreshStates(send) });
		self.setCC(cc[\fader], 0, { |m| }) };
	step !? { frame[\instStep] = { |f, track, k| self.instGridTick(track, k); step.value(f, track, k) } }
};
// a sub is on and heard. The kick's tail (C2) and the sub (F1) at one level flutter some 20 times a second, so the kicks
// are short then (bass-kick.scd, the 909 kick's length above)
~ce.instSubOn = { |self| var t = self.track;
	['1:3', '2:7'].any { |slot| var v = t.inst.bySlot[slot];
		v.notNil and: { v[\seqProfile] == \sub or: { v[\name] == "pump sub" } } and: { self.instOn(v) } and: { self.val(self.slotCCs(slot)[\fader]) > 0.01 } } };
// every 16th: queued patterns take over also on silent sounds, and the running light moves
~ce.instGridTick = { |self, t, k|
	if(self.track === t) {
		t.inst[\step] = (k % 16).asInteger;
		if((k % 16) == 0) { self.instSeqVariants.do { |v|
			self.performSeqHits(self.instStem(v), k, v[\seqProfile]) } };
		// the compared pads show which one took over
		if((k % 16) == 0 and: { self.feedbackOpen.notNil }) {
			SystemClock.sched(self.server !? { self.server.latency } ? 0.2, { if(self.track === t) { self.lpRepaint }; nil }) };
		if(self.lcFeedback != false) {
			SystemClock.sched(self.server !? { self.server.latency } ? 0.2, { if(self.track === t) { self.lpPaint }; nil }) } }
};
~ce.instSetTarget = { |self, v|
	var t = self.track;
	// while Seq is on, the grid and the LC's pattern knobs stay on one sequenced pad: any other pad only plays
	if(self.instSeqMode.not or: { self.instSequenced(v) }) {
		t.inst[\target] = v;
		if(self.instSeqMode) { self.instSeqFocus(t, v) };
		self.lpRepaint }
};
~ce.instGridStep = { |self, step|
	var v = self.instTarget;
	if(self.instSequenced(v).not) { self.status(v[\name], "no sequencer") } {
		self.performSeqStep(self.instStem(v), v[\seqProfile], step);
		if(self.instSeqMode) { self.instEditRefresh((1..8)) } { self.lpRepaint };
		self.drumFeedback }
};
// Active changes: a pad whose grid shows something else than what plays, another pattern or an edit (a sound without a
// sequencer: v[\browsing], its stem's pattern). A change stays active, whatever pad is on the grid, until it is sent
// (from the next bar) or cancelled.
~ce.instPending = { |self, v|
	if(self.instSequenced(v)) { self.seqBankPending(self.instStem(v)) } { v[\browsing].notNil } };
~ce.instPendingAll = { |self| self.track.inst.columns.collect { |c| c[\variants] }.flatten.select { |v| self.instPending(v) } };
~ce.instCancel = { |self, v|
	if(self.instSequenced(v)) { self.seqBankCancel(self.instStem(v)) } { v.removeAt(\browsing) } };
~ce.instSend1 = { |self, v| var stem = self.instStem(v);
	self.instSetChords(v);
	if(self.instSequenced(v)) { self.seqBankConfirm(stem); self.seqBankLabel(self.seqBankPlace(stem), stem) ++ " (next)" } {
		var i = v.removeAt(\browsing); stem[\patLatch].pending = i; stem[\stem][\patterns][i][\label] ++ " (next)" } };
~ce.instGridPending = { |self| self.instPending(self.instTarget) };
// the pattern buttons on the right, by position: send, send all, cancel, store. With Shift, 3-5 keep the frame's jobs.
~ce.instGridSides = ().putPairs([3, "send", 4, "send all", 5, "cancel", 8, "store"]);
~ce.instGridSideOwn = { |self, n| self.instGridSides[n].notNil and: { n == 8 or: { self.track.inst[\shift] != true } } };
// dir 1: show the next pattern, -1: the previous one. A sound without a sequencer steps its stem's own patterns.
~ce.instGridPattern = { |self, dir|
	var v = self.instTarget, stem = self.instStem(v), count, shown = { |label|
		self.status(v[\name], label ++ if(self.instGridPending) { ": not sent" } { "" }) };
	case
	{ self.instSequenced(v) } {
		self.seqBankStep(stem, dir);
		shown.(self.seqBankLabel(self.seqBankPlace(stem), stem)) }
	{ v[\guest].isNil and: { stem.notNil } and: { stem[\patLatch].notNil } } {
		// without the ones compared (feedback.scd)
		count = v[\feedbackFrom] ?? { stem[\stem][\patterns].size };
		if(count > 1) {
			var queued = stem[\patLatch].pending, i = ((v[\browsing] ? queued).min(count - 1) + dir) % count;
			v[\browsing] = if(i != queued) { i };
			shown.(stem[\stem][\patterns][i][\label]) } };
	if(self.instSeqMode) { self.instEditRefresh((1..8)) } { self.lpRepaint };
	self.uiPush
};
// A pattern button pressed (down) or let go; false: not one of them. Send (Send A on the Launchpad X): the target's change.
// Send all (Send B): every active change. Cancel (Stop Clip): the target's change; held with none, an edit that plays but
// is not stored goes. Store (Record Arm): what the grid shows as a new pattern, with Shift over your own pattern.
~ce.instGridSide = { |self, n, down|
	var inst = self.track.inst, v = self.instTarget, stem = self.instStem(v), all, place, done = true;
	case
	{ n == 5 and: { down.not } } {
		inst.removeAt(\cancelAt) !? { |at|
			if((Main.elapsedTime - at) >= self.lpHoldSeconds and: { self.instSequenced(v) } and: { self.seqBankDirty(stem) }) {
				self.seqBankRevert(stem); self.status(v[\name], "edit dropped") } } }
	{ self.instGridSideOwn(n).not } { done = false }
	{ down.not } { }
	{ n == 3 } { self.status(v[\name], if(self.instPending(v)) { self.instSend1(v) } { "nothing to send" }) }
	{ n == 4 } { all = self.instPendingAll; all.do { |x| self.instSend1(x) };
		self.status("all pads", "% sent (next)".format(all.size)) }
	{ n == 5 } { if(self.instPending(v)) { self.instCancel(v); self.status(v[\name], "change cancelled") } {
		inst[\cancelAt] = Main.elapsedTime } }
	{ self.instSequenced(v).not or: { self.seqBankStorable(stem).not } } { self.status(v[\name], "nothing to store") }
	{ inst[\shift] == true } {
		if(self.seqBankOverwrite(stem)) { self.instBankSave; self.status(v[\name], "pattern overwritten") }
			{ self.status(v[\name], "the track's pattern stays") } }
	{ place = self.seqBankStore(stem);
		if(place.isNil) { self.status(v[\name], "all 16 places full") } {
			self.instBankSave; self.status(v[\name], "stored as pattern %".format(place + 1)) } };
	if(done) {
		if(self.instSeqMode) { self.instEditRefresh((1..8)) } { self.lpRepaint };
		self.drumFeedback; self.uiPush };
	done
};
// the 16 steps of the target: [on, …] and whether they can be edited
~ce.instGridSteps = { |self|
	var v = self.instTarget, stem = self.instStem(v);
	if(self.instSequenced(v)) { self.performSeqPreview(stem, v[\seqProfile]).collect(_.notEmpty) }
		{ (0..15).collect { |i| (v[\played] ? [])[i] == true } }
};
~ce.instGridView = { |self|
	var v = self.instTarget, stem = self.instStem(v), seq = self.instSequenced(v);
	var used = if(seq) { self.seqBankUsed(stem) } { [0] }, place = if(seq) { self.performSeqState(stem)[\variant] } { 0 };
	(grid: true, name: self.instPadName(v), col: v[\ci] + 1, row: self.feedbackRow(v) ?? { self.track.inst.columns[v[\ci]][\variants].indexOf(v) + 1 },
		editable: seq, dirty: seq and: { self.seqBankStorable(stem) },
		variation: place, pending: if(seq) { self.performSeqState(stem)[\wantedVariant] },
		apply: self.instGridPending, browsing: if(seq) { self.performSeqState(stem)[\browsing] },
		variations: (0..(self.feedbackFirst + self.feedbackPlaces - 1)).collect { |i| self.seqBankLabel(i, if(seq) { stem }) },
		steps: self.instGridSteps)
};
// rows 7 and 8 (pulsing: not what plays), the pads with an active change (pulsing), the target's pad (white), the pattern
// buttons on top and at the side (send, send all pulse while there is something to send; store flashes: an edit to store)
~ce.instGridLeds = { |self, leds|
	var t = self.track, v = self.instTarget, colour = self.instColours[v[\ci]], seq = self.instSequenced(v);
	var pending = self.instGridPending, all = self.instPendingAll;
	var pad = { |x| self.lpNote(t.inst.columns[x[\ci]][\variants].indexOf(x) + 1, x[\ci] + 1) };
	var side = { |n, led| if(self.instGridSideOwn(n)) { leds[self.lpCC(\side, n)] = led } };
	if(self.instBankMode.not) {
		self.instGridSteps.do { |on, i|
			leds[self.lpNote((i div: 8) + 7, (i % 8) + 1)] = [case
				// the running light: on a device only (the Live page is not redrawn every 16th)
				{ i == t.inst[\step] and: { self.lpOuts.notEmpty } } { if(on) { 3 } { 2 } }
				{ on } { colour[seq.binaryValue] }
				{ seq } { 1 }
				{ 0 }, if(on and: { seq and: pending }) { 2 } { 0 }] } };
	all.do { |x| leds[pad.(x)] = [self.instColours[x[\ci]][self.instOn(x).binaryValue], 2] };
	leds[pad.(v)] = [if(self.instOn(v)) { 3 } { 2 }, if(pending) { 2 } { 0 }];
	[1, 2].do { |n| leds[self.lpCC(\top, n)] = [self.instColours[7][0], 0] };
	side.(3, if(pending) { [21, 2] } { [23, 0] });
	side.(4, if(all.notEmpty) { [21, 2] } { [23, 0] });
	side.(5, [if(pending) { 5 } { 7 }, 0]);
	side.(8, if(seq and: { self.seqBankStorable(self.instStem(v)) }) { [5, 1] } { [7, 0] });
	if(self.instSuggests(v)) {
		leds[self.lpCC(\top, 7)] = [self.instColours[7][self.seqBankSuggested(self.instStem(v)).binaryValue], 0] };
	self.instSetLeds(leds);
	self.feedbackLeds(leds);
	leds
};
)
