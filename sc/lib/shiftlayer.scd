// The second layer of the Launch Control's knobs on an instrument (docs/features/texture-machine.md, "Second layer"): the
// three knobs of columns 1-7 are the second page of the column's active sound (stempages.scd: Strip, unless the stem names
// another group). In step mode (stepmode.scd) the voice's column has Swing, Accent and Rotate there.
// The button is the Novation button (CC 104, next to Solo/Arm). Held: the layer is on while it is down. Tapped (no knob
// turned): it stays on until the next tap. Not Shift: while Shift is down the LC only shows a knob's value and sends nothing
// (Novation's user guide, "preview controls"). The button has no LED, so the LC's screen says "layer 2".
// An instrument opts in with "shiftLayer": true, which gives backing and fx stems their page too. Pad voices have no second
// page: "-". The Launchpad's top 6 (layer 2) switches the layer on and off (for the mouse).
(
~ce.shiftOn = { |self| (self.track !? { |t| t[\inst] !? { |i| i[\shiftLayer] !? { |s| s[\on] } } }) ? false };
~ce.shiftSet = { |self, on| var s = self.track !? { |t| t[\inst] !? { |i| i[\shiftLayer] } };
	var send = self.instSend, columns;
	if(s.notNil and: { s[\on] != on }) { s[\on] = on;
		// only the knobs: the faders and their pickup stay where they are
		columns = self.track.inst.columns.keep(7);
		self.instQuiet = true;
		protect { columns.do { |c| self.instDisplayValues(c).keep(3).do { |v, i| self.setCC(self.instKnobCC(c[\n], i + 1), v, send) } }
		} { self.instQuiet = false };
		columns.do { |c| self.instLcNames(c[\n]) };
		if(self.stepOn) { self.stepShow };
		self.lcDaw.do { |st| if(st.state == \on and: { self.drumRole(st[\uid]).not }) { self.surfScreen(st) } };
		self.lpRepaint; self.uiPush } };
~ce.shiftSlot = { |self, c| self.instLast(c) !? { |v| v[\slot] } };
~ce.shiftKnob = { |self, c, k| self.shiftSlot(c) !? { |slot| self.pageKnob(self.pageCol(slot), 2, k) } };
~ce.shiftName = { |self, c, k| self.shiftKnob(c, k) !? { |kn| kn[\label] } ? "-" };
~ce.shiftValue = { |self, c, k| if(self.shiftKnob(c, k).isNil) { 0 } { self.pageValue(self.shiftSlot(c), 2, k) } };
~ce.shiftTurn = { |self, c, k, v, send| self.shiftKnob(c, k) !? { self.setPage(self.pageId(self.shiftSlot(c), 2, k), v, send) } };
// a knob turned while the button is down: its release ends the layer
~ce.shiftUsed = { |self| self.track.inst[\shiftLayer] !? { |s| s[\used] = true } };
~ce.shiftButton = { |self, down| var s = self.track.inst[\shiftLayer];
	if(down) { s[\was] = s[\on]; s[\used] = false; s[\at] = Main.elapsedTime; self.shiftSet(true) } {
		if(s[\was] == true or: { s[\used] == true } or: { (Main.elapsedTime - (s[\at] ? 0)) >= self.lpHoldSeconds }) { self.shiftSet(false) } } };
~ce.shiftInit = { |self, track| var dawButton = self[\dawButton], screen = self[\surfScreen];
	track.inst[\shiftLayer] = (on: false);
	self.dawButton = { |s, uid, num, val|
		if(s.track === track and: { s.dawButtons[num] == 'small' } and: { s.drumRole(uid).not }) {
			s.uiPress('small', (val > 0).binaryValue); s.shiftButton(val > 0) } { dawButton.value(s, uid, num, val) } };
	self.surfScreen = { |s, st|
		if(s.track !== track or: { s.shiftOn.not } or: { s.drumRole(st[\uid]) } or: { s.controlNow == \keyboard }) { screen.value(s, st) } {
			var lines = [if(s.stepOn) { s.stepVariant[\name] } { track.name }, "layer 2", if(s.stepOn) { "1-4: pattern" } { "" }];
			if(st.screen != lines and: { st.state == \on }) {
				s.dawSysex(st, [4, 0x35, 0x62]);
				lines.do { |l, i| s.dawText(st, 0x35, i, l.asString.keep(18)) };
				s.dawSysex(st, [4, 0x35, 0x7F]) };
			st.screen = lines } } };
)
