// The computer keyboard as one more Launch Control surface (docs/features/live-mode.md, "Computer keyboard"). The Live
// page and the player turn keys into acts (`key name 1|0`, `keybtn num value mode`, `keyknob num value mode`,
// stempages.scd ~ce.act); SC runs them through the same surface code as a real LC (lcxl3-surface.scd), on a virtual LC
// without a MIDI port: Page ▲ ▼, Track ◀ ▶, Solo/Arm, Mute/Select, the small button and Shift. It has its own mode, layer,
// Edit target and held modifiers, like any LC, and its screen's three lines go to the Live page (/ce/surface, `screen`).
// The column buttons and the knobs stay on the Live page: a click while Solo or Mute is held (or with Alt, for Edit) goes
// through ~ce.kbdButton and so through the surface (solo, mute, Edit); a move of a knob or fader while the binding page
// is open goes to ~ce.kbdKnob (it picks the target, or sets a Fade / LFO value). Anything else is as before.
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
	self.kbdLc;
	case
	{ name == \shift } { self.dawShift(self.kbdUid, down > 0) }
	{ num.notNil and: { [\play, \record].includes(name).not } } { self.dawButton(self.kbdUid, num, if(down > 0) { 127 } { 0 }) };
	self.surfUi };
// a column button (device number 37-52, Mode 1) pressed (val > 0) or let go (0) on the Live page's panel of mode m: the
// surface takes it (solo, mute, Edit, the binding page's confirm), or it is the plain CC press
~ce.kbdButton = { |self, num, val, m|
	var st = self.kbdLc, cc;
	if(num.inclusivelyBetween(37, 52)) {
		if(val > 0) { self.kbdFollow(m) };
		if(self.surfColumnButton(self.kbdUid, num, val).not) {
			cc = if((num - 37) % 8 == 7) { num } { num + (48 * (st.mode - 1)) };
			self.setCC(cc, (val > 0).binaryValue, { |msg| self.server.sendMsg(*msg) }) };
		self.surfUi } };
// a knob or fader (device number 5-36, Mode 1) moved to val (0-127) while the binding page is open
~ce.kbdKnob = { |self, num, val, m|
	self.kbdLc;
	self.kbdFollow(m);
	self.bindPageInput(self.kbdUid, num, val);
	self.surfUi };
)
