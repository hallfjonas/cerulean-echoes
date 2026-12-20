// Stable LC column controls. Holding a pad narrows its own column and exposes six more controls to its right.
(
~ce.instEditGroups = ["Voice", "Sound", "Motion"];
~ce.instEditRows = [[\density, \variation, \tone], [\trim, \length, \space], [\cluster, \depth, \rate]];
~ce.instEditLabels = (tone: "Tone", length: "Length", space: "Space", density: "Density", variation: "Variation",
	cluster: "Cluster", trim: "Trim", depth: "Depth", rate: "Rate");
~ce.instEditAliases = (Brightness: \tone, Cutoff: \tone, Tone: \tone, Length: \length, Decay: \length, Release: \length,
	Reverb: \space, Space: \space, Rate: \density, Density: \density, Variation: \variation, Cluster: \cluster);
~ce.instEditable = { |self, track, v| track[\columnMix] or: { v[\edit].notNil } };
~ce.instEditColumn = { |self, n| (self.track.inst[\editing] !? { |p| p[\columns].includes(n) }) ? false };
~ce.instEditBank = { |self, n| self.track.inst[\editing][\columns].indexOf(n) };
~ce.instEditGroup = { |self, n| self.instEditGroups[self.instEditBank(n)] };
~ce.instEditKey = { |self, n, k| self.instEditRows[self.instEditBank(n)][k - 1] };

// Bind to an existing stem knob, a pad voice's own knob, or a motion control declared by its frame.
~ce.instControlOf = { |self, v, key|
	var binding = (v[\edit] ? ())[key] !? (_.asSymbol), own = [\k1, \k2, \k3].indexOf(binding), cc;
	case
	{ key == \trim and: { self.track[\columnMix] } } { (trim: v) }
	{ own.notNil and: { v[\pad].notNil } } { (pad: v[\pad], knob: self.instPadKnobs[\own][own]) }
	{ cc = if(own.notNil) { self.slotCCs(v[\slot])[binding] } { (self.track.frame[\textureEditCcs] ? ())[binding] };
		if(cc.notNil) { (cc: cc) } }
};
~ce.instControlValue = { |self, ctl| case
	{ ctl[\trim].notNil } { ctl[\trim][\level] }
	{ ctl[\pad].notNil } { self.lkPadValue(ctl[\pad], ctl[\knob]) }
	{ self.val(ctl[\cc]) } };
~ce.instWriteControl = { |self, ctl, value, send| case
	{ ctl[\trim].notNil } { var v = ctl[\trim]; v[\level] = value; self.instLevels(self.track.inst.columns[v[\ci]], send) }
	{ ctl[\pad].notNil } { var pad = ctl[\pad];
		self.lkPadSet[pad] = (self.lkPadSet[pad] ? ()).put(ctl[\knob], value);
		if(self.lkTarget == pad) { self.syncLkKnobs } }
	{ self.setCC(ctl[\cc], value, send) } };
~ce.instEditControl = { |self, n, k| self.instControlOf(self.track.inst[\editing][\variant], self.instEditKey(n, k)) };
~ce.instEditName = { |self, n, k| if(self.instEditControl(n, k).notNil) { self.instEditLabels[self.instEditKey(n, k)] } { "-" } };
~ce.instEditValue = { |self, n, k| self.instEditControl(n, k) !? { |ctl| self.instControlValue(ctl) } ? 0 };
~ce.instEditTurn = { |self, n, k, value, send| self.instEditControl(n, k) !? { |ctl| self.instWriteControl(ctl, value, send) } };

~ce.instColumnStart = { |self, c|
	c[\level] = 0;
	c[\variants].do { |v|
		v[\level] = 1;
		v[\edit] = (v[\edit] ? ()).copy;
		[\k1, \k2, \k3].do { |knob, i|
			self.instEditAliases[self.instOwnName(v, i + 1).asSymbol] !? { |key| v[\edit][key] = v[\edit][key] ? knob } };
		v[\pad] !? { |pad| self.lkPadSet[pad] = (self.lkPadSet[pad] ? ()).put(1, 0.8) }
	};
	c[\controls] = self.instEditRows[0].collect { |key| c[\variants].collect { |v| self.instControlOf(v, key) }.reject(_.isNil) };
	c[\knobs] = c[\controls].collect { |controls| controls.first !? { |ctl| self.instControlValue(ctl) } ? 0 }
};
~ce.instColumnShape = { |self, c| var stem = self.instShapeStem(c);
	if(stem.notNil and: { self.performSeqShapeActive(stem) }) { stem } };
~ce.instColumnName = { |self, c, k| case
	{ self.instColumnShape(c).notNil } { ["Steps", "Pulses", "Rotate"][k - 1] }
	{ c[\controls][k - 1].notEmpty } { self.instEditLabels[self.instEditRows[0][k - 1]] }
	{ "-" } };
~ce.instColumnValue = { |self, c, k| var controls = c[\controls][k - 1];
	if(controls.size == 1) { self.instControlValue(controls[0]) } { c[\knobs][k - 1] } };
~ce.instColumnTurn = { |self, c, k, value, send| var shape = self.instColumnShape(c), controls = c[\controls][k - 1];
	if(shape.notNil) { if(self.performSeqShapeKnob(shape, k, value)) { self.lpRepaint; self.uiPush } } {
		var delta = value - c[\knobs][k - 1];
		controls.do { |ctl| self.instWriteControl(ctl, if(controls.size == 1) { value } {
			(self.instControlValue(ctl) + delta).clip(0, 1) }, send) };
		c[\knobs][k - 1] = value
	}
};
~ce.instDisplayValues = { |self, c| var values, shape = self.instColumnShape(c);
	values = if(self.track[\columnMix]) {
		var knobs = if(shape.notNil) { var s = self.performSeqShapeValues(shape); [(s[0] - 1) / 15, s[1] / 16, s[2] / 15] }
			{ (1..3).collect { |k| self.instColumnValue(c, k) } };
		knobs ++ [c[\level]]
	} { self.instValues(self.instLast(c)) };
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
	if((self.track === track) and: { held[press[\note]] === press } and: { track.inst[\editing].isNil }) {
		var col = press[\variant][\ci];
		press[\columns] = (0..2).collect { |i| ((col + i) % 7) + 1 };
		track.inst[\editing] = press;
		self.instEditRefresh(press[\columns])
	}
};
~ce.instEndEdit = { |self, track, press|
	if(track.inst[\editing] === press) { track.inst.removeAt(\editing); self.instEditRefresh(press[\columns]) }
};
)
