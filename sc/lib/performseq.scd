// Rehearsal sequencer: build one bar of hits, then read it a 16th at a time.
// A density threshold of zero protects a hit. Thresholds up to 0.5 are the authored motif;
// thresholds above 0.5 add ghosts. Each row is [step, threshold, degree, velocity, hold, offset].
(
// Optional per profile: anchor (what a step set by hand plays), timing: false (hits never move off the grid).
~ce.performSeqProfiles = (
	// 030's kick: four on the floor, and the two quiet pickups its Activity brings in
	kick: (seed: 11, variation: 0.5, timing: false, anchor: (degree: 0, vel: 1, hold: 4, at: 0), hits: [
		[0, 0, 0, 1, 4, 0], [4, 0, 0, 1, 4, 0], [7, 0.65, 0, 0.4, 1, 0], [8, 0, 0, 1, 4, 0],
		[12, 0, 0, 1, 4, 0], [15, 0.85, 0, 0.4, 1, 0]
	]),
	// 030's tops (tops.scd): the hat of its four patterns, velocity = twice its gain there. Extra hits above the middle
	// of Density fall where the hat profile below has them.
	tops: (seed: 23, variation: 0.7, anchor: (degree: 0, vel: 0.66, hold: 1, at: 0),
		grooves: ({
			var ghosts = [0.58, 0.74, nil, 0.91, 0.66, 0.84, nil, 0.62, 0.6, 0.81, nil, 0.96, 0.7, 0.89, nil, 0.54];
			var fill = { |rows| var used = rows.collect(_[0]);
				rows ++ (0..15).select { |i| used.includes(i).not and: { ghosts[i].notNil } }.collect { |i| [i, ghosts[i], 0, 0.24, 1, 0] } };
			var off = fill.([2, 6, 10, 14].collect { |i| [i, 0, 0, 0.66, 1, 0] });
			[off, off,
				fill.((0, 2..14).collect { |i| if(i % 4 == 2) { [i, 0, 0, 0.64, 2, 0] } { [i, 0.25, 0, 0.44, 1, 0] } }),
				(0..15).collect { |i| var q = i % 4; [i, [0.3, 0.45, 0, 0.2][q], 0, [0.4, 0.2, 0.72, 0.26][q],
					if(q == 2) { 2 } { 1 }, if(q == 3) { 0.12 } { 0 }] }]
		}).value),
	hat: (seed: 19, variation: 1, hits: [
		[1, 0.74, 0, 0.22, 1, 0.06], [2, 0, 0, 0.58, 1, 0], [3, 0.91, 0, 0.27, 1, 0.10],
		[4, 0.42, 0, 0.34, 1, 0], [5, 0.84, 0, 0.22, 1, 0.06], [6, 0, 0, 0.71, 1, 0],
		[7, 0.62, 0, 0.28, 1, 0.10], [9, 0.81, 0, 0.25, 1, 0.06], [10, 0, 0, 0.57, 1, 0],
		[11, 0.96, 0, 0.23, 1, 0.10], [12, 0.26, 0, 0.39, 1, 0], [13, 0.89, 0, 0.26, 1, 0.06],
		[14, 0, 0, 0.74, 1, 0], [15, 0.54, 0, 0.34, 1, 0.12]
	]),
	bass: (seed: 37, variation: 0.5, hits: [
		[1, 0.79, 0, 0.46, 0.60, 0.02], [2, 0, 0, 0.80, 0.90, 0], [3, 0.70, 0, 0.47, 0.57, 0.03],
		[5, 0.83, 4, 0.46, 0.58, 0.02], [6, 0.25, 0, 0.74, 0.80, 0], [7, 0.93, 0, 0.48, 0.58, 0.03],
		[9, 0.85, 0, 0.51, 0.60, 0.04], [10, 0, 4, 0.79, 0.85, 0], [11, 0.71, 0, 0.48, 0.58, 0.03],
		[13, 0.96, 4, 0.46, 0.58, 0.02], [14, 0.44, 0, 0.73, 0.75, 0], [15, 0.56, 4, 0.52, 0.49, 0.06]
	])
);

// grooves: one list of hits per Pattern button step, else the same hits for all
~ce.performSeqPhrase = { |self, profile, bar, density, variation, groove = 0|
	var phrase = Array.fill(16, { [] }), p = self.performSeqProfiles[profile];
	var amount = variation * p[\variation];
	(p[\grooves] !? { |g| g.clipAt(groove) } ? p[\hits]).do { |row|
		var step = row[0];
		if(density >= row[1]) {
			var accent = self.hash3(p[\seed], bar, step) - 0.5;
			var timing = self.hash3(p[\seed], bar, step + 16);
			phrase[step] = phrase[step].add((degree: row[2], vel: (row[3] * (1 + (0.32 * amount * accent))).clip(0, 1),
				hold: row[4], at: row[5] + if(p[\timing] == false) { 0 } { 0.12 * amount * timing }))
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
	if(down and: { state[\buttonDown] != true }) {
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
// Step mode (stepmode.scd): the pattern's length in 16ths (0..1 = 1..16) and the variation of a stem without that knob
~ce.performSeqStepDefaults = (loopLength: 1, humanize: 0, loopRotate: 0);
~ce.performSeqAnchor = { |self, profile| self.performSeqProfiles[profile][\anchor] ? (degree: 0, vel: 0.64, hold: 0.8, at: 0) };
// a stem's own knob k when it is this parameter, else a fixed value (the kick's knobs are sound knobs)
~ce.performSeqKnob = { |self, col, k, param, otherwise|
	if(col[\stem][\controls][k][\param].asString == param.asString) { col.knob(k) } { otherwise } };
~ce.performSeqVariation = { |self, col, recipe|
	recipe[\variation] ?? { self.performSeqKnob(col, \k2, \variation, recipe[\controls][\humanize] ? 0) } };
~ce.performSeqVariants = { |self, col| var state = self.performSeqState(col);
	if(state[\variants].isNil) { state[\variants] = Array.fill(4, { |i| (preset: if(state[\byButton] == true) { 0 } { i }, controls: (), steps: ()) }) };
	state[\variants]
};
~ce.performSeqDraft = { |self, col| var state = self.performSeqState(col);
	self.performSeqVariants(col)[if(state[\byButton] == true) { col[\patLatch].pending } { state[\wantedVariant] ? state[\variant] ? 0 }]
};
~ce.performSeqActivity = { |self, col, recipe|
	recipe[\controls][\activity] ?? { (self.performSeqKnob(col, \k1, \density, 0.5) + [0, -0.3, 0.25, 0.4][recipe[\preset]]).clip(0, 1) }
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
	{ controls[key] ? self.performSeqEditDefaults[key] ? self.performSeqStepDefaults[key] }
};
~ce.performSeqEdit = { |self, col, key, value| self.performSeqDraft(col)[\controls][key] = value };
~ce.performSeqRecipeCopy = { |self, recipe|
	recipe.copy.put(\controls, recipe[\controls].copy).put(\steps, recipe[\steps].copy)
		.put(\locks, (recipe[\locks] ? ()).collect(_.copy))
};
~ce.performSeqSelectVariation = { |self, col, index|
	var state = self.performSeqState(col);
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
	var base, count, rotation, pulses, variation = self.performSeqVariation(col, recipe);
	var repeats0 = (controls[\repeats] * 3).round.asInteger, accent = controls[\accent] - 0.5;
	var gap0 = controls[\repeatSpacing].linlin(0, 1, 0.08, 0.28);
	var pace0 = 2 ** ((controls[\repeatPace] - 0.5) * 2);
	var ramp = recipe[\controls][\repeatRamp] !? { |v| (v - 0.5) * 2 };
	var velocity = 2 ** ((controls[\velocity] - 0.5) * 2);
	var transpose = ((controls[\pitch] - 0.5) * 24).round.asInteger;
	var anchor = self.performSeqAnchor(profile), seed = self.performSeqProfiles[profile][\seed], locks = recipe[\locks] ? ();
	if(shape.notNil) {
		shape = shape.copy;
		recipe[\controls][\activity] !? { shape[1] = (density * shape[0]).round.asInteger };
		base = self.performSeqShapePhrase(seedBar, recipe[\shapeFrom] ? state[\shapeFrom] ? 0, shape)
	} {
		base = self.performSeqPhrase(profile, seedBar - state[\origin], density, variation,
			col[\patLatch] !? { |l| if(preview) { l.pending } { l.now } } ? 0)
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
		{ chosen == 1 } {
			var own = (locks[step.asSymbol] ? ())[\chance] ? 1;
			if(preview or: { own >= 1 } or: { self.hash3(seed, seedBar, step + 80) < own }) {
				if(hits.isEmpty) { [anchor] } { hits } } { [] } }
		{ preview or: { chance >= 1 } or: { self.hash3(self.performSeqProfiles[profile][\seed], seedBar, step + 48) < chance } } { hits }
		{ [] }
	}).collect { |hits, step|
		// a step's own volume and roll (evenly spread over the step) replace the pattern's
		var lock = locks[step.asSymbol] ? (), roll = lock[\repeats] !? { |x| (x * 3).round.asInteger };
		if(hits.notEmpty and: { lock[\vel].notNil }) {
			var human = 1 + (0.32 * variation * self.performSeqProfiles[profile][\variation] * (self.hash3(seed, seedBar, step) - 0.5));
			hits = [hits[0].copy.put(\vel, (lock[\vel] * human).clip(0, 1))]
		};
		if(roll.notNil) { hits = hits.keep(1) };
		hits.collect { |hit|
			var repeats = roll ? repeats0, pace = if(roll.notNil) { 1 } { pace0 };
			var gap = if(roll.notNil) { (0.999 - hit[\at]) / (roll + 1) } { gap0 };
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
	var steps = self.performSeqDraft(col)[\steps], next = self.performSeqPreview(col, profile)[step].isEmpty.binaryValue;
	steps[step.asSymbol] = next
};
// Step mode: tap a step. A step that plays goes silent; a silent one plays what the groove has there, else a full hit
// with a volume of its own, so Density never changes it.
~ce.performSeqTap = { |self, col, profile, step|
	var recipe = self.performSeqDraft(col), key = step.asSymbol;
	recipe[\locks] = recipe[\locks] ? ();
	if(self.performSeqPreview(col, profile)[step].notEmpty) {
		recipe[\locks].removeAt(key);
		recipe[\steps][key] = 0
	} {
		recipe[\steps].removeAt(key);
		if(self.performSeqPreview(col, profile)[step].isEmpty) {
			recipe[\steps][key] = 1;
			recipe[\locks][key] = (vel: self.performSeqAnchor(profile)[\vel])
		}
	}
};
~ce.performSeqLockKeys = [\vel, \chance, \repeats];
~ce.performSeqLockValue = { |self, col, profile, step, key|
	((self.performSeqDraft(col)[\locks] ? ())[step.asSymbol] ? ())[key] ?? {
		switch(key, \vel, { var hit = self.performSeqPreview(col, profile)[step].first;
			(hit ? self.performSeqAnchor(profile))[\vel] }, \chance, 1, 0) } };
// a value of one step (0..1): the step is set by hand from then on
~ce.performSeqLock = { |self, col, profile, step, key, value|
	var recipe = self.performSeqDraft(col), id = step.asSymbol, vel = self.performSeqLockValue(col, profile, step, \vel);
	recipe[\locks] = recipe[\locks] ? ();
	recipe[\steps][id] = 1;
	recipe[\locks][id] = (recipe[\locks][id] ?? { (vel: vel) }).put(key, value.clip(0, 1))
};
~ce.performSeqRestore = { |self, col, saved|
	var variants = self.performSeqVariants(col), state = self.performSeqState(col);
	(saved[\variants] ? []).keep(variants.size).do { |recipe, i|
		var v = variants[i];
		v[\preset] = (recipe[\preset] ? i).asInteger.clip(0, 3);
		(recipe[\controls] ? ()).keysValuesDo { |key, value|
			if(self.performSeqEditKeys.includes(key) or: { self.performSeqStepDefaults[key].notNil }) { v[\controls][key] = value.asFloat.clip(0, 1) }
		};
		(0..15).do { |step| var key = step.asSymbol;
			(recipe[\steps] ? ())[key] !? { |x| v[\steps][key] = x.asInteger.clip(0, 1) };
			(recipe[\locks] ? ())[key] !? { |saved|
				v[\locks] = v[\locks] ? ();
				v[\locks][key] = ();
				self.performSeqLockKeys.do { |name| saved[name] !? { |x| v[\locks][key][name] = x.asFloat.clip(0, 1) } }
			}
		};
		if(recipe[\captured].asString == "true") {
			v[\captured] = true;
			v[\seedBar] = (recipe[\seedBar] ? 0).asInteger.max(0);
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
// Length: the first len steps repeat on their own count, across bar lines. A new length starts at its bar.
~ce.performSeqLength = { |self, controls| 1 + ((controls[\loopLength] ? 1) * 15).round.asInteger };
~ce.performSeqLoopPhrase = { |self, col, phrase, bar, controls|
	var state = self.performSeqState(col), len = self.performSeqLength(controls), rot = ((controls[\loopRotate] ? 0) * 15).round.asInteger;
	state[\loopRot] = rot;   // the whole pattern that many 16ths later
	if(state[\loopLen] != len) { state[\loopLen] = len; state[\loopFrom] = bar * 16 };
	if(len == 16) { if(rot == 0) { phrase } { phrase.rotate(rot) } } {
		Array.fill(16, { |i| phrase[((bar * 16) + i - state[\loopFrom] - rot) % len] }) }
};
~ce.performSeqPosition = { |self, col, k| var state = self.performSeqState(col), len = state[\loopLen] ? 16, rot = state[\loopRot] ? 0;
	if(len == 16) { (k - rot) % 16 } { (k - state[\loopFrom] - rot) % len } };
// 16ths from k to the pattern's next hit in this bar or to the bar's end, at most max
~ce.performSeqGap = { |self, col, k, max| var phrase = self.performSeqState(col)[\clockPhrase], step = k % 16;
	(1..max).detect { |i| (step + i) > 15 or: { phrase[step + i].notEmpty } } ? max };
// Double time (a kick's button 1 held): the pattern of the bar at twice the speed, so it plays twice
~ce.performSeqDoubleAfter = 0.25;   // seconds: a shorter press picks the next pattern
~ce.performSeqDoubleOn = { |self, col| var state = self.performSeqState(col);
	state[\pressAt].notNil and: { (Main.elapsedTime - state[\pressAt]) >= self.performSeqDoubleAfter } };
~ce.performSeqDouble = { |self, phrase, step| var a = (step * 2) % 16;
	[0, 1].collect { |i| phrase[a + i].collect { |hit| hit.copy.put(\at, (i + hit[\at]) / 2) } }.flatten(1) };
~ce.performSeqHits = { |self, col, k, profile, double = false|
	var state = self.performSeqState(col), bar = (k / 16).floor.asInteger;
	if(state[\bar] != bar) {
		var action = state.removeAt(\pending), shapeWanted = state.removeAt(\shapeWanted), shapeEdit = state.removeAt(\shapeEdit);
		var edited = self.track[\performanceLayout] == true or: { self.stepState.notNil }, variation = state.removeAt(\wantedVariant);
		if(state[\byButton] == true) { state[\variant] = col[\patLatch].now } { if(variation.notNil) { state[\variant] = variation } };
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
				[\k1, \k2].do { |key| if(["density", "variation"].includesEqual(col[\stem][\controls][key][\param].asString)) { self.setCC(col[\ccs][key], self.numOf(col[\stem][\controls][key][\default]), { |msg| }) } }
			});
		if(state[\phrase].isNil or: { state[\frozen].not }) {
			state[\phrase] = if(edited) {
				var recipe = self.performSeqVariants(col)[state[\variant] ? 0], heard = self.performSeqRecipeCopy(recipe);
				if(heard[\captured] != true and: { state[\shapeFrom].notNil }) {
					heard[\shape] = self.performSeqShapeValues(col).copy;
					heard[\shapeFrom] = state[\shapeFrom]
				};
				heard[\controls][\activity] = self.performSeqActivity(col, recipe);
				heard[\variation] = self.performSeqVariation(col, recipe);
				heard[\seedBar] = recipe[\seedBar] ? bar;
				heard[\captured] = true;
				state[\playedRecipe] = heard;
				self.performSeqRender(col, profile, bar, recipe)
			} {
				if(state[\shapeFrom].notNil) { self.performSeqShapePhrase(bar, state[\shapeFrom], self.performSeqShapeValues(col)) } {
					self.performSeqPhrase(profile, bar - state[\origin], self.performSeqKnob(col, \k1, \density, 0.5),
						self.performSeqKnob(col, \k2, \variation, 0), col[\patLatch] !? (_.now) ? 0) }
			}
		};
		// Freeze holds the logical phrase. Its clock still advances across bar boundaries.
		state[\clockPhrase] = if(edited) {
			// Freeze holds the phrase, so its length is the one it was played with
			self.performSeqClockPhrase(self.performSeqLoopPhrase(col, state[\phrase], bar, state[\playedRecipe][\controls]),
				bar, state[\playedRecipe][\controls])
		} { state[\phrase] };
		state[\bar] = bar;
		if(action != \reset and: { shapeWanted.notNil or: { shapeEdit.notNil } }) { action = \shape };
		if(action.isNil and: { variation.notNil }) { action = \variation };
		action !? { self[\performSeqChanged] !? { |changed| changed.(self, col, action) } }
	};
	self.stepHead(col, k);
	if(double) { self.performSeqDouble(state[\clockPhrase], k % 16) } { state[\clockPhrase][k % 16] }
};
)
