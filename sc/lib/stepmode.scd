// Step mode on the Launch Control (docs/features/texture-machine.md, "Step mode on the Launch Control"): the LC's 16
// column buttons are the 16 steps of one drum voice, top row 1-8, bottom row 9-16. An instrument opts in with
//   "stepVoices": ["1:1", …]   the slots Track ◀ ▶ steps through; each needs a variant with a seqProfile
// Page ▲ turns the mode on, Page ▼ off (Launchpad top 7 toggles it, top 8 = next voice). Tap a step: on / off, from the
// next bar. The three knobs of the voice's column are Density, Variation and Length; while steps are held they are those
// steps' Volume, Chance and Roll. Every other knob and all faders stay as they are. Held Solo/Arm and Mute/Select
// keep their column buttons. The steps are the ones of the Launchpad's Seq grid (performseq.scd).
// Button LEDs: the column's colour, bright = plays, dim = silent, dark = beyond the length, white = the playhead.
(
~ce.stepState = { |self| self.track !? { |t| t[\inst] !? { |i| i[\step] } } };
~ce.stepOn = { |self| (self.stepState !? { |s| s[\on] }) ? false };
~ce.stepVariant = { |self| self.stepState !? { |s| s[\voices][s[\voice]] } };
~ce.stepStem = { |self| self.instStem(self.stepVariant) };
~ce.stepColumn = { |self, c| self.stepOn and: { self.stepVariant[\ci] == (c[\n] - 1) } };
~ce.stepNames = [["Density", "Variation", "Length"], ["Volume", "Chance", "Roll"]];
~ce.stepHeld = { |self| self.stepState[\held].keys.asArray.sort };
~ce.stepKnobName = { |self, k| self.stepNames[self.stepHeld.notEmpty.binaryValue][k - 1] };

// Density and Variation are the stem's own knobs where it has them, so they stay one value with the column's knobs
~ce.stepControl = { |self, k| var v = self.stepVariant, stem = self.stepStem, controls = self.performSeqDraft(stem)[\controls];
	var seq = { |key| (seq: stem, key: key) };
	switch(k,
		1, { if(controls[\activity].notNil) { seq.(\activity) } { self.instControlOf(v, \density) ?? { seq.(\activity) } } },
		2, { self.instControlOf(v, \variation) ?? { seq.(\humanize) } },
		3, { seq.(\loopLength) }) };
~ce.stepValue = { |self, k| var held = self.stepHeld;
	if(held.isEmpty) { self.instControlValue(self.stepControl(k)) } {
		self.performSeqLockValue(self.stepStem, self.stepVariant[\seqProfile], held[0], self.performSeqLockKeys[k - 1]) } };
~ce.stepTurn = { |self, k, value, send| var held = self.stepHeld, state = self.stepState;
	if(held.isEmpty) { self.instWriteControl(self.stepControl(k), value, send) } {
		held.do { |step| state[\held][step][\used] = true;
			self.performSeqLock(self.stepStem, self.stepVariant[\seqProfile], step, self.performSeqLockKeys[k - 1], value) } };
	self.stepShow; self.lpRepaint; self.uiPush };

// The mode, the voice
~ce.stepRefresh = { |self, columns| columns.do { |n| self.instShow(self.track.inst.columns[n - 1], false); self.instLcNames(n) };
	self.stepShow; self.lpRepaint; self.uiPush };
~ce.stepSet = { |self, on| var s = self.stepState, inst = self.track.inst;
	if(s.notNil and: { s[\on] != on }) {
		if(on) {
			if(self.instSeqMode) { self.instToggleSeq(self.track) };
			inst[\editing] !? { |p| self.instEndEdit(self.track, p) } };
		s[\held] = (); s[\on] = on; s[\head] = nil;
		self.status("Steps", if(on) { self.stepVariant[\name] } { "off" });
		self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on and: { self.drumRole(uid).not }) { self.dawRepaint(uid) } };
		self.stepRefresh([self.stepVariant[\ci] + 1]);
		// a colour still on its way to a button when the mode began must not stay
		if(on and: { self.server.isKindOf(Server) }) { SystemClock.sched(0.2, { self.stepShow(true); nil }) } } };
~ce.stepVoice = { |self, dir| var s = self.stepState, was;
	if(self.stepOn) {
		was = self.stepVariant[\ci] + 1;
		s[\held] = (); s[\head] = nil;
		s[\voice] = (s[\voice] + dir) % s[\voices].size;
		self.status("Steps", self.stepVariant[\name]);
		self.stepRefresh([was, self.stepVariant[\ci] + 1].asSet.asArray) } };

// A column button (CC 37-52, from a device or the Live page). True: it was a step.
~ce.stepTakes = { |self, cc, v| var s = self.stepState, step = cc - 37, press;
	case
	{ s.isNil or: { cc < 37 } or: { cc > 52 } } { false }
	{ v > 0.5 } { if(s[\on]) {
		if(s[\held][step].isNil) { s[\held][step] = (at: Main.elapsedTime, used: false); self.stepRefresh([self.stepVariant[\ci] + 1]) };
		true } { false } }
	{ press = s[\held].removeAt(step); press.isNil } { false }
	{ if(press[\used].not and: { (Main.elapsedTime - press[\at]) < self.lpHoldSeconds }) {
			self.performSeqTap(self.stepStem, self.stepVariant[\seqProfile], step) };
		self.stepRefresh([self.stepVariant[\ci] + 1]);
		true } };

// The 16 steps as they will play from the next bar, and the length
~ce.stepView = { |self| var stem = self.stepStem, draft = self.performSeqDraft(stem);
	(steps: self.performSeqPreview(stem, self.stepVariant[\seqProfile]).collect(_.notEmpty),
		length: self.performSeqLength(draft[\controls])) };
~ce.stepUi = { |self| if(self.stepOn) { var view = self.stepView;
	(name: self.stepVariant[\name], column: self.stepVariant[\ci] + 1, steps: view[\steps], length: view[\length],
		held: self.stepHeld) } };

// LEDs and screen of every Launch Control but the Drums one
~ce.stepShow = { |self, all = false| if(self.stepOn) { var view = self.stepView, s = self.stepState;
	s[\view] = view;
	self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on and: { self.drumRole(uid).not }) {
		if(all) { st.stepLed = nil };
		self.stepLeds(st, view); self.surfScreen(st) } } } };
~ce.stepLeds = { |self, st, view| var head = self.stepState[\head], colour = self.instColours[self.stepVariant[\ci]];
	st.stepLed = st.stepLed ?? { nil ! 16 };
	16.do { |i| var c = case { i == head } { 3 } { i >= view[\length] } { 0 } { colour[view[\steps][i].binaryValue] };
		if(st.stepLed[i] != c) { st.stepLed[i] = c; self.dawSend(st, { st.out.control(0, 37 + i, c) }) } } };
// the playhead, when the 16th sounds (called for every 16th of every sequenced stem, performseq.scd)
~ce.stepHead = { |self, col, k|
	if(self.server.isKindOf(Server) and: { self.stepOn } and: { self.stepStem === col }) { var at = self.performSeqPosition(col, k);
		SystemClock.sched(self.server.latency ? 0, { var s = self.stepState;
			if(self.stepOn and: { self.stepStem === col } and: { s[\view].notNil }) { s[\head] = at;
				self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on and: { self.drumRole(uid).not }) { self.stepLeds(st, s[\view]) } } };
			nil }) } };

// At load (instrument.scd): the hooks of a track with stepVoices
~ce.stepInit = { |self, track, slots|
	var setCC = self[\setCC], dawButton = self[\dawButton], surfLeds = self[\surfLeds], topLed = self[\dawTopLed], screen = self[\surfScreen];
	var colName = self[\colName], columnButton = self[\surfColumnButton], mine = { |s, uid| s.track === track and: { s.stepOn } and: { s.drumRole(uid).not } };
	track.inst[\step] = (on: false, voice: 0, held: (),
		voices: slots.collect { |slot| track.inst.bySlot[slot.asSymbol] }.select { |v| v.notNil and: { v[\seqProfile].notNil } });
	if(track.inst[\step][\voices].isEmpty) { track.inst.removeAt(\step) } {
		self.setCC = { |s, cc, v, send, force = false|
			if(s.track === track and: { s.stepTakes(cc, v) }) { } { setCC.value(s, cc, v, send, force) } };
		self.dawButton = { |s, uid, num, val| var name = s.dawButtons[num];
			case
			{ s.track !== track or: { s.drumRole(uid) } } { dawButton.value(s, uid, num, val) }
			{ ['page-up', 'page-down'].includes(name) } { s.uiPress(name, (val > 0).binaryValue);
				if(val > 0) { s.stepSet(name == 'page-up') } }
			{ s.stepOn and: { ['track-left', 'track-right'].includes(name) } } { s.uiPress(name, (val > 0).binaryValue);
				if(val > 0) { s.stepVoice(if(name == 'track-right') { 1 } { -1 }) } }
			{ dawButton.value(s, uid, num, val) } };
		// a step's release is the step's, before the surface looks for a press it swallowed
		self.surfColumnButton = { |s, uid, num, val|
			if(val <= 0 and: { mine.(s, uid) } and: { s.stepTakes(num, 0) }) { true } { columnButton.value(s, uid, num, val) } };
		self.surfLeds = { |s, uid| surfLeds.value(s, uid);
			if(mine.(s, uid)) { s.lcDaw[uid] !? { |st| if(st.state == \on) { st.stepLed = nil; s.stepLeds(st, s.stepView) } } } };
		// the top buttons show steps, not their faders
		self.dawTopLed = { |s, st, k| if(mine.(s, st[\uid]).not) { topLed.value(s, st, k) } };
		self.surfScreen = { |s, st| if(mine.(s, st[\uid]).not or: { s.controlNow == \keyboard }) { screen.value(s, st) } {
			var view = s.stepView, lines = [s.stepVariant[\name], "steps", "length " ++ view[\length]];
			if(st.screen != lines and: { st.state == \on }) {
				s.dawSysex(st, [4, 0x35, 0x62]);
				lines.do { |l, i| s.dawText(st, 0x35, i, l.asString.keep(18)) };
				s.dawSysex(st, [4, 0x35, 0x7F]) };
			st.screen = lines } };
		self.colName = { |s, tags, m, col| if(s.track === track and: { s.stepOn } and: { s.stepVariant[\ci] == (col - 1) }) {
			s.stepVariant[\name] } { colName.value(s, tags, m, col) } } } };
)
