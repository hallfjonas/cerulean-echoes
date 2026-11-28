// Driver lcxl3-daw: every Launch Control XL 3 runs in DAW mode on its Mixer page (docs/reference/lcxl3-daw-mode.md).
// On connect: DAW mode on (9F 0C 7F), Mixer page (ch 7 CC 30 = 1), the device's own fader pickup off (ch 7 CC 70 = 0;
// the engine does its own pickup); the LC answers with a mode report (ch 7 CC 30 = 1) and from then on plays the track
// through its DAW Out. No answer within a second, or no DAW In: logged, DAW mode off again, the device plays through
// its custom mode (lcxl3-custom). Muted runs (lcFeedback false) never switch a device.
// Mode per device: Page ▲ = Mode 1 (Jojo), Page ▼ = Mode 2 (Jonas, every CC + 48). A switch hands the faders over
// (~ce.lcModeSwitch) and sends the knobs their values in the new mode. Knob feedback goes to ch 16 with the device's
// numbers (Mode 2: − 48), never ch 1 (there CC 13-36 colour the knob LEDs). The other buttons go to the UI as presses
// (/ce/press name 1|0) and do nothing else.
// Repaint (~ce.dawRepaint, on enable, mode switch and track load): the LEDs in the custom modes' colours (knob rows
// 5 / 9 / 13, top buttons 25, bottom buttons 37, the same in both modes; a knob LED as bright as its value, by RGB
// sysex, sent with every knob position), the stationary display (track name and
// jojo / jonas, lower case), every knob and fader's temporary display (its @ctl name and value) and the knob positions.
// A knob or fader move sends that device only the new value text, and only when the text changes: the LC shows the
// temporary display by itself on every move (bit 6 of the display config), for ~ce.dawTimeout tenths of a second.
// Mode press (the Mode button cannot be locked): a mode report (ch 7 CC 30) of another page is answered at once with
// CC 30 = the device's page (st.page, Mixer), then a repaint; once per report, never on a timer, so a stream of reports
// cannot loop. A report of st.page is the LC's echo of a set and is ignored. While away the custom-mode port (MIDI Out,
// lcxl3-custom) still plays the track. The 2 s scan asks each LC its mode (ch 8 CC 30, the reply is a mode report). An
// LC off its page longer than a bar is flagged in the player's device list and on the other LCs' screens (line 3).
// Persistent settings (encoder curve CC 121, global channel CC 100, ~ce.dawSettings): asked on start, set once if they
// differ, asked again; still different: logged.
(
~ce.lcDaw = ();   // uid of a DAW Out port → (name, out: its DAW In, state: \waiting \on \fallback \off \left, mode: 1 | 2)
~ce.dawWait = 1;  // seconds the LC has to report its DAW page
~ce.dawTimeout = 20;  // the temporary display's timeout (ch 7 CC 113) in tenths of a second
~ce.dawPage = 1;      // the DAW page every LC is kept on (Mixer)
~ce.dawSettings = (121: 1, 100: 0);  // encoder curve medium, global channel 1
// knob rows 1-3: palette colours 5 / 9 / 13 as RGB (0-127), scaled by the knob's value down to dawLedFloor at 0
~ce.dawKnobRgb = [[127, 0, 0], [127, 42, 0], [127, 127, 0]];
~ce.dawLedFloor = 0.08;
~ce.dawButtons = (106: 'page-up', 107: 'page-down', 103: 'track-left', 102: 'track-right', 65: 'solo', 66: 'mute',
	118: 'record', 116: 'play', 104: 'small');
~ce.dawSend = { |self, st, fn| st.out !? { |o| fn.try { |e| "Launch Control DAW: %".format(e.errorString).warn } } };
~ce.dawStart = { |self, uid, name, out|
	var st = (name: name, out: out, state: \waiting, mode: 1, page: self.dawPage);
	self.lcDaw[uid] = st;
	self.dawSend(st, { out.noteOn(15, 12, 127); out.control(6, 30, 1); out.control(6, 70, 0);
		out.control(6, 113, self.dawTimeout) });
	SystemClock.sched(self.dawWait, { self.dawCheck(uid); nil });
	st };
~ce.dawCheck = { |self, uid| self.lcDaw[uid] !? { |st| if(st.state == \waiting) { self.dawFallback(uid, "no mode report") } } };
~ce.dawFallback = { |self, uid, why|
	var st = self.lcDaw[uid];
	"Launch Control DAW mode not available on % (%): it plays through its custom mode".format(st.name, why).warn;
	self.dawSend(st, { st.out.noteOn(15, 12, 0) });
	st.state = \fallback;
	self.uiPorts };
~ce.dawOn = { |self, uid|
	var st = self.lcDaw[uid];
	st.state = \on;
	self.dawSend(st, { self.dawSettings.keysDo { |num| st.out.control(7, num, 0) } });
	self.dawRepaint(uid);
	self.uiPorts };
~ce.dawReport = { |self, uid, val|
	var st = self.lcDaw[uid];
	if(val == st.page) {
		st.away !? { st.away = nil; if(st.lost == true) { st.lost = false; self.dawLost(uid, false) } } } {
		self.dawSend(st, { st.out.control(6, 30, st.page) });
		self.dawRepaint(uid);
		if(st.away.isNil) { var since = Main.elapsedTime; st.away = since;
			SystemClock.sched(TempoClock.default.beatsPerBar / TempoClock.default.tempo, {
				self.dawAwayCheck(uid, since); nil }) } } };
~ce.dawAwayCheck = { |self, uid, since| self.lcDaw[uid] !? { |st|
	if(st.away == since and: { st.lost != true }) { st.lost = true; self.dawLost(uid, true) } } };
~ce.dawShort = { |self, st| st.name.split($/)[0].stripWhiteSpace.toLower.replace("lcxl3", "lc") };
~ce.dawAwayText = { |self, uid| self.lcDaw.keys.asArray.sort.reject { |u| u == uid }
	.select { |u| self.lcDaw[u].lost == true }.collect { |u| self.dawShort(self.lcDaw[u]) ++ " off page" }.join(", ") };
~ce.dawLost = { |self, uid, lost|
	var st = self.lcDaw[uid];
	self.midiPorts[uid] !? { |p| p.note = if(lost) { "off its page" } { nil } };
	self.uiPorts;
	if(lost) { "Launch Control % is off its DAW page".format(st.name).warn } { self.status(st.name, "back on its page") };
	self.lcDaw.keysValuesDo { |u, o| if(u != uid and: { o.state == \on }) {
		self.dawText(o, 0x35, 2, self.dawAwayText(u)); self.dawSysex(o, [4, 0x35, 0x7F]) } } };
~ce.dawSetting = { |self, uid, num, val|
	var st = self.lcDaw[uid], want = self.dawSettings[num], what = if(num == 121) { "encoder curve" } { "global channel" };
	st.setting = st.setting ? ();
	case
	{ val == want } { if(st.setting[num] == \sent) { st.setting[num] = \ok;
		self.status(st.name, what ++ " set to " ++ want) } }
	{ st.setting[num].isNil } { st.setting[num] = \sent;
		self.dawSend(st, { st.out.control(6, num, want); st.out.control(7, num, 0) }) }
	{ st.setting[num] == \sent } { st.setting[num] = \failed;
		"Launch Control %: % is % and could not be set to % from the host".format(st.name, what, val, want).warn } };
~ce.dawWatch = { |self, uid| self.lcDaw[uid] !? { |st|
	if(st.state == \on) { self.dawSend(st, { st.out.control(7, 30, 0) }) } } };
~ce.dawLeave = { |self| self.lcDaw.do { |st| if([\waiting, \on].includes(st.state)) {
	self.dawSend(st, { st.out.noteOn(15, 12, 0) }); st.state = \left } } };
// every knob of the device to its value in the device's mode
~ce.dawKnobs = { |self, uid|
	var st = self.lcDaw[uid], raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
	(13..36).do { |k| var num = k + (48 * (st.mode - 1)), b = (self.val(num) * 127).round.asInteger.clip(0, 127);
		raw[num] = b; self.dawKnobSend(st, k, b) } };
~ce.dawKnobSend = { |self, st, k, b| self.dawSend(st, { st.out.control(15, k, b) }); self.dawLed(st, k, b) };
// the knob LED's brightness, sent when it changes (also to the LC that turned the knob: it gets no knob feedback)
~ce.dawLed = { |self, st, k, b|
	var level = self.dawLedFloor + ((1 - self.dawLedFloor) * (b / 127));
	var rgb = (self.dawKnobRgb[(k - 13) div: 8] * level).round.asInteger;
	st.led = st.led ? ();
	if(st.led[k] != rgb) { st.led[k] = rgb; self.dawSysex(st, [1, 0x53, k] ++ rgb) } };
~ce.dawSysex = { |self, st, bytes|
	self.dawSend(st, { st.out.sysex(Int8Array.newFrom([0xF0, 0, 0x20, 0x29, 2, 0x15] ++ bytes ++ [0xF7])) }) };
~ce.dawText = { |self, st, target, field, text|
	self.dawSysex(st, [6, target, field] ++ text.asString.ascii.asArray.select { |b| b >= 32 and: { b <= 126 } }) };
// the @ctl name of a knob or fader in a mode (1 | 2), from the tags the UI reads (String keys: compared as text);
// k = the device's number 5-36
~ce.ctlName = { |self, tags, m, k|
	var row = case { k <= 12 } { "fader" } { "k" ++ ((k - 13) div: 8 + 1) };
	var col = if(k <= 12) { k - 4 } { (k - 13) % 8 + 1 }, mode = if(m == 1) { "16" } { "2" };
	var find = { |test| tags.keys.detect { |key| test.(key.asString) } !? { |key| tags[key] } };
	var tag = if(col == 8) { find.({ |key| key == ("g." ++ row) }) } { nil };
	tag = tag ?? { find.({ |key| key == (mode ++ ":" ++ col ++ "." ++ row) }) } ?? {
		find.({ |key| var r = key.findRegexp("^" ++ mode ++ ":([1-8])-([1-8])\\." ++ row ++ "$");
			r.notEmpty and: { col >= r[1][1].asInteger } and: { col <= r[2][1].asInteger } }) };
	tag !? { tag.asString.split($|)[0].stripWhiteSpace } ? ("cc " ++ (k + (48 * (m - 1)))) };
~ce.dawValue = { |self, uid, k|
	var st = self.lcDaw[uid], text = (self.val(k + (48 * (st.mode - 1))) * 127).round.asInteger.asString;
	if(st.shown[k] != text) { st.shown[k] = text; self.dawText(st, k, 1, text) } };
~ce.dawRepaint = { |self, uid|
	var st = self.lcDaw[uid], tags = self.uiTags;
	if(st.notNil and: { st.state == \on }) {
		(37..52).do { |i| self.dawSend(st, { st.out.control(0, i, if(i <= 44) { 25 } { 37 }) }) };
		self.dawSysex(st, [4, 0x35, 0x62]);
		self.dawText(st, 0x35, 0, self.track !? { |t| t.name.asString.toLower } ? "");
		self.dawText(st, 0x35, 1, if(st.mode == 1) { "jojo" } { "jonas" });
		self.dawText(st, 0x35, 2, self.dawAwayText(uid));
		self.dawSysex(st, [4, 0x35, 0x7F]);
		st.shown = (); st.led = ();
		(5..36).do { |k| self.dawSysex(st, [4, k, 0x61]); self.dawText(st, k, 0, self.ctlName(tags, st.mode, k));
			self.dawValue(uid, k) };
		self.dawKnobs(uid) } };
~ce.dawMode = { |self, uid, m|
	var st = self.lcDaw[uid];
	if(m != st.mode) {
		self.lcMode[uid] = self.lcMode[uid] ? st.mode;
		st.mode = m;
		self.lcModeSwitch(uid, 5 + (48 * (m - 1)));
		self.status(st.name, if(m == 1) { "Mode 1 (Jojo)" } { "Mode 2 (Jonas)" }) };
	self.dawRepaint(uid) };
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
		{ chan == 6 and: { num == 30 } and: { st.state == \waiting } } { if(val == st.page) { ce.dawOn(uid) } }
		{ st.state != \on } { }
		{ chan == 6 and: { num == 30 } } { ce.dawReport(uid, val) }
		{ chan == 6 and: { ce.dawSettings[num].notNil } } { ce.dawSetting(uid, num, val) }
		{ chan == 15 and: { num >= 5 } and: { num <= 36 } } { ce.lcControl(uid, val, num + plus); ce.dawValue(uid, num);
			if(num >= 13) { ce.dawLed(st, num, (ce.val(num + plus) * 127).round.asInteger.clip(0, 127)) } }
		{ chan == 0 and: { num >= 37 } and: { num <= 52 } } { ce.lcControl(uid, val, num + plus) }
		{ chan == 0 and: { ce.dawButtons[num].notNil } } {
			ce.uiSend('/ce/press', ce.dawButtons[num], (val > 0).binaryValue);
			if(val > 0 and: { num == 106 or: { num == 107 } }) { ce.dawMode(uid, num - 105) } }
		{ chan == 6 and: { num == 63 } } { ce.uiSend('/ce/press', 'shift', (val > 0).binaryValue) } },
	repaint: { |d, ce, uid| ce.dawRepaint(uid) },
	watch: { |d, ce, uid| ce.dawWatch(uid) },
	outKnob: { |d, ce, uid, c, v|
		var st = ce.lcDaw[uid], b = (v * 127).round.asInteger.clip(0, 127);
		if(st.notNil and: { st.state == \on }) {
			var raw = ce.lcRaw[uid] ?? { var e = (); ce.lcRaw[uid] = e; e }, plus = 48 * (st.mode - 1);
			([c] ++ ce.ccAlias.keys.asArray.select { |k| ce.ccAlias[k] == c }).do { |num| var k = num - plus;
				if(k >= 13 and: { k <= 36 } and: { raw[num] != b }) {
					raw[num] = b; ce.dawKnobSend(st, k, b) } } } }
));
~ceDawShutDown ?? { ~ceDawShutDown = { topEnvironment[\ce] !? { |c| c[\dawLeave] !? { c.dawLeave } } };
	ShutDown.add(~ceDawShutDown) };
)
