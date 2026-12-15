// Macros (docs/features/macros.md): a recipe of timed moves fired with one press. A macro file (sc/macros/<name>.macro,
// JSON) has a default `length` in bars and a list of `steps`, each at a bar (`at`) of that length:
//   bind     a binding (bindings.scd) whose target may name stems by role or vibe: "drums k1", "all level", "tag:riser
//            level", "!low k2" (macroSlots); `spread` and `stagger` set its targets apart
//   mute / unmute / solo / unsolo   a slot or role: set, not toggled (a muted stem stays muted)
//   break    "on" / "off"; chapter "next"; press "<slot or role> b1|b2" (a pattern button)
//   enter / leave   "one": the next muted stem comes in / the next playing one goes out (texture first, kick last)
//   reset    "all": every column's knobs to their defaults, mutes and solos cleared, Break off, bindings released
//   release  a target or "all"; macro: another macro's name (starts it)
//   hold     "<slot or role> b2": holds the button (a toggle: switched on) from the step until the macro ends
//   hit      a one-shot on the master: (sample: a file under sc/samples, gain, room: its share into the first orbit's
//            reverb), at its bar itself (on the one, with that 16th's notes), × the Master fader
//   every    (on any step) repeat every N bars until the macro ends
// A Set macro (`set`: slots, e.g. "drums") arms on its first press: the group's faders then set where its Levels go
// without sounding, and column 8's knob 3 (either mode) sets the glide (0 = on the next bar, up to 16 bars) instead of
// Tension; the second press confirms: from the next bar every Level the faders moved glides to its fader, a muted
// stem going up comes in. A fader left where it was changes nothing.
// A Call macro (`call`: groups, up to three words that name slots, and turn, bars) lets its groups take turns: the group
// whose turn it is plays, the stems of the other groups are muted, stems in no group play on; at the end every stem it
// muted comes back. Held on the LC, a stem's knob 1, 2 or 3 touched puts that stem into group 1, 2 or 3 (macroCallTouch).
// A macro with `phases` (Riser, Drone) plays its bind steps on stems picked on the LC instead of its own targets: held,
// a stem's knob 1, 2 or 3 touched puts the stem into phase 1 (long: the whole length), 2 (balanced: half) or 3 (short: a
// quarter); every phase ends on the macro's last bar, so a short one starts late and rises fast. No stem picked: the
// file's steps as they are. `intensity` in the file: the default intensity (else 1).
// Each macro has its own configuration on the LC: hold its bank button and turn column 8's knob 1 (length: the macro's
// own, 1, 2, 4, 8, 16 or 32 bars; a macro that repeats or holds also `open`: until pressed again) or knob 2 (intensity;
// a macro of presses only, with an `every`: how often, own, 1, 2, 3, 4 or 8 bars; a Call macro: a turn's bars). Holding
// never starts the macro; a tap does, with the
// configuration it has. A running macro keeps the values it started with; the configuration lasts until the track loads.
// A start takes `length` (bars) and `intensity` (0..1): times scale with length / the file's length (an LFO's rate
// does not), intensity scales how far a binding moves (a write ramp's distance from where the control is, an LFO's
// depth). The macro starts at the next bar (`quantize`: phrase); presses, mutes and Break act at the bar they name,
// like a hand's press just before it. `end`: "stay" (default), "return" (the controls its Fades moved go back to where
// they were over `returnOver` bars, scaled like the steps; 0 = on the bar) or "chain" with `chain` (a macro started when this one ends);
// `open`: true runs until stopped; a length configured on the LC (or given) ends it after that many bars. Pressing a
// running macro again stops it: its bindings end, a "return" returns, and its mutes and solos go back on the next bar
// line (a macro on the phrase: the next phrase line; a Cut pressed again: the group drops in). A "return" that ends by
// itself takes them back on its last bar line too.
// A macro of solos only (HatsOn, SoloPd) has a cue on knob 2 instead of the intensity: when it starts (own, 1, 2, 4 or 8
// bars). A macro with `pick` (Peel, Hush, Fade+, Fade-) acts on stems picked on the LC: held, a stem's knob touched
// picks the stem (macroPickSteps); Peel's knob 2 picks drop or fade instead of the intensity.
// The runner ticks with the bindings (~ce.bindTick), so macros play in time and render offline.
(
// colours by intent: what the move does to the energy (docs/features/macros.md, Colours). Warm = energy up (rise
// orange, hit red, peak pink, pattern yellow), green = stems come in, cool = energy down (out blue, calm cyan), purple =
// colour that leaves the energy where it is, white = reset. RGB from → to: a running macro's button travels from its
// start colour to its end colour (an open one breathes in its start colour); palette: the flash while it waits for its bar
~ce.macroIntents = (
	rise: (from: [127, 60, 0], to: [127, 0, 0], palette: 9),        // tension builds: orange, red as it nears the top
	hit: (from: [127, 0, 0], to: [127, 100, 100], palette: 5),      // the impact on the one: red, landing white
	peak: (from: [127, 0, 60], to: [127, 80, 110], palette: 57),    // the top, held: pink, glowing paler
	pattern: (from: [110, 110, 0], to: [60, 127, 0], palette: 13),  // the rhythm changes: yellow → lime
	in: (from: [0, 110, 20], to: [60, 127, 60], palette: 21),       // stems come in: green, growing brighter
	set: (from: [0, 127, 70], to: [0, 70, 127], palette: 29),       // a group's levels glide where you set them: mint → blue
	out: (from: [0, 40, 127], to: [0, 5, 40], palette: 45),         // stems leave: blue, fading dark
	calm: (from: [0, 110, 110], to: [0, 40, 60], palette: 37),      // energy settles, space opens: cyan → deep teal
	colour: (from: [70, 0, 127], to: [40, 0, 100], palette: 49),    // sound moves, energy stays: blue-purple, deepening
	reset: (from: [110, 110, 110], to: [110, 110, 110], palette: 3));
~ce.macroIntentOf = { |self, m| self.macroIntents[(m !? { m[\intent] } ? "").asSymbol] ?? { self.macroIntents[\reset] } };
// a macro's colour now: idle its start colour; running the way from start to end (open: breathing, a bar per breath)
~ce.macroRgb = { |self, m, run|
	var c = self.macroIntentOf(m), k = self.bindK.max(0);
	case
	{ run.isNil or: { run.state == \wait } or: { run.state == \armed } } { c.from }
	{ run.endK.isNil } { (c.from * (0.3 + (0.35 * (1 + cos(2pi * (k - run.startK) / 16))))).round.asInteger }
	{ var p = ((k - run.startK) / (run.endK - run.startK).max(1)).clip(0, 1);
		(c.from + ((c.to - c.from) * p)).round.asInteger } };
~ce.macroSteps = [\bind, \mute, \unmute, \solo, \unsolo, \break, \chapter, \press, \hold, \enter, \leave, \reset, \release, \macro,
	\hit];
~ce.macroFields = [\name, \intent, \function, \set, \call, \phases, \pick, \intensity, \length, \steps, \end, \returnOver,
	\chain, \open, \quantize, \about];
~ce.macroLeaveOrder = [\fx, \texture, \lead, \keys, \chords, \pad, \perc, \clap, \hats, \bass, \sub, \kick];
~ce.bindCapAll = 64;
// the LFO button's setting (positions 0..1 of Rate, Depth, Shape; see macroLfoName below): 4 bars, 20 %, sine
~ce.lfoConfigReset = { |self| self.lfoConfig = (rate: 4 / 7, depth: 0.4, shape: 0) };
~ce.macroReset = { |self| self.macroRuns = List[]; self.macroNext = 1; self.macroConfig = (); self.lfoConfigReset };
~ce.macroReset;

// the library: every sc/macros/*.macro, read again on every load (a file edit plays at the next load), and the banks of
// the track's genre: banks.json maps a genre to its banks (a list of up to 16 names each) or to another genre's name;
// a genre it does not name takes "default"
~ce.macroLoad = { |self|
	var dir = self.root +/+ "macros", sets, banksOf, genre = (self.track !? { |t| t[\genre] } ? "default").asString, seen = Set[];
	self.macros = ();
	(dir +/+ "*.macro").pathMatch.do { |p| var m = { self.readJSON(p) }.try { nil }, why;
		why = if(m.isNil) { "not JSON" } { self.macroProblem(m) };
		if(why.notNil) { "macro %: %".format(p.basename, why).warn } { self.macros[p.basename.splitext[0].asSymbol] = m } };
	sets = (dir +/+ "banks.json").pathMatch.collect { |p| self.readJSON(p) }.first ?? { () };
	banksOf = { |g| var v = sets[g.asSymbol];
		case
		{ v.isString and: { seen.includes(g).not } } { seen.add(g); banksOf.(v) }
		{ v.isNil and: { g != "default" } } { banksOf.("default") }
		{ v.isKindOf(Array) } { v }
		{ [] } };
	// a genre's list holds banks, or pages: (name, banks: [the Mode 1 bank, the Mode 2 bank])
	self.macroBanks = if(sets.isKindOf(Array)) { sets } { banksOf.(genre) };
	self.macroPageNames = self.macroBanks.select { |x| x.isKindOf(Dictionary) }.collect { |p| p[\name].asString };
	self.macroBanks = self.macroBanks.collect { |x| if(x.isKindOf(Dictionary)) { x[\banks] } { [x] } }.flatten(1);
	self.macroBanks = self.macroBanks.collect { |b| b.collect { |n| if(n.isNil or: { n == "" }) { nil } { n.asSymbol } } };
	self.macroUi };

// why a macro file cannot play (nil: it can); the full check with targets is tools/trajectory/macros.mjs
~ce.macroProblem = { |self, m|
	var len = self.bindBars(m[\length]);
	case
	{ m.keys.any { |k| self.macroFields.includes(k).not } } { "fields are %".format(self.macroFields.join(", ")) }
	{ len.isNil or: { len <= 0 } } { "length must be bars > 0" }
	{ m[\steps].isKindOf(Array).not } { "steps is not a list" }
	{ m[\steps].any { |st| self.macroSteps.count { |k| st[k].notNil } != 1 } } {
		"each step has one of %".format(self.macroSteps.join(", ")) }
	{ nil } };

// --- targets by role and vibe ---
// the slots (of the track's columns, both modes) a word names: a slot ("1:3"), "all", a role (kick, pad …), a role
// group (low, drums, harmony, lead, texture), a stem tag ("tag:riser,noise"), an energy ("energy:4+", "energy:2-",
// "energy:3"), a mode ("mode:2"), every slot but some ("!low"), several together ("sub+bass"), or the first of several
// that names any ("tag:hook|lead"); nil for a word that is none of them
~ce.macroSlots = { |self, word|
	var w = word.asString.toLower, cols = self.track !? { |t| t[\columns] } ? ();
	var meta = { |slot| cols[slot] !? { |c| c[\stem][\meta] } ? () };
	var roleOf = { |slot| meta.(slot)[\role] !? (_.asSymbol) };
	var slots = cols.keys.asArray.sort { |a, b| a.asString < b.asString };
	case
	{ w.includes($|) } { var each = w.split($|).collect { |x| self.macroSlots(x) };
		if(each.includes(nil)) { nil } { each.detect(_.notEmpty) ? [] } }
	{ self.macroUnion(w).size > 1 } { var each = self.macroUnion(w).collect { |x| self.macroSlots(x) };
		if(each.includes(nil)) { nil } { slots.select { |s| each.any { |e| e.includes(s) } } } }
	{ w.beginsWith("!") } { self.macroSlots(w.drop(1)) !? { |out| slots.reject { |s| out.includes(s) } } }
	{ "^tag:[a-z0-9-]+(,[a-z0-9-]+)*$".matchRegexp(w) } { var tags = w.drop(4).split($,);
		slots.select { |s| (meta.(s)[\tags] ? []).any { |t| tags.includesEqual(t.asString.toLower) } } }
	{ "^energy:[1-5][+-]?$".matchRegexp(w) } { var e = w[7].digit, dir = w[8];
		slots.select { |s| meta.(s)[\energy] !? { |v| v = v.asInteger;
			case { dir == $+ } { v >= e } { dir == $- } { v <= e } { v == e } } ? false } }
	{ "^mode:[12]$".matchRegexp(w) } { slots.select { |s| s.asString[0] == w.last } }
	{ "^[12]:[1-7]$".matchRegexp(w) } { if(cols[w.asSymbol].notNil) { [w.asSymbol] } { [] } }
	{ w == "all" } { slots }
	// a group before a role: "texture" names the texture and fx stems, "lead" the leads
	{ self.roleGroup.values.includes(w.asSymbol) } { slots.select { |s| self.roleGroup[roleOf.(s)] == w.asSymbol } }
	{ self.roleGroup[w.asSymbol].notNil } { slots.select { |s| roleOf.(s) == w.asSymbol } }
	{ nil } };
// the parts of "sub+bass": a + joins only before a word, so "energy:4+" stays one
~ce.macroUnion = { |self, w| var parts = List[""];
	w.do { |ch, i| if(ch == $+ and: { i + 1 < w.size } and: { w[i + 1] != $+ }) { parts.add("") } { parts[parts.size - 1] = parts.last ++ ch } };
	parts.asArray };
// a binding target as targets of the track: "drums k1" → ["1:4 k1", "1:5 k1"]; "master" on a masterless track → every
// column's Level; any other text stays as it is
~ce.macroTargets = { |self, text|
	var t = text.asString.stripWhiteSpace.toLower, w = t.split($ ), slots;
	if(t == "master" and: { ((self.track !? { |x| x[\global] }) ? ())[\master].isNil }) { t = "all level"; w = ["all", "level"] };
	if(w.size == 2 and: { [\k1, \k2, \k3, \level].includes(w[1].asSymbol) } and: { (slots = self.macroSlots(w[0])).notNil }) {
		slots.collect { |s| "% %".format(s, w[1]) } } { [t] } };

// --- start, stop ---
// Start a macro (name, length in bars or nil, intensity 0..1 or nil) at the next bar; a running one of that name
// stops instead. quiet: no echo for takes. Returns the run, or a String: why not.
// uid: the Launch Control pressed (its faders' behaviour decides a Set: set-point = one press); every: bars, overriding
// the file's `every`; opts: (cue: bars, the start's quantize instead of the file's; fade: true, Peel fades)
~ce.macroPress = { |self, name, length, intensity, quiet = false, uid, every, opts|
	var run = self.macroRuns.detect { |r| r.name == name.asSymbol }, m = self.macros !? { |x| x[name.asSymbol] };
	case
	{ run.notNil and: { run.state == \armed } } { self.macroConfirm(run, quiet) }
	{ run.notNil } { self.macroStop(name, quiet); nil }
	{ m.notNil and: { m[\set].notNil } } {
		if(self.faderModeOf(uid) == 'set-point') { self.macroSetNow(name, quiet, length, intensity) } {
			self.macroArm(name, quiet, length, intensity) } }
	{ self.macroStart(name, length, intensity, quiet, nil, every, nil, opts) } };
// a Set macro armed: the group's faders and their Levels now; its run waits (state armed) for the second press
~ce.macroGlide = 4;
// A Set macro's configuration: its length is the glide in bars (else column 8's knob 3 sets it), its intensity how far
// of the way to the faders' values the levels go.
~ce.macroArm = { |self, name, quiet = false, length, intensity|
	var m = self.macros[name.asSymbol], run;
	run = (id: self.macroNext, name: name.asSymbol, def: m, length: 1, intensity: (self.bindNum(intensity) ? 1).clip(0, 1),
		glide: self.bindBars(length), scale: 1, startK: self.bindK.max(0),
		endK: nil, binds: List[], returns: (), todo: List[], state: \armed, target: (),
		faders: (self.macroSlots(m[\set]) ? []).collect { |s| [s, self.slotCCs(s)[\fader]] });
	self.macroNext = self.macroNext + 1;
	self.macroRuns.add(run);
	self.logEvent(\macro, "arm % %".format(run.id, name));
	if(quiet.not) { self.uiSend('/ce/act', 'macro', self.toJSON((name: name.asString, arm: true))) };
	self.status("Macro", "% armed: set the faders, % glide %, press again".format(name,
		if(run.glide.isNil) { "knob 3 =" } { "configured" }, self.macroGlideText(run)));
	self.macroChanged;
	run };
// a macro's configuration for the next bank press: lengthPos 0..1 picks from macroLengths (index 0 = the macro's own
// length), intensity 0..1
// the bank button that swaps a stem when held (lcxl3-surface.scd): its name in banks.json, no macro file
~ce.macroSwapName = \swap;
~ce.macroLengths = [nil, 1, 2, 4, 8, 16, 32];
~ce.macroEverys = [nil, 1, 2, 3, 4, 8];
~ce.macroConfig = ();
~ce.macroDef = { |self, name| self.macros !? { |x| x[name.asSymbol] } };
// a macro that repeats (`every`, a Call's turns) or holds a button, and is not open anyway: its lengths end with \open
~ce.macroOpenable = { |self, name| self.macroDef(name) !? { |m| m[\open].asString != "true" and: { m[\call].notNil or: {
	(m[\steps] ? []).any { |st| st[\every].notNil or: { st[\hold].notNil } } } } } ? false };
// a macro of presses only, with an `every`, or a Call: knob 2 sets how often (a Call: its turn) instead of the intensity
// (which it does not use)
~ce.macroEveryable = { |self, name| self.macroDef(name) !? { |m| var steps = m[\steps] ? [];
	m[\call].notNil or: { steps.any { |st| st[\every].notNil } and: { steps.every { |st| st[\bind].isNil } } } } ? false };
~ce.macroIsCall = { |self, name| (self.macroDef(name) !? { |m| m[\call] }).notNil };
~ce.macroIsPhased = { |self, name| (self.macroDef(name) !? { |m| m[\phases] }).asString == "true" };
~ce.macroPickOf = { |self, name| (self.macroDef(name) !? { |m| m[\pick] }) !? (_.asSymbol) };
// a macro whose stems are picked by touching knobs while it is held: a Call's groups, a phased macro's phases, a pick
~ce.macroGroupable = { |self, name| self.macroIsCall(name) or: { self.macroIsPhased(name) } or: { self.macroPickOf(name).notNil } };
// a macro of solos only (HatsOn, SoloPd): knob 2 sets its cue (when it starts) instead of the intensity
~ce.macroCueable = { |self, name| self.macroDef(name) !? { |m| var steps = m[\steps] ? [];
	steps.notEmpty and: { steps.every { |st| (st[\solo] ? st[\unsolo]).notNil and: { st[\every].isNil } } } } ? false };
~ce.macroCues = [nil, 1, 2, 4, 8];
// Peel: knob 2 picks how the stems leave
~ce.macroFadeable = { |self, name| self.macroPickOf(name) == \order };
~ce.macroIntensityOf = { |self, name| (self.macroDef(name) !? { |m| self.bindNum(m[\intensity]) } ? 1).clip(0, 1) };
~ce.macroLengthsOf = { |self, name| if(self.macroOpenable(name)) { self.macroLengths ++ [\open] } { self.macroLengths } };
~ce.macroConfigOf = { |self, name| self.macroConfig[name.asSymbol] ?? {
	var c = (lengthPos: 0, intensity: self.macroIntensityOf(name), everyPos: 0, cuePos: 0, fadePos: 0);
	self.macroConfig[name.asSymbol] = c; c } };
~ce.macroConfigIndex = { |self, name| (self.macroConfigOf(name)[\lengthPos] * (self.macroLengthsOf(name).size - 1)).round.asInteger };
~ce.macroConfigLength = { |self, name| self.macroLengthsOf(name)[self.macroConfigIndex(name)] };
~ce.macroConfigIntensity = { |self, name| self.macroConfigOf(name)[\intensity] };
~ce.macroConfigEvery = { |self, name| if(self.macroEveryable(name)) {
	self.macroEverys[(self.macroConfigOf(name)[\everyPos] * (self.macroEverys.size - 1)).round.asInteger] } };
~ce.macroConfigCue = { |self, name| if(self.macroCueable(name)) {
	self.macroCues[(self.macroConfigOf(name)[\cuePos] * (self.macroCues.size - 1)).round.asInteger] } };
~ce.macroConfigFade = { |self, name| self.macroFadeable(name) and: { self.macroConfigOf(name)[\fadePos] >= 0.5 } };
// what a start passes besides length, intensity and every: (cue: bars, fade: true), only what differs from the file
~ce.macroConfigOpts = { |self, name| var o = ();
	self.macroConfigCue(name) !? { |q| o[\cue] = q }; if(self.macroConfigFade(name)) { o[\fade] = true }; o };
~ce.macroConfigDefault = { |self, name| self.macroConfigIndex(name) == 0 and: { case
	{ self.macroEveryable(name) } { self.macroConfigEvery(name).isNil }
	{ self.macroCueable(name) } { self.macroConfigCue(name).isNil }
	{ self.macroFadeable(name) } { self.macroConfigFade(name).not }
	{ self.macroConfigIntensity(name) == self.macroIntensityOf(name) } } };
~ce.macroLengthText = { |self, name| var length = self.macroConfigLength(name);
	case { length.isNil } { if(self.macroDef(name) !? { |m| m[\open].asString == "true" } ? false) { "open" } { "own" } }
	{ length == \open } { "open" } { "% bars".format(length) } };
// knob 2's name: turn (a Call), every, cue, mode (Peel) or intensity
~ce.macroKnob2Name = { |self, name| case { self.macroIsCall(name) } { "turn" } { self.macroEveryable(name) } { "every" }
	{ self.macroCueable(name) } { "cue" } { self.macroFadeable(name) } { "mode" } { "intensity" } };
// knob 2's value: "every 4" (own: the file's), the cue, drop / fade, or the intensity
~ce.macroKnob2Text = { |self, name| var word = if(self.macroIsCall(name)) { "turn" } { "every" };
	case
	{ self.macroEveryable(name) } { self.macroConfigEvery(name) !? { |e| "% %".format(word, e) } ? "% own".format(word) }
	{ self.macroCueable(name) } { self.macroConfigCue(name) !? { |q| "cue % bar%".format(q, if(q == 1) { "" } { "s" }) } ? "cue own" }
	{ self.macroFadeable(name) } { if(self.macroConfigFade(name)) { "fade" } { "drop" } }
	{ "%%".format((self.macroConfigIntensity(name) * 100).round.asInteger, "%") } };
~ce.macroConfigText = { |self, name| "% %".format(self.macroLengthText(name), self.macroKnob2Text(name)) };
// a knob of the configuration (which: \length or \intensity) moved from raw value last to val
~ce.macroConfigTurn = { |self, name, which, last, val| var c = self.macroConfigOf(name);
	case
	{ which == \length } { c[\lengthPos] = self.menuNext(last, val, c[\lengthPos]) }
	{ self.macroEveryable(name) } { c[\everyPos] = self.menuNext(last, val, c[\everyPos]) }
	{ self.macroCueable(name) } { c[\cuePos] = self.menuNext(last, val, c[\cuePos]) }
	{ self.macroFadeable(name) } { c[\fadePos] = self.menuNext(last, val, c[\fadePos]) }
	{ c[\intensity] = self.menuNext(last, val, c[\intensity]) };
	self.status("Macro", "% %".format(name, self.macroConfigText(name))); self.macroChangedSoon };
// The LFO button (lcxl3-surface.scd; its name in banks.json, no macro file): held, column 8's knobs set the LFO's Rate
// (knob 1: 1/4 bar to 32 bars), Depth (knob 2: up to 50 %) and Shape (knob 3), and a stem's knob 1-3 or Level fader moved
// latches an LFO of that configuration onto its control. The latched LFO keeps the configuration it was made with; the
// configuration lasts until the track loads.
~ce.macroLfoName = \lfo;
~ce.lfoKnobs = (20: \rate, 28: \depth, 36: \shape);
~ce.lfoRates = [0.25, 0.5, 1, 2, 4, 8, 16, 32];
~ce.lfoShapes = [\sine, \drift, \steps, \duck, \gate];
~ce.lfoDepthMax = 0.5;
~ce.lfoIndex = { |self, which, list| (self.lfoConfig[which] * (list.size - 1)).round.asInteger };
~ce.lfoRate = { |self| self.lfoRates[self.lfoIndex(\rate, self.lfoRates)] };
~ce.lfoShape = { |self| self.lfoShapes[self.lfoIndex(\shape, self.lfoShapes)] };
~ce.lfoDepth = { |self| self.lfoConfig[\depth] * self.lfoDepthMax };
~ce.lfoRateText = { |self| var r = self.lfoRate;
	case { r == 0.25 } { "1/4 bar" } { r == 0.5 } { "1/2 bar" } { r == 1 } { "1 bar" } { "% bars".format(r.asInteger) } };
~ce.lfoDepthText = { |self| "%%".format((self.lfoDepth * 100).round.asInteger, "%") };
~ce.lfoText = { |self| "% % %".format(self.lfoShape, self.lfoRateText, self.lfoDepthText) };
~ce.lfoKnobText = { |self, which| switch(which, \rate, { self.lfoRateText }, \depth, { self.lfoDepthText },
	{ self.lfoShape.asString }) };
// a knob of the configuration moved from raw value last to val
~ce.lfoConfigTurn = { |self, which, last, val|
	self.lfoConfig[which] = self.menuNext(last, val, self.lfoConfig[which]);
	self.status("LFO", self.lfoText); self.macroChangedSoon };
// an LFO with the current configuration latched onto a control (a target as bindTarget reads it) at the next bar, in place
// of an LFO of the same kind that a hand latched there before. → the binding, or a String: why not
~ce.lfoApply = { |self, tg|
	if(self.lfoDepth <= 0) { "depth is 0" } {
		self.bindings.do { |b| if(b.state != \done and: { b[\macro].isNil } and: { b.mode == \add } and: { b.target.key == tg.key }) {
			b.state = \done } };
		self.bindStart((target: tg.text, source: self.lfoShape.asString, depth: self.lfoDepth, rate: self.lfoRate)) } };
// a running macro's bar for the screen: "5/8", or "on" for an open macro or one shorter than a bar
~ce.macroBarText = { |self, run| var total = run.length;
	if(run.endK.isNil or: { total < 1 }) { "on" } {
		"%/%".format(((self.bindK - run.startK) div: 16 + 1).clip(1, total.round.asInteger.max(1)),
			if(total.frac == 0) { total.asInteger } { total.round(0.1) }) } };
// set-point faders (controls.scd): one press glides the group to where its faders were set, as arm and confirm at once
~ce.macroSetNow = { |self, name, quiet = false, length, intensity|
	var run = self.macroArm(name, true, length, intensity);
	run.faders.do { |x| self.faderSet[x[1]] !? { |v| run.target[x[1]] = v } };
	self.macroConfirm(run, quiet) };
~ce.macroGlideText = { |self, run| var g = run !? { |r| r.glide } ? self.macroGlide;
	if(g == 0) { "next bar" } { "% bars".format(g.round(0.1).asString.replace(".0", "")) } };
// the second press: every Level whose fader moved glides there from the next bar (macroLevels)
~ce.macroConfirm = { |self, run, quiet = false|
	var levels = ();
	run.faders.do { |x| var cc = x[1], base = self.baseOf(cc), to = run.target[cc];
		to !? { to = base + ((to - base) * run.intensity) };
		if(to.notNil and: { (to - base).abs > (1 / 254) }) { levels[x[0].asSymbol] = to } };
	self.macroRuns.remove(run);
	self.macroLevels(run.name, levels, run.glide ? self.macroGlide, quiet) };
// a Set's glide: each slot's Level to its value (levels: slot -> 0..1) over g bars from the next bar (macroStart with a
// recipe made now). Its echo carries the levels, so a take replays the glide whatever the faders say then.
~ce.macroLevels = { |self, name, levels, g, quiet = false|
	var def = self.macros[name.asSymbol], steps = List[];
	levels.keys.asArray.sort.do { |slot| var to = levels[slot];
		if(to > 0 and: { self.macroMixed(\mute, slot) } and: { self.macroCutting(slot).not }) {
			steps.add((at: 0, unmute: slot.asString)) };
		steps.add((at: 0, bind: (target: "% level".format(slot), source: "ramp", to: to,
			over: if(g > 0) { g } { 1 / 16 }, curve: if(g > 0) { "lin" } { "hold" }))) };
	if(quiet.not) { self.uiSend('/ce/act', 'macro', self.toJSON((name: name.asString, glide: g, levels: levels))) };
	self.syncKnobs;
	if(steps.isEmpty) { self.status("Macro", "% no change".format(name)); self.macroChanged; nil } {
		self.macroStart(name.asSymbol, nil, nil, true, (name: def[\name], intent: def[\intent], length: g.max(1 / 16),
			keep: true, steps: steps.asArray)) } };
// a Set as an act (a click on the Live page, a take's replay): with levels (a confirm's echo) it glides there; an arm
// (the first press on a pickup LC) arms; else it is one press: an armed run confirms, otherwise it glides at once to
// where the faders are, as on a macro page. x: the act's JSON as an Event (jsonEvent, numbers as Strings)
~ce.macroSetAct = { |self, x|
	var name = x[\name].asSymbol, run = self.macroRunning(name), num = { |v| v !? { self.numOf(v) } };
	case
	{ x[\levels].notNil } {
		var levels = ();
		x[\levels].keysValuesDo { |slot, v| levels[slot.asSymbol] = self.numOf(v).clip(0, 1) };
		if(run.notNil and: { run.state == \armed }) { self.macroRuns.remove(run) };
		self.macroLevels(name, levels, num.(x[\glide]) ? self.macroGlide) }
	{ x[\arm] == true or: { x[\arm] == "true" } } { if(run.isNil) { self.macroArm(name, false, num.(x[\length]), num.(x[\intensity])) } }
	{ run.notNil and: { run.state == \armed } } { self.macroConfirm(run) }
	{ self.macroSetNow(name, false, num.(x[\length]), num.(x[\intensity])) } };
// a running macro muted the slot (a Cut): it stays muted through a Set until that macro gives it back
~ce.macroCutting = { |self, slot| self.macroRuns.any { |r| r.mixed.notNil and: { r.mixed.any { |x| x == [\unmute, slot] } } } };
// a Launch Control's fader or knob while a Set is armed: a fader of its group sets a target (the sound stays), column
// 8's knob 3 sets the glide; true if it took the message
~ce.macroArmedTake = { |self, uid, num, val|
	var armed = self.macroRuns.select { |r| r.state == \armed }, c = self.ccAlias[num] ? num;
	case
	{ armed.isEmpty } { false }
	{ self.isFaderCC(num) and: { armed.any { |r| r.faders.any { |x| x[1] == c } } } } {
		armed.do { |r| if(r.faders.any { |x| x[1] == c }) { r.target[c] = val / 127 } };
		self.uiSend('/ce/phys', ("c" ++ c).asSymbol, val / 127); true }
	{ c == self.tensionCC and: { self.isKnobCC(num) } } {
		var raw = self.lcRaw[uid] ?? { var e = (); self.lcRaw[uid] = e; e }, last = raw[num];
		raw[num] = val;
		if(last.notNil and: { val != last }) {
			self.macroGlide = (self.menuNext(last, val, self.macroGlide / 16) * 16).round.asInteger.clip(0, 16);
			self.status("Macro", "glide %".format(self.macroGlideText)); self.macroChangedSoon };
		true }
	{ false } };
~ce.tensionCC = { |self| ((self.track !? { |t| t[\global] }) ? ())[\tension] ? self.stemGlobal[\tension] };
// what a knob's LED shows: the glide on Tension's knob while a Set is armed, else the knob's value
~ce.knobShown = { |self, c| var t = self.ccAlias[c] ? c;
	if(t == self.tensionCC and: { self.macroRuns.any { |r| r.state == \armed } }) { self.macroGlide / 16 } { self.baseOf(c) } };
// length \open (or "open"): runs until pressed again, its steps at their own bars, its `every` steps repeating; every:
// bars between the repeats of every `every` step instead of the file's (not scaled by the length), a Call's turn;
// groups: a Call's groups, a phased macro's phases or a pick (lists of slots) instead of the ones set on the LC or the
// file's; opts: as macroPress
~ce.macroStart = { |self, name, length, intensity, quiet = false, recipe, every, groups, opts|
	var m = recipe ?? { self.macros !? { |x| x[name.asSymbol] } }, run, len, q, base, open, steps, cue, fade;
	if(m.isNil) { "macro refused: no macro '%'".format(name).warn; "no macro '%'".format(name) } {
		opts = opts ? ();
		open = length.asString == "open" or: { length.isNil and: { m[\open].asString == "true" } };
		if(length.asString == "open") { length = nil };
		every = self.bindBars(every);
		cue = self.bindBars(opts[\cue]);
		fade = opts[\fade] == true or: { opts[\fade].asString == "true" };
		base = self.bindBars(m[\length]);
		len = (self.bindBars(length) ? base).max(1 / 16);
		intensity = (self.bindNum(intensity) ? self.bindNum(m[\intensity]) ? 1).clip(0, 1);
		q = ((cue ? self.bindBars(m[\quantize]) ? 1) * 16).round.asInteger.max(1);
		run = (id: self.macroNext, name: name.asSymbol, def: m, length: len, intensity: intensity, scale: len / base,
			startK: ((self.bindK.max(0) div: q) + 1) * q, binds: List[], returns: (), mixed: List[], state: \wait);
		if(self.bindK < 0) { run.startK = 0 };
		run.endK = if(open) { nil } { run.startK + (len * 16).round.asInteger };
		run.held = List[];
		run.todo = List[];
		steps = case
		{ m[\phases].asString == "true" } { self.macroPhaseSteps(run, m, groups) }
		{ m[\pick].notNil } { self.macroPickSteps(run, m, groups, fade) }
		{ m[\steps] };
		// a step acts a 16th before its bar (like a hand's press just before the line); a hit sounds on the bar itself
		steps.do { |st| var at = (self.bindBars(st[\at]) ? 0) * run.scale, ev = self.bindBars(st[\every]), reps;
			if(ev.notNil) { ev = every ?? { ev * run.scale } };
			reps = case { ev.isNil or: { ev <= 0 } } { ev = nil; 1 } { run.endK.isNil } { 1 } { ((len - at) / ev).ceil.asInteger.max(1) };
			reps.do { |i| var bar = at + (i * (ev ? 0));
				run.todo.add([run.startK + (bar * 16).round.asInteger - if(st[\hit].isNil) { 1 } { 0 }, st, bar,
					if(run.endK.isNil) { ev }]) } };
		m[\call] !? { self.macroCallPlan(run, m[\call], every, len, groups) };
		self.macroNext = self.macroNext + 1;
		self.macroRuns.add(run);
		self.logEvent(\macro, "start % % len % int % bar %".format(run.id, name, len, intensity, run.startK div: 16));
		if(quiet.not) { self.uiSend('/ce/act', 'macro', self.toJSON((name: name.asString, length: if(open) { "open" } { len },
			intensity: intensity) ++ if(every.notNil) { (every: every) } { () }
			++ if(cue.notNil) { (cue: cue) } { () } ++ if(fade) { (fade: true) } { () }
			++ if(run[\callSet] == true) { (groups: run.callGroups) } { () })) };
		self.status("Macro", "% (bar %)".format(name, run.startK div: 16));
		// the steps at the start bar act now when the start is the next bar (a press now takes the next bar line); a
		// start a phrase away leaves them to the ticks, which press just before the start's bar line
		if(run.startK - 16 <= self.bindK) { self.macroDue(run, run.startK - 1, { |msg| self.server.sendMsg(*msg) }) };
		self.macroChanged;
		run } };
// Stop a macro by name ("all": every one): its bindings end, its steps not yet played are dropped, a "return" returns
~ce.macroStop = { |self, name, quiet = false|
	var hit = self.macroRuns.select { |r| name.asString == "all" or: { r.name == name.asSymbol } };
	hit.do { |r| self.macroEnd(r, { |msg| self.server.sendMsg(*msg) }, false) };
	if(hit.notEmpty and: { quiet.not }) { self.uiSend('/ce/act', 'unmacro', name.asString) };
	hit.size };
~ce.macroEnd = { |self, run, send, natural|
	run.state = \done;
	self.macroRuns.remove(run);
	run.binds.do { |b| if(b.state != \done and: { natural.not or: { b.mode == \add } }) { b.state = \done } };
	self.macroUnhold(run, send);
	self.macroCallEnd(run);
	if(run.def[\end] == "return") { self.macroReturn(run, send) };
	if(natural.not) { self.macroUndoMix(run, true) };
	self.logEvent(\macro, "end % %".format(run.id, if(natural) { "done" } { "stopped" }));
	self.status("Macro", "% %".format(run.name, if(natural) { "done" } { "stopped" }));
	if(natural and: { run.def[\end] == "chain" } and: { run.def[\chain].notNil }) {
		self.macroStart(run.def[\chain], nil, run.intensity, true) };
	self.macroChanged;
	self.ruleEmit('macro-end', run.name, (natural: natural)) };
// "return": every control a Fade of the run moved goes back to where it was at the run's start; returnOver 0: at once,
// in the 16th the run ends (a natural end: on the one, with that 16th's notes), the run's own Fades on it ended
~ce.macroReturn = { |self, run, send|
	var over = (self.bindBars(run.def[\returnOver]) ? 1) * run.scale, k = self.bindK.max(0) + 1;
	run.returns.do { |r| if(over > 0) {
		self.macroBind(nil, (target: r[0].text, source: \ramp, mode: \write, to: r[1], over: over, curve: \lin), k) } {
		run.binds.do { |b| if(b.target.key == r[0].key and: { b.mode == \write }) { b.state = \done } };
		self.bindWrite((id: "return", target: r[0]), r[1], send ? { |m| self.server.sendMsg(*m) }) } } };
// the mutes and solos a run made taken back, each slot to where it was before the run first changed it: now (they land
// on the next bar line) or, when phrase is true and the macro starts on the phrase (a Cut), on the next phrase line. A
// Call takes its own back (macroCallEnd); a Set's glide keeps the stems it brought in
~ce.macroUndoMix = { |self, run, phrase = false|
	var seen = List[], undo = List[], q = self.bindBars(run.def[\quantize]) ? 1;
	if(run[\callSlots].isNil and: { run.def[\keep] != true }) {
		(run.mixed ? []).do { |x| var key = [x[0].asString.replace("un", "").asSymbol, x[1]];
			if(seen.includesEqual(key).not) { seen.add(key); undo.add(x) } };
		run.mixed = List[];
		case
		{ undo.isEmpty } { nil }
		{ phrase and: { q > 1 } } { self.macroStart(run.name, nil, 1, true, (length: 1 / 16, quantize: q,
			steps: undo.collect { |x| ().put(x[0], x[1].asString) }.asArray)) }
		{ undo.do { |x| var kind = x[0].asString;
			self.macroMix(run, kind.replace("un", "").asSymbol, x[1].asString, kind.beginsWith("un").not) } } } };

// --- the runner ---
// a binding of a macro (run nil: a return) starting at 16th k; not counted against the cap of hand-made bindings
~ce.macroBind = { |self, run, spec, k|
	var b = self.bindMake(spec);
	case
	{ b.isString } { self.logEvent(\macro, "binding refused: %".format(b)); nil }
	{ self.bindRunning.size >= self.bindCapAll } { self.logEvent(\macro, "binding refused: % run".format(self.bindCapAll)); nil }
	{ b.id = self.bindNext; self.bindNext = self.bindNext + 1; b.json = self.toJSON(spec); b.standing = true;
		b.macro = run; b.startK = k; b.state = \wait;
		self.bindings.add(b);
		run !? { run.binds.add(b) };
		self.logEvent(\bind, "start % % % (macro) bar %".format(b.id, b.target.text, b.src, k div: 16));
		b } };
// a step's binding: its targets by role, its times by length, its distance or depth by intensity. On several targets
// `spread` (0..1) sets their LFOs apart: a cycle's part spread over them (sine, duck, gate), or each its own seed (drift,
// steps); `stagger` (bars) starts each target that much after the one before
~ce.macroBindStep = { |self, run, spec, k|
	var g = { |key| spec[key] ?? { spec[key.asString] } }, i = run.intensity, s = run.scale;
	var targets = self.macroTargets(g.(\target)), spread = self.bindNum(g.(\spread)) ? 0;
	var stagger = (self.bindBars(g.(\stagger)) ? 0) * s, src = (g.(\source) ? "").asSymbol;
	targets.do { |text, j| var x = (), tg = self.bindTarget(text), to = g.(\to);
		spec.keysValuesDo { |key, v| x[key.asSymbol] = v };
		x.removeAt(\spread); x.removeAt(\stagger);
		x[\target] = text;
		if(spread > 0) { case
			{ [\sine, \duck, \gate].includes(src) } { x[\phase] = (self.bindNum(x[\phase]) ? 0) + (spread * j / targets.size) }
			{ [\drift, \steps].includes(src) } { x[\seed] = (self.bindNum(x[\seed]) ? 1) + (j * 101) } };
		[\over, \until].do { |key| self.bindBars(x[key]) !? { |v| x[key] = v * s } };
		x[\depth] !? { |d| d = self.bindNum(d); x[\depth] = d.sign * (d.abs * i).clip(0.01, 1) };
		if(tg.notNil and: { (x[\source] ? "").asString == "ramp" }) {
			var mode = (x[\mode] ? \write).asSymbol, base = self.bindTargetBase(tg);
			case
			{ mode == \add } { x[\to] = (self.bindNum(to) ? 0) * i }
			{ to.isString and: { "^[+-]".matchRegexp(to) } } { var d = to.asFloat * i; x[\to] = if(d < 0) { d.asString } { "+" ++ d } }
			{ to != "default" } { self.bindNum(to) !? { |v| x[\to] = (base + ((v - base) * i)).clip(0, 1) } };
			if(mode == \write and: { run.returns[tg.key].isNil }) { run.returns[tg.key] = [tg, base] } };
		if(tg.isNil) { self.logEvent(\macro, "% skips %: no such control".format(run.name, text)) } {
			self.macroBind(run, x, k + (stagger * j * 16).round.asInteger) } } };
// the effective mute / solo of a slot once the presses waiting for the bar are taken
~ce.macroMixed = { |self, kind, slot| var m = self.track[\mix], set = if(kind == \mute) { m.muted } { m.soloed };
	set.includes(slot) != m.pend.includes(kind.asString ++ " " ++ slot) };
~ce.macroPressCC = { |self, cc, send| self.setCC(cc, 1, send); self.setCC(cc, 0, send) };
// a button held for the run: a hold-mode add-on down (up at the end), a toggle switched on (off at the end), anything
// else pressed once
~ce.macroHold = { |self, run, slot, b, send|
	var cc = self.slotCCs(slot)[b], col = self.track[\columns] !? { |c| c[slot] }, mode = col !? { |c| c[\addonMode] };
	cc !? { case
		{ mode == \hold } { self.setCC(cc, 1, send); run.held.add([cc, \hold, slot]) }
		{ mode == \toggle } { if(col[\toggleOn] != true) { self.macroPressCC(cc, send); run.held.add([cc, \toggle, slot]) } }
		{ self.macroPressCC(cc, send) } } };
~ce.macroUnhold = { |self, run, send|
	(run.held ? []).do { |x| var col = self.track[\columns] !? { |c| c[x[2]] };
		if(x[1] == \hold) { self.setCC(x[0], 0, send) } { if(col.notNil and: { col[\toggleOn] == true }) { self.macroPressCC(x[0], send) } } };
	run.held = List[] };
// mute or solo (on) or take it back: the slots a word names that are not so yet; the run keeps the undo for its return
~ce.macroMix = { |self, run, kind, word, on| var was = self.macroActing;
	self.macroActing = true;
	protect { (self.macroSlots(word) ? []).do { |s|
		if(self.macroMixed(kind, s) != on) { if(kind == \mute) { self.mute(s) } { self.solo(s) };
			run.mixed.add([if(on) { ("un" ++ kind).asSymbol } { kind }, s]) } } } { self.macroActing = was } };
// one step of a run, now (its press, mute or Break takes the next bar line)
~ce.macroAct = { |self, run, st, k, send|
	var t = self.track, kind = self.macroSteps.detect { |x| st[x].notNil }, v = st[kind], words;
	self.macroActing = true;
	protect { switch(kind,
		\bind, { self.macroBindStep(run, v, k + 1) },
		\mute, { self.macroMix(run, \mute, v, true) },
		\unmute, { self.macroMix(run, \mute, v, false) },
		\solo, { self.macroMix(run, \solo, v, true) },
		\unsolo, { self.macroMix(run, \solo, v, false) },
		\break, { t[\breakL] !? { |l| if(l.pending != (v == "on").binaryValue) { self.macroPressCC(self.stemGlobal[\break], send) } } },
		\chapter, { self.macroPressCC(self.stemGlobal[\chapter], send) },
		\press, { words = v.asString.toLower.split($ );
			(self.macroSlots(words[0]) ? []).do { |s| self.macroPressCC(self.slotCCs(s)[words[1].asSymbol], send) } },
		\hold, { words = v.asString.toLower.split($ );
			(self.macroSlots(words[0]) ? []).do { |s| self.macroHold(run, s, words[1].asSymbol, send) } },
		\enter, { self.macroEnterLeave(true) },
		\leave, { self.macroEnterLeave(false) },
		\reset, { self.macroResetAll(run, send) },
		\release, { self.bindings.do { |b| if(b.macro !== run and: { v == "all" or: { b.target.text == v } }) { b.state = \done } } },
		\macro, { self.macroStart(v, nil, run.intensity, true) },
		\hit, { self.macroHit(v, send) }) } { self.macroActing = false };
	self.logEvent(\macro, "% % %".format(run.name, kind, v)) };
// the next stem in (the last to leave) or out (texture first, kick last); a column whose fader is down is silent either
// way, so it is skipped. A stem is out when it is muted or another stem is soloed; it comes in unmuted, and soloed
// beside the soloed ones
~ce.macroEnterLeave = { |self, enter|
	var cols = self.track[\columns] ? (), order = self.macroLeaveOrder;
	var rank = { |s| order.indexOf(cols[s][\stem][\meta][\role] !? (_.asSymbol)) ? -1 };
	var heard = { |s| (self.slotCCs(s)[\fader] !? { |c| self.baseOf(c) } ? 1) > 0 };
	var out = { |s| self.macroMixed(\mute, s) or: {
		cols.keys.any { |x| self.macroMixed(\solo, x) } and: { self.macroMixed(\solo, s).not } } };
	var slots = cols.keys.asArray.select { |s| (out.(s) == enter) and: { heard.(s) } }.sort { |a, b| rank.(a) < rank.(b) };
	if(enter) { slots = slots.reverse };
	slots.first !? { |s| if(enter.not) { self.mute(s) } {
		if(self.macroMixed(\mute, s)) { self.mute(s) };
		if(out.(s)) { self.solo(s) } } } };
~ce.macroResetAll = { |self, run, send|
	var t = self.track, cols = t[\columns] ? ();
	self.bindings.do { |b| if(b.macro !== run and: { b.until != \never }) { b.state = \done } };
	self.macroRuns.copy.do { |r| if(r !== run) { self.macroUnhold(r, send); r.state = \done; self.macroRuns.remove(r) } };
	cols.keysDo { |s| if(self.macroMixed(\mute, s)) { self.mute(s) }; if(self.macroMixed(\solo, s)) { self.solo(s) };
		(1..self.pageCount(cols[s])).do { |p| self.resetPage(s, p, send) } };
	t[\breakL] !? { |l| if(l.pending == 1) { self.macroPressCC(self.stemGlobal[\break], send) } };
	[\fog, \thin, \tension].do { |g| (t[\global] ? ())[g] !? { |c| self.setCC(c, (t[\ccStart] ? ())[c] ? 0, send) } } };
// a hit step's one-shot, sent with this 16th's notes
~ce.macroHit = { |self, v, send|
	var rel = v[\sample].asString, buf = self.sampleBuffers[rel], orbits = self.orbitBus ? ();
	var room = orbits.keys.asArray.sort { |a, b| a.asString < b.asString }.first !? { |n| orbits[n] };
	var master = (self.track[\global] ? ())[\master] !? { |c| self.val(c) } ? 1;
	if(buf.isNil) { self.logEvent(\macro, "hit skips %: not loaded".format(rel)) } {
		send.([\s_new, \ce_hit, -1, 1, self.groups.src, \buf, buf, \out, self.masterIn,
			\amp, (self.bindNum(v[\gain]) ? 0.5) * master, \room, room ? self.masterIn,
			\roomAmp, if(room.isNil) { 0 } { self.bindNum(v[\room]) ? 0 }]) } };
// the files of every hit step in the library (loaded with the track's samples)
~ce.macroHitFiles = { |self| var files = Set[];
	(self.macros ? ()).do { |m| (m[\steps] ? []).do { |st| st[\hit] !? { |h| h[\sample] !? { |f| files.add(f.asString) } } } };
	files.asArray.sort };
// --- phases (Riser, Drone) ---
// the steps of a phased macro: with stems picked (given: a script's or take's, else the LC's), each bind step once per
// picked stem on that stem's control (the target's last word: k1, k2, k3, level), starting so that its phase (1: the
// whole length, 2: half, 3: a quarter) ends on the last bar; the other steps as they are. No stem picked: the file's steps
~ce.macroPhaseParts = [1, 0.5, 0.25];
~ce.macroPhaseSteps = { |self, run, m, given|
	var set = given ?? { self.macroConfigOf(run.name)[\groups] }, base = self.bindBars(m[\length]), steps = List[];
	var phases = (set ? []).asArray.collect { |g| (g ? []).asArray.collect(_.asSymbol) };
	if(phases.every(_.isEmpty)) { m[\steps] } {
		run.callGroups = phases; run.callSet = true;
		m[\steps].do { |st| if(st[\bind].isNil) { steps.add(st) } {
			phases.do { |slots, i| var part = base * (self.macroPhaseParts[i] ? 1);
				slots.do { |slot| var b = (), row = st[\bind][\target].asString.stripWhiteSpace.split($ ).last;
					st[\bind].keysValuesDo { |k, v| b[k.asSymbol] = v };
					b[\target] = "% %".format(slot, row); b[\over] = part;
					steps.add((at: base - part, bind: b)) } } } };
		steps.asArray } };
// --- picks (Peel, Hush, Fade+, Fade-) ---
// `pick`: "order" or "together". The stems picked on the LC (macroCallTouch: one group, in touch order; given: a
// script's or take's) replace the file's targets. Together: each bind, mute and solo step acts on the picked stems
// instead (its first word replaced); a Fade the file aims at the master fades the picked stems' Levels instead, out to 0
// (then they are muted, their Level back where it was, so Stack brings them in again) or in to where their fader is
// (muted ones come in from 0). Order: the picked stems leave one after another over the length, cut (drop) or each
// fading out once the one before has gone (fade). No stem picked: the file's steps, or for Peel's fade the playing stems
// in the file's order, as many as its steps take out.
// The steps come out in the file's bars: macroStart scales them by the run's length
~ce.macroPickSteps = { |self, run, m, given, fade|
	var cols = self.track[\columns] ? (), set = given ?? { self.macroConfigOf(run.name)[\groups] }, picks, steps = List[];
	var s = run.scale, len = run.length, send = { |msg| self.server.sendMsg(*msg) };
	var level = { |slot| self.slotCCs(slot)[\fader] !? { |c| self.baseOf(c) } ? 1 };
	var bar = { |at| at / s }, word, outThen;
	picks = (set ? []).asArray.collect { |g| (g ? []).asArray.collect(_.asSymbol) }.flatten.select { |x| cols[x].notNil };
	if(picks.notEmpty) { run.callGroups = [picks]; run.callSet = true };
	word = picks.collect(_.asString).join("+");
	// a picked stem's Level to 0 from `at` over `over` (run bars), then muted with its Level back on the next bar line
	outThen = { |slot, at, over, curve| var end = (at + over).ceil;
		steps.add((at: bar.(at), bind: (target: "% level".format(slot), source: "ramp", to: 0, over: bar.(over),
			curve: curve ? "ease-in")));
		steps.add((at: bar.(end), mute: slot.asString));
		steps.add((at: bar.(end), bind: (target: "% level".format(slot), source: "ramp", to: level.(slot), over: 1 / 16 / s,
			curve: "hold"))) };
	case
	{ m[\pick].asString == "order" } {
		if(picks.isEmpty and: { fade }) { var n = m[\steps].sum { |st| if(st[\leave].notNil) {
				self.bindBars(st[\every]) !? { |ev| (self.bindBars(m[\length]) / ev).ceil.asInteger } ? 1 } { 0 } };
			var order = self.macroLeaveOrder, rank = { |x| order.indexOf(cols[x][\stem][\meta][\role] !? (_.asSymbol)) ? -1 };
			picks = cols.keys.asArray.select { |x| self.macroMixed(\mute, x).not and: { level.(x) > 0 } }
				.sort { |a, b| rank.(a) < rank.(b) }.keep(n) };
		if(picks.isEmpty) { m[\steps] } { var part = len / picks.size;
			picks.do { |slot, i| if(fade) { outThen.(slot, i * part, part) } {
				steps.add((at: bar.(i * part), mute: slot.asString)) } };
			steps.asArray } }
	{ picks.isEmpty } { m[\steps] } {
		m[\steps].do { |st| var b = st[\bind], kind = [\mute, \unmute, \solo, \unsolo].detect { |k| st[k].notNil };
			case
			{ kind.notNil } { steps.add((at: st[\at] ? 0).put(kind, word)) }
			{ b.isNil } { steps.add(st) }
			{ b[\target].asString.toLower == "master" } {
				var at = (self.bindBars(st[\at]) ? 0) * s, over = (self.bindBars(b[\over]) ? 1) * s;
				if((self.bindNum(b[\to]) ? 0) <= 0) { picks.do { |slot| outThen.(slot, at, over, b[\curve]) } } {
					picks.do { |slot| var to = level.(slot), tg = self.bindTarget("% level".format(slot));
						if(self.macroMixed(\mute, slot)) {
							tg !? { self.bindWrite((id: "pick", target: tg), 0, send) };
							steps.add((at: st[\at] ? 0, unmute: slot.asString)) };
						steps.add((at: st[\at] ? 0, bind: (target: "% level".format(slot), source: "ramp",
							to: if(to > 0.05) { to } { 0.8 }, over: b[\over], curve: b[\curve] ? "lin"))) } } }
			{ var x = (); b.keysValuesDo { |k, v| x[k.asSymbol] = v };
				x[\target] = ([word] ++ b[\target].asString.stripWhiteSpace.split($ ).drop(1)).join(" ");
				steps.add((at: st[\at] ? 0, bind: x)) } };
		steps.asArray } };
// --- Call ---
// a Call's groups: those given (a script, a take), else those set on the LC, else the file's; empty groups dropped.
// → [groups, set on the LC or given]
~ce.macroCallGroups = { |self, name, call, given|
	var set = given ?? { self.macroConfigOf(name)[\groups] }, slots;
	slots = (set ? []).asArray.collect { |g| (g ? []).asArray.collect(_.asSymbol) }.reject(_.isEmpty);
	if(slots.notEmpty) { [slots, true] } { [(call[\groups] ? []).collect { |w| self.macroSlots(w) ? [] }.reject(_.isEmpty), false] } };
// the turns as the run's steps: at each turn the group's stems in, the other groups' out (open: repeating); one group
// alone takes turns with silence; the end brings every stem of the groups back
~ce.macroCallPlan = { |self, run, call, every, len, given|
	var g = self.macroCallGroups(run.name, call, given), groups = g[0], turn = every ?? { self.bindBars(call[\turn]) } ? 2;
	var n = groups.size.max(2), all = groups.flatten, word = { |slots| slots.collect(_.asString).join("+") };
	var turnSteps = { |i| var mine = groups[i] ? [], others = all.reject { |s| mine.includes(s) };
		[(unmute: word.(mine)), (mute: word.(others))].reject { |st| st.values.first.isEmpty } };
	run.callGroups = groups; run.callSet = g[1]; run.callSlots = all;
	if(run.endK.isNil) { n.do { |i| turnSteps.(i).do { |st|
		run.todo.add([run.startK + (i * turn * 16).round.asInteger - 1, st, i * turn, n * turn]) } } } {
		(len / turn).ceil.asInteger.do { |j| turnSteps.(j % n).do { |st|
			run.todo.add([run.startK + (j * turn * 16).round.asInteger - 1, st, j * turn, nil]) } };
		if(all.notEmpty) { run.todo.add([run.endK - 1, (unmute: word.(all)), len, nil]) } } };
// a Call stopped (or ended): every stem it muted comes back on the next bar, unless a Cut holds it
~ce.macroCallEnd = { |self, run| run[\callSlots] !? { |all| all.do { |s|
	if(self.macroMixed(\mute, s) and: { run.mixed.includesEqual([\unmute, s]) } and: { self.macroCutting(s).not }) { self.mute(s) } } } };
// a stem's knob row (0-2) touched while its Call is held: the stem joins that group (and leaves any other); fresh (the
// hold's first touch) starts new groups. Returns the groups' text
~ce.macroCallTouch = { |self, name, slot, row, fresh|
	var c = self.macroConfigOf(name), groups;
	if(fresh or: { c[\groups].isNil }) { c[\groups] = [List[], List[], List[]] };
	groups = c[\groups];
	groups.do { |g| g.remove(slot) };
	groups[row].add(slot);
	self.macroChangedSoon;
	self.macroCallText(name) };
// "1 lead 2 pad,fx": each set group's stems by role (else slot); a phased macro's: "long lead mid pad,fx"; a pick's:
// "pad>lead>kick" (order) or "pad,lead" (together)
~ce.macroCallText = { |self, name| var cols = self.track !? { |t| t[\columns] } ? (), phased = self.macroIsPhased(name);
	var pick = self.macroPickOf(name), who = { |g, sep| g.collect { |s| cols[s] !? { |c| c[\stem][\meta][\role] } ? s }.join(sep) };
	if(pick.notNil) { who.((self.macroConfigOf(name)[\groups] ? [[]])[0] ? [], if(pick == \order) { ">" } { "," }) } {
	(self.macroConfigOf(name)[\groups] ? []).collect { |g, i| if(g.notEmpty) {
		"% %".format(if(phased) { ["long", "mid", "short"][i] } { i + 1 }, who.(g, ",")) } }.reject(_.isNil).join(" ") } };
// the steps of a run due by 16th k
~ce.macroDue = { |self, run, k, send|
	run.todo.copy.do { |x| if(x[0] <= k) { run.todo.remove(x);
		x[3] !? { |ev| run.todo.add([x[0] + (ev * 16).round.asInteger, x[1], x[2] + ev, ev]) };
		self.macroAct(run, x[1], x[0], send) } } };
// one 16th (from ~ce.bindTick, before the bindings run): due steps, natural ends
~ce.macroTick = { |self, k, send|
	self.macroRuns.copy.do { |run|
		if(run.state == \wait and: { k >= run.startK }) { run.state = \run; self.macroChanged; self.ruleEmit('macro-start', run.name) };
		self.macroDue(run, k, send);
		if(run.endK.notNil and: { k == (run.endK - 1) } and: { run.def[\end] == "return" }) { self.macroUndoMix(run) };
		if(run.endK.notNil and: { k >= run.endK }) { self.macroEnd(run, send, true) } };
	// the colours travel: the bank buttons every 8th, the web view every beat
	if(k.even and: { self.macroRuns.notEmpty }) { self.macroLeds };
	if(k % 16 == 0 and: { self.macroRuns.any { |r| r.state == \run and: { r.endK.notNil } } }) { self.macroChanged };
	if(k % 4 == 0 and: { self.macroRuns.notEmpty }) { self.macroUi } };
~ce.macroRunning = { |self, name| self.macroRuns.detect { |r| r.name == name.asSymbol } };
// a macro started, began or ended: the LCs' bank buttons and screens, the web view
~ce.macroChanged = { |self|
	self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on and: { st.surf.notNil } and: { (st.surf[\layer] ? 0) > 0 }) {
		self.surfLeds(uid); self.surfScreen(st) } };
	self.macroUi };
// macroChanged at most every 0.1 s: a knob sends a message per step, and the web view's banks take ms to build
~ce.macroChangedSoon = { |self|
	if(self.macroSoon != true) { self.macroSoon = true;
		SystemClock.sched(0.1, { self.macroSoon = false; self.macroChanged; nil }) } };
~ce.macroLeds = { |self| self.lcDaw.do { |st| var s = st.surf;
	if(st.state == \on and: { s.notNil } and: { (s[\layer] ? 0) > 0 } and: { [\play, \browse].includes(s.context) } and: { self.surfOn }) {
		self.surfBankLeds(st, s) } } };
// the web view: the banks (each button's macro, label, intent and colour now) and the running macros
~ce.macroUi = { |self| var hex = { |c| "#" ++ c.collect { |x| (x * 2).clip(0, 255).asInteger.asHexString(2) }.join };
	self.uiSend('/ce/macros', self.toJSON((
		banks: ((self.macroBanks ? []).copy.extend((self.surfKnobsLayer - 1) * 2, nil ! 16)
			++ [1, 2].collect { |mode| self.surfKnobsBank(mode) }).collect { |b| b.collect { |n|
			var m = n !? { self.macros !? { |x| x[n] } }, r;
			case
			{ n == self.macroSwapName } { (id: n.asString, label: "Swap", swap: true, colour: hex.(self.surfColours[\swap][1]),
				from: hex.(self.surfColours[\swap][1]), state: "") }
			{ n == self.macroLfoName } { var c = self.surfColours[\lfo][1];
				(id: n.asString, label: "LFO", lfo: true, colour: hex.(c), from: hex.(c), state: "") }
			{ n.isString } { var c = self.surfColours[\plain][1];
				(id: n, label: n, knob: true, colour: hex.(c), from: hex.(c), state: "") }
			{
				m !? { r = self.macroRunning(n);
					(id: n.asString, label: m[\name], intent: m[\intent], colour: hex.(self.macroRgb(m, r)),
						from: hex.(self.macroIntentOf(m).from), state: r !? { |x| x.state.asString } ? "",
						bar: if(r.notNil and: { r.state == \run }) { self.macroBarText(r) } { "" },
						length: self.macroConfigLength(n) ? 0, intensity: self.macroConfigIntensity(n),
						every: self.macroConfigEvery(n) ? 0, cue: self.macroConfigCue(n) ? 0,
						fade: self.macroConfigFade(n)) } } } },
		pages: (self.macroPageNames ? []).copy.extend(self.surfKnobsLayer - 1, nil) ++ [self.surfKnobsName],
		glide: self.macroGlide,
		running: self.macroRuns.collect { |r| r.name.asString }))) };
)
