// Instruments (PRD coupled-instrument, step A): sc/tracks/<id>/<id>.instrument is a stem track file (the fields of a
// .track, sc/lib/stemtrack.scd: name, tempo, frame, chapters, slots, backing, fx, start) plus the instrument's layout:
//   columns  [ (name, variants: [ (name, slot | pad, on, db) … ]) … ]   the 8 columns of the LC and the Launchpad, left
//            to right; a column's variants sit on the Launchpad rows 1-6, counted from the top. A variant is a stem of
//            the track (slot: '1:1' … '2:7', 'b:n' a backing stem, 'f:n' an fx stem) or one of the frame's pad voices
//            (pad: the Launchkey pad note whose voice it plays, the frame's padNotes); on: true = it plays from the
//            start; db: its gain in dB (the mix: a stem's fader is its level × this gain, a pad voice's notes are
//            multiplied by it through the frame, ~ce.instPadGain)
//            twin: a second stem of the same sound (021's 909 kick), twinDb: its gain (default db)
//   a column's knobs (optional, with performanceLayout): what its LC knobs 1-3 turn instead of Density / Variation /
//            Tone for the whole column; three entries, each one of (021's low and tops columns):
//              (slot, key: k1 | k2 | k3)             that stem's knob, under its own name
//              (slot, key: volume, label, start)     that variant's Volume
//              (wheel: [slots], label, start)        an endless knob that crossfades the variants' levels, off at 0
//              (all: brightness | complexity | …)    that job of every sound in the column that has it, by the same turn
//                                                    (start: where they all begin, and then each follows the knob itself)
//              (echo: true, label)                   the echo send of every sound in the column
//              (none: true)                          no job
//   an entry of the file's "patterns" (slot → patterns added to the stem's own): db: its level in dB against the
//            others; joins: per 16th the Complexity (0 to 1) from which it plays; accents: per 16th how hard (1 = as is)
//   a variant's made: (id, setup, octave, chord, break, level, size, params, hits, gain, knobs): the pad plays this new sound of the
//            pattern feedback (feedback-sounds.scd) in place of its slot's stem, whose strip it uses; name: the sound's
//   feedbackTrack: the track whose ranking history the feedback goes on with (tools/trajectory/pattern-feedback.mjs)
//   a variant's fill: true: a Complexity for a sound without its own (instrument-edit.scd, instFill); "more": the same on
//   top of its own Complexity, reach: so many 16ths after its last hit, also into the next bar (0: to the bar line)
//   a column's buttons (optional): (b1: [slots], b2: [slots]): the stems a button presses together, instead of the
//            active sound's; the view shows the first one's pattern and name. An entry (slot, key: b1) presses that
//            stem's button 1 instead: button 2 of 021's low column steps the subs' patterns
// ~ce.loadTrack (stemtrack.scd) loads a .instrument path with ~ce.loadInstrument.
//
// The Launch Control (columns 1-7): each column plays its ACTIVE sound with that sound's own controls, as in its stem
// track: knobs 1-3 = its k1-k3 (a pad voice: its own three, named by its frame, ~ce.lkPadKnobName: e.g. Rate,
// Cluster, Space), the fader = its level, button 1 = its Pattern,
// button 2 = its own button 2 (add-on). The active sound of a column = the variant pressed last in that Launchpad
// column (~ce.instLast; nothing pressed yet: the column's first). Every sound starts at level 0. The stems sit on CCs +
// 256 (~ce.instShift), so no LC control reaches a stem directly: the LC's CCs (knobs 13-35, faders 5-11, buttons
// 37-43 / 45-51) are hooked here and passed to the active sound's slot CCs; when the active sound changes, the LC's
// CCs take its values without acting (instQuiet): the knob LEDs and the view follow, and the fader's new value releases
// its pickup (controls.scd: a device's fader changes nothing until it meets the value), so a switch never jumps a level.
// The LC's knob displays and the view's names are the active sound's own control names (ctlRowName, colName, instUi).
// Column 8 is the frame's (its @ctl tags; Chapter, Break).
// Held Solo/Arm and Mute/Select (DAW CC 65 / 66 of an LC, or the computer keys) are kept per device here, as the stem
// tracks' surface (lcxl3-surface.scd) does; the surface is off on an instrument (its frame: surface: false). Held
// Solo/Arm + button 1: solo the column; held Mute/Select + button 2: mute it (both at the next bar). While one is held,
// the other column buttons do nothing.
// The Launchpad (sc/lib/launchpad-x.scd; virtual: sc/ui/instrument.html):
//   tap a variant          a toggle: one that is off: on at once and active; one that plays: off at once, active or
//                          not (an active one stays active, so the LC keeps its controls). On / off: a slot stem by its mute (a muted
//                          stem keeps playing at gain 0, so it comes back on the beat), a backing or fx stem by its
//                          fader (from its next note), a pad voice as a Launchkey pad tap (~ce.lkToggle; the frame
//                          starts it on the next 16th)
//   long press (≥ ~ce.lpHoldSeconds; virtual: right-click)   active, without switching it on or off
//   row 7 of a focused variant with freeze: true           tap: queue freeze/unfreeze; hold: queue reset
//   row 8 of a focused variant with shape: true            queues the alternate rhythm and its Shape controls
//   top button 1 (impulse) a toggle: lit while on (no sound job yet); the other top buttons: no job
//   column 8, side buttons the frame's (optional): lpPad8: { |frame, track, row, down| } a pad of column 8 pressed /
//                          let go; lpSide: { |frame, track, n, down| } a round side button (n 1-8 from the top);
//                          lpLeds8: { |frame, track| } → their lights (number → [colour, channel]); lpLabels: (pads:
//                          [8 names of column 8, from the top], side: [8 names of the side buttons]) for the view;
//                          ccStart: (cc: value) start values of CCs only the frame sets
// Lights (~ce.instLeds): a variant that plays stands bright in its column's colour, one that is off is dim; rows 7-8
// of columns 1-7 light only for Freeze or Shape. Column 8 and the side buttons follow the frame.
(
~ce.lpHoldSeconds = 0.4;
~ce.instShift = 256;
// a pad voice's knobs on the LC (its knobs 1-8, ~ce.lkPadValue; named by ~ce.lkPadKnobName): its Level on the fader,
// its own three (knobs 2-4, the Launchkey's knobs 2-4 too) on knobs 1-3
~ce.instPadKnobs = (level: 1, own: [2, 3, 4]);
// a column's colours on the Launchpad: [off, on] palette numbers (Launchpad X manual p. 12)
~ce.instColours = [[7, 5], [11, 9], [15, 13], [23, 21], [39, 37], [47, 45], [55, 53], [1, 3]];

~ce.loadInstrument = { |self, path, slots|
	var ce = self, json = self.readJSON(path), shift = self.instShift, slotCCs = self[\slotCCs], track, cols;
	var start, mute, build, held = (), lkLeds = self[\lkLeds], mixChanged = self[\mixChanged], applyStart = self[\applyStart];
	var dawButton = self[\dawButton], columnButton = self[\surfColumnButton], ctlRowName = self[\ctlRowName], surfTopRgb = self[\surfTopRgb];
	var colName = self[\colName], mods = (), swallow = Set[], freezeHeld = (), globalHeld = Set[];
	// An explicit start list enables these slots without changing an older instrument's variant defaults.
	var unmute = (json[\start] ? ())[\unmute] ? [];
	var playing = (json[\start] ? ())[\instrument] !? { |saved| saved[\playing] };
	var column = { |c, ci| var vs = (c[\variants] ? []).keep(6).collect { |v|
			var on = if(playing.notNil) { playing.includesEqual(self.instVariantId(v).asString) } {
				v[\on] == true or: { v[\slot].notNil and: { unmute.includesEqual(v[\slot]) } }
			};
			(name: v[\name] ? "", ci: ci, slot: v[\slot] !? { |s| s.asSymbol }, pad: v[\pad] !? { |p| p.asInteger },
				on: on, playing: on, level: 0, gain: (v[\db] ? 0).asFloat.dbamp, twinGain: (v[\twinDb] ? v[\db] ? 0).asFloat.dbamp,
				freeze: v[\freeze].asString == "true", shape: v[\shape].asString == "true", edit: v[\edit],
				seqProfile: v[\seqProfile] !? (_.asSymbol), twin: v[\twin] !? (_.asSymbol),
				complexity: v[\complexity].asString == "true",
				made: v[\made], kickActivity: v[\kickActivity].asString == "true", fill: v[\fill].asString == "true",
				fillReach: if(v[\fill].asString == "more" or: { v[\reach].notNil }) { (v[\reach] ? 0).asString.asInteger }) };
		(name: c[\name] ? "", n: ci + 1, variants: vs, down: (), knobBind: c[\knobs], buttonBind: c[\buttons], sets: c[\sets], startSet: c[\startSet] !? { |n| n.asString.asInteger }) };
	// the stems' CCs move up (a fresh core per load, sc/engine.scd: the next track gets the plain numbers back)
	self.cc = 0 ! (256 + shift);
	self.slotCCs = { |s, slot| var c = slotCCs.value(s, slot);
		if("12".includes(slot.asString[0])) { c.collect { |x| x + shift } } { c } };
	json[\ccCount] = 256 + shift;
	// Separate the globals' audio buses from the physical knobs that a held stem borrows.
	self[\instGlobalCCs] = if((json[\performanceLayout].asString == "true") and: { json[\columnMix].asString == "true" }) {
		[420, 421, 422]
	};
	track = self.loadStemTrack(path, slots, json);
	track[\texturePatch] = json[\texturePatch].asString == "true";
	track[\columnMix] = json[\columnMix].asString == "true";
	track[\performanceLayout] = track[\columnMix] and: { json[\performanceLayout].asString == "true" };
	track[\seqGrid] = track[\performanceLayout] and: { json[\seqGrid].asString == "true" };
	if(track[\seqGrid]) { track[\seqBankFile] = path.splitext[0] ++ "-patterns.json" };
	// pattern suggestions (suggest.scd)
	if(track[\seqGrid]) { json[\suggest] !? { |s| track[\suggest] = (energy: (s[\energy] ? 5).asString.asFloat,
		sounds: (s[\sounds] ? []).collect(_.asSymbol)) } };
	// the sounds whose patterns can be compared (feedback.scd)
	if(track[\seqGrid]) { json[\feedback] !? { |sounds| track[\feedback] = sounds.keys.collect(_.asSymbol); track[\moods] = json[\chapters] } };
	if(track[\performanceLayout]) { track[\drumSlots] = (json[\drumBank] ? []).keep(8).collect(_.asSymbol) };
	cols = (json[\columns] ? []).keep(8).collect(column);
	if((track[\feedback] ? []).any { |key| key.asString.beginsWith("new:") }) { self.feedbackLoad } {
		if(cols.any { |c| c[\variants].any { |v| v[\made].notNil } }) { Error("a pad's made needs feedback with new: sounds").throw } };
	if(cols.size < 8) { cols = cols ++ (cols.size..7).collect { |ci| column.((), ci) } };
	// the start: every stem variant's fader at 0 (level 0; a backing stem's fader too, stemtrack.scd starts it at 1),
	// the slot stems not on muted; the LC's knobs and faders take the active sounds' values after the build (instShowAll)
	start = (track.start ? ()).copy; mute = (start[\mute] ? []).reject { |s| unmute.includesEqual(s) };
	cols.do { |c| c[\variants].do { |v| [v[\slot], v[\twin]].reject(_.isNil).do { |s| track.ccStart[self.slotCCs(s)[\fader]] = 0;
		if(track.columns[s].notNil) {
			if(v[\on].not) { if(mute.includesEqual(s.asString).not) { mute = mute.add(s.asString) } } {
				if(playing.notNil) { mute = mute.reject { |id| id.asString == s.asString } }
			}
		} } } };
	(5..36).do { |c| track.ccStart[c] = 0 };
	// the backing and fx stems' knobs start at their stem's defaults, as the slot stems' do (pagesLoad); in 030 they start at 0
	if(track[\seqGrid]) { track.backing.do { |col| [\k1, \k2, \k3].do { |key|
		track.ccStart[col[\ccs][key]] = self.numOf(col[\stem][\controls][key][\default] ? 0) } } };
	(track[\frame][\ccStart] ? ()).keysValuesDo { |c, v| track.ccStart[c.asInteger] = v };
	if(track[\texturePatch]) {
		track.maps.putAll(track[\frame][\textureMaps] ? ());
		track.ccStart.putAll(track[\frame][\textureCcStart] ? ()) };
	track.start = start.put(\mute, mute);
	// bySlot / byPad: a variant by its stem's slot or its pad note; top: the Launchpad's top buttons' toggles (1 impulse)
	track.inst = (columns: cols, bySlot: (), byPad: (), top: false ! 8, fillSlot: json[\fillSlot] !? (_.asSymbol));
	cols.do { |c| c[\variants].do { |v| v[\slot] !? { |s| track.inst.bySlot[s] = v }; v[\pad] !? { |p| track.inst.byPad[p] = v } } };
	track.tagLines = self.instTags(track);
	// a pattern of the file's "patterns" with its own level, Complexity steps or accents (instrument-edit.scd, instPatternShape)
	if((json[\patterns] ? ()).any { |own| own.any { |p| [\db, \joins, \accents].any { |key| p[key].notNil } } }) { var step = track[\slotStep];
		track[\slotStep] = { |t, slot, k| var notes = step.(t, slot, k), v = t.inst.bySlot[slot];
			if(v.notNil) { ce.instPatternShape(v, k, notes) } { notes } } };
	// the sounds whose Complexity the instrument plays (instrument-edit.scd, instFill)
	if(track[\performanceLayout] and: { track.inst.bySlot.values.any { |v| v[\fill] or: { v[\fillReach].notNil } } }) { var step = track[\slotStep];
		track[\slotStep] = { |t, slot, k| var notes = step.(t, slot, k), v = t.inst.bySlot[slot];
			if(v.notNil and: { v[\fill] or: { v[\fillReach].notNil } } and: { (ce.instPatternAt(v, k) ? ())[\joins].isNil }) { ce.instFill(v, k, notes) } { notes } } };
	// a pad that plays a new sound (feedback-sounds.scd)
	if(track[\feedback].notNil) { var step = track[\slotStep];
		track[\slotStep] = { |t, slot, k| var v = t.inst.bySlot[slot];
			if(v.notNil and: { v[\guestNext].notNil } and: { (k % 16) == 0 }) { ce.feedbackTurn(v) };
			if(v.isNil or: { v[\guest].isNil }) { step.(t, slot, k) } {
				// the pad's own sound only keeps its control messages
				step.(t, slot, k).select { |n| n[\msg].notNil } ++ ce.feedbackNotes(v, k) } } };
	// the steps each sound last played (the grid shows them for a sound without a sequencer)
	if(track[\seqGrid]) { var step = track[\slotStep];
		track[\slotStep] = { |t, slot, k| var notes = step.(t, slot, k), v = t.inst.bySlot[slot];
			v !? { v[\played] = v[\played] ?? { false ! 16 };
				v[\played][(k % 16).asInteger] = notes.any { |n| n.isKindOf(Dictionary) and: { n[\instrument].notNil } } };
			notes } };
	build = track[\build];
	track[\build] = { |t, ce2| build.(t, ce2); ce.instBuild(t); if(t[\seqGrid]) { ce.instGridBuild(t) }; ce2.lpRepaint };
	track[\lpPress] = { |t, row, col, vel| case
		{ t[\seqGrid] and: { ce.feedbackIsPick(row, col) } } { ce.feedbackPick(row, col) }
		{ t[\seqGrid] and: { ce.feedbackIsPad(row, col) } } { ce.feedbackTap(row - 1, col) }
		{ t[\seqGrid] and: { ce.instBankMode.not } and: { row >= 7 } } { ce.instGridStep((row - 7) * 8 + col - 1) }
		{ ce.instSeqMode and: { row >= 7 } } { ce.instSeqStep((row - 7) * 8 + col - 1) }
		{ ce.instBankMode and: { col <= 7 and: { row >= 7 } } } { ce.instBankPad(row, col) }
		{ col == 8 and: { row <= 6 } and: { t.inst[\setsOf].notNil } } { ce.instSetPick(row - 1) }
		{ col == 8 } { globalHeld.add(row); ce.instPad8(t, row, true) }
		{ row == 7 } { ce.instFreezeStem(cols[col - 1]) !? { |stem|
			freezeHeld[col] = (at: Main.elapsedTime, stem: stem) } }
		{ row == 8 } { ce.instShapeStem(cols[col - 1]) !? { |stem|
			ce.performSeqShapeToggle(stem); ce.lpRepaint } }
		{ ce.instVariant(row, col) !? { |v| var note = ce.lpNote(row, col), prior = held[note];
			var press = (at: Main.elapsedTime, note: note, variant: v);
			if(prior.notNil) { ce.instEndEdit(t, prior) };
			held[note] = press;
			// the grid follows the pad; with Shift, a tap only targets it
			if(t[\seqGrid]) { press[\targetOnly] = t.inst[\shift] == true; ce.instSetTarget(v) };
			if(ce.instBankMode.not and: { ce.instEditable(t, v) }) { var begin = { ce.instBeginEdit(t, held, press); nil };
				if(ce.lpHoldSeconds <= 0) { begin.value } { SystemClock.sched(ce.lpHoldSeconds, begin) } }
		} } };
	track[\lpRelease] = { |t, row, col| case
		{ col == 8 and: { globalHeld.includes(row) } } { globalHeld.remove(row); ce.instPad8(t, row, false) }
		{ (ce.instSeqMode or: { t[\seqGrid] and: { ce.instBankMode.not } }) and: { row >= 7 } } { }
		{ ce.instBankMode and: { col <= 7 and: { row >= 7 } } } { }
		{ col == 8 } { }
		{ row == 7 } { freezeHeld.removeAt(col) !? { |p|
			ce.performSeqAction(p[\stem], if((Main.elapsedTime - p[\at]) >= ce.lpHoldSeconds) { \reset } { \toggle });
			ce.lpRepaint } }
		{ held.removeAt(ce.lpNote(row, col)) !? { |p| var v = p[\variant];
			case
			{ t.inst[\editing] === p } { ce.instEndEdit(t, p) }
			{ p[\targetOnly] == true } { ce.instSelect(v) }
			{ p[\edited] != true and: { (Main.elapsedTime - p[\at]) < ce.lpHoldSeconds } } { ce.instTap(v) }
			{ ce.instEditable(t, v).not } { ce.instSelect(v) }
		} } };
	track[\lpCancel] = { |t, row, col|
		if(col == 8 and: { globalHeld.includes(row) }) { globalHeld.remove(row); ce.instPad8(t, row, false) };
		if(row == 7) { freezeHeld.removeAt(col) } {
			held.removeAt(ce.lpNote(row, col)) !? { |p| ce.instEndEdit(t, p) }
		}
	};
	// Boundary changes repaint the pads and refresh the LC when the page or its values change.
	if(track.inst.bySlot.values.any { |v| v[\freeze] or: { v[\shape] } }) {
		self.performSeqChanged = { |s, stem, action|
			if(s.track === track) { track.inst.bySlot[stem[\slot]] !? { |v| var c = cols[v[\ci]];
				if([\reset, \shape].includes(action) and: { track[\columnMix] or: { s.instLast(c) === v } }) {
					s.instShow(c); s.instLcNames(c[\n]) };
				s.lpRepaint; s.drumFeedback } } } };
	// the virtual Launchpad's right-click: active, nothing switched
	track[\lpFocus] = { |t, row, col| if(row <= 6 and: { col <= 7 } and: { ce.feedbackIsPad(row, col).not }) {
		ce.instVariant(row, col) !? { |v|
			if(t[\seqGrid]) { ce.instSetTarget(v) };
			case
			{ ce.instSeqMode } { ce.instSeqFocus(t, v) }
			{ t[\performanceLayout] and: { ce.instBankMode.not } } { ce.instPerformanceFocus(t, row, col, v) }
			{ ce.instSelect(v) } }
	} };
	// The instrument's performance edge. The focused phrase owns Freeze; Mod toggles the patch panel.
	track[\lpButton] = { |t, where, n, down| case
		{ where == \side and: { t[\seqGrid] and: { ce.instGridSide(n, down) } } } { }
		{ where == \side } { t[\frame][\lpSide] !? { |f| f.(t[\frame], t, n, down) } }
		{ n == 5 and: { t[\performanceLayout] } } {
			t.inst[\shift] = down;
			t.inst[\editing] !? { |p| ce.instEditRefresh(p[\columns]) };
			// the side buttons' other jobs
			if(t[\seqGrid]) { ce.lpRepaint }
		}
		{ t[\seqGrid] and: { n == 6 } } { if(t[\frame][\topBuild] == true) { t[\frame].instHold(t, \tension, down) } }
		{ t[\seqGrid] and: { n == 7 } } { if(down) { ce.instSuggest } }
		{ t[\seqGrid] and: { n <= 2 } } { if(down) { ce.instGridPattern([1, -1][n - 1]) } }
		{ n == 6 and: { down and: { ce.instSeqMode } } } {
			ce.instSeqCapture
		}
		{ down and: { n == 1 } } { ce.instTop(t, 1) }
		{ down and: { n == 2 and: { t.livePatches.notEmpty } } } {
			ce.instFocusedFreeze !? { |stem| ce.performSeqAction(stem, \toggle); ce.lpRepaint } }
		{ down and: { n == 3 and: { t.livePatches.notEmpty } } } {
			if(ce.lfoBank.notNil) {
				freezeHeld.clear;
				if(ce.instSeqMode) { ce.instToggleSeq(t) };
				t.inst[\editing] !? { |edit| ce.instEndEdit(t, edit) };
				t.inst.top[2] = t.inst.top[2].not;
				ce.instEditRefresh([1])
			} { ce.instTop(t, 3) }
		}
		{ down and: { n == 4 and: { t[\performanceLayout] } } } {
			freezeHeld.clear;
			ce.instToggleSeq(t)
		}
	};
	track[\lpLeds] = { |t| ce.instLeds };
	// the view's names: column 8's and the side buttons' from the frame (lpLabels)
	track[\lpView] = { |t| var lb = t[\frame][\lpLabels] ? ();
		var side = if(t[\texturePatch]) { t[\frame][\textureSideLabels] !? { |names| names.(t[\frame], t) } } ? lb[\side] ? ("" ! 8);
		// the top buttons' names by position (lp-grid.scd), only those this instrument uses
		var top = ce.lpTop.collect { |name, i| case
			{ i == 0 } { name }
			{ i <= 2 and: { t[\seqGrid] } } { if(i == 1) { "next" } { "prev" } }
			{ i <= 2 } { if(t.livePatches.notEmpty) { name } { ["dice", ""][i - 1] } }
			{ i <= 4 } { if(t[\performanceLayout]) { name } { "" } }
			{ i == 5 and: { t[\seqGrid] } } { if(t[\frame][\topBuild] == true) { "build" } { "" } }
			{ i == 5 } { if(ce.instSeqMode) { name } { "" } }
			{ i == 6 } { if(ce.instGrid and: { ce.instSuggests(ce.instTarget) }) { name } { "" } }
			{ name } };
		if(t[\seqGrid]) { side = side.collect { |label, i| if(ce.instGridSideOwn(i + 1)) { ce.instGridSides[i + 1] } { label } } };
		(name: t.name, columns: cols.collect { |c, ci| (name: c[\name], title: if(ci == 7) { t.inst[\setsOf] !? { |open| open[\name] } }, variants: case { ci == 7 and: { t.inst[\setsOf].notNil } } { t.inst[\setsOf][\sets].collect { |set| set[\name] }.extend(8, "") }
			{ ci == 7 and: { lb[\pads].notNil } } { lb[\pads] }
			{ ce.feedbackIsPad(1, ci + 1) } { ce.feedbackAt(ci + 1)[\names] } {
			c[\variants].collect { |v| self.instPadName(v) } }, editable: c[\variants].collect { |v| ce.instEditable(t, v) }) },
			rows: "" ! 8, top: top, side: side, feedback: ce.feedbackView, picked: ce.feedbackPicked, bank: ce.bankView, mod: if(t.livePatches.notEmpty) { t.inst.top[2] },
			seq: case { t[\seqGrid] and: { ce.instBankMode.not } and: { ce.instTarget.notNil } } { ce.instGridView } { ce.instSeqMode } { ce.instSeqView },
			freeze: cols.collect { |c| (self.instFreezeState(c) ? "").asString },
			shape: cols.collect { |c| (self.instShapeState(c) ? "").asString },
			texture: t[\frame][\lpTexture] !? { |f| f.(t[\frame], t) }) };
	track[\uiCols] = { |t, ce2| ce.instUi };
	// "lkFollow": true: the Launchkey knobs 1-7 follow the focused variant (lp-grid.scd)
	if(json[\lkFollow].asString == "true") { self.lpFollow(track) };
	// the lights follow what changes elsewhere: a mute that waited for the bar, a Launchkey pad; the LC view's mutes are
	// the columns' (the stems' own mutes are the variants' on / off, shown on the Launchpad)
	self.mixChanged = { |s| mixChanged.value(s); s.lpRepaint };
	self.lkLeds = { |s| lkLeds.value(s); s.lpRepaint };
	// the start's mutes take over at once (pause.scd) without a mixChanged: lights anew, else they flash on; a start's
	// LC values went to the active sounds: the LC shows them again
	self.applyStart = { |s, st, send|
		if(s.instGlobalCCs.notNil) {
			var cc = (st[\cc] ? ()).copy;
			s.instGlobalCCs.do { |target, i|
				cc.removeAt(s.instKnobCC(8, i + 1).asSymbol) !? { |v| cc[target.asSymbol] = v }
			};
			st = st.copy.put(\cc, cc)
		};
		if(track[\performanceLayout]) { s.instSharedStarts(send) };
		applyStart.value(s, st, send);
		if(s.instGlobalCCs.notNil) { s.instEditRefresh([8]) };
		if(track[\performanceLayout]) { s.instRestorePerformance(st[\instrument], send) };
		// a start's CCs end at 1, a sound's level × its gain (db) may be higher
		track.inst.columns.do { |c| s.instLevels(c, send) };
		s.instShowAll; s.lpRepaint
	};
	self.mixUi = { |s, m| s.instMix };
	// held Solo/Arm and Mute/Select per device (lcxl3-daw.scd hands every LC's and the keys' named buttons here); a
	// column button while one is held: solo (button 1) or mute (button 2) the column, the rest does nothing; its release
	// is swallowed too. Without a held modifier the buttons go on as before (the surface is off: their CCs, instButton).
	self.dawButton = { |s, uid, num, val| var name = s.dawButtons[num];
		if([\solo, \mute].includes(name)) { if(val > 0) { mods[uid] = name } { if(mods[uid] == name) { mods.removeAt(uid) } } };
		dawButton.value(s, uid, num, val) };
	self.surfColumnButton = { |s, uid, num, val| var n = (num - 37) % 8 + 1, key = "% %".format(uid, num), m = mods[uid];
		case
		{ val <= 0 and: { swallow.includes(key) } } { swallow.remove(key); true }
		{ val <= 0 or: { m.isNil } or: { n > 7 } } { columnButton.value(s, uid, num, val) }
		{ swallow.add(key);
			if(num <= 44) { if(m == \solo) { s.instSolo(cols[n - 1]) } } { if(m == \mute) { s.instMute(cols[n - 1]) } };
			true } };
	// the LC's displays of columns 1-7: the active sound's name (line 1) and its own control names, not the @ctl tags
	// the open column's top button is yellow
	self.surfTopRgb = { |s, st, k| if(s.track === track and: { track.inst[\setsOf] !? { |c| c[\n] == (k - 4) } ? false }) {
		s.surfColours[\soloed][1] } { surfTopRgb.value(s, st, k) } };
	self.ctlRowName = { |s, tags, m, col, row| case
		{ s.track === track and: { col == 8 and: { row.asString.beginsWith("k") and: { s.instEditColumn(col) } } } } {
			s.instEditName(col, row.asString[1].digit) }
		{ col <= 7 and: { s.track === track } } { s.instRowName(cols[col - 1], row.asString) }
		{ ctlRowName.value(s, tags, m, col, row) } };
	self.colName = { |s, tags, m, col| if(s.track === track and: { col <= 7 or: { s.instEditColumn(col) } }) {
		if(s.instEditColumn(col)) { s.instEditGroup(col) } {
			if(track[\columnMix]) { cols[col - 1][\name] } { s.instLast(cols[col - 1]) !? { |v| v[\name] } ? "" } }
	} { colName.value(s, tags, m, col) } };
	track
};
~ce.instKnobCC = { |self, n, k| [12, 20, 28][k - 1] + n };
~ce.instSend = { |self| { |m| self.server.sendMsg(*m) } };
// the instrument's control lines: the frame's, Mode 1 only (one LC page; the LC view then shows one panel)
~ce.instTags = { |self, track|
	["// @layout % (instrument)".format(track.name)]
		++ File.readAllString(track[\frameFile]).split($\n).select { |l| l.beginsWith("// @") } };

// Build (after the frame's): the hooks of the backing and fx stems the Launchpad plays (as stemtrack.scd gives its
// slots), the LC's columns 1-7 (mute and solo latches, knobs, fader, buttons), the pad voices that start on, the levels
~ce.instBuild = { |self, t| var cols = t.inst.columns;
	t.inst.bySlot.keysValuesDo { |slot, v| t.backing[slot] !? { |col| var cc = self.slotCCs(slot);
		[\k1, \k2, \k3, \fader].do { |kk| self.onCC(cc[kk], { |x, send| col.refreshStates(send) }) };
		self.onCC(cc[\b2], { |x, send| col.b2Change(x, send) });
		self.onPress(cc[\b1], { col.pressB1 }) } };
	cols.do { |c| var n = c[\n];
		c[\variants].do { |v| if(v[\on] and: { v[\pad].notNil }) { self.lkOn[v[\pad]] = true } };
		if(t[\columnMix] and: { n <= 7 }) { self.instColumnStart(c) };
		if(t[\performanceLayout] and: { n <= 7 }) { c[\variants].do { |v| self.instRegisterPerformanceParams(v) }; self.instBindStart(c) };
		if(t[\feedback].notNil and: { n <= 7 }) { c[\knobStart] = (1..3).collect { |k| self.instColumnValue(c, k) } };
		if(n <= 7) {
			c[\muteL] = self.latch(1, 0, { |i| self.instLevels(c, self.instSend); self.uiPush });
			c[\soloL] = self.latch(1, 0, { |i| cols.do { |x| self.instLevels(x, self.instSend) }; self.uiPush });
			(1..3).do { |k| self.onCC(self.instKnobCC(n, k), { |x, send| self.instKnob(c, k, x, send) }) };
			self.onCC(4 + n, { |x, send| self.instFader(c, x, send) });
			self.onCC(36 + n, { |x, send| self.instButton(c, \b1, x, send) });
			self.onCC(44 + n, { |x, send| self.instButton(c, \b2, x, send) }) };
		self.instLevels(c, nil) };
	self.instGlobalCCs !? { |globals|
		globals.do { |target, i| self.onCC(self.instKnobCC(8, i + 1), { |x, send|
			if(self.instQuiet != true) {
				if(self.instEditColumn(8)) { self.instEditTurn(8, i + 1, x, send) } { self.setCC(target, x, send) }
			}
		}) }
	};
	cols.do { |c| c[\variants].do { |v| v[\made] !? { self.feedbackMakeOwn(v) } } };
	self.instShowAll(false, { |m| });
	if(self.drumSlots.notEmpty) {
		t[\drumReady] = true;
		self.drumSlots.do { |slot|
			if(t.inst.bySlot[slot].notNil) {
				var cc = self.slotCCs(slot);
				[\k1, \k2, \k3].do { |key| self.onCC(cc[key], { self.drumFeedback }) }
			}
		};
		self.refreshDrumPorts
	}
};

// the column is heard: not muted, and no other column soloed unless this one is
~ce.instHeard = { |self, c| var on = { |l| l !? { |x| x.now == 1 } ? false };
	(c[\hush] == true).not and: { on.(c[\muteL]).not } and: { self.track.inst.columns.any { |x| on.(x[\soloL]) }.not or: { on.(c[\soloL]) } } };
// a column's variants at their levels: a stem's fader = its level × its gain (0 while the column is not heard; a
// backing or fx stem's also while it is off), a pad voice's Level knob = its level (its gain: instPadGain)
~ce.instLevels = { |self, c, send| var t = self.track, heard = self.instHeard(c).binaryValue;
	var columnLevel = c[\level] ? 1;
	c[\variants].do { |v| var lv = v[\level] * (v[\wheel] ? 1) * columnLevel * heard;
		case
		{ v[\pad].notNil } { if(t[\columnMix].not) {
			self.lkPadSet[v[\pad]] = (self.lkPadSet[v[\pad]] ? ()).put(self.instPadKnobs[\level], lv) } }
		{ v[\slot].isNil } { }
		{ t.backing[v[\slot]].notNil } { self.setCC(self.slotCCs(v[\slot])[\fader], if(v[\playing]) { lv * v[\gain] } { 0 }, send) }
		{ self.setCC(self.slotCCs(v[\slot])[\fader], lv * v[\gain], send) };
		v[\twin] !? { |slot| self.setCC(self.slotCCs(slot)[\fader],
			v[\level] * (v[\twinWheel] ? 1) * columnLevel * heard * v[\twinGain], send) } } };
// a pad voice's gain (its variant's db; the frame's padNotes multiplies its notes by it), 1 without a variant
~ce.instPadGain = { |self, note| self.track !? { |t| t[\inst] !? { |i| i.byPad[note] !? { |v|
	if(t[\columnMix]) { var c = i.columns[v[\ci]]; v[\gain] * v[\level] * c[\level] * self.instHeard(c).binaryValue }
		{ v[\gain] }
} } } ? 1 };

// The LC's controls of column c reach its active sound (not while the LC only shows a new sound's values: instQuiet)
~ce.instKnob = { |self, c, k, x, send| if(self.instQuiet != true) {
	case
	{ c[\n] == 1 and: { self.instBankMode } } {
		self.setPatchParam(self.bankParam(self.lfoBank[\selected], self.bankKnobs[k - 1]), x, send) }
	{ self.instEditColumn(c[\n]) } { self.instEditTurn(c[\n], k, x, send) }
	{ self.track[\columnMix] } { self.instColumnTurn(c, k, x, send) }
	{ self.instLast(c) !? { |v|
	var shape = self.instShapeActiveStem(v);
	case
	{ shape.notNil } { if(self.performSeqShapeKnob(shape, k, x)) { self.lpRepaint; self.uiPush } }
	{ v[\pad].notNil } { var pk = self.instPadKnobs[\own][k - 1];
		self.lkPadSet[v[\pad]] = (self.lkPadSet[v[\pad]] ? ()).put(pk, x) }
	{ v[\slot].notNil } { self.setCC(self.slotCCs(v[\slot])[[\k1, \k2, \k3][k - 1]], x, send) } } } } };
~ce.instFader = { |self, c, x, send| if(self.instQuiet != true) { if(self.track[\columnMix]) {
	c[\level] = x; self.instLevels(c, send)
} { self.instLast(c) !? { |v| v[\level] = x; self.instLevels(c, send) } } } };
// what a button of column c presses, as [variant, that stem's button]: the ones its instrument file names (buttons),
// else the active sound's own
~ce.instButtonTargets = { |self, c, which| (c[\buttonBind] ? ())[which] !? { |entries|
	if(entries.isString) { [] } { entries.collect { |e| if(e.isKindOf(Dictionary)) { [self.track.inst.bySlot[e[\slot].asSymbol], e[\key].asSymbol] } {
		[self.track.inst.bySlot[e.asSymbol], which] } } } } ?? { [[self.instLast(c), which]].reject { |x| x[0].isNil } } };
// a button that is a job of its column, held: "double" (kicks on every 8th), "fill" (the fill sound plays), "mute"
~ce.instButtonJob = { |self, c, which| var job = (c[\buttonBind] ? ())[which]; if(job.isString) { job.asSymbol } };
~ce.instJobButton = { |self, c, job, down, send|
	var inst = self.track.inst, fill = inst.fillSlot;
	switch(job,
		\double, { inst[\double] = down },
		\mute, { c[\hush] = down; self.instLevels(c, send) },
		\fill, { c[\filling] = down });
	if(fill.notNil and: { c[\variants].any { |v| v[\seqProfile] == \hat } }) {
		self.setCC(self.slotCCs(fill)[\fader],
			if(c[\filling] == true and: { self.instHeard(c) }) { -22.dbamp * (c[\level] ? 1) } { 0 }, send) };
	self.lpRepaint; self.uiPush
};
// a button (b1 / b2): its press and its release go to the slot CCs of the sounds it pressed (a stem
// track's hooks: Pattern at the next bar, the add-on's hold / toggle / step); a pad voice has neither
// In an instrument with suggestions (suggest.scd) a tap of button 1 opens the column's patterns on Launchpad column 8;
// held (lpHoldSeconds) it is the button described here.
~ce.instButton = { |self, c, which, x, send| if(self.instQuiet != true) {
	if(which == \b1 and: { self.track[\suggest].notNil }) { self.instSuggestButton(c, x, send) } { self.instButtonPress(c, which, x, send) } } };
~ce.instSuggestButton = { |self, c, x, send| var press, hold, track = self.track;
	if(x > 0.5) {
		press = (held: false);
		c[\b1Press] = press;
		hold = { if(self.track === track and: { c[\b1Press] === press }) { press[\held] = true; self.instButtonPress(c, \b1, 1, self.instSend) }; nil };
		if(self.lpHoldSeconds <= 0) { hold.value } { SystemClock.sched(self.lpHoldSeconds, hold) }
	} { press = c.removeAt(\b1Press); press !? {
		if(press[\held]) { self.instButtonPress(c, \b1, 0, send) } { self.instOpenSets(c) } } } };
~ce.instButtonPress = { |self, c, which, x, send| if(self.instQuiet != true) { var vs, job = self.instButtonJob(c, which);
	if(job.notNil) { self.instJobButton(c, job, x > 0.5, send) } {
	if(x > 0.5) { vs = self.instButtonTargets(c, which); c[\down][which] = vs } { vs = c[\down].removeAt(which) ? [] };
	vs.do { |t| t[0][\slot] !? { |s| self.setCC(self.slotCCs(s)[t[1]], x, send) } };
	if(x > 0.5 and: { which == \b1 } and: { vs.notEmpty } and: { vs.every { |t| t[0][\slot].isNil } }) { self.status(vs[0][0][\name], "no patterns") };
	self.uiPush } } };

// what a pad is called: a new sound on it goes by its own name
~ce.instPadName = { |self, v| v[\guest] !? { |guest| guest[\name] } ? v[\name] };
~ce.instStem = { |self, v| v !? { v[\slot] !? { |s| self.track.columns[s] ?? { self.track.backing[s] } } } };
~ce.instFreezeStem = { |self, c| var v = if(self.track[\columnMix]) { c[\variants].detect { |x| x[\freeze] } } { self.instLast(c) };
	if(v.notNil and: { v[\freeze] }) { self.instStem(v) } };
~ce.instFreezeState = { |self, c| self.instFreezeStem(c) !? { |stem| self.performSeqStatus(stem) } };
~ce.instShapeStem = { |self, c| var v = if(self.track[\columnMix]) { c[\variants].detect { |x| x[\shape] } } { self.instLast(c) };
	if(v.notNil and: { v[\shape] }) { self.instStem(v) } };
~ce.instShapeActiveStem = { |self, v|
	if(v.notNil and: { v[\shape] }) { self.instStem(v) !? { |stem| if(self.performSeqShapeActive(stem)) { stem } } } };
~ce.instShapeState = { |self, c| self.instShapeStem(c) !? { |stem| self.performSeqShapeStatus(stem) } };
// the name of a variant's own knob k (1-3): a stem's k1-k3, a pad voice's instPadKnobs.own
~ce.instOwnName = { |self, v, k| case
	{ v.isNil } { "" }
	{ v[\pad].notNil } { self.lkPadKnobName(v[\pad], self.instPadKnobs[\own][k - 1]) ? "" }
	{ self.instStem(v) !? { |col| col[\stem][\controls][[\k1, \k2, \k3][k - 1]] !? { |x| x[\label] } } ? "" } };
// the name of a control of column c's active sound (row: k1 k2 k3 fader b1 b2), nil = none
~ce.instRowName = { |self, c, row| var v = self.instLast(c);
	case
	{ row.beginsWith("k") and: { c[\n] == 1 and: { self.instBankMode } } } {
		self.bankSpecs[row[1].digit - 1][\label] }
	{ row.beginsWith("k") and: { self.instEditColumn(c[\n]) } } { self.instEditName(c[\n], row[1].digit) }
	{ self.track[\columnMix] and: { row.beginsWith("k") } } { self.instColumnName(c, row[1].digit) }
	{ v.isNil } { nil }
	{ row == "fader" } { if(self.track[\columnMix]) { "Column Level" } { "Level" } }
	{ row.beginsWith("k") } {
		var k = row[1].digit, name = if(self.instShapeActiveStem(v).notNil) { ["Steps", "Pulses", "Rotate"][k - 1] } {
			self.instOwnName(v, k) };
		if(name.isEmpty) { "-" } { name } }
	{ row == "b1" and: { self.track[\suggest].notNil } } { "Patterns" }
	{ [\b1, \b2].includes(row.asSymbol) and: { self.instButtonJob(c, row.asSymbol).notNil } } {
		(double: "Double", fill: "Fill", mute: "Mute")[self.instButtonJob(c, row.asSymbol)] }
	{ [\b1, \b2].includes(row.asSymbol) } { self.instButtonTargets(c, row.asSymbol)[0] !? { |t| self.instStem(t[0]) !? { |s|
		s[\stem][\controls][t[1]] !? { |x| x[\label] } } } } };
// the column's active sound: the variant pressed last, else its first (nil: an empty column)
~ce.instLast = { |self, c| c[\last] ?? { c[\variants][0] } };
// the values of a sound's controls on the LC: knobs 1-3, its level
~ce.instValues = { |self, v| var shape = self.instShapeActiveStem(v); case
	{ v.isNil } { [0, 0, 0, 0] }
	{ shape.notNil } { var values = self.performSeqShapeValues(shape);
		[(values[0] - 1) / 15, values[1] / 16, values[2] / 15, v[\level]] }
	{ v[\pad].notNil } { self.instPadKnobs[\own].collect { |k| self.lkPadValue(v[\pad], k) } ++ [v[\level]] }
	{ v[\slot].notNil } { var cc = self.slotCCs(v[\slot]); [\k1, \k2, \k3].collect { |kk| self.val(cc[kk]) } ++ [v[\level]] }
	{ [0, 0, 0, v[\level]] } };
// column c's LC controls take its active sound's values without acting (the knobs' LEDs follow, the fader's pickup is
// released: a device's fader acts again when it meets the new level)
~ce.instShow = { |self, c, push = true, send| if(c[\n] <= 7) { var s = send ?? { self.instSend };
	var values = self.instDisplayValues(c);
	self.instQuiet = true;
	protect { values.do { |x, i|
		self.setCC(if(i < 3) { self.instKnobCC(c[\n], i + 1) } { 4 + c[\n] }, x, s) } } { self.instQuiet = false };
	if(push) { self.uiPush } } };
~ce.instShowAll = { |self, push = true, send| self.track.inst.columns.do { |c| self.instShow(c, false, send) };
	if(push) { self.uiPush } };
// every LC in DAW mode: the displays of column n anew (the active sound's names)
~ce.instLcNames = { |self, n| self.lcDaw.keysValuesDo { |uid, st| if(st.state == \on) {
	[4, 12, 20, 28].do { |k| self.dawNameKnob(uid, k + n) } } } };
~ce.instFocusedFreeze = { |self| var inst = self.track.inst;
	var variant = (inst[\editing] !? { |edit| edit[\variant] }) ? inst[\focused];
	if(self.track.livePatches.notEmpty and: { variant.notNil and: { variant[\freeze] } }) { self.instStem(variant) }
};
// v becomes its column's active sound (the LC shows its controls)
~ce.instSelect = { |self, v| var c = self.track.inst.columns[v[\ci]];
	self.track.inst[\focused] = v;
	if(self.instLast(c) !== v) { c[\last] = v; self.instShow(c, false); self.instLcNames(c[\n]); self.status(c[\name], v[\name]) };
	self.lpFollowSync;
	self.lpRepaint; self.uiPush };
// a tap toggles: off → on and active; on → off, active or not (the column's active sound stays where it is, so an active
// one that stops keeps the LC's controls)
~ce.instTap = { |self, v| var on = self.instOn(v);
	self.instToggle(v); if(on.not) { self.instSelect(v) } { self.uiPush } };
~ce.instPerformanceSnapshot = { |self|
	var variants = self.track.inst.columns.collect { |c| c[\variants] }.flatten;
	var knobs = (), sequences = (), texture = ();
	var keys = [\k1, \k2, \k3];
	variants.do { |v| var id = self.instVariantId(v);
		v[\slot] !? { |slot| var cc = self.slotCCs(slot); knobs[id] = keys.collect { |key| self.val(cc[key]) } };
		v[\seqProfile] !? {
			var stem = self.instStem(v), state = self.performSeqState(stem);
			sequences[id] = if(state[\bank] == true) { self.seqBankSnapshot(stem) } {
				(selected: state[\wantedVariant] ? state[\variant] ? 0, variants: self.performSeqVariants(stem)) }
		}
	};
	(self.track.frame[\textureEditCcs] ? ()).values.asSet.do { |cc| texture[cc.asSymbol] = self.val(cc) };
	(playing: variants.select { |v| self.instOn(v) }.collect { |v| self.instVariantId(v) }, knobs: knobs,
		sequences: sequences, texture: texture)
};
~ce.instRestorePerformance = { |self, saved, send|
	saved !? {
		var keys = [\k1, \k2, \k3], validTexture = (self.track.frame[\textureEditCcs] ? ()).values;
		self.track.inst.columns.do { |c| c[\variants].do { |v| var id = self.instVariantId(v);
			(saved[\knobs] ? ())[id] !? { |values| var cc = self.slotCCs(v[\slot]);
				values.keep(3).do { |value, i| self.setCC(cc[keys[i]], value.asFloat.clip(0, 1), send) }
			};
			if(v[\seqProfile].notNil) { (saved[\sequences] ? ())[id] !? { |sequence|
				var stem = self.instStem(v);
				if(self.performSeqState(stem)[\bank] == true) { self.seqBankRestore(stem, sequence) }
					{ self.performSeqRestore(stem, sequence) }
			} }
		} };
		(saved[\texture] ? ()).keysValuesDo { |key, value| var cc = key.asString.asInteger;
			if(validTexture.includes(cc)) { self.setCC(cc, value.asFloat.clip(0, 1), send) }
		}
	}
};
~ce.instSeqMode = { |self| self.track.inst.top[3] == true };
~ce.instPerformanceFocus = { |self, t, row, col, variant|
	var edit = t.inst[\editing];
	if((edit !? { (edit[\variant] === variant) and: { edit[\sticky] == true } }) ? false) {
		self.instEndEdit(t, edit)
	} {
		self.instSelect(variant);
		t.inst[\editing] = (variant: variant, note: self.lpNote(row, col), columns: (1..8),
			soundKeys: self.instPerformanceSoundKeys(variant), sticky: true);
		self.instEditRefresh((1..8))
	}
};
~ce.instSeqFocus = { |self, t, variant|
	if(variant[\seqProfile].notNil and: { (t.inst[\editing] !? { |edit| edit[\variant] }) !== variant }) {
		var column = t.inst.columns[variant[\ci]], index = column[\variants].indexOf(variant);
		t.inst[\seqTarget] = variant;
		t.inst[\editing] = (variant: variant, note: self.lpNote(index + 1, column[\n]), columns: (1..8),
			soundKeys: self.instPerformanceSoundKeys(variant));
		self.instEditRefresh((1..8))
	}
};
~ce.instToggleSeq = { |self, t|
	// with a step grid, Seq always opens the pad whose steps the grid shows
	var edit = t.inst[\editing], variant = if(t[\seqGrid]) { self.instTarget } { (edit !? { edit[\variant] }) ? t.inst[\focused] };
	case
	{ self.instSeqMode } {
		t.inst.top[3] = false;
		t.inst.removeAt(\editing);
		t.inst.removeAt(\seqOrigin) !? { |p| if(p[\sticky] == true and: { t[\seqGrid] != true or: { p[\variant] === variant } }) {
			t.inst[\editing] = p } };
		self.instEditRefresh((1..8))
	}
	{ t[\seqGrid] and: { variant.isNil or: { variant[\seqProfile].isNil } } } { self.status(variant !? { |v| v[\name] } ? "", "no sequencer") }
	{
		if(variant.isNil or: { variant[\seqProfile].isNil }) {
			variant = t.inst[\seqTarget] ? t.inst.columns.collect { |c| c[\variants] }.flatten.detect { |v| v[\seqProfile].notNil }
		};
		if(variant.notNil) {
			t.inst.top[2] = false;
			t.inst.top[3] = true;
			t.inst[\seqOrigin] = edit;
			t.inst.removeAt(\editing);
			self.instSeqFocus(t, variant)
		}
	}
};
~ce.instSeqStep = { |self, step|
	var v = self.track.inst[\editing][\variant];
	self.performSeqStep(self.instStem(v), v[\seqProfile], step);
	self.lpRepaint
};
~ce.instSeqCapture = { |self|
	var stem = self.instStem(self.track.inst[\editing][\variant]), state = self.performSeqState(stem);
	self.performSeqCapture(stem, state[\wantedVariant] ? state[\variant] ? 0);
	self.instEditRefresh((1..8));
	self.drumFeedback
};
~ce.instSeqView = { |self|
	var v = self.track.inst[\editing][\variant], stem = self.instStem(v), state = self.performSeqState(stem);
	(name: v[\name], variation: state[\variant] ? 0, pending: state[\wantedVariant],
		variations: self.performSeqVariationNames,
		steps: self.performSeqPreview(stem, v[\seqProfile]).collect(_.notEmpty))
};
~ce.instBankMode = { |self| self.lfoBank.notNil and: { self.track.inst.top[2] } };
~ce.instBankPad = { |self, row, col|
	var bank = self.lfoBank;
	if(row == 7) {
		if(col <= self.bankKeys) { bank[\selected] = col - 1; self.instEditRefresh([1]) }
	} { self.bankToggleRoute(bank[\selected], col - 1, self.instSend) }
};
~ce.bankFeedback = { |self, source, key, v|
	var knob = self.bankKnobs.indexOf(key);
	if(self.instBankMode and: { source == self.lfoBank[\selected] and: { knob.notNil } }) {
		var cc = self.instKnobCC(1, knob + 1);
		self.cc[cc] = v;
		self.knobOut(cc, v);
		self.uiSend('/ce/cc', cc, v)
	}
};

// a top button's toggle (n 1: impulse; lit while on)
~ce.instTop = { |self, t, n| t.inst.top[n - 1] = t.inst.top[n - 1].not;
	self.status(["impulse", "freeze", "mod"][n - 1] ? n, if(t.inst.top[n - 1]) { "on" } { "off" }); self.lpRepaint; self.uiPush };

~ce.instMute = { |self, c| c[\muteL] !? { |l| l.pending = 1 - l.pending;
	self.status(c[\name], if(l.pending == 1) { "mute (next bar)" } { "on (next bar)" }); self.uiPush } };
~ce.instSolo = { |self, c| c[\soloL] !? { |l| l.pending = 1 - l.pending;
	self.status(c[\name], if(l.pending == 1) { "solo (next bar)" } { "solo off (next bar)" }); self.uiPush } };

// a pad of column 8 pressed (down) or let go: the frame's job (lpPad8)
~ce.instPad8 = { |self, t, row, down| t[\frame][\lpPad8] !? { |f| f.(t[\frame], t, row, down) } };
~ce.instVariant = { |self, row, col| self.track[\inst] !? { |i| i.columns[col - 1] !? { |c| c[\variants][row - 1] } } };
// a variant plays
~ce.instOn = { |self, v| var t = self.track;
	case
	{ v[\pad].notNil } { self.lkOn[v[\pad]].notNil }
	{ v[\slot].isNil } { false }
	{ t.backing[v[\slot]].notNil } { v[\playing] }
	{ t.mix.muted.includes(v[\slot]).not } };
~ce.instToggle = { |self, v|
	var t = self.track;
	case
	{ v[\pad].notNil } { self.lkToggle(v[\pad], self.lkOn[v[\pad]].isNil) }
	{ v[\slot].isNil } { }
	{ t.backing[v[\slot]].notNil } { v[\playing] = v[\playing].not; self.instLevels(t.inst.columns[v[\ci]], self.instSend) }
	{ self.instMuteNow(v[\slot]); v[\twin] !? { |slot|
		if(t.mix.muted.includes(slot) != t.mix.muted.includes(v[\slot])) { self.instMuteNow(slot) } } };
	// a new sound that waits for the bar line does not wait on a silent pad
	if(v[\guestNext].notNil and: { self.instOn(v).not }) { self.feedbackTurn(v) };
	// a new sound that outlived its round goes when its pad goes off
	if(v[\guest].notNil and: { v[\guest][\leaving] == true } and: { self.instOn(v).not }) { self.feedbackUnguest(v) };
	if(t[\feedback].notNil and: { self.instOn(v) }) { self.feedbackFocus(v) };
	self.lpRepaint; self.drumFeedback };
// a stem variant's mute flips at once (not at the next bar as the stem tracks' mute, stemtrack.scd): its strip's gain;
// the stem plays on muted, so it comes back on the beat. A press still waiting for the bar is dropped (the pad shows
// the state as it is now). Echoed as a mute act (a take replays it at the next bar).
~ce.instMuteNow = { |self, slot| var t = self.track, m = t.mix;
	if(t.columns[slot].notNil) {
		m.pend.remove("mute " ++ slot);
		if(m.muted.includes(slot)) { m.muted.remove(slot) } { m.muted.add(slot) };
		self.uiSend('/ce/act', \mute, slot.asString);
		self.mixMsgs(t, slot).do { |e| self.server.sendMsg(*e[\msg]) };
		self.mixChanged } };
// Every variant's pad: on bright, off dim. Freeze: live dim, pending flashing, frozen bright.
// Top button 1 lights while on; column 8 and the side buttons follow the frame's lpLeds8.
~ce.instLeds = { |self| var leds = (), t = self.track;
	t.inst.columns.do { |c, ci| var colour = self.instColours[ci];
		c[\variants].do { |v, ri| leds[self.lpNote(ri + 1, ci + 1)] = [colour[self.instOn(v).binaryValue], 0] };
		self.instFreezeState(c) !? { |state| leds[self.lpNote(7, ci + 1)] = [colour[(state != \live).binaryValue],
			(state != \live and: { state != \frozen }).binaryValue] };
		self.instShapeState(c) !? { |state| leds[self.lpNote(8, ci + 1)] = [colour[(state != \authored).binaryValue],
			[\shapePending, \shapeEditPending, \authoredPending].includes(state).binaryValue] } };
	t.inst[\editing] !? { |p|
		var variant = p[\variant], on = self.instOn(variant);
		leds[p[\note]] = [self.instColours[variant[\ci]][on.binaryValue], 2]
	};
	t.inst.top.do { |on, i| if(on) { leds[self.lpCC(\top, i + 1)] = [self.instColours[7][1], 0] } };
	if(t[\performanceLayout]) { leds[self.lpCC(\top, 5)] = [self.instColours[7][(t.inst[\shift] == true).binaryValue], 0] };
	self.instFocusedFreeze !? { |stem| var state = self.performSeqStatus(stem);
		leds[self.lpCC(\top, 2)] = [self.instColours[7][(state != \live).binaryValue],
			(state != \live and: { state != \frozen }).binaryValue] };
	if(self.instBankMode) {
		var selected = self.lfoBank[\selected], routes = self.lfoBank[\sources][selected][\routes];
		(1..7).do { |n| var route = routes[n - 1];
			leds[self.lpNote(7, n)] = [if(n <= self.bankKeys) { if(n == (selected + 1)) { 37 } { 39 } } { 0 }, 0];
			leds[self.lpNote(8, n)] = [if(route.notNil) { if(route[\enabled]) { 21 } { 23 } } { 0 }, 0]
		}
	};
	t[\frame][\lpLeds8] !? { |f| leds.putAll(f.(t[\frame], t)) };
	if(t[\seqGrid] and: { self.instTarget.notNil }) { self.instGridLeds(leds) };
	if(self.instSeqMode and: { t[\seqGrid].not }) {
		var view = self.instSeqView;
		view[\steps].do { |on, i| leds[self.lpNote((i div: 8) + 7, (i % 8) + 1)] = [if(on) { 37 } { 39 }, 0] };
		leds[self.lpCC(\top, 6)] = [23, 0]
	};
	leds };

// The LC view (sc/ui/instrument.html, ~ce.uiState), columns 1-7, each its active sound's:
//   rows      foundation:<n> → [pattern now, pattern next] ("" for a pad voice; the pump pads' Chords: the frame's
//             progressions, chordRow)
//   names     knob CC (13-19, 21-27, 29-35) → its own knob names; fader CC (5-11) → "Level"; "" = an empty column
//   labels    button 2 (CC 44 + n) → its button 2's name (one that steps patterns: the pattern), lower case ("" = a pad voice)
//   on        button 2 (CC 44 + n) → true while its add-on is on (held, toggled, stepped)
//   endless   the knob CCs that go round now (a wheel, ~ce.endlessTurn)
//   inst      last: the row (1-6) of each column's active sound, 0 = an empty column
// The mutes and solos are the columns' (~ce.instMix: mix.muted / soloed "1:<n>", pending "mute 1:<n>" / "solo 1:<n>").
~ce.instUi = { |self| var rows = (), names = (), labels = (), on = (), unavailable = List[], t = self.track;
	t.inst.columns.do { |c| var n = c[\n], b2, stem;
		if(n <= 7) {
			rows[("foundation:" ++ n).asSymbol] = if(c[\sets].notNil) { self.instSetsNow(c).collect { |i| if(i.isNil) { "patterns" } { c[\sets][i][\name] } } } {
				self.instButtonJob(c, \b1) !? { |job| job.asString ! 2 } } ?? { self.instPatterns(self.instStem((self.instButtonTargets(c, \b1)[0] ? [])[0])) };
			(1..3).do { |k| names[self.instKnobCC(n, k)] = self.instRowName(c, "k" ++ k) ? "" };
			names[4 + n] = self.instRowName(c, "fader") ? "";
			// a button 2 that steps patterns shows the one chosen, as button 1 does
			b2 = self.instButtonTargets(c, \b2)[0] ? [nil, \b2]; stem = self.instStem(b2[0]);
			labels[44 + n] = if(b2[1] == \b1) { self.instPatterns(stem)[1] } { self.instRowName(c, "b2") ? "" }.asString.toLower;
			on[44 + n] = if(b2[1] == \b2) { stem !? { |col| col.addonOn(nil) } } ? false } };
	if(self.instEditColumn(8)) { (1..3).do { |k| names[self.instKnobCC(8, k)] = self.instEditName(8, k) } };
	if(t[\performanceLayout]) { t.inst[\editing] !? { |edit|
		edit[\columns].do { |n| (1..3).do { |k|
			if(self.instEditControl(n, k).isNil) { unavailable.add(self.instKnobCC(n, k)) }
		} }
	} };
	(rows: rows, names: names, labels: labels, on: on, endless: (13..36).select { |cc| self.isEndless(cc) }, unavailable: unavailable.asArray,
		inst: (last: t.inst.columns.collect { |c| if(self.feedbackIsPad(1, c[\n])) { self.feedbackRow(self.feedbackAt(c[\n])[\v]) } { self.instLast(c) !? { |v| c[\variants].indexOf(v) + 1 } ? 0 } },
			shape: t.inst.columns.collect { |c|
				self.instColumnShape(c) !? { |stem| self.performSeqShapeValues(stem) } ? [] },
			edit: t.inst[\editing] !? { |p| (note: p[\note], name: p[\variant][\name], columns: p[\columns],
				page: if(t[\performanceLayout]) { "Stem" },
				groups: if(t[\performanceLayout].not) { self.instEditGroups }) })) };
// a stem's [pattern now, next]; a Chords button whose frame steps progressions (nextChords): the frame's chordRow
~ce.instPatterns = { |self, col| var t = self.track;
	case
	{ col.isNil or: { col[\pats].isNil } } { ["", ""] }
	{ col[\stem][\controls][\b1][\label] == "Chords" and: { t[\frame][\chordRow].notNil } } { t[\frame].chordRow(t) }
	{ var l = col[\patLatch], p = col[\pats];
		[p[l.now] !? { |x| x[\label] } ? "", p[l.pending] !? { |x| x[\label] } ? ""] } };
~ce.instMix = { |self| var t = self.track, cols = t.inst.columns.select { |c| c[\muteL].notNil }, key = { |c| "1:" ++ c[\n] };
	(mix: (muted: cols.select { |c| c[\muteL].now == 1 }.collect(key),
		soloed: cols.select { |c| c[\soloL].now == 1 }.collect(key),
		pending: cols.select { |c| c[\muteL].now != c[\muteL].pending }.collect { |c| "mute " ++ key.(c) }
			++ cols.select { |c| c[\soloL].now != c[\soloL].pending }.collect { |c| "solo " ++ key.(c) }),
		pages: []) };
)
