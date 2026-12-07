// The computer keyboard as one more Launch Control surface (docs/features/live-mode.md, "Computer keyboard"). The Live
// page and the player turn keys into acts (`key name 1|0`, `keybtn num value mode`, `keyknob num value mode`,
// stempages.scd ~ce.act); SC runs them through the same surface code as a real LC (lcxl3-surface.scd), on a virtual LC
// without a MIDI port: Page ▲ ▼, Track ◀ ▶, Solo/Arm, Mute/Select, the small button and Shift. It has its own mode, layer,
// Edit target and held modifiers, like any LC, and its screen's three lines go to the Live page (/ce/surface, `screen`).
// The column buttons and the knobs stay on the Live page: a click while Solo or Mute is held (or with Alt, for Edit) goes
// through ~ce.kbdButton and so through the surface (solo, mute, Edit); a move of a knob or fader while the binding page
// is open goes to ~ce.kbdKnob (it picks the target, or sets a Fade / LFO value). Anything else is as before.
// Keys and Launch Controls never drive the surface together (controlNow, below): the keys act only while the keyboard has
// control.
(
~ce.kbdUid = \keyboard;
~ce.kbdLc = { |self| self.lcDaw[self.kbdUid] ?? {
	var st = (name: "keyboard", out: nil, state: \on, mode: 1);
	self.lcDaw[self.kbdUid] = st; st } };
// the Live page's panel of mode m (1 | 2) is the one acted on: the keyboard LC follows it
~ce.kbdFollow = { |self, m| var st = self.kbdLc;
	if([1, 2].includes(m) and: { m != st.mode }) { self.dawMode(self.kbdUid, m) } };
// a named button (page-up, page-down, track-left, track-right, solo, mute, small) or shift, down 1 or up 0
~ce.kbdKey = { |self, name, down|
	var num = self.dawButtons.findKeyForValue(name);
	if(self.controlBy(self.kbdUid)) {
	self.kbdLc;
	case
	{ name == \shift } { self.dawShift(self.kbdUid, down > 0) }
	{ num.notNil and: { [\play, \record].includes(name).not } } { self.dawButton(self.kbdUid, num, if(down > 0) { 127 } { 0 }) };
	self.surfUi } };
// a column button (device number 37-52, Mode 1) pressed (val > 0) or let go (0) on the Live page's panel of mode m: the
// surface takes it (solo, mute, Edit, the binding page's confirm), or it is the plain CC press
~ce.kbdButton = { |self, num, val, m|
	var st, cc;
	if(self.controlBy(self.kbdUid) and: { num.inclusivelyBetween(37, 52) }) {
		st = self.kbdLc;
		if(val > 0) { self.kbdFollow(m) };
		if(self.surfColumnButton(self.kbdUid, num, val).not) {
			cc = if((num - 37) % 8 == 7) { num } { num + (48 * (st.mode - 1)) };
			self.setCC(cc, (val > 0).binaryValue, { |msg| self.server.sendMsg(*msg) }) };
		self.surfUi } };
// a knob or fader (device number 5-36, Mode 1) moved to val (0-127) while the binding page is open
~ce.kbdKnob = { |self, num, val, m|
	if(self.controlBy(self.kbdUid)) {
		self.kbdLc;
		self.kbdFollow(m);
		self.bindPageInput(self.kbdUid, num, val);
		self.surfUi } };

// Who drives the surface (docs/features/live-mode.md, "Keyboard or Launch Control"): the Launch Controls or the keys,
// never both. A plugged-in LC drives by default, and every LC plugged in takes over again; the keys drive while no LC is
// plugged in, or when chosen while one is (the `control` act, the Live sidebar). The side without control is ignored: an
// LC's screen says "keyboard control", the keys do nothing. A switch hands the macro page, the mode and the knob pages
// over, so one goes on where the other was; the side that lost control goes back to Play and Pattern.
~ce.control = \keyboard;   // the side that has control, as last handed over (controlCheck)
~ce.controlPick = nil;     // \keyboard: chosen while an LC is plugged in; cleared by an LC plugged in
~ce.controlLcs = 0;        // Launch Controls plugged in at the last check
~ce.lcCount = { |self| self.midiPorts.values.select { |p| p.kind == \lc }
	.collect { |p| p.name.asString.split($/)[0].stripWhiteSpace }.asSet.size };
~ce.controlNow = { |self| if(self.lcCount > 0 and: { self.controlPick != \keyboard }) { \lc } { \keyboard } };
// true when the device uid (an LC, or kbdUid) may drive the surface now
~ce.controlBy = { |self, uid| (uid == self.kbdUid) == (self.controlNow == \keyboard) };
// after a port came or went, or a choice: an LC plugged in clears the choice; a change of side hands over (from: an LC
// that just went, else the side that had control)
~ce.controlCheck = { |self, from|
	var n = self.lcCount, now;
	if(n > self.controlLcs or: { n == 0 }) { self.controlPick = nil };
	self.controlLcs = n;
	now = self.controlNow;
	if(now != self.control) {
		self.control = now;
		self.controlHand(now, from ?? { self.controlGone });
		self.logEvent(\control, now);
		self.status("Control", if(now == \lc) { "Launch Control" } { "keyboard" }) };
	self.controlGone = nil;
	self.controlUi };
// the Live sidebar's choice: \lc (only with an LC plugged in) or \keyboard
~ce.controlSet = { |self, which|
	which = which.asSymbol;
	case
	{ which == \keyboard } { self.controlPick = \keyboard }
	{ which == \lc and: { self.lcCount > 0 } } { self.controlPick = nil }
	{ which == \lc } { self.status("Control", "no Launch Control plugged in") };
	self.controlCheck };
~ce.controlHand = { |self, to, from|
	var lcs = self.lcDaw.keys.asArray.reject { |u| u == self.kbdUid }, src, clear;
	src = from ?? { if(to == \keyboard) {
		lcs.collect { |u| self.lcDaw[u] }.detect { |st| st.state == \on } ?? { lcs.first !? { |u| self.lcDaw[u] } } } {
		self.lcDaw[self.kbdUid] } };
	clear = { |st| var d = self.surfOf(st);
		d.context = \play; d.target = nil; d.armed = nil; d.menu = nil; d.held = nil; d.holding = nil; d.shift = false;
		d.note = nil; d.swallow = Set[]; d };
	if(to == \keyboard) {
		var st = self.kbdLc, d = clear.(st);
		src !? { var s = self.surfOf(src); d.layer = s.layer; d.pages = s.pages.copy; d.shown = s.shown;
			if(src.mode != st.mode) { self.dawMode(self.kbdUid, src.mode) } };
		lcs.do { |u| var o = self.lcDaw[u]; clear.(o).layer = 0; self.dawRepaint(u) } } {
		lcs.do { |u| var st = self.lcDaw[u], d = clear.(st);
			src !? { var s = self.surfOf(src); d.layer = s.layer; d.pages = s.pages.copy; d.shown = s.shown };
			self.caught[u] = (); self.pickRaw[u] = ();
			if(src.notNil and: { src.mode != st.mode }) { self.dawMode(u, src.mode) } { self.dawRepaint(u) } };
		self.lcDaw[self.kbdUid] !? { |st| clear.(st).layer = 0 } };
	self.surfUi; self.macroUi };
~ce.controlUi = { |self|
	var json = self.toJSON((control: self.control, lcs: self.controlLcs, picked: self.controlPick == \keyboard));
	if(json != self.controlSent) { self.controlSent = json; self.uiAddr !? { |a| try { a.sendMsg('/ce/control', json) } } } };
)
