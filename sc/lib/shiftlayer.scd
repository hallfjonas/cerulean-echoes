// Shift layer of the Launch Control on an instrument (docs/features/texture-machine.md, "Shift"): while Shift is held, the
// three knobs of columns 1-7 are the second page of the column's active sound (stempages.scd: Strip, unless the stem names
// another group); let go: its own three again. In step mode (stepmode.scd) the voice's column has Swing, Accent and Rotate
// there. An instrument opts in with "shiftLayer": true, which gives backing and fx stems their page too. Pad voices have
// no second page: "-". The Launchpad's top 6 switches the layer on and off (for the mouse).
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
		self.lpRepaint; self.uiPush } };
~ce.shiftSlot = { |self, c| self.instLast(c) !? { |v| v[\slot] } };
~ce.shiftKnob = { |self, c, k| self.shiftSlot(c) !? { |slot| self.pageKnob(self.pageCol(slot), 2, k) } };
~ce.shiftName = { |self, c, k| self.shiftKnob(c, k) !? { |kn| kn[\label] } ? "-" };
~ce.shiftValue = { |self, c, k| if(self.shiftKnob(c, k).isNil) { 0 } { self.pageValue(self.shiftSlot(c), 2, k) } };
~ce.shiftTurn = { |self, c, k, v, send| self.shiftKnob(c, k) !? { self.setPage(self.pageId(self.shiftSlot(c), 2, k), v, send) } };
~ce.shiftInit = { |self, track| var dawShift = self[\dawShift];
	track.inst[\shiftLayer] = (on: false);
	self.dawShift = { |s, uid, down| dawShift.value(s, uid, down);
		if(s.track === track and: { s.drumRole(uid).not }) { s.shiftSet(down) } } };
)
