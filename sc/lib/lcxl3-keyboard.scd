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
// never both. The first MIDI scan of a run decides: an LC plugged in drives, else the keys (controlDecide). From then
// on only the player's Settings choice changes it (the `control` act): plugging an LC in or out never does. The side
// without control is ignored: an LC's screen says "keyboard control", the keys do nothing. A switch hands the macro
// page, the mode and the knob pages over, so one goes on where the other was; the side that lost control goes back to
// Play and Pattern.
~ce.control = nil;   // \lc or \keyboard once decided; the engine carries it from one track load to the next
~ce.lcCount = { |self| self.midiPorts.values.select { |p| p.kind == \lc }
	.collect { |p| p.name.asString.split($/)[0].stripWhiteSpace }.asSet.size };
~ce.controlNow = { |self| self.control ?? { if(self.lcCount > 0) { \lc } { \keyboard } } };
// true when the device uid (an LC, or kbdUid) may drive the surface now
~ce.controlBy = { |self, uid| (uid == self.kbdUid) == (self.controlNow == \keyboard) };
~ce.controlDecide = { |self| if(self.control.isNil) { self.control = self.controlNow;
	self.logEvent(\control, self.control); self.controlUi } };
// the Settings choice: \lc or \keyboard, also with no LC plugged in (one plugged in later drives at once)
~ce.controlSet = { |self, which|
	var was = self.controlNow;
	which = which.asSymbol;
	if([\lc, \keyboard].includes(which)) {
		self.control = which;
		if(which != was) {
			self.controlHand(which);
			self.logEvent(\control, which);
			self.status("Control", if(which == \lc) { "Launch Control" } { "keyboard" }) } };
	self.controlUi };
~ce.controlHand = { |self, to|
	var lcs = self.lcDaw.keys.asArray.reject { |u| u == self.kbdUid }, src, clear;
	src = if(to == \keyboard) {
		lcs.collect { |u| self.lcDaw[u] }.detect { |st| st.state == \on } ?? { lcs.first !? { |u| self.lcDaw[u] } } } {
		self.lcDaw[self.kbdUid] };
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
	var json = self.toJSON((control: self.controlNow, lcs: self.lcCount));
	if(json != self.controlSent) { self.controlSent = json; self.uiAddr !? { |a| try { a.sendMsg('/ce/control', json) } } } };
)
