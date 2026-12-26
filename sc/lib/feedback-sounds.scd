// Pattern feedback with new sounds (docs/features/pattern-feedback.md): every pad of a Launchpad column plays a stem of its own, a
// sound and a pattern. The sounds are settings of the Sample Designer's machine (sc/lab/samples/machine.scd, its two set-ups
// synth and drum), so no code is ever written or loaded while a track plays.
//   deal (feedback.scd) with pads: [slots], one per item, and for all of them:
//     setup (synth | drum), octave, chord (scale degrees each hit plays on top of its own), break (true: silent in the Break),
//     level (dB: how loud a hit is made, see feedbackLevels)
//     an item: (name, params: machine parameter → value, size: 16 | 32, hits: [[step, from, note, vel, len, late] …])
// A new sound is a guest on its pad: v[\guest]. It plays through the pad's own strip, so the pad, its volume, the column's fader,
// Space, Echo, Thin and Tension work on it; Brightness and Fog move its filter, Complexity brings its hits in and out.
(
~ce.feedbackMachines = (synth: \feedbackSynth, drum: \feedbackDrum);
// the filter cutoff of a guest on a bus of its own: its setting moved by Brightness, times the global tone (Fog, Tension)
~ce.defs[\ce_feedback_cut] = SynthDef(\ce_feedback_cut, { |out, cut = 0.5, tone = 1|
	Out.kr(out, (Lag.kr(cut, 0.05) + (tone.max(0.02).log / 600.log)).clip(0, 1)) });
// one hit's loudness: K-weighted (as LUFS), the loudest 200 ms
~ce.defs[\ce_feedback_meter] = SynthDef(\ce_feedback_meter, { |in, index = 0, time = 0.7|
	var sig = BHiShelf.ar(HPF.ar(In.ar(in, 2), 38), 1500, 1, 4), size = 0.2 * SampleRate.ir;
	var loud = RunningMax.ar(RunningSum.ar(Mix(sig.squared), size) / size), end = TDelay.kr(Impulse.kr(0), time);
	SendReply.kr(end, '/ce/feedbackmeter', [index, A2K.kr(loud).max(1e-12).log10 * 10]);
	FreeSelf.kr(TDelay.kr(end, 0.05)) });

// the machine's two set-ups as sounds, loaded with the track
~ce.feedbackLoad = { |self|
	var dir = self.root +/+ "lab" +/+ "samples", lib = self.sampleKinds(dir), machine = (dir +/+ "machine.scd").load;
	self.feedbackMachines.keysValuesDo { |setup, name|
		var blocks = lib["setups"][setup.asString]["blocks"].collect { |b| [b["id"].asSymbol, b["kind"].asSymbol] }, params = ();
		blocks.do { |b| lib["kinds"][b[1].asString]["knobs"].collect { |k| k["key"] }.do { |key| params[self.feedbackParam(b[0], key)] = 0 };
			[\level, \on, \type].do { |key| params[self.feedbackParam(b[0], key)] = 0 } };
		self.sounds[name] = (name: name, role: \perc, about: "a new sound (pattern feedback)", mono: true, hpf: 0,
			params: params.collect { |v| (default: v, spec: [0, 1], label: "") }, def: machine.(("ce_" ++ name).asSymbol, blocks, params));
		self.defs[self.sounds[name][\def].name.asSymbol] = self.sounds[name][\def] }
};
~ce.sampleKinds = { |self, dir| File.readAllString(dir +/+ "blocks.json").parseJSON };
~ce.feedbackParam = { |self, id, key| var k = key.asString; (id.asString ++ k[0].toUpper ++ k.drop(1)).asSymbol };

// --- guests on the pads ---
~ce.feedbackGuests = { |self, data, vs| data[\items].do { |item, i| self.feedbackGuest(vs[i], item, data) } };
~ce.feedbackGuest = { |self, v, item, data| self.feedbackSeat(v, self.feedbackMake(v, item, data)) };
// the guest takes the pad
~ce.feedbackSeat = { |self, v, guest|
	v.removeAt(\guestNext);
	v[\guest] = guest;
	// Thin acts on the strip (many stems do it in their voices, the machine does not)
	self.feedbackStrip(v, 1);
	guest };
// a pad that plays changes at the bar line: v[\guestNext] = a guest, or \none = the pad's own sound again
~ce.feedbackTurn = { |self, v| var next = v.removeAt(\guestNext);
	if(next == \none) { self.feedbackUnguest(v) } { self.feedbackSeat(v, next) } };
~ce.feedbackMake = { |self, v, item, data|
	var hits = (), cut = self.feedbackCut(v), guest;
	item[\hits].do { |h| var x = h.collect(_.asFloat); hits[x[0].asInteger] = x };
	guest = (name: item[\name].asString, sound: self.feedbackMachines[data[\setup].asSymbol], params: item[\params].collect(_.asFloat),
		size: item[\size].asInteger, hits: hits, octave: (data[\octave] ? 3).asInteger, chord: (data[\chord] ? [0]).collect(_.asFloat),
		silentInBreak: data[\break].asString == "true", level: (data[\level] ? -20).asFloat, gain: 1, cut: cut);
	guest
};
~ce.feedbackStrip = { |self, v, thinOn| self.server.sendMsg(\n_set, self.stripNode[self.instStem(v)[\stemName]][\main], \thinOn, thinOn) };
~ce.feedbackUnguest = { |self, v| v.removeAt(\guestNext); if(v[\guest].notNil) { v.removeAt(\guest); self.feedbackStrip(v, self.instStem(v).thinOnStrip.asInteger) } };
// a pad's cutoff bus and the synth that writes it, made once per track
~ce.feedbackCut = { |self, v| v[\guestCut] ?? {
	var bus = self.server.controlBusAllocator.alloc(1), id = self.server.nodeAllocator.alloc;
	self.server.sendMsg(\s_new, \ce_feedback_cut, id, 1, self.groups.ctl, \out, bus, \tone, ("c" ++ self.toneBus).asSymbol);
	v[\guestCut] = (bus: bus, node: id);
	v[\guestCut] } };
// a column knob's place now and at the track's start; 0 for a job the column has no knob for
~ce.feedbackKnob = { |self, v, job| var c = self.track.inst.columns[v[\ci]];
	var i = (c[\knobBind] ? []).detectIndex { |b| b[\all].asString == job.asString };
	if(i.isNil) { [0, 0] } { [self.instColumnValue(c, i + 1), c[\knobStart][i]] } };
// as written where the Brightness knob starts, about three octaves up and down at its ends
~ce.feedbackBright = { |self, v| var x = self.feedbackKnob(v, \brightness), at = x[0], start = x[1];
	0.33 * if(at >= start) { (at - start) / (1 - start).max(0.01) } { (at - start) / start } };

// the notes of a guest at 16th k, from the pad's own slot (instrument.scd): only while the pad is on
~ce.feedbackNotes = { |self, v, k|
	var guest = v[\guest], hit = guest[\hits][(k % guest[\size]).asInteger], bar = (k / 16).floor, cut, msgs = [];
	if(self.instOn(v).not or: { guest[\silentInBreak] and: { self.track.breakAt(bar) } }) { [] } {
		cut = guest[\params][\filterCutoff] + self.feedbackBright(v);
		if(guest[\cutNow] != cut) { guest[\cutNow] = cut; msgs = [(msg: [\n_set, guest[\cut][\node], \cut, cut])] };
		if(hit.isNil or: { hit[1] > self.feedbackKnob(v, \complexity)[0] }) { msgs } {
			msgs ++ self.feedbackHit(v, hit, bar).collect { |n|
				n.put(\filterCutoff, ("c" ++ guest[\cut][\bus]).asSymbol).put(\at, hit[5]) } } }
};
~ce.feedbackHit = { |self, v, hit, bar, own|
	var guest = own ? v[\guest], t = self.track, frame = t[\frame], stem = self.instStem(v);
	// the strip's own gains (the pad's db, the stem's gain) are for the pad's own sound
	var amp = hit[3] * guest[\gain] / (v[\gain] * stem[\gain]).max(0.01);
	guest[\chord].collect { |over| var m = frame.degMidi(hit[2] + over + frame.rootAt(t, bar), guest[\octave], t.chapterAt(bar));
		self.note(guest[\sound], guest[\params] ++ (freq: m.midicps, midi: m, amp: amp / guest[\chord].size.sqrt, hold: hit[4])) }
};

// --- equal loudness ---
// The louder one of two sounds nearly always wins a comparison. So each guest plays its hardest hit once into a bus nobody hears,
// and gets the gain that brings it to the column's level. next: guests that are not on their pads yet. done: called when all are set (about 0.8 s; at once without a server).
~ce.feedbackLevels = { |self, vs, done, next|
	var server = self.server, heard = 0, buses, reply, guests = next ?? { vs.collect { |v| v[\guest] } };
	if(vs.isEmpty or: { server.isKindOf(ScoreStreamPlayer) } or: { server.serverRunning.not }) { done.value } {
		buses = vs.collect { server.audioBusAllocator.alloc(2) };
		reply = OSCFunc({ |msg| var guest = guests[msg[3].asInteger];
			guest[\gain] = (guest[\level] - msg[4]).clip(-30, 36).dbamp; heard = heard + 1 }, '/ce/feedbackmeter');
		vs.do { |v, i| var guest = guests[i], hit = guest[\hits].values.maxItem { |h| h[3] }.copy.put(3, 1);
			server.sendMsg(\s_new, \ce_feedback_meter, -1, 1, self.groups.strips, \in, buses[i], \index, i);
			self.feedbackHit(v, hit, 0, guest).do { |n| var args = List[\out, buses[i], \post, 1, \hold, n[\hold] * 60 / self.track.bpm / 4,
				\amp, 1 / guest[\chord].size.sqrt, \freq, n[\freq]];
				guest[\params].keysValuesDo { |key, x| args.add(key).add(x) };
				server.sendMsg(\s_new, n[\instrument], -1, 0, self.groups.src, *args) } };
		{ var tries = 0;
			while { heard < vs.size and: { tries < 30 } } { 0.05.wait; tries = tries + 1 };
			reply.free;
			if(heard < vs.size) { "pattern feedback: % of % sounds have no measured level".format(vs.size - heard, vs.size).warn };
			done.value;
			// the hits' tails still play into the buses
			4.wait; buses.do { |bus| server.audioBusAllocator.free(bus) } }.fork(SystemClock) }
};
)
