// Pattern feedback, mastering new sounds (docs/features/pattern-feedback.md): the stems are played into a file by a scsynth of its
// own, faster than real time, so nobody hears it and the music that plays is not touched. The player listens to the file
// (tools/trajectory/pattern-feedback-master.mjs) and sends each stem back with its level (gain) and knob values.
//   /ce/feedback render <JSON (id, file, setup …, items: [(slot: pad, params, hits, size, knobs) …])>
//   answers /ce/feedbackrendered <id> <error, "" = done> <JSON (start: [each item's Brightness at the start], settings: [Brightness …],
//           seconds: one stem at one setting)>
// The file: item i on channels 2i and 2i + 1, one Brightness setting after the other; the last setting is where the knob starts.
(
~ce.feedbackSettings = [0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9, 1];
~ce.feedbackRender = { |self, json, done|
	var data = self.jsonEvent(json.asString.parseJSON), file = data[\file].asString, r = self.feedbackScore(data);
	// a Score counts in beats of the default clock, and that one runs at the track's tempo
	var tempo = TempoClock.default.tempo;
	Score(r[\score].collect { |x| [x[0] * tempo] ++ x.drop(1) }).recordNRT(file ++ ".osc", file, sampleRate: 48000, headerFormat: "WAV", sampleFormat: "float",
		options: ServerOptions.new.numOutputBusChannels_(data[\items].size * 2).numInputBusChannels_(0).sampleRate_(48000).memSize_(65536).numWireBufs_(256),
		duration: r[\end] * tempo,
		action: { |code| File.delete(file ++ ".osc");
			done.value(if(code == 0) { "" } { "the render ended with code " ++ code }, (start: r[\start], settings: self.feedbackSettings, seconds: r[\seconds])) })
};
// everything the file holds: [[seconds, message] …] in order, the starts, its length
~ce.feedbackScore = { |self, data|
	var sixteenth = 15 / self.track.bpm, items = data[\items];
	var sound = self.sounds[self.feedbackMachines[data[\setup].asSymbol]], score = List[[0, [\d_recv, sound[\def].asBytes]], [0, [\g_new, 1, 0, 0]]];
	var seconds = items.collect { |x| x[\size].asInteger }.maxItem * sixteenth + 0.5, starts, count = self.feedbackSettings.size + 1, end;
	starts = items.collect { |item, i|
		var v = self.track.inst.bySlot[item[\slot].asSymbol] ?? { Error("no pad plays " ++ item[\slot]).throw };
		var guest = self.feedbackMake(v, item, data), start = self.feedbackStart(v, \brightness), upTo = guest[\knobs][\complexity] ? 1;
		(self.feedbackSettings ++ [start]).do { |at, n| var cut = (guest[\params][\filterCutoff] + self.feedbackMoved(at, start)).clip(0, 1);
			guest[\hits].do { |hit| if(hit.notNil and: { hit[1] <= upTo }) {
				self.feedbackHit(v, hit, 0, guest).do { |note| var args = List[\out, i * 2, \post, 1, \hold, note[\hold] * sixteenth,
					\amp, hit[3] / guest[\chord].size.sqrt, \freq, note[\freq]];
					guest[\params].copy.put(\filterCutoff, cut).keysValuesDo { |key, x| args.add(key).add(x) };
					score.add([(n * seconds) + ((hit[0] + hit[5]) * sixteenth), [\s_new, sound[\def].name, -1, 0, 1] ++ args]) } } } };
		start };
	// what still sounds is cut before the next setting
	count.do { |n| score.add([(n + 1) * seconds - 0.01, [\g_freeAll, 1]]) };
	end = count * seconds;
	score.add([end, [\c_set, 0, 0]]);
	(score: score.asArray.sort { |a, b| a[0] <= b[0] }, start: starts, seconds: seconds, end: end)
};
)
