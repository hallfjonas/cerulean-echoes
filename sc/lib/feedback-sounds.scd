// Pattern feedback with new sounds (docs/features/pattern-feedback.md): every pad of a Launchpad column plays a stem of its own, a
// sound and a pattern. The sounds are settings of the Sample Designer's machine (sc/lab/samples/machine.scd, its two set-ups
// synth and drum), so no code is ever written or loaded while a track plays.
//   deal (feedback.scd) with pads: [slots], one per item, and for all of them:
//     setup (synth | drum), octave, chord (scale degrees each hit plays on top of its own), break (true: silent in the Break),
//     level (dB: how loud a hit is made, see feedbackLevels)
//     an item: (id, name, params: machine parameter → value, size: 16 | 32, hits: [[step, from, note, vel, len, late] …],
//       knobs: (brightness | space | complexity | echo: 0..1) where the column's knobs stand when it sounds best (missing: where they start),
//       gain: dB, from the mastering (feedback-render.scd); without it one hit is measured, feedbackLevels)
// A new sound is a guest on its pad: v[\guest]. It plays through the pad's own strip, so the pad, its volume, the column's fader,
// Space, Echo, Thin and Tension work on it; Brightness and Fog move its filter, Complexity brings its hits in and out.
// A pad can also have such a sound for good, as its own (made in the instrument file, feedbackMakeOwn): v[\ownGuest] is on the pad
// whenever no other guest is.
// Every guest has knob values of its own (guest[\knobs]). The column's knobs show those of the pad pressed last (c[\focus]).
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
~ce.feedbackGuest = { |self, v, item, data| self.feedbackSeat(v, self.feedbackMake(v, item, data)) };
// a pad's own sound is a made one: seated when the track starts, silently
~ce.feedbackMakeOwn = { |self, v|
	v[\ownGuest] = self.feedbackMake(v, v[\made].copy.put(\name, v[\name]), v[\made]);
	self.feedbackSeat(v, v[\ownGuest]);
	if(v[\on]) { self.track.inst.columns[v[\ci]][\focus] = v } };
// the guest takes the pad
~ce.feedbackSeat = { |self, v, guest|
	v.removeAt(\guestNext);
	v[\guest] = guest;
	// Thin acts on the strip (many stems do it in their voices, the machine does not)
	self.feedbackStrip(v, 1);
	v[\ownSpace] ?? { self.instSharedControl(v, \space) !? { |ctl| v[\ownSpace] = self.instControlValue(ctl) } };
	self.feedbackApply(v);
	self.feedbackShow(v);
	guest };
// a pad that plays changes at the bar line: v[\guestNext] = a guest, or \none = the pad's own sound again
~ce.feedbackTurn = { |self, v| var next = v.removeAt(\guestNext);
	if(next == \none) { self.feedbackUnguest(v) } { self.feedbackSeat(v, next) } };
~ce.feedbackMake = { |self, v, item, data|
	var hits = (), cut = self.feedbackCut(v), guest;
	item[\hits].do { |h| var x = h.collect(_.asFloat); hits[x[0].asInteger] = x };
	guest = (name: item[\name].asString, sound: self.feedbackMachines[data[\setup].asSymbol], params: item[\params].collect(_.asFloat),
		size: item[\size].asInteger, hits: hits, octave: (data[\octave] ? 3).asInteger, chord: (data[\chord] ? [0]).collect(_.asFloat),
		silentInBreak: data[\break].asString == "true", level: (data[\level] ? -20).asFloat, cut: cut,
		id: (item[\id] ? "").asString, mastered: item[\gain].notNil, gain: (item[\gain] ? 0).asFloat.dbamp, knobs: ());
	self.feedbackJobs(v).do { |job| job !? { guest[\knobs][job] = (item[\knobs] ? ())[job] !? { |x| x.asFloat.clip(0, 1) } ?? { self.feedbackStart(v, job) } } };
	guest
};
~ce.feedbackStrip = { |self, v, thinOn| self.server.sendMsg(\n_set, self.stripNode[self.instStem(v)[\stemName]][\main], \thinOn, thinOn) };
~ce.feedbackUnguest = { |self, v| v.removeAt(\guestNext); case
	{ v[\ownGuest].notNil } { v[\ownGuest].removeAt(\leaving); if(v[\guest] !== v[\ownGuest]) { self.feedbackSeat(v, v[\ownGuest]) } }
	{ v[\guest].notNil } { var c = self.track.inst.columns[v[\ci]];
	v.removeAt(\guest); self.feedbackStrip(v, self.instStem(v).thinOnStrip.asInteger);
	// its own Space and Echo again
	v.removeAt(\ownSpace) !? { |x| self.instWriteControl(self.instSharedControl(v, \space), x, self.instSend) };
	self.feedbackJobs(v).indexOf(\echo) !? { |i| self.instEchoOf(v, self.instOwnValue(c, i + 1), self.instSend) };
	if(c[\focus] === v) { c.removeAt(\focus); self.instEditRefresh([c[\n]]) } } };
// a pad's cutoff bus and the synth that writes it, made once per track
~ce.feedbackCut = { |self, v| v[\guestCut] ?? {
	var bus = self.server.controlBusAllocator.alloc(1), id = self.server.nodeAllocator.alloc;
	self.server.sendMsg(\s_new, \ce_feedback_cut, id, 1, self.groups.ctl, \out, bus, \tone, ("c" ++ self.toneBus).asSymbol);
	v[\guestCut] = (bus: bus, node: id);
	v[\guestCut] } };
// what the column's three knobs do, nil for one without a shared job
~ce.feedbackJobs = { |self, v| (self.track.inst.columns[v[\ci]][\knobBind] ? []).collect { |b| case { b[\echo].notNil } { \echo } { b[\all].notNil } { b[\all].asSymbol } } };
~ce.feedbackStart = { |self, v, job| self.feedbackJobs(v).indexOf(job) !? { |i| self.track.inst.columns[v[\ci]][\knobStart][i] } ? 0 };
// how far Brightness at a place moves the cutoff: not at all where the knob starts, about three octaves up and down at its ends
~ce.feedbackMoved = { |self, at, start| 0.33 * if(at >= start) { (at - start) / (1 - start).max(0.01) } { (at - start) / start } };
// a guest's Space and Echo act on its pad's strip, Brightness and Complexity with its notes (feedbackNotes)
~ce.feedbackApply = { |self, v| var send = self.instSend, knobs = v[\guest][\knobs];
	knobs[\space] !? { |x| self.instSharedControl(v, \space) !? { |ctl| self.instWriteControl(ctl, x, send) } };
	knobs[\echo] !? { |x| self.instEchoOf(v, x, send) } };
// a pad of a column with new sounds goes on: the column's knobs take its values, also on every LC
~ce.feedbackFocus = { |self, v| var c = self.track.inst.columns[v[\ci]];
	if(c[\variants].any { |x| x[\guest].notNil }) { c[\focus] = v; self.instEditRefresh([c[\n]]) } };
~ce.feedbackShow = { |self, v| var c = self.track.inst.columns[v[\ci]]; if(c[\focus] === v) { self.instEditRefresh([c[\n]]) } };
// a column knob while new sounds are on the pads. The pad it shows takes the value; the others move the same share of the way
// to the same end, so they keep their differences and all reach 0 and 100 %. false: no new sound here
~ce.feedbackTurnKnob = { |self, c, k, value, send|
	var guests = c[\variants].select { |v| v[\guest].notNil }, focus = c[\focus], from, move, job, on;
	if(guests.isEmpty) { false } {
		from = self.instColumnValue(c, k); job = self.feedbackJobs(c[\variants][0])[k - 1];
		move = { |x| case { value == from } { x } { value > from } { x + ((1 - x) * (value - from) / (1 - from)) } { x * value / from } };
		on = c[\variants].select { |v| self.instOn(v) };
		if(focus.isNil or: { focus[\guest].isNil } or: { on.any { |v| v[\guest].isNil } }) { self.instOwnTurn(c, k, move.(self.instOwnValue(c, k)).clip(0, 1), send) };
		job !? { guests.do { |v| var guest = v[\guest];
			guest[\knobs][job] = if(v === focus) { value } { move.(guest[\knobs][job]).clip(0, 1) };
			self.feedbackApply(v);
			// the only one that plays: this is how the user wants it
			if(on.size == 1 and: { on[0] === v } and: { v === focus }) { guest[\turned] = true } } };
		true }
};
// what was turned since the last time, for the history: [(id, knobs) …]
~ce.feedbackTurned = { |self| self.track.inst.columns.collect { |c| c[\variants] }.flatten.collect { |v| v[\guest] }
	.select { |guest| guest.notNil and: { guest.removeAt(\turned) == true } }.collect { |guest| (id: guest[\id], knobs: guest[\knobs]) } };

// the notes of a guest at 16th k, from the pad's own slot (instrument.scd): only while the pad is on
~ce.feedbackNotes = { |self, v, k|
	var guest = v[\guest], hit = guest[\hits][(k % guest[\size]).asInteger], bar = (k / 16).floor, cut, msgs = [];
	if(self.instOn(v).not or: { guest[\silentInBreak] and: { self.track.breakAt(bar) } }) { [] } {
		cut = guest[\params][\filterCutoff] + self.feedbackMoved(guest[\knobs][\brightness] ? 0, self.feedbackStart(v, \brightness));
		if(guest[\cutNow] != cut) { guest[\cutNow] = cut; msgs = [(msg: [\n_set, guest[\cut][\node], \cut, cut])] };
		if(hit.isNil or: { hit[1] > (guest[\knobs][\complexity] ? 0) }) { msgs } {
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

// --- equal loudness, for guests that come without a level of their own (the render failed) ---
// The louder one of two sounds nearly always wins a comparison. So each guest plays its hardest hit once into a bus nobody hears,
// and gets the gain that brings it to the column's level. next: guests that are not on their pads yet. done: called when all are set (about 0.8 s; at once without a server).
~ce.feedbackLevels = { |self, vs, done, next|
	var server = self.server, heard = 0, buses, reply, guests = next ?? { vs.collect { |v| v[\guest] } }, open = guests.collect { |guest| guest[\mastered].not };
	guests = guests.select { |guest, i| open[i] }; vs = vs.select { |v, i| open[i] };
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
