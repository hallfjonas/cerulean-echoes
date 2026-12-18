// Instruments (PRD coupled-instrument, step A): sc/tracks/<id>/<id>.instrument is a stem track file (the fields of a
// .track, sc/lib/stemtrack.scd: name, tempo, frame, chapters, slots, backing, fx, start) plus the instrument's layout:
//   columns  [ (name, variants: [ (name, slot | pad, on) … ]) … ]   the 8 columns of the LC and the Launchpad, left to
//            right; a column's variants sit on the Launchpad rows 1-6, counted from the top. A variant is a stem column
//            of the track (slot: '1:1' … '2:7', or 'b:n', a backing stem) or one of the frame's pad voices (pad: the
//            Launchkey pad note whose voice it plays, the frame's padNotes); on: true = it plays from the start
//   level    the fader of every slot variant at the start (0..1); a backing stem's fader is its on / off
// Step A1: a tap on a variant's pad (shorter than ~ce.lpHoldSeconds) switches it on or off, several per column at once:
// a slot by its mute (at the next bar, as the LC's mute), a backing stem by its fader, a pad voice as a Launchkey pad
// tap does (~ce.lkToggle, at a level from the tap's velocity; it starts on the next bar). Lights (~ce.instLeds): a
// variant that plays stands bright in its column's colour, one waiting for the bar flashes, one that is off is dim.
// A pad held longer does nothing yet (later: variant level, edit focus); rows 7 (freeze) and 8 (coupling) are lit dim,
// the round buttons dark; they do nothing yet.
// ~ce.loadTrack (stemtrack.scd) loads a .instrument path with ~ce.loadInstrument.
(
~ce.lpHoldSeconds = 0.4;
// a column's colours on the Launchpad: [off, on] palette numbers (Launchpad X manual p. 12)
~ce.instColours = [[7, 5], [11, 9], [15, 13], [23, 21], [39, 37], [47, 45], [55, 53], [1, 3]];
~ce.loadInstrument = { |self, path, slots|
	var ce = self, json = self.readJSON(path), track = self.loadStemTrack(path, slots);
	var cols = (json[\columns] ? []).keep(8).collect { |c| (name: c[\name] ? "", variants: (c[\variants] ? []).keep(6).collect { |v|
		(name: v[\name] ? "", slot: v[\slot] !? { |s| s.asSymbol }, pad: v[\pad] !? { |p| p.asInteger }, on: v[\on] == true) }) };
	var level = (json[\level] ? 0.75).asFloat, start = (track.start ? ()).copy, cc = (start[\cc] ? ()).copy;
	var mute = (start[\mute] ? []).copy, build = track[\build], lkLeds = self[\lkLeds], mixChanged = self[\mixChanged];
	var held = ();
	cols = cols ++ Array.fill(8 - cols.size, { (name: "", variants: []) });
	// the start: every slot variant's fader at level, the ones not on muted; a backing stem's fader is its on / off
	cols.do { |c| c[\variants].do { |v| v[\slot] !? { |s| var f = self.slotCCs(s)[\fader];
		if(track.backing[s].notNil) { cc[f.asSymbol] = if(v[\on]) { level } { 0 } } {
			cc[f.asSymbol] = level; if(v[\on].not) { mute = mute.add(s.asString) } } } } };
	track.start = start.put(\cc, cc).put(\mute, mute);
	track.inst = (columns: cols, level: level);
	// the pad voices that are on start with the track (after setup has cleared the Launchkey's pads)
	track[\build] = { |t, ce2| build.(t, ce2);
		cols.do { |c| c[\variants].do { |v| if(v[\on] and: { v[\pad].notNil }) { ce2.instPadLevel(v[\pad], 0.75); ce2.lkOn[v[\pad]] = true } } };
		ce2.lpRepaint };
	track[\lpPress] = { |t, row, col, vel|
		ce.instVariant(row, col) !? { held[ce.lpNote(row, col)] = (vel: vel, at: Main.elapsedTime) } };
	track[\lpRelease] = { |t, row, col|
		held.removeAt(ce.lpNote(row, col)) !? { |press|
			if((Main.elapsedTime - press[\at]) < ce.lpHoldSeconds) { ce.instVariant(row, col) !? { |v| ce.instToggle(v, press[\vel]) } } } };
	track[\lpLeds] = { |t| ce.instLeds };
	track[\lpView] = { |t| (name: t.name, columns: cols.collect { |c| (name: c[\name], variants: c[\variants].collect { |v| v[\name] }) },
		rows: ["", "", "", "", "", "", "freeze", "coupling"], top: ["impulse", "dice", "", "", "", "", "", ""]) };
	// the lights follow what changes elsewhere: a mute that waited for the bar, a Launchkey pad
	self.mixChanged = { |s| mixChanged.value(s); s.lpRepaint };
	self.lkLeds = { |s| lkLeds.value(s); s.lpRepaint };
	track
};
~ce.instVariant = { |self, row, col| self.track[\inst] !? { |i| i.columns[col - 1] !? { |c| c[\variants][row - 1] } } };
// a variant plays (or will at the next bar: the mute's press is pending)
~ce.instOn = { |self, v| var t = self.track;
	case
	{ v[\pad].notNil } { self.lkOn[v[\pad]].notNil }
	{ v[\slot].isNil } { false }
	{ t.backing[v[\slot]].notNil } { self.val(self.slotCCs(v[\slot])[\fader]) > 0 }
	{ t.mix.muted.includes(v[\slot]).not } };
~ce.instPending = { |self, v| v[\slot].notNil and: { self.track.mix.pend.includes("mute " ++ v[\slot]) } };
~ce.instToggle = { |self, v, vel|
	var t = self.track, send = { |m| self.server.sendMsg(*m) };
	case
	{ v[\pad].notNil } { var on = self.lkOn[v[\pad]].isNil; if(on) { self.instPadLevel(v[\pad], vel) }; self.lkToggle(v[\pad], on) }
	{ v[\slot].isNil } { }
	{ t.backing[v[\slot]].notNil } { var f = self.slotCCs(v[\slot])[\fader];
		self.setCC(f, if(self.val(f) > 0) { 0 } { t.inst.level }, send) }
	{ self.mute(v[\slot]) };
	self.lpRepaint };
// a pad voice's level from the press's velocity, as a Launchkey tap sets it (the frame's lkPadVelocity)
~ce.instPadLevel = { |self, note, vel| self.track[\frame] !? { |f| f[\lkPadVelocity] } !? { |pv|
	self.lkPadSet[note] = (self.lkPadSet[note] ? ()).put(pv[\knob], pv[\from] + ((pv[\to] - pv[\from]) * vel.clip(0, 1))) } };
// every lit pad: the variants (on: bright, waiting for the bar: flashing, off: dim) and rows 7-8 dim under a column with variants
~ce.instLeds = { |self| var leds = ();
	self.track.inst.columns.do { |c, ci| var colour = self.instColours[ci];
		c[\variants].do { |v, ri| leds[self.lpNote(ri + 1, ci + 1)] = case
			{ self.instPending(v) } { [colour[1], 1] } { self.instOn(v) } { [colour[1], 0] } { [colour[0], 0] } };
		if(c[\variants].notEmpty) { [7, 8].do { |r| leds[self.lpNote(r, ci + 1)] = [1, 0] } } };
	leds };
)
