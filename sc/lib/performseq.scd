// Rehearsal sequencer: build one bar of hits, then read it a 16th at a time.
// A density threshold of zero protects a hit. Thresholds up to 0.5 are the authored motif;
// thresholds above 0.5 add ghosts. Each row is [step, threshold, degree, velocity, hold, offset], for hats also
// [shaker, decay]: the shaker's velocity relative to the hat's (0 = none), the open hat's decay in seconds.
(
~ce.performSeqProfiles = (
	// patterns: the profile per pattern of the stem's button 1 (a stem with one pattern plays the first)
	hat: (seed: 19, variation: 1, patterns: [\hat, \hatGroove, \hatSparse, \hatOffbeat], hits: [
		[1, 0.74, 0, 0.22, 1, 0.06], [2, 0, 0, 0.58, 1, 0], [3, 0.91, 0, 0.27, 1, 0.10],
		[4, 0.42, 0, 0.34, 1, 0], [5, 0.84, 0, 0.22, 1, 0.06], [6, 0, 0, 0.71, 1, 0],
		[7, 0.62, 0, 0.28, 1, 0.10], [9, 0.81, 0, 0.25, 1, 0.06], [10, 0, 0, 0.57, 1, 0],
		[11, 0.96, 0, 0.23, 1, 0.10], [12, 0.26, 0, 0.39, 1, 0], [13, 0.89, 0, 0.26, 1, 0.06],
		[14, 0, 0, 0.74, 1, 0], [15, 0.54, 0, 0.34, 1, 0.12]
	]),
	// 019-lsd-opus's Groove (clap909/tops.scd): 16th hats with a strong, longer off-beat, the last 16th of a beat late,
	// and a syncopated shaker on 3, 6, 10, 11, 14. All of it plays from the default Density on.
	hatGroove: (seed: 19, variation: 1, hits: [0, 4, 8, 12].collect { |q| [
		[q, 0.15, 0, 0.40, 1, 0, 0, 0.07], [q + 1, 0.42, 0, 0.20, 1, 0, 0, 0.07],
		[q + 2, 0, 0, 0.72, 2, 0, [0, 1.25, 0.7, 1.25][q div: 4], 0.17],
		[q + 3, 0.28, 0, 0.26, 1, 0.12, [1.9, 0, 1.9, 0][q div: 4], 0.07]] }.flatten(1)),
	hatOffbeat: (seed: 19, variation: 1, hits: [
		[2, 0, 0, 0.68, 1, 0], [6, 0, 0, 0.74, 1, 0], [10, 0, 0, 0.68, 1, 0], [14, 0, 0, 0.76, 1, 0],
		[15, 0.60, 0, 0.30, 1, 0.12], [7, 0.70, 0, 0.28, 1, 0.12], [3, 0.82, 0, 0.24, 1, 0.12], [11, 0.90, 0, 0.26, 1, 0.12]
	]),
	hatSparse: (seed: 19, variation: 1, hits: [
		[2, 0.62, 0, 0.40, 1, 0], [3, 0.90, 0, 0.22, 1, 0.10], [6, 0, 0, 0.70, 1, 0], [10, 0.72, 0, 0.40, 1, 0],
		[11, 0.40, 0, 0.32, 1, 0.12], [14, 0, 0, 0.74, 1, 0], [15, 0.84, 0, 0.26, 1, 0.12]
	]),
	bass: (seed: 37, variation: 0.5, hits: [
		[1, 0.79, 0, 0.46, 0.60, 0.02], [2, 0, 0, 0.80, 0.90, 0], [3, 0.70, 0, 0.47, 0.57, 0.03],
		[5, 0.83, 4, 0.46, 0.58, 0.02], [6, 0.25, 0, 0.74, 0.80, 0], [7, 0.93, 0, 0.48, 0.58, 0.03],
		[9, 0.85, 0, 0.51, 0.60, 0.04], [10, 0, 4, 0.79, 0.85, 0], [11, 0.71, 0, 0.48, 0.58, 0.03],
		[13, 0.96, 4, 0.46, 0.58, 0.02], [14, 0.44, 0, 0.73, 0.75, 0], [15, 0.56, 4, 0.52, 0.49, 0.06]
	])
);

// the profile that plays in a bar: the one of the pattern button 1 chose, or of a captured recipe's own pattern
~ce.performSeqPattern = { |self, col, bar| col[\patLatch] !? { |l| l.atBar(bar) } ? 0 };
~ce.performSeqPatternProfile = { |self, col, profile, bar, pattern| self.performSeqProfiles[profile][\patterns] !? { |ps|
	ps.clipAt(pattern ?? { self.performSeqPattern(col, bar) }) } ? profile };
~ce.performSeqPhrase = { |self, profile, bar, density, variation|
	var phrase = Array.fill(16, { [] });
	var p = if(profile.isKindOf(Symbol)) { self.performSeqProfiles[profile] } { profile };
	var amount = variation * p[\variation];
	p[\hits].do { |row|
		var step = row[0];
		if(density >= row[1]) {
			var accent = self.hash3(p[\seed], bar, step) - 0.5;
			var timing = self.hash3(p[\seed], bar, step + 16);
			phrase[step] = phrase[step].add((degree: row[2], vel: (row[3] * (1 + (0.32 * amount * accent))).clip(0, 1),
				hold: row[4], at: row[5] + (0.12 * amount * timing), shaker: row[6], decay: row[7]))
		}
	};
	phrase
};

~ce.performSeqState = { |self, col|
	col[\st][\performSeq] ?? {
		var state = (frozen: false, origin: 0);
		col[\st][\performSeq] = state;
		state
	}
};
~ce.performSeqStatus = { |self, col|
	var state = self.performSeqState(col);
	switch(state[\pending], \freeze, { \freezePending }, \release, { \releasePending }, \reset, { \resetPending },
		{ if(state[\frozen]) { \frozen } { \live } })
};

~ce.performSeqShapeActive = { |self, col| self.performSeqState(col)[\shapeFrom].notNil };
~ce.performSeqShapeValues = { |self, col|
	var state = self.performSeqState(col);
	state[\shapeEdit] ?? { state[\shape] ?? { [16, 5, 0] } }
};
~ce.performSeqShapeStatus = { |self, col|
	var state = self.performSeqState(col);
	case
	{ state[\shapeWanted] == true } { \shapePending }
	{ state[\shapeWanted] == false } { \authoredPending }
	{ state[\shapeEdit].notNil } { \shapeEditPending }
	{ state[\shapeFrom].notNil } { \shape }
	{ \authored }
};
~ce.performSeqShapeToggle = { |self, col|
	var state = self.performSeqState(col);
	state[\shapeWanted] = if(state[\shapeWanted].notNil) { nil } { state[\shapeFrom].isNil }
};
~ce.performSeqShapeKnob = { |self, col, knob, value|
	var state = self.performSeqState(col), prior = self.performSeqShapeValues(col), edit = prior.copy;
	edit[knob - 1] = ((value.clip(0, 1) * [15, 16, 15][knob - 1]).round.asInteger) + if(knob == 1) { 1 } { 0 };
	edit[1] = edit[1].min(edit[0]);
	edit[2] = edit[2].min(edit[0] - 1);
	if(edit != prior) {
		state[\shapeEdit] = if(edit == (state[\shape] ? [16, 5, 0])) { nil } { edit };
		true
	} { false }
};
// Evenly space the chosen pulses across an independent cycle and read the 16 steps of this transport bar.
~ce.performSeqShapePhrase = { |self, bar, from, shape|
	var steps = shape[0], pulses = shape[1], rotate = shape[2];
	Array.fill(16, { |i| var step = ((bar * 16) + i - from - rotate) % steps;
		if((step * pulses) % steps < pulses) {
			[(degree: 0, vel: if(step == 0) { 0.74 } { 0.60 }, hold: 1, at: 0)]
		} { [] } })
};
~ce.performSeqAction = { |self, col, action|
	var state = self.performSeqState(col);
	state[\pending] = switch(action,
		\reset, { \reset },
		\toggle, { if([\freeze, \release].includes(state[\pending])) { nil } {
			if(state[\frozen]) { \release } { \freeze } } },
		{ state[\pending] });
	self.performSeqStatus(col)
};

// The stem's own button 2 also queues Freeze. `update` runs for knobs and faders too, so count only the button edge.
~ce.performSeqButton = { |self, col|
	var state = self.performSeqState(col), down = col.held(\b2);
	if(down and: { state[\buttonDown] != true } and: { state[\bank] != true }) {
		self.performSeqAction(col, \toggle);
		self.lpRepaint;
		self.uiPush
	};
	state[\buttonDown] = down
};

// Each variation stores parameter edits and explicit step edits. Playback reads the draft at the bar line.
~ce.performSeqVariationNames = ["Main", "Sparse", "Lift", "Fill"];
~ce.performSeqEditDefaults = (steps: 1, rotate: 0, repeats: 0, chance: 1, accent: 0.5,
	swing: 0, repeatSpacing: 0.5, gateLength: 0.5, division: 0.5, velocity: 0.5,
	repeatRamp: 0.5, repeatPace: 0.5, timing: 0.5, pitch: 0.5);
~ce.performSeqEditKeys = [\activity, \pulses] ++ ~ce.performSeqEditDefaults.keys.asArray;
~ce.performSeqVariants = { |self, col| var state = self.performSeqState(col);
	if(state[\variants].isNil) { state[\variants] = Array.fill(4, { |i| (preset: i, controls: (), steps: ()) }) };
	state[\variants]
};
~ce.performSeqDraft = { |self, col| var state = self.performSeqState(col);
	state[\draft] ?? { self.performSeqVariants(col)[state[\browsing] ? state[\wantedVariant] ? state[\variant] ? 0] }
};
~ce.performSeqActivity = { |self, col, recipe|
	recipe[\controls][\activity] ?? { if(recipe[\fixed] == true) { 0.5 } {
		(col.knob(\k1) + [0, -0.3, 0.25, 0.4][recipe[\preset]]).clip(0, 1) } }
};
~ce.performSeqEditValue = { |self, col, key|
	var recipe = self.performSeqDraft(col), controls = recipe[\controls];
	case
	{ key == \activity } { self.performSeqActivity(col, recipe) }
	{ key == \pulses } {
		controls[key] ?? {
			var profile = self.track.inst.bySlot[col[\slot]][\seqProfile];
			self.performSeqPreview(col, profile).count(_.notEmpty) / 16
		}
	}
	{ controls[key] ? self.performSeqEditDefaults[key] }
};
~ce.performSeqEdit = { |self, col, key, value|
	// a banked column: heard once it is applied (seqbank.scd)
	if(self.performSeqState(col)[\bank] == true) { self.seqBankEdit(col, { |recipe| recipe[\controls][key] = value }) } {
		self.performSeqDraft(col)[\controls][key] = value;
		self.performSeqState(col)[\redo] = true }
};
~ce.performSeqRecipeCopy = { |self, recipe|
	recipe.copy.put(\controls, recipe[\controls].copy).put(\steps, recipe[\steps].copy)
};
~ce.performSeqSelectVariation = { |self, col, index|
	var state = self.performSeqState(col);
	// a banked column: only places that hold a pattern
	if(state[\bank] == true and: { state[\variants][index].isNil }) {
		index = self.seqBankUsed(col).minItem { |i| (i - index).abs } };
	state[\wantedVariant] = if((state[\variant] ? 0) != index) { index }
};
~ce.performSeqCapture = { |self, col, index|
	var state = self.performSeqState(col);
	state[\playedRecipe] !? { |recipe|
		self.performSeqVariants(col)[index] = self.performSeqRecipeCopy(recipe);
		self.performSeqSelectVariation(col, index)
	}
};
~ce.performSeqRender = { |self, col, profile, bar, recipe, preview = false|
	var state = self.performSeqState(col), controls = self.performSeqEditDefaults.copy.putAll(recipe[\controls]);
	var density = self.performSeqActivity(col, recipe), seedBar = recipe[\seedBar] ? bar;
	var shape = recipe[\shape] ? if(recipe[\captured] != true and: { state[\shapeFrom].notNil }) {
		self.performSeqShapeValues(col) };
	var base, count, rotation, pulses, variation = recipe[\variation] ?? { if(recipe[\fixed] == true) { 0 } { col.knob(\k2) } };
	var repeats = (controls[\repeats] * 3).round.asInteger, accent = controls[\accent] - 0.5;
	var gap = controls[\repeatSpacing].linlin(0, 1, 0.08, 0.28);
	var pace = 2 ** ((controls[\repeatPace] - 0.5) * 2);
	var ramp = recipe[\controls][\repeatRamp] !? { |v| (v - 0.5) * 2 };
	var velocity = 2 ** ((controls[\velocity] - 0.5) * 2);
	var transpose = ((controls[\pitch] - 0.5) * 24).round.asInteger;
	var anchor = self.performSeqProfiles[profile][\anchor] ? (degree: 0, vel: 0.64, hold: 0.8, at: 0);
	if(shape.notNil) {
		shape = shape.copy;
		recipe[\controls][\activity] !? { shape[1] = (density * shape[0]).round.asInteger };
		base = self.performSeqShapePhrase(seedBar, recipe[\shapeFrom] ? state[\shapeFrom] ? 0, shape)
	} {
		base = self.performSeqPhrase(recipe[\rows] !? { self.performSeqProfiles[profile].copy.put(\hits, recipe[\rows]) }
			?? { self.performSeqPatternProfile(col, profile, bar, recipe[\pattern]) }, seedBar - (state[\origin] ? 0), density, variation)
	};
	count = 1 + (controls[\steps] * 15).round.asInteger;
	rotation = (controls[\rotate] * (count - 1)).round.asInteger;
	pulses = controls[\pulses] !? { |amount| (amount * count).round.asInteger };
	Array.fill(16, { |step|
		var chosen = recipe[\steps][step.asSymbol], index = (step - rotation) % count;
		var hits = base[index], chance = controls[\chance];
		if(pulses.notNil) {
			hits = if((index * pulses) % count < pulses) { if(hits.isEmpty) { [anchor] } { hits } } { [] }
		};
		case
		{ chosen == 0 } { [] }
		{ chosen == 1 } { if(hits.isEmpty) { [anchor] } { hits } }
		{ preview or: { chance >= 1 } or: { self.hash3(self.performSeqProfiles[profile][\seed], seedBar, step + 48) < chance } } { hits }
		{ [] }
	}).collect { |hits, step|
		hits.collect { |hit|
			var at = hit[\at] + ((step % 2) * controls[\swing] * 0.25);
			var emphasis = 1 + (accent * (if(step % 4 == 0) { 0.65 } { -0.4 }));
			var vel = (hit[\vel] * velocity * emphasis).clip(0, 1);
			var hold = hit[\hold] * (2 ** ((controls[\gateLength] - 0.5) * 4));
			Array.fill(repeats + 1, { |i| var elapsed = gap * (i ** pace), onset = at + elapsed;
				var spacing = (gap * ((i + 1) ** pace)) - elapsed;
				var gain = if(ramp.isNil) { 0.75 ** i } { 1 + (ramp * i / repeats.max(1)) };
				if(onset < 1) { hit.copy.putAll((at: onset, hold: if(i < repeats) { hold.min(spacing) } { hold },
					vel: (vel * gain).clip(0, 1), transpose: transpose)) }
			}).reject(_.isNil)
		}.flatten(1)
	}
};
~ce.performSeqPreview = { |self, col, profile| var state = self.performSeqState(col);
	self.performSeqRender(col, profile, state[\bar] ? 0, self.performSeqDraft(col), true)
};
~ce.performSeqStep = { |self, col, profile, step|
	var next = self.performSeqPreview(col, profile)[step].isEmpty.binaryValue, key = step.asSymbol;
	if(self.performSeqState(col)[\bank] == true) {
		self.seqBankEdit(col, { |recipe|
			// a step tapped back to what the pattern plays by itself is no edit
			recipe[\steps].removeAt(key);
			if(self.performSeqRender(col, profile, self.performSeqState(col)[\bar] ? 0, recipe, true)[step].notEmpty.binaryValue != next) {
				recipe[\steps][key] = next } })
	} {
		self.performSeqDraft(col)[\steps][key] = next;
		self.performSeqState(col)[\redo] = true }
};
~ce.performSeqRestore = { |self, col, saved|
	var variants = self.performSeqVariants(col), state = self.performSeqState(col);
	(saved[\variants] ? []).keep(4).do { |recipe, i|
		var v = variants[i];
		v[\preset] = (recipe[\preset] ? i).asInteger.clip(0, 3);
		(recipe[\controls] ? ()).keysValuesDo { |key, value|
			if(self.performSeqEditKeys.includes(key)) { v[\controls][key] = value.asFloat.clip(0, 1) }
		};
		(0..15).do { |step| var key = step.asSymbol;
			(recipe[\steps] ? ())[key] !? { |x| v[\steps][key] = x.asInteger.clip(0, 1) }
		};
		if(recipe[\captured].asString == "true") {
			v[\captured] = true;
			v[\seedBar] = (recipe[\seedBar] ? 0).asInteger.max(0);
			v[\pattern] = (recipe[\pattern] ? 0).asInteger.max(0);
			v[\variation] = (recipe[\variation] ? 0).asFloat.clip(0, 1);
			if(recipe[\shape] !? { |shape| shape.size == 3 } ? false) {
				var shape = recipe[\shape].collect(_.asInteger);
				shape[0] = shape[0].clip(1, 16);
				shape[1] = shape[1].clip(0, shape[0]);
				shape[2] = shape[2].clip(0, shape[0] - 1);
				v[\shape] = shape;
				v[\shapeFrom] = (recipe[\shapeFrom] ? 0).asInteger.max(0)
			}
		}
	};
	state[\variant] = (saved[\selected] ? 0).asInteger.clip(0, 3)
};
// Project the logical step grid onto the engine's sixteenth-note scheduler.
~ce.performSeqClockPhrase = { |self, phrase, bar, controls|
	var span = [4, 2, 1, 0.5, 0.25][((controls[\division] ? 0.5) * 4).round.asInteger];
	var nudge = ((controls[\timing] ? 0.5) - 0.5) * 0.5;
	if(span == 1 and: { nudge == 0 }) { phrase } {
		var loopLength = 16 * span, phase = (bar * 16) % loopLength;
		var result = Array.fill(16, { [] });
		((16 / loopLength).ceil.asInteger + 3).do { |loop|
			var start = ((loop - 1) * loopLength) - phase + nudge;
			phrase.do { |hits, step| hits.do { |hit|
				var at = start + ((step + hit[\at]) * span);
				if(at >= 0 and: { at < 16 }) {
					var tick = at.floor.asInteger;
					result[tick] = result[tick].add(hit.copy.putAll((at: at - tick, hold: hit[\hold] * span)))
				}
			} }
		};
		result.collect { |hits| hits.sort { |a, b| a[\at] < b[\at] } }
	}
};
~ce.performSeqHits = { |self, col, k, profile|
	var state = self.performSeqState(col), bar = (k / 16).floor.asInteger;
	if(state[\bank] == true) { self.seqBankHits(col, k, profile) } {
	// without a bank, a target with written patterns only (seqBankNames) plays the one button 1 chose, as written
	var plain = self.seqBankNames[profile] !? { |names| if(profile != \bass and: { profile != \hat }) {
		names.clipAt(self.performSeqPattern(col, bar)) } };
	if(state[\bar] != bar) {
		var action = state.removeAt(\pending), shapeWanted = state.removeAt(\shapeWanted), shapeEdit = state.removeAt(\shapeEdit);
		var edited = self.track[\performanceLayout] == true, variation = state.removeAt(\wantedVariant);
		if(variation.notNil) { state[\variant] = variation };
		if(shapeWanted.notNil) { state[\shapeFrom] = if(shapeWanted) { bar * 16 } { nil } };
		if(shapeEdit.notNil) { state[\shape] = shapeEdit };
		// Keep the cached phrase on a freeze, and read the queued knob edits when released.
		switch(action,
			\freeze, { state[\frozen] = true },
			\release, { state[\frozen] = false },
			\reset, {
				state[\frozen] = false;
				state[\origin] = bar;
				state[\shapeFrom] = nil;
				state[\shape] = nil;
				// These two knobs drive language-side events. Neither is mapped to a sound or mixer bus.
				[\k1, \k2].do { |key| self.setCC(col[\ccs][key], self.numOf(col[\stem][\controls][key][\default]), { |msg| }) }
			});
		if(state[\phrase].isNil or: { state[\frozen].not }) {
			state[\phrase] = if(edited) {
				var recipe = self.performSeqVariants(col)[state[\variant] ? 0], heard = self.performSeqRecipeCopy(recipe);
				if(heard[\captured] != true and: { state[\shapeFrom].notNil }) {
					heard[\shape] = self.performSeqShapeValues(col).copy;
					heard[\shapeFrom] = state[\shapeFrom]
				};
				heard[\controls][\activity] = self.performSeqActivity(col, recipe);
				heard[\variation] = recipe[\variation] ? col.knob(\k2);
				heard[\seedBar] = recipe[\seedBar] ? bar;
				heard[\pattern] = recipe[\pattern] ?? { self.performSeqPattern(col, bar) };
				heard[\captured] = true;
				state[\playedRecipe] = heard;
				self.performSeqRender(col, profile, bar, recipe)
			} {
				if(state[\shapeFrom].notNil) { self.performSeqShapePhrase(bar, state[\shapeFrom], self.performSeqShapeValues(col)) } {
					if(plain.notNil) { self.performSeqPhrase(plain, bar - state[\origin], 0.5, 0) } {
						self.performSeqPhrase(self.performSeqPatternProfile(col, profile, bar), bar - state[\origin], col.knob(\k1), col.knob(\k2)) } }
			}
		};
		// Freeze holds the logical phrase. Its clock still advances across bar boundaries.
		state[\clockPhrase] = if(edited) {
			self.performSeqClockPhrase(state[\phrase], bar, state[\playedRecipe][\controls])
		} { state[\phrase] };
		state[\bar] = bar;
		if(action != \reset and: { shapeWanted.notNil or: { shapeEdit.notNil } }) { action = \shape };
		if(action.isNil and: { variation.notNil }) { action = \variation };
		action !? { self[\performSeqChanged] !? { |changed| changed.(self, col, action) } }
	};
	state[\clockPhrase][k % 16]
	}
};
)
