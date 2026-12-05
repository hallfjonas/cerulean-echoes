// The binding page on the LC (docs/features/bindings.md): the running bindings, and a Fade or an LFO latched onto a
// control, made on the device. The small button (CC 104) opens and closes it on a stem track.
//   touch a control   a knob (any page shown) or fader of columns 1-7, or column 8's knobs and fader while nothing is
//                     targeted: it becomes the target (the move itself changes nothing), the screen names it
//   Track ◀ ▶         the kind: Fade (ramp, write) or LFO (sine / drift / steps, add)
//   column 8 knobs    the kind's three settings: Fade to, over, curve; LFO shape, depth, rate
//   column 8 top      confirm: the binding starts at the next bar; bottom: cancel (back to "touch a control")
//   Page ▲ ▼          step through the running bindings (line 2 its place and target, line 3 where it came from:
//                     hand, track or a macro's name, and its kind); Mute/Select releases the one shown. The shown
//                     binding's control pulses yellow (a knob's LED, a fader's top button)
// Column 8's buttons pulse green / red while a target waits; a knob under an LFO has its LED follow the swinging value.
(
~ce.bindKinds = [\fade, \lfo];
~ce.bindOvers = [1, 2, 4, 8, 16, 32];
~ce.bindPageCurves = [\lin, 'ease-in', 'ease-out', \exp];
~ce.bindShapes = [\sine, \drift, \steps];
~ce.bindRates = [0.25, 0.5, 1, 2, 4, 8, 16];
~ce.bindDepthMax = 0.5;
~ce.bindKnobs = [20, 28, 36];
~ce.bindPick = { |self, list, p| list[(p * list.size).floor.asInteger.clip(0, list.size - 1)] };
~ce.bindParams = (fade: [0.5, 0.5, 0], lfo: [0, 0.4, 0.4]);

~ce.bindPageOf = { |self, st| var s = self.surfOf(st); s.bind ?? { var b = (target: nil, kind: \fade,
	p: self.bindParams[\fade].copy, sel: nil); s.bind = b; b } };
// the binding the page shows (sel is its id, so the list can change under it), nil if none or it ended
~ce.bindPageSel = { |self, st| var s = st.surf;
	if(s.notNil and: { s.context == \bind }) { s.bind !? { |b| b.sel !? { |id| self.bindRunning.detect { |x| x.id == id } } } } };
// does this LC's binding page show a binding on this control (key as bindings.scd names it)
~ce.bindPageMarked = { |self, st, key| self.bindPageSel(st) !? { |x| x.target.key == key } ? false };
// where a binding came from: a macro's name, "track" (a standing binding) or "hand" (the LC, the page, a script)
~ce.bindSourceText = { |self, x| case { x[\macro].notNil } { x.macro.name.asString } { x.standing == true } { "track" } { "hand" } };
~ce.bindPageToggle = { |self, uid|
	var st = self.lcDaw[uid], s = self.surfOf(st);
	if(s.context == \bind) { self.surfLeave(uid) } {
		s.context = \bind; s.target = nil; s.armed = nil; s.menu = nil; s.note = nil;
		self.bindPageOf(st).target = nil;
		self.status(st.name, "bind page");
		self.surfShow(uid) } };
// the spec the page would start now
~ce.bindPageSpec = { |self, b| var p = b.p;
	if(b.kind == \fade) {
		(target: b.target.text, source: \ramp, mode: \write, to: p[0].round(1 / 127),
			over: self.bindPick(self.bindOvers, p[1]), curve: self.bindPick(self.bindPageCurves, p[2])) } {
		(target: b.target.text, source: self.bindPick(self.bindShapes, p[0]), mode: \add,
			depth: (p[1] * self.bindDepthMax).round(0.01).max(0.01), rate: self.bindPick(self.bindRates, p[2])) } };
~ce.bindPageSettings = { |self, b| var x = self.bindPageSpec(b);
	if(b.kind == \fade) { "% %bars %".format((x.to * 127).round.asInteger, x.over, x.curve) } {
		"% d% r%".format(x[\source], (x.depth * 100).round.asInteger, x.rate) } };
// line 3: a note (a refusal, the start bar), the running binding shown, or the settings
~ce.bindPageLines = { |self, st|
	var b = self.bindPageOf(st), run = self.bindRunning, sel = self.bindPageSel(st);
	["% · % on".format(b.kind, run.size),
		if(sel.notNil) { "%/% %".format(run.indexOf(sel) + 1, run.size, sel.target.name) } { b.target !? { |t| t.name } ? "touch a control" },
		case
		{ st.surf.note.notNil } { st.surf.note }
		{ sel.notNil } { "% · %".format(if(sel.state == \wait) { "next" } { self.bindSourceText(sel) }, if(sel.state == \wait) { self.bindSourceText(sel) } { sel.src }) }
		{ b.target.notNil } { self.bindPageSettings(b) }
		{ "" }] };
~ce.bindPageShow = { |self, uid, k|
	var st = self.lcDaw[uid], lines = self.bindPageLines(st);
	self.surfScreen(st); self.surfLeds(uid); self.dawKnobLeds(uid);
	k !? { 3.do { |f| self.dawText(st, k, f, lines[f]) } } };

// a knob or fader of the device (5-36) on the binding page: a target, or a setting (column 8's knobs). true = taken
~ce.bindPageInput = { |self, uid, num, val|
	var st = self.lcDaw[uid], s = st !? { st.surf }, b, col, plus, raw;
	if(s.isNil or: { s.context != \bind } or: { self.surfOn.not }) { false } {
		b = self.bindPageOf(st); col = self.dawCol(num); plus = 48 * (st.mode - 1); s.note = nil;
		raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
		if(col == 8 and: { num >= 13 } and: { b.target.notNil }) {
			var i = self.bindKnobs.indexOf(num), last = raw[num + plus];
			raw[num + plus] = val;
			last !? { b.p[i] = self.menuNext(last, val, b.p[i]) };
			self.bindPageShow(uid, num) } {
			var text = if(col == 8) { if(num == 12) { "master" } { [\fog, \thin, \tension][(num - 13) div: 8].asString } } {
				var slot = self.surfSlot(st, col), info = self.surfKnobInfo(st, num);
				case
				{ (info !? { |x| x[\id] }).notNil } { info[\id] }
				{ num <= 12 } { "% level".format(slot) }
				{ "% k%".format(slot, (num - 13) div: 8 + 1) } };
			var tg = self.bindTarget(text);
			if(num >= 13) { raw[num + plus] = val };
			case
			{ tg.isNil } { self.surfTell(st, "% is no target".format(text)) }
			{ b.target.isNil or: { b.target.key != tg.key } } {
				b.target = tg; b.sel = nil;
				if(b.kind == \fade) { b.p[0] = self.bindTargetBase(tg) };
				self.bindPageKnobs(uid);
				self.bindPageShow(uid, num) } };
		true } };
// column 8's knobs show the settings of the kind
~ce.bindPageKnobs = { |self, uid| var st = self.lcDaw[uid], b = self.bindPageOf(st), plus = 48 * (st.mode - 1);
	var raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e };
	self.bindKnobs.do { |k, i| var v = (b.p[i] * 127).round.asInteger.clip(0, 127); raw[k + plus] = v; self.dawKnobSend(st, k, v) } };
// a button on the binding page (Track, Page, Mute/Select, the small button); true = taken
~ce.bindPageButton = { |self, uid, name|
	var st = self.lcDaw[uid], b = self.bindPageOf(st), run = self.bindRunning;
	st.surf.note = nil;
	switch(name,
		\small, { self.bindPageToggle(uid) },
		'track-left', { self.bindPageKind(uid, -1) },
		'track-right', { self.bindPageKind(uid, 1) },
		'page-up', { self.bindPageStep(b, -1); self.bindPageShow(uid) },
		'page-down', { self.bindPageStep(b, 1); self.bindPageShow(uid) },
		\mute, { self.bindPageSel(st) !? { |x| self.bindRelease(x.id.asString) }; b.sel = nil; self.bindPageShow(uid) });
	true };
// the next (dir 1) or previous binding of the running ones, wrapping; from none: the first or the last
~ce.bindPageStep = { |self, b, dir| var run = self.bindRunning, i = run.collect { |x| x.id }.indexOf(b.sel);
	b.sel = if(run.isEmpty) { nil } { run.wrapAt(if(i.isNil) { if(dir > 0) { 0 } { -1 } } { i + dir }).id } };
~ce.bindPageKind = { |self, uid, dir| var st = self.lcDaw[uid], b = self.bindPageOf(st);
	b.kind = self.bindKinds.wrapAt(self.bindKinds.indexOf(b.kind) + dir);
	b.p = self.bindParams[b.kind].copy;
	if(b.kind == \fade and: { b.target.notNil }) { b.p[0] = self.bindTargetBase(b.target) };
	self.bindPageKnobs(uid); self.bindPageShow(uid) };
// column 8's top button confirms (the binding starts at the next bar), its bottom button cancels
~ce.bindPageConfirm = { |self, uid, ok| var st = self.lcDaw[uid], b = self.bindPageOf(st);
	if(b.target.notNil) {
		if(ok) { var r = self.bindStart(self.bindPageSpec(b));
			if(r.isString.not) { b.target = nil };
			self.surfTell(st, if(r.isString) { r } { "starts at bar %".format(r.startK div: 16) }) } { b.target = nil } };
	self.bindPageShow(uid) };
// the LEDs of the knobs under an LFO follow its swinging value (asked once per 16th while an LFO runs)
~ce.bindLedsFollow = { |self| self.lcDaw.do { |st| if(st.state == \on) { (13..36).do { |k|
	if(self.bindModulated(self.dawKnobKey(st, k).asSymbol)) { self.dawLed(st, k, 0) } } } } };
)
