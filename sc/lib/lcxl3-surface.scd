// The LC XL 3 surface on stem tracks (docs/features/controllers.md, "Surface"): contexts, the held Solo/Arm and
// Mute/Select modifiers of the column buttons, knob pages, the stem menu, mute / solo, and the colours that show them. lcxl3-daw.scd hands it the
// buttons, the Shift CC and the knobs; it answers whether it took them (else the driver does its phase 1 job).
// Per LC (st = ~ce.lcDaw[uid], st.surf): context (\play | \edit | \browse), target (Edit: a slot), armed (Browse: a
// slot), held (the modifier held: \solo, \mute or nil), pages (slot → page), Shift.
// Values, mutes, solos and swaps are the track's: shared by every LC, the last move wins.
// Column buttons: live by default (button 1 Pattern, button 2 the add-on). Held Solo/Arm + button 1 solos the column,
// held Mute/Select + button 2 mutes it, at the next bar (stemtrack.scd); other buttons do nothing while one is held.
// On a macro page, a bank button held and column 8's knob 1 / 2 turned set that macro's length and intensity; holding
// never starts it, a tap does (surfMacroHold, macros.scd).
// A held LFO button (top left of the FX & LFO page, both modes) sets an LFO with column 8's knobs 1-3 (Rate, Depth,
// Shape) and latches it onto a stem's knob 1-3 or Level fader when that control is moved (surfLfoInput); the control
// itself does not move. Releasing it starts nothing.
// The FX & LFO page (the last macro page): LFO, then one button per control the mode's stems have (Brightness, Space,
// each stem's knob 3, the Strip's Low cut / Pan / Echo …), Swap. Held, each stem shows that control on one knob: lit at
// its value on the main knob it sits on, or, from the background, on the knob of its row (Echo, Strip knob 3: knob 3);
// every other knob of columns 1-7 is dark and does nothing. Turning a lit knob moves the control; one from the
// background stays on that knob, and the control it covered takes its place in the background (stempages.scd, knob
// layout). Column 8 stays.
// A stem is swapped by holding Swap (a macro bank's button 16) and turning that column's knobs 1-3 (Browse); the button
// over Swap cancels while it pulses red. Shift + button 2 edits a column (Edit; again: ends Edit).
// The Solo/Arm LED always shines blue, Mute/Select red.
// Contexts:
//   Play    knobs = each column's page (1 until Edit pages it); Track ◀ ▶ = Mode 1 / 2; Page ▲ / ▼ step the column
//           buttons' layer: Pattern → macro banks 1 + 2 → (3 + 4 …) → Pattern (macros.scd): Mode 1 shows the first bank of
//           the pair, Mode 2 the second. In a bank each of the 16 buttons (column 8 too) fires its macro, again stops it; Shift + button 2 of columns 1-7 still edits
//   Edit    the target's bottom button pulses; Page ▲ / ▼ step its knob page, Track ◀ ▶ move the target, Shift +
//           Track ◀ sets its page back to its defaults, Shift + Track ▶ steps every column's page. A column keeps its
//           page after Edit (its knobs stay on it in Play)
//   Browse  the stem menu (stemmenu.scd), only while Swap is held: screen rows Category, Stem, Version, scrolled by the
//           knobs 1-3 of the column being turned (also Track ◀ ▶ = category, Page ▲ ▼ = stem); it opens on the playing
//           stem; releasing Swap confirms (swap at the next bar; on the playing stem: no change)
// Top buttons: yellow = soloed, dark = silent (muted, or another column soloed); bottom buttons: red = muted. The small button (CC 104) opens the binding page (lcxl3-bind.scd).
// Hand-written .scd tracks (and a track with `surface: false`, or its frame's): Pattern only, Play only, phase 1 jobs.
// Device facts the colours rely on (flash ch 2, pulse ch 3, two colours per mode button; CC 104 has no LED, knobs
// report no touch): docs/reference/lcxl3-daw-mode.md.
(
~ce.surfChan = (static: 0, flash: 1, pulse: 2);
// palette colours (ch 1-3 CC) and RGB (sysex) of the surface; on the pattern page every column button is white (plain)
~ce.surfColours = (swap: [37, [0, 110, 127]], lfo: [56, [127, 45, 95]], mark: 13, select: 3, mute: 5, arm: 45, solo: 13, confirm: 21, cancel: 5, bottom: 3,
	muted: [5, [127, 0, 0]], soloed: [13, [127, 110, 0]], plain: [3, [110, 110, 110]]);
~ce.roleGroup = (kick: \low, sub: \low, bass: \low, perc: \drums, hats: \drums, clap: \drums, keys: \harmony,
	chords: \harmony, pad: \harmony, lead: \lead, texture: \texture, fx: \texture);

~ce.surfOn = { |self| var t = self.track;
	t.notNil and: { t[\mix].notNil } and: { t[\lab] != true } and: { t[\surface] != false }
		and: { (t[\frame] ? ())[\surface] != false } };
~ce.surfFresh = { |self| (context: \play, target: nil, armed: nil, held: nil, pages: (),
	shift: false, swallow: Set[], note: nil, menu: nil, showSoon: false, layer: 0, shown: nil, holding: nil) };
~ce.surfOf = { |self, st| st.surf ?? { var s = self.surfFresh; st.surf = s; s } };
// a load: every LC back to Play and Pattern
~ce.surfLoad = { |self| self.lcDaw.do { |st| st.surf = self.surfFresh; st.ledMode = () } };
~ce.surfSlot = { |self, st, col| if(col.inclusivelyBetween(1, 7)) { (st.mode.asString ++ ":" ++ col).asSymbol } };
~ce.surfCol = { |self, slot| slot.asString[2].digit };
~ce.surfColumn = { |self, slot| self.track !? { |t| t[\columns] !? { |c| c[slot] } } };
~ce.surfPage = { |self, st, slot| self.surfOf(st).pages[slot] ? 1 };
~ce.surfTell = { |self, st, text| var s = self.surfOf(st); s.note = text; self.surfScreen(st) };

// --- input (from lcxl3-daw.scd): each returns true when the surface took the message ---
~ce.surfShift = { |self, uid, down| self.lcDaw[uid] !? { |st| self.surfOf(st).shift = down } };
~ce.surfButton = { |self, uid, num, val|
	var st = self.lcDaw[uid], s = self.surfOf(st), name = self.dawButtons[num], down = val > 0, on = self.surfOn;
	var page = ['page-up', 'page-down'].includes(name), up = name == 'page-up';
	case
	{ s.context == \bind and: { on } } { if(down) { self.bindPageButton(uid, name) }; true }
	{ name == \small } { if(down and: { on }) { self.bindPageToggle(uid) }; true }
	{ [\mute, \solo].includes(name) } {
		if(down and: { on }) {
			s.held = name };
		if(down.not and: { s.held == name }) { s.held = nil };
		true }
	{ on.not } { false }
	{ down.not } { true }
	{ s.context == \play and: { page } } { self.surfLayer(uid, if(up) { 1 } { -1 }); true }
	{ s.context == \play and: { ['track-left', 'track-right'].includes(name) } } {
		self.dawMode(uid, (st.mode - 1 + if(name == 'track-right') { 1 } { -1 }) % self.dawModes + 1); true }
	{ s.context == \play } { false }
	{ page } {
		if(s.context == \edit) { self.surfColumn(s.target) !? { |col| var n = self.pageCount(col);
			s.pages[s.target] = ((s.pages[s.target] ? 1) - 1 + if(up) { 1 } { -1 }) % n + 1;
			self.surfShow(uid) } } {
			s.menu !? { |m| if(self.menuStep(m, 1, if(up) { -1 } { 1 })) { self.surfMenuShow(uid) } } };
		true }
	{ ['track-left', 'track-right'].includes(name) } { var dir = if(name == 'track-right') { 1 } { -1 };
		if(s.context == \edit) {
			case
			{ s.shift and: { dir < 0 } } { self.resetPage(s.target, s.pages[s.target] ? 1) }
			{ s.shift } { (1..7).do { |c| self.surfSlot(st, c) !? { |slot| self.surfColumn(slot) !? { |col|
				s.pages[slot] = (s.pages[slot] ? 1) % self.pageCount(col) + 1 } } }; self.surfShow(uid) }
			{ var c = self.surfCol(s.target), next = (1..7).collect { |i| (c - 1 + (dir * i)) % 7 + 1 }
				.detect { |i| self.surfColumn(self.surfSlot(st, i)).notNil };
			next !? { self.surfTarget(uid, self.surfSlot(st, next)) } } } {
			s.menu !? { |m| if(self.menuStep(m, 0, dir)) { self.surfMenuShow(uid) } } };
		true }
	{ false } };
// a column's button (device number 37-52); column 8 is never the surface's
~ce.surfColumnButton = { |self, uid, num, val|
	var st = self.lcDaw[uid], s = self.surfOf(st), col = (num - 37) % 8 + 1, b1 = num <= 44, slot = self.surfSlot(st, col);
	case
	{ val <= 0 and: { s.holding.notNil } and: { s.holding[\num] == num } } { self.surfMacroRelease(uid, num); true }
	{ val <= 0 } { s.swallow.remove(num).notNil }
	{ s.context == \bind and: { col == 8 } and: { self.surfOn } } { s.swallow.add(num); self.bindPageConfirm(uid, b1); true }
	{ self.surfOn and: { s.layer > 0 } and: { s.holding.notNil } and: { s.holding[\swap] } } { s.swallow.add(num);
		if(num == self.surfSwapCancel) { self.surfSwapCancelNow(uid) }; true }
	{ self.surfOn and: { s.context == \play } and: { s.layer > 0 } and: { s.holding.notNil } } { s.swallow.add(num); true }
	{ self.surfOn and: { s.context == \play } and: { s.layer > 0 } and: { (s.shift and: { col <= 7 }).not } } {
		s.swallow.add(num); self.surfMacroHold(uid, num, if(b1) { col - 1 } { col + 7 }); true }
	{ slot.isNil or: { self.surfOn.not } } { false }
	{ s.shift } { s.swallow.add(num);
		case
		{ b1 } { }
		{ s.context == \edit and: { slot == s.target } } { self.surfLeave(uid) }
		{ self.surfTarget(uid, slot) };
		true }
	{ s.held.notNil } { s.swallow.add(num);
		if(s.held == \solo and: { b1 }) { self.solo(slot) } { if(s.held == \mute and: { b1.not }) { self.mute(slot) } }; true }
	{ false } };
// While LFO is held (surfMacroHold): column 8's knobs set the LFO's Rate, Depth and Shape; a stem's knob 1-3 or fader is not
// moved but gets an LFO of the configuration at that moment (again on the same control only after the configuration
// changed); the column 8 fader (Master) works as always. A fader's pickup waits for the fader to meet its value again.
// true = taken
~ce.surfLfoInput = { |self, uid, num, val|
	var st = self.lcDaw[uid], s = st !? { st.surf }, h = s !? { s.holding };
	if(h.isNil or: { h[\lfo] != true } or: { self.surfOn.not } or: { s.context != \play } or: { num < 5 } or: { num > 36 }) { false } {
		var col = self.dawCol(num), plus = 48 * (st.mode - 1), raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
		var last = raw[num + plus];
		case
		{ col == 8 and: { num < 13 } } { false }
		{ col == 8 } {
			raw[num + plus] = val;
			if(last.notNil and: { val != last }) { h[\turned] = true;
				self.lfoConfigTurn(self.lfoKnobs[num], last, val); self.dawNameKnob(uid, num) };
			true }
		{ var slot = self.surfSlot(st, col), text = self.surfKnobTarget(st, num), tg, r;
			if(num >= 13) { raw[num + plus] = val } { self.lfoFaderHeld(uid, num + plus, val) };
			if(h[\applied][num] != self.lfoText) {
				h[\applied][num] = self.lfoText;
				tg = self.bindTarget(text);
				if(tg.isNil) { self.surfTell(st, "% is empty".format(slot)) } {
					r = self.lfoApply(tg);
					s.note = if(r.isString) { "LFO " ++ r } { "% on %".format(self.lfoShape, tg.name) };
					self.surfScreen(st) } };
			true } } };
// While a Call or phased macro is held (macros.scd, Call, phases): a stem's knob 1-3 does not move but puts the stem
// into group (phase) 1-3; the hold's first touch starts new groups. true = taken
~ce.surfCallInput = { |self, uid, num, val|
	var st = self.lcDaw[uid], s = st !? { st.surf }, h = s !? { s.holding };
	if(h.isNil or: { h[\name].isNil } or: { self.surfOn.not } or: { s.context != \play } or: { num < 13 } or: { num > 36 }
		or: { self.dawCol(num) > 7 } or: { self.macroGroupable(h[\name]).not }) { false } {
		var slot = self.surfSlot(st, self.dawCol(num)), raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
		var row = if(self.macroPickOf(h[\name]).notNil) { 0 } { (num - 13) div: 8 };
		raw[num + (48 * (st.mode - 1))] = val;
		if(self.surfColumn(slot).isNil) { self.surfTell(st, "% is empty".format(slot)) } {
			s.note = self.macroCallText(h[\name]);
			if(h[\grouped] != true or: { h[\last] != [slot, row] }) {
				s.note = self.macroCallTouch(h[\name], slot, row, h[\grouped] != true);
				h[\grouped] = true; h[\turned] = true; h[\last] = [slot, row] };
			self.surfScreen(st) };
		true } };
// a fader moved while LFO is held: it keeps its value, so the device's fader is away from it until it meets it again
~ce.lfoFaderHeld = { |self, uid, num, val|
	var c = self.ccAlias[num] ? num, key = ("c" ++ c).asSymbol;
	self.lcModeSwitch(uid, num);
	self.faderSet[c] = val / 127;
	if(self.faderModeOf(uid) == \pickup) {
		(self.pickRaw[uid] ?? { var e = (); self.pickRaw[uid] = e; e })[key] = val / 127;
		(self.caught[uid] ?? { var e = (); self.caught[uid] = e; e })[key] = false };
	self.uiSend('/ce/phys', key, val / 127) };
// a knob (device number 13-36) of a column on page 2 or 3 moves that page's knob (value scaling as knobTurn); an
// unused knob of a page does nothing
~ce.surfConfigKnobs = (20: \length, 28: \intensity);
~ce.surfKnob = { |self, uid, num, val|
	var st = self.lcDaw[uid], info = self.surfKnobInfo(st, num), s = self.surfOf(st);
	case
	{ s.holding.notNil and: { s.holding[\swap] } and: { self.surfOn } and: { num >= 13 } and: { self.dawCol(num) <= 7 } } {
		var slot = self.surfSlot(st, self.dawCol(num)), raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
		if(s.holding[\cancelled].not and: { s.armed != slot } and: { self.surfColumn(slot).notNil }) { self.surfArm(uid, slot) };
		if(s.holding[\cancelled].not and: { s.armed == slot } and: { s.menu.notNil }) {
			raw[num + (48 * (st.mode - 1))] = val;
			if(self.menuKnob(s.menu, (num - 13) div: 8, val)) { self.surfMenuShow(uid, num) } };
		true }
	{ self.surfConfigKnobs[num].notNil and: { self.surfOn } and: { s.context == \play } and: { s.holding.notNil }
		and: { s.holding[\swap].not } and: { s.holding[\knob].isNil } } {
		var raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e }, key = num + (48 * (st.mode - 1)), last = raw[key];
		raw[key] = val;
		if(last.notNil and: { val != last } and: { s.holding[\name].notNil }) {
			s.holding[\turned] = true;
			self.macroConfigTurn(s.holding[\name], self.surfConfigKnobs[num], last, val);
			self.dawNameKnob(uid, num) };
		true }
	{ info.notNil and: { info[\menu].notNil } } {
		var raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
		raw[num + (48 * (st.mode - 1))] = val;
		if(self.menuKnob(info[\menu], info[\n] - 1, val)) { self.surfMenuShow(uid, num) }; true }
	{ info.isNil } { false } {
		var raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e }, key = num + (48 * (st.mode - 1)), last = raw[key];
		raw[key] = val;
		if(info[\dark] != true and: { last.notNil } and: { val != last }) {
			if(self.surfKnobHeld(st).notNil) { s.holding[\turned] = true;
				if(info[\place] >= 3) { self.knobForward(info[\slot], info[\place]); self.lcDaw.keysDo { |u| self.surfShow(u) } } };
			case
			{ info[\id].notNil } { self.setPage(info[\id], self.knobNext(last, val, info[\v]), { |m| self.server.sendMsg(*m) }) }
			{ info[\cc].notNil } { self.setCC(info[\cc], self.knobNext(last, val, info[\v]), { |m| self.server.sendMsg(*m) }) } };
		true } };
// what a knob of columns 1-7 drives, as a binding target ('1:3 k1', '1:3 p2 k3', '1:3 level')
~ce.surfKnobTarget = { |self, st, num| var slot = self.surfSlot(st, self.dawCol(num)), info = self.surfKnobInfo(st, num);
	case
	{ (info !? { |x| x[\id] }).notNil } { info[\id] }
	{ (info !? { |x| x[\cc] }).notNil } { "% k%".format(slot, info[\n]) }
	{ num <= 12 } { "% level".format(slot) }
	{ "% k%".format(slot, (num - 13) div: 8 + 1) } };

// --- macro banks (macros.scd) ---
~ce.surfLayer = { |self, uid, dir| var st = self.lcDaw[uid], s = self.surfOf(st), n = self.surfKnobsLayer + 1;
	var was = s.layer;
	s.layer = (s.layer + dir) % n; s.shown = nil; s.note = nil; s.holding = nil;
	if(was > 0 and: { s.layer == 0 }) { self.faderBackFromSet(uid) };
	self.status(st.name, if(s.layer == 0) { "pattern" } { self.surfPageName(st) });
	self.surfShow(uid) };
// the bank an LC shows: a layer holds a pair of banks, Mode 1 the first, Mode 2 the second
~ce.surfBank = { |self, st| ((self.surfOf(st).layer - 1) * 2) + (st.mode - 1) };
// the FX & LFO page: the layer after the macro banks
~ce.surfKnobsLayer = { |self| ((self.macroBanks ? []).size / 2).ceil.asInteger + 1 };
~ce.surfKnobsPage = { |self, st| self.surfOf(st).layer == self.surfKnobsLayer };
~ce.surfKnobHeld = { |self, st| st.surf !? { |s| s.holding !? { |h| h[\knob] } } };
// the page's name and the mode ("Ride M1"), or "macros 3" for banks without pages
~ce.surfPageName = { |self, st| var s = self.surfOf(st);
	if(self.surfKnobsPage(st)) { "% M%".format(self.surfKnobsName, st.mode) } { (self.macroPageNames ? []).at(s.layer - 1) !? { |n| "% M%".format(n, st.mode) } ?? { "macros %".format(self.surfBank(st) + 1) } } };
~ce.surfKnobsName = "FX & LFO";
// the FX & LFO page's 16 buttons in a mode: LFO, the controls of the mode's stems (at most 14), Swap. The common
// controls that either mode has sit on the same button in both (dark in a mode without them), the mode's others follow
~ce.surfKnobsCommon = ["Brightness", "Space", "Complexity", "Length", "Low cut", "Cutoff", "Pan", "Echo"];
~ce.surfKnobsBank = { |self, mode| var names = { |m| { self.knobNames(m) }.try { [] } ? [] }, own = names.(mode), both;
	both = names.(1) ++ names.(2);
	own = self.surfKnobsCommon.select { |n| both.includesEqual(n) }.collect { |n| if(own.includesEqual(n)) { n } }
		++ own.reject { |n| self.surfKnobsCommon.includesEqual(n) };
	own = own.keep(14);
	[self.macroLfoName] ++ own ++ (nil ! (14 - own.size)) ++ [self.macroSwapName] };
~ce.surfBankName = { |self, st, i| if(self.surfKnobsPage(st)) { self.surfKnobsBank(st.mode)[i] } {
	(self.macroBanks ? []).at(self.surfBank(st)) !? { |b| b[i] } } };
// a bank button down: the macro is held, not started; a knob turn configures it (surfKnob), the release of a button
// whose knobs stayed still is a tap
~ce.surfMacroHold = { |self, uid, num, i| var st = self.lcDaw[uid], s = self.surfOf(st);
	var name = self.surfBankName(st, i), swap = name == self.macroSwapName, lfo = name == self.macroLfoName;
	var knob = if(self.surfKnobsPage(st) and: { swap.not } and: { lfo.not }) { name };
	s.holding = (num: num, i: i, name: if(swap or: { lfo } or: { self.surfKnobsPage(st) }) { nil } { name }, turned: false,
		swap: swap, lfo: lfo, knob: knob, cancelled: false, applied: ());
	s.shown = s.holding[\name] ?? { s.shown };
	s.note = case { swap } { "turn a stem's knobs" } { lfo } { "move a control" } { knob.notNil } { "turn a lit knob" }
		{ self.macroIsCall(name) } { "knob 1-3: group" } { self.macroIsPhased(name) } { "knob 1-3: phase" }
		{ self.macroPickOf(name).notNil } { "touch stems to pick" };
	case
	{ knob.notNil } { self.surfShow(uid) }
	{ lfo } { self.lfoKnobs.keysDo { |k| self.dawNameKnob(uid, k) } }
	{ swap.not and: { s.shown.notNil } } { self.surfConfigKnobs.keysDo { |k| self.dawNameKnob(uid, k) } };
	self.surfScreen(st); self.surfLeds(uid) };
~ce.surfMacroRelease = { |self, uid, num| var st = self.lcDaw[uid], s = self.surfOf(st), h = s.holding;
	s.holding = nil;
	s.swallow.remove(num);
	if(h[\swap].not) { (if(h[\lfo] == true) { self.lfoKnobs } { self.surfConfigKnobs }).keysDo { |k| self.dawNameKnob(uid, k) } };
	case
	{ h[\knob].notNil } { s.note = nil; self.surfShow(uid) }
	{ h[\lfo] == true } { s.note = nil; self.surfScreen(st); self.surfLeds(uid) }
	{ h[\swap] } { if(s.context == \browse and: { s.armed.notNil }) { self.surfConfirm(uid) } {
		s.note = nil; self.surfScreen(st); self.surfLeds(uid) } }
	{ h[\turned] } { self.surfScreen(st) }
	{ self.surfMacro(uid, h[\i]) } };
// the button over Swap (top right) cancels the swap while Swap is held: it pulses red meanwhile
~ce.surfSwapCancel = 44;
~ce.surfSwapCancelNow = { |self, uid| var st = self.lcDaw[uid], s = self.surfOf(st);
	s.holding[\cancelled] = true;
	if(s.context == \browse) { self.surfLeave(uid) };
	s.note = "cancelled"; self.surfScreen(st); self.surfLeds(uid) };
// a tap: the macro starts at the next bar with its configuration, or stops if it runs
~ce.surfMacro = { |self, uid, i| var st = self.lcDaw[uid], s = self.surfOf(st), name = self.surfBankName(st, i);
	case
	{ name.isNil } { self.surfTell(st, "empty") }
	{ self.surfKnobsPage(st) } { self.surfTell(st, "hold, then turn a knob") } {
		var r = self.macroPress(name, self.macroConfigLength(name), self.macroConfigIntensity(name), false, uid,
			self.macroConfigEvery(name), self.macroConfigOpts(name));
		s.shown = name; s.note = if(r.isString) { r };
		self.surfLeds(uid); self.surfScreen(st) } };
~ce.surfBankLines = { |self, st| var s = self.surfOf(st), run = self.macroRuns ? [];
	var m = s.shown !? { |n| self.macros !? { |x| x[n] } };
	if(self.surfKnobsPage(st) and: { (s.holding !? { |h| h[\lfo] }) != true }) {
		[self.surfPageName(st), self.surfKnobHeld(st) ? "hold a control", s.note ? ""] } {
	[self.surfPageName(st),
		if(s.holding.notNil and: { s.holding[\lfo] == true }) { "LFO " ++ self.lfoText } {
			s.shown !? { |n| var r = self.macroRunning(n);
				"% %".format(m !? { |x| x[\name] } ? n, case { r.isNil } { "" } { r.state == \wait } { "next" }
					{ r.state == \armed } { "set faders" } { self.macroBarText(r) }) } ? "press to start" },
		case { s.holding.notNil and: { s.holding[\lfo] == true } } { s.note ? "" }
		{ s.holding.notNil and: { s.holding[\grouped] == true } } { s.note ? "" }
		{ s.holding.notNil and: { s.shown.notNil } } { self.macroConfigText(s.shown) }
		{ s.note.notNil } { s.note }
		{ run.any { |r| r.state == \armed } } { "knob 3 glide %".format(self.macroGlideText(run.detect { |r| r.state == \armed })) }
		{ run.isEmpty } { s.shown !? { |n| if(self.macroConfigDefault(n)) { "" } { self.macroConfigText(n) } } ? "" }
		{ run.collect { |r| r.name }.join(" ") }] } };
// a bank's 16 buttons: the macro's intent colour (RGB), travelling from start to end colour while it runs, flashing
// while it waits for its bar, dark if empty (macros.scd macroRgb)
~ce.surfBankLeds = { |self, st, s|
	st.led = st.led ? ();
	(0..15).do { |i| var num = if(i < 8) { 37 + i } { 45 + i - 8 }, name = self.surfBankName(st, i);
		var m = name !? { self.macros !? { |x| x[name] } }, r = name !? { self.macroRunning(name) };
		var pal = m !? { self.macroIntentOf(m)[\palette] } ? 0;
		case
		{ num == self.surfSwapCancel and: { s.holding.notNil } and: { s.holding[\swap] } and: { s.holding[\cancelled].not } } {
			self.surfLed(st, num, [\pulse, self.surfColours[\cancel]], { }) }
		{ name == self.macroSwapName } { var swap = self.surfColours[\swap];
			self.surfLed(st, num, [\static, \rgb], { st.led[num] = nil; self.dawSend(st, { st.out.control(0, num, swap[0]) }) });
			if(st.led[num] != swap[1]) { st.led[num] = swap[1]; self.dawSysexSoon(st, (\led ++ num).asSymbol, [1, 0x53, num] ++ swap[1]) } }
		{ name == self.macroLfoName } { var lfo = self.surfColours[\lfo];
			self.surfLed(st, num, [\static, \rgb], { st.led[num] = nil; self.dawSend(st, { st.out.control(0, num, lfo[0]) }) });
			if(st.led[num] != lfo[1]) { st.led[num] = lfo[1]; self.dawSysexSoon(st, (\led ++ num).asSymbol, [1, 0x53, num] ++ lfo[1]) } }
		{ name.notNil and: { self.surfKnobsPage(st) } } { var c = self.surfColours[\plain],
			rgb = if(self.surfKnobHeld(st) == name) { [127, 127, 127] } { c[1] };
			self.surfLed(st, num, [\static, \rgb], { st.led[num] = nil; self.dawSend(st, { st.out.control(0, num, c[0]) }) });
			if(st.led[num] != rgb) { st.led[num] = rgb; self.dawSysexSoon(st, (\led ++ num).asSymbol, [1, 0x53, num] ++ rgb) } }
		{ m.isNil } { self.surfLed(st, num, [\static, 0], { st.led[num] = nil; self.dawSend(st, { st.out.control(0, num, 0) }) }) }
		{ r.notNil and: { r.state == \wait or: { r.state == \armed } } } { self.surfLed(st, num, [\flash, pal], { }) }
		{ var rgb = self.macroRgb(m, r);
			self.surfLed(st, num, [\static, \rgb], { st.led[num] = nil; self.dawSend(st, { st.out.control(0, num, pal) }) });
			if(st.led[num] != rgb) { st.led[num] = rgb; self.dawSysexSoon(st, (\led ++ num).asSymbol, [1, 0x53, num] ++ rgb) } } } };

// --- contexts ---
~ce.surfTarget = { |self, uid, slot|
	var st = self.lcDaw[uid], s = self.surfOf(st);
	if(self.surfColumn(slot).isNil) { self.surfTell(st, slot.asString ++ " is empty") } {
		s.context = \edit; s.target = slot; s.armed = nil; s.menu = nil; s.note = nil; s.editShown = nil;
		self.surfPulseStart;
		self.status(st.name, "edit " ++ slot);
		self.surfShow(uid) } };
~ce.surfLeave = { |self, uid| var st = self.lcDaw[uid], s = self.surfOf(st);
	s.context = \play; s.target = nil; s.armed = nil; s.menu = nil; self.surfShow(uid) };
~ce.surfArm = { |self, uid, slot|
	var st = self.lcDaw[uid], s = self.surfOf(st);
	if(self.surfColumn(slot).isNil) { self.surfTell(st, slot.asString ++ " is empty") } {
		self.lcDaw.keysValuesDo { |u, o| if(u != uid and: { o.surf.notNil } and: { o.surf.armed == slot }) {
			self.surfLeave(u); self.surfTell(o, "% armed on %".format(slot, self.dawShort(st))) } };
		s.context = \browse; s.armed = slot; s.target = nil; s.note = nil;
		s.menu = self.menuOpen(slot, st.mode);
		self.status(st.name, "swap " ++ slot);
		self.surfShow(uid) } };
// the menu moved: the screen, and the armed column's knobs to their rows' items (not the knob being turned)
// Edit: one line per knob of the target's page, its name and a bar of its value across its range ("lowcut [==#------]")
// a knob of the edited column: its temporary display (the LC shows it on every move) carries the Edit screen's lines
~ce.surfKeepScreen = { |self, st, k| var s = st.surf;
	s.notNil and: { self.surfOn } and: { (s.context == \bind) or: { self.surfConfigKnobHeld(st, k) } or: {
		(s.context == \edit) and: { k >= 13 } and: { self.dawCol(k) == self.surfCol(s.target) } } } };
// column 8's knob 1 / 2 while a macro's button is held: they show that macro's length / intensity
~ce.surfConfigKnobHeld = { |self, st, k| var s = st.surf, h = s !? { s.holding };
	s.notNil and: { s.context == \play } and: { h.notNil } and: { if(h[\lfo] == true) { self.lfoKnobs[k].notNil } {
		h[\swap].not and: { h[\name].notNil } and: { self.surfConfigKnobs[k].notNil } } } };
// the three lines of a held configuration knob: its name, its value, the macro (or LFO) it configures
~ce.surfConfigTexts = { |self, st, k| var name = st.surf.holding[\name], m = name !? { self.macros !? { |x| x[name] } };
	if(st.surf.holding[\lfo] == true) { [self.lfoKnobs[k].asString, self.lfoKnobText(self.lfoKnobs[k]), "LFO"] } {
	[if(self.surfConfigKnobs[k] != \intensity) { self.surfConfigKnobs[k].asString } { self.macroKnob2Name(name) },
		if(self.surfConfigKnobs[k] == \length) { self.macroLengthText(name) } { self.macroKnob2Text(name) },
		(m !? { |x| x[\name] } ? name).asString] } };
~ce.surfKnobB = { |self, st, k| var info = self.surfKnobInfo(st, k);
	if(info.notNil) { (info[\v] * 127).round.asInteger.clip(0, 127) } { (self.val(k + (48 * (st.mode - 1))) * 127).round.asInteger.clip(0, 127) } };
~ce.surfBar = { |self, v, cells = 9| var at = (v.clip(0, 1) * (cells - 1)).round.asInteger;
	"[" ++ String.newFrom(cells.collect { |i| if(i == at) { $# } { if(i < at) { $= } { $- } } }) ++ "]" };
~ce.surfEditLines = { |self, st| var s = self.surfOf(st), col = self.surfColumn(s.target), page = s.pages[s.target] ? 1;
	(1..3).collect { |n| var k = 13 + ((n - 1) * 8) + self.surfCol(s.target) - 1;
		var name = ((self.surfKnobInfo(st, k) !? { |i| i[\k] !? { |kn| kn[\label] } }) ?? {
			if(page == 1) { self.ctlName(self.uiTags, st.mode, k) } { "-" } }).asString.toLower;
		name.keep(6).padRight(6) ++ " " ++ self.surfBar(self.surfKnobB(st, k) / 127) } };
// The edited column's three knobs pulse between dark and their value's brightness, and the Edit screen follows the
// knob values: one task, 12 ticks a second while some LC is in Edit (live only; ~ce.surfPulseTick is the step)
~ce.surfPulseRate = 12;
~ce.surfPulsePeriod = 1.6;
~ce.surfPulseLevel = { |self, t| var x = (t / self.surfPulsePeriod) % 1; if(x < 0.5) { x * 2 } { (1 - x) * 2 } };
~ce.surfPulseTick = { |self, t| var level = self.surfPulseLevel(t), any = false;
	self.lcDaw.keysValuesDo { |uid, st| var s = st.surf;
		if(st.state == \on and: { s.notNil } and: { s.context == \edit } and: { self.surfOn }) { any = true;
			(1..3).do { |n| var k = 13 + ((n - 1) * 8) + self.surfCol(s.target) - 1, look = self.knobLook(st, k, self.surfKnobB(st, k));
				var rgb = (look[\rgb] * level).round.asInteger;
				st.led = st.led ? ();
				if(st.led[k] != rgb) { st.led[k] = rgb; self.dawSysex(st, [1, 0x53, k] ++ rgb) } };
			if(s.editShown != self.surfEditLines(st)) { var lines = self.surfEditLines(st); s.editShown = lines; self.surfScreen(st);
				(1..3).do { |n| var k = 13 + ((n - 1) * 8) + self.surfCol(s.target) - 1; 3.do { |f| self.dawText(st, k, f, lines[f]) } } } } };
	any };
~ce.surfPulseStart = { |self|
	if(self.server.isKindOf(Server) and: { self[\surfPulseTask].isNil }) {
		self.surfPulseTask = Routine { var t0 = Main.elapsedTime;
			while { self.surfPulseTick(Main.elapsedTime - t0) } { (1 / self.surfPulseRate).wait };
			self.surfPulseTask = nil }.play(SystemClock) } };
~ce.menuShowGap = 0.08;
~ce.surfMenuShow = { |self, uid, turning|
	var st = self.lcDaw[uid], s = st !? { self.surfOf(st) }, live = self.server.isKindOf(Server), wait;
	if(st.notNil and: { st.state == \on and: { s.armed.notNil } }) {
		wait = (s.shownAt ? -inf) + self.menuShowGap - Main.elapsedTime;
		if(live and: { wait > 0 }) {
			s.showTurning = turning;
			if(s.showSoon.not) { s.showSoon = true;
				SystemClock.sched(wait, { s.showSoon = false; if(s.armed.notNil) { self.surfMenuDraw(uid, s.showTurning) }; nil }) } } {
			self.surfMenuDraw(uid, turning) } } };
// the three menu lines on an armed column's knob display (name line, value line, button line), else nil
~ce.surfKnobTexts = { |self, st, k| var info = st.surf !? { |s| if(s.context == \browse) { self.surfKnobInfo(st, k) } };
	case
	{ self.surfConfigKnobHeld(st, k) } { self.surfConfigTexts(st, k) }
	{ self.surfKeepScreen(st, k) } { if(st.surf.context == \bind) { self.bindPageLines(st) } { self.surfEditLines(st) } }
	{ info !? { |i| i[\menu] !? { |m| self.menuLines(m) } } } };
~ce.surfMenuDraw = { |self, uid, turning| var st = self.lcDaw[uid], s = self.surfOf(st);
	var raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
	var lines = self.menuLines(s.menu);
	s.shownAt = Main.elapsedTime;
	self.surfScreen(st);
	(0..2).do { |row| var k = 13 + (row * 8) + self.surfCol(s.armed) - 1, b = (self.menuKnobValue(s.menu, row) * 127).round.asInteger;
		if(k != turning) { raw[k + (48 * (st.mode - 1))] = b; self.dawKnobSend(st, k, b) };
		self.dawText(st, k, 0, lines[0]); self.dawText(st, k, 2, lines[2]);
		self.dawValue(uid, k) } };
~ce.surfConfirm = { |self, uid|
	var st = self.lcDaw[uid], s = self.surfOf(st), ref = s.menu !? { |m| self.menuChoice(m) }, slot = s.armed;
	self.surfLeave(uid);
	ref !? { self.menuSwap(slot, ref) } };
// after a swap (stemtrack.scd switchSlot): the slot's pages may differ
~ce.surfSwapped = { |self, slot| self.knobLayout.removeAt(slot); self.lcDaw.keysValuesDo { |uid, st| st.surf !? { |s| s.pages.removeAt(slot);
	if(st.state == \on) { self.surfShow(uid) } } };
	self.macroChangedSoon };

// --- output: knob positions, screen, LEDs ---
// What a knob of columns 1-7 shows on this LC, nil for a stem's own control on its own main knob (the plain CC):
// a moved control or a page knob (stempages.scd knobControl: home, label, v, k, cc | id, page, n; and slot, place), the
// menu (Browse), dark (dark: true, while an FX & LFO page button is held and the knob does not show that control), or
// unused (k: nil, an empty page knob)
~ce.surfKnobInfo = { |self, st, num|
	var s = self.surfOf(st), col = self.dawCol(num), slot = self.surfSlot(st, col), page, n = (num - 13) div: 8 + 1;
	var control = { |place| self.knobControl(slot, self.knobPlaces(slot)[place]) !? { |c| c.put(\slot, slot).put(\place, place) } };
	case
	{ num < 13 or: { slot.isNil } or: { self.surfOn.not } } { nil }
	{ s.context == \browse and: { slot == s.armed } and: { s.menu.notNil } } {
		var n = (num - 13) div: 8 + 1, lines = self.menuLines(s.menu);
		(slot: slot, page: 1, n: n, menu: s.menu, v: self.menuKnobValue(s.menu, n - 1),
			k: (label: ["category", "stem", "version"][n - 1]), text: lines[1]) }
	{ s.context == \play and: { self.surfKnobHeld(st).notNil } } {
		var place = self.knobFind(slot, self.surfKnobHeld(st));
		if(place.notNil and: { self.knobRow(place) == n }) { control.(place) } { (slot: slot, page: 1, n: n, dark: true, v: 0, text: "") } } {
		var place, home;
		page = s.pages[slot] ? 1; place = self.knobPlaceOf(page, n); home = self.knobPlaces(slot) !? { |p| p[place] };
		case
		{ home.isNil and: { page <= 1 } } { nil }
		{ page <= 1 and: { home == [\k1, \k2, \k3][n - 1] } } { nil }
		{ home.notNil } { control.(place) ?? { (slot: slot, page: page, n: n, k: nil, v: 0) } }
		{ (slot: slot, page: page, n: n, k: nil, v: 0) } } };
~ce.surfShow = { |self, uid| self.lcDaw[uid] !? { |st| if(st.state == \on) {
	self.dawKnobs(uid); self.dawNames(uid); self.surfScreen(st); self.surfLeds(uid) }; self.surfUi } };
// a page knob moved: every LC that shows it gets its position, value text and LED
~ce.surfPageOut = { |self, slot, page, n, v| var id = self.pageId(slot, page, n).asString;
	self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on and: { self.surfSlot(st, self.surfCol(slot)) == slot }) {
		var b = (v * 127).round.asInteger.clip(0, 127), raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
		(1..3).do { |row| var k = 13 + ((row - 1) * 8) + self.surfCol(slot) - 1, key = k + (48 * (st.mode - 1));
			if((self.surfKnobInfo(st, k) !? { |i| i[\id] }).asString == id) {
				if(raw[key] != b) { raw[key] = b; self.dawSend(st, { st.out.control(15, k, b) }) };
				self.dawLed(st, k, b); self.dawValue(uid, k) } } } } };
// the stationary display: Play = track and mode (phase 1); Edit = the three knob names of the target's page; Browse = the menu.
// Play line 3: a note (an arm moved to the other LC, an empty column) or the LCs off their page.
~ce.surfScreen = { |self, st|
	var s = self.surfOf(st), lines = case
	{ st.out.notNil and: { self.controlNow == \keyboard } } {
		[self.track !? { |t| t.name.asString.toLower } ? "", "keyboard control", "pick in Settings"] }
	{ s.context == \bind } { self.bindPageLines(st) }
	{ s.context == \browse and: { s.menu.notNil } } { self.menuLines(s.menu) }
	{ s.context == \edit } { self.surfEditLines(st) }
	{ s.layer > 0 and: { self.surfOn } } { self.surfBankLines(st) }
	{ [self.track !? { |t| t.name.asString.toLower } ? "",
		self.modeName(st.mode), s.note ?? { self.dawAwayText(self.lcDaw.findKeyForValue(st)) }] };
	st.screen = lines;
	if(st.state == \on) {
		self.dawSysex(st, [4, 0x35, 0x62]);
		lines.do { |l, i| self.dawText(st, 0x35, i, l.asString.keep(18)) };
		self.dawSysex(st, [4, 0x35, 0x7F]) } };
// Mute/Select is always red and Solo/Arm always blue; the top buttons: white as bright as the fader, yellow while
// soloed, dark while silent, flashing while a solo waits for the bar; the bottom buttons: white, red while muted, flashing
// while a mute waits, pulsing on the edited column
~ce.surfLeds = { |self, uid| self.lcDaw[uid] !? { |st| if(st.state == \on) {
	var s = self.surfOf(st), c = self.surfColours, on = self.surfOn;
	self.dawSend(st, {
		st.out.control(0, 66, if(on) { c[\mute] } { 0 }); st.out.control(0, 65, if(on) { c[\arm] } { 0 });
		[102, 103].do { |b| st.out.control(0, b, if(on) { self.dawPageColour } { 0 }) } });
	if(on and: { [\play, \browse].includes(s.context) } and: { s.layer > 0 }) { self.surfBankLeds(st, s) } {
		(1..7).do { |col| var slot = self.surfSlot(st, col), top = 36 + col, bottom = 44 + col;
			var mix = if(on) { self.mixState(slot) }, plain = c[\plain][0];
			var topMode = case
			{ mix.notNil and: { mix[\pendSolo] } } { [\flash, if(mix[\soloed]) { plain } { c[\soloed][0] }] }
			{ slot.notNil and: { var key = ("cc" ++ self.slotCCs(slot)[\fader]).asSymbol;
				self.bindModulated(key) or: { self.bindPageMarked(st, key) } } } { [\pulse, plain] }
			{ [\static] };
			var bottomMode = case
			{ on and: { s.context == \edit } and: { slot == s.target } } { [\pulse, plain] }
			{ mix.notNil and: { mix[\pendMute] } } { [\flash, if(mix[\muted]) { c[\bottom] } { c[\muted][0] }] }
			{ [\static, if(mix.notNil and: { mix[\muted] }) { c[\muted][0] } { c[\bottom] }] };
			self.surfLed(st, top, topMode, { st.led !? { |l| l[top] = nil }; self.dawTopLed(st, col + 4) });
			if(topMode[0] == \static) { self.dawTopLed(st, col + 4) };
			self.surfLed(st, bottom, bottomMode, { self.dawSend(st, { st.out.control(0, bottom, bottomMode[1] ? c[\bottom]) }) }) };
		// the binding page: column 8's top button pulses green (confirm), its bottom button red (cancel) while a target waits
		[[44, c[\confirm], { st.led !? { |l| l[44] = nil }; self.dawTopLed(st, 12) }],
			[52, c[\cancel], { self.dawSend(st, { st.out.control(0, 52, c[\bottom]) }) }]].do { |x|
			var waiting = on and: { s.context == \bind } and: { s[\bind].notNil } and: { s[\bind].target.notNil };
			self.surfLed(st, x[0], if(waiting) { [\pulse, x[1]] } { [\static] }, x[2]) } } } } };
// a button's LED: static (its colour by the static function, sent again when the colour changes), flash or pulse
~ce.surfLed = { |self, st, i, mode, static|
	st.ledMode = st.ledMode ? ();
	if(mode[0] == \static) { var want = if(mode.size > 1) { mode };
		if(st.ledMode[i] != want) { st.ledMode[i] = want; static.value } } {
		if(st.ledMode[i] != mode) { st.ledMode[i] = mode;
			self.dawSend(st, { st.out.control(self.surfChan[mode[0]], i, mode[1]) }) } } };
// the static RGB of a top button (k = the device's fader number 5-12): yellow while soloed, dark while silent (muted,
// or another column soloed), else white
~ce.surfTopRgb = { |self, st, k| var slot = self.surfSlot(st, k - 4), mix;
	if(self.surfOn.not or: { slot.isNil } or: { self.surfColumn(slot).isNil }) { self.dawTopRgb } {
		mix = self.mixState(slot);
		case { mix[\soloed] } { self.surfColours[\soloed][1] } { mix[\silent] } { [0, 0, 0] }
			{ self.surfColours[\plain][1] } } };
~ce.surfMix = { |self| self.lcDaw.keysDo { |uid| self.surfLeds(uid) } };
// the web view: each LC's context, target, armed column, held modifier and pages
~ce.surfUi = { |self| self.uiSend('/ce/surface', self.toJSON(self.lcDaw.values.select { |st| st.surf.notNil }
	.collect { |st| var s = st.surf; (lc: self.dawShort(st), active: self.controlBy(self.lcDaw.findKeyForValue(st)),
		mode: st.mode, context: s.context, target: s.target, layer: s.layer,
		armed: s.armed, held: s.held, shift: s.shift, screen: st.screen !? { |l| l.collect { |x| x.asString } },
		pages: s.pages.keys.asArray.collect { |k| [k.asString, s.pages[k]] }) })) };
// Knob LEDs (FR20): what a knob LED's colour carries, one setting to try them on the device (rehearsal, task 011):
//   \k1 function (the group's hue; page 1: Brightness filter, Space space, row 3 shape), brightness = value
//   \k2 distance from default: neutral at its default, blue below, orange above, brighter the further away
//   \k3 page: page 1 white, page 2 cyan, page 3 magenta, brightness = value
//   \k4 one colour per row, brightness = value (phase 1, the default until the rehearsal picks one)
//   \k5 page hue as k3, pulsing while the knob sits on its default
~ce.knobColours = \k4;
~ce.knobHues = (filter: [127, 42, 0], space: [0, 60, 127], shape: [127, 127, 0], drive: [127, 0, 80],
	envelope: [90, 0, 127], rhythm: [0, 127, 90]);
~ce.pageHues = [[[3], [110, 110, 110]], [[37], [0, 110, 127]], [[53], [127, 0, 110]]];
// (rgb, pulse: a palette colour or nil) of knob k (device number 13-36) at b (0-127) on this LC
~ce.knobLook = { |self, st, k, b|
	var row = (k - 13) div: 8, scheme = if(self.surfOn) { self.knobColours } { \k4 }, v = b / 127;
	var info = if(scheme != \k4) { self.surfKnobInfo(st, k) }, page = info !? { |i| i[\page] } ? 1;
	var level = { |x| self.dawLedFloor + ((1 - self.dawLedFloor) * x) };
	var def = { var slot = self.surfSlot(st, self.dawCol(k)), col = slot !? { self.surfColumn(slot) };
		case { info.notNil } { info[\k] !? { |kn| self.knobStart(self.track, info[\slot], page, info[\n]) !? { |s| s[\v] } } }
			{ col.notNil } { self.knobStart(self.track, slot, 1, row + 1)[\v] } { 0 } };
	var unused = info.notNil and: { info[\k].isNil };
	var dark = self.surfKnobHeld(st).notNil and: { (self.surfKnobInfo(st, k) ? ())[\dark] == true };
	case
	{ unused or: { dark } } { (rgb: [0, 0, 0]) }
	{ scheme == \k1 } { var hue = if(info.notNil and: { page > 1 }) { self.surfColumn(info[\slot])[\pages][page - 2][\hue] } {
		[\filter, \space, \shape][row] };
		(rgb: ((self.knobHues[hue] ? self.dawKnobRgb[row]) * level.(v)).round.asInteger) }
	{ scheme == \k2 } { var d = def.value ? 0, dist = (v - d).abs / max(d, 1 - d).max(1e-3);
		(rgb: if((v - d).abs < (1.5 / 127)) { [40, 40, 40] } {
			((if(v < d) { [0, 50, 127] } { [127, 60, 0] }) * level.(dist.clip(0, 1))).round.asInteger }) }
	{ [\k3, \k5].includes(scheme) } { var hue = self.pageHues[page - 1];
		(rgb: (hue[1] * level.(v)).round.asInteger,
			pulse: if(scheme == \k5 and: { (v - (def.value ? 0)).abs < (1.5 / 127) }) { hue[0][0] }) }
	{ (rgb: (self.dawKnobRgb[row] * level.(v)).round.asInteger) } };
)
