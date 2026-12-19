// Rehearsal sequencer: build one bar of hits, then read it a 16th at a time.
// A density threshold of zero protects a hit. Thresholds up to 0.5 are the authored motif;
// thresholds above 0.5 add ghosts. Each row is [step, threshold, degree, velocity, hold, offset].
(
~ce.performSeqProfiles = (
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

~ce.performSeqPhrase = { |self, profile, bar, density, variation|
	var phrase = Array.fill(16, { [] }), p = self.performSeqProfiles[profile];
	var amount = variation * p[\variation];
	p[\hits].do { |row|
		var step = row[0];
		if(density >= row[1]) {
			var accent = self.hash3(p[\seed], bar, step) - 0.5;
			var timing = self.hash3(p[\seed], bar, step + 16);
			phrase[step] = phrase[step].add((degree: row[2], vel: (row[3] * (1 + (0.32 * amount * accent))).clip(0, 1),
				hold: row[4], at: row[5] + (0.12 * amount * timing)))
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

~ce.performSeqHits = { |self, col, k, profile|
	var state = self.performSeqState(col), bar = (k / 16).floor.asInteger;
	if(state[\bar] != bar) {
		var action = state.removeAt(\pending), shapeWanted = state.removeAt(\shapeWanted), shapeEdit = state.removeAt(\shapeEdit);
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
			state[\phrase] = if(state[\shapeFrom].notNil) {
				self.performSeqShapePhrase(bar, state[\shapeFrom], self.performSeqShapeValues(col))
			} { self.performSeqPhrase(profile, bar - state[\origin], col.knob(\k1), col.knob(\k2)) } };
		state[\bar] = bar;
		if(action != \reset and: { shapeWanted.notNil or: { shapeEdit.notNil } }) { action = \shape };
		action !? { self[\performSeqChanged] !? { |changed| changed.(self, col, action) } }
	};
	state[\phrase][k % 16]
};
)
