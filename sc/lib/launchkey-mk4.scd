// Driver launchkey-mk4: the Launchkey MK4 25, its own stem: keys and drum pads (channel 10) play at once (the track's
// lkNote, ~ce.lkPlay), its mod wheel (CC 1, with pickup) and knobs (CC 21-28, pad bank 31-38) go to ~ce.lkCC and
// the track's lkCtl (its own controls, apart from the LC's: its knobs would collide with the LC knobs). Its DAW port
// has its own driver (below).
(
~ce.addDriver((name: 'launchkey-mk4', kind: \launchkey,
	portMatch: { |d, n| n.contains("Launchkey") and: { n.contains("DAW").not } },
	inCC: { |d, ce, uid, val, num, chan|
		if(num == 1) {
			ce.pickup(uid, \lk1, val / 127, ce.lkCC[1], { ce.setLkCC(num, val / 127, { |msg| ce.server.sendMsg(*msg) }) }) }
			{ ce.setLkCC(num, val / 127, { |msg| ce.server.sendMsg(*msg) }) } },
	inNote: { |d, ce, uid, note, vel, chan| if(vel > 0) { ce.lkPlay(note, vel / 127, chan) } { ce.lkRelease(note, chan) } }
));
// Driver launchkey-mk4-daw: the Launchkey's DAW port. On connect the engine turns DAW mode on (9F 0C 7F to DAW In) with
// the drum layout on the DAW port (ch 7 CC 84 = 1, CC 29 = 1; midi-layouts/devices.md, DAW mode survey): the pads then
// send notes 36-51 on channel 10 there (press and release), and the knobs CC 21-28 on channel 16 (absolute). The pads
// light up from the engine (~ce.lkLeds). Quitting turns DAW mode off again. Muted runs (lcFeedback false) never switch.
~ce.lkDaw = ();   // uid of the DAW Out port → (name, out: its DAW In)
~ce.addDriver((name: 'launchkey-mk4-daw', kind: \launchkey,
	portMatch: { |d, n| n.contains("Launchkey") and: { n.contains("DAW") } },
	opened: { |d, ce, src|
		var to;
		if(ce.lcFeedback != false) {
			to = MIDIClient.destinations.detect { |m| m.device == src.device and: { m.name.containsi("DAW") } };
			to = to !? { { var o = MIDIOut.newByName(to.device, to.name); o.latency = 0; o }.try { nil } };
			ce.lkDaw[src.uid] = (name: src.device ++ " / " ++ src.name, out: to);
			to !? { { to.noteOn(15, 12, 127); to.control(6, 84, 1); to.control(6, 29, 1) }.try { |e|
				"Launchkey DAW: %".format(e.errorString).warn }; ce.lkLeds } } },
	inCC: { |d, ce, uid, val, num, chan|
		if((chan == 15) and: { num >= 21 } and: { num <= 28 }) { ce.setLkCC(num, val / 127, { |msg| ce.server.sendMsg(*msg) }) } },
	inNote: { |d, ce, uid, note, vel, chan|
		if(chan == 9) { if(vel > 0) { ce.lkPlay(note, vel / 127, chan) } { ce.lkRelease(note, chan) } } { [] } }
));
// The pad LEDs of every Launchkey in DAW mode: a pad that is on (~ce.lkOn) pulses in its bright colour, the others
// stay lit in their dim one (the track's lkPadColours: [dim, bright] palette numbers per pad; default grey / green)
~ce.lkLeds = { |self|
	var cols = self.track !? { |t| t[\lkPadColours] };
	self.lkDaw.do { |st| st.out !? { |o| (36..51).do { |n|
		var c = cols !? { |cs| cs[n - 36] } ? [1, 21], on = self.lkOn[n].notNil;
		{ o.noteOn(9, n, c[0]); if(on) { o.noteOn(11, n, c[1]) } }.try } } } };
~ceLkShutDown ?? { ~ceLkShutDown = { topEnvironment[\ce] !? { |c| (c[\lkDaw] ? ()).do { |st| st.out !? { |o|
	{ o.noteOn(15, 12, 0) }.try } } } }; ShutDown.add(~ceLkShutDown) };
)
