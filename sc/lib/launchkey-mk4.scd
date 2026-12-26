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
			{ if((21..28).includes(num)) { ce.lkKnob(uid, num, val) } { ce.setLkCC(num, val / 127, { |msg| ce.server.sendMsg(*msg) }) } } },
	inNote: { |d, ce, uid, note, vel, chan| ce.lkDeviceNote(note, vel / 127, chan) }
));
// Driver launchkey-mk4-daw: the Launchkey's DAW port. On connect the engine turns DAW mode on (9F 0C 7F to DAW In) with
// the drum layout on the DAW port (ch 7 CC 84 = 1, CC 29 = 1; midi-layouts/devices.md, DAW mode survey): the pads then
// send notes 36-51 on channel 10 there (press and release), the knobs CC 21-28 on channel 16 (absolute) and the two
// buttons beside the knobs CC 51 / 52 on channel 1 (the knobs' target: previous / next, ~ce.lkTargetStep). The pads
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
				"Launchkey DAW: %".format(e.errorString).warn }; ce.lkLeds; ce.syncLkKnobs; SystemClock.sched(1.5, { ce.lkLeds; nil }) } } },
	inCC: { |d, ce, uid, val, num, chan|
		case
		{ (chan == 15) and: { num >= 21 } and: { num <= 28 } } { ce.lkKnob(uid, num, val) }
		{ (chan == 0) and: { val > 0 } and: { (num == 51) or: { num == 52 } } } {
			ce.lkTargetStep(if(num == 51) { -1 } { 1 }) } },
	inNote: { |d, ce, uid, note, vel, chan|
		if(chan == 9) { ce.lkDeviceNote(note, vel / 127, chan) } { [] } }
));
// The pad LEDs of every Launchkey in DAW mode: a pad that is on (~ce.lkOn) pulses in its bright colour, the others
// stand in their dim one (the track's lkPadColours: [dim, bright] palette numbers per pad; default grey / green); the
// knobs' target (~ce.lkTarget) pulses white, on or not. Palette notes only: in drum mode the pads ignore the RGB sysex.
~ce.lkLeds = { |self|
	var cols = self.track !? { |t| t[\lkPadColours] };
	self.lkDaw.do { |st| st.out !? { |o| (36..51).do { |n|
		var c = cols !? { |cs| cs[n - 36] } ? [1, 21], colour = if(self.lkOn[n].notNil) { c[1] } { c[0] };
		{ o.noteOn(9, n, colour);
			if((self.lkGroups.isNil and: { n == self.lkTarget }) or: { self.lkOn[n].notNil }) {
				o.noteOn(11, n, if(n == self.lkTarget) { 3 } { c[1] }) } }.try } } } };
// The knobs of every Launchkey in DAW mode are endless encoders that take over a position sent to them (ch 16, the CC
// they send), so each turn continues from the value of the knobs' target (~ce.lkKnobValue)
~ce.lkKnobOut = { |self, num, v|
	self.lkDaw.do { |st| st.out !? { |o| { o.control(15, num, (v * 127).round.asInteger) }.try } } };
~ce.syncLkKnobs = { |self| (21..28).do { |num| self.lkKnobOut(num, self.lkKnobValue(num)) } };
// A knob's temporary display on every Launchkey in DAW mode: the knob's name (the target pad's, ~ce.lkPadKnobName, else the
// track's @lk line) above its value 0-127 (config 61h: name + value, shown by the device on every change). The text
// goes out at most every 30 ms, the latest only (as on the LC: the device lags behind a stream of sysex).
~ce.lkScreen = { |self, num, val|
	var t = self.track, k = num - 20, name = case
		{ self.lkGroups.notNil } { self.lkGroups[self.lkGroup][\knobs][k - 1] }
		{ self.lkTarget.notNil } { self.lkPadKnobName(self.lkTarget, k) }
		{ t.notNil and: { t[\lkKnobNames].notNil } } { t[\lkKnobNames].(t)[k - 1] !? { |x| if(x[0].isEmpty) { nil } { x[0] } } }
		{ self.tagOf(self.uiTags, "lk.k" ++ k) !? { |tag| tag.asString.split($|)[0].stripWhiteSpace } };
	var sx = { |o, bytes| { o.sysex(Int8Array.newFrom([0xF0, 0, 0x20, 0x29, 2, 0x14] ++ bytes ++ [0xF7])) }.try };
	var txt = { |s| s.asString.ascii.asArray.select { |b| b >= 32 and: { b <= 126 } } };
	name = name ? ("Knob " ++ k);
	self.lkDaw.do { |st| st.out !? { |o|
		st.screen = (st.screen ? ()).put(num, [name, val.asString]);
		if(st.pending != true) { st.pending = true; SystemClock.sched(0.03, {
			st.pending = false;
			st.screen.keysValuesDo { |n, nv| sx.(o, [4, n, 0x61]); sx.(o, [6, n, 0] ++ txt.(nv[0])); sx.(o, [6, n, 1] ++ txt.(nv[1])) };
			st.screen = (); nil }) } } } };
~ceLkShutDown ?? { ~ceLkShutDown = { topEnvironment[\ce] !? { |c| (c[\lkDaw] ? ()).do { |st| st.out !? { |o|
	{ o.noteOn(15, 12, 0) }.try } } } }; ShutDown.add(~ceLkShutDown) };
)
