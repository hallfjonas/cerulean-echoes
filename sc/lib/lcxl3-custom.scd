// Driver lcxl3-custom: every Launch Control XL 3 in Custom Mode 1 / 2 (the .syx modes in midi-layouts/) gets the full
// layout; with several, the control moved last wins. Its DAW port belongs to lcxl3-daw: this driver is the fallback
// while an LC is in a custom mode. Knobs move by value scaling (~ce.knobTurn), faders by pickup (~ce.pickup), a CC
// from the other mode hands the faders over (~ce.lcModeSwitch); every knob change goes back to the device's MIDI In
// (knob feedback). No LEDs or screen: the custom modes draw them.
(
~ce.addDriver((name: 'lcxl3-custom', kind: \lc,
	portMatch: { |d, n| n.contains("LCXL3") and: { n.contains("DAW").not } },
	// the MIDI In of the same device (not DAW, not the DIN outs), or nil (also with lcFeedback false: a muted test run
	// never moves the user's knobs)
	opened: { |d, ce, src|
		var to = if(ce.lcFeedback == false) { nil } { ce.lcTargetPort(src, false) };
		ce.lcOuts[src.uid] = to !? { { var o = MIDIOut.newByName(to.device, to.name); o.latency = 0; o }.try { nil } } },
	inCC: { |d, ce, uid, val, num, chan|
		if(ce.controlBy(uid)) {
			chan !? { ce.lcChan[num] = chan };
			ce.lcControl(uid, val, num) } },
	// the knob and its aliases (column 8 in Mode 2) to the shared value, on the learned channel (unknown: all 16)
	outKnob: { |d, ce, uid, c, v|
		var out = ce.lcOuts[uid], b = (v * 127).round.asInteger.clip(0, 127);
		var nums = [c] ++ ce.ccAlias.keys.asArray.select { |k| ce.ccAlias[k] == c };
		if(ce.drumRole(uid).not) { out !? { var raw = ce.lcRaw[uid] ?? { var e = (); ce.lcRaw[uid] = e; e };
			nums.do { |num|
				if(ce.isEndless(num)) { if(ce.endlessEdge(raw[num])) { d.centreKnob(ce, uid, num) } } { if(raw[num] != b) {
					raw[num] = b;
					{ var ch = ce.lcChan[num]; if(ch.notNil) { out.control(ch, num, b) } { 16.do { |k| out.control(k, num, b) } } }
						.try { |e| "Launch Control feedback: %".format(e.errorString).warn } } } } } } },
	// an endless knob near one of its ends: back to the middle (~ce.endlessTurn)
	centreKnob: { |d, ce, uid, num| ce.lcOuts[uid] !? { |out| var ch = ce.lcChan[num];
		(ce.lcRaw[uid] ? ())[num] = 64;
		if(ch.notNil) { out.control(ch, num, 64) } { 16.do { |k| out.control(k, num, 64) } } } }
));
)
