// The Launchpad side of an instrument with "seqGrid": true (021; sc/lib/seqbank.scd is its pattern bank). Rows 7 and 8
// always show the 16 steps of the targeted sound (inst[\target]: the pad tapped last): a sequencer target's pattern,
// else the steps it last played, dimmed. Top buttons 1 / 2 show the target's next / previous pattern
// without playing it; 6 (Capture, printed "Note") applies what the grid shows from the next bar, else it stores an edit.
(
~ce.instGrid = { |self| self.track !? { |t| t[\seqGrid] } ? false };
~ce.instTarget = { |self| self.track.inst[\target] };
~ce.instSeqVariants = { |self| self.track.inst.columns.collect { |c| c[\variants] }.flatten.select { |v| v[\seqProfile].notNil } };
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
			stem[\seqHits] = hits;
			// the twin (the 909 kick) plays the same hits
			v[\twin] !? { |slot| var twin = t.columns[slot];
				twin[\stemCode] = { |col, k| hits.(k).collect { |hit|
					(at: hit[\at], dur: if(t.inst[\double] == true) { 2 } { 4 }, t: k / 16, note: 0, vel: hit[\vel]) } } } }
	};
	t.inst[\target] = kick ?? { self.instSeqVariants.first };
	t.inst.fillSlot !? { |slot| var cc = self.slotCCs(slot);
		self.onCC(cc[\fader], { |x, send| t.backing[slot].refreshStates(send) });
		self.setCC(cc[\fader], 0, { |m| }) };
	step !? { frame[\instStep] = { |f, track, k| self.instGridTick(track, k); step.value(f, track, k) } }
};
// every 16th: queued patterns take over also on silent sounds, and the running light moves
~ce.instGridTick = { |self, t, k|
	if(self.track === t) {
		t.inst[\step] = (k % 16).asInteger;
		if((k % 16) == 0) { self.instSeqVariants.do { |v|
			self.performSeqHits(self.instStem(v), k, v[\seqProfile]) } };
		if(self.lcFeedback != false) {
			SystemClock.sched(self.server !? { self.server.latency } ? 0.2, { if(self.track === t) { self.lpPaint }; nil }) } }
};
~ce.instSetTarget = { |self, v|
	var t = self.track;
	// while Seq is on, the grid and the LC's pattern knobs stay on one sequenced pad: any other pad only plays
	if(self.instSeqMode.not or: { v[\seqProfile].notNil }) {
		// a pattern only looked at is gone when another pad becomes the target; an edit waits until the pad is back
		if(t.inst[\target] !== v) { var old = self.instTarget;
			if(old[\seqProfile].isNil or: { self.performSeqState(self.instStem(old))[\draft].isNil }) { self.instGridCancel } };
		t.inst[\target] = v;
		if(self.instSeqMode) { self.instSeqFocus(t, v) };
		self.lpRepaint }
};
~ce.instGridStep = { |self, step|
	var v = self.instTarget;
	if(v[\seqProfile].isNil) { self.status(v[\name], "no sequencer") } {
		self.performSeqStep(self.instStem(v), v[\seqProfile], step);
		if(self.instSeqMode) { self.instEditRefresh((1..8)) } { self.lpRepaint };
		self.drumFeedback }
};
// the grid shows something else than what plays: another pattern or an edit (a sound without a sequencer: v[\browsing], its stem's pattern)
~ce.instGridPending = { |self| var v = self.instTarget;
	if(v[\seqProfile].notNil) { self.seqBankPending(self.instStem(v)) } { v[\browsing].notNil } };
~ce.instGridCancel = { |self| self.instTarget !? { |v|
	if(v[\seqProfile].notNil) { self.seqBankCancel(self.instStem(v)) } { v.removeAt(\browsing) } } };
// Capture on another pattern or an edit: it plays from the next bar
~ce.instGridApply = { |self| var v = self.instTarget, stem = self.instStem(v);
	if(v[\seqProfile].notNil) { self.seqBankConfirm(stem); self.status(v[\name], self.seqBankLabel(self.seqBankPlace(stem)) ++ " (next)") } {
		v.removeAt(\browsing) !? { |i| stem[\patLatch].pending = i;
			self.status(v[\name], stem[\stem][\patterns][i][\label] ++ " (next)") } } };
// dir 1: show the next pattern, -1: the previous one. A sound without a sequencer steps its stem's own patterns.
~ce.instGridPattern = { |self, dir|
	var v = self.instTarget, stem = self.instStem(v), count, shown = { |label|
		self.status(v[\name], label ++ if(self.instGridPending) { ": Note applies" } { "" }) };
	case
	{ v[\seqProfile].notNil } {
		self.seqBankStep(stem, dir);
		shown.(self.seqBankLabel(self.seqBankPlace(stem))) }
	{ stem.notNil and: { stem[\patLatch].notNil } } {
		count = stem[\stem][\patterns].size;
		if(count > 1) {
			var queued = stem[\patLatch].pending, i = ((v[\browsing] ? queued) + dir) % count;
			v[\browsing] = if(i != queued) { i };
			shown.(stem[\stem][\patterns][i][\label]) } };
	if(self.instSeqMode) { self.instEditRefresh((1..8)) } { self.lpRepaint };
	self.uiPush
};
// Capture pressed (down) and let go. The grid differs from what plays: apply it, held = back to what plays. Else: held = drop the
// edit, with Shift = overwrite your own pattern, else store a new one
~ce.instGridCapture = { |self, down|
	var inst = self.track.inst, v = self.instTarget, stem = self.instStem(v);
	if(v[\seqProfile].notNil or: { self.instGridPending } or: { inst[\captureAt].notNil }) {
		if(down) { inst[\captureAt] = Main.elapsedTime } {
			inst.removeAt(\captureAt) !? { |at|
				case
				{ self.instGridPending } {
					if((Main.elapsedTime - at) >= self.lpHoldSeconds) { self.instGridCancel; self.status(v[\name], "pattern unchanged") }
						{ self.instGridApply } }
				{ v[\seqProfile].isNil } { }
				{ (Main.elapsedTime - at) >= self.lpHoldSeconds } {
					self.seqBankRevert(stem); self.status(v[\name], "edit dropped") }
				{ self.seqBankDirty(stem).not } { self.status(v[\name], "nothing to store") }
				{ inst[\shift] == true } {
					if(self.seqBankOverwrite(stem)) { self.instBankSave; self.status(v[\name], "pattern overwritten") }
						{ self.status(v[\name], "the track's pattern stays") } }
				{ var place = self.seqBankStore(stem);
					if(place.isNil) { self.status(v[\name], "all 16 places full") } {
						self.instBankSave; self.status(v[\name], "stored as pattern %".format(place + 1)) } };
				if(self.instSeqMode) { self.instEditRefresh((1..8)) } { self.lpRepaint };
				self.drumFeedback } } }
};
// the 16 steps of the target: [on, …] and whether they can be edited
~ce.instGridSteps = { |self|
	var v = self.instTarget, stem = self.instStem(v);
	if(v[\seqProfile].notNil) { self.performSeqPreview(stem, v[\seqProfile]).collect(_.notEmpty) }
		{ (0..15).collect { |i| (v[\played] ? [])[i] == true } }
};
~ce.instGridView = { |self|
	var v = self.instTarget, stem = self.instStem(v), seq = v[\seqProfile].notNil;
	var used = if(seq) { self.seqBankUsed(stem) } { [0] }, place = if(seq) { self.performSeqState(stem)[\variant] } { 0 };
	(grid: true, name: v[\name], col: v[\ci] + 1, row: self.track.inst.columns[v[\ci]][\variants].indexOf(v) + 1,
		editable: seq, dirty: seq and: { self.seqBankDirty(stem) },
		variation: place, pending: if(seq) { self.performSeqState(stem)[\wantedVariant] },
		apply: self.instGridPending, browsing: if(seq) { self.performSeqState(stem)[\browsing] },
		variations: (0..(self.seqBankPlaces + (2 * self.suggestCount) - 1)).collect { |i| self.seqBankLabel(i) },
		steps: self.instGridSteps)
};
// rows 7 and 8 (pulsing: not what plays), the target's pad (pulsing), the pattern buttons and Capture
// (pulsing: the grid differs from what plays, a press applies it; flashing: an applied edit to store)
~ce.instGridLeds = { |self, leds|
	var t = self.track, v = self.instTarget, colour = self.instColours[v[\ci]], seq = v[\seqProfile].notNil;
	var pending = self.instGridPending;
	var row = t.inst.columns[v[\ci]][\variants].indexOf(v) + 1;
	if(self.instBankMode.not) {
		self.instGridSteps.do { |on, i|
			leds[self.lpNote((i div: 8) + 7, (i % 8) + 1)] = [case
				// the running light: on a device only (the Live page is not redrawn every 16th)
				{ i == t.inst[\step] and: { self.lpOuts.notEmpty } } { if(on) { 3 } { 2 } }
				{ on } { colour[seq.binaryValue] }
				{ seq } { 1 }
				{ 0 }, if(on and: { seq and: pending }) { 2 } { 0 }] } };
	leds[self.lpNote(row, v[\ci] + 1)] = [colour[self.instOn(v).binaryValue], 2];
	[1, 2].do { |n| leds[self.lpCC(\top, n)] = [self.instColours[7][0], 0] };
	if(seq or: pending) {
		leds[self.lpCC(\top, 6)] = [23, if(pending) { 2 } { self.seqBankDirty(self.instStem(v)).binaryValue }] };
	if(self.instSuggests(v)) {
		leds[self.lpCC(\top, 7)] = [self.instColours[7][self.seqBankSuggested(self.instStem(v)).binaryValue], 0] };
	leds
};
)
