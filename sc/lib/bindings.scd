// Bindings (docs/features/bindings.md): a source latched onto one control. A Fade (source ramp, mode write) moves
// the control's base value to `to` over `over` bars; an LFO (sine, drift, steps, or a ramp as a swell; mode add) swings
// around the base: effective = base + depth × source, clamped to 0..1. Without an add binding base and effective are
// the same value (ce.cc, ce.pageVal); while one runs, ce.bindBase / ce.pageBase hold the base and ce.cc / ce.pageVal
// the effective value, which the synths, the strips and the notes read. Knobs, knob feedback and the screen show
// the base.
// The runner ticks on the bar clock: the step engine asks ~ce.bindTick(k) once per 16th (steps.scd) and plays the
// messages it returns with the notes of that 16th, so bindings are tight against the patterns, play without a screen
// and render offline. An add binding is computed bindSubSteps times per 16th (time-stamped within the 16th).
// Hands win: a control moved by anything but its write binding (an LC, the web view, a script, a reset) ends that
// write binding; under an add binding it moves the base. A fader's physical position waits for pickup after a write
// binding moved its value (Q6: the base stays, the fader picks it up again).
(
// the cap counts the bindings started by hand, a script or a track; a macro's own count against bindCapAll (macros.scd)
~ce.bindCap = 8;
// the runner ticks with the patterns, about 0.2 s ahead of the sound (server latency): a start that arrives in the first
// 16ths of a bar as the runner counts them (a script step on its bar line, a press just after the one) takes that bar
~ce.bindGrace = 2;
~ce.bindSubSteps = 4;
~ce.bindModes = (ramp: [\write, \add], sine: [\add], drift: [\add], steps: [\add], duck: [\add], gate: [\add]);
~ce.bindCurveNames = [\lin, 'ease-in', 'ease-out', \exp, \hold];
~ce.bindFields = (ramp: [\to, \over, \curve], sine: [\depth, \rate, \phase], drift: [\depth, \rate, \seed],
	steps: [\depth, \rate, \seed], duck: [\depth, \rate, \phase], gate: [\depth, \rate, \phase]);
~ce.bindCommon = [\target, \source, \mode, \until, \quantize];
~ce.bindGlobals = [\fog, \thin, \tension, \master];
~ce.bindReset = { |self|
	self.bindings = List[]; self.bindK = -1; self.bindNext = 1; self.bindBase = (); self.pageBase = Dictionary.new; self.bindMod = () };
~ce.bindReset;

~ce.baseOf = { |self, cc| var c = self.ccAlias[cc] ? cc; self.bindBase[c] ?? { self.cc[c] } };
// the effective value of a control under its add bindings (a hand moves the base, the swing follows)
~ce.bindOn = { |self, key, base| (self.bindMod[key] !? { |m| (base + m).clip(0, 1) }) ? base };

// A target as text: '1:3 k1' / '1:3 level' (a column's knob 1-3 or fader), '1:3 p2 k1' (a page knob), 'fog', 'thin',
// 'tension', 'master' (column 8), 'cc 21' (any knob or fader CC). → (kind: \cc | \page, cc | id, key, name, text) or nil
~ce.bindTarget = { |self, text|
	var t = text.asString.stripWhiteSpace.toLower, track = self.track, cols = track !? { track[\columns] }, m;
	var ccTarget = { |c, name| c = self.ccAlias[c] ? c;
		if(self.isKnobCC(c) or: { self.isFaderCC(c) }) { (kind: \cc, cc: c, key: ("cc" ++ c).asSymbol, name: name, text: t) } };
	case
	{ self.bindGlobals.includes(t.asSymbol) } {
		(track !? { track[\global] } ? ())[t.asSymbol] !? { |c| ccTarget.(c, t) } }
	{ (m = t.findRegexp("^([12]:[1-7]) (k[1-3]|level)$")).notEmpty } {
		var slot = m[1][1].asSymbol, row = m[2][1].asSymbol, col = cols !? { cols[slot] };
		var label = col !? { (col[\stem][\controls][if(row == \level) { \fader } { row }] ? ())[\label] };
		if(cols.notNil and: { col.isNil }) { nil } {
			ccTarget.(self.slotCCs(slot)[if(row == \level) { \fader } { row }],
				"% %".format(slot, (label ? row).asString.toLower)) } }
	{ self.pageIdParse(t).notNil } {
		var p = self.pageIdParse(t), k = cols !? { self.pageKnob(cols[p[0]], p[1], p[2]) };
		k !? { (kind: \page, id: t, key: t.asSymbol, name: "% %".format(p[0], k[\label].asString.toLower), text: t) } }
	{ (m = t.findRegexp("^cc ([0-9]+)$")).notEmpty } { ccTarget.(m[1][1].asInteger, t) }
	{ nil } };
~ce.bindTargetBase = { |self, tg| if(tg.kind == \cc) { self.baseOf(tg.cc) } { self.pageBase[tg.id] ?? { self.pageVal[tg.id] } ? 0 } };
// a target's knob default (for `to: "default"`): the stem's or track's start value, else what the track starts it at
~ce.bindDefault = { |self, tg|
	var t = self.track, m = tg.text.findRegexp("^([12]:[1-7]) (k[1-3]|level)$");
	case
	{ tg.kind == \page } { var p = self.pageIdParse(tg.id); self.knobStart(t, p[0], p[1], p[2]) !? { |s| s[\v] } ? 0 }
	{ m.notEmpty and: { m[2][1] != "level" } and: { t[\columns].notNil } } {
		self.knobStart(t, m[1][1].asSymbol, 1, m[2][1].drop(1).asInteger)[\v] }
	{ (t[\ccStart] ? ())[tg.cc] ? 0 } };

// bars from a number (bars) or "3b" (beats; 4 beats = 1 bar); nil if neither
~ce.bindBars = { |self, x| case
	{ x.isNumber } { x }
	{ x.isString and: { x.endsWith("b") } } { x.drop(-1).asFloat / 4 }
	{ x.isString and: { "^-?[0-9.]+$".matchRegexp(x) } } { x.asFloat }
	{ nil } };
~ce.bindNum = { |self, x| case { x.isNumber } { x } { x.isString and: { "^-?[0-9.]+$".matchRegexp(x) } } { x.asFloat } { nil } };

// A binding from its spec (an Event, from a file or JSON: numbers may be Strings) → the binding, or a String: why not
~ce.bindMake = { |self, spec|
	var g = { |k| spec[k] ?? { spec[k.asString] } }, src = g.(\source) !? (_.asSymbol), tg = g.(\target) !? { |t| self.bindTarget(t) };
	var mode = (g.(\mode) !? (_.asSymbol)) ?? { if(src == \ramp) { \write } { \add } }, until = g.(\until), to = g.(\to);
	var over = self.bindBars(g.(\over)), depth = self.bindNum(g.(\depth)), rate = self.bindBars(g.(\rate));
	var curve = (g.(\curve) ? \lin).asSymbol, toNum = self.bindNum(to), err;
	err = case
	{ g.(\target).isNil } { "no target" }
	{ tg.isNil } { "target '%' is not a control of the track".format(g.(\target)) }
	{ self.bindModes[src].isNil } { "source must be ramp, sine, drift, steps, duck or gate" }
	{ self.bindModes[src].includes(mode).not } { "% takes mode %".format(src, self.bindModes[src].join(" or ")) }
	{ spec.keys.any { |k| (self.bindCommon ++ self.bindFields[src]).includes(k.asSymbol).not } } {
		"% has %".format(src, (self.bindCommon ++ self.bindFields[src]).join(", ")) }
	{ src == \ramp and: { over.isNil or: { over <= 0 } } } { "over must be bars > 0 (or beats: \"3b\")" }
	{ src == \ramp and: { self.bindCurveNames.includes(curve).not } } { "curve must be %".format(self.bindCurveNames.join(", ")) }
	{ src == \ramp and: { mode == \add } and: { toNum.isNil or: { toNum.abs > 1 } } } { "a swell's to is -1..1" }
	{ src == \ramp and: { mode == \write } and: { to != "default" } and: { "^[+-][0-9.]+$".matchRegexp(to.asString).not }
		and: { toNum.isNil or: { toNum < 0 } or: { toNum > 1 } } } { "to must be 0..1, \"+0.2\", \"-0.2\" or \"default\"" }
	{ [\duck, \gate].includes(src) and: { depth.isNil or: { depth == 0 } or: { depth.abs > 1 } } } { "depth must be -1..1, not 0" }
	{ src != \ramp and: { [\duck, \gate].includes(src).not } and: { depth.isNil or: { depth <= 0 } or: { depth > 1 } } } {
		"depth must be 0..1" }
	{ src != \ramp and: { rate.isNil or: { rate <= 0 } } } { "rate must be bars > 0 (or beats: \"3b\")" }
	{ until.notNil and: { [\release, \never].includes(until.asSymbol).not } and: { self.bindBars(until).isNil } } {
		"until must be bars, \"release\" or \"never\"" };
	err ?? { (target: tg, src: src, mode: mode, spec: spec, over: over, curve: curve, depth: depth, rate: rate, toSpec: to,
		quantize: (self.bindBars(g.(\quantize)) ? 1).max(1 / 16), phase: self.bindNum(g.(\phase)) ? 0, seed: self.bindNum(g.(\seed)) ? 1,
		until: case { until.isNil } { if(src == \ramp and: { mode == \write }) { over } { \release } }
			{ [\release, \never].includes(until.asSymbol) } { until.asSymbol } { self.bindBars(until) }) } };

// Start a binding (spec: an Event or JSON text) at the next bar or phrase (quantize, bars); quiet: no echo for takes
// (a standing binding of the track). Returns the binding, or a String: why it did not start.
~ce.bindStart = { |self, spec, quiet = false|
	var b, json = if(spec.isString) { spec } { self.toJSON(spec) }, running;
	if(spec.isString) { spec = { self.jsonEvent(spec.parseJSON) }.try { nil } };
	b = if(spec.isKindOf(Dictionary)) { self.bindMake(spec) } { "not a binding: %".format(json) };
	running = self.bindings.count { |x| x.state != \done and: { x[\macro].isNil } };
	if(b.isString.not and: { running >= self.bindCap }) { b = "cap: % run".format(self.bindCap) };
	if(b.isString) { "binding refused: %".format(b).warn;
		if(quiet.not) { self.uiSend('/ce/notice', "Binding refused (%): %".format(json, b)) }; b } {
		var q = (b.quantize * 16).round.asInteger.max(1);
		b.id = self.bindNext; self.bindNext = self.bindNext + 1; b.json = json; b.standing = quiet;
		b.startK = case { self.bindK < 0 } { 0 } { (self.bindK % q) < self.bindGrace } { self.bindK div: q * q } { ((self.bindK div: q) + 1) * q };
		b.state = \wait;
		self.bindings.add(b);
		self.logEvent(\bind, "start % % % to % over % bar %".format(b.id, b.target.text, b.src, b.toSpec, b.over, b.startK div: 16));
		if(quiet.not) { self.uiSend('/ce/act', 'bind', json) };
		self.status("Bind", "% % (bar %)".format(b.target.name, b.src, b.startK div: 16));
		self.bindChanged;
		b } };
// End bindings: "all" (not those with until "never"), a binding's id, or a target's text (every binding on it)
~ce.bindRelease = { |self, what, quiet = false|
	var w = what.asString.stripWhiteSpace.toLower, tg = self.bindTarget(w), hit;
	hit = self.bindings.select { |b| b.state != \done and: { case
		{ w == "all" } { b.until != \never }
		{ tg.notNil } { b.target.key == tg.key }
		{ b.id.asString == w } } };
	hit.do { |b| b.state = \done; self.logEvent(\bind, "released %".format(b.id)) };
	if(hit.notEmpty) {
		if(quiet.not) { self.uiSend('/ce/act', 'release', w) };
		self.status("Bind", "released %".format(hit.collect { |b| b.target.name }.join(", "))) };
	hit.size };
// a hand (anything but the binding) moved the control: its running write binding ends, the value stays
~ce.bindHand = { |self, key|
	if(self.bindWriting != true) { self.bindings.do { |b|
		if(b.state == \run and: { b.mode == \write } and: { b.target.key == key }) { b.state = \done;
			self.logEvent(\bind, "taken back % by a hand on %".format(b.id, key));
			self.status("Bind", "% taken back".format(b.target.name)) } } } };
~ce.bindRunningOn = { |self, key| self.bindings.any { |b| b.state == \run and: { b.target.key == key } } };
~ce.bindModulated = { |self, key| self.bindings.any { |b| b.state == \run and: { b.mode == \add } and: { b.target.key == key } } };
~ce.bindRunning = { |self| self.bindings.reject { |b| b.state == \done } };

// a seeded random 0..1 for step n of a binding (the same seed and start bar give the same values: renders repeat)
~ce.bindRand = { |self, b, n|
	var x = self.xorwise(self.xorwise(((b.seed * 7919) + ((b.startK div: 16) * 104729) + (n * 15485863) + 1).asInteger & 0x1FFFFFFF));
	(x.abs % 536870912) / 536870912 };
~ce.bindShape = { |self, curve, p| switch(curve,
	'ease-in', { p * p }, 'ease-out', { 1 - ((1 - p) * (1 - p)) }, \exp, { ((2 ** (10 * p)) - 1) / 1023 },
	\hold, { if(p >= 1) { 1 } { 0 } }, { p }) };
// the binding's value at t bars after its start: a write ramp's value, or what an add binding adds
~ce.bindValue = { |self, b, t|
	switch(b.src,
		\ramp, { var s = self.bindShape(b.curve, (t / b.over).clip(0, 1));
			if(b.mode == \write) { b.from + ((b.to - b.from) * s) } { b.to * s } },
		\sine, { b.depth * sin(2pi * ((t / b.rate) + b.phase)) },
		// a sidechain: down by depth at the start of every cycle, back up on a curve (a negative depth: up)
		\duck, { b.depth.neg * (1 - ((t / b.rate) + b.phase).frac).squared },
		// as it is for the first half of every cycle, down by depth for the second (a negative depth: up)
		\gate, { if(((t / b.rate) + b.phase).frac < 0.5) { 0 } { b.depth.neg } },
		\steps, { b.depth * ((2 * self.bindRand(b, (t / b.rate).floor)) - 1) },
		\drift, { var n = t / b.rate, i = n.floor, f = n - i, a = self.bindRand(b, i), z = self.bindRand(b, i + 1);
			b.depth * ((2 * (a + ((z - a) * (1 - cos(pi * f)) / 2))) - 1) }) };

~ce.bindBegin = { |self, b|
	var tg = b.target, base = self.bindTargetBase(tg), to = b.toSpec;
	b.state = \run;
	self.logEvent(\bind, "begin % base % toSpec %".format(b.id, base, to));
	if(b.mode == \write) {
		self.bindings.do { |o| if(o !== b and: { o.state == \run } and: { o.mode == \write } and: { o.target.key == tg.key }) {
			o.state = \done } };
		b.from = base;
		b.to = case
		{ to == "default" } { self.bindDefault(tg) }
		{ to.isString and: { "^[+-]".matchRegexp(to) } } { (base + to.asFloat).clip(0, 1) }
		{ self.bindNum(to) } } {
		b.to = self.bindNum(to) ? 0;
		if(tg.kind == \cc) { self.bindBase[tg.cc] = self.bindBase[tg.cc] ? base } { self.pageBase[tg.id] = self.pageBase[tg.id] ? base };
		self.bindMod[tg.key] = self.bindMod[tg.key] ? 0 } };
// a write binding moves the base, as a hand would (the knob follows on every LC)
~ce.bindWrite = { |self, b, v, send|
	self.bindWriting = true;
	self.logEvent(\bindwrite, "% % %".format(b.id, b.target.text, v.round(0.001)));
	protect { if(b.target.kind == \cc) { self.setCC(b.target.cc, v, send) } { self.setPage(b.target.id, v, send) } } {
		self.bindWriting = false } };
// the effective value of a target with its add bindings' sum (the base stays)
~ce.bindApply = { |self, tg, sum, send|
	var base = self.bindTargetBase(tg), v = (base + sum).clip(0, 1);
	self.bindMod[tg.key] = sum;
	if(tg.kind == \cc) { var c = tg.cc, was = self.cc[c];
		self.cc[c] = v;
		send.([\c_set, self.ccBase + c, v]);
		if(v != was) { (self.ccHooks[c] ? []).do { |f| f.(v, send) } } } {
		var p = self.pageIdParse(tg.id), col = self.track[\columns][p[0]], k = self.pageKnob(col, p[1], p[2]);
		self.pageVal[tg.id] = v;
		k !? { k[\strip] !? { |s| self.setState(col.stateName(self.stripState[s]), v, send) } } } };
// a swap took a slot: the bindings on its controls end (the new stem's knobs start at their defaults)
~ce.bindSlotGone = { |self, slot| var s = slot.asString;
	self.bindings.do { |b| if(b.target.text.beginsWith(s ++ " ")) { b.state = \done } } };
// a target whose last add binding ended: the effective value back to the base, the base no longer apart
~ce.bindClear = { |self, tg, send|
	self.bindApply(tg, 0, send);
	self.bindMod.removeAt(tg.key);
	if(tg.kind == \cc) { self.bindBase.removeAt(tg.cc) } { self.pageBase.removeAt(tg.id) } };

// One 16th of the bar clock (k = 16ths since bar 0), asked by every stem's step: only the first ask of a 16th runs.
// Returns the 16th's control messages ((msg, at: 16ths)), played with that 16th's notes.
~ce.bindTick = { |self, k|
	var msgs = List[], changed = false;
	if(k > self.bindK) {
		self.bindK = k;
		if(k % 16 == 0 and: { self.rules.notEmpty }) { self.ruleEveryBar };
		if(self.macroRuns.notEmpty) { self.macroTick(k, { |m| msgs.add((msg: m, at: 0)) }) };
		if(self.bindings.notEmpty) {
			var now = { |at| { |m| msgs.add((msg: m, at: at)) } }, adds;
			self.bindings.do { |b| if(b.state == \wait and: { k >= b.startK }) { self.bindBegin(b); changed = true } };
			self.bindings.do { |b| if(b.state == \run) { var t = (k - b.startK) / 16;
				if(b.mode == \write) { self.bindWrite(b, self.bindValue(b, t), now.(0)) };
				if(b.until.isNumber and: { t >= b.until }) { b.state = \done } } };
			adds = self.bindings.select { |b| b.state == \run and: { b.mode == \add } };
			if(adds.notEmpty) { self.bindSubSteps.do { |s| var at = s / self.bindSubSteps, sums = ();
				adds.do { |b| var e = sums[b.target.key] ?? { var x = [b.target, 0]; sums[b.target.key] = x; x };
					e[1] = e[1] + self.bindValue(b, (k + at - b.startK) / 16) };
				sums.do { |e| self.bindApply(e[0], e[1], now.(at)) } } };
			self.bindings.select { |b| b.state == \done }.do { |b| changed = true; self.bindings.remove(b); self.logEvent(\bind, "end %".format(b.id));
				if(b.mode == \add and: { self.bindModulated(b.target.key).not } and: { self.bindMod[b.target.key].notNil }) {
					self.bindClear(b.target, now.(0)) } };
			if(adds.notEmpty) { self.bindLedsFollow };
			if(k.even or: { changed }) { self.bindUiMods };
			if(changed) { self.bindChanged } } };
	msgs.asArray };

// the track's standing bindings (`bindings` in a .track file or a hand-written track's Event) start with it, at bar 0
~ce.bindStanding = { |self, track| (track[\bindings] ? []).do { |spec| self.bindStart(spec, true) } };
// bindings started, begun or ended: the LCs show it (knob LEDs follow an LFO, the binding page's screen)
~ce.bindChanged = { |self|
	self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on) {
		self.dawKnobs(uid); self.surfLeds(uid);
		if(st.surf.notNil and: { st.surf.context == \bind }) { self.surfScreen(st) } } };
	self.bindAims;
	self.uiPush };
// the Live view's swing marks: the value each knob or fader under an LFO or swell has now (/ce/mods: cc → 0..1, every
// 8th while one runs, {} once none runs)
~ce.bindUiMods = { |self| var mods = (), json;
	self.bindings.do { |b| if(b.state == \run and: { b.mode == \add } and: { b.target.kind == \cc }) {
		mods[b.target.cc.asString.asSymbol] = self.cc[b.target.cc].round(0.01) } };
	json = self.toJSON(mods);
	if(json != self.modsSent) { self.modsSent = json; self.uiSend('/ce/mods', json) } };
// the Live view's glide marks: where each ramp on a fader is taking its level (/ce/aims: phys key → 0..1), sent on change
~ce.bindAims = { |self| var aims = (), json;
	self.bindings.do { |b| var key = b.target.key.asString, to = b[\to] ?? { if(b[\toSpec].isNumber) { b[\toSpec] } }, c;
		if(b.src == \ramp and: { b.mode == \write } and: { b.state != \done } and: { to.notNil } and: { key.beginsWith("cc") }
			and: { c = key.drop(2).asInteger; self.isFaderCC(c) }) { aims[("c" ++ c).asSymbol] = to.clip(0, 1) } };
	json = self.toJSON(aims);
	if(json != self.aimsSent) { self.aimsSent = json; self.uiSend('/ce/aims', json) } };
)
