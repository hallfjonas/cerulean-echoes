// Driver launchpad-x: a Novation Launchpad X in Programmer mode, on its "LPX MIDI" port. Facts from Novation's
// "Launchpad X Programmer's reference manual": the LPX MIDI interface serves Programmer mode (p. 6); the mode switch
// F0 00 20 29 02 0C 0E <1 | 0> F7 (Programmer | Live, p. 7); the layout (p. 10): the 8 × 8 pads send notes 11-88, the
// bottom row 11-18 and the top row 81-88, with velocity, a release as note-on velocity 0 (p. 6); the round buttons send
// CCs: the top row 91-98 (99 the logo), the right column 89, 79 … 19; LEDs (p. 13): a note-on (or CC) to the same number
// lights it, channel 1 static, 2 flashing, 3 pulsing, the velocity a colour of the palette (p. 12, 0 = off).
// On connect the engine switches the device to Programmer mode, quitting switches it back to Live mode. Muted runs
// (lcFeedback false: tests, agents) never switch and never light it.
// The engine counts pads by row from the TOP (row 1 = the top row, PRD coupled-instrument) and column 1-8. A track that
// plays the Launchpad has (sc/lib/instrument.scd):
//   lpPress: { |track, row, col, vel| }   a pad pressed (vel 0..1)        lpRelease: { |track, row, col| }
//   lpButton: { |track, where, n, down| }  a round button: where \top or \side, n 1-8 (side: from the top), down true/false
//   lpLeds: { |track| }                    → (note or cc number → [colour, channel 0 | 1 | 2]) every lit pad and button
//   lpFocus: { |track, row, col| }         the virtual Launchpad's right-click on a pad (OSC /ce/lp focus <note> 127)
//   lpCancel: { |track, row, col| }         clears a cancelled virtual pad gesture (OSC /ce/lp cancel <note> 0)
// The Live page's virtual Launchpad (sc/ui/instrument.html) sends the very same numbers through OSC /ce/lp (note | cc,
// number, value 0-127; ui.scd), so a real Launchpad drops in without changes.
(
~ce.lpOuts = ();     // uid of an LPX MIDI port → its MIDIOut (the device's LPX MIDI In)
~ce.lpLit = ();      // number → [colour, channel] as last sent to the devices
~ce.lpSysex = { |self, o, bytes| { o.sysex(Int8Array.newFrom([0xF0, 0, 0x20, 0x29, 2, 0x0C] ++ bytes ++ [0xF7])) }.try };
~ce.addDriver((name: 'launchpad-x', kind: \launchpad,
	portMatch: { |d, n| n.contains("LPX") and: { n.contains("DAW").not } },
	opened: { |d, ce, src|
		var to;
		if(ce.lcFeedback != false) {
			to = MIDIClient.destinations.detect { |m| m.device == src.device and: { m.name.contains("LPX") }
				and: { m.name.contains("DAW").not } };
			to = to !? { { var o = MIDIOut.newByName(to.device, to.name); o.latency = 0; o }.try { nil } };
			to !? { ce.lpOuts[src.uid] = to; ce.lpRefresh } } },
	inCC: { |d, ce, uid, val, num, chan| ce.lpIn(\cc, num, val) },
	inNote: { |d, ce, uid, note, vel, chan| ce.lpIn(\note, note, vel); [] },
	repaint: { |d, ce, uid| ce.lpRefresh }
));
// A pad or button by its Programmer-mode number, from a device or the virtual Launchpad (value 0-127; kind \focus: the
// virtual one's right-click on a pad)
~ce.lpIn = { |self, kind, num, val|
	var t = self.track, row = 9 - (num div: 10), col = num % 10;
	if(t.notNil) {
		case
		{ kind == \note and: { row.inclusivelyBetween(1, 8) } and: { col.inclusivelyBetween(1, 8) } } {
			if(val > 0) { t[\lpPress] !? { |f| f.(t, row, col, val / 127) } } { t[\lpRelease] !? { |f| f.(t, row, col) } } }
		{ kind == \focus and: { row.inclusivelyBetween(1, 8) } and: { col.inclusivelyBetween(1, 8) } } {
			t[\lpFocus] !? { |f| f.(t, row, col) } }
		{ kind == \cancel and: { row.inclusivelyBetween(1, 8) } and: { col.inclusivelyBetween(1, 8) } } {
			t[\lpCancel] !? { |f| f.(t, row, col) } }
		{ kind == \cc and: { num.inclusivelyBetween(91, 98) } } { t[\lpButton] !? { |f| f.(t, \top, num - 90, val > 0) } }
		{ kind == \cc and: { col == 9 } and: { row.inclusivelyBetween(1, 8) } } { t[\lpButton] !? { |f| f.(t, \side, row, val > 0) } } }
};
// the Programmer-mode number of a pad (row from the top, column) or of a round button
~ce.lpNote = { |self, row, col| ((9 - row) * 10) + col };
~ce.lpCC = { |self, where, n| if(where == \top) { 90 + n } { ((9 - n) * 10) + 9 } };
// Every Launchpad and the Live page lit as the track says: only what changed goes to the devices
// lpPaint: the devices only (021's running light, every 16th); lpRepaint also sends the Live page its view
~ce.lpRepaint = { |self| self.lpPaint; self.lpUi };
~ce.lpPaint = { |self|
	var t = self.track, want = t !? { t[\lpLeds] !? { |f| f.(t) } } ? ();
	var numbers = (want.keys.asArray ++ self.lpLit.keys.asArray).asSet;
	numbers.do { |n| var w = want[n] ? [0, 0];
		// the round buttons (19 … 89 on the right, 91-98 on top) take CCs, the pads notes
		if(self.lpLit[n] != w) { self.lpOuts.do { |o| { if((n % 10 == 9) or: { n >= 91 }) {
			o.control(w[1], n, w[0]) } { o.noteOn(w[1], n, w[0]) } }.try };
			if(w[0] == 0) { self.lpLit.removeAt(n) } { self.lpLit[n] = w } } }
};
// Every Launchpad drawn anew, at every song start and on connect: Programmer mode again (a mode button may have left
// it), then every pad and button, the dark ones too (the last track's lights go)
~ce.lpRefresh = { |self|
	self.lpOuts.do { |o| self.lpSysex(o, [0x0E, 1]) };
	self.lpLit = ();
	(1..8).do { |row| (1..9).do { |col| self.lpLit[(row * 10) + col] = \unknown } };
	(91..98).do { |n| self.lpLit[n] = \unknown };
	self.lpRepaint
};
// the Live page's Launchpad: every lit number and the track's names (rows, columns, buttons; /ce/lp)
~ce.lpUi = { |self| var t = self.track;
	t !? { t[\lpView] !? { |f| self.uiSend('/ce/lp', self.toJSON(f.(t).put(\lit, self.lpLit))) } } };
~ceLpShutDown ?? { ~ceLpShutDown = { topEnvironment[\ce] !? { |c| (c[\lpOuts] ? ()).do { |o|
	{ (11..99).do { |n| o.noteOn(0, n, 0) }; c.lpSysex(o, [0x0E, 0]) }.try } } }; ShutDown.add(~ceLpShutDown) };
)
