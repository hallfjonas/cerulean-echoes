// Controls: every CC (0..127) has a control bus and a language-side value. Knobs and faders go to the bus the
// moment the message arrives (no scheduling latency); synths read the buses continuously (Lag against zipper noise).
// Buttons: the press (rising edge) counts. Pattern switches wait for the bar: latches (port of the Strudel barLatch).
// Several Launch Controls: every message simply writes the bus, so the control moved last wins.
(
// Bus of a CC (after aliasing): first allocated by ~ce.init
~ce.ccIndex = { |self, cc| var c = self.ccAlias[cc] ? cc; self.ccBase + c };
~ce.ccMap = { |self, cc| ("c" ++ self.ccIndex(cc)).asSymbol };   // for synth args: reads the bus continuously

// Set a CC to v (0..1): language copy, presses, and the bus. send: a function taking one OSC message
// (live: sends now; score: puts it into the score at the current time).
~ce.setCC = { |self, cc, v, send, force = false|
	var c = self.ccAlias[cc] ? cc, was = self.cc[c];
	self.cc[c] = v;
	send.([\c_set, self.ccBase + c, v]);
	self.uiSend('/ce/cc', c, v);
	// column state (lab columns keep their start values until a control moves; as Strudel, only a change counts)
	if(force or: { v != was }) { (self.ccHooks[c] ? []).do { |f| f.(v, send) } };
	if(self.isKnobCC(c)) { self.knobOut(c, v) };
	if(self.isFaderCC(c) and: { v != was }) { self.releasePickup(("c" ++ c).asSymbol); self.faderOut(c) };
	if(v > 0.5 and: { was <= 0.5 }) { self.pressCount[c] = (self.pressCount[c] ? 0) + 1; (self.pressFns[c] ? []).do(_.value); self.uiPush };
};
// fn(value, send) on every message of a CC (send: as in setCC, for state buses)
~ce.ccHooks = ();
~ce.onCC = { |self, cc, fn| var c = self.ccAlias[cc] ? cc; self.ccHooks[c] = (self.ccHooks[c] ? []).add(fn); self.own(\ccHooks, c, fn) };
// State bus: a control bus the language sets (a lab column's level, room, echo …): synths and strips map it
~ce.setState = { |self, name, v, send| self.stateVal[name] = v; send.([\c_set, self.stateBus[name], v]) };
~ce.onPress = { |self, cc, fn| var c = self.ccAlias[cc] ? cc; self.pressFns[c] = (self.pressFns[c] ? []).add(fn); self.own(\pressFns, c, fn) };
// Hooks and latches made inside ~ce.owning(owner, fn) belong to owner (a stem column) and leave with ~ce.dropHooks(owner),
// so a column swapped out of its slot stops reacting to the controls
~ce.own = { |self, where, key, item| self[\hookOwner] !? { |o| o[\hooks].add([where, key, item]) } };
~ce.owning = { |self, owner, fn| var was = self[\hookOwner];
	owner[\hooks] = owner[\hooks] ? List[]; self[\hookOwner] = owner; protect { fn.value } { self[\hookOwner] = was } };
~ce.dropHooks = { |self, owner|
	(owner[\hooks] ? []).do { |h| if(h[0] == \latches) { self.latches.remove(h[2]) } {
		self[h[0]][h[1]] = (self[h[0]][h[1]] ? []).reject { |f| f === h[2] } } };
	owner[\hooks] = List[] };
~ce.held = { |self, cc| self.cc[self.ccAlias[cc] ? cc] > 0.5 };
~ce.val = { |self, cc| self.cc[self.ccAlias[cc] ? cc] };

// Momentary button that steps through n states, one step per press (Strudel cycleButton)
~ce.cycleButton = { |self, cc, n, onChange|
	var b = (state: 0);
	self.onPress(cc, { b.state = (b.state + 1) % n; onChange.(b.state) });
	b
};

// A value that a button sets now but that takes over only at the next bar (len = 1) or next len-bar phrase.
// atBar(bar) is asked with the bar of the note being made; it remembers the previous value for notes that still
// belong to the old bar (port of barLatch in the Strudel tracks).
// Every latch is asked once per 16th by the step engine (~ce.tickLatches), whether a stem needs it or not, so it
// switches at its own bar line even while nobody reads it (the Strudel tracks query them via stateTaps).
~ce.latches = List[];
~ce.tickLatches = { |self, bar| self.latches.do { |l| l.atBar(bar) } };
~ce.latch = { |self, len = 1, start = 0, onSwitch|
	var l = (pending: start, now: start, prev: start, bar: -inf, len: len);
	self.latches.add(l);
	self.own(\latches, nil, l);
	l.atBar = { |l, bar|
		var b = (bar / l.len).floor;
		if(b > l.bar) {
			if(l.pending != l.now) { l.prev = l.now; l.now = l.pending; onSwitch.(l.now) } { l.prev = l.now };
			l.bar = b;
		};
		if(b >= l.bar) { l.now } { l.prev }
	};
	l
};
// Button → latch: each press picks the next of n patterns, taking over at the next bar (Strudel `change`)
~ce.change = { |self, cc, n, label, names, len = 1|
	var l = self.latch(len, 0, { |i| self.status(label, names !? { names[i] } ? i); self.uiPush });
	self.cycleButton(cc, n, { |s| l.pending = s; self.status(label ++ " (next)", names !? { names[s] } ? s) });
	// the UI shows the choice on button 1 of its column (Mode 1: CC 37-43, Mode 2: CC 85-91)
	self.uiRows[(if(cc > 52) { "colour:" ++ (cc - 84) } { "foundation:" ++ (cc - 36) }).asSymbol] = (latch: l, names: names);
	l
};
~ce.status = { |self, label, value| if(self.quiet != true) { "▣ %: %".format(label, value).postln } };

// Live MIDI: controllers are found automatically, also when they are plugged in later (checked every 2 s).
// A driver per device kind (one file each, loaded after this one: lcxl3-custom.scd, lcxl3-daw.scd, launchkey-mk4.scd) turns the
// device's MIDI into the engine's controls and the engine's output into the device's MIDI. A driver is an Event:
//   name, kind        the driver's name and the kind a port shows in the post window and the web view
//   portMatch(name)   true for a port this driver plays (midiKinds, first match wins)
//   opened(ce, src)   a port was connected (src: its MIDIEndPoint)
//   inCC(ce, uid, val, num, chan), inNote(ce, uid, note, vel, chan)   MIDI in → setCC, setLkCC, lkPlay, presses
//   outKnob(ce, uid, cc, v), outFader(ce, uid, cc), outLed(ce, uid, …), outScreen(ce, uid, …)
//                     engine out → the device
//   repaint(ce, uid)  LEDs, screen and knob positions of the device drawn again (~ce.repaint: every device)
//   watch(ce, uid)    called on every 2 s scan for each connected port (the DAW driver asks the LC its mode)
// A port no driver matches is listed in the post window and ignored, so it cannot change the track by accident.
~ce.midiKinds = [];
~ce.addDriver = { |self, d|
	self.midiKinds = self.midiKinds.add((opened: { }, inCC: { }, inNote: { [] }, outKnob: { }, outFader: { }, outLed: { },
		outScreen: { }, repaint: { }, watch: { }).putAll(d)) };
~ce.midiDriverOf = { |self, portName| self.midiKinds.detect { |d| d.portMatch(portName) } };
~ce.midiKindOf = { |self, portName| self.midiDriverOf(portName) !? { |d| d.kind } };
~ce.driverFor = { |self, uid| self.midiPorts[uid] !? { |p|
	self.midiKinds.detect { |d| if(p.driver.notNil) { d.name == p.driver } { d.kind == p.kind } } } };
~ce.midiPorts = ();    // uid → (name, kind, driver: the driver's name)
~ce.repaint = { |self| self.midiPorts.keysDo { |uid| self.driverFor(uid) !? { |d| d.repaint(self, uid) } } };
~ce.lkCC = 0 ! 128;
// The LC XL 3 knobs are endless but each device keeps its own value and sends it absolutely: with two Launch Controls
// (or a knob moved in the web view), turning a knob on the other device would jump the value to that device's own
// number. So a knob message counts as a MOVE, scaled to what is left ("value scaling"): turning up, the device's
// remaining travel to 127 is spread over the shared value's remaining range to 1 (turning down: to 0 over to 0), so
// both ends are always reachable and nothing jumps; where device and shared value agree it is 1:1, and a step never
// moves less than 1:1 (user, 2026-11-21: far apart, the short side felt dead for many steps). A device's first
// message for a knob only sets its reference (no change). Faders stay absolute (physical position).
// Knob feedback (user test 2026-11-22, sc/tools/lc-feedback-test.scd: an LC XL 3 in a custom mode takes a CC sent to
// its MIDI In as the knob's new value): every knob change, from any source (an LC, the web view, a script, a load), is
// sent to every Launch Control, so each device always holds the shared value and every turn is 1:1; the value scaling
// above only acts if a device missed a message.
~ce.lcRaw = ();   // uid → (cc → the last raw value 0..127 this Launch Control sent or was sent)
~ce.lcOuts = ();  // uid → the Launch Control's MIDI In (a MIDIOut; tests: anything that answers control(chan, cc, value))
~ce.lcChan = ();  // cc → the MIDI channel (0-based) the Launch Controls send it on (learned; unknown: all 16)
~ce.faderOut = { |self, c| self.midiPorts.keysDo { |uid| self.driverFor(uid) !? { |d| d.outFader(self, uid, c) } } };
~ce.knobOut = { |self, c, v| self.midiPorts.keysDo { |uid| self.driverFor(uid) !? { |d| d.outKnob(self, uid, c, v) } } };
// every knob to its current value on every Launch Control (after a load: the new track's values)
~ce.syncKnobs = { |self| ((13..36) ++ (61..84)).do { |c| if(self.ccAlias[c].isNil) { self.knobOut(c, self.cc[c]) } } };
// Faders and the Launchkey mod wheel have a physical position SC cannot set (no motor). Pickup ("soft takeover", user
// 2026-11-22): a device's fader changes nothing until it meets the current value (within 2 steps, or passing it between
// two messages); from then on 1:1. A value set from anywhere else (the other LC, the web view, a script, a load: the
// values start at 0) releases it again. The web view shows where an uncaught fader sits (/ce/phys key value; -1 = caught).
~ce.isFaderCC = { |self, cc| (cc >= 5 and: { cc <= 12 }) or: { cc >= 53 and: { cc <= 60 } } };
~ce.pickRaw = ();   // uid → (key → the device's last position 0..1)   key: \c<cc> (LC fader, after aliasing) or \lk1
~ce.caught = ();    // uid → (key → true once the device's fader has met the value)
~ce.releasePickup = { |self, key|
	self.caught.keysValuesDo { |uid, cg| if(uid != self.pickFrom and: { cg[key] == true }) { cg[key] = false;
		self.pickRaw[uid] !? { |r| r[key] !? { |p| self.uiSend('/ce/phys', key, p) } } } } };
~ce.pickup = { |self, uid, key, v, cur, set|
	var raw = self.pickRaw[uid] ?? { var e = (); self.pickRaw[uid] = e; e }, last = raw[key];
	var cg = self.caught[uid] ?? { var e = (); self.caught[uid] = e; e };
	raw[key] = v;
	if(cg[key] != true and: { ((v - cur).abs <= (2 / 127)) or: { last.notNil and: { (last - cur).sign != (v - cur).sign } } }) {
		cg[key] = true };
	if(cg[key] == true) { self.pickFrom = uid; set.value; self.pickFrom = nil; self.uiSend('/ce/phys', key, -1) }
		{ self.uiSend('/ce/phys', key, v) } };
// Fader behaviour (docs/features/controllers.md, Faders) for the Launch Control faders; the Launchkey mod wheel always
// has pickup. The player's setting Faders: 'pickup' (default, as above) or 'jump' (a move sets the value at once).
~ce.faderModes = [\jump, \pickup];
~ce.faderMode = \pickup;
// a new behaviour starts clean: no fader caught, no fader shown away from its value
~ce.setFaderMode = { |self, mode|
	var keys = Set[];
	mode = mode.asSymbol;
	if(self.faderModes.includes(mode) and: { mode != self.faderMode }) {
		self.pickRaw.do { |r| keys.addAll(r.keys) };
		keys.remove(\lk1);
		keys.do { |key| self.uiSend('/ce/phys', key, -1); self.pickRaw.do(_.removeAt(key)); self.caught.do(_.removeAt(key)) };
		self.faderMode = mode } };
~ce.faderMove = { |self, uid, num, v|
	var c = self.ccAlias[num] ? num, key = ("c" ++ c).asSymbol, set = { self.setCC(num, v, { |msg| self.server.sendMsg(*msg) }) };
	if(self.faderMode == \jump) { set.value; self.uiSend('/ce/phys', key, -1) } { self.pickup(uid, key, v, self.cc[c], set) } };
~ce.isKnobCC = { |self, cc| (cc >= 13 and: { cc <= 36 }) or: { cc >= 61 and: { cc <= 84 } } };
// Mode switch (user 2026-11-22): the physical faders stay where they are, but now send the other mode's CCs; while
// in the other mode a fader may have moved, so a "caught" state of the new mode's faders is stale. The first CC of a
// Launch Control from the other mode (CC 5-52 = Mode 1, 53-100 = Mode 2) releases that device's faders of the new
// mode and forgets their last positions (no "passing" from a stale spot); column 8 (aliased: one fader for both modes)
// stays caught.
~ce.lcMode = ();   // uid → 1 or 2, the mode the Launch Control sent its last CC from
~ce.lcModeSwitch = { |self, uid, num|
	var m = case { num >= 5 and: { num <= 52 } } { 1 } { num >= 53 and: { num <= 100 } } { 2 } { nil }, was = self.lcMode[uid];
	if(m.notNil) {
		self.lcMode[uid] = m;
		if(was != m) { self.uiPorts };
		if(was.notNil and: { was != m }) {
			var cg = self.caught[uid], raw = self.pickRaw[uid];
			((5..12) + (48 * (m - 1))).do { |f|
				if(self.ccAlias[f].isNil and: { self.ccAlias.includes(f).not }) {
					var key = ("c" ++ f).asSymbol;
					cg !? { cg[key] = false }; raw !? { raw[key] = nil } } } } } };
// A knob message from a Launch Control as a move (value scaling, above): at least 1:1 per step (the short side never
// feels dead), faster where the shared value must catch up
~ce.knobTurn = { |self, uid, num, val|
	var raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e }, last = raw[num], device = num;
	raw[num] = val;
	num = self.criticalKnob(uid, num);
	if(last.notNil and: { val != last }) {
		if(self.isEndless(num)) {
			self.setCC(num, self.endlessNext(self.val(num), val - last), { |msg| self.server.sendMsg(*msg) });
			if(self.endlessEdge(val)) { self.driverFor(uid) !? { |d| d[\centreKnob] !? { d.centreKnob(self, uid, device) } } } } {
		self.setCC(num, self.knobNext(last, val, self.val(num)), { |msg| self.server.sendMsg(*msg) }) } } };
// An endless knob (a stem's "endless": true, a CC a track adds to ~ce.endless) goes round: the value moves by
// the device's steps modulo 127 (0 and 100 % are the same point), and near either end the device's knob is put back
// in the middle so that it never stops (the devices take over a position sent to them)
// Critical knob mode: the Novation Button (CC 104, next to Solo/Arm) turns it on and off per LC; while on, a knob the
// track lists in criticalKnobs (device CC → its CC) turns that CC instead, the knobs that should never move by accident
// (020: Tune, BPM, Genre, Chords, Swing, Master trim)
~ce.criticalKnob = { |self, uid, num| var map = self.track !? { |t| t[\criticalKnobs] };
	if(map.notNil and: { (self.lcDaw[uid] !? { |st| st[\critical] }) == true }) { map[num] ? num } { num } };
~ce.criticalOn = { |self| self.lcDaw.any { |st| st[\critical] == true } };
// the device CCs whose knob shows the CC c while critical knob mode is on (its LED and position follow c)
~ce.criticalDevices = { |self, uid, c| var map = self.track !? { |t| t[\criticalKnobs] };
	if(map.notNil and: { self.lcDaw[uid] !? { |st| st[\critical] } == true }) { map.keys.asArray.select { |k| map[k] == c } } { [] } };
~ce.criticalToggle = { |self, uid| self.lcDaw[uid] !? { |st|
	if(self.track !? { |t| t[\criticalKnobs] } !? { true } ? false) {
		st.critical = (st[\critical] ? false).not;
		self.status("Critical knobs", if(st.critical) { "on" } { "off" });
		self.surfTell(st, if(st.critical) { "Critical knobs" } { "Critical off" });
		self.dawKnobs(uid); self.dawNames(uid); self.uiPush } } };
// The track's global Complexity (its global complexity CC, 0 without): a column's Complexity v reads v lifted towards
// 1, a step of cplx steps up to top more steps
~ce.globalCx = { |self| self.track !? { |t| t[\global] !? { |g| g[\complexity] !? { |c| self.val(c) } } } ? 0 };
~ce.complexityLift = { |self, v| v + (self.globalCx * (1 - v)) };
~ce.cplxLift = { |self, step, top = 3| (step + (top * self.globalCx).round.asInteger).min(top) };
// The track's global Swing (its global swing CC): the off 16ths later by up to a third of a 16th (~ce.stepPattern)
~ce.globalSwing = { |self| self.track !? { |t| t[\global] !? { |g| g[\swing] !? { |c| 0.33 * self.val(c) } } } ? 0 };
~ce.isEndless = { |self, num| (self[\endless] ? Set[]).includes(num) };
~ce.endlessNext = { |self, cur, steps| (((cur * 127).round + steps) % 127) / 127 };
// the LED of an endless knob lights as a circle: dark at 0 and 127 (the same point), brightest opposite
~ce.ledBrightness = { |self, cc, b| if(self.isEndless(cc)) { ((0.5 - (0.5 * cos(2pi * b / 127))) * 127).round.asInteger } { b } };
~ce.endlessEdge = { |self, raw| (raw <= 8) or: { raw >= 119 } };
// the shared value cur after a device's knob went from last to val (0..127)
~ce.knobNext = { |self, last, val, cur|
	(if(val > last) { cur + ((val - last) * max((1 - cur) / (127 - last), 1 / 127)) } {
		cur - ((last - val) * max(cur / last, 1 / 127)) }).clip(0, 1) };
// A knob that steps through choices (the stem menu) moves
// menuSense times as far as knobNext: the player's setting Knob menus (settings.mjs), 1.3 unless set
~ce.menuSense = 1.3;
~ce.menuNext = { |self, last, val, cur| (cur + ((self.knobNext(last, val, cur) - cur) * self.menuSense)).clip(0, 1) };
// A knob, fader or button of a Launch Control as the engine numbers it (Mode 2: + 48): knob value scaling, the fader
// behaviour, the Mode 1 / 2 fader handover, presses
~ce.lcControl = { |self, uid, val, num|
	self.lcModeSwitch(uid, num);
	case
	{ self.isKnobCC(num) } { self.knobTurn(uid, num, val) }
	{ self.isFaderCC(num) } { self.faderMove(uid, num, val / 127) }
	{ self.setCC(num, val / 127, { |msg| self.server.sendMsg(*msg) }) } };
// One CC message from a port (also usable without hardware, for tests)
~ce.midiCC = { |self, val, num, uid, chan| self.driverFor(uid) !? { |d| d.inCC(self, uid, val, num, chan) } };
// A Launchkey control: kept in lkCC; the track may turn it into state buses (lkCtl: level, room, echo)
~ce.setLkCC = { |self, num, v, send|
	if(self.lkGroups.notNil and: { (21..28).includes(num) }) {
		self.lkGroupVals[self.lkGroup] = (self.lkGroupVals[self.lkGroup] ? ()).put(num, v) };
	if(self.lkTarget.notNil and: { (21..28).includes(num) }) { self.lkPadTurn(num - 20, v) } {
		if(num == 1 and: { v != self.lkCC[num] }) { self.releasePickup(\lk1) };
		self.lkCC[num] = v;
		self.track !? { |t|
			t[\lkKeys] !? { |k| if(k[\cc] == num) { self.lkColumnSelect(v) } };
			t[\lkCtl] !? { |f| f.(self, num, v, send) } };
		if((21..28).includes(num)) { self.lkKnobOut(num, v) };
		self.uiSend('/ce/lkcc', num, v) } };
// A Launchkey knob (CC 21-28) turned on a device: it acts at once (the engine keeps the device's knobs at the values of
// their target, ~ce.lkKnobOut)
~ce.lkKnob = { |self, uid, num, val|
	self.setLkCC(num, val / 127, { |msg| self.server.sendMsg(*msg) });
	self.lkScreen(num, val) };
// A Launchkey key or pad (chan 0-based: 9 = MIDI channel 10, the drum pads): the track's notes, played at once —
// sent without a time stamp, so the server starts them on arrival (a few ms: audio buffer + MIDI), not with the
// patterns' look-ahead (s.latency). Offline renders play them as \ceLk events.
~ce.midiNote = { |self, note, vel, chan, uid| self.driverFor(uid) !? { |d| d.inNote(self, uid, note, vel, chan) } ? [] };
// A track with lkPadToggle (docs/features/stems.md, "Launchkey pads"): a tap on a drum pad that is off starts it (its
// loop from the next bar: the frame's stem reads ~ce.lkOn) at a level from the tap's velocity (the frame's
// lkPadVelocity) and makes it the knobs' target; a tap on a pad that plays stops it, and a target that stops hands the
// knobs back to the keys. The buttons beside the knobs step the target through the keys and the playing pads
// (~ce.lkTargetStep); Shift + click on the Live page targets any pad without starting or stopping it. While a pad is the target, the Launchkey knobs (CC 21-28) set its own values (knob 1-8,
// ~ce.lkPadValue; kept until the next load) and leave the keys' alone. The web UI and auto-perform send a pad as a tap.
~ce.lkOn = ();
~ce.lkPadSet = ();
~ce.lkTarget = nil;
~ce.lkPadToggles = { |self, chan| (chan == 9) and: { self.track !? { |t| t[\lkPadToggle] } ? false } };
// knob k (1-8) of a pad: as turned, else the frame's lkPadDefaults
~ce.lkPadValue = { |self, note, k| (self.lkPadSet[note] ? ())[k] ?? {
	self.track !? { |t| t[\frame] !? { |f| f[\lkPadDefaults] !? { f.lkPadDefaults(note)[k - 1] } } } } ? 0 };
~ce.lkPadName = { |self, note| self.track !? { |t| t[\lkPadNames] !? { |names| names[note - 36] } } ? note.asString };
// the name of knob k (1-8) of a pad: the frame's lkPadKnobName (per pad, optional), else the track's lkPadKnobNames
~ce.lkPadKnobName = { |self, note, k| self.track !? { |t| t[\frame] !? { |f| f[\lkPadKnobName] !? { f.lkPadKnobName(note, k) } }
	?? { t[\lkPadKnobNames] !? { |kn| kn[k - 1] } } } };
// the value knob num (21-28) acts on: the target pad's knob, else the keys'
~ce.lkKnobValue = { |self, num| if(self.lkGroups.notNil) { self.lkGroupVal(self.lkGroup, num) } { if(self.lkTarget.notNil) { self.lkPadValue(self.lkTarget, num - 20) } { self.lkCC[num] ? 0 } } };
// Knob groups (a frame's lkGroups: [(name, notes, knobs: names of knobs 1-8, start: (cc: value))]): the Launchkey knobs
// act on one group of pads at a time, each group keeping its own eight values (the knobs, endless, take over the
// group's values when the target changes). A long press on a pad (or the buttons beside the knobs) picks the group.
~ce.lkGroups = { |self| self.track !? { |t| t[\frame] !? { |f| f[\lkGroups] } } };
~ce.lkGroup = 0;
~ce.lkGroupVals = ();
~ce.lkGroupOf = { |self, note| self.lkGroups !? { |gs| gs.detectIndex { |g| g[\notes].includes(note) } } };
~ce.lkGroupVal = { |self, g, num| (self.lkGroupVals[g] ? ())[num]
	?? { self.lkGroups[g][\start] !? { |st| st[num] } } ?? { self.track[\lkStart][num] } ? 0 };
~ce.lkGroupCC = { |self, note, num| self.lkGroupVal(self.lkGroupOf(note) ? self.lkGroup, num) };
~ce.lkIsTarget = { |self, note| if(self.lkGroups.notNil) { self.lkGroupOf(note) == self.lkGroup } { note == self.lkTarget } };
~ce.lkGroupSet = { |self, g|
	self.lkGroup = g;
	(21..28).do { |n| self.lkCC[n] = self.lkGroupVal(g, n) };
	self.syncLkKnobs;
	(21..28).do { |n| self.uiSend('/ce/lkcc', n, self.lkKnobValue(n)) };
	self.status("Knobs", self.lkGroups[g][\name]);
	self.lkLeds; self.uiPush };
~ce.lkPadTurn = { |self, k, v| var note = self.lkTarget, num = k + 20;
	self.lkPadSet[note] = (self.lkPadSet[note] ? ()).put(k, v);
	// a frame may act on the turn at once (padTurn), not only at the pad's next note
	self.track !? { |t| t[\frame] !? { |f| f[\padTurn] !? { f.padTurn(t, note, k, v, { |msg| self.server.sendMsg(*msg) }) } } };
	self.status("Pad " ++ self.lkPadName(note), (self.lkPadKnobName(note, k) ? k).asString ++ " " ++ (v * 100).round.asInteger);
	self.lkKnobOut(num, v);
	self.uiSend('/ce/lkcc', num, v) };
// the knobs' target: a pad (36-51) or nil (the keys); every knob moves to the new target's value
~ce.lkTargetSet = { |self, note|
	// a frame with lkPadTarget: false has no target: the knobs act on every pad at once (the frame reads lkCC)
	self.lkTarget = if((self.track !? { |t| t[\frame] !? { |f| f[\lkPadTarget] } }) != false) { note };
	self.syncLkKnobs;
	(21..28).do { |n| self.uiSend('/ce/lkcc', n, self.lkKnobValue(n)) };
	self.status("Knobs", if(note.isNil) { "keys" } { "pad " ++ self.lkPadName(note) });
	self.lkLeds; self.uiPush };
// Shift + click on the Live page: the pad becomes the target, or the keys again when it was
~ce.lkTargetToggle = { |self, note| if(self.lkPadToggles(9)) {
	if(self.lkGroups.notNil) { self.lkGroupOf(note) !? { |g| self.lkGroupSet(g) } }
		{ self.lkTargetSet(if(self.lkTarget == note) { nil } { note }) } } };
// dir -1 / 1: the previous / next of the keys and the playing pads, round and round
~ce.lkTargetStep = { |self, dir|
	var ring;
	if(self.lkGroups.notNil) { ^if(self.lkPadToggles(9)) { self.lkGroupSet((self.lkGroup + dir).wrap(0, self.lkGroups.size - 1)) } };
	ring = [nil] ++ self.lkOn.keys.asArray.sort;
	if(self.lkPadToggles(9)) { self.lkTargetSet(ring.wrapAt((ring.indexOf(self.lkTarget) ? 0) + dir)) } };
~ce.lkToggle = { |self, note, on|
	note = note.asInteger;
	if(on) { self.lkOn[note] = true } { self.lkOn.removeAt(note) };
	self.status("Pad " ++ self.lkPadName(note), if(on) { "on" } { "off" });
	self.lkLeds; self.uiPush };
// a tap on a toggling pad (vel 0..1), from the device, the web UI or auto-perform
~ce.lkPadTap = { |self, note, vel|
	note = note.asInteger;
	case
	{ self.lkOn[note].notNil } { self.lkToggle(note, false); if(self.lkTarget == note) { self.lkTargetSet(nil) } }
	{ self.track[\frame] !? { |f| f[\lkPadVelocity] } !? { |pv|
			self.lkPadSet[note] = (self.lkPadSet[note] ? ()).put(pv[\knob], pv[\from] + ((pv[\to] - pv[\from]) * vel.clip(0, 1))) };
		self.lkToggle(note, true);
		self.lkTargetSet(note) } };
// A toggling pad on a device: a short press is a tap, acting on release; one held for ~ce.lkHoldSeconds moves the knobs'
// target to it (on the target: the keys again) and leaves it playing or stopped as it is
~ce.lkHoldSeconds = 0.4;
~ce.lkHeld = ();   // note → (vel) of a pad that is down and has neither tapped nor held yet
~ce.lkPadPress = { |self, note, vel|
	var press = (vel: vel);
	self.lkHeld[note] = press;
	SystemClock.sched(self.lkHoldSeconds, { if(self.lkHeld[note] === press) { self.lkPadHold(note) }; nil }) };
~ce.lkPadHold = { |self, note| if(self.lkHeld.removeAt(note).notNil) { self.lkTargetToggle(note) } };
~ce.lkPadRelease = { |self, note| self.lkHeld.removeAt(note) !? { |press| self.lkPadTap(note, press[\vel]) } };
// a note of a Launchkey (vel 0: released)
~ce.lkDeviceNote = { |self, note, vel, chan|
	case
	{ self.lkPadToggles(chan) } { if(vel > 0) { self.lkPadPress(note, vel) } { self.lkPadRelease(note) }; [] }
	{ vel > 0 } { self.lkPlay(note, vel, chan) }
	{ [] } };
~ce.lkPlay = { |self, note, vel, chan|
	if(self.lkPadToggles(chan)) { self.lkPadTap(note, vel); [] } { self.lkFire(note, vel, chan) } };
// A Launchkey key / pad from the device or the web UI: the track's notes at once; the UI lights the key / pad
~ce.lkFire = { |self, note, vel, chan|
	var r = self.lkRoute(note, vel, chan);
	self.uiSend('/ce/lknote', note, chan);
	self.playNow(r[\notes], r[\lanes], self.groups.src, r[\stem])
};
// What a key / pad plays: (notes, lanes, stem). A toggling pad (lkPadToggle) is a tap (~ce.lkPadTap) and plays nothing
// at once. The keys of a stem track with lkKeys play its chosen column into
// that column's strip (~ce.lkColumnNotes); the pads, and the keys of every other track, play the track's lkNote on
// the \lk stem, or where it says: an lkNote may return (notes, lanes, stem) instead of notes (~ce.fxPad).
~ce.lkRoute = { |self, note, vel, chan|
	var t = self.track;
	case
	{ self.lkPadToggles(chan) } { self.lkPadTap(note, vel); (notes: [], lanes: self.stemBus[\lk], stem: \lk) }
	{ (chan != 9) and: { t.notNil } and: { t[\lkKeys].notNil } } {
		(notes: self.lkColumnNotes(note, vel), stem: \lkKeys,
			lanes: t[\columns][t[\lkKeysSlot]] !? { |c| self.stemBus[c[\stemName]] }) }
	{ var r = t !? { t[\lkNote] !? { |f| f.(self, note, vel, chan) } } ? [];
		if(r.isKindOf(Event)) { r } { (notes: r, lanes: self.stemBus[\lk], stem: \lk) } }
};
// Knob 8 (CC 28) spreads the keys across the stereo field (0 = all in the middle, 1 = the lowest key of the keyboard window
// hard left, the highest hard right); the window follows the octave buttons: it moves to the octave of a key outside it
// (the player's keyboard does the same). A pan as Strudel has it, 0..1.
~ce.lkBase = 48;
~ce.lkKeyPan = { |self, note|
	if(note < self.lkBase or: { note > (self.lkBase + 24) }) { self.lkBase = 12 * (note / 12).floor };
	0.5 + (0.5 * self.lkCC[28] * ((2 * ((note - self.lkBase) / 24)) - 1))
};
// knob num (21-28) of the keys: a frame with knob groups keeps the keys' values in its group marked keys: true
~ce.lkKeysCC = { |self, num|
	self.lkGroups !? { |gs| gs.detectIndex { |g| g[\keys] == true } } !? { |g| self.lkGroupVal(g, num) } ? self.lkCC[num] };
// the pan for a key as a note arg: nothing at spread 0 (the voice keeps its own sound), else (pan: …)
~ce.lkKeyPanArgs = { |self, note| var p = self.lkKeyPan(note);
	if((self.lkKeysCC(28) > 0) and: { (self.track !? { |t| t[\lkKeys] !? { |k| k[\pan] } }) != false }) { (pan: p) } { () } };
// The drum pad bank of the Launchkey (knobs 1-8 send CC 31-38 there): what a pad hit takes from the knobs, all neutral at 0.
// Knob 1 pitch down (up to an octave), 2 brightness (the low-pass, read by the track), 3 thin (high-pass up), 4 drive,
// 5 pad spread (pad 1 left … pad 16 right), 6 boost (gain up to × 1.5). Returns (rate: factor, hp: Hz, gain: factor, base: the
// note's own args: shape, hp and pan).
~ce.lkPad = { |self, n| self.lkCC[30 + n] };
~ce.lkPadMods = { |self, i|
	var drive = 0.9 * self.lkPad(4), spread = self.lkPad(5);
	(rate: 2 ** self.lkPad(1).neg, hp: if(self.lkPad(3) > 0) { 40 * (50 ** self.lkPad(3)) } { 0 }, gain: 1 + (0.5 * self.lkPad(6)),
		base: (shape: drive, hp: if(self.lkPad(3) > 0) { 40 * (50 ** self.lkPad(3)) } { 0 }) ++ if(spread > 0) { (pan: 0.5 + (0.5 * spread * ((2 * (i / 15)) - 1))) } { () })
};
// Notes as the tracks make them (ce.note …, \lane, \hold and \at in 16ths, \msg entries), started at once (\at: later)
~ce.playNow = { |self, notes, lanes, group, stem|
	var bps = TempoClock.default.tempo, srv = self.server;
	// returns the node ids of the started synths; the fader at this moment (noteLevel), a note at level 0 is not played
	notes.collect { |n|
		var lv = self.noteLevel(stem, n[\lane]);
		if(n[\msg].notNil) { srv.sendMsg(*n[\msg]); nil } { if(lv <= 0) { nil } {
			var desc = SynthDescLib.global[n[\instrument]], args = List[], id = srv.nextNodeID;
			var e = n.copy.putAll((out: lanes[n[\lane] ? \main], hold: (n[\hold] ? 1) / 4 / bps, post: (n[\post] ? 1) * lv));
			desc !? { desc.controlNames.do { |k| e[k] !? { |v| args.add(k).add(v) } } };
			if((n[\at] ? 0) > 0) { srv.sendBundle(n[\at] / 4 / bps, [\s_new, n[\instrument], id, 0, group.asNodeID] ++ args.asArray) }
				{ srv.sendMsg(\s_new, n[\instrument], id, 0, group.asNodeID, *args) };
			id
		} }
	}.reject(_.isNil)
};
// Connect every port not yet connected; report what is new or gone
~ce.scanMidi = { |self|
	var now = (), found = List[];
	MIDIClient.list;   // re-read the ports (new plug-ins)
	MIDIClient.sources.do { |e|
		var name = e.device ++ " / " ++ e.name;
		now[e.uid] = name;
		if(self.midiPorts[e.uid].isNil) {
			var d = self.midiDriverOf(name), kind = d !? { d.kind };
			MIDIIn.connect(0, e);
			self.midiPorts[e.uid] = (name: name, kind: kind, driver: d !? { d.name });
			self.driverFor(e.uid) !? { |d| d.opened(self, e) };
			found.add(name -> kind);
		}
	};
	found.do { |f| "MIDI connected: %  → %".format(f.key, f.value ? "ignored (unknown controller)").postln };
	if(found.notEmpty) { self.uiPorts };
	self.midiPorts.keys.copy.do { |uid| if(now[uid].isNil) { self.midiGone(uid) } };
	self.midiPorts.keysDo { |uid| self.driverFor(uid) !? { |d| d.watch(self, uid) } };
	self.controlDecide;
	self.controlUi;
	if(found.notEmpty and: { self.midiPorts.values.any { |p| p.kind == \lc }.not }) {
		"No Launch Control XL 3 yet: plug one in, it is picked up within 2 s".warn };
};
// a port unplugged: forgotten (who has control stays as it is, lcxl3-keyboard.scd)
~ce.midiGone = { |self, uid|
	"MIDI gone: %".format(self.midiPorts[uid].name).postln;
	self.midiPorts.removeAt(uid); self.lcOuts.removeAt(uid);
	self.lcRaw.removeAt(uid); self.lcDaw.removeAt(uid); self.uiPorts;
	self.controlUi };
~ce.connectMidi = { |self|
	MIDIClient.initialized.not.if { MIDIClient.init(verbose: false) };
	MIDIdef.cc(\ce_midi, { |val, num, chan, src| self.midiCC(val, num, src, chan) }).permanent_(true);
	MIDIdef.noteOn(\ce_midi_notes, { |vel, note, chan, src| self.midiNote(note, vel, chan, src) }).permanent_(true);
	MIDIdef.noteOff(\ce_midi_noteoffs, { |vel, note, chan, src| self.midiNote(note, 0, chan, src) }).permanent_(true);
	self.scanMidi;
	if(self.midiPorts.values.any { |p| p.kind == \lc }.not) {
		"No Launch Control XL 3 found: plug one in, it is picked up within 2 s".warn };
	self.midiWatch.stop;
	self.midiWatch = SkipJack({ self.scanMidi }, 2, name: "ce_midi_watch");
};
);

// Scenario control change while rendering: sets the CC like a MIDI message would, at the event's time
(
Event.addEventType(\ceCtl, {
	var sb = ~schedBundleArray, srv = ~server, ce = topEnvironment[\ce];
	ce.setCC(~cc, ~v, { |msg| sb.(0, 0, srv, [msg]) }, ~force ? false);
});
// Scenario Launchkey control (lkCc, v) or key / pad (key, vel, chan) while rendering (not \note: Events have one)
Event.addEventType(\ceLk, {
	var sb = ~schedBundleArray, srv = ~server, ce = topEnvironment[\ce], parent = currentEnvironment;
	if(~key.isNil) { ce.setLkCC(~lkCc, ~v, { |msg| sb.(0, 0, srv, [msg]) }) } {
		var r = ce.lkRoute(~key, ~vel, ~chan), notes = r[\notes];
		if(notes.notEmpty) {
			var e = (type: \ceMulti, notes: notes.reject { |n| n[\msg].notNil }, msgs: notes.select { |n| n[\msg].notNil },
				lanes: r[\lanes], group: ce.groups.src, stem: r[\stem]);
			[\server, \latency, \schedBundleArray, \schedBundle].do { |k| e[k] = parent[k] };
			e.play
		}
	}
});
)
