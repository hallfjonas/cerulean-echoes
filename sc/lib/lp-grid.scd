// The shared Launchpad layer (plan sc/PLAN-LAUNCHPAD-X.md): what every track that plays the Launchpad X has in common,
// on top of the driver (sc/lib/launchpad-x.scd). The instrument (sc/lib/instrument.scd) is the one way to play the
// Launchpad; this file holds the parts that are not about its variants:
//   ~ce.lpTop       the round top buttons' names by position, the same in every track (the view shows only the ones
//                   a track uses): 1 impulse, 2 freeze, 3 mod (LFO bank), 4 seq (step grid), 5 shift (held),
//                   6 capture (in seq; 021: build), 7 suggest (suggest.scd). Positions from the codex pilot (PRs 239-243).
//   ~ce.lpJobs      a stem's controls in one order for every stem: Level (unless the instrument mixes by column),
//                   its three knobs, its page knobs; (name, about, cc | page id)
//   ~ce.lpFollow    the Launchkey knobs 1-7 follow the focused variant (the sound tapped or selected last on the
//                   Launchpad): its jobs, as 019-lsd-opus-lp did for its stems. An instrument asks for it with
//                   "lkFollow": true. A drum pad that is the knobs' target keeps them (controls.scd, lkTarget); a
//                   variant that is a pad voice leaves knobs 1-7 empty. Knob 8 and the mod wheel stay the frame's.
(
~ce.lpTop = ["impulse", "freeze", "mod", "seq", "shift", "capture", "suggest", ""];
~ce.lpJobs = { |self, track, col|
	var jobs = List[], slot = col !? { |c| c[\slot] };
	col !? { var c = col[\stem][\controls];
		(if(track[\columnMix] == true) { [\k1, \k2, \k3] } { [\fader, \k1, \k2, \k3] }).do { |kk| c[kk] !? { |x|
			jobs.add((name: x[\label].asString, about: x[\about].asString, cc: col[\ccs][kk])) } };
		(self.pageCount(col) - 1).do { |i| var page = i + 2; (1..3).do { |n| self.pageKnob(col, page, n) !? { |k|
			jobs.add((name: k[\label], about: k[\about], page: self.pageId(slot, page, n))) } } } };
	jobs.keep(7) };
// the focused variant's stem column (nil: nothing focused yet, or a pad voice)
~ce.lpFocusCol = { |self, track| track.inst !? { |inst| inst[\focused] !? { |v| self.instStem(v) } } };
~ce.lpJobValue = { |self, j| if(j[\cc].notNil) { self.val(j[\cc]) ? 0 } { self.pageVal[j[\page]] ? 0 } };
// the Launchkey knobs 1-7 show the focused stem's values (the device's encoders take them over)
~ce.lpFollowSync = { |self| var t = self.track;
	if(t.notNil and: { t[\lkFollow] == true } and: { self.lkTarget.isNil }) {
		var jobs = self.lpJobs(t, self.lpFocusCol(t));
		(1..7).do { |i| var v = jobs[i - 1] !? { |j| self.lpJobValue(j) } ? 0;
			self.lkCC[20 + i] = v; self.lkKnobOut(20 + i, v); self.uiSend('/ce/lkcc', 20 + i, v) } } };
~ce.lpFollow = { |self, track|
	var ce = self, lkCtl = track[\lkCtl], lkKnobNames = track[\lkKnobNames];
	track[\lkFollow] = true;
	// controls.scd calls lkCtl with (ce, num, v, send); knobs 1-7 go to the focused stem's jobs, the rest to the frame
	track[\lkCtl] = { |ce2, num, v, send|
		if((21..27).includes(num)) {
			ce2.lpJobs(track, ce2.lpFocusCol(track))[num - 21] !? { |j|
				if(j[\cc].notNil) { ce2.setCC(j[\cc], v, send) } { ce2.setPage(j[\page], v, send) };
				// the LC shows the change when the focused variant is its column's active sound
				track.inst[\focused] !? { |fv| var c = track.inst.columns[fv[\ci]];
					if(ce2.instLast(c) === fv) { ce2.instShow(c, false) } } } } {
			lkCtl !? { |f| f.(ce2, num, v, send) } } };
	track[\lkKnobNames] = { |t| var jobs = ce.lpJobs(t, ce.lpFocusCol(t)), own = lkKnobNames !? { |f| f.(t) };
		(1..7).collect { |i| jobs[i - 1] !? { |j| [j[\name], j[\about]] } ? ["", ""] } ++ [own !? { |o| o[7] } ? ["", ""]] };
	track };
)
