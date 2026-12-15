// Feature tests for the SuperCollider side: do the building blocks and every live track still do their job?
// Loose checks only (something plays, a press changes what plays, a value arrives), never "is the output identical".
// No sound server needed: tracks are played into a score in the language (like sc/tools/render.scd, without the
// audio render).
// usage: sclang tools/sc-test/run.scd        → one line per check (PASS / FAIL), exit code 0 = all passed
//        sclang tools/sc-test/run.scd <absolute path of a track .scd or .track> …   → only the per-track checks of these
//        tracks, no building blocks (npm run verify-sc)
(
var root = thisProcess.nowExecutingPath.dirname.dirname.dirname, fails = 0, passes = 0, check, loadCe, faders, play, tracks, missing;
var only = thisProcess.argv.select { |a| a.endsWith(".scd") or: { a.endsWith(".track") } };
// a hung check must not hang the test run
SystemClock.sched(600, { "FAIL timeout after 600 s".postln; 1.exit });
check = { |name, fn|
	var ok = false, msg = "";
	{ ok = fn.value } .try { |err| msg = " (" ++ err.errorString ++ ")" };
	if(ok == true) { passes = passes + 1; "PASS %".format(name).postln } { fails = fails + 1; "FAIL %%".format(name, msg).postln };
};
loadCe = { var ce = (root +/+ "sc/lib/ce.scd").load; ce.quiet = true; ce.uiOn = false; ce };
// faders up as a controller moves them (through the column hooks: column code keeps its own level state); after
// ce.patterns, which builds the columns
faders = { |ce, ccs, send| (ccs ? ((5..12) ++ (53..59))).do { |c| ce.setCC(c, 1, send, true) } };
// Play a track for `bars` bars into a score with every fader and the master up; `presses` = [[bar, cc], …] (a press
// of a 16th), [[bar, cc, beats], …] (held that long) or [[bar, function], …] (called at that time).
// Returns the note log: [[beat, stem, event], …]
play = { |file, bars, presses|
	var ce = loadCe.value, track = ce.loadTrack(file), msgs, ctl, pats, stream;
	msgs = ce.prepare(ScoreStreamPlayer.new, track);
	pats = ce.patterns;
	// faders of columns 1-7 on both pages and the master (column 8): up
	faders.(ce, nil, { |m| msgs = msgs.add(m) });
	ctl = Prout({ var t = 0;
		(presses ? []).sort { |a, b| a[0] <= b[0] }.do { |p| var at = p[0] * 4;
			if(at > t) { (type: \rest, dur: at - t).yield; t = at };
			if(p[1].isKindOf(Function)) { p[1].value } {
				(type: \ceCtl, cc: p[1], v: 1, dur: p[2] ? 0.25).yield; (type: \ceCtl, cc: p[1], v: 0, dur: 0).yield;
				t = t + (p[2] ? 0.25) } } });
	ce.log = List[];
	~lastCe = ce;
	stream = Ppar([ctl, pats]).asStream;
	ce.makeScore(stream, bars * 4, track.bpm / 60, msgs);
	ce.log.asArray
};
// sample files a track loads that are not on disk (the loader itself does not complain)
missing = { |ce| ce.sampleBuffers.keys.asArray.reject { |rel|
	File.exists(if(rel.beginsWith("repo:")) { ce.root.dirname +/+ "samples" +/+ rel.drop(5) } { ce.root +/+ "samples" +/+ rel }) } };
// what plays, as text per note: beat, stem and every number of the note (pitch, gain, filter …)
~sig = { |log, fromBeat = 0| log.select { |l| l[0] >= fromBeat }.collect { |l|
	var e = l[2], keys = e.keys.asArray.select { |k| e[k].isNumber and: { [\dur, \delta, \latency, \timingOffset].includes(k).not } }.sort;
	"% % %".format(l[0].round(1e-4), l[1], keys.collect { |k| e[k].round(1e-4) }) } };

{
	if(only.isEmpty) {
	// --- building blocks ---
	check.("mini-notation: alternation, repeats, weights", {
		var ce = loadCe.value, m = ce.mini("<[0 ~ 2]!3 [~ 4@2]>");
		(m.period == 4) and: { m.events.size == 7 } });
	check.("mini-notation: notes stay names, numbers become numbers", {
		var ce = loadCe.value, m = ce.mini("c3 [e3 g3] 7");
		m.events.collect(_[2]) == ["c3", "e3", "g3", 7] });
	check.("latch: a press switches at the next bar, not before", {
		var ce = loadCe.value, l = ce.latch(1);
		l.atBar(0); l.pending = 1;
		(l.atBar(0.5) == 0) and: { l.atBar(1) == 1 } and: { l.atBar(1.9) == 1 } });
	check.("pattern button: each press picks the next pattern, wrapping around", {
		var ce = loadCe.value.ccBase_(0), l = ce.change(37, 3, "test"), press = { ce.setCC(37, 1, {}); ce.setCC(37, 0, {}) };
		press.value; l.atBar(1); press.value; l.atBar(2); press.value; l.atBar(3);
		l.now == 0 });
	check.("faders: pickup, a fader takes over only once it meets the value (no jump)", {
		var ce = loadCe.value.ccBase_(0), r = List[];
		ce.server = (sendMsg: { });
		ce.midiPorts[1] = (name: "LCXL3 1", kind: \lc); ce.midiPorts[2] = (name: "LCXL3 2", kind: \lc);
		ce.midiPorts[3] = (name: "Launchkey MK4 25", kind: \launchkey);
		ce.midiCC(64, 5, 1); ce.midiCC(60, 5, 1); r.add(ce.val(5) == 0);              // LC 1 sits at half, value 0: nothing
		ce.midiCC(1, 5, 1); ce.midiCC(64, 5, 1); r.add(ce.val(5) == (64 / 127));       // pulled down to 0: caught, then 1:1
		ce.midiCC(127, 5, 2); ce.midiCC(100, 5, 2); r.add(ce.val(5) == (64 / 127));    // LC 2 at the top: nothing yet
		ce.midiCC(50, 5, 2); r.add(ce.val(5) == (50 / 127));                            // passing the value: caught
		ce.midiCC(70, 5, 1); r.add(ce.val(5) == (50 / 127));                            // LC 1 was released by LC 2's move
		ce.setCC(5, 0.2, { }); ce.midiCC(51, 5, 2); r.add(ce.val(5) == 0.2);           // a web-view move releases LC 2
		ce.midiCC(100, 1, 3); r.add(ce.lkCC[1] == 0);                                   // the mod wheel: same
		ce.midiCC(1, 1, 3); r.add(ce.lkCC[1] == (1 / 127));
		r.every(_.value) });
	check.("faders: jump sets the level on the first move; the setting is jump or pickup; every fader's position is kept", {
		var ce = loadCe.value.ccBase_(0), r = List[];
		ce.server = (sendMsg: { });
		ce.midiPorts[1] = (name: "LCXL3 1", kind: \lc); ce.midiPorts[3] = (name: "Launchkey MK4 25", kind: \launchkey);
		ce.setFaderMode(\jump);
		ce.midiCC(64, 5, 1); r.add(ce.val(5) == (64 / 127));                            // no pickup: the level jumps
		ce.setCC(5, 0.2, { }); ce.midiCC(70, 5, 1); r.add(ce.val(5) == (70 / 127));      // after a web-view move too
		ce.midiCC(100, 1, 3); r.add(ce.lkCC[1] == 0);                                   // the mod wheel keeps pickup
		r.add(ce.faderSet[5] == (70 / 127));
		ce.setFaderMode('set-point'); r.add(ce.faderMode == \jump);                    // set-point belongs to the macro pages
		ce.setFaderMode(\pickup); r.add(ce.faderSet[5] == (70 / 127));
		ce.midiCC(10, 5, 1); r.add(ce.val(5) == (70 / 127));                            // pickup again: far away, nothing
		r.every(_.value) });
	check.("Launchkey key pan: spread 0 keeps every key in the middle, 1 pans the keyboard window left to right", {
		var ce = loadCe.value, r = List[];
		r.add(ce.lkKeyPan(48) == 0.5); r.add(ce.lkKeyPanArgs(48).isEmpty);
		ce.lkCC[28] = 1;
		r.add(ce.lkKeyPan(48) == 0); r.add(ce.lkKeyPan(60) == 0.5); r.add(ce.lkKeyPan(72) == 1);
		r.add(ce.lkKeyPanArgs(72)[\pan] == 1);
		r.add(ce.lkKeyPan(24) == 0); r.add(ce.lkKeyPan(48) == 1);   // an octave down: the window moved to 24..48
		ce.lkCC[28] = 0.5; r.add(ce.lkKeyPan(48) == 0.75);
		r.every(_.value) });
	check.("Launchkey pad bank (CC 31-38): neutral at 0, the knobs reach the pad hit", {
		var ce = loadCe.value, r = List[], m = ce.lkPadMods(0);
		r.add((m[\rate] == 1) and: { m[\hp] == 0 } and: { m[\gain] == 1 } and: { m[\base][\shape] == 0 } and: { m[\base][\pan].isNil });
		ce.setLkCC(31, 1, { }); ce.setLkCC(35, 1, { }); ce.setLkCC(36, 1, { });
		r.add(ce.lkPad(1) == 1); r.add(ce.lkPadMods(0)[\rate] == 0.5); r.add(ce.lkPadMods(0)[\base][\pan] == 0);
		r.add(ce.lkPadMods(15)[\base][\pan] == 1); r.add(ce.lkPadMods(0)[\gain] == 1.5);
		r.every(_.value) });
	check.("faders: switching modes releases the new mode's faders (no jump from a fader moved in the other mode)", {
		var ce = loadCe.value.ccBase_(0), r = List[];
		ce.server = (sendMsg: { });
		ce.midiPorts[1] = (name: "LCXL3 1", kind: \lc);
		ce.midiCC(0, 53, 1); ce.midiCC(38, 53, 1); r.add(ce.val(53) == (38 / 127));    // Mode 2 fader 1: caught at 38
		ce.midiCC(38, 5, 1); ce.midiCC(100, 5, 1);                                       // Mode 1: the same fader moved to 100
		ce.midiCC(101, 53, 1); r.add(ce.val(53) == (38 / 127));                          // back in Mode 2: no jump
		ce.midiCC(39, 53, 1); r.add(ce.val(53) == (39 / 127));                           // met the value again: 1:1
		r.every(_.value) });
	check.("knobs: turning the other Launch Control moves on from the shared value, no jump", {
		var ce = loadCe.value.ccBase_(0);
		ce.server = (sendMsg: { });
		ce.midiPorts[1] = (name: "LCXL3 1", kind: \lc); ce.midiPorts[2] = (name: "LCXL3 2", kind: \lc);
		ce.midiCC(0, 13, 1); ce.midiCC(72, 13, 1);            // LC 1: 0 → 72
		ce.midiCC(0, 13, 2); ce.midiCC(1, 13, 2);             // LC 2 sits at 0, turned one step up
		ce.midiCC(100, 14, 1); ce.midiCC(101, 14, 1);          // LC 1 knob 14 sits high, …
		ce.midiCC(0, 14, 2); ce.midiCC(30, 14, 2);            // … LC 2 sets it low (30 steps up from 0)
		ce.midiCC(127, 14, 1);                                 // LC 1 turned to its end: the shared value reaches the top
		((ce.val(13) - (72 / 127)).abs < 0.02) and: { ce.val(13) > (72 / 127) }   // LC 2's step continued, no jump to 1/127
			and: { (ce.val(14) - 1).abs < 1e-6 }
			and: { ce.midiCC(0, 14, 1); ce.val(14).abs < 1e-6 } });                 // and down to the bottom
	check.("knobs: far from the shared value, every step still moves it at least 1:1", {
		var ce = loadCe.value.ccBase_(0), first;
		ce.server = (sendMsg: { });
		ce.midiPorts[1] = (name: "LCXL3 1", kind: \lc);
		ce.setCC(15, 0.1, { }); ce.midiCC(120, 15, 1);           // the device sits at 120, the shared value at 0.1
		ce.midiCC(119, 15, 1); first = 0.1 - ce.val(15);          // one step down
		(110..107).do { |v| ce.midiCC(v, 15, 1) };                // 13 steps down in all
		(first >= (1 / 127 - 1e-6)) and: { ce.val(15) < 1e-6 } });
	check.("knobs: every change is sent back to every Launch Control, so the next turn is 1:1 on either device", {
		var ce = loadCe.value.ccBase_(0), sent = List[];
		ce.server = (sendMsg: { });
		ce.midiPorts[1] = (name: "LCXL3 1", kind: \lc); ce.midiPorts[2] = (name: "LCXL3 2", kind: \lc);
		ce.lcOuts[1] = (control: { |self, ch, num, v| sent.add([1, ch, num, v]) });
		ce.lcOuts[2] = (control: { |self, ch, num, v| sent.add([2, ch, num, v]) });
		ce.syncKnobs;                                              // a load: every knob to its value (0) on both
		ce.midiCC(1, 13, 1, 15); ce.midiCC(60, 13, 1, 15);         // LC 1 (channel 16) turns knob 13 up to 60
		ce.midiCC(61, 13, 2, 15);                                  // LC 2 got 60 and turns one step on
		(sent.select { |m| m[0] == 2 and: { m[2] == 13 } }.last[3] == 60)   // LC 2 was told 60, on the learned channel
			and: { (ce.val(13) - (61 / 127)).abs < 1e-6 }               // 1:1, no jump
			and: { sent.size >= 96 } });                                // the load sync reached all 48 knobs on both
	check.("Launch Control ports are found by name: MIDI Out to the custom driver, DAW Out to the DAW driver", {
		var ce = loadCe.value;
		(ce.midiDriverOf("LCXL3 1 / LCXL3 1 MIDI Out").name == 'lcxl3-custom')
			and: { ce.midiDriverOf("LCXL3 1 / LCXL3 1 DAW Out").name == 'lcxl3-daw' }
			and: { ce.midiKindOf("LCXL3 1 / LCXL3 1 DAW Out") == \lc } });
	// a simulated LC on its DAW port (uid 1): what the engine sends it, and the LC's answer to the enable
	// (sysex: [\sx, command, target, field, text …], the bytes after the Novation header)
	~dawLc = { |answer = true, ce, uid = 1|
		var sent = List[];
		ce = ce ?? { loadCe.value.ccBase_(0) };
		ce.dawThrottle = 0; ce.dawSysexGap = 0;
		ce.server = (sendMsg: { });
		ce.midiPorts[uid] = (name: "LCXL3 % / DAW Out".format(uid), kind: \lc, driver: 'lcxl3-daw');
		ce.dawStart(uid, "LCXL3 % / DAW Out".format(uid), (noteOn: { |o, ch, n, v| sent.add([\note, ch, n, v]) },
			control: { |o, ch, n, v| sent.add([\cc, ch, n, v]) },
			sysex: { |o, data| sent.add([\sx] ++ data.asArray.drop(6).drop(-1)) }));
		if(answer) { ce.midiCC(1, 30, uid, 6) };
		[ce, sent] };
	~knobSends = { |sent| sent.select { |m| m[0] == \cc and: { m[1] == 15 } } };
	~sxText = { |m| (m.drop(4).collect(_.asAscii)).join };
	check.("DAW mode: on connect DAW mode on, Mixer page, device pickup off; the mode report starts it, knobs sent", {
		var r = ~dawLc.(false), ce = r[0], sent = r[1], first;
		first = sent.copy;
		ce.midiCC(100, 13, 1, 15);                                          // before the report: ignored
		ce.midiCC(1, 30, 1, 6);
		(first == List[[\note, 15, 12, 127], [\cc, 6, 30, 1], [\cc, 6, 70, 0], [\cc, 6, 113, ce.dawTimeout]])
			and: { ce.val(13) == 0 } and: { ce.lcDaw[1].state == \on }
			and: { ~knobSends.(sent.drop(4)).collect(_[2]) == (13..36) } });
	check.("DAW mode: Page ▼ = Mode 2 (CC + 48, column 8 through its alias), Page ▲ = Mode 1", {
		var r = ~dawLc.value, ce = r[0], ok;
		ce.ccAlias[68] = 20;
		ce.midiCC(127, 107, 1, 0); ce.midiCC(0, 107, 1, 0);
		ce.midiCC(0, 5, 1, 15);                                              // fader 1 at 0 meets Mode 2 fader 1 (0)
		ce.midiCC(40, 5, 1, 15); ce.midiCC(127, 37, 1, 0); ce.midiCC(0, 37, 1, 0);
		ce.midiCC(0, 14, 1, 15); ce.midiCC(10, 14, 1, 15); ce.midiCC(10, 20, 1, 15);
		ok = (ce.val(53) == (40 / 127)) and: { ce.val(5) == 0 } and: { ce.val(62) == (10 / 127) } and: { ce.val(14) == 0 }
			and: { ce.val(20) == (10 / 127) } and: { ce.lcDaw[1].mode == 2 };
		ce.midiCC(127, 106, 1, 0); ce.midiCC(0, 13, 1, 15); ce.midiCC(5, 13, 1, 15);
		ok and: { ce.lcDaw[1].mode == 1 } and: { ce.val(13) == (5 / 127) } and: { ce.val(61) == 0 } });
	check.("DAW mode: knob feedback on ch 16 with the device's numbers (Mode 2: − 48), never ch 1", {
		var r = ~dawLc.value, ce = r[0], sent = r[1], m1, m2;
		sent.clear; ce.setCC(61, 0.5, { }); ce.setCC(14, 1, { }); m1 = sent.copy;
		ce.midiCC(127, 107, 1, 0);
		sent.clear; ce.setCC(61, 0.25, { }); ce.setCC(15, 1, { }); m2 = sent.copy;
		(~knobSends.(m1) == [[\cc, 15, 14, 127]]) and: { ~knobSends.(m2) == [[\cc, 15, 13, 32]] } });
	check.("DAW mode: a mode switch hands the faders over and sends the knobs their new mode's values", {
		var r = ~dawLc.value, ce = r[0], sent = r[1], resent;
		ce.setCC(61, 1, { }); ce.setCC(13, 0.5, { });
		ce.midiCC(0, 5, 1, 15); ce.midiCC(38, 5, 1, 15);                     // Mode 1 fader 1 caught at 38
		sent.clear; ce.midiCC(127, 107, 1, 0); resent = sent.copy;           // Mode 2
		ce.midiCC(0, 5, 1, 15); ce.midiCC(38, 5, 1, 15);                     // Mode 2 fader 1 caught at 38 (from 0)
		ce.midiCC(100, 5, 1, 15);                                            // moved to 100 in Mode 2
		ce.midiCC(127, 106, 1, 0); ce.midiCC(101, 5, 1, 15);                 // back in Mode 1, the fader sits at 101
		resent = ~knobSends.(resent);
		(resent.size == 24) and: { resent[0] == [\cc, 15, 13, 127] }
			and: { ce.val(53) == (100 / 127) } and: { ce.val(5) == (38 / 127) } });
	check.("DAW mode: the other buttons reach the UI as named presses and change nothing", {
		var r = ~dawLc.value, ce = r[0], got = List[], before;
		ce.uiOn = true; ce.uiSend = { |self ... msg| if(msg[0] == '/ce/press') { got.add(msg.drop(1)) } };
		before = ce.cc.copy;
		[103, 102, 65, 66, 118, 116, 104].do { |n| ce.midiCC(127, n, 1, 0); ce.midiCC(0, n, 1, 0) };
		ce.midiCC(127, 63, 1, 6);
		(got.collect(_[0]) == ['track-left', 'track-left', 'track-right', 'track-right', 'solo', 'solo', 'mute', 'mute',
			'record', 'record', 'play', 'play', 'small', 'small', 'shift']) and: { got[0][1] == 1 } and: { got[1][1] == 0 }
			and: { ce.cc == before } });
	check.("DAW mode: no mode report → asked again; none → DAW mode off, the custom path plays; leaving switches every LC off", {
		var r = ~dawLc.(false), ce = r[0], sent = r[1], r2 = ~dawLc.value, ce2 = r2[0], sent2 = r2[1];
		var asked;
		ce.dawCheck(1); asked = (sent.last == [\cc, 7, 30, 0]) and: { ce.lcDaw[1].state == \waiting };
		ce.dawCheck(1, false); ce.midiCC(100, 13, 1, 15);
		sent2.clear; ce2.dawLeave; ce2.dawLeave;
		asked and: { ce.lcDaw[1].state == \fallback } and: { sent.last == [\note, 15, 12, 0] } and: { ce.val(13) == 0 }
			and: { sent2 == List[[\note, 15, 12, 0]] } });
	check.("DAW mode: a knob LED is as bright as its value (its row's colour by RGB), on every LC", {
		var r = ~dawLc.value, ce = r[0], sent = r[1], ok, rgb = { |k| sent.select { |m| m[0] == \sx and: { m[1] == 1 }
			and: { m[3] == k } }.collect { |m| m.drop(4) }.last };
		ce.setCC(14, 1, { }); ce.setCC(21, 0.5, { });
		ok = (rgb.(14) == [127, 0, 0]) and: { rgb.(21)[0] > 10 } and: { rgb.(21)[0] < 127 } and: { rgb.(29) == [10, 10, 0] };
		ce.midiCC(0, 15, 1, 15); sent.clear; ce.midiCC(127, 15, 1, 15);   // turned on this LC: no feedback, its LED moves
		ok and: { rgb.(15) == [127, 0, 0] } });
	check.("DAW mode: a repaint draws every LC: custom-mode colours, track and mode on the screen, knob positions", {
		var r1 = ~dawLc.value, ce = r1[0], s1 = r1[1], s2 = ~dawLc.(true, ce, 2)[1], ok;
		ce.track = (name: "009-House-2"); ce.setCC(13, 1, { });
		s1.clear; s2.clear; ce.repaint;
		ok = [s1, s2].every { |sent|
			var leds = (), texts = sent.select { |m| m[0] == \sx and: { m[1] == 6 } and: { m[2] == 0x35 } }.collect(~sxText);
			sent.do { |m| if(m[0] == \cc and: { m[1] == 0 }) { leds[m[2]] = m[3] } };
			(leds[37] == 25) and: { leds[44] == 25 } and: { leds[45] == ce.surfColours[\bottom] } and: { leds[52] == 37 }
				and: { texts == ["009-house-2", "foundation", ""] } and: { ~knobSends.(sent).size == 24 }
				and: { ~knobSends.(sent)[0] == [\cc, 15, 13, 127] } };
		s1.clear; ce.midiCC(127, 107, 1, 0);
		ok and: { s1.select { |m| m[0] == \sx and: { m[2] == 0x35 } }.collect(~sxText).any { |t| t == "colour" } } });
	check.("DAW mode: a knob move shows its column, @ctl name + value and the column's button 2, once per change", {
		var r = ~dawLc.value, ce = r[0], sent = r[1], line, name, vals, ok;
		ce.track = (name: "t", tagLines: ["// @col 16:1 1 Kick", "// @ctl 16:1.k1 Brightness | b",
			"// @ctl 16:1.b2 Lift | l", "// @ctl 2:1-7.k1 Shine | s", "// @ctl g.k1 Fog | f"]);
		ce.repaint;
		line = { |k, f| sent.select { |m| m[0] == \sx and: { m[1] == 6 } and: { m[2] == k } and: { m[3] == f } }
			.collect(~sxText).last };
		name = { |k| line.(k, 1).split($ ).drop(-1).join(" ") };
		ok = (name.(13) == "Brightness") and: { name.(20) == "Fog" } and: { name.(5) == "cc 5" }
			and: { line.(13, 0) == "Kick" } and: { line.(5, 2) == "b2: Lift" } and: { line.(20, 0) == "Global" }
			and: { line.(14, 2) == "" } and: { sent.includesEqual([\sx, 4, 13, 0x62]) };
		sent.clear;
		ce.midiCC(0, 13, 1, 15); ce.midiCC(64, 13, 1, 15); ce.midiCC(64, 13, 1, 15);
		vals = sent.select { |m| m[0] == \sx and: { m[1] == 6 } }.collect { |m| [m[2], m[3], ~sxText.(m)] };
		ok = ok and: { vals == [[13, 1, "Brightness " ++ (ce.val(13) * 127).round.asInteger.asString]] }
			and: { ce.val(13) > 0 };
		ce.midiCC(127, 107, 1, 0);
		ok and: { name.(14) == "Shine" } and: { name.(20) == "Fog" } });
	check.("DAW mode: Page ▲ / ▼ step through the modes and wrap; mode names from the track's @mode tags", {
		var r = ~dawLc.value, ce = r[0], sent = r[1], ok, st = ce.lcDaw[1];
		ce.track = (name: "t", tagLines: ["// @mode 16 Mode 1 — Foundation: Groundwork (beat + bass)", "// @mode 2 Mode 2 — Air"]);
		ce.midiCC(127, 106, 1, 0); ok = st.mode == 2;
		ce.midiCC(127, 106, 1, 0); ok = ok and: { st.mode == 1 };
		ce.midiCC(127, 107, 1, 0); ok = ok and: { st.mode == 2 };
		ok and: { ce.modeName(1) == "groundwork" } and: { ce.modeName(2) == "air" }
			and: { sent.select { |m| m[0] == \sx and: { m[2] == 0x35 } and: { m[3] == 1 } }.collect(~sxText).last == "air" } });
	check.("DAW mode: a top button is as bright as its column's fader in the LC's mode", {
		var r = ~dawLc.value, ce = r[0], sent = r[1], rgb = { |i| sent.select { |m| m[0] == \sx and: { m[1] == 1 }
			and: { m[3] == i } }.collect { |m| m.drop(4) }.last }, ok;
		ce.setCC(5, 1, { }); ce.setCC(54, 1, { });
		ok = (rgb.(37) == ce.dawTopRgb) and: { rgb.(38)[1] < 20 };
		ce.midiCC(127, 107, 1, 0);
		ok and: { rgb.(38) == ce.dawTopRgb } and: { rgb.(37)[1] < 20 } });
	check.("DAW mode: a fast move's value text and LED go out once per throttle window, the latest value only", {
		var r = ~dawLc.value, ce = r[0], sent = r[1], n;
		ce.dawThrottle = 0.05; sent.clear;
		ce.midiCC(0, 13, 1, 15); 20.do { |i| ce.midiCC(i * 3, 13, 1, 15) };
		n = sent.select { |m| m[0] == \sx }.size;
		ce.dawFlush(ce.lcDaw[1]);
		(n == 0) and: { sent.select { |m| m[0] == \sx and: { m[1] == 6 } }.size == 1 }
			and: { sent.select { |m| m[0] == \sx and: { m[1] == 1 } }.size == 1 } });
	check.("DAW mode: Page lit, Play green while playing, Record pulsing while recording", {
		var r = ~dawLc.value, ce = r[0], sent = r[1], last = { |ch, n| sent.select { |m| m[0] == \cc and: { m[2] == n } }
			.last };
		ce.transport = (playing: true, recording: true); ce.dawTransportLeds;
		(last.(0, 106) == [\cc, 0, 106, ce.dawPageColour]) and: { last.(0, 116) == [\cc, 0, 116, ce.dawPlayColours[0]] }
			and: { last.(0, 118) == [\cc, 2, 118, ce.dawRecColours[0]] }
			and: { ce.transport = (playing: false, recording: false); ce.dawTransportLeds;
				last.(0, 118) == [\cc, 0, 118, ce.dawRecColours[1]] }
			and: { last.(0, 116) == [\cc, 0, 116, ce.dawPlayColours[1]] } });
	check.("DAW mode: a muted run (lcFeedback false) never switches a device", {
		var ce = loadCe.value;
		ce.lcFeedback = false;
		ce.midiDriverOf("LCXL3 1 / DAW Out").opened(ce, (device: "LCXL3 1", name: "DAW Out", uid: 7));
		(ce.lcDaw[7].state == \off) and: { ce.lcDaw[7].out.isNil } });
	~ret = { |sent| sent.select { |m| m == [\cc, 6, 30, 1] }.size };
	check.("Mode press: a report of another page brings the LC back at once and repaints; its echo is ignored", {
		var r = ~dawLc.value, ce = r[0], sent = r[1], ok;
		ce.midiPorts[2] = (name: "LCXL3 1 / MIDI Out", kind: \lc, driver: 'lcxl3-custom');
		sent.clear; ce.midiCC(6, 30, 1, 6);                                  // Mode + top button 1: Custom Mode 1
		ok = (sent[0] == [\cc, 6, 30, 1]) and: { sent.any { |m| m == [\cc, 0, 37, 25] } }
			and: { ~knobSends.(sent).size == 24 };
		ce.midiCC(127, 37, 2, 15);                                           // while away the custom port plays
		sent.clear; ce.midiCC(1, 30, 1, 6);                                  // the LC's echo of the return
		ok and: { sent.isEmpty } and: { ce.lcDaw[1].away.isNil } and: { ce.val(37) == 1 } });
	check.("Mode press: a stream of reports is answered once each, no loop; the wanted page alone sends nothing", {
		var r = ~dawLc.value, ce = r[0], sent = r[1], ok;
		sent.clear; 3.do { ce.midiCC(1, 30, 1, 6) };
		ok = sent.isEmpty;
		5.do { ce.midiCC(23, 30, 1, 6) }; ce.midiCC(1, 30, 1, 6);
		ok and: { ~ret.(sent) == 5 } });
	check.("Mode press: the 2 s scan asks every LC its mode (ch 8 CC 30) and corrects it", {
		var r = ~dawLc.value, ce = r[0], sent = r[1];
		sent.clear; ce.driverFor(1).watch(ce, 1);
		(sent == List[[\cc, 7, 30, 0]]) and: { ce.midiCC(7, 30, 1, 6); ~ret.(sent) == 1 } });
	check.("Mode press: an LC off its page for a bar shows in the device list and on the other LC's screen", {
		var r1 = ~dawLc.value, ce = r1[0], s2 = ~dawLc.(true, ce, 2)[1], line3, ok;
		line3 = { s2.select { |m| m[0] == \sx and: { m[1] == 6 } and: { m[2] == 0x35 } and: { m[3] == 2 } }
			.collect(~sxText).last };
		ce.midiCC(6, 30, 1, 6); ce.dawAwayCheck(1, ce.lcDaw[1].away);
		ok = (line3.value == "lc 1 off page") and: { ce.midiPorts[1].note == "off its page" };
		s2.clear; ce.repaint;
		ok = ok and: { line3.value == "lc 1 off page" };
		ce.midiCC(1, 30, 1, 6);
		ok and: { line3.value == "" } and: { ce.midiPorts[1].note.isNil } });
	check.("DAW mode: encoder curve and global channel are asked on start and set once only if they differ", {
		var r = ~dawLc.(false), ce = r[0], sent = r[1], ok;
		ce.midiCC(1, 30, 1, 6);
		ok = sent.includesEqual([\cc, 7, 121, 0]) and: { sent.includesEqual([\cc, 7, 100, 0]) };
		sent.clear; ce.midiCC(1, 121, 1, 6); ok = ok and: { sent.isEmpty };
		ce.midiCC(3, 100, 1, 6); ok = ok and: { sent == List[[\cc, 6, 100, 0], [\cc, 7, 100, 0]] };
		sent.clear; ce.midiCC(3, 100, 1, 6);
		ok and: { sent.isEmpty } and: { ce.lcDaw[1].setting[100] == \failed } });
	check.("Device list: an LC once (DAW and MIDI port), with its mode; in its custom mode with the mode it plays", {
		var r = ~dawLc.value, ce = r[0], got = List[], devs, lc;
		ce.midiPorts[2] = (name: "LCXL3 1 / MIDI Out", kind: \lc, driver: 'lcxl3-custom');
		ce.midiPorts[3] = (name: "LCXL3 2 / MIDI Out", kind: \lc, driver: 'lcxl3-custom');
		ce.midiPorts[4] = (name: "Launchkey MK4 25 / MIDI Out", kind: \launchkey);
		ce.uiOn = true; ce.uiSend = { |self ... msg| if(msg[0] == '/ce/midi') { got.add(msg[1]) } };
		ce.midiCC(127, 107, 1, 0);
		ce.midiCC(10, 61, 3, 0);
		devs = ce.uiDevices; lc = devs.detect { |d| d.name == "LCXL3 1" };
		(devs.collect(_.name) == ["LCXL3 1", "LCXL3 2", "Launchkey MK4 25"]) and: { lc.via == "daw" } and: { lc.mode == 2 }
			and: { lc.modeName == "colour" }
			and: { devs[1].via == "custom" } and: { devs[1].mode == 2 } and: { devs[2].mode.isNil }
			and: { got.size == 2 } });

	// --- stems and stem tracks (sc/lib/stems.scd, addons.scd, stemtrack.scd) ---
	{
		var demo = root +/+ "sc/tracks/090-stem-demo/090-stem-demo.track";
		var bassRef = "bassWarm/bass-warm-brightness-space-length-pattern-octave.stem";
		var of = { |log, stem, from = 0, to = inf|
			log.select { |l| (l[1] == stem) and: { l[0] >= from } and: { l[0] < to } } };
		var beatsOf = { |log, stem, from, to| of.(log, stem, from, to).collect { |l| l[0].round(1e-3) } };
		// a stem track prepared in a score, its columns started, faders of columns 1 and 4 and the master up
		var ready = { var ce = loadCe.value, track = ce.loadTrack(demo);
			ce.prepare(ScoreStreamPlayer.new, track); ce.patterns; faders.(ce, [5, 8, 12]); [ce, track] };
		check.("stem: a .stem loads as a column with its sample, patterns and add-on", {
			var ce = loadCe.value, track = ce.loadTrack(demo), col = track.columns['1:1'];
			(col[\sample] == \kick909) and: { col[\pats].size == 3 } and: { col[\addon] === ce.addons[\dropOut] }
				and: { track.stems.collect(_.name) == [\s1_1, \s1_4] } });
		check.("stem track: both stems play, the bass on the chord's root", {
			var log = play.(demo, 4), bass = of.(log, \s1_4);
			(of.(log, \s1_1).size == 16) and: { bass.size == 24 } and: { bass.every { |l| l[2][\midi] == 33 } } });
		check.("stem: Pattern cycles at the next bar", {
			var log = play.(demo, 4, [[1.5, 40]]);
			(beatsOf.(log, \s1_4, 4, 8) == beatsOf.(play.(demo, 4), \s1_4, 4, 8))
				and: { beatsOf.(log, \s1_4, 8, 12) == [8.5, 9.5, 10.5, 11.5] } });
		check.("stem: a knob reaches its bus, notes read the bus", {
			var x = ready.value, ce = x[0], sent = List[], note;
			ce.setCC(13, 0.5, { |m| sent.add(m) });
			note = x[1].columns['1:1'].stepNotes(0)[0];
			sent.any { |m| m == [\c_set, ce.stateBus[\s1_1_bright], 0.5] }
				and: { note[\bright] == ce.stateMap(\s1_1_bright) } });
		check.("stem: the add-on fires (Drop out mutes the kick, Octave lifts the bass)", {
			var log = play.(demo, 4, [[1, 45, 4], [2, 48, 4]]);
			of.(log, \s1_1, 4, 8).isEmpty and: { of.(log, \s1_1, 8, 12).size == 4 }
				and: { of.(log, \s1_4, 8, 12).every { |l| l[2][\midi] == 45 } }
				and: { of.(log, \s1_4, 12, 16)[0][2][\midi] == 33 } });
		check.("stem: every add-on of sc/stems/addons.json is built and changes what plays", {
			var x = ready.value, ce = x[0], col = x[1].columns['1:4'];
			var ids = File.readAllString(root +/+ "sc/stems/addons.json").parseJSON["addons"].keys.asArray.sort;
			var sig = { (0..63).collect { |k|
				col.stepNotes(k).collect { |n| [n[\instrument], n[\midi], n[\hold], n[\at], n[\amp]] } }
				++ col.stateValues.asSortedArray };
			var off = sig.value;
			ids.every { |id| var on, addon = ce.addons[id.asSymbol];
				(addon[\sounds] ? []).do { |s| if(ce.sounds[s].isNil) { ce.loadSound(s) } };
				col[\addon] = addon; col[\addonMode] = \hold; ce.cc[48] = 1; col[\addonState][\since] = nil;
				on = sig.value; ce.cc[48] = 0;
				if(on == off) { "  add-on % changes nothing".format(id).postln };
				on != off } });
		check.("stem: silent columns are gated (no hits made at fader 0)", {
			var x = ready.value, ce = x[0], col = x[1].columns['1:1'], asked = 0, notes;
			col[\patternHits] = { asked = asked + 1; [] };
			ce.cc[5] = 0; notes = (0..31).collect { |k| col.stepNotes(k) };
			ce.cc[5] = 1; (0..3).do { |k| col.stepNotes(k) };
			(asked == 4) and: { notes.every(_.isEmpty) } });
		check.("stem: Break takes out the stems marked break out at the next bar", {
			var log = play.(demo, 4, [[0.5, 52]]);
			(of.(log, \s1_1, 0, 4).size == 4) and: { of.(log, \s1_1, 4, 16).isEmpty } and: { of.(log, \s1_4, 4, 16).isEmpty } });
		check.("stem: code hatch files (stem, knob, b1, b2) load and play", {
			var x = ready.value, ce = x[0], dir = Platform.defaultTempDir +/+ "ce-stem-code", stem, col, notes;
			var write = { |name, code| File.mkdir(dir); File.use(dir +/+ name, "w", { |f| f.write(code) }) };
			write.("hits.scd", "{ |col, k| if(k % 8 == 0) { [(at: 0, dur: 2, note: 7, vel: 0.5)] } { [] } }");
			write.("knob.scd", "{ |v, col| (dark: v) }");
			write.("press.scd", "{ |col| col[\\pressed] = true }");
			write.("addon.scd", "(mute: true)");
			stem = ce.loadStem(bassRef);
			stem[\dir] = dir; stem[\code] = "hits.scd";
			stem[\controls][\k3] = (label: "Dark", about: "x.", code: "knob.scd");
			stem[\controls][\b1][\code] = "press.scd";
			stem[\controls][\b2] = (label: "Mute", about: "x.", mode: "hold", code: "addon.scd");
			col = ce.stemColumn(stem, '1:4', x[1]); col.startCol(ce); x[1].columns['1:4'] = col;
			ce.cc[32] = 0.5;
			notes = (0..15).collect { |k| col.stepNotes(k) }.flatten(1);
			col.pressB1; ce.cc[48] = 1;
			(notes.size == 2) and: { notes.every { |n| (n[\midi] == 40) and: { n[\amp] == 0.5 } and: { n[\dark] == 0.5 } } }
				and: { col[\pressed] == true } and: { col.stepNotes(16).isEmpty } });
		check.("swap: a stem takes over its slot at the next bar, the other columns play on", {
			var log = play.(demo, 4, [[1.5, { ~lastCe.swapSlot('1:1', bassRef, { |msgs, done| done.value }) }]]);
			var tags = ~lastCe.track.tagLines, swapped = of.(log, \s1_1, 8, 16);
			of.(log, \s1_1, 0, 8).every { |l| l[2][\instrument] == \ce_kick909 } and: { swapped.notEmpty }
				and: { swapped.every { |l| l[2][\instrument] == \ce_bassWarm } }
				and: { tags.includesEqual("// @ctl 16:1.b2 Octave | one octave up while held.") }
				and: { beatsOf.(log, \s1_4, 0, 16) == beatsOf.(play.(demo, 4), \s1_4, 0, 16) } });
		check.("stem track: @ctl lines from the stems and the frame", {
			var ce = loadCe.value, lines = ce.loadTrack(demo).tagLines;
			lines.do { |l| ("TAG " ++ l).postln };
			lines.includesEqual("// @ctl 16:4.k3 Length | short ↔ long.")
				and: { lines.includesEqual("// @ctl g.k1 Fog | clear ↔ muffled (all low-passes down).") } });
		// --- the LC surface on a stem track (lcxl3-surface.scd, stempages.scd, stemmenu.scd, stemtrack.scd mute / solo) ---
		// 090 prepared in a score, one or two simulated LCs in DAW mode; sent: what LC 1 got
		~surf = { |two = false|
			var ce = loadCe.value, track = ce.loadTrack(demo), r, srv = List[];
			ce.prepare(ScoreStreamPlayer.new, track); ce.patterns; faders.(ce, [5, 8, 12]);
			r = ~dawLc.(true, ce);
			if(two) { ~dawLc.(true, ce, 2) };
			ce.server = (sendMsg: { |self ...m| srv.add(m) }, latency: 0);
			ce.swapLoad = { |m, done| done.value };
			[ce, track, r[1], srv] };
		~press = { |ce, num, uid = 1| ce.midiCC(127, num, uid, 0); ce.midiCC(0, num, uid, 0) };
		~hold = { |ce, held, num, uid = 1| ce.midiCC(127, held, uid, 0); ~press.(ce, num, uid); ce.midiCC(0, held, uid, 0) };
		~shift = { |ce, num, uid = 1| ce.midiCC(127, 63, uid, 6); ~press.(ce, num, uid); ce.midiCC(0, 63, uid, 6) };
		~swapOpen = { |ce, slot, uid = 1| ~press.(ce, 106, uid); ce.midiCC(127, 52, uid, 0); ce.surfArm(uid, slot) };
		~swapEnd = { |ce, uid = 1| ce.midiCC(0, 52, uid, 0) };
		check.("surface: held Solo/Arm + button 1 solos, held Mute/Select + button 2 mutes, plain buttons stay live; LEDs blue / red", {
			var x = ~surf.value, ce = x[0], track = x[1], sent = x[2], pattern = track.columns['1:1'][\patLatch].pending, ok;
			ok = sent.includesEqual([\cc, 0, 65, ce.surfColours[\arm]]) and: { sent.includesEqual([\cc, 0, 66, ce.surfColours[\mute]]) };
			~hold.(ce, 65, 45); ok = ok and: { ce.mixState('1:1')[\pendSolo].not };
			~hold.(ce, 66, 37); ok = ok and: { track.columns['1:1'][\patLatch].pending == pattern } and: { ce.mixState('1:1')[\pendMute].not };
			~hold.(ce, 65, 37); ok = ok and: { ce.mixState('1:1')[\pendSolo] };
			~hold.(ce, 66, 45); ok = ok and: { ce.mixState('1:1')[\pendMute] };
			~press.(ce, 65); ~press.(ce, 37);
			ok and: { ce.lcDaw[1].surf.held.isNil } });
		check.("surface: Shift + button 2 edits a column (it pulses), Track ▶ moves it, button 2 again ends Edit", {
			var x = ~surf.value, ce = x[0], track = x[1], sent = x[2], s = ce.lcDaw[1].surf, ok, pattern;
			pattern = track.columns['1:1'][\patLatch].pending;
			sent.clear; ~shift.(ce, 45);
			ok = (s.context == \edit) and: { s.target == '1:1' } and: { sent.any { |m| m[0] == \cc and: { m[1] == 2 } and: { m[2] == 45 } } }
				and: { track.columns['1:1'][\patLatch].pending == pattern };
			~press.(ce, 102); ok = ok and: { s.target == '1:4' };
			~press.(ce, 102); ok = ok and: { s.target == '1:1' };
			~shift.(ce, 45);
			ok and: { s.context == \play } and: { s.target.isNil } and: { track.columns['1:1'][\patLatch].pending == pattern }
				and: { ~press.(ce, 66); ~press.(ce, 37); track.columns['1:1'][\patLatch].pending != pattern } });
		check.("surface: Track ◀ ▶ switch Mode 1 / 2 in Play (a stem track); the small button opens and closes the binding page", {
			var x = ~surf.value, ce = x[0];
			~press.(ce, 104); ~press.(ce, 104); ~press.(ce, 102);
			(ce.lcDaw[1].mode == 2) and: { ~press.(ce, 103); ce.lcDaw[1].mode == 1 } and: { ce.lcDaw[1].surf.context == \play } });
		check.("keyboard LC: keys run the surface on a virtual LC (Track, held Solo + a button, Shift + button 2 = Edit); a real LC stays as it is", {
			var x = ~surf.value, ce = x[0], st, ok;
			ce.controlSet(\keyboard);
			ce.kbdKey('track-right', 1); ce.kbdKey('track-right', 0);
			st = ce.lcDaw[ce.kbdUid];
			ok = (st.mode == 2) and: { st.out.isNil } and: { ce.lcDaw[1].mode == 1 };
			ce.kbdKey('track-left', 1); ce.kbdKey('track-left', 0);
			ok = ok and: { st.mode == 1 };
			ce.kbdKey(\solo, 1); ce.kbdButton(37, 127, 1); ce.kbdButton(37, 0, 1); ce.kbdKey(\solo, 0);
			ok = ok and: { ce.mixState('1:1')[\pendSolo] } and: { st.surf.held.isNil };
			ce.kbdKey(\shift, 1); ce.kbdButton(45, 127, 1); ce.kbdButton(45, 0, 1); ce.kbdKey(\shift, 0);
			ok and: { st.surf.context == \edit } and: { st.surf.target == '1:1' } and: { ce.lcDaw[1].mode == 1 } });
		check.("control: a plugged-in LC drives and the keys do nothing; Keyboard hands the macro page over and the LC is ignored; LC hands it back; an unplug changes nothing", {
			var x = ~surf.value, ce = x[0], lc = ce.lcDaw[1], kb, ok;
			ce.kbdKey('page-up', 1); ce.kbdKey('page-up', 0);
			ok = (ce.controlNow == \lc) and: { ce.lcDaw[ce.kbdUid].isNil } and: { lc.surf.layer == 0 };
			~press.(ce, 106);
			ok = ok and: { lc.surf.layer == 1 };
			ce.controlSet(\keyboard);
			kb = ce.lcDaw[ce.kbdUid];
			ok = ok and: { ce.controlNow == \keyboard } and: { kb.surf.layer == 1 } and: { lc.surf.layer == 0 }
				and: { lc.screen[1] == "keyboard control" };
			~press.(ce, 106);
			ok = ok and: { lc.surf.layer == 0 } and: { kb.surf.layer == 1 };
			ce.kbdKey('page-up', 1); ce.kbdKey('page-up', 0);
			ok = ok and: { kb.surf.layer == 2 };
			ce.controlSet(\lc);
			ok = ok and: { ce.controlNow == \lc } and: { lc.surf.layer == 2 } and: { kb.surf.layer == 0 }
				and: { lc.screen[1] != "keyboard control" };
			ce.midiGone(1);
			ok = ok and: { ce.controlNow == \lc };
			ce.controlSet(\keyboard);
			ok and: { ce.controlNow == \keyboard } and: { ce.controlBy(ce.kbdUid) } });
		check.("control: the first scan decides once (an LC plugged in: the LC); unplugging it later keeps the LC in control", {
			var x = ~surf.value, ce = x[0], ok;
			ok = ce.control.isNil and: { ce.controlNow == \lc };
			ce.controlDecide;
			ce.midiGone(1);
			ok and: { ce.control == \lc } and: { ce.controlNow == \lc } and: { ce.controlBy(ce.kbdUid).not } });
		check.("edit: the screen shows each knob's name and a value bar; the edited knobs pulse between dark and their brightness", {
			var x = ~surf.value, ce = x[0], sent = x[2], s = ce.lcDaw[1].surf, ok, lines, led = { |k| sent.select { |m| m[0] == \sx and: { m[1] == 1 }
				and: { m[3] == k } }.last !? { |m| m.drop(4) } };
			~shift.(ce, 45);
			lines = ce.surfEditLines(ce.lcDaw[1]);
			ok = (lines.size == 3) and: { lines.every { |l| l.size <= 18 and: { l.contains("[") } } } and: { ce.surfBar(0) == "[#--------]" }
				and: { ce.surfBar(1) == "[========#]" };
			ce.midiCC(100, 13, 1, 15); ok = ok and: { ce.surfEditLines(ce.lcDaw[1])[0] != lines[0] };
			sent.clear; ce.surfPulseTick(0); ok = ok and: { led.(13) == [0, 0, 0] };
			sent.clear; ce.surfPulseTick(ce.surfPulsePeriod / 2);
			ok = ok and: { led.(13).sum > 0 } and: { led.(21).notNil } and: { led.(29).notNil };
			~shift.(ce, 45); ok and: { ce.surfPulseTick(0).not } });
				check.("pages: in Edit Page ▲ pages the target, its knob moves the page knob (strip pan), not the CC", {
			var x = ~surf.value(true), ce = x[0], before = ce.val(21), ok;
			~shift.(ce, 45); ~press.(ce, 106);
			ok = ce.lcDaw[1].surf.pages['1:1'] == 2;
			~shift.(ce, 45); ok = ok and: { ce.lcDaw[1].surf.context == \play } and: { ce.lcDaw[1].surf.pages['1:1'] == 2 };
			ce.midiCC(64, 21, 1, 15); ce.midiCC(100, 21, 1, 15);                       // column 1, row 2: Pan
			ok = ok and: { ce.val(21) == before } and: { ce.pageVal["1:1 p2 k2"] > 0.5 }
				and: { ce.stateVal[\s1_1_sPan] == ce.pageVal["1:1 p2 k2"] };
			ce.midiCC(64, 21, 2, 15); ce.midiCC(100, 21, 2, 15);                       // LC 2 is in Play: page 1
			ok = ok and: { ce.val(21) > before };
			~shift.(ce, 45); ~press.(ce, 106);                                          // Strip only: back to page 1
			ok and: { ce.lcDaw[1].surf.pages['1:1'] == 1 } });
		check.("defaults: knobs start at their defaults, Shift + Track ◀ in Edit resets the page, no default = 0", {
			var x = ~surf.value, ce = x[0], ok;
			ok = (ce.pageVal["1:1 p2 k2"] == 0.5) and: { ce.pageVal["1:1 p2 k1"] == 0 } and: { ce.val(13) == 0 }
				and: { ce.knobStart(x[1], '1:1', 1, 1)[\v] == 0 };
			~shift.(ce, 45); ~press.(ce, 106);
			ce.setPage("1:1 p2 k2", 0.9, { }); ce.setPage("1:1 p2 k1", 0.3, { });
			~shift.(ce, 103);
			ok and: { ce.pageVal["1:1 p2 k2"] == 0.5 } and: { ce.pageVal["1:1 p2 k1"] == 0 } });
		check.("defaults: a stem's default is where its knob starts, a reset returns there", {
			var ce = loadCe.value, track = ce.loadTrack(demo);
			track.columns['1:4'][\stem][\controls][\k3][\default] = "0.4";
			ce.pagesLoad(track); ce.prepare(ScoreStreamPlayer.new, track);
			(track.ccStart[32] == 0.4) and: { ce.setCC(32, 1, { }); ce.resetPage('1:4', 1, { }); ce.val(32) == 0.4 } });
		check.("track defaults: a slot starts where the track says, a swapped-in stem at its own default", {
			var ce = loadCe.value, track = ce.loadTrack(demo), told = List[];
			track.defaults = ('1:4': (length: "0.7", 'p2.pan': "0.25"));
			ce.pagesLoad(track);
			ce.status = { |self, label, value| told.add(value) };
			(track.ccStart[32] == 0.7) and: { ce.pageVal["1:4 p2 k2"] == 0.25 }
				and: { ce.knobStart(track, '1:1', 1, 3)[\from] == \stem }
				and: { ce.prepare(ScoreStreamPlayer.new, track); ce.resetPage('1:4', 2, { }); told.includesEqual("page 2 to track default") }
				and: { track.columns['1:4'][\stem][\ref] = "other.stem"; ce.knobStart(track, '1:4', 1, 3)[\v] == 0 } });
		check.("pages: a Rhythm page knob thins the column's hits, a scale knob multiplies a note parameter", {
			var x = ~surf.value, ce = x[0], col = x[1].columns['1:4'], all, few, def = ce.loadSound(\sdSample).def;
			col[\pages] = ce.stemPages((pages: ["strip", "rhythm"]));
			all = (0..63).collect { |k| col.stepNotes(k).size }.sum;
			ce.pageVal["1:4 p3 k1"] = 0.3;
			few = (0..63).collect { |k| col.stepNotes(k).size }.sum;
			col[\pages] = ce.stemPages((pages: ["filter"]));
			def.add; ce.pageVal["1:4 p2 k1"] = 1;
			(few < all) and: { few > 0 } and: { ce.pageNotes(col, [(instrument: def.name, cutMul: 1.5)], 0)[0][\cutMul] == 6 } });
		check.("mute: lands on the bar (strip at 0), the fader keeps its value, a second press before the bar cancels", {
			var x = ~surf.value, ce = x[0], track = x[1], mute = { |k| track.slotStep('1:1', k).select { |n| n[\msg].notNil }
				.select { |n| n[\msg][2] == \mute }.collect { |n| n[\msg][3] } }, ok, fader = ce.val(5);
			mute.(0);
			ce.mute('1:1'); ok = mute.(4).isEmpty and: { ce.mixState('1:1')[\pendMute] };
			ok = ok and: { mute.(16) == [0] } and: { ce.val(5) == fader } and: { ce.mixState('1:1')[\muted] };
			ce.mute('1:1'); ce.mute('1:1');
			ok = ok and: { mute.(32).isEmpty };
			ce.mute('1:1'); ok and: { mute.(48) == [1] } });
		check.("solo: the columns not soloed go silent at the bar; several solos add up; a load clears them", {
			var x = ~surf.value, ce = x[0], track = x[1], gain = { |slot, k| track.slotStep(slot, k).select { |n| n[\msg].notNil }
				.select { |n| n[\msg][2] == \mute }.collect { |n| n[\msg][3] } }, ok;
			gain.('1:1', 0); gain.('1:4', 0);
			ce.solo('1:4');
			ok = (gain.('1:1', 16) == [0]) and: { gain.('1:4', 16).isEmpty };
			ce.solo('1:1');
			ok = ok and: { gain.('1:1', 32) == [1] };
			ok and: { ce.loadTrack(demo)[\mix][\soloed].isEmpty } });
		check.("mute / solo from the LC: held Mute/Select + button 2 mutes, held Solo/Arm + button 1 solos, flashing until the bar", {
			var x = ~surf.value, ce = x[0], track = x[1], sent = x[2], pattern = track.columns['1:4'][\patLatch].pending;
			sent.clear; ~hold.(ce, 66, 45); ~hold.(ce, 65, 40);
			ce.mixState('1:1')[\pendMute] and: { ce.mixState('1:4')[\pendSolo] }
				and: { track.columns['1:4'][\patLatch].pending == pattern }
				and: { sent.includesEqual([\cc, 1, 45, ce.surfColours[\muted][0]]) }
				and: { track.slotStep('1:1', 0); track.slotStep('1:1', 16); ce.mixState('1:1')[\silent] } });
		check.("solo: every column's top button shows it at the bar (soloed yellow, the others dark), no fader move needed", {
			var x = ~surf.value, ce = x[0], track = x[1], sent = x[2], top = { |i| sent.select { |m| m[0] == \sx and: { m[1] == 1 }
				and: { m[3] == i } }.last !? { |m| m.drop(4) } };
			track.slotStep('1:1', 0); ce.solo('1:4'); sent.clear;
			track.slotStep('1:1', 16);
			(top.(40) == ce.surfColours[\soloed][1]) and: { top.(37) == [0, 0, 0] } });
		check.("menu: holding Swap and turning a column's knobs opens its menu on the screen; the cancel button leaves it (nothing changes)", {
			var x = ~surf.value, ce = x[0], track = x[1], sent = x[2], s = ce.lcDaw[1].surf, ok, text;
			sent.clear; ~swapOpen.(ce, '1:1');
			text = sent.select { |m| m[0] == \sx and: { m[1] == 6 } and: { m[2] == 0x35 } }.collect(~sxText);
			ok = (s.context == \browse) and: { s.armed == '1:1' } and: { text.notEmpty }
				and: { s.menu.cands.every { |e| ce.lowRoles.includes(e.role) } };
			~press.(ce, 44);
			ok = ok and: { s.context == \play } and: { track.pending['1:1'].isNil };
			ce.midiCC(64, 29, 1, 15);
			ok = ok and: { s.context == \play };
			~swapEnd.(ce);
			ok = ok and: { s.holding.isNil } and: { track.pending['1:1'].isNil };
			~swapOpen.(ce, '1:1'); ~swapEnd.(ce);                                       // released without a turn: no change
			ok = ok and: { s.context == \play } and: { track.pending['1:1'].isNil };
			~shift.(ce, 37);                                                            // Shift + button 1 arms nothing
			ok and: { s.context == \play } });
		check.("menu: only stems the track's frame plays are offered", {
			var x = ~surf.value, ce = x[0], menu = ce.menuOpen('1:4', 1);
			menu.cands.every { |e| e.ref == menu.now.ref or: { ce.stemMisfits[e.ref.asSymbol].isNil } } });
		check.("menu: the armed column's knobs scroll Category, Stem, Version; confirm swaps at the next bar", {
			var x = ~surf.value, ce = x[0], track = x[1], sent = x[2], s = ce.lcDaw[1].surf, was = track.slots['1:1'], ok, ref, lines;
			~swapOpen.(ce, '1:1');
			lines = ce.menuLines(s.menu);
			ok = lines[0].beginsWith("kick") and: { lines[2].contains("now") } and: { ce.menuChoice(s.menu).isNil };
			ce.midiCC(64, 29, 1, 15); ce.midiCC(127, 29, 1, 15);                    // knob 3: the last version
			ref = ce.menuChoice(s.menu);
			ok = ok and: { ref.notNil } and: { ref != was } and: { ce.val(29) == 0 };
			sent.clear; ce.midiCC(64, 13, 1, 15); ce.midiCC(0, 13, 1, 15);           // knob 1: the first category
			ok = ok and: { s.menu.sel[0] == 0 } and: { ~knobSends.(sent).any { |m| m[2] == 21 } };   // knob 2 follows
			ce.menuGo(s.menu, s.menu.cands.detect { |e| e.ref == ref });
			~swapEnd.(ce);
			ok = ok and: { track.pending['1:1'].notNil } and: { track.slots['1:1'] == was };
			track.slotStep('1:1', 16);
			ok and: { track.slots['1:1'] == ref } and: { track.undo['1:1'] == was } });
		check.("menu: after a swap the category back (first) holds the stem before it; Track ◀ ▶ step categories", {
			var x = ~surf.value, ce = x[0], track = x[1], s = ce.lcDaw[1].surf, was = track.slots['1:1'], other, ok;
			~swapOpen.(ce, '1:1');
			other = s.menu.cands.detect { |e| e.ref != was and: { ce.menuFits(s.menu, e.ref) } }.ref;
			ce.menuSwap('1:1', other); ~press.(ce, 44); ~swapEnd.(ce); track.slotStep('1:1', 16);
			ce.midiCC(127, 52, 1, 0); ce.surfArm(1, '1:1');
			ok = (s.menu.cats[0] == \back) and: { s.menu.sel[0] == 1 };
			~press.(ce, 103);
			ok and: { ce.menuLines(s.menu)[0] == ("back 1/%".format(s.menu.cats.size)) } and: { ce.menuChoice(s.menu) == was }
				and: { ~swapEnd.(ce); track.slotStep('1:1', 32); track.slots['1:1'] == was } });
		check.("surface: two LCs have their own context; arming the other LC's armed slot moves the arm", {
			var x = ~surf.value(true), ce = x[0];
			~swapOpen.(ce, '1:1', 1); ~shift.(ce, 48, 2);
			(ce.lcDaw[1].surf.context == \browse) and: { ce.lcDaw[2].surf.context == \edit }
				and: { ~swapOpen.(ce, '1:1', 2); ce.lcDaw[1].surf.context == \play } and: { ce.lcDaw[1].surf.note.contains("armed") }
				and: { ce.lcDaw[2].surf.armed == '1:1' } });
		check.("surface: on a hand-written track, or a track that opts out, Page ▲ / ▼ switch the mode (phase 1)", {
			var r = ~dawLc.value, ce = r[0], x = ~surf.value, ce2 = x[0];
			~press.(ce, 106);
			x[1].surface = false; ~press.(ce2, 106); ~press.(ce2, 45);
			(ce.lcDaw[1].mode == 2) and: { ce2.lcDaw[1].mode == 2 } and: { ce2.lcDaw[1].surf.context == \play } });
		check.("knob colours: K1-K5 give every knob a colour, K5 pulses on the default", {
			var x = ~surf.value, ce = x[0], st = ce.lcDaw[1];
			[\k1, \k2, \k3, \k4, \k5].every { |k| ce.knobColours = k;
				(13..36).every { |n| var l = ce.knobLook(st, n, 64); l[\rgb].size == 3 } }
				and: { ce.knobColours = \k5; ce.knobLook(st, 13, 0)[\pulse].notNil and: { ce.knobLook(st, 13, 90)[\pulse].isNil } } });
		// --- bindings (bindings.scd, lcxl3-bind.scd): the runner ticks per 16th (~ce.bindTick k) ---
		~ticks = { |ce, from, to| (from..to).do { |k| ce.bindTick(k) } };
		check.("bindings: a Fade starts at the next bar, ends on its value, the knob follows on the LC", {
			var x = ~surf.value, ce = x[0], sent = x[2], b, ok;
			~ticks.(ce, 0, 5);
			b = ce.bindStart((target: "1:1 k1", source: "ramp", to: 0.8, over: 2));
			ok = b.startK == 16;
			~ticks.(ce, 6, 24); ok = ok and: { ce.val(13) > 0 } and: { ce.val(13) < 0.8 };
			sent.clear; ~ticks.(ce, 25, 48);
			ok and: { ce.val(13) == 0.8 } and: { ce.bindings.isEmpty } and: { ~knobSends.(sent).any { |m| m[2] == 13 and: { m[3] == 102 } } } });
		check.("bindings: a start in the first 16ths of a bar (the runner is ahead of the sound) takes that bar", {
			var x = ~surf.value, ce = x[0];
			~ticks.(ce, 0, 65);
			ce.bindStart((target: "fog", source: "ramp", to: 1, over: 1)).startK == 64 });
		check.("bindings: a hand on the control takes it back from its Fade, the other Fade goes on", {
			var x = ~surf.value, ce = x[0], a, b;
			a = ce.bindStart((target: "1:1 k1", source: "ramp", to: 1, over: 4));
			b = ce.bindStart((target: "1:4 k1", source: "ramp", to: 1, over: 4));
			~ticks.(ce, 0, 20);
			ce.midiCC(10, 13, 1, 15); ce.midiCC(20, 13, 1, 15);
			~ticks.(ce, 21, 30);
			(a.state == \done) and: { b.state == \run } });
		check.("bindings: a Fade on a fader leaves the fader to pickup; a touch of the fader ends it, the value stays (Q6)", {
			var x = ~surf.value, ce = x[0], b, v;
			b = ce.bindStart((target: "1:1 level", source: "ramp", to: 0.2, over: 2));
			~ticks.(ce, 0, 12); v = ce.val(5);
			ce.midiCC(127, 5, 1, 15);
			(b.state == \done) and: { ce.val(5) == v } and: { v < 1 } and: { v > 0.2 } });
		check.("bindings: a second Fade on a target replaces the first (the last start wins)", {
			var x = ~surf.value, ce = x[0], a, b;
			a = ce.bindStart((target: "fog", source: "ramp", to: 1, over: 8));
			~ticks.(ce, 0, 20);
			b = ce.bindStart((target: "fog", source: "ramp", to: 0, over: 1));
			~ticks.(ce, 21, 70);
			(a.state == \done) and: { ce.bindings.isEmpty } and: { ce.val(20) == 0 } });
		check.("bindings: an LFO swings around the base, follows a hand on the knob, and lets go at its release", {
			var x = ~surf.value, ce = x[0], vals = List[], ok;
			ce.setCC(20, 0.5, { });
			ce.bindStart((target: "fog", source: "sine", depth: 0.2, rate: 1));
			(0..15).do { |k| ce.bindTick(k); vals.add(ce.val(20)) };
			ok = (vals.maxItem > 0.65) and: { vals.minItem < 0.35 } and: { ce.baseOf(20) == 0.5 };
			ce.setCC(20, 0.1, { }); ce.bindTick(16);
			ok = ok and: { ce.baseOf(20) == 0.1 } and: { ce.val(20) != 0.1 };
			ce.bindRelease("fog"); ce.bindTick(17);
			ok and: { ce.val(20) == 0.1 } and: { ce.bindBase.isEmpty } });
		check.("bindings: an LFO on a page knob moves the strip, the knob shows its base; its LED follows the swing", {
			var x = ~surf.value(true), ce = x[0], sent = x[2], base = ce.pageValue('1:1', 2, 2), ok, leds;
			ce.bindStart((target: "1:1 p2 k2", source: "steps", depth: 0.3, rate: 0.25, seed: 3));
			~ticks.(ce, 0, 9);
			ok = (ce.pageVal["1:1 p2 k2"] != base) and: { ce.pageValue('1:1', 2, 2) == base };
			~shift.(ce, 45); ~press.(ce, 106); ~shift.(ce, 45);
			sent.clear; ~ticks.(ce, 10, 40);
			leds = sent.select { |m| m[0] == \sx and: { m[1] == 1 } and: { m[3] == 21 } }.collect { |m| m.drop(4) };
			ok and: { leds.asSet.size > 2 } and: { sent.select { |m| m[0] == \cc and: { m[1] == 3 } }.isEmpty } });
		check.("bindings: the cap refuses a ninth; checks refuse a wrong target, source, mode or field", {
			var x = ~surf.value, ce = x[0], fails;
			8.do { ce.bindStart((target: "fog", source: "sine", depth: 0.1, rate: 1)) };
			fails = [(target: "thin", source: "sine", depth: 0.1, rate: 1), (target: "1:5 k1", source: "sine", depth: 0.1, rate: 1),
				(target: "fog", source: "noise", depth: 0.1, rate: 1), (target: "fog", source: "sine", mode: "write", depth: 0.1, rate: 1),
				(target: "fog", source: "ramp", to: 2, over: 1), (target: "fog", source: "sine", depth: 0.1, rate: 1, to: 1)];
			ce.bindStart(fails[0]).isString and: { ce.bindStart(fails[0]).contains("cap") }
				and: { ce.bindReset; fails.drop(1).every { |f| ce.bindStart(f).isString } } });
		check.("bindings: a track's standing bindings start at bar 0; act bind / release start and end one, echoed for takes", {
			var ce = loadCe.value, track = ce.loadTrack(demo), echo = List[], b;
			track.bindings = [(target: "1:4 k1", source: "drift", depth: 0.2, rate: 2)];
			ce.prepare(ScoreStreamPlayer.new, track); ce.patterns;
			ce.server = (sendMsg: { }); ce.uiOn = true; ce.uiAddr = (sendMsg: { |self ...m| echo.add(m) });
			b = ce.bindings[0];
			ce.bindTick(0);
			ce.act(\bind, ["{\"target\":\"fog\",\"source\":\"ramp\",\"to\":\"default\",\"over\":\"2b\"}"]);
			ce.act(\release, ["1:4 k1"]);
			(b.startK == 0) and: { b.standing } and: { b.state == \done } and: { ce.bindings.size == 2 }
				and: { echo.any { |m| m[0] == '/ce/act' and: { m[1] == 'bind' } } }
				and: { echo.any { |m| m[0] == '/ce/act' and: { m[1] == 'release' } and: { m[2] == "1:4 k1" } } } });
		check.("bindings: a seeded drift repeats in a render, another seed differs", {
			var render = { |seed| var ce = loadCe.value, track = ce.loadTrack(demo), msgs, score, bus;
				track.bindings = [(target: "fog", source: "drift", depth: 0.4, rate: 0.5, seed: seed)];
				msgs = ce.prepare(ScoreStreamPlayer.new, track);
				score = ce.makeScore(ce.patterns.asStream, 16, track.bpm / 60, msgs);
				bus = ce.ccIndex(20);
				score.score.collect { |e| e.drop(1).select { |m| m[0] == \c_set and: { m[1] == bus } }.collect(_[2]) }.flatten };
			var a = render.(5);
			(a.size > 100) and: { a == render.(5) } and: { a != render.(6) } });
		check.("binding page: touch a knob, set a Fade on column 8's knobs, confirm on its top button; Mute/Select releases", {
			var x = ~surf.value, ce = x[0], sent = x[2], s, b, ok;
			~press.(ce, 104); s = ce.lcDaw[1].surf;
			ok = s.context == \bind;
			ce.midiCC(60, 21, 1, 15); ce.midiCC(61, 21, 1, 15);
			ok = ok and: { s.bind.target.text == "1:1 k2" } and: { ce.val(21) == ce.knobStart(x[1], '1:1', 1, 2)[\v] };
			sent.clear; ce.surfLeds(1);
			ce.midiCC(10, 20, 1, 15); ce.midiCC(127, 20, 1, 15);
			ok = ok and: { s.bind.p[0] == 1 } and: { ce.bindPageLines(ce.lcDaw[1])[2].beginsWith("127") };
			~press.(ce, 44);
			ok = ok and: { ce.bindings.size == 1 } and: { s.bind.target.isNil } and: { ce.bindings[0].target.text == "1:1 k2" };
			~press.(ce, 107); ~press.(ce, 66);
			ok and: { ce.bindRunning.isEmpty } and: { ~press.(ce, 104); s.context == \play } });
		check.("binding page: an LFO from the page; cancel on column 8's bottom button starts nothing", {
			var x = ~surf.value, ce = x[0], s;
			~press.(ce, 104); s = ce.lcDaw[1].surf;
			ce.midiCC(60, 13, 1, 15); ~press.(ce, 102);
			~press.(ce, 52);
			(s.bind.kind == \lfo) and: { s.bind.target.isNil } and: { ce.bindings.isEmpty }
				and: { ce.midiCC(60, 13, 1, 15); ~press.(ce, 44); ce.bindings[0].mode == \add } });
		check.("binding page: Page ▲ ▼ list every running binding with its source; the shown control pulses; Mute/Select releases it", {
			var x = ~surf.value, ce = x[0], sent = x[2], st, s, ok, lines, v, fade;
			~ticks.(ce, 0, 3);
			ce.bindStart((target: "fog", source: "sine", depth: 0.1, rate: 1));
			ce.bindStart((target: "thin", source: "drift", depth: 0.1, rate: 2), true);
			ce.macroPress("wander"); ~ticks.(ce, 4, 40);
			~press.(ce, 104); st = ce.lcDaw[1]; s = st.surf; lines = { ce.bindPageLines(st) };
			ok = lines.value[0] == "fade · % on".format(ce.bindRunning.size);
			sent.clear; ~press.(ce, 107);
			ok = ok and: { lines.value[1] == "1/% fog".format(ce.bindRunning.size) } and: { lines.value[2] == "hand · sine" }
				and: { sent.includesEqual([\cc, 2, 20, ce.surfColours[\mark]]) };
			sent.clear; ~press.(ce, 107);
			ok = ok and: { lines.value[2] == "track · drift" } and: { s.bind.sel == 2 }
				and: { sent.includesEqual([\cc, 2, 28, ce.surfColours[\mark]]) };
			~press.(ce, 107);
			ok = ok and: { lines.value[2].beginsWith("wander") };
			~press.(ce, 106); ~press.(ce, 106);
			ok = ok and: { s.bind.sel == 1 };
			~press.(ce, 106); ok = ok and: { lines.value[1].beginsWith("%/".format(ce.bindRunning.size)) };
			~press.(ce, 107); ~press.(ce, 66);
			ok = ok and: { ce.bindRunning.collect(_.id).includes(1).not } and: { s.bind.sel.isNil };
			~press.(ce, 107); ~press.(ce, 66);
			ok = ok and: { ce.bindRunning.collect(_.id).includes(2).not };
			fade = ce.bindStart((target: "1:1 k3", source: "ramp", to: 1, over: 8)); ~ticks.(ce, 41, 150);
			v = ce.val(29); ce.bindRelease(fade.id.asString); ~ticks.(ce, 151, 200);
			ok and: { v > 0.01 } and: { v < 1 } and: { ce.val(29) == v } });
		// --- macros (macros.scd, sc/macros/): a press starts a recipe at the next bar, again stops it ---
		check.("macros: targets by role (all, a role, a group, a slot); the library and bank 1 load", {
			var x = ~surf.value, ce = x[0];
			(ce.macroSlots("all") == ['1:1', '1:4']) and: { ce.macroSlots("kick") == ['1:1'] } and: { ce.macroSlots("low") == ['1:1', '1:4'] }
				and: { ce.macroSlots("pad") == [] } and: { ce.macroSlots("nope").isNil }
				and: { ce.macroSlots("!kick") == ['1:4'] } and: { ce.macroSlots("pad|low") == ['1:1', '1:4'] }
				and: { ce.macroSlots("mode:2") == [] } and: { ce.macroSlots("tag:nope") == [] } and: { ce.macroSlots("pad|nope").isNil }
				and: { ce.macroTargets("all k1") == ["1:1 k1", "1:4 k1"] } and: { ce.macroTargets("fog") == ["fog"] }
				and: { ce.macroTargets("master") == ["master"] }
				and: { x[1].global.removeAt(\master); ce.macroTargets("master") == ["1:1 level", "1:4 level"] }
				and: { ce.macroBanks[0].size == 16 } and: { ce.macroBanks[0].every { |n| n.isNil or: { n == ce.macroSwapName } or: { ce.macros[n].notNil } } }
				and: { ce.macroBanks.every { |b| b[15] == ce.macroSwapName } } });
		check.("macros: leave skips a column whose fader is down; spread gives each target its own seed", {
			var x = ~surf.value, ce = x[0], ok;
			ce.setCC(5, 0, { }); ce.setCC(8, 0.8, { });
			ce.macroEnterLeave(false); ok = ce.mixState('1:4')[\pendMute] and: { ce.mixState('1:1')[\pendMute].not };
			~ticks.(ce, 0, 3); ce.macroStart("wander"); ~ticks.(ce, 4, 20);
			ok and: { ce.bindings.select { |b| b.target.text.endsWith("k1") }.collect(_.seed).asSet.size == 2 } });
		check.("bindings: a duck drops on the beat and curves back; a gate is down for the second half", {
			var ce = loadCe.value, d = (src: \duck, depth: 0.5, rate: 0.25, phase: 0), g = (src: \gate, depth: 0.5, rate: 0.25, phase: 0);
			(ce.bindValue(d, 0) == -0.5) and: { (ce.bindValue(d, 0.125) + 0.125).abs < 0.001 }
				and: { ce.bindValue(g, 0.05) == 0 } and: { ce.bindValue(g, 0.2) == -0.5 } });
		check.("macros: a Set arms; its group's fader sets the target without sounding; the second press glides there", {
			var x = ~surf.value, ce = x[0], ok;
			ce.setCC(5, 0.5, { }); ~ticks.(ce, 0, 3);
			ce.macroPress("kick-set"); ok = ce.macroRunning("kick-set").state == \armed;
			ce.lcControl(7, 100, 5); ok = ok and: { ce.val(5) == 0.5 } and: { ce.macroRunning("kick-set").target[5] == (100 / 127) };
			ce.macroGlide = 1; ce.macroPress("kick-set"); ~ticks.(ce, 4, 40); ce.macroGlide = 4;
			ok and: { (ce.val(5) - (100 / 127)).abs < 0.01 } and: { ce.macroRuns.isEmpty } });
		check.("macros: a Cut runs until pressed again; then its group drops back in on the next phrase line", {
			var x = ~surf.value, ce = x[0], ok;
			~ticks.(ce, 0, 3); ce.macroPress("kick-cut"); ~ticks.(ce, 4, 70);
			ok = ce.macroMixed(\mute, '1:1') and: { ce.macroRunning("kick-cut").notNil };
			ce.macroPress("kick-cut"); ok = ok and: { ce.macroMixed(\mute, '1:1') };
			~ticks.(ce, 71, 130);
			ok and: { ce.macroMixed(\mute, '1:1').not } and: { ce.macroRuns.isEmpty } });
		check.("macros: on a macro page the faders only set targets and LvlSet glides there in one press; back on the pattern page pickup", {
			var x = ~surf.value, ce = x[0], ok;
			ce.setCC(5, 0.5, { }); ~ticks.(ce, 0, 3);
			~press.(ce, 106); ok = ce.faderModeOf(1) == 'set-point';
			ce.midiCC(100, 5, 1, 15); ok = ok and: { ce.val(5) == 0.5 } and: { ce.faderSet[5] == (100 / 127) };
			ce.macroGlide = 1; ~press.(ce, 37); ok = ok and: { ce.macroRunning("level-set-1").notNil }
				and: { ce.macroRunning("level-set-1").state != \armed };
			~ticks.(ce, 4, 40); ce.macroGlide = 4;
			ok = ok and: { (ce.val(5) - (100 / 127)).abs < 0.01 } and: { ce.macroRuns.isEmpty };
			ce.midiCC(20, 5, 1, 15); ~press.(ce, 107);
			ok and: { ce.faderModeOf(1) == \pickup } and: { ce.caught[1][\c5] == false }
				and: { ce.midiCC(30, 5, 1, 15); (ce.val(5) - (100 / 127)).abs < 0.01 } });
		check.("macros: a Set as an act (a click) glides at once to the faders; its echo carries the levels, which replay", {
			var x = ~surf.value, ce = x[0], ok, echo = List[], sent;
			ce.uiOn = true; ce.uiAddr = (sendMsg: { |self ...m| echo.add(m) });
			ce.setCC(5, 0.5, { }); ~ticks.(ce, 0, 3);
			ce.faderSet[5] = 100 / 127; ce.macroGlide = 1;
			ce.act(\macro, [ce.toJSON((name: "level-set-1"))]);
			ok = ce.macroRunning("level-set-1").notNil and: { ce.macroRunning("level-set-1").state != \armed };
			sent = echo.detect { |m| m[0] == '/ce/act' and: { m[1] == 'macro' } } !? { |m| ce.jsonEvent(m[2].asString.parseJSON) };
			~ticks.(ce, 4, 40);
			ok = ok and: { (ce.val(5) - (100 / 127)).abs < 0.01 } and: { sent.notNil } and: { sent[\levels].notNil };
			ce.act(\macro, [ce.toJSON((name: "level-set-1", glide: 0, levels: ().put('1:1', 0.6)))]);
			~ticks.(ce, 41, 80); ce.macroGlide = 4;
			ok and: { (ce.val(5) - 0.6).abs < 0.01 } and: { ce.macroRuns.isEmpty } });
		check.("macros: a Cut keeps its stem muted through a Set; the level still glides", {
			var x = ~surf.value, ce = x[0], ok;
			ce.setCC(5, 0.5, { }); ~ticks.(ce, 0, 3); ce.macroPress("kick-cut"); ~ticks.(ce, 4, 70);
			ok = ce.macroMixed(\mute, '1:1');
			ce.macroPress("kick-set"); ce.lcControl(7, 100, 5); ce.macroGlide = 1; ce.macroPress("kick-set");
			~ticks.(ce, 71, 110); ce.macroGlide = 4;
			ok and: { ce.macroMixed(\mute, '1:1') } and: { (ce.val(5) - (100 / 127)).abs < 0.01 } });
		check.("macros: a stop takes a macro's solos back; a length ends an open one with them; Stack brings in a stem a solo silenced", {
			var x = ~surf.value, ce = x[0], ok, r, solo = (length: 4, open: true, end: "return", steps: [(at: 0, solo: "1:1")]);
			~ticks.(ce, 0, 3); ce.macroStart("t-solo", nil, nil, true, (length: 8, steps: [(at: 0, solo: "1:1")]));
			~ticks.(ce, 4, 20); ok = ce.macroMixed(\solo, '1:1');
			ce.macroStop("t-solo"); ok = ok and: { ce.macroMixed(\solo, '1:1').not };
			r = ce.macroStart("t-open", nil, nil, true, solo); ok = ok and: { r.endK.isNil }; ce.macroStop("t-open");
			~ticks.(ce, 21, 30); r = ce.macroStart("t-open", 2, nil, true, solo);
			~ticks.(ce, 31, r.endK - 2); ok = ok and: { ce.macroMixed(\solo, '1:1') };
			~ticks.(ce, r.endK - 1, r.endK); ok = ok and: { ce.macroMixed(\solo, '1:1').not } and: { ce.macroRuns.isEmpty };
			ce.solo('1:1'); ce.macroEnterLeave(true);
			ok and: { ce.macroMixed(\solo, '1:4') } });
		check.("macros: HatsOn's knob 2 is its cue; Peel drops or fades the touched stems in order; Hush and Fade- act on the touched stems", {
			var x = ~surf.value, ce = x[0], ok, r, levels = { ce.setCC(5, 0.5, { }); ce.setCC(8, 0.6, { }) };
			ok = ce.macroCueable("hats-only") and: { ce.macroCueable("hush").not } and: { ce.macroFadeable("strip-down") }
				and: { ce.macroKnob2Text("hats-only") == "cue own" } and: { ce.macroLengthText("hats-only") == "open" };
			ce.macroConfigOf("hats-only")[\cuePos] = 1;
			ok = ok and: { ce.macroConfigCue("hats-only") == 8 } and: { ce.macroConfigOpts("hats-only")[\cue] == 8 };
			~ticks.(ce, 0, 3); r = ce.macroStart("hats-only", nil, nil, true, nil, nil, nil, (cue: 8));
			ok = ok and: { r.startK == 128 }; ce.macroStop("hats-only");
			levels.value;
			ce.macroCallTouch("strip-down", '1:4', 0, true); ce.macroCallTouch("strip-down", '1:1', 0, false);
			r = ce.macroStart("strip-down", 4, nil, true);
			ok = ok and: { r.callGroups == [['1:4', '1:1']] };
			~ticks.(ce, 4, 20); ok = ok and: { ce.macroMixed(\mute, '1:4') } and: { ce.macroMixed(\mute, '1:1').not };
			~ticks.(ce, 21, 60); ok = ok and: { ce.macroMixed(\mute, '1:1') };
			ce.macroResetAll(nil, { }); levels.value; ~ticks.(ce, 61, 63);
			r = ce.macroStart("strip-down", 4, nil, true, nil, nil, nil, (fade: true));
			~ticks.(ce, 64, r.startK + 24); ok = ok and: { ce.val(8) < 0.6 } and: { ce.macroMixed(\mute, '1:4').not };
			~ticks.(ce, r.startK + 25, r.endK + 2);
			ok = ok and: { ce.macroMixed(\mute, '1:4') } and: { ce.macroMixed(\mute, '1:1') } and: { (ce.val(8) - 0.6).abs < 0.01 };
			ce.macroResetAll(nil, { }); levels.value; ce.macroCallTouch("hush", '1:4', 0, true); ~ticks.(ce, 200, 203);
			r = ce.macroStart("hush", nil, nil, true); ~ticks.(ce, 204, r.startK + 20);
			ok = ok and: { ce.val(8) < 0.5 } and: { ce.val(5) == 0.5 };
			ce.macroStop("hush"); ce.macroCallTouch("fade-out", '1:4', 0, true); ~ticks.(ce, r.startK + 21, 400);
			ce.setCC(8, 0.6, { }); r = ce.macroStart("fade-out", 2, nil, true); ~ticks.(ce, 401, r.endK + 2);
			ok and: { ce.macroMixed(\mute, '1:4') } and: { ce.macroMixed(\mute, '1:1').not } and: { (ce.val(8) - 0.6).abs < 0.01 }
				and: { ce.val(5) == 0.5 } });
		check.("macros: an open length repeats the every steps until pressed again; every overrides the file's; a hold lets go at the end", {
			var x = ~surf.value, ce = x[0], ok, r, cc = ce.slotCCs('1:4')[\b2], col = x[1].columns['1:4'];
			ok = ce.macroOpenable("reg-pat") and: { ce.macroOpenable("spin").not } and: { ce.macroOpenable("shuffle") }
				and: { ce.macroEveryable("reg-pat") } and: { ce.macroEveryable("pump").not }
				and: { ce.macroConfigText("reg-pat") == "own every own" } and: { ce.macroLengthsOf("reg-pat").last == \open };
			~ticks.(ce, 0, 3); r = ce.macroStart("reg-pat", "open", nil, false, nil, 1);
			ok = ok and: { r.endK.isNil };
			~ticks.(ce, 4, r.startK + (16 * 20));
			ok = ok and: { ce.macroRunning("reg-pat").notNil } and: { r.todo.every { |t| t[0] > (r.startK + (16 * 19)) } };
			ce.macroPress("reg-pat"); ok = ok and: { ce.macroRunning("reg-pat").isNil };
			col[\addonMode] = \hold; r = (held: List[]);
			ce.macroHold(r, '1:4', \b2, { }); ok = ok and: { ce.val(cc) == 1 };
			ce.macroUnhold(r, { }); ok and: { ce.val(cc) == 0 } and: { r.held.isEmpty } });
		check.("macros: Call's groups set by touching knobs take turns; knob 2 sets the turn; a stop brings every stem back", {
			var x = ~surf.value, ce = x[0], ok, r;
			ok = ce.macroIsCall("call-answer") and: { ce.macroEveryable("call-answer") } and: { ce.macroOpenable("call-answer") }
				and: { ce.macroConfigText("call-answer") == "own turn own" };
			ce.macroCallTouch("call-answer", '1:4', 2, true); ce.macroCallTouch("call-answer", '1:1', 0, false);
			ce.macroCallTouch("call-answer", '1:4', 1, false);
			ok = ok and: { ce.macroConfigOf("call-answer")[\groups].asArray.collect(_.asArray) == [['1:1'], ['1:4'], []] };
			~ticks.(ce, 0, 3); r = ce.macroStart("call-answer", 4, nil, false, nil, 1);
			ok = ok and: { r.callSet } and: { r.callGroups == [['1:1'], ['1:4']] };
			~ticks.(ce, 4, r.startK + 8);
			ok = ok and: { ce.macroMixed(\mute, '1:4') } and: { ce.macroMixed(\mute, '1:1').not };
			~ticks.(ce, r.startK + 9, r.startK + 24);
			ok = ok and: { ce.macroMixed(\mute, '1:1') } and: { ce.macroMixed(\mute, '1:4').not };
			ce.macroPress("call-answer");
			ok and: { ce.macroMixed(\mute, '1:1').not } and: { ce.macroMixed(\mute, '1:4').not } and: { ce.macroRuns.isEmpty } });
		check.("macros: kick-out mutes the kick at the next bar and brings it back at its end; the macro ends", {
			var x = ~surf.value, ce = x[0], r, ok;
			~ticks.(ce, 0, 5); r = ce.macroStart("kick-out");
			ok = (r.startK == 16) and: { ce.mixState('1:1')[\pendMute] };
			ce.mixApply(x[1]); ok = ok and: { ce.mixState('1:1')[\muted] };
			~ticks.(ce, 6, 78); ok = ok and: { ce.mixState('1:1')[\pendMute].not };
			~ticks.(ce, 79, 79); ok = ok and: { ce.mixState('1:1')[\pendMute] };
			~ticks.(ce, 80, 81);
			ok and: { ce.macroRuns.isEmpty } });
		check.("macros: a macro on the phrase mutes at the phrase's bar line, not at the next bar", {
			var x = ~surf.value, ce = x[0], r, ok;
			~ticks.(ce, 0, 5); r = ce.macroStart("kick-cut");
			ok = (r.startK == 64) and: { ce.mixState('1:1')[\pendMute].not };
			~ticks.(ce, 6, 62); ok = ok and: { ce.mixState('1:1')[\pendMute].not };
			~ticks.(ce, 63, 63);
			ok and: { ce.mixState('1:1')[\pendMute] } });
		check.("macros: filter-dive takes every Brightness down and returns each to where it was", {
			var x = ~surf.value, ce = x[0], ok;
			ce.setCC(13, 0.6, { }); ce.setCC(16, 0.4, { });
			~ticks.(ce, 0, 3); ce.macroStart("filter-dive");
			~ticks.(ce, 4, 47); ok = (ce.val(13) < 0.2) and: { ce.val(16) < 0.2 };
			~ticks.(ce, 48, 100);
			ok and: { (ce.val(13) - 0.6).abs < 0.01 } and: { (ce.val(16) - 0.4).abs < 0.01 } and: { ce.bindings.isEmpty } });
		check.("macros: half the length ends sooner, half the intensity moves half as far", {
			var x = ~surf.value, ce = x[0], r;
			ce.setCC(13, 0.6, { });
			~ticks.(ce, 0, 3); r = ce.macroStart("filter-dive", 1, 0.5);
			~ticks.(ce, 4, 31);
			(r.endK == 32) and: { (ce.val(13) - 0.3).abs < 0.02 } });
		check.("macros: Build snaps back in the 16th it ends (the one), not after it, with its crash; Tension rises by 0.4", {
			var x = ~surf.value, ce = x[0], r, ok, tcc = x[1][\global][\tension], tension, hits;
			var hitsIn = { |from, to| (from..to).collect { |k| ce.bindTick(k) }.flatten.collect { |e| e[\msg] }
				.select { |m| m[1] == \ce_hit } };
			ce.setCC(13, 0.4, { }); tension = ce.val(tcc);
			~ticks.(ce, 0, 3); r = ce.macroStart("build-up");
			ok = (ce.val(13) <= 0.4) and: { hitsIn.(4, r.endK - 1).isEmpty } and: { ce.val(13) > 0.6 }
				and: { (ce.val(tcc) - (tension + 0.4).min(1)).abs < 0.05 };
			hits = hitsIn.(r.endK, r.endK);
			ok and: { (ce.val(13) - 0.4).abs < 0.01 } and: { (ce.val(tcc) - tension).abs < 0.01 }
				and: { hits.size == 1 } and: { hits[0][hits[0].indexOf(\buf) + 1].notNil } });
		check.("macros: Riser's phases: a stem picked long rises over the whole length, one picked short only in the last quarter; both land on the one", {
			var x = ~surf.value, ce = x[0], r, ok;
			ok = ce.macroGroupable("riser") and: { ce.macroIsCall("riser").not } and: { ce.macroConfigIntensity("riser") == 0.5 };
			ce.setCC(5, 0.5, { }); ce.setCC(8, 0.5, { });
			ce.macroCallTouch("riser", '1:1', 0, true); ce.macroCallTouch("riser", '1:4', 2, false);
			~ticks.(ce, 0, 3); r = ce.macroStart("riser");
			ok = ok and: { r.intensity == 0.5 } and: { r.callSet } and: { r.callGroups.collect(_.asArray) == [['1:1'], [], ['1:4']] };
			~ticks.(ce, 4, r.startK + 64);
			ok = ok and: { ce.val(5) > 0.505 } and: { ce.val(8) == 0.5 };
			~ticks.(ce, r.startK + 65, r.endK - 1);
			ok = ok and: { (ce.val(5) - 0.75).abs < 0.03 } and: { (ce.val(8) - 0.75).abs < 0.03 };
			~ticks.(ce, r.endK, r.endK);
			ok and: { ce.val(5) == 0.5 } and: { ce.val(8) == 0.5 } });
		check.("macros: an open macro runs until pressed again; then its LFOs end and the base is back", {
			var x = ~surf.value, ce = x[0], ok;
			ce.setCC(13, 0.5, { });
			~ticks.(ce, 0, 3); ce.macroPress("wander"); ~ticks.(ce, 4, 300);
			ok = (ce.bindRunning.size == 4) and: { ce.macroRuns.size == 1 };
			ce.macroPress("wander"); ~ticks.(ce, 301, 302);
			ok and: { ce.bindings.isEmpty } and: { ce.val(13) == 0.5 } and: { ce.macroRuns.isEmpty } });
		check.("macros: drop sets Break for the next bar and takes it off a bar later", {
			var x = ~surf.value, ce = x[0], t = x[1], ok;
			~ticks.(ce, 0, 3); ce.macroStart("drop");
			ok = t.breakL.pending == 1;
			~ticks.(ce, 4, 31);
			ok and: { t.breakL.pending == 0 } });
		check.("macros: act macro starts one (echoed for takes), act unmacro stops it; a macro's mutes are not echoed", {
			var x = ~surf.value, ce = x[0], echo = List[];
			ce.uiOn = true; ce.uiAddr = (sendMsg: { |self ...m| echo.add(m) });
			ce.act(\macro, ["{\"name\":\"kick-out\",\"length\":4,\"intensity\":0.5}"]);
			ce.act(\unmacro, ["kick-out"]);
			echo.any { |m| m[0] == '/ce/act' and: { m[1] == 'macro' } } and: { echo.any { |m| m[1] == 'unmacro' } }
				and: { echo.any { |m| m[1] == 'mute' }.not } and: { ce.macroRuns.isEmpty } });
		check.("macro banks: Page ▲ opens bank 1, a button fires its macro (flash, then its colour travels), again stops it; Page ▼ back", {
			var x = ~surf.value, ce = x[0], sent = x[2], s = ce.lcDaw[1].surf, ok, leds, name = ce.macroBanks[0][2];
			var intent = ce.macroIntentOf(ce.macros[name]);
			~press.(ce, 106); ok = s.layer == 1;
			sent.clear; ~press.(ce, 39);
			ok = ok and: { ce.macroRunning(name).notNil } and: { sent.includesEqual([\cc, 1, 39, intent[\palette]]) };
			sent.clear; ~ticks.(ce, 0, 40);
			leds = sent.select { |m| m[0] == \sx and: { m[1] == 1 } and: { m[3] == 39 } }.collect { |m| m.drop(4) };
			ok = ok and: { leds.first == intent[\from] } and: { leds.asSet.size > 2 };
			~press.(ce, 39); ok = ok and: { ce.macroRuns.isEmpty };
			~press.(ce, 107);
			ok and: { s.layer == 0 } and: { ~press.(ce, 37); ce.macroRuns.isEmpty } });
		check.("macro banks: Track switches the mode, and Mode 2 shows bank 2; a bottom button fires; Shift + button 2 still edits", {
			var x = ~surf.value, ce = x[0], s = ce.lcDaw[1].surf;
			~press.(ce, 106); ~press.(ce, 102);
			(ce.lcDaw[1].mode == 2) and: { ~press.(ce, 49); ce.macroRunning(ce.macroBanks[1][12]).notNil }
				and: { ~press.(ce, 103); ~press.(ce, 49); ce.macroRunning(ce.macroBanks[0][12]).notNil }
				and: { ~shift.(ce, 45); s.context == \edit } });
		check.("macro banks: hold a bank button and turn column 8 knobs 1 / 2 to configure that macro; holding never starts it", {
			var x = ~surf.value, ce = x[0], s = ce.lcDaw[1].surf, ok, fog = ce.baseOf(20), run;
			var name = ce.macroBanks[2][1], other = ce.macroBanks[2][2], lines = { ce.surfBankLines(ce.lcDaw[1]) };
			~press.(ce, 106); ~press.(ce, 106); ce.menuSense = 1;
			ce.midiCC(0, 20, 1, 15); ce.midiCC(127, 20, 1, 15);
			ok = ce.macroConfigLength(name).isNil;
			fog = ce.baseOf(20);
			ce.midiCC(127, 38, 1, 0);
			ok = ok and: { s.holding.notNil } and: { ce.macroRuns.isEmpty };
			ce.midiCC(0, 20, 1, 15); ce.midiCC(127, 20, 1, 15); ce.midiCC(127, 28, 1, 15); ce.midiCC(64, 28, 1, 15);
			ok = ok and: { lines.value[2] == "32 bars 50%" } and: { ce.baseOf(20) == fog };
			ce.midiCC(0, 38, 1, 0);
			ok = ok and: { s.holding.isNil } and: { ce.macroRuns.isEmpty } and: { ce.macroConfigLength(name) == 32 }
				and: { ce.macroConfigLength(other).isNil } and: { ce.macroConfigIntensity(other) == 1 }
				and: { lines.value[2] == "32 bars 50%" };
			~ticks.(ce, 0, 3); ~press.(ce, 38); run = ce.macroRunning(name);
			ok = ok and: { run.notNil } and: { run.length == 32 } and: { (run.intensity - 0.504).abs < 0.01 };
			~press.(ce, 39); ok = ok and: { ce.macroRunning(other).notNil } and: { ce.macroRunning(other).length != 32 };
			~ticks.(ce, 4, 16); ok = ok and: { ce.macroBarText(run) == "1/32" };
			~ticks.(ce, 17, 48); ok = ok and: { ce.macroBarText(run) == "3/32" };
			s.shown = name;
			ok and: { lines.value[1] == (ce.macros[name][\name] ++ " 3/32") } });
		check.("macro banks: hold Swap (button 16) and turn a column's knobs for its stem menu; release swaps at the next bar", {
			var x = ~surf.value, ce = x[0], track = x[1], s = ce.lcDaw[1].surf, was = track.slots['1:1'], ok, ref;
			~press.(ce, 106);
			ok = ce.surfBankName(ce.lcDaw[1], 15) == ce.macroSwapName;
			ce.midiCC(127, 52, 1, 0);
			ok = ok and: { s.holding[\swap] } and: { s.context == \play } and: { ce.macroRuns.isEmpty };
			ce.midiCC(64, 29, 1, 15);
			ok = ok and: { s.context == \browse } and: { s.armed == '1:1' } and: { s.layer == 1 };
			ce.midiCC(127, 29, 1, 15);
			ref = ce.menuChoice(s.menu);
			ok = ok and: { ref.notNil } and: { ref != was } and: { ce.val(29) == 0 } and: { track.pending['1:1'].isNil };
			ce.menuGo(s.menu, s.menu.cands.detect { |e| e.ref == ref });
			ce.midiCC(0, 52, 1, 0);
			ok = ok and: { s.holding.isNil } and: { s.context == \play } and: { s.layer == 1 } and: { track.pending['1:1'].notNil }
				and: { ce.macroRuns.isEmpty };
			track.slotStep('1:1', 16);
			ok = ok and: { track.slots['1:1'] == ref } and: { track.undo['1:1'] == was };
			ce.midiCC(127, 52, 1, 0); ce.midiCC(0, 52, 1, 0);
			ok = ok and: { s.context == \play } and: { track.pending['1:1'].isNil } and: { ce.macroRuns.isEmpty };
			ce.midiCC(127, 52, 1, 0); ce.midiCC(64, 29, 1, 15); ce.midiCC(127, 29, 1, 15); ~press.(ce, 44); ce.midiCC(0, 52, 1, 0);
			ok and: { s.context == \play } and: { track.pending['1:1'].isNil } });
		check.("macro banks: hold LFO (FX & LFO M1, button 1): column 8's knobs set Rate / Depth / Shape, a stem's knob latches an LFO of that setting and stays put; holding starts no macro", {
			var x = ~surf.value, ce = x[0], s = ce.lcDaw[1].surf, ok, fog = ce.baseOf(20), k1 = ce.baseOf(13), first, live;
			var active = { ce.bindings.select { |b| b.state != \done } };
			4.do { ~press.(ce, 106) }; ce.menuSense = 1;
			ok = ce.surfBankName(ce.lcDaw[1], 0) == ce.macroLfoName;
			ce.midiCC(127, 37, 1, 0);
			ok = ok and: { s.holding[\lfo] } and: { ce.macroRuns.isEmpty } and: { ce.surfBankLines(ce.lcDaw[1])[1] == "LFO sine 4 bars 20%" };
			ce.midiCC(0, 20, 1, 15); ce.midiCC(0, 28, 1, 15); ce.midiCC(0, 36, 1, 15);
			ce.midiCC(127, 20, 1, 15); ce.midiCC(127, 28, 1, 15); ce.midiCC(64, 36, 1, 15);
			ok = ok and: { ce.lfoText == "steps 32 bars 50%" } and: { ce.baseOf(20) == fog } and: { ce.bindings.isEmpty };
			ce.midiCC(5, 13, 1, 15);
			first = active.value.first;
			ok = ok and: { active.value.size == 1 } and: { first.target.text == "1:1 k1" } and: { first.src == \steps } and: { first.mode == \add }
				and: { first.depth == 0.5 } and: { first.rate == 32 } and: { ce.baseOf(13) == k1 };
			ce.midiCC(127, 36, 1, 15);
			ce.midiCC(70, 13, 1, 15);
			live = active.value;
			ok = ok and: { ce.lfoShape == \gate } and: { first.src == \steps } and: { first.state == \done } and: { live.size == 1 }
				and: { live.first.src == \gate } and: { live.first.target.text == "1:1 k1" };
			ce.midiCC(90, 13, 1, 15);
			ok = ok and: { active.value.size == 1 } and: { active.value.first === live.first };
			ce.midiCC(0, 37, 1, 0);
			ok = ok and: { s.holding.isNil } and: { ce.macroRuns.isEmpty } and: { ce.baseOf(13) == k1 };
			ce.midiCC(120, 13, 1, 15);
			ok and: { ce.baseOf(13) > k1 } and: { active.value.size == 1 } });
		check.("FX & LFO page: LFO, then a button per control of the mode's stems, common ones on the same button in both modes; held, each stem shows it on one knob and the rest go dark; a turn brings it forward, a swap puts it home", {
			var x = ~surf.value, ce = x[0], sent = x[2], st = ce.lcDaw[1], s = st.surf, ok, punch = ce.baseOf(29);
			var rgb = { |k| sent.select { |m| m[0] == \sx and: { m[1] == 1 } and: { m[3] == k } }.last !? { |m| m.drop(4) } };
			var btn = { |name| var i = ce.surfKnobsBank(1).indexOfEqual(name); if(i < 8) { 37 + i } { 45 + i - 8 } };
			4.do { ~press.(ce, 106) };
			ok = (ce.surfPageName(st) == "FX & LFO M1") and: { ce.surfBankName(st, 0) == ce.macroLfoName } and: { ce.knobNames(1) == ["Brightness", "Space", "Punch", "Length", "Low cut", "Pan", "Echo"] }
				and: { ce.surfBankName(st, 1) == "Brightness" } and: { ce.surfBankName(st, 15) == ce.macroSwapName }
				and: { [nil, "Echo"].includesEqual(ce.surfKnobsBank(2)[ce.surfKnobsBank(1).indexOfEqual("Echo")]) };
			sent.clear; ce.midiCC(127, btn.("Echo"), 1, 0);
			ok = ok and: { ce.surfKnobInfo(st, 29)[\id] == "1:1 p2 k3" } and: { ce.surfKnobInfo(st, 32)[\id] == "1:4 p2 k3" }
				and: { ce.surfKnobInfo(st, 13)[\dark] == true } and: { rgb.(13) == [0, 0, 0] } and: { ce.macroRuns.isEmpty };
			ce.midiCC(64, 29, 1, 15);
			ok = ok and: { ce.knobPlaces('1:1')[2] == \p2k3 } and: { ce.knobPlaces('1:1')[5] == \k3 } and: { ce.pageVal["1:1 p2 k3"] > 0 }
				and: { ce.baseOf(29) == punch } and: { ce.knobPlaces('1:4')[2] == \k3 };
			ce.midiCC(0, btn.("Echo"), 1, 0);
			ok = ok and: { s.holding.isNil } and: { ce.macroRuns.isEmpty } and: { ce.surfKnobInfo(st, 29)[\label] == "Echo" }
				and: { ce.surfKnobInfo(st, 32).isNil } and: { ce.surfKnobTarget(st, 29) == "1:1 p2 k3" };
			ce.midiCC(120, 29, 1, 15);
			ok = ok and: { ce.pageVal["1:1 p2 k3"] > 0.5 } and: { ce.baseOf(29) == punch };
			ce.midiCC(127, btn.("Punch"), 1, 0);
			ok = ok and: { ce.surfKnobInfo(st, 29)[\label] == "Punch" } and: { ce.surfKnobInfo(st, 32)[\dark] == true };
			ce.midiCC(0, btn.("Punch"), 1, 0);
			ok = ok and: { ce.knobPlaces('1:1')[2] == \p2k3 };
			ce.midiCC(127, btn.("Space"), 1, 0); ce.midiCC(10, 13, 1, 15); ce.midiCC(90, 13, 1, 15); ce.midiCC(0, btn.("Space"), 1, 0);
			ok = ok and: { ce.knobPlaces('1:1')[0] == \k1 } and: { ce.knobPlaces('1:1')[1] == \k2 };
			ce.surfSwapped('1:1');
			ok and: { ce.knobPlaces('1:1')[2] == \k3 } and: { ce.surfKnobInfo(st, 29).isNil } });
		check.("macro banks: the web view's banks carry Swap, each macro's configuration, a running macro's bar, and the FX & LFO page", {
			var x = ~surf.value, ce = x[0], name = ce.macroBanks[2][1], sent = List[], bank, e, ok;
			ce.uiOn = true; ce.uiSend = { |self ... msg| if(msg[0] == '/ce/macros') { sent.add(msg[1]) } };
			ce.macroConfigOf(name)[\lengthPos] = 1; ce.macroConfigOf(name)[\intensity] = 0.5;
			ce.macroUi; bank = sent.last.parseJSON["banks"][2]; e = bank[1];
			ok = (bank[15]["swap"].asString == "true") and: { bank[15]["label"] == "Swap" } and: { e["length"].asFloat == 32 }
				and: { sent.last.parseJSON["banks"][6][0]["lfo"].asString == "true" }
				and: { sent.last.parseJSON["banks"][6][1]["knob"].asString == "true" }
				and: { sent.last.parseJSON["pages"][3] == "FX & LFO" }
				and: { (e["intensity"].asFloat - 0.5).abs < 0.01 } and: { e["bar"].asString == "" } and: { bank[2]["length"].asFloat == 0 };
			~ticks.(ce, 0, 3); ce.macroPress(name, ce.macroConfigLength(name), ce.macroConfigIntensity(name)); ~ticks.(ce, 4, 16);
			ce.macroUi; e = sent.last.parseJSON["banks"][2][1];
			ok and: { e["bar"] == "1/32" } and: { e["state"] == "run" } });
		check.("macros: a Set macro glides over its configured length, to the faders' values scaled by its intensity", {
			var x = ~surf.value, ce = x[0], run, cc, base, target, bind, ok;
			~ticks.(ce, 0, 3);
			run = ce.macroArm("kick-set", true, 16, 0.5);
			cc = run.faders[0][1]; base = ce.baseOf(cc); target = if(base > 0.5) { 0 } { 1 };
			ok = (run.glide == 16) and: { run.intensity == 0.5 };
			run.target[cc] = target;
			run = ce.macroConfirm(run, true);
			bind = run.def[\steps][0][\bind];
			ok and: { bind[\over] == 16 } and: { (bind[\to] - (base + ((target - base) * 0.5))).abs < 0.001 } });
		// --- rules (rules.scd): the event bus ---
		check.("rules: a rule runs once per bar, a loop is cut, `from` filters, every runs every n bars, a bad rule is refused", {
			var x = ~surf.value, ce = x[0], log = List[], a, b, ok;
			a = ce.ruleAdd((on: 'drop', act: { |e| log.add(\a); ce.ruleEmit('swap', "1:1") }));
			b = ce.ruleAdd((on: 'swap', act: { |e| log.add(\b); ce.ruleEmit('drop', 'break') }));
			ce.bindK = 20;
			ce.ruleEmit('drop', 'break');
			ok = (log.asArray == [\a, \b]) and: { ce.ruleEmit('drop', 'break') == 0 } and: { log.size == 2 };
			ce.bindK = 36; ce.ruleEmit('drop', 'break');
			ok = ok and: { log.asArray == [\a, \b, \a, \b] } and: { a.fired == 2 } and: { b.fired == 2 };
			ce.ruleReset; log.clear;
			ce.ruleAdd((on: 'mute', from: "1:4", act: { |e| log.add(e[\source]) }));
			ce.ruleAdd((on: 'mute', act: { |e| log.add(\any) }));
			ce.bindK = 52; ce.ruleEmit('mute', '1:1'); ce.ruleEmit('mute', '1:4');
			ok = ok and: { log.asArray == [\any, "1:4"] };
			ce.ruleReset; log.clear; ce.bindReset;
			ce.ruleAdd((on: 'every', every: 4, act: { |e| log.add(e.bar) }));
			~ticks.(ce, 0, 140);
			ok = ok and: { log.asArray == [0, 4, 8] };
			ok and: { ce.ruleAdd((on: 'nope', act: { })).isString } and: { ce.ruleAdd((on: 'every', act: { })).isString }
				and: { ce.ruleAdd((on: 'drop')).isString } and: { ce.ruleAdd((on: 'drop', act: { })).isString.not } });
		check.("rules: events land at their bar line (macro start / end, mute, solo, swap, drop, pattern); a press taken back emits none", {
			var x = ~surf.value, ce = x[0], track = x[1], got = List[], ok, menu, other, col = track.columns['1:4'], was = track.slots['1:1'];
			var seen = { |on, source| got.any { |g| g == [on, source] } };
			ce.ruleEvents.reject { |e| e == 'every' }.do { |ev| ce.ruleAdd((on: ev, act: { |e| got.add([e.on, e[\source]]) })) };
			~ticks.(ce, 0, 3); ce.macroStart("filter-dive"); ~ticks.(ce, 4, 20);
			ok = seen.('macro-start', "filter-dive") and: { seen.('macro-end', "filter-dive").not };
			ce.macroStop("filter-dive");
			ok = ok and: { seen.('macro-end', "filter-dive") };
			ce.mute('1:4'); ce.mute('1:4'); track.slotStep('1:4', 32);
			ok = ok and: { got.any { |g| g[0] == 'mute' }.not };
			ce.mute('1:1'); track.slotStep('1:1', 48);
			ok = ok and: { seen.('mute', "1:1") };
			ce.solo('1:4'); track.slotStep('1:4', 64);
			ok = ok and: { seen.('solo', "1:4") };
			menu = ce.menuOpen('1:1', 1);
			other = menu.cands.detect { |e| e.ref != was and: { ce.menuFits(menu, e.ref) } }.ref;
			ce.menuSwap('1:1', other); ce.bindK = 80; track.slotStep('1:1', 80);
			ok = ok and: { seen.('swap', "1:1") } and: { track.slots['1:1'] == other };
			track.breakL.pending = 1; ce.tickLatches(10);
			ok = ok and: { seen.('drop', "break").not };
			track.breakL.pending = 0; ce.tickLatches(11);
			ok = ok and: { seen.('drop', "break") };
			if(col[\pats].size > 1) { col[\patLatch].pending = 1; ce.tickLatches(12); ok = ok and: { seen.('pattern', "1:4") } };
			ok });
		check.("macro banks: banks.json gives every genre the six banks of the three pages; an unnamed genre too", {
			var ce = loadCe.value, banks = { |genre| ce.track = (genre: genre); ce.macroLoad; ce.macroBanks };
			var house = banks.("house"), groove = banks.("groove-techno");
			(house.size == 6) and: { house == groove } and: { banks.("techno") == groove }
				and: { ce.macroPageNames == ["Ride", "Build & drop", "Break & return"] }
				and: { banks.("polka") == banks.("default") } and: { banks.(nil) == banks.("default") } });
		check.("macros: every macro of the banks plays on 009-house-2 without an error; open ones keep running", {
			var ce = loadCe.value, track = ce.loadTrack(root +/+ "sc/tracks/009-house-2/009-house-2.track");
			ce.prepare(ScoreStreamPlayer.new, track); ce.patterns; ce.server = (sendMsg: { }, latency: 0);
			ce.macros.keys.asArray.sort.every { |name| var open = ce.macros[name][\open].asString == "true";
				ce.macroReset; ce.bindReset; (0..3).do { |k| ce.bindTick(k) };
				ce.macroStart(name).isString.not and: { (4..400).do { |k| ce.bindTick(k); ce.tickLatches(k div: 16) };
					(ce.macroRuns.size == open.binaryValue) } } });
		check.("macros: a macro plays in an offline render", {
			var ce = loadCe.value, track = ce.loadTrack(demo), msgs, score, bus;
			msgs = ce.prepare(ScoreStreamPlayer.new, track);
			ce.macroStart("filter-dive");
			score = ce.makeScore(ce.patterns.asStream, 8, track.bpm / 60, msgs);
			bus = ce.ccIndex(13);
			score.score.collect { |e| e.drop(1).select { |m| m[0] == \c_set and: { m[1] == bus } } }.flatten(1).size > 10 });
		// the 009 pilot: 14 stems, 13 of them column code (sc/stems/*/*.scd), the frame's harmony
		{
			var house = root +/+ "sc/tracks/009-house/009-house.track";
			check.("009 stem track: 14 stems load, every column makes notes", {
				var ce = loadCe.value, track = ce.loadTrack(house);
				ce.prepare(ScoreStreamPlayer.new, track); ce.patterns;
				faders.(ce);
				(track.columns.size == 14) and: {
					track.columns.every { |col| (0..127).any { |k| col.stepNotes(k).reject { |n| n[\msg].notNil }.notEmpty } } } });
			// stem format 2: the 009 drums, sub, bass and harmony are JSON (kits, layers, amounts, lengths, held chords)
			{
				var ce = loadCe.value, track = ce.loadTrack(house), at = { |slot, k| track.columns[slot].stepNotes(k) };
				var bufs = { |notes| notes.collect { |n| ce.sampleBuffers.findKeyForValue(n[\buf]) } };
				ce.prepare(ScoreStreamPlayer.new, track); ce.patterns;
				faders.(ce);
				check.("stem format 2: a kit's notes pick its files, played to their end", {
					var n = at.('1:5', 4);
					(bufs.(n) == ["tr909/cp-00.wav"]) and: { n[0][\hold] == -1 } });
				check.("stem format 2: Complexity layers come in from a knob value", {
					var off, on, more;
					ce.cc[33] = 0; off = [at.('1:5', 8), at.('1:5', 6)];
					ce.cc[33] = 0.25; on = [at.('1:5', 8), at.('1:5', 6)];
					ce.cc[33] = 0.75; more = [at.('1:5', 8), at.('1:5', 6)];
					ce.cc[33] = 0;
					(off.flatten(1).isEmpty) and: { on[0].size == 1 } and: { on[1].isEmpty } and: { more[1].size == 1 } });
				check.("stem format 2: a cross-fade knob trades one layer for another", {
					var hats, shaker;
					ce.cc[34] = 0; hats = bufs.(at.('1:6', 2));
					ce.cc[34] = 1; shaker = bufs.(at.('1:6', 2));
					ce.cc[34] = 0;
					(hats == ["tr909/oh-00.wav"]) and: { shaker == ["tr727/sh-00.wav"] } });
				check.("stem format 2: a length knob relative to the note (sub Length)", {
					var long, short;
					ce.cc[31] = 0; long = at.('1:3', 1).collect(_[\hold]);
					ce.cc[31] = 1; short = at.('1:3', 1).collect(_[\hold]);
					ce.cc[31] = 0;
					(long == [3, 3]) and: { short.every { |h| (h - 1.05).abs < 1e-9 } } });
				check.("stem format 2: held chords struck on a change, layers on a live mix", {
					var n = at.('2:1', 0);
					(n.size == 24) and: { at.('2:1', 1).isEmpty } and: { n.every { |x| x[\mix].asString[0] == $c } }
						and: { n.collect(_[\midi]).asSet.includes(52) } });
				check.("stem format 2: a chance layer (conga ghosts) plays from Complexity on", {
					var count = { (0..63).collect { |k| at.('1:7', k).size }.sum }, none, some;
					ce.cc[35] = 0; none = count.value; ce.cc[35] = 1; some = count.value; ce.cc[35] = 0;
					some > none });
			}.value;
			check.("009 stem track: Chords on the chords column steps the frame's progressions", {
				var log = play.(house, 12, [[1.5, 85], [1.7, 44]]), track = ~lastCe.track;
				(track.prog.now == 1) and: { track.chordAt(8).name == "Am7" } and: { track.chordAt(0).name == "Am9" } });
			// keys (2:2) makes its own button-2 press and knob hooks; vibraphone wants the same strip
			check.("009 swap: the outgoing stem's own hooks and latches leave with it", {
				var vib = "vibraphone/vibraphone-brightness-space-complexity-pattern-echo-throw.stem", keys, before, ce, log;
				log = play.(house, 4, [[0.5, { var c = ~lastCe; keys = c.track.columns['2:2'];
					before = [(c.pressFns[94] ? []).size, c.ccHooks[62].size, c.latches.includes(keys[\patLatch])] }],
					[1.5, { ~lastCe.swapSlot('2:2', vib, { |m, done| done.value }) }]]);
				ce = ~lastCe;
				(before == [1, 2, true]) and: { (ce.pressFns[94] ? []).isEmpty } and: { ce.ccHooks[62].size == 1 }
					and: { ce.latches.includes(keys[\patLatch]).not } and: { ce.track.slots['2:2'] == vib }
					and: { of.(log, \s2_2, 8, 16).notEmpty } });
			check.("009 swap: a stem that needs another strip is refused live; a load takes it in place of the file's", {
				var ce = loadCe.value, track = ce.loadTrack(house, "{ \"1:4\": \"%\" }".format(bassRef));
				ce.prepare(ScoreStreamPlayer.new, track);
				(track.slots['1:4'] == bassRef) and: { ce.swapProblem('1:4', ce.loadTrack(house).slots['1:4']).notNil }
					and: { ce.swapProblem('1:1', "kick909/kick909-brightness-space-punch-pattern-drop-out.stem").isNil } });
			check.("stem track lkKeys: keys play a pitched JSON column at the key's note, a knob picks the column", {
				var ce, track, slots, notes;
				play.(house, 1);
				ce = ~lastCe; track = ce.track;
				slots = ce.stemSlots.select { |s| var c = track.columns[s];
					c.notNil and: { c[\colCode].isNil } and: { c[\pitch] != \none } and: { c[\kit].isNil } };
				track.lkKeys = (slots: slots.keep(2), start: slots[0], cc: 21);
				track.lkKeysSlot = slots[0];
				notes = ce.lkColumnNotes(64, 0.8);
				ce.setLkCC(21, 1, {});
				(slots.size >= 2) and: { notes.notEmpty } and: { notes.every { |n| n[\midi] == 64 } }
					and: { track.lkKeysSlot == slots[1] } });
		}.value;
	}.value;
	};

	// --- every live track (or only the tracks named on the command line) ---
	tracks = if(only.notEmpty) { only } {
		((root +/+ "sc/tracks/*/*.scd").pathMatch ++ (root +/+ "sc/tracks/*/*.track").pathMatch).sort
			.select { |f| f.basename.splitext[0] == f.dirname.basename and: { ["090", "091"].indexOfEqual(f.basename.keep(3)).isNil } } };
	if(only.isEmpty) { check.("SC live tracks found", { tracks.size >= 4 }) };
	tracks.do { |file|
		var name = file.basename.splitext[0], log, pressed;
		// every live track, a stem track (.track) included (its @ctl lines come from its stems: track.tagLines)
		check.("% loads and plays notes with the faders up".format(name), {
			log = play.(file, 4); log.size > 0 });
		// the Launchkey's knob 1 sends CC 21 (its default): it must reach the track (brightness of the keys)
		// (on a stem track whose keys play a column, lkKeys, the knob picks that column)
		check.("% Launchkey knob 1 (CC 21) reaches the track".format(name), {
			var ce = ~lastCe, keys = ce.track[\lkKeys];
			ce.setLkCC(21, 0.7, {});
			if(keys.notNil and: { keys[\cc] == 21 }) { ce.lkColumnChoices.includes(ce.track[\lkKeysSlot]) } {
				ce.stateVal[\lkBright] == 0.7 } });
		if((~lastCe !? { |c| c.track !? { |t| t[\lkKeys] } }).notNil) {
			check.("% Launchkey keys play the chosen column into its strip, silent at level 0".format(name), {
				var ce = ~lastCe, t = ce.track, lv = t[\lkKeys][\level], was = ce.stateVal[lv], r, silent;
				ce.setState(lv, 0.8, {});
				r = ce.lkRoute(60, 0.8, 0);
				ce.setState(lv, 0, {});
				silent = ce.lkRoute(60, 0.8, 0)[\notes].isEmpty;
				ce.setState(lv, was, {});
				r[\notes].notEmpty and: { r[\lanes] === ce.stemBus[t[\columns][t[\lkKeysSlot]][\stemName]] } and: { silent } });
			check.("% Launchkey keys: every column the knob can pick plays notes".format(name), {
				var ce = ~lastCe, t = ce.track, was = t[\lkKeysSlot], ok;
				ok = ce.lkColumnChoices.every { |s| t[\lkKeysSlot] = s; ce.lkColumnNotes(60, 0.8).notEmpty };
				t[\lkKeysSlot] = was;
				ok });
		};
		check.("% key pan (CC 28) starts at its maximum".format(name), { ~lastCe.lkCC[28] == 1 });
		// the pad bank and the key pan at full: the pads still play, every key is panned
		check.("% pad bank knobs (CC 31-38) and key pan (CC 28) turned up still play pads and keys".format(name), {
			var ce = ~lastCe, f = ce.track[\lkNote], pads, keys;
			f.isNil or: {
				(31..38).do { |n| ce.setLkCC(n, 1, { }) }; ce.setLkCC(28, 1, { });
				pads = f.(ce, 36, 1, 9); keys = ce.lkRoute(60, 1, 0)[\notes];
				(31..38).do { |n| ce.setLkCC(n, 0, { }) }; ce.setLkCC(28, 0, { });
				pads.notEmpty and: { keys.every { |n| n[\pan].notNil and: { n[\pan] >= 0 } } } } });
		check.("% every sample file it loads exists".format(name), {
			var m = missing.(~lastCe); if(m.notEmpty) { ("  missing: " ++ m.join(", ")).postln }; m.isEmpty });
		check.("% several stems play".format(name), {
			log.notNil and: { log.collect(_[1]).asSet.size >= 3 } });
		// the first Pattern / Chords button (button row 1) of the track's @ctl lines that switches patterns, pressed in
		// bar 1: what plays from bar 2 on changes, what played before does not. A stem with one pattern uses button 1
		// only while held (the groove kicks of 008/016/017: double time) and changes nothing at the next bar: skipped.
		check.("% Pattern button changes what plays at the next bar".format(name), {
			var lines = if(file.endsWith(".track")) { ~lastCe.track.tagLines.asArray } { File.readAllString(file).split($\n) };
			var cols = ~lastCe.track[\columns], switches = { |l|
				var p = l.split($ )[2].split($.)[0].split($:), slot = ((if(p[0] == "2") { "2" } { "1" }) ++ ":" ++ p[1]).asSymbol;
				cols.isNil or: { cols[slot].isNil } or: { (cols[slot][\stem][\patterns] ? []).size > 1 } };
			var line = lines.detect { |l| "^// @ctl (16|2):([1-7])\\.b1 (Pattern|Chords) ".matchRegexp(l) and: { switches.(l) } };
			var pos = line.split($ )[2].split($.)[0].split($:), cc = 36 + pos[1].asInteger + (if(pos[0] == "2") { 48 } { 0 });
			pressed = play.(file, 4, [[1.5, cc]]);
			(~sig.(log, 8) != ~sig.(pressed, 8)) and: { ~sig.(log, 0).keep(~sig.(log, 0).count { |s| s.split($ )[0].asFloat < 6 }) == ~sig.(pressed, 0).keep(~sig.(pressed, 0).count { |s| s.split($ )[0].asFloat < 6 }) } });
	};

	"% passed, % failed".format(passes, fails).postln;
	(fails > 0).binaryValue.exit;
}.try { |err| err.reportError; "FAIL test run crashed".postln; 1.exit };
)
