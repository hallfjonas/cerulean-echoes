// Driver lcxl3-daw: every Launch Control XL 3 runs in DAW mode on its Mixer page (docs/reference/lcxl3-daw-mode.md).
// On connect: DAW mode on (9F 0C 7F), Mixer page (ch 7 CC 30 = 1), the device's own fader pickup off (ch 7 CC 70 = 0;
// the engine does its own pickup); the LC answers with a mode report (ch 7 CC 30 = 1) and from then on plays the track
// through its DAW Out. No answer within a second and none to a second ask, or no DAW In: logged, DAW mode off again,
// the device plays through its custom mode (lcxl3-custom). Muted runs (lcFeedback false) never switch a device.
// Mode per device: Page ▲ steps to the next mode, Page ▼ to the previous one, wrapping round (Mode 1 = foundation,
// Mode 2 = colour, every CC + 48; names from the track's @mode tags). A switch hands the faders over
// (~ce.lcModeSwitch) and sends the knobs their values in the new mode. Knob feedback goes to ch 16 with the device's
// numbers (Mode 2: − 48), never ch 1 (there CC 13-36 colour the knob LEDs). The other buttons go to the UI as presses
// (/ce/press name 1|0); the player starts / stops on Play and arms Record (ce.transport: playing, recording, set by
// the engine). On a stem track the surface (lcxl3-surface.scd) takes Mute/Select, Solo/Arm, Shift, Track, Page in Edit
// and Browse, the knobs of a column on page 2-3 and the column buttons of its combos.
// Repaint (~ce.dawRepaint, on enable, mode switch and track load): the LEDs in the custom modes' colours (knob rows
// 5 / 9 / 13, top buttons 25, bottom buttons 37, the same in both modes; a knob LED as bright as its value and a top
// button as bright as its column's fader, by RGB sysex), Page ▲ / ▼ lit, Play green while the track plays, Record red,
// pulsing while it records; the stationary display (track name and the mode's name, lower case), every knob and
// fader's temporary display (the column's name, the @ctl name and value, the column's button 2) and the knob positions.
// A knob or fader move sends that device only the new name + value line, and only when it changes: the LC shows the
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
~ce.dawTopRgb = [0, 127, 16];   // top buttons: palette colour 25 as RGB, scaled by the column's fader
~ce.dawModes = 2;
// palette colours (ch 1 static, ch 3 pulsing): Page ▲ / ▼, Play playing / stopped, Record recording / idle
~ce.dawPageColour = 3;
~ce.dawPlayColours = [21, 23];
~ce.dawRecColours = [5, 7];
~ce.transport = (playing: false, recording: false);
~ce.dawButtons = (106: 'page-up', 107: 'page-down', 103: 'track-left', 102: 'track-right', 65: 'solo', 66: 'mute',
	118: 'record', 116: 'play', 104: 'small');
~ce.dawSend = { |self, st, fn| st.out !? { |o| fn.try { |e| "Launch Control DAW: %".format(e.errorString).warn } } };
~ce.dawStart = { |self, uid, name, out|
	var st = (name: name, out: out, state: \waiting, mode: 1, page: self.dawPage);
	self.lcDaw[uid] = st;
	self.dawSend(st, { out.noteOn(15, 12, 127); out.control(6, 30, 1); out.control(6, 70, 0);
		out.control(6, 113, self.dawTimeout) });
	SystemClock.sched(self.dawWait, { self.dawCheck(uid); nil });
	self.controlCheck;
	st };
// a load right after connect can keep the language busy past dawWait, so the timer runs before the queued report:
// no report yet → ask the LC its mode once more (ch 8 CC 30) and wait again before falling back
~ce.dawCheck = { |self, uid, again = true| self.lcDaw[uid] !? { |st| if(st.state == \waiting) {
	if(again) {
		self.dawSend(st, { st.out.control(7, 30, 0) });
		SystemClock.sched(self.dawWait, { self.dawCheck(uid, false); nil }) }
	{ self.dawFallback(uid, "no mode report") } } } };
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
// every knob of the device to its value in the device's mode (a column on page 2-3 in Edit: that page's value,
// lcxl3-surface.scd)
~ce.dawKnobs = { |self, uid|
	var st = self.lcDaw[uid], raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
	(13..36).do { |k| var num = k + (48 * (st.mode - 1)), page = self.surfKnobInfo(st, k);
		var b = ((page !? { |p| p[\v] } ?? { self.baseOf(num) }) * 127).round.asInteger.clip(0, 127);
		raw[num] = b; self.dawKnobSend(st, k, b) } };
// the knob LEDs alone (a pulse marking a control comes and goes without moving the knobs)
~ce.dawKnobLeds = { |self, uid| var st = self.lcDaw[uid];
	(13..36).do { |k| var page = self.surfKnobInfo(st, k);
		self.dawLed(st, k, ((page !? { |p| p[\v] } ?? { self.baseOf(k + (48 * (st.mode - 1))) }) * 127).round.asInteger.clip(0, 127)) } };
~ce.dawKnobSend = { |self, st, k, b| self.dawSend(st, { st.out.control(15, k, b) }); self.dawLed(st, k, b) };
// the knob LED's brightness, sent when it changes (also to the LC that turned the knob: it gets no knob feedback)
// (the colour: ~ce.knobLook, lcxl3-surface.scd; a pulse is a palette colour on ch 3)
// a knob under an LFO (bindings.scd) shows the swinging value, not its base: the LED follows the effective value
~ce.dawKnobKey = { |self, st, k|
	(self.surfKnobInfo(st, k) !? { |i| i[\id] ?? { i[\cc] !? { |c| "cc" ++ c } } }) ?? { "cc" ++ (self.ccAlias[k + (48 * (st.mode - 1))] ? (k + (48 * (st.mode - 1)))) } };
~ce.dawLed = { |self, st, k, b|
	var key = self.dawKnobKey(st, k).asSymbol, look, rgb;
	if(self.bindModulated(key)) {
		b = ((if(key.asString.beginsWith("cc").not) { self.pageVal[key.asString] } { self.cc[key.asString.drop(2).asInteger] } ? 0) * 127)
			.round.asInteger.clip(0, 127) };
	look = self.knobLook(st, k, b); rgb = look[\rgb];
	if(self.bindPageMarked(st, key)) { look = look.copy.put(\pulse, self.surfColours[\mark]) };
	st.led = st.led ? ();
	if(look[\pulse].notNil) { self.surfLed(st, k, [\pulse, look[\pulse]], { }) } {
		self.surfLed(st, k, [\static], { st.led[k] = nil });
		if(st.led[k] != rgb) { st.led[k] = rgb; self.dawSysexSoon(st, (\led ++ k).asSymbol, [1, 0x53, k] ++ rgb) } } };
// a top button's brightness from its column's fader in the device's mode (k = the device's fader number 5-12)
// (a stem track: white, full yellow soloed, dark silent; not while it flashes or pulses, lcxl3-surface.scd)
~ce.dawTopLed = { |self, st, k|
	var base = self.surfTopRgb(st, k), level = if(base === self.surfColours[\soloed][1]) { 1 } {
		self.dawLedFloor + ((1 - self.dawLedFloor) * self.val(k + (48 * (st.mode - 1)))) };
	var rgb = (base * level).round.asInteger;
	st.led = st.led ? ();
	if((st.ledMode ? ())[k + 32].isNil and: { st.led[k + 32] != rgb }) { st.led[k + 32] = rgb;
		self.dawSysexSoon(st, (\led ++ (k + 32)).asSymbol, [1, 0x53, k + 32] ++ rgb) } };
~ce.dawTransportLeds = { |self| self.lcDaw.do { |st| if(st.state == \on) {
	self.dawSend(st, {
		[106, 107].do { |b| st.out.control(0, b, self.dawPageColour) };
		st.out.control(0, 116, self.dawPlayColours[if(self.transport.playing) { 0 } { 1 }]);
		if(self.transport.recording) { st.out.control(2, 118, self.dawRecColours[0]) } {
			st.out.control(0, 118, self.dawRecColours[1]) } }) } } };
// the mode's name from the track's @mode tag ('Mode 1 — Foundation', 'Mode 1 — Foundation (beat + bass)'),
// lower case; without a tag: foundation / colour
~ce.tagOf = { |self, tags, key| tags.keys.detect { |k| k.asString == key } !? { |k| tags[k].asString } };
~ce.modeName = { |self, m|
	var tag = self.tagOf(self.uiTags, if(m == 1) { "16" } { "2" }), r;
	r = tag !? { tag.findRegexp("^Mode\\s*\\d+\\s*—\\s*(?:[^:]*:\\s*)?([^(·]+)") };
	if(r.notNil and: { r.notEmpty }) { r[1][1].stripWhiteSpace.toLower } { ["foundation", "colour"][m - 1] } };
~ce.dawSysex = { |self, st, bytes|
	self.dawSend(st, { st.out.sysex(Int8Array.newFrom([0xF0, 0, 0x20, 0x29, 2, 0x15] ++ bytes ++ [0xF7])) }) };
~ce.dawTextBytes = { |self, target, field, text|
	[6, target, field] ++ text.asString.ascii.asArray.select { |b| b >= 32 and: { b <= 126 } } };
~ce.dawText = { |self, st, target, field, text| self.dawSysex(st, self.dawTextBytes(target, field, text)) };
// A move's sysex (value text, LED brightness) waits up to dawThrottle seconds and only the latest per key goes out:
// a fast fader or knob sends far more messages than the LC takes, and a backlog lags the screen and the LEDs.
// dawThrottle 0: at once (tests).
~ce.dawThrottle = 0.03;
~ce.dawSysexSoon = { |self, st, key, bytes|
	if(self.dawThrottle <= 0) { self.dawSysex(st, bytes) } {
		st.soon = st.soon ?? { List[] };
		st.soonBytes = st.soonBytes ?? { () };
		if(st.soonBytes[key].isNil) { st.soon.add(key) };
		st.soonBytes[key] = bytes;
		if(st.soonAt.isNil) { st.soonAt = true; SystemClock.sched(self.dawThrottle, { self.dawFlush(st); nil }) } } };
// a flush of many messages (the 16 bank buttons' colours) goes out dawSysexGap seconds apart: sent in one burst the LC
// drops some, and a button keeps its palette colour instead of the RGB one. dawSysexGap 0: all at once (tests).
~ce.dawSysexGap = 0.006;
~ce.dawFlush = { |self, st| var keys = st.soon ? [], sent = st.soonBytes;
	st.soon = nil; st.soonBytes = nil; st.soonAt = nil;
	keys.do { |k, i| if(i == 0 or: { self.dawSysexGap <= 0 }) { self.dawSysex(st, sent[k]) } {
		SystemClock.sched(i * self.dawSysexGap, { self.dawSysex(st, sent[k]); nil }) } } };
// the @ctl name of a knob or fader in a mode (1 | 2), from the tags the UI reads (String keys: compared as text);
// k = the device's number 5-36
~ce.ctlName = { |self, tags, m, k|
	var row = case { k <= 12 } { "fader" } { "k" ++ ((k - 13) div: 8 + 1) };
	self.ctlRowName(tags, m, self.dawCol(k), row) ?? { "cc " ++ (k + (48 * (m - 1))) } };
~ce.dawCol = { |self, k| if(k <= 12) { k - 4 } { (k - 13) % 8 + 1 } };
// the column's name (@col tag without its number: 'Kick'), column 8 'Global'
~ce.colName = { |self, tags, m, col|
	var tag = self.tagOf(tags, (if(m == 1) { "16" } { "2" }) ++ ":" ++ col) ?? { if(col == 8) { "Global" } { "" } };
	var r = tag.findRegexp("^[0-9]* *(.*)$");
	if(r.size > 1) { r[1][1].stripWhiteSpace } { tag } };
// the @ctl name of a row (k1 k2 k3 fader b1 b2) of a column in a mode, or nil
~ce.ctlRowName = { |self, tags, m, col, row|
	var mode = if(m == 1) { "16" } { "2" };
	var find = { |test| tags.keys.detect { |key| test.(key.asString) } !? { |key| tags[key] } };
	var tag = if(col == 8) { find.({ |key| key == ("g." ++ row) }) } { nil };
	tag = tag ?? { find.({ |key| key == (mode ++ ":" ++ col ++ "." ++ row) }) } ?? {
		find.({ |key| var r = key.findRegexp("^" ++ mode ++ ":([1-8])-([1-8])\\." ++ row ++ "$");
			r.notEmpty and: { col >= r[1][1].asInteger } and: { col <= r[2][1].asInteger } }) };
	tag !? { tag.asString.split($|)[0].stripWhiteSpace } };
~ce.dawValue = { |self, uid, k|
	var st = self.lcDaw[uid], page = self.surfKnobInfo(st, k), text = if(page.notNil) { page[\text] ?? {
		(page[\k] !? { |kn| kn[\label] } ? "-") ++ " " ++ (page[\v] * 127).round.asInteger.asString } } {
		(st.names !? { st.names[k] } ? "") ++ " " ++ (self.baseOf(k + (48 * (st.mode - 1))) * 127).round.asInteger.asString };
	st.shown = st.shown ? ();
	if(st.shown[k] != text and: { (self[\surfKeepScreen].notNil and: { self.surfKeepScreen(st, k) }).not }) { st.shown[k] = text;
		self.dawSysexSoon(st, (\text ++ k).asSymbol, self.dawTextBytes(k, 1, text)) } };
~ce.dawRepaint = { |self, uid|
	var st = self.lcDaw[uid], tags = self.uiTags;
	if(st.notNil and: { st.state == \on }) {
		(37..52).do { |i| self.dawSend(st, { st.out.control(0, i, if(i <= 44) { 25 } { 37 }) }) };
		self.surfScreen(st);
		st.led = (); st.ledMode = ();
		self.dawNames(uid);
		(5..12).do { |k| self.dawTopLed(st, k) };
		self.dawTransportLeds;
		self.dawKnobs(uid);
		self.surfLeds(uid) } };
// every knob and fader's temporary display (the edited column's knobs show the Edit screen's lines, the armed column's the menu's): the column's name, the control's name and value, the column's button 2
~ce.dawNames = { |self, uid|
	var st = self.lcDaw[uid];
	st.shown = (); st.names = ();
	(5..36).do { |k| self.dawNameKnob(uid, k) } };
// one knob or fader's temporary display (the control's name and value, or the surface's own lines)
~ce.dawNameKnob = { |self, uid, k|
	var st = self.lcDaw[uid], tags = self.uiTags, col = self.dawCol(k), own = if(self[\surfKnobTexts].notNil) { self.surfKnobTexts(st, k) };
	st.shown = st.shown ? (); st.names = st.names ? ();
	st.names[k] = self.ctlName(tags, st.mode, k);
	st.shown[k] = nil;
	self.dawSysex(st, [4, k, 0x62]);
	if(own.notNil) { 3.do { |f| self.dawText(st, k, f, own[f]) } } {
		self.dawText(st, k, 0, self.colName(tags, st.mode, col));
		self.dawText(st, k, 2, self.ctlRowName(tags, st.mode, col, "b2") !? { |b| "b2: " ++ b } ? "");
		self.dawValue(uid, k) } };
~ce.dawMode = { |self, uid, m|
	var st = self.lcDaw[uid];
	if(m != st.mode) {
		self.lcMode[uid] = self.lcMode[uid] ? st.mode;
		st.mode = m;
		self.lcModeSwitch(uid, 5 + (48 * (m - 1)));
		self.status(st.name, "Mode % (%)".format(m, self.modeName(m))) };
	self.dawRepaint(uid) };
// a named button (dawButtons: Page, Track, Solo/Arm, Mute/Select, the small one) and the Shift CC; the computer keyboard
// (lcxl3-keyboard.scd) sends them the same way
~ce.dawButton = { |self, uid, num, val|
	var st = self.lcDaw[uid];
	self.uiPress(self.dawButtons[num], (val > 0).binaryValue);
	if(self.surfButton(uid, num, val).not and: { val > 0 } and: { num == 106 or: { num == 107 } }) {
		self.dawMode(uid, (st.mode - 1 + if(num == 106) { 1 } { -1 }) % self.dawModes + 1) } };
~ce.dawShift = { |self, uid, down| self.uiPress('shift', down.binaryValue); self.surfShift(uid, down) };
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
		{ ce.controlBy(uid).not } { }
		{ chan == 15 and: { num >= 5 } and: { num <= 36 } and: { ce.surfLfoInput(uid, num, val) } } { }
		{ chan == 15 and: { num >= 13 } and: { num <= 36 } and: { ce.surfCallInput(uid, num, val) } } { }
		{ chan == 15 and: { num >= 5 } and: { num <= 36 } and: { ce.bindPageInput(uid, num, val) } } { }
		{ chan == 15 and: { num >= 13 } and: { num <= 36 } and: { ce.surfKnob(uid, num, val) } } { ce.dawValue(uid, num);
			ce.surfKnobInfo(st, num) !? { |p| ce.dawLed(st, num, (p[\v] * 127).round.asInteger.clip(0, 127)) } }
		{ chan == 15 and: { num >= 5 } and: { num <= 36 } } { ce.lcControl(uid, val, num + plus); ce.dawValue(uid, num);
			if(num >= 13) { ce.dawLed(st, num, (ce.knobShown(num + plus) * 127).round.asInteger.clip(0, 127)) } }
		{ chan == 0 and: { num >= 37 } and: { num <= 52 } } {
			if(ce.surfColumnButton(uid, num, val).not) { ce.lcControl(uid, val, num + plus) } }
		{ chan == 0 and: { ce.dawButtons[num].notNil } } { ce.dawButton(uid, num, val) }
		{ chan == 6 and: { num == 63 } } { ce.dawShift(uid, val > 0) } },
	repaint: { |d, ce, uid| ce.dawRepaint(uid) },
	watch: { |d, ce, uid| ce.dawWatch(uid) },
	outFader: { |d, ce, uid, c|
		var st = ce.lcDaw[uid];
		if(st.notNil and: { st.state == \on }) {
			var plus = 48 * (st.mode - 1);
			([c] ++ ce.ccAlias.keys.asArray.select { |k| ce.ccAlias[k] == c }).do { |num| var k = num - plus;
				if(k >= 5 and: { k <= 12 }) { ce.dawTopLed(st, k) } } } },
	outKnob: { |d, ce, uid, c, v|
		var st = ce.lcDaw[uid], b = (v * 127).round.asInteger.clip(0, 127);
		if(st.notNil and: { st.state == \on }) {
			var raw = ce.lcRaw[uid] ?? { var e = (); ce.lcRaw[uid] = e; e }, plus = 48 * (st.mode - 1);
			([c] ++ ce.ccAlias.keys.asArray.select { |k| ce.ccAlias[k] == c }).do { |num| var k = num - plus;
				if(k >= 13 and: { k <= 36 } and: { raw[num] != b } and: { ce.surfKnobInfo(st, k).isNil }) {
					raw[num] = b; ce.dawKnobSend(st, k, b) } };
			// a stem's control moved to another knob (the FX & LFO page) or shown on a page
			(13..36).do { |k| var num = k + plus;
				if(raw[num] != b and: { (ce.surfKnobInfo(st, k) !? { |i| i[\cc] }) == c }) { raw[num] = b; ce.dawKnobSend(st, k, b) } } } }
));
~ceDawShutDown ?? { ~ceDawShutDown = { topEnvironment[\ce] !? { |c| c[\dawLeave] !? { c.dawLeave } } };
	ShutDown.add(~ceDawShutDown) };
)
