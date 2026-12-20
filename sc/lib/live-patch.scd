// Named parameters belong to a sounding lane. The UI, device bindings and start state use the same IDs.
(
~ce.patchSpecs = [
	(key: \pan, label: "Pan", min: -100, max: 100, unit: \pan, home: 0.5, start: 0.5, control: \panCentre),
	(key: \speed, label: "Speed", min: 0.04, max: 8, unit: "Hz", scale: "exp", start: 0.4, control: \panRate),
	(key: \strength, label: "Strength", min: 0, max: 100, unit: '%', start: 0, control: \panDepth),
	(key: \destination, label: "Destination", choices: ["Pan", "Intensity", "Event rate"], start: 0, control: \motionTarget),
	(key: \enabled, label: "LFO", choices: ["Off", "On"], start: 1, control: \motionEnabled)
];
~ce.patchParamId = { |self, voice, key| (voice.asString ++ "." ++ key.asString).asSymbol };
~ce.patchNormalized = { |self, spec, value| var v = value.clip(0, 1), choices = spec[\choices];
	if(choices.notNil) { (v * (choices.size - 1)).round / (choices.size - 1) } { v }
};
~ce.patchNativeValue = { |self, spec, v| case
	{ spec[\choices].notNil } { (v * (spec[\choices].size - 1)).round.asInteger }
	{ spec[\scale] == "exp" } { v.linexp(0, 1, spec[\min], spec[\max]) }
	{ v }
};

~ce.patchReset = { |self|
	self.patchParams = (); self.patchValues = (); self.patchVoices = (); self.patchPadBindings = ()
};
// Return the mapped strip arguments and register any hardware bindings on this lane.
~ce.patchLane = { |self, lane, node|
	var voice = lane[\id], pad = lane[\pad], bindings = lane[\knobs] ? (), defaults = lane[\defaults] ? ();
	var ids, args = List[];
	if(self.patchVoices[voice].notNil) { Error("Duplicate live patch voice: " ++ voice).throw };
	ids = self.patchSpecs.collect { |spec|
		var key = spec[\key], id = self.patchParamId(voice, key), start = self.patchNormalized(spec, defaults[key] ? spec[\start]);
		self.patchParams[id] = spec.copy.putAll((id: id, node: node, pad: pad, knob: bindings[key], start: start));
		self.patchValues[id] = start;
		bindings[key] !? { |knob|
			self.patchPadBindings[pad] = (self.patchPadBindings[pad] ? ()).put(knob, id) };
		args.add(spec[\control]); args.add(self.patchNativeValue(spec, start));
		id
	};
	self.patchVoices[voice] = (label: lane[\label], params: ids);
	args.asArray
};
~ce.patchPadParam = { |self, note, knob| (self.patchPadBindings ? ())[note] !? { |p| p[knob] } };
~ce.patchValue = { |self, voice, key| (self.patchValues ? ())[self.patchParamId(voice, key)] };
~ce.patchSpecUi = { |self, id|
	var spec = self.patchParams[id];
	(id: id, key: spec[\key], label: spec[\label], min: spec[\min], max: spec[\max],
		unit: spec[\unit], scale: spec[\scale], choices: spec[\choices], home: spec[\home])
};
~ce.patchLayout = { |self| var voices = self.patchVoices ? ();
	if(voices.size > 0) { voices.asKeyValuePairs.clump(2).collect { |pair|
		(id: pair[0], label: pair[1][\label], params: pair[1][\params].collect { |id| self.patchSpecUi(id) })
	}.sort { |a, b| a[\label] < b[\label] } }
};
~ce.setPatchParam = { |self, id, v, send|
	var param = id.asSymbol, spec = (self.patchParams ? ())[param];
	spec !? {
		var n = self.patchNormalized(spec, v), pad = spec[\pad], knob = spec[\knob];
		if(n != self.patchValues[param]) {
			self.patchValues[param] = n;
			if(spec[\apply].notNil) { spec[\apply].(n, send) } {
				send.([\n_set, spec[\node], spec[\control], self.patchNativeValue(spec, n)]) };
			self.uiSend('/ce/param', param.asString, n);
			if(pad.notNil and: { pad == self.lkTarget }) {
				if(knob.notNil and: { knob <= 8 }) {
					self.lkKnobOut(knob + 20, n); self.uiSend('/ce/lkcc', knob + 20, n) };
				self.uiLkPadEdit };
			if(spec[\key] == \enabled and: { self.track[\lpView].notNil }) { self.lpRepaint }
		}
	}
};
~ce.patchSnapshot = { |self| var values = ();
	(self.patchParams ? ()).keysValuesDo { |id, spec| var v = self.patchValues[id];
		if((v - spec[\start]).abs > 0.00005) { values[id] = v } };
	values
};
~ce.patchToggle = { |self, voice, send| var id = self.patchParamId(voice, \enabled), v = self.patchValues[id];
	v !? { self.setPatchParam(id, (v <= 0.5).binaryValue, send) }
};

// Event rate thins candidate onsets before they make notes. Phase is measured against the beat clock;
// the hash gives repeatable choices, and one decision covers every layer of an onset.
~ce.patchEventAllows = { |self, voice, step|
	var enabled = self.patchValue(voice, \enabled), target = self.patchValue(voice, \destination);
	if(enabled == 1 and: { target == 1 }) {
		var id = self.patchParamId(voice, \speed), hz = self.patchNativeValue(self.patchParams[id], self.patchValues[id]);
		var phase = step * 15 * hz / self.track.bpm;
		var strength = self.patchValue(voice, \strength);
		var chance = 1 - (strength * (0.5 - (0.5 * sin(2pi * phase))));
		(chance >= 1) or: { self.hash3(step, voice.asString.ascii.sum, 19) < chance }
	} { true }
};
)
