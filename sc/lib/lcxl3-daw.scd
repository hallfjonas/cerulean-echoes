// Driver lcxl3-daw: every Launch Control XL 3 runs in DAW mode on its Mixer page (docs/reference/lcxl3-daw-mode.md).
// On connect: DAW mode on (9F 0C 7F), Mixer page (ch 7 CC 30 = 1), the device's own fader pickup off (ch 7 CC 70 = 0;
// the engine does its own pickup); the LC answers with a mode report (ch 7 CC 30 = 1) and from then on plays the track
// through its DAW Out. No answer within a second, or no DAW In: logged, DAW mode off again, the device plays through
// its custom mode (lcxl3-custom). Muted runs (lcFeedback false) never switch a device.
// Mode per device: Page ▲ = Mode 1 (Jojo), Page ▼ = Mode 2 (Jonas, every CC + 48). A switch hands the faders over
// (~ce.lcModeSwitch) and sends the knobs their values in the new mode. Knob feedback goes to ch 16 with the device's
// numbers (Mode 2: − 48), never ch 1 (there CC 13-36 colour the knob LEDs). The other buttons go to the UI as presses
// (/ce/press name 1|0) and do nothing else.
(
~ce.lcDaw = ();   // uid of a DAW Out port → (name, out: its DAW In, state: \waiting \on \fallback \off \left, mode: 1 | 2)
~ce.dawWait = 1;  // seconds the LC has to report its DAW page
~ce.dawButtons = (106: 'page-up', 107: 'page-down', 103: 'track-left', 102: 'track-right', 65: 'solo', 66: 'mute',
	118: 'record', 116: 'play', 104: 'small');
~ce.dawSend = { |self, st, fn| st.out !? { |o| fn.try { |e| "Launch Control DAW: %".format(e.errorString).warn } } };
~ce.dawStart = { |self, uid, name, out|
	var st = (name: name, out: out, state: \waiting, mode: 1);
	self.lcDaw[uid] = st;
	self.dawSend(st, { out.noteOn(15, 12, 127); out.control(6, 30, 1); out.control(6, 70, 0) });
	SystemClock.sched(self.dawWait, { self.dawCheck(uid); nil });
	st };
~ce.dawCheck = { |self, uid| self.lcDaw[uid] !? { |st| if(st.state == \waiting) { self.dawFallback(uid, "no mode report") } } };
~ce.dawFallback = { |self, uid, why|
	var st = self.lcDaw[uid];
	"Launch Control DAW mode not available on % (%): it plays through its custom mode".format(st.name, why).warn;
	self.dawSend(st, { st.out.noteOn(15, 12, 0) });
	st.state = \fallback };
~ce.dawLeave = { |self| self.lcDaw.do { |st| if([\waiting, \on].includes(st.state)) {
	self.dawSend(st, { st.out.noteOn(15, 12, 0) }); st.state = \left } } };
// every knob of the device to its value in the device's mode
~ce.dawKnobs = { |self, uid|
	var st = self.lcDaw[uid], raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
	(13..36).do { |k| var num = k + (48 * (st.mode - 1)), b = (self.val(num) * 127).round.asInteger.clip(0, 127);
		raw[num] = b; self.dawSend(st, { st.out.control(15, k, b) }) } };
~ce.dawMode = { |self, uid, m|
	var st = self.lcDaw[uid];
	if(m != st.mode) {
		self.lcMode[uid] = self.lcMode[uid] ? st.mode;
		st.mode = m;
		self.lcModeSwitch(uid, 5 + (48 * (m - 1)));
		self.status(st.name, if(m == 1) { "Mode 1 (Jojo)" } { "Mode 2 (Jonas)" }) };
	self.dawKnobs(uid) };
~ce.addDriver((name: 'lcxl3-daw', kind: \lc,
	portMatch: { |d, n| n.contains("LCXL3") and: { n.contains("DAW") } },
	opened: { |d, ce, src|
		var name = src.device ++ " / " ++ src.name, to;
		if(ce.lcFeedback == false) { ce.lcDaw[src.uid] = (name: name, state: \off, mode: 1) } {
			to = MIDIClient.destinations.detect { |m| m.device == src.device and: { m.name.containsi("DAW") } };
			to = to !? { { var o = MIDIOut.newByName(to.device, to.name); o.latency = 0; o }.try { nil } };
			ce.dawStart(src.uid, name, to);
			if(to.isNil) { ce.dawFallback(src.uid, "no DAW In port") } } },
	inCC: { |d, ce, uid, val, num, chan|
		var st = ce.lcDaw[uid], plus = 48 * ((st !? { st.mode } ? 1) - 1);
		case
		{ st.isNil } { }
		{ chan == 6 and: { num == 30 } } { if(st.state == \waiting and: { val == 1 }) { st.state = \on; ce.dawKnobs(uid) } }
		{ st.state != \on } { }
		{ chan == 15 and: { num >= 5 } and: { num <= 36 } } { ce.lcControl(uid, val, num + plus) }
		{ chan == 0 and: { num >= 37 } and: { num <= 52 } } { ce.lcControl(uid, val, num + plus) }
		{ chan == 0 and: { ce.dawButtons[num].notNil } } {
			ce.uiSend('/ce/press', ce.dawButtons[num], (val > 0).binaryValue);
			if(val > 0 and: { num == 106 or: { num == 107 } }) { ce.dawMode(uid, num - 105) } }
		{ chan == 6 and: { num == 63 } } { ce.uiSend('/ce/press', 'shift', (val > 0).binaryValue) } },
	outKnob: { |d, ce, uid, c, v|
		var st = ce.lcDaw[uid], b = (v * 127).round.asInteger.clip(0, 127);
		if(st.notNil and: { st.state == \on }) {
			var raw = ce.lcRaw[uid] ?? { var e = (); ce.lcRaw[uid] = e; e }, plus = 48 * (st.mode - 1);
			([c] ++ ce.ccAlias.keys.asArray.select { |k| ce.ccAlias[k] == c }).do { |num| var k = num - plus;
				if(k >= 13 and: { k <= 36 } and: { raw[num] != b }) {
					raw[num] = b; ce.dawSend(st, { st.out.control(15, k, b) }) } } } }
));
~ceDawShutDown ?? { ~ceDawShutDown = { topEnvironment[\ce] !? { |c| c[\dawLeave] !? { c.dawLeave } } };
	ShutDown.add(~ceDawShutDown) };
)
