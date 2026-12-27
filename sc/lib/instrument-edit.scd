// Stable LC column controls. Holding a pad narrows its own column and exposes six more controls to its right.
(
~ce.instEditGroups = ["Voice", "Sound", "Motion"];
~ce.instEditRows = [[\density, \variation, \tone], [\trim, \length, \space], [\cluster, \depth, \rate]];
~ce.instEditLabels = (tone: "Tone", length: "Length", space: "Space", density: "Density", variation: "Variation",
	cluster: "Cluster", trim: "Trim", depth: "Depth", rate: "Rate", brightness: "Brightness", complexity: "Complexity");
// Held layout for instruments that opt in. Each inner array is one physical LC row.
~ce.instPerformanceRows = [
	[\steps, \pulses, \cycle, \division, \repeats, \repeatSpacing, \voicing, \register],
	[\velocity, \accent, \gateLength, \swing, \pitch, \loopLength, \routing, \random]
];
~ce.instPerformanceShift = [
	[nil, \rotate, \cycleCount, nil, \repeatRamp, \repeatPace, \style, \phrase],
	[\chance, \groove, nil, \timing, \harmony, \quantize, \output, \randomRate]
];
~ce.instSoundKeys = [\tone, \decay, \variation, \cluster, \panSpeed, \panDepth, \depth, \rate];
~ce.instPanKeys = [\pan, \panSpeed, \panDepth];
~ce.instPerformanceLabels = (steps: "Steps", pulses: "Pulses", rotate: "Rotate", cycle: "Cycle",
	division: "Div", repeats: "Repeats", repeatSpacing: "Time", repeatRamp: "Ramp", repeatPace: "Pace",
	voicing: "Voice", register: "Range", velocity: "Vel", chance: "Chance", accent: "Accent",
	gateLength: "Gate", swing: "Timing", timing: "Nudge", pitch: "Pitch", loopLength: "Length",
	routing: "Channel", random: "Random", cycleCount: "Cycles", style: "Style", phrase: "Phrase",
	groove: "Groove", harmony: "Harmony", quantize: "Quant", output: "Out", randomRate: "Rate",
	pan: "Pan", panSpeed: "Pan Rate", panDepth: "Pan Amt", space: "Reverb", volume: "Volume", decay: "Decay");
~ce.instVariantId = { |self, v| if(v[\pad].notNil) { ("pad." ++ v[\pad]).asSymbol } { ("slot." ++ v[\slot]).asSymbol } };
~ce.instVolumeId = { |self, v| self.patchParamId(self.instVariantId(v), \volume) };
// a Volume knob's level: silent at 0, 1 in the middle, + 3 dB at the top
~ce.instVolumeLevel = { |self, x| if(x <= 0.5) { x * 2 } { ((x - 0.5) * 6).dbamp } };
~ce.instRegisterPerformanceParams = { |self, v|
	var id = self.instVolumeId(v);
	self.patchParams[id] = (key: \volume, start: 0.5, apply: { |x, send|
		v[\level] = self.instVolumeLevel(x);
		self.instLevels(self.track.inst.columns[v[\ci]], send);
		self.releasePickup(("drum." ++ id).asSymbol);
		self.drumFeedback
	});
	self.patchValues[id] = 0.5;
	if(v[\kickActivity]) {
		var activity = self.patchParamId(self.instVariantId(v), \activity);
		self.patchParams[activity] = (key: \activity, start: 0.5, apply: { self.drumFeedback });
		self.patchValues[activity] = 0.5
	};
	if(v[\complexity]) { var cx = self.patchParamId(self.instVariantId(v), \complexity);
		self.patchParams[cx] = (key: \complexity, start: 0.35, apply: { });
		self.patchValues[cx] = 0.35
	};
	if(v[\fill]) { var fill = self.instFillId(v);
		self.patchParams[fill] = (key: \complexity, start: 0, apply: { });
		self.patchValues[fill] = 0
	}
};
// the pattern a sound plays at 16th k (nil without a list of patterns)
~ce.instPatternAt = { |self, v, k| var stem = self.instStem(v);
	stem !? { stem[\pats] } !? { |pats| pats[stem[\patLatch].atBar((k / 16).floor)] } };
// The notes of a sound at 16th k as its pattern in the instrument file shapes them: "db" the pattern's level against the
// others; "joins": per 16th of the bar (32 entries: of two bars) the Complexity from which it plays (the line is written in full, a low Complexity
// leaves notes out), "accents": per 16th how hard. Such a pattern gets no repeats from instFill: it has its own roll.
~ce.instPatternShape = { |self, v, k, notes| var pat = self.instPatternAt(v, k), at = { |xs| xs[(k % xs.size).asInteger] }, g;
	if(pat.isNil or: { pat[\db].isNil and: { pat[\joins].isNil } and: { pat[\accents].isNil } }) { notes } {
		g = (pat[\db] ? 0).dbamp * (pat[\accents] !? { |a| at.(a) } ? 1);
		if(pat[\joins].notNil and: { at.(pat[\joins]) > self.instFillAt(v) }) { notes.reject(self.isHit(_)) } {
			notes.collect { |n| if(self.isHit(n)) { n.copy.put(\amp, (n[\amp] ? 1) * g) } { n } } } } };
~ce.isHit = { |self, n| n.isKindOf(Dictionary) and: { n[\instrument].notNil } };
// the Complexity a sound with a "fill" plays at: its own (true) or its stem's ("more")
~ce.instFillAt = { |self, v| if(v[\fill].not) { self.instSharedControl(v, \complexity) !? { |ctl| self.instControlValue(ctl) } ? 0 } {
	self.patchValues[self.instFillId(v)] ? 0 } };
// A sound without a Complexity of its own ("fill": true in the instrument file) gets one here: the higher it is, the more
// 16ths join in, in the order below. An empty 16th repeats the sound's last hit, softer and short, in the same bar or as
// long as that hit is held (a held chord becomes a rhythm); a 16th that has a short hit adds an octave a 32nd later.
// "fill": "more": a sound with a Complexity of its own does both by the same knob; with a "reach" its repeats go on into
// the next bar, on that bar's chord, and fade; a chord goes on as its lowest note.
// Only a sound that is on: the silent ones play on muted, and their extra notes would only load the sound server.
~ce.instFillId = { |self, v| self.patchParamId(self.instVariantId(v), \complexity) };
~ce.instFillFrom = [1, 0.8, 0.45, 0.65, 0.95, 0.75, 0.2, 0.5, 1, 0.7, 0.4, 0.3, 0.9, 0.6, 0.1, 0.55];
~ce.instFill = { |self, v, k, notes|
	var reach = v[\fillReach], x = self.instFillAt(v);
	var joins = self.instOn(v) and: { x >= self.instFillFrom[(k % 16).asInteger] }, extra = [];
	var hits = notes.select { |n| n[\instrument].notNil }, last = v[\lastHit], held = { |n| n[\hold] ? 1 };
	if(hits.notEmpty) {
		// the sound's own quiet ghost notes are not what gets repeated
		var peak = hits.collect { |n| n[\amp] ? 1 }.maxItem;
		if(reach.isNil or: { last.isNil } or: { peak >= (0.6 * last[\peak]) } or: { (k - last[\k]) > 16 }) {
			v[\lastHit] = (k: k, notes: if(reach.isNil) { hits } { self.instLowest(hits) }, peak: peak) };
		if(joins) { extra = hits.select { |n| n[\freq].notNil and: { reach.isNil or: { (n[\midi] ? 0) < 60 } } and: { held.(n) <= 1 } }.collect { |n|
			var up = n.copy.putAll((freq: n[\freq] * 2, amp: (n[\amp] ? 1) * 0.35, at: (n[\at] ? 0) + 0.5, hold: held.(n) * 0.5));
			n[\midi] !? { |m| up[\midi] = m + 12 }; up } }
	} {
		if(joins and: { last.notNil } and: { self.track.breakAt((k / 16).floor).not }) {
			var gap = k - last[\k], sameBar = (k / 16).floor == (last[\k] / 16).floor;
			var on = (reach ? 0) > 0 and: { gap <= reach }, moved = if(on and: { sameBar.not }) { self.instRootMove(last[\k], k) } { 0 };
			extra = last[\notes].select { |n| gap > 0 and: { sameBar or: { on } or: { gap < held.(n) } } }.collect { |n|
				var again = n.copy.putAll((amp: (n[\amp] ? 1) * 0.5 * if(on) { 1 - (gap / 32) } { 1 }, hold: held.(n).min(1)));
				if(held.(n) > 1 and: { n[\a].notNil }) { again.putAll((a: 0.005, d: 0.15, s: 0, r: 0.08)) };
				if(moved != 0 and: { n[\freq].notNil }) { again[\freq] = n[\freq] * moved.midiratio;
					n[\midi] !? { |m| again[\midi] = m + moved } };
				again } }
	};
	notes ++ extra
};
// the notes of a hit on its lowest pitch, with the octave above it: a chord is repeated as one note
~ce.instLowest = { |self, notes| var low = notes.collect { |n| n[\midi] }.reject(_.isNil).minItem;
	if(low.isNil) { notes } { notes.select { |n| var up = ((n[\midi] ? low) - low).round(1); up == 0 or: { up == 12 } } } };
// how far the chord root moves from one 16th to another, in semitones
~ce.instRootMove = { |self, from, to| var t = self.track, frame = t[\frame];
	var root = { |k| var bar = (k / 16).floor; frame.degMidi(frame.rootAt(t, bar), 2, t.chapterAt(bar)) };
	if(frame[\rootAt].isNil or: { frame[\degMidi].isNil }) { 0 } { root.(to) - root.(from) } };
~ce.instPerformanceControl = { |self, v, key|
	var stem = self.instStem(v), profile = v[\seqProfile];
	case
	{ key == \volume } { (param: self.instVolumeId(v)) }
	{ key == \cycle and: { stem.notNil and: { profile.notNil } } } { (cycle: stem) }
	// a sequenced kick keeps its Activity (the pickups); its Pulses are the sequencer's
	{ key == \activity and: { v[\kickActivity] and: { self.track[\seqGrid] == true } } } {
		(param: self.patchParamId(self.instVariantId(v), \activity), label: "Activity") }
	{ profile.notNil and: { self.performSeqEditKeys.includes(key) } and: {
		[\gateLength, \pitch].includes(key).not or: { [\bass, \sub].includes(profile) } } } {
		(seq: stem, key: key) }
	{ [\activity, \pulses].includes(key) and: { v[\kickActivity] } } {
		(param: self.patchParamId(self.instVariantId(v), \activity), label: "Activity") }
	{ [\activity, \pulses].includes(key) } { self.instControlOf(v, \density) !? { |ctl| ctl.put(\label, "Activity") } }
	{ self.instPanKeys.includes(key) } {
		var lane = self.track.livePatches.detect { |patch| v[\pad].notNil and: { patch[\lane] == ("n" ++ v[\pad]).asSymbol } };
		lane !? { (param: self.patchParamId(lane[\id], (pan: \pan, panSpeed: \speed, panDepth: \strength)[key]),
			panLfo: if(key != \pan) { lane[\id] }) } }
	{ key == \decay } { self.instControlOf(v, \decay) ?? { self.instControlOf(v, \length) !? { |ctl| ctl.put(\label, "Length") } } }
	{ key == \space } { self.instControlOf(v, key) }
	{ key == \variation and: { profile.notNil } } { self.instControlOf(v, key) !? { |ctl| ctl.put(\label, "Humanize") } }
	{ self.instSoundKeys.includes(key) } { self.instControlOf(v, key) }
};
~ce.instEditAliases = (Brightness: \tone, Cutoff: \tone, Tone: \tone, Length: \length, Decay: \length, Release: \length,
	Reverb: \space, Space: \space, Rate: \density, Density: \density, Variation: \variation, Cluster: \cluster, Complexity: \complexity);
~ce.instEditable = { |self, track, v| track[\columnMix] or: { v[\edit].notNil } };
~ce.instEditColumn = { |self, n| (self.track.inst[\editing] !? { |p| p[\columns].includes(n) }) ? false };
~ce.instEditBank = { |self, n| self.track.inst[\editing][\columns].indexOf(n) };
~ce.instEditGroup = { |self, n|
	if(self.track[\performanceLayout]) { self.track.inst[\editing][\variant][\name] } { self.instEditGroups[self.instEditBank(n)] } };
~ce.instEditKey = { |self, n, k|
	if(self.track[\performanceLayout]) {
		if(k == 3) { self.track.inst[\editing][\soundKeys][n - 1] } {
			var alt = if(self.track.inst[\shift] == true) { self.instPerformanceShift[k - 1][n - 1] };
			alt ? self.instPerformanceRows[k - 1][n - 1]
		}
	} { self.instEditRows[self.instEditBank(n)][k - 1] }
};

// Keep the first three sound positions stable. The remaining slots hold that stem's controls.
~ce.instPerformanceSoundKeys = { |self, v|
	[\volume, \space, \pan] ++ self.instSoundKeys.select { |key| self.instPerformanceControl(v, key).notNil }.keep(5)
};

// Bind to an existing stem knob, a pad voice's own knob, or a motion control declared by its frame.
~ce.instControlOf = { |self, v, key|
	var binding = (v[\edit] ? ())[key] !? (_.asSymbol), own = [\k1, \k2, \k3].indexOf(binding), cc;
	case
	{ key == \trim and: { self.track[\columnMix] } } { (trim: v) }
	{ own.notNil and: { v[\pad].notNil } } { (pad: v[\pad], knob: self.instPadKnobs[\own][own]) }
	{ cc = if(own.notNil) { self.slotCCs(v[\slot])[binding] } { (self.track.frame[\textureEditCcs] ? ())[binding] };
		// an endless knob is a wheel of sounds: it keeps its own name in every layout
		if(cc.notNil) { if(own.notNil and: { self.endless.includes(cc) }) {
			(cc: cc, label: self.instStem(v)[\stem][\controls][binding][\label]) } { (cc: cc) } } }
};
~ce.instControlValue = { |self, ctl| case
	{ ctl[\param].notNil } { self.patchValues[ctl[\param]] }
	{ ctl[\cycle].notNil } { var state = self.performSeqState(ctl[\cycle]);
		var place = state[\browsing] ? state[\wantedVariant] ? state[\variant] ? 0;
		// a bank: the knob goes through the places that hold a pattern
		if(state[\bank] == true) { var used = self.seqBankUsed(ctl[\cycle]);
			(used.indexOf(place) ? 0) / (used.size - 1).max(1) } { place / 3 } }
	{ ctl[\seq].notNil } { self.performSeqEditValue(ctl[\seq], ctl[\key]) }
	{ ctl[\trim].notNil } { ctl[\trim][\level] }
	{ ctl[\pad].notNil } { self.lkPadValue(ctl[\pad], ctl[\knob]) }
	{ self.val(ctl[\cc]) } };
~ce.instWriteControl = { |self, ctl, value, send| case
	{ ctl[\param].notNil } {
		if(ctl[\panLfo].notNil) {
			self.setPatchParam(self.patchParamId(ctl[\panLfo], \destination), 0, send);
			self.setPatchParam(self.patchParamId(ctl[\panLfo], \enabled), 1, send)
		};
		self.setPatchParam(ctl[\param], value, send)
	}
	{ ctl[\cycle].notNil } {
		// a bank only shows the pattern: Send applies it (instrument-grid.scd)
		if(self.performSeqState(ctl[\cycle])[\bank] == true) { var used = self.seqBankUsed(ctl[\cycle]);
			self.seqBankBrowse(ctl[\cycle], used[(value * (used.size - 1)).round.asInteger])
		} { self.performSeqSelectVariation(ctl[\cycle], (value * 3).round.asInteger) };
		self.lpRepaint }
	{ ctl[\seq].notNil } { self.performSeqEdit(ctl[\seq], ctl[\key], value); self.lpRepaint; self.drumFeedback }
	{ ctl[\trim].notNil } { var v = ctl[\trim]; v[\level] = value; self.instLevels(self.track.inst.columns[v[\ci]], send) }
	{ ctl[\pad].notNil } { self.setLkPadValue(ctl[\pad], ctl[\knob], value, send) }
	{ self.setCC(ctl[\cc], value, send) } };
~ce.instEditControl = { |self, n, k|
	var v = self.track.inst[\editing][\variant], key = self.instEditKey(n, k);
	if(self.track[\performanceLayout]) { self.instPerformanceControl(v, key) } { self.instControlOf(v, key) }
};
~ce.instEditName = { |self, n, k|
	var ctl = self.instEditControl(n, k), key = self.instEditKey(n, k);
	if(self.track[\performanceLayout]) {
		(ctl !? { ctl[\label] }) ? self.instPerformanceLabels[key] ? self.instEditLabels[key] ? "-"
	} { ctl !? { self.instEditLabels[key] } ? "-" }
};
~ce.instEditValue = { |self, n, k| self.instEditControl(n, k) !? { |ctl| self.instControlValue(ctl) } ? 0 };
~ce.instEditTurn = { |self, n, k, value, send| self.instEditControl(n, k) !? { |ctl| self.instWriteControl(ctl, value, send) } };

~ce.instColumnStart = { |self, c|
	c[\level] = 0;
	c[\variants].do { |v|
		v[\level] = 1;
		v[\edit] = (v[\edit] ? ()).copy;
		[\k1, \k2, \k3].do { |knob, i| var name = self.instOwnName(v, i + 1).asSymbol;
			var key = if(self.track[\performanceLayout] and: { name == \Decay }) { \decay } { self.instEditAliases[name] };
			key !? { v[\edit][key] = v[\edit][key] ? knob } };
		v[\pad] !? { |pad| self.lkPadSet[pad] = (self.lkPadSet[pad] ? ()).put(1, 0.8) }
	};
	c[\controls] = c[\knobBind] !? { |bind| bind.collect { |b|
		if(b[\none].notNil) { [] } { if(b[\all].notNil) { c[\variants].reject { |v| b[\seq].asString == "false" and: { v[\seqProfile].notNil } }
			.collect { |v| self.instSharedControl(v, b[\all].asSymbol) }.reject(_.isNil) } {
			[self.instBoundControl(c, b)] } } } }
		?? { self.instEditRows[0].collect { |key| c[\variants].collect { |v| self.instControlOf(v, key) }.reject(_.isNil) } };
	c[\knobs] = c[\controls].collect { |controls| controls.first !? { |ctl| self.instControlValue(ctl) } ? 0 }
};
// A sound's own control for a job a whole column shares (all: brightness | complexity | …), nil without one: a sequenced
// sound's Complexity is its Density
~ce.instSharedControl = { |self, v, job| case
	{ job == \brightness } { self.instControlOf(v, \tone) }
	{ job == \complexity and: { v[\fill] } } { (param: self.instFillId(v)) }
	{ job == \complexity and: { v[\complexity] } } { (param: self.patchParamId(self.instVariantId(v), \complexity)) }
	{ job == \complexity and: { v[\seqProfile].notNil } } { self.instControlOf(v, \density) }
	{ self.instControlOf(v, job) } };
// The control of one entry of a column's "knobs" (the instrument file): a wheel of variants, a variant's Volume, or a
// stem's knob under its own name
~ce.instBoundControl = { |self, c, b| var slot = b[\slot] !? (_.asSymbol), key = (b[\key] ? "").asSymbol;
	case
	{ b[\wheel].notNil } { (param: self.patchParamId("column." ++ c[\n], \wheel), label: b[\label] ? "Wheel", endless: true) }
	{ b[\echo].notNil } { (param: self.patchParamId("column." ++ c[\n], \echo), label: b[\label] ? "Echo") }
	{ b[\blend].notNil } { (param: self.patchParamId("column." ++ c[\n], \blend), label: b[\label] ? "Blend") }
	{ key == \volume } { (param: self.instVolumeId(self.track.inst.bySlot[slot]), label: b[\label] ? "Volume") }
	{ (cc: self.slotCCs(slot)[key], label: self.instStem(self.track.inst.bySlot[slot])[\stem][\controls][key][\label]) } };
// A column's echo: every sound's strip sends into its orbit's echo, x = 0 none ... 1 full, at once also on sounding notes.
// A slot stem's send is the state bus its Strip page moves too (the last move wins); fx stems and pad voices: the strip.
~ce.instEcho = { |self, c, x, send| c[\variants].do { |v| self.instEchoOf(v, x, send) } };
~ce.instEchoOf = { |self, v, x, send| var stem = self.instStem(v), state = stem !? { stem.stateName(\sEcho) };
	if(state.notNil and: { self.stateBus[state].notNil }) { self.setState(state, x, send) } {
		var strips = (self.stripNode ? ())[if(stem.notNil) { stem[\stemName] } { \lk }] ? ();
		if(stem.notNil) { strips = strips.values } { strips = [strips[("n" ++ v[\pad]).asSymbol]].reject(_.isNil) };
		strips.do { |id| send.([\n_set, id, \sEcho, x]) } } };
// After the volume parameters exist: a wheel's own parameter, and the entries' start values. A wheel of variants
// (wheel: [slots]) crossfades their levels: off at 0 (= 100 %), then each variant at an equal distance.
~ce.instBindStart = { |self, c| (c[\knobBind] ? []).do { |b, i|
	// a job of the whole column with a start: every sound begins there, and the knob shows it
	if(b[\all].notNil and: { b[\start].notNil }) { var start = b[\start].asFloat;
		c[\knobs][i] = start;
		c[\controls][i].do { |ctl| ctl[\param] !? { |id| self.patchParams[id][\start] = start; self.patchValues[id] = start } } };
	if(b[\all].isNil and: { b[\none].isNil }) { var id = c[\controls][i][0][\param], start = b[\start] !? (_.asFloat);
	b[\wheel] !? { |slots| var variants = slots.collect { |s| self.track.inst.bySlot[s.asSymbol] };
		var set = { |x| self.wheelLevels(x, slots.size + 1).do { |lv, k| variants[k][\wheel] = lv } };
		start = start ? 0; set.(start);
		self.patchParams[id] = (key: \wheel, start: start, apply: { |x, send| set.(x); self.instLevels(c, send) }) };
	// a sound and its twin: 0 = the sound, the middle = both in full, 1 = the twin
	b[\blend] !? { |slot| var v = self.track.inst.bySlot[slot.asSymbol];
		var set = { |x| v[\wheel] = ((1 - x) * 2).min(1); v[\twinWheel] = (x * 2).min(1) };
		start = start ? 0; set.(start);
		self.patchParams[id] = (key: \blend, start: start, apply: { |x, send| set.(x); self.instLevels(c, send) }) };
	b[\echo] !? { start = start ? 0;
		self.patchParams[id] = (key: \echo, start: start, apply: { |x, send| self.instEcho(c, x, send) }) };
	if(start.notNil and: { id.notNil }) {
		self.patchParams[id][\start] = start; self.patchValues[id] = start;
		if(b[\slot].notNil) { self.track.inst.bySlot[b[\slot].asSymbol][\level] = self.instVolumeLevel(start) } } } } };
// the stems' own knobs behind a shared knob with a start, sent when the track starts (before the start's own values)
~ce.instSharedStarts = { |self, send| self.track.inst.columns.do { |c| (c[\knobBind] ? []).do { |b, i|
	if(b[\all].notNil and: { b[\start].notNil }) { c[\controls][i].do { |ctl|
		ctl[\cc] !? { |cc| self.setCC(cc, b[\start].asFloat, send) } } } } } };
~ce.instColumnShape = { |self, c| var stem = self.instShapeStem(c);
	if(stem.notNil and: { self.performSeqShapeActive(stem) }) { stem } };
~ce.instColumnName = { |self, c, k| case
	{ self.instColumnShape(c).notNil } { ["Steps", "Pulses", "Rotate"][k - 1] }
	{ c[\knobBind].notNil } { var all = c[\knobBind][k - 1][\all], controls = c[\controls][k - 1];
		case { controls.isEmpty } { "-" } { all.isNil } { controls[0][\label] } { self.instEditLabels[all.asSymbol] } }
	{ c[\controls][k - 1].notEmpty } { self.instEditLabels[self.instEditRows[0][k - 1]] }
	{ "-" } };
// new sounds of the pattern feedback have knob values of their own (feedback-sounds.scd): the pad pressed last
~ce.instColumnValue = { |self, c, k| c[\focus] !? { |v| v[\guest] } !? { |guest| self.feedbackJobs(c[\focus])[k - 1] !? { |job| guest[\knobs][job] } }
	?? { self.instOwnValue(c, k) } };
~ce.instOwnValue = { |self, c, k| var controls = c[\controls][k - 1];
	if(controls.size == 1) { self.instControlValue(controls[0]) } { c[\knobs][k - 1] } };
// the control that the LC knob with CC num turns right now, alone (nil: none, or several at once)
~ce.instKnobTarget = { |self, num| var inst = self.track !? { |t| t[\inst] }, n = (num - 13) % 8 + 1, k = (num - 13) div: 8 + 1;
	if(inst.notNil and: { num >= 13 } and: { num <= 36 }) { var c = inst.columns[n - 1], controls = c[\controls];
		case
		{ n == 1 and: { self.instBankMode } } { nil }
		{ self.instEditColumn(n) } { self.instEditControl(n, k) }
		{ controls.isNil or: { self.instColumnShape(c).notNil } } { nil }
		{ controls[k - 1].size == 1 } { controls[k - 1][0] } } };
~ce.instColumnTurn = { |self, c, k, value, send|
	if(self.instColumnShape(c).notNil or: { self.feedbackTurnKnob(c, k, value, send).not }) { self.instOwnTurn(c, k, value, send) } };
~ce.instOwnTurn = { |self, c, k, value, send| var shape = self.instColumnShape(c), controls = c[\controls][k - 1];
	if(shape.notNil) { if(self.performSeqShapeKnob(shape, k, value)) { self.lpRepaint; self.uiPush } } {
		// sounds that began at the same place follow the knob itself, others move by the same turn and keep their distance
		var delta = value - c[\knobs][k - 1], follow = controls.size == 1 or: {
			(c[\knobBind] ? [])[k - 1] !? { |b| b[\all].notNil and: { b[\start].notNil } } ? false };
		controls.do { |ctl| self.instWriteControl(ctl, if(follow) { value } {
			(self.instControlValue(ctl) + delta).clip(0, 1) }, send) };
		c[\knobs][k - 1] = value
	}
};
~ce.instPlayValues = { |self, c|
	if(c[\n] == 8 and: { self.instGlobalCCs.notNil }) {
		self.instGlobalCCs.collect { |cc| self.val(cc) } ++ [self.val(12)]
	} { if(self.track[\columnMix]) {
		var shape = self.instColumnShape(c);
		var knobs = if(shape.notNil) { var s = self.performSeqShapeValues(shape); [(s[0] - 1) / 15, s[1] / 16, s[2] / 15] }
			{ (1..3).collect { |k| self.instColumnValue(c, k) } };
		knobs ++ [c[\level]]
	} { self.instValues(self.instLast(c)) } }
};
~ce.instDisplayValues = { |self, c| var values = self.instPlayValues(c);
	case
	{ c[\n] == 1 and: { self.instBankMode } } {
		self.bankKnobs.collect { |key| self.bankValue(self.lfoBank[\selected], key) } ++ [values[3]] }
	{ self.instEditColumn(c[\n]) } { (1..3).collect { |k| self.instEditValue(c[\n], k) } ++ [values[3]] }
	{ values }
};

// Refresh only the borrowed knobs. The faders and pickup stay where they are.
~ce.instEditRefresh = { |self, columns|
	var send = self.instSend;
	self.instQuiet = true;
	protect { columns.do { |n| var values = self.instDisplayValues(self.track.inst.columns[n - 1]);
		(1..3).do { |k| self.setCC(self.instKnobCC(n, k), values[k - 1], send) }
	} } { self.instQuiet = false };
	columns.do { |n| self.instLcNames(n) };
	self.lpRepaint;
	self.uiPush
};
~ce.instBeginEdit = { |self, track, held, press|
	if((self.track === track) and: { held[press[\note]] === press } and: { self.instBankMode.not }) {
		var variant = press[\variant], edit = track.inst[\editing];
		if(self.instSeqMode) {
			press[\edited] = true;
			self.instSeqFocus(track, variant)
		} {
			if(edit.isNil or: { edit[\sticky] == true }) {
				press[\columns] = if(track[\performanceLayout]) { (1..8) } {
					(0..2).collect { |i| ((variant[\ci] + i) % 7) + 1 } };
				press[\soundKeys] = if(track[\performanceLayout]) { self.instPerformanceSoundKeys(variant) };
				press[\edited] = true;
				track.inst[\editing] = press;
				self.instEditRefresh(press[\columns])
			}
		}
	}
};
~ce.instEndEdit = { |self, track, press|
	if(track.inst[\editing] === press) { track.inst.removeAt(\editing); self.instEditRefresh(press[\columns]) }
};
)
