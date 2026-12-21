// Four shared sources feed the audio strips and the event generator. Routes are stored with signed gain.
(
~ce.bankKeys = 4;
~ce.bankSlots = 7;
~ce.bankPeriods = [0.25, 0.5, 1, 2, 4, 8, 16];
~ce.bankTargets = [\pan, \intensity, \events];
~ce.bankSpecs = [
	(key: \shape, label: "Shape", choices: ["Sine", "Triangle", "Ramp", "Square"], start: 0),
	(key: \speed, label: "Speed", min: 0.04, max: 8, unit: "Hz", scale: "exp", start: 0.4),
	(key: \strength, label: "Strength", unit: '%', start: 1),
	(key: \clock, label: "Clock", choices: ["Free", "Sync"], start: 0)
];
~ce.bankKnobs = [\shape, \speed, \strength];
~ce.defs[\ce_lfo_bank_source] = SynthDef(\ce_lfo_bank_source, {
	var hz = \hz.kr(0.33), shape = \shape.kr(0), depth = Lag.kr(\depth.kr(1), 0.035);
	var phase = Phasor.kr(\t_anchor.tr(0), hz * ControlDur.ir, 0, 1, \phase.kr(0));
	var wave = Select.kr(shape, [sin(phase * 2pi), 1 - (4 * abs(phase - 0.5)), (2 * phase) - 1, (phase < 0.5) * 2 - 1]);
	Out.kr(\out.kr(0), [wave * depth, depth])
});
~ce.bankId = { |self, n| ("lfo-" ++ (n + 1)).asSymbol };
~ce.bankValue = { |self, n, key| self.patchValue(self.bankId(n), key) };
~ce.bankParam = { |self, n, key| self.patchParamId(self.bankId(n), key) };
~ce.bankHz = { |self, n|
	var speed = self.bankValue(n, \speed);
	if(self.bankValue(n, \clock) == 1) {
		self.track.bpm / (240 * self.bankPeriods[(speed * (self.bankPeriods.size - 1)).round.asInteger])
	} { self.patchNativeValue(self.patchParams[self.bankParam(n, \speed)], speed) }
};
~ce.bankWave = { |self, n, phase|
	switch((self.bankValue(n, \shape) * 3).round.asInteger,
		0, { sin(phase * 2pi) }, 1, { 1 - (4 * abs(phase - 0.5)) },
		2, { (2 * phase) - 1 }, 3, { (phase < 0.5).binaryValue * 2 - 1 })
};
~ce.bankPrepare = { |self, track, ctl, node, msgs|
	var config = track[\lfoBank], sources, bus;
	self.lfoBank = nil;
	config !? {
		bus = ctl.(self.bankKeys * 2);
		sources = self.bankKeys.collect { |i| (node: node.(), phase: 0.0, routes: nil ! self.bankSlots) };
		self.lfoBank = (sources: sources, bus: bus, selected: 0);
		sources.do { |source, i|
			self.bankSpecs.do { |spec|
				var key = spec[\key], id = self.bankParam(i, key), start = spec[\start];
				self.patchParams[id] = spec.copy.putAll((id: id, bankIndex: i, apply: { |v, send|
					self.bankApplySource(i, key, v, send);
					self[\bankFeedback] !? { |f| f.(self, i, key, v) }
				}));
				self.patchValues[id] = start
			};
			msgs.add([\s_new, \ce_lfo_bank_source, source[\node], 1, self.groups.ctl, \out, bus + (2 * i), \hz, self.bankHz(i)]);
		};
		(config[\routes] ? []).do { |route|
			var src = route[\source].asInteger - 1, slot = route[\slot].asInteger - 1;
			if(src.inclusivelyBetween(0, self.bankKeys - 1) and: { slot.inclusivelyBetween(0, self.bankSlots - 1) }) {
				sources[src][\routes][slot] = self.bankRouteValue(route[\voice], route[\target],
					route[\amount].asFloat, route[\enabled].asString == "true")
			}
		};
	}
};
~ce.bankApplySource = { |self, i, key, v, send|
	var id = self.lfoBank[\sources][i][\node];
	switch(key,
		\strength, { send.([\n_set, id, \depth, v]) },
		\shape, { send.([\n_set, id, \shape, (v * 3).round.asInteger]) },
		{ send.([\n_set, id, \hz, self.bankHz(i)]) })
};
~ce.bankRouteValue = { |self, voice, target, amount, enabled|
	var name = voice.asSymbol, destination = target.asSymbol;
	if((self.track[\livePatches] ? []).any { |p| p[\id] == name } and: { self.bankTargets.includes(destination) }) {
		(voice: name, target: destination, amount: amount.clip(-1, 1), enabled: enabled)
	}
};
~ce.bankWeights = { |self, voice, target|
	self.lfoBank[\sources].collect { |source|
		source[\routes].sum { |r|
			if(r.notNil and: { r[\enabled] and: { r[\voice] == voice and: { r[\target] == target } } }) { r[\amount] } { 0 }
		}.clip(-1, 1)
	}
};
~ce.bankWriteStrip = { |self, voice, node, send|
	send.([\n_setn, node, \bankPan, self.bankKeys] ++ self.bankWeights(voice, \pan));
	send.([\n_setn, node, \bankIntensity, self.bankKeys] ++ self.bankWeights(voice, \intensity))
};
~ce.bankSetRoute = { |self, i, slot, voice, target, amount, enabled, send|
	if(self.lfoBank.notNil and: { i.inclusivelyBetween(0, self.bankKeys - 1) and: { slot.inclusivelyBetween(0, self.bankSlots - 1) } }) {
		var routes = self.lfoBank[\sources][i][\routes], was = routes[slot], next = self.bankRouteValue(voice, target, amount, enabled);
		if(voice.asString.isEmpty or: { next.notNil }) {
			routes[slot] = next;
			[was, next].reject(_.isNil).collect { |r| r[\voice] }.asSet.do { |id|
				self.patchParams[self.patchParamId(id, \pan)] !? { |spec| self.bankWriteStrip(id, spec[\node], send) }
			};
			self.lpRepaint
		}
	}
};
~ce.bankToggleRoute = { |self, source, slot, send|
	self.lfoBank[\sources][source][\routes][slot] !? { |route|
		self.bankSetRoute(source, slot, route[\voice], route[\target], route[\amount], route[\enabled].not, send)
	}
};

// The step clock anchors both the audio LFO and its event-rate output. Between anchors the server
// continues the same phase at control rate, independently of the browser and the event gate.
~ce.bankStep = { |self, step, notes|
	self.lfoBank !? { |bank|
		var prev = bank[\step] ? step, steps = (step - prev).max(0), seconds = 15 / self.track.bpm;
		bank[\step] = step;
		bank[\sources].do { |source, i|
			var hz = self.bankHz(i), phase = (source[\phase] + (steps * (source[\hz] ? hz) * (bank[\seconds] ? seconds))).wrap(0, 1);
			source[\phase] = phase; source[\hz] = hz;
			notes.add((msg: [\n_set, source[\node], \phase, phase, \hz, hz, \t_anchor, 1]))
		};
		bank[\seconds] = seconds
	}
};
~ce.bankAllows = { |self, voice, step|
	var chance;
	if(self.lfoBank.isNil) { true } {
		var weights = self.bankWeights(voice, \events);
		chance = 1 - self.lfoBank[\sources].sum { |source, i|
			var w = weights[i], wave = self.bankWave(i, source[\phase]);
			0.5 * (w.abs - (wave * w)) * self.bankValue(i, \strength)
		}.clip(0, 1);
		(chance >= 1) or: { self.hash3(step, voice.asString.ascii.sum, 29) < chance }
	}
};
~ce.bankLayout = { |self| self.lfoBank !? { |bank|
	(sources: bank[\sources].collect { |src, i|
		(label: "LFO " ++ (i + 1), params: self.bankSpecs.collect { |spec| self.patchSpecUi(self.bankParam(i, spec[\key])) })
	}, destinations: (self.track[\livePatches] ? []).collect { |decl| (id: decl[\id], label: decl[\label]) },
		targets: ["Pan", "Intensity", "Event rate"], targetIds: self.bankTargets, periods: self.bankPeriods, slots: self.bankSlots)
} };
~ce.bankView = { |self| self.lfoBank !? { |bank|
	(selected: bank[\selected], routes: bank[\sources].collect { |source| source[\routes] })
} };
)
