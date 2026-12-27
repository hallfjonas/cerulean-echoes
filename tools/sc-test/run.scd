// Feature tests for the SuperCollider side: do the building blocks and every live track still do their job?
// Loose checks only (something plays, a press changes what plays, a value arrives), never "is the output identical".
// No sound server needed: tracks are played into a score in the language (like sc/tools/render.scd, without the
// audio render).
// usage: sclang tools/sc-test/run.scd        → one line per check (PASS / FAIL), exit code 0 = all passed
//        sclang tools/sc-test/run.scd <absolute path of a track .scd, .track or .instrument> …   → only the per-track checks of these
//        tracks, no building blocks (npm run verify-sc)
(
var root = thisProcess.nowExecutingPath.dirname.dirname.dirname, fails = 0, passes = 0, check, loadCe, faders, play, tracks, missing, instruments;
var only = thisProcess.argv.select { |a| a.endsWith(".scd") or: { a.endsWith(".track") } or: { a.endsWith(".instrument") } };
// a hung check must not hang the test run
SystemClock.sched(600, { "FAIL timeout after 600 s".postln; 1.exit });
check = { |name, fn|
	var ok = false, msg = "";
	{ ok = fn.value } .try { |err| msg = " (" ++ err.errorString ++ ")" };
	if(ok == true) { passes = passes + 1; "PASS %".format(name).postln } { fails = fails + 1; "FAIL %%".format(name, msg).postln };
};
// stored patterns (021's bank) never go into the repo from a test
loadCe = { var ce = (root +/+ "sc/lib/ce.scd").load; ce.quiet = true; ce.uiOn = false;
	ce[\seqBankFile] = PathName.tmp +/+ "ce-test-bank.json"; File.delete(ce[\seqBankFile]); ce };
// faders up as a controller moves them (through the column hooks: column code keeps its own level state); after
// ce.patterns, which builds the columns
faders = { |ce, ccs, send| (ccs ? ((5..12) ++ (53..59))).do { |c| ce.setCC(c, 1, send, true) } };
// Play a track for `bars` bars into a score with every fader and the master up; `presses` = [[bar, cc], …] (a press
// of a 16th), [[bar, cc, beats], …] (held that long) or [[bar, function], …] (called at that time).
// Returns the note log: [[beat, stem, event], …]
play = { |file, bars, presses, withStart = false|
	var ce = loadCe.value, track = ce.loadTrack(file), msgs, ctl, pats, stream;
	msgs = ce.prepare(ScoreStreamPlayer.new, track);
	pats = ce.patterns;
	if(withStart) { ce.applyStart(track[\start], { |m| msgs = msgs.add(m) }) };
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
		ce.setFaderMode('set-point'); r.add(ce.faderMode == \jump);                    // an unknown mode is refused
		ce.setFaderMode(\pickup);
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
	check.("Launchkey pads (lkPadToggle): a tap starts at its velocity and targets the knobs, a long press and two buttons move the target", {
		var ce = loadCe.value, r = List[], sent, tap;
		ce.server = (sendMsg: { });
		ce.midiPorts[3] = (name: "Launchkey MK4 25", kind: \launchkey);
		ce.track = (lkPadToggle: true, frame: (lkPadVelocity: (knob: 1, from: 0.4, to: 0.8),
			lkPadDefaults: { |f, n| [0, 0.5, 0, 0, 0, 0, 0.2, 0] }));
		ce.lkCC[22] = 0.5;
		tap = { |note, vel| ce.midiNote(note, vel, 9, 3); ce.midiNote(note, 0, 9, 3) };
		tap.(40, 127); r.add(ce.lkOn[40].notNil); r.add(ce.lkTarget == 40);
		r.add(ce.lkPadValue(40, 1) == 0.8); r.add(ce.lkPadValue(40, 2) == 0.5);       // velocity sets Level, the rest defaults
		ce.midiCC(60, 22, 3); r.add(ce.lkPadValue(40, 2) == (60 / 127)); r.add(ce.lkCC[22] == 0.5);  // acts at once, pad's
		ce.lkDaw[9] = (out: (control: { |o, chan, num, val| if(num == 22) { sent = val } }, noteOn: { }, sysex: { }));
		ce.lkTargetStep(1); r.add(ce.lkTarget.isNil); ce.lkTargetStep(1); r.add(ce.lkTarget == 40);  // keys and pad 40
		ce.lkTargetToggle(41); r.add(ce.lkTarget == 41); r.add(ce.lkOn[41].isNil);    // Live page: target only
		ce.midiNote(40, 100, 9, 3); ce.lkPadHold(40); ce.midiNote(40, 0, 9, 3);
		r.add(ce.lkTarget == 40); r.add(ce.lkOn[40].notNil);                         // long press: target only
		ce.lkTargetToggle(41);
		tap.(40, 100); r.add(ce.lkOn[40].isNil); r.add(ce.lkTarget == 41); // stops 40, the target stays
		tap.(41, 64); tap.(41, 64);
		r.add(ce.lkOn[41].isNil); r.add(ce.lkTarget.isNil);                           // on, off: the knobs back to the keys
		r.add(sent == 64);                                                             // the device's knob follows
		ce.midiCC(10, 22, 3); r.add(ce.lkCC[22] == (10 / 127));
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
			and: { lc.id == "1" } and: { devs[1].via == "custom" } and: { devs[1].mode == 2 } and: { devs[2].mode.isNil }
			and: { devs[1].active == true } and: { got.size == 3 } });
	check.("Device list: equal-named Launch Controls keep distinct inputs and activity", {
		var ce = loadCe.value, devs, first;
		ce.server = (sendMsg: { });
		ce.midiPorts[31] = (name: "LCXL3 / MIDI Out", kind: \lc, driver: 'lcxl3-custom');
		ce.midiPorts[32] = (name: "LCXL3 / MIDI Out", kind: \lc, driver: 'lcxl3-custom');
		ce.midiPorts[33] = (name: "LCXL3 / DIN Out", kind: \lc, driver: 'lcxl3-custom');
		ce.midiCC(80, 13, 31, 0);
		first = ce.uiDevices.detect(_.active);
		ce.midiCC(80, 13, 32, 0);
		devs = ce.uiDevices;
		(first.id == "31") and: { devs.collect(_.id) == ["31", "32"] }
			and: { devs.collect(_.active) == [false, true] } and: { devs.every { |d| d.input == "MIDI Out" } } });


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
			var ce = loadCe.value, track = ce.loadTrack(demo), r, srv = List[], score = ScoreStreamPlayer.new;
			ce.prepare(score, track); ce.patterns; faders.(ce, [5, 8, 12]);
			r = ~dawLc.(true, ce);
			if(two) { ~dawLc.(true, ce, 2) };
			// with the score's allocators: a swapped-in stem may bring its own samples
			ce.server = (sendMsg: { |self ...m| srv.add(m) }, latency: 0, bufferAllocator: score.bufferAllocator,
				controlBusAllocator: score.controlBusAllocator);
			ce.swapLoad = { |m, done| done.value };
			[ce, track, r[1], srv] };
		~press = { |ce, num, uid = 1| ce.midiCC(127, num, uid, 0); ce.midiCC(0, num, uid, 0) };
		~hold = { |ce, held, num, uid = 1| ce.midiCC(127, held, uid, 0); ~press.(ce, num, uid); ce.midiCC(0, held, uid, 0) };
		~shift = { |ce, num, uid = 1| ce.midiCC(127, 63, uid, 6); ~press.(ce, num, uid); ce.midiCC(0, 63, uid, 6) };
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
		check.("surface: Track ◀ ▶ switch Mode 1 / 2 in Play (a stem track); the small button changes nothing", {
			var x = ~surf.value, ce = x[0];
			~press.(ce, 104); ~press.(ce, 102);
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
		check.("control: a plugged-in LC drives and the keys do nothing; Keyboard hands the mode over and the LC is ignored; LC hands it back; an unplug changes nothing", {
			var x = ~surf.value, ce = x[0], lc = ce.lcDaw[1], kb, ok;
			ce.kbdKey('page-up', 1); ce.kbdKey('page-up', 0);
			ok = (ce.controlNow == \lc) and: { ce.lcDaw[ce.kbdUid].isNil } and: { lc.mode == 1 };
			~press.(ce, 106);
			ok = ok and: { lc.mode == 2 };
			ce.controlSet(\keyboard);
			kb = ce.lcDaw[ce.kbdUid];
			ok = ok and: { ce.controlNow == \keyboard } and: { kb.mode == 2 } and: { lc.screen[1] == "keyboard control" };
			ce.kbdKey('page-up', 1); ce.kbdKey('page-up', 0);
			ok = ok and: { kb.mode == 1 };
			ce.controlSet(\lc);
			ok = ok and: { ce.controlNow == \lc } and: { lc.mode == 1 } and: { lc.screen[1] != "keyboard control" };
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
		check.("menu: Shift + button 1 arms a column, the menu on the screen, button 2 cancels (nothing changes)", {
			var x = ~surf.value, ce = x[0], track = x[1], sent = x[2], s = ce.lcDaw[1].surf, ok, text;
			sent.clear; ~shift.(ce, 37);
			text = sent.select { |m| m[0] == \sx and: { m[1] == 6 } and: { m[2] == 0x35 } }.collect(~sxText);
			ok = (s.context == \browse) and: { s.armed == '1:1' } and: { text.notEmpty }
				and: { s.menu.cands.every { |e| ce.lowRoles.includes(e.role) } };
			~press.(ce, 107); ~press.(ce, 102);
			~press.(ce, 45);
			ok = ok and: { s.context == \play } and: { track.pending['1:1'].isNil };
			~shift.(ce, 37); ~press.(ce, 37);                                           // keep: no change
			ok = ok and: { s.context == \play } and: { track.pending['1:1'].isNil };
			~shift.(ce, 37); ~press.(ce, 65);                                           // a tap of Solo/Arm leaves
			ok and: { s.context == \play } and: { track.pending['1:1'].isNil } });
		check.("menu: only stems the track's frame plays are offered", {
			var x = ~surf.value, ce = x[0], menu = ce.menuOpen('1:4', 1);
			menu.cands.every { |e| e.ref == menu.now.ref or: { ce.stemMisfits[e.ref.asSymbol].isNil } } });
		check.("menu: the armed column's knobs scroll Category, Stem, Version; confirm swaps at the next bar", {
			var x = ~surf.value, ce = x[0], track = x[1], sent = x[2], s = ce.lcDaw[1].surf, was = track.slots['1:1'], ok, ref, lines;
			~shift.(ce, 37);
			lines = ce.menuLines(s.menu);
			ok = lines[0].beginsWith("kick") and: { lines[2].contains("now") } and: { ce.menuChoice(s.menu).isNil };
			ce.midiCC(64, 29, 1, 15); ce.midiCC(127, 29, 1, 15);                    // knob 3: the last version
			ref = ce.menuChoice(s.menu);
			ok = ok and: { ref.notNil } and: { ref != was } and: { ce.val(29) == 0 };
			sent.clear; ce.midiCC(64, 13, 1, 15); ce.midiCC(0, 13, 1, 15);           // knob 1: the first category
			ok = ok and: { s.menu.sel[0] == 0 } and: { ~knobSends.(sent).any { |m| m[2] == 21 } };   // knob 2 follows
			ce.menuGo(s.menu, s.menu.cands.detect { |e| e.ref == ref });
			~press.(ce, 37);
			ok = ok and: { track.pending['1:1'].notNil } and: { track.slots['1:1'] == was };
			track.slotStep('1:1', 16);
			ok and: { track.slots['1:1'] == ref } and: { track.undo['1:1'] == was } });
		check.("menu: after a swap the category back (first) holds the stem before it; Track ◀ ▶ step categories", {
			var x = ~surf.value, ce = x[0], track = x[1], s = ce.lcDaw[1].surf, was = track.slots['1:1'], other, ok;
			~shift.(ce, 37);
			other = s.menu.cands.detect { |e| e.ref != was and: { ce.menuFits(s.menu, e.ref) } }.ref;
			ce.menuSwap('1:1', other); ~press.(ce, 45); track.slotStep('1:1', 16);
			~shift.(ce, 37);
			ok = (s.menu.cats[0] == \back) and: { s.menu.sel[0] == 1 };
			~press.(ce, 103);
			ok and: { ce.menuLines(s.menu)[0] == ("back 1/%".format(s.menu.cats.size)) } and: { ce.menuChoice(s.menu) == was }
				and: { ~press.(ce, 37); track.slotStep('1:1', 32); track.slots['1:1'] == was } });
		check.("surface: two LCs have their own context; arming the other LC's armed slot moves the arm", {
			var x = ~surf.value(true), ce = x[0];
			~shift.(ce, 37, 1); ~shift.(ce, 48, 2);
			(ce.lcDaw[1].surf.context == \browse) and: { ce.lcDaw[2].surf.context == \edit }
				and: { ~shift.(ce, 37, 2); ce.lcDaw[1].surf.context == \play } and: { ce.lcDaw[1].surf.note.contains("armed") }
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
	tracks = if(only.notEmpty) { only.reject { |f| f.endsWith(".instrument") } } {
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
			case
			{ keys.notNil and: { keys[\cc] == 21 } } { ce.lkColumnChoices.includes(ce.track[\lkKeysSlot]) }
			// knobs on the active stem (lkKnobNames, 019-lsd-opus-lp): knob 1 is its level, the column the keys play
			{ ce.track[\lkKnobNames].notNil } { (ce.val(ce.track.columns[ce.track[\lkKeysSlot]][\ccs][\fader]) - 0.7).abs < 1e-6 }
			{ ce.stateVal[\lkBright] == 0.7 } });
		if((~lastCe !? { |c| c.track !? { |t| t[\lkKeys] } }).notNil) {
			check.("% Launchkey keys play the chosen column into its strip, silent at level 0".format(name), {
				var ce = ~lastCe, t = ce.track, lv = t[\lkKeys][\level], was = ce.stateVal[lv], r, silent;
				ce.setState(lv, 0.8, {});
				r = ce.lkRoute(60, 0.8, 0);
				ce.setState(lv, 0, {});
				silent = ce.lkRoute(60, 0.8, 0)[\notes].isEmpty;
				ce.setState(lv, was, {});
				r[\notes].notEmpty and: { r[\lanes] === ce.stemBus[t[\columns][t[\lkKeysSlot]][\stemName]] } and: { silent } });
			// several presses: a random FX stem (lsd-radio-2.scd) may leave out every note of one press
			check.("% Launchkey keys: every column the knob can pick plays notes".format(name), {
				var ce = ~lastCe, t = ce.track, was = t[\lkKeysSlot], ok;
				ok = ce.lkColumnChoices.every { |s| t[\lkKeysSlot] = s; 20.collect { ce.lkColumnNotes(60, 0.8).notEmpty }.any(_.value) };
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
		if(name.beginsWith("019-lsd-opus")) {
			check.("% percussion Reverb changes the send while the same bongo hits play".format(name), {
				var ce = ~lastCe, col = ce.track.columns['1:5'], note = { col[\colCode][\notes].(col, 3).detect { |n| n[\lane] == \space } };
				var room = col.stateName(\percRoom), bongo = col.stateName(\bongoRoom), before, dry, wet;
				before = note.value;
				ce.setCC(col[\ccs][\k2], 0, {});
				dry = (ce.stateVal[room] == 0) and: { ce.stateVal[bongo] == 0 };
				ce.setCC(col[\ccs][\k2], 1, {});
				wet = (ce.stateVal[room] == 0.95) and: { ce.stateVal[bongo] == 0.95 };
				dry and: { wet } and: { before.notNil } and: { note.value[\amp] == before[\amp] } });
		};

		if((~lastCe !? { |ce| ce.lkPadEditor }).notNil) {
			check.("% Launchkey pads send audible notes to their individual strips".format(name), {
				var notes = play.(file, 2, [[0, { ~lastCe.lkPadTap(40, 1); ~lastCe.lkPadTap(36, 1) }]]);
				var ce = ~lastCe, padOuts = notes.select { |line| line[1] == \lk }.collect { |line| line[2][\out] }.asSet;
				(36..51).every { |n| ce.noteLevel(\lk, n.asString.asSymbol) == 1 }
					and: { padOuts.includes(ce.stemBus[\lk]['40']) }
					and: { padOuts.includes(ce.stemBus[\lk]['36']) }
					and: { padOuts.size == 2 } });
			check.("% Launchkey texture panning saves and reloads as part of the track".format(name), {
				var ce = ~lastCe, a = ce.stripNode[\lk]['49'], b = ce.stripNode[\lk]['36'], out = List[], ok = List[], start, track;
				var send = { |msg| out.add(msg) };
				ok.add((36..51).collect { |n| ce.stripNode[\lk][n.asString.asSymbol] }.asSet.size == 16);
				ce.setLkCC(25, 0.75, send);
				ok.add(out.last == [\n_set, b, \panDepth, 0.75]);
				ce.setLkCC(28, 0, send);
				ok.add(out.last == [\n_set, b, \panCentre, 0]);
				ce.act(\param, ["wind.pan", 0.25], send);
				ok.add(out.last == [\n_set, a, \panCentre, 0.25]);
				ce.act(\lkpad, [49, 10, 1], send);
				ok.add(out.last == [\n_set, a, \panRate, 8]);
				start = ce.jsonEvent(ce.toJSON(ce.snapshot).parseJSON)[\start];
				ok.add(start[\lkPads]['36'].isNil);   // velocity is a gesture and strip settings use named parameters
				ok.add(start[\parameters]['glitch.pan'].asFloat == 0 and: { start[\parameters]['wind.pan'].asFloat == 0.25 });
				ce = loadCe.value; track = ce.loadTrack(file);
				ce.prepare(ScoreStreamPlayer.new, track); ce.patterns; ce.applyStart(start, send);
				ok.add(ce.lkOn.isEmpty and: { ce.lkTarget.isNil });
				ok.add(ce.lkPadValue(49, 8) == 0.25 and: { ce.lkPadValue(49, 10) == 1 });
				ok.add(ce.lkPadValue(36, 8) == 0 and: { ce.lkPadValue(36, 5) == 0.75 });
				ce.lkPadTap(49, 1);
				ok.add(ce.lkPadValue(49, 8) == 0.25 and: { ce.lkPadValue(49, 1) == 0.8 });
				ok.every(_.value) });
		};

		// a stem track whose Launchpad plays its stems and whose Launchkey knobs follow the active one (019-lsd-opus-lp):
		// row 1 of a column unmutes its stem at the next bar and makes it active (keys, knob names, knob 1 = its fader,
		// knob 2 = its k1); a row below picks its pattern at the next bar; a press takes the knobs back from a drum pad;
		// the lights and the view's names are there
		if((~lastCe !? { |c| c.track !? { |t| t[\lkKnobNames] !? { t[\lpPress] } } }).notNil) {
			check.("% Launchpad starts a stem at the next bar, picks patterns; Launchkey knobs on the active stem".format(name), {
				var ce = loadCe.value, t = ce.loadTrack(file), send = { |m| }, steps = List[], slot, col, l, names, leds;
				var tap = { |row, c| ce.lpIn(\note, ce.lpNote(row, c), 100); ce.lpIn(\note, ce.lpNote(row, c), 0) };
				ce.prepare(ScoreStreamPlayer.new, t); ce.patterns; t[\start] !? { |st| ce.applyStart(st, send) }; ce.tickLatches(0);
				slot = '2:2'; col = t.columns[slot];
				steps.add(t.mix.muted.includes(slot));
				// the keys follow the active stem when it can play keys (lkColumnPlayable), else they stay where they were
				tap.(1, 2); steps.add(t.mix.muted.includes(slot)); steps.add(t.mix.pend.includes("mute 2:2"));
				steps.add(t[\lkKeysSlot] == if(ce.lkColumnPlayable(col)) { slot } { '2:5' });
				steps.add(t[\lkKnobNames].(t)[0][0] == col[\stem][\controls][\fader][\label].asString);
				steps.add(t[\lkKnobNames].(t)[1][0] == col[\stem][\controls][\k1][\label].asString);
				ce.setLkCC(22, 0.6, send); steps.add((ce.val(col[\ccs][\k1]) - 0.6).abs < 1e-6);
				ce.setLkCC(21, 0.4, send); steps.add((ce.val(col[\ccs][\fader]) - 0.4).abs < 1e-6);
				ce.mixBar(t, slot, 1); steps.add(t.mix.muted.includes(slot).not);
				leds = t[\lpLeds].(t); steps.add(leds[ce.lpNote(1, 2)].notNil); steps.add(leds[ce.lpNote(1, 1)].notNil);
				l = col[\patLatch]; names = col[\pats];
				if(names.size > 1) { tap.(3, 2); steps.add(l.pending == 1); steps.add(l.now == 0);
					ce.tickLatches(2); steps.add(l.now == 1) };
				tap.(1, 4); steps.add(t[\lkKeysSlot] == if(ce.lkColumnPlayable(t.columns['2:4'])) { '2:4' } { '2:5' });
				tap.(1, 3); steps.add(ce.lkCC[22] == ce.val(t.columns['2:3'][\ccs][\k1]));
				// a drum pad that has the knobs gives them back to the active stem on a Launchpad press
				ce.lkTarget = 36; tap.(2, 3); steps.add(ce.lkTarget.isNil);
				ce.setLkCC(22, 0.3, send); steps.add((ce.val(t.columns['2:3'][\ccs][\k1]) - 0.3).abs < 1e-6);
				steps.add(t[\lpView].(t)[\columns][1][\variants].size >= 2);
				steps.every(_.value) or: { "  steps: %".format(steps).postln; false } });
		};
	};

	// --- every instrument (sc/tracks/<id>/<id>.instrument, sc/lib/instrument.scd; or only those named) ---
	instruments = if(only.notEmpty) { only.select { |f| f.endsWith(".instrument") } } {
		(root +/+ "sc/tracks/*/*.instrument").pathMatch.sort };
	instruments.do { |file|
		// 021-launchpad-awakening is built on the rehearsal (performance layout, column mix): the same checks
		// a track made from 021 with sounds of its own (made, feedback-sounds.scd): the general checks and that one
		var name = file.basename.splitext[0], log, isMade = File.readAllString(file).contains("\"made\":");
		var isRehearsal = isMade or: { ["030-sequencer-rehearsal", "021-launchpad-awakening"].includesEqual(name) };
		check.("% loads and plays notes".format(name), {
			log = play.(file, 4, nil, isRehearsal); log.size > 0 });
		check.("% every sample file it loads exists".format(name), {
			var m = missing.(~lastCe); if(m.notEmpty) { ("  missing: " ++ m.join(", ")).postln }; m.isEmpty });
		if(name == "030-texture-machine") {
			check.("% does not set up the opt-in texture patch".format(name), {
				var ce = ~lastCe, track = ce.track, frame = track[\frame];
				ce.mapBus[\textureSeaLfo].isNil and: { ce.mapBus[\textureShimmerPan].isNil }
					and: { frame[\lpTexture].(frame, track).isNil } });
		};
		// a song start draws the whole Launchpad again (lpRefresh): Programmer mode, then every pad and button
		check.("% Launchpad: a refresh sends Programmer mode and every pad and button".format(name), {
			var ce = ~lastCe, old = ce.lpOuts, sent = Set[], modes = 0;
			var out = (sysex: { modes = modes + 1 }, noteOn: { |o, chan, n| sent.add(n) }, control: { |o, chan, n| sent.add(n) });
			ce.lpOuts = (1: out); ce.lpRefresh; ce.lpOuts = old;
			modes == 1 and: { sent.size == 80 } });
		// a tap on the (virtual) Launchpad toggles: a stem variant's mute or a pad voice switches at once; one that is off
		// turns on and becomes its column's active sound; one that plays turns off with one tap, active or not, and the
		// column's active sound stays where it was (an active one that stops stays active); a press held past
		// lpHoldSeconds switches nothing (it makes the variant its column's active sound); every variant is lit, rows 7-8
		// of columns 1-7 and row 7 of column 8 are dark, except the rehearsal's Freeze and Shape pads
		check.("% Launchpad: a tap toggles a variant at once, a long press does not, every variant is lit".format(name), {
			var ce = ~lastCe, t = ce.track, cols = t.inst.columns, at = { |test| var pos;
				cols.do { |c, ci| c[\variants].do { |v, ri| if(pos.isNil and: { test.(v) }) { pos = [ri + 1, ci + 1] } } }; pos };
			var slotPos = at.({ |v| v[\slot].notNil and: { t.columns[v[\slot]].notNil } }), padPos = at.({ |v| v[\pad].notNil });
			var tap = { |pos| ce.lpIn(\note, ce.lpNote(*pos), 100); ce.lpIn(\note, ce.lpNote(*pos), 0) };
			var flipped = { |pos, fn| var v = ce.instVariant(*pos), was = ce.instOn(v); fn.value; ce.instOn(v) != was };
			var held, expectedFocus, leds = ce.instLeds, lit = cols.every { |c, ci| c[\variants].every { |v, ri| leds[ce.lpNote(ri + 1, ci + 1)].notNil } };
			var dark = (1..7).every { |col|
				var rehearsal = isRehearsal;
				var freeze = rehearsal and: { [2, 3].includes(col) }, shape = rehearsal and: { col == 2 };
				if(t[\seqGrid]) { leds[ce.lpNote(7, col)].notNil and: { leds[ce.lpNote(8, col)].notNil } }
					{ (leds[ce.lpNote(7, col)].notNil == freeze) and: { leds[ce.lpNote(8, col)].notNil == shape } } }
				and: { t[\seqGrid] or: { leds[ce.lpNote(7, 8)].isNil } };
			var slotOk = slotPos.isNil or: { flipped.(slotPos, { tap.(slotPos) })
				and: { t.mix.pend.includes("mute " ++ ce.instVariant(*slotPos)[\slot]).not } };
			var padOk = padPos.isNil or: { flipped.(padPos, { tap.(padPos) })
				and: { ce.instOn(ce.instVariant(*padPos)) } and: { ce.instLast(cols[padPos[1] - 1]) === ce.instVariant(*padPos) } };
			// another variant of a column (the pad voice's, else the stem's): on and active by a tap; the first one, playing
			// but no longer active, off with one tap (the active sound stays); the active one off with one tap (it stays active)
			var pos = padPos ? slotPos, c = pos !? { cols[pos[1] - 1] }, first = pos !? { ce.instVariant(*pos) };
			var other = c !? { c[\variants].detect { |x| x !== first } }, otherPos = other !? { [c[\variants].indexOf(other) + 1, pos[1]] };
			var oneTap = otherPos.isNil or: {
				if(ce.instOn(first).not) { tap.(pos) };
				if(ce.instOn(other)) { tap.(otherPos) };
				tap.(otherPos);
				(ce.instOn(other) and: { ce.instLast(c) === other } and: { ce.instOn(first) }
					and: { flipped.(pos, { tap.(pos) }) } and: { ce.instOn(first).not } and: { ce.instLast(c) === other }
					and: { flipped.(otherPos, { tap.(otherPos) }) } and: { ce.instOn(other).not } and: { ce.instLast(c) === other }) };
			ce.lpHoldSeconds = -1; held = padPos.isNil or: {
				var column = cols[padPos[1] - 1];
				expectedFocus = if(t[\columnMix]) { ce.instLast(column) } { ce.instVariant(*padPos) };
				flipped.(padPos, { tap.(padPos) }).not and: { ce.instLast(column) === expectedFocus } };
			[slotOk, padOk, oneTap, held, lit, dark, slotPos.notNil or: { padPos.notNil }].every { |x| x } or: {
				"  pads: % % % % % %".format(slotOk, padOk, oneTap, held, lit, dark).postln; false } });
		// the Launch Control plays the instrument: its stems sit off the LC's numbers; a column's knobs, fader and buttons
		// reach its active sound (the variant pressed last, else the first) and nothing else; every sound starts at level
		// 0; another active sound: the column's CCs show its values, the first keeps its own; the fader has pickup against
		// the active sound's level; a pad voice: fader = its Level, knob 1 = its own first knob (its knob 2: Rate or Tone,
		// named so on the view); held Mute/Select + button 2
		// mutes the column, held Solo/Arm + button 1 solos it (at the next bar), nothing else; impulse toggles
		if(isRehearsal.not) { check.("% LC: a column plays its active sound's own controls; level with pickup, mute, solo, impulse".format(name), {
			var ce = loadCe.value, t = ce.loadTrack(file), send = { |m| }, c, v, w, p, n, pn, cc, ccw, col, pressed = 0, steps = List[];
			var near = { |a, b| (a - b).abs < 1e-6 }, press = { |x| ce.setCC(x, 1, send); ce.setCC(x, 0, send) };
			var focus = { |x| ce.lpIn(\focus, ce.lpNote(t.inst.columns[x[\ci]][\variants].indexOf(x) + 1, x[\ci] + 1), 127) };
			var stems = { |x| x[\variants].select { |y| y[\slot].notNil and: { t.columns[y[\slot]].notNil } } };
			ce.prepare(ScoreStreamPlayer.new, t); ce.patterns;
			c = t.inst.columns.detect { |x| stems.(x).size >= 2 };
			v = stems.(c)[0]; w = stems.(c)[1]; n = c[\n]; cc = ce.slotCCs(v[\slot]); ccw = ce.slotCCs(w[\slot]);
			col = t.columns[v[\slot]];
			col[\pressB1] = { |self| pressed = pressed + 1 };
			steps.add(cc[\fader] > 255);
			steps.add(t.inst.columns.every { |x| x[\variants].every { |y| y[\level] == 0 } });
			steps.add(near.(ce.val(cc[\fader]), 0)); steps.add(near.(ce.val(ccw[\fader]), 0));
			focus.(v); steps.add(ce.instLast(c) === v);
			ce.setCC(4 + n, 0.6, send); steps.add(near.(ce.val(cc[\fader]), 0.6 * v[\gain])); steps.add(near.(ce.val(ccw[\fader]), 0));
			ce.setCC(12 + n, 0.7, send); steps.add(near.(ce.val(cc[\k1]), 0.7));
			ce.setCC(28 + n, 0.3, send); steps.add(near.(ce.val(cc[\k3]), 0.3)); steps.add(near.(ce.val(ccw[\k3]), 0));
			steps.add(ce.instUi[\names][12 + n] == ce.instOwnName(v, 1)); steps.add(ce.instUi[\names][4 + n] == "Level");
			press.(36 + n); steps.add(pressed == 1);
			ce.setCC(44 + n, 1, send); steps.add(ce.held(cc[\b2])); steps.add(ce.instUi[\on][44 + n] == true);
			ce.setCC(44 + n, 0, send); steps.add(ce.held(cc[\b2]).not);
			focus.(w); steps.add(ce.instLast(c) === w);
			steps.add(near.(ce.val(12 + n), ce.val(ccw[\k1]))); steps.add(near.(ce.val(4 + n), 0));
			ce.setCC(12 + n, 0.2, send); steps.add(near.(ce.val(ccw[\k1]), 0.2)); steps.add(near.(ce.val(cc[\k1]), 0.7));
			steps.add(near.(ce.val(cc[\fader]), 0.6 * v[\gain]));
			ce.faderMove(\dev, 4 + n, 0.9); steps.add(near.(ce.val(ccw[\fader]), 0));
			ce.faderMove(\dev, 4 + n, 0); ce.faderMove(\dev, 4 + n, 0.5); steps.add(near.(ce.val(ccw[\fader]), 0.5 * w[\gain]));
			focus.(v); steps.add(near.(ce.val(4 + n), 0.6)); steps.add(near.(ce.val(12 + n), 0.7));
			steps.add(near.(ce.val(ccw[\fader]), 0.5 * w[\gain]));
			p = t.inst.columns.collect { |x| x[\variants] }.flatten.detect { |y| y[\pad].notNil };
			p !? { pn = p[\ci] + 1; focus.(p);
				ce.setCC(4 + pn, 0.8, send); steps.add(near.(ce.lkPadValue(p[\pad], 1), 0.8));
				ce.setCC(12 + pn, 0.4, send); steps.add(near.(ce.lkPadValue(p[\pad], 2), 0.4));
				steps.add(ce.instUi[\names][12 + pn] == ce.lkPadKnobName(p[\pad], 2));
				steps.add((1..3).every { |k| ce.instUi[\names][ce.instKnobCC(pn, k)].notEmpty }) };
			ce.kbdKey(\mute, 1); ce.kbdButton(44 + n, 127, 1); ce.kbdButton(44 + n, 0, 1); ce.kbdButton(36 + n, 127, 1);
			ce.kbdButton(36 + n, 0, 1); ce.kbdKey(\mute, 0);
			steps.add(c[\muteL].pending == 1); steps.add(pressed == 1);
			ce.kbdKey(\solo, 1); ce.kbdButton(36 + n, 127, 1); ce.kbdButton(36 + n, 0, 1); ce.kbdKey(\solo, 0);
			steps.add(c[\soloL].pending == 1); steps.add(pressed == 1);
			ce.tickLatches(1000); steps.add(near.(ce.val(cc[\fader]), 0)); steps.add(ce.instMix[\mix][\soloed] == ["1:" ++ n]);
			ce.lpIn(\cc, ce.lpCC(\top, 1), 127); ce.lpIn(\cc, ce.lpCC(\top, 1), 0); steps.add(ce.instLeds[ce.lpCC(\top, 1)].notNil);
			ce.lpIn(\cc, ce.lpCC(\top, 1), 127); ce.lpIn(\cc, ce.lpCC(\top, 1), 0); steps.add(ce.instLeds[ce.lpCC(\top, 1)].isNil);
			steps.every(_.value) or: { "  steps: %".format(steps).postln; false } }) };
		if(isMade) { check.("% the pads' own new sounds play from the start, are ranked as such and come back after a round".format(name), {
			var d = File.readAllString(root +/+ "tools/sc-test/feedback-sounds.json").parseJSON.detect { |x| x["setup"] == "synth" }, wrong = List[], bar = 0;
			var ce = loadCe.value, track = ce.loadTrack(file), vs, names, heard, all;
			ce.prepare(ScoreStreamPlayer.new, track); ce.patterns; ce.applyStart(track[\start], { |m| }); ce.lcFeedback = false;
			// the steps of two bars, from the next one on; only the new sounds' notes may be there
			heard = { |v| var out = List[]; bar = bar + 2; 32.do { |i| var k = (bar * 16) + i; if(k % 16 == 0) { ce.tickLatches(bar + (i div: 16)) };
				track.slotStep(v[\slot], k).do { |e| if(e[\instrument].notNil) { out.add(i);
					if(e[\instrument].asString.contains("ce_feedback").not) { wrong.add([v[\name], e[\instrument]]) } } } }; out.asSet.asArray.sort };
			all = track.inst.columns.collect { |c| c[\variants] }.flatten.select { |v| v[\made].notNil };
			all.do { |v| var hits = v[\made][\hits].select { |h| h[1].asFloat <= v[\guest][\knobs][\complexity] }.collect { |h| h[0].asInteger };
				if(ce.instOn(v) != v[\on]) { wrong.add([v[\name], \start]) };
				if(ce.instOn(v)) { ce.instToggle(v) }; if(heard.(v).notEmpty) { wrong.add([v[\name], \silent]) }; ce.instToggle(v);
				if(heard.(v) != hits) { wrong.add([v[\name], \steps, hits, heard.(v)]) };
				// pressed: the column's knobs stand where this sound is at its best
				if((ce.instColumnValue(track.inst.columns[v[\ci]], 1) - (v[\made][\knobs][\brightness] ? 0).asFloat).abs > 0.001) { wrong.add([v[\name], \knob]) };
				if(ce.feedbackSounds[\guests].any { |g| g[\slot] == v[\slot] and: { g[\id] == v[\made][\id] } }.not) { wrong.add([v[\name], \id]) } };
			vs = d["pads"].keep(2).collect { |slot| track.inst.bySlot[slot.asSymbol] }; names = { vs.collect { |v| ce.instPadName(v) } }; all = names.value;
			ce.feedbackMessage(\deal, ce.toJSON(ce.jsonEvent(d))); if(names.value != ["stem 0", "stem 1"]) { wrong.add([\dealt, names.value]) };
			ce.instToggle(vs[0]); ce.feedbackStop; if(names.value != ["stem 0", all[1]]) { wrong.add([\playsOn, names.value]) };
			ce.instToggle(vs[0]); if(names.value != all) { wrong.add([\back, names.value]) };
			ce.instToggle(vs[0]); ce.instToggle(vs[0]); if(names.value != all) { wrong.add([\stays, names.value]) };
			all.notEmpty and: { wrong.isEmpty } or: { "  made: %".format(wrong).postln; false } }) };
		if(isRehearsal and: { isMade.not }) {
			// 021 has its own tops knobs (the instrument file's "knobs") and a permanent step grid (seqGrid, seqbank.scd);
			// `wheels` marks it
			var wheels = name == "021-launchpad-awakening", topNames = if(wheels) { ["Brightness", "Space", "Complexity"] } { ["Density", "Variation", "Tone"] };
			var rig = { |raise = true| var ce = loadCe.value, track = ce.loadTrack(file), setup;
				setup = ce.prepare(ScoreStreamPlayer.new, track); ce.patterns; ce.applyStart(track[\start], {});
				if(raise) { faders.(ce, nil, {}) }; [ce, track, setup] };
			var readBar = { |ce, track, slot, bar| var hits = List[];
				16.do { |step| var k = (bar * 16) + step;
					ce.tickLatches(bar);
					track.slotStep(slot, k).do { |n| if(n[\instrument].notNil) {
						// layered sounds of one hit (hats, congas) count once
						var hit = [step + (n[\at] ? 0), n[\midi] ? 0, n[\amp], n[\hold]];
						if(hits.every { |x| x.keep(2) != hit.keep(2) }) { hits.add(hit) } } } };
				hits.asArray };
			var pattern = { |column, slot, density, variation, bars = 1|
				var run = rig.value, ce = run[0], track = run[1];
				if(wheels) {
					ce.setCC(ce.slotCCs(slot)[\k1], density, {}); ce.setCC(ce.slotCCs(slot)[\k2], variation, {}) } {
					ce.setCC(12 + column, density, {}); ce.setCC(20 + column, variation, {}) };
				bars.collect { |bar| readBar.(ce, track, slot, bar) } };
			// 021's side buttons 3-5 are the grid's: the frame's jobs need Shift
			var side = { |ce, n| var cc = ce.lpCC(\side, n), shift = { |v| if(wheels) { ce.lpIn(\cc, ce.lpCC(\top, 5), v) } };
				shift.(127); ce.lpIn(\cc, cc, 127); ce.lpIn(\cc, cc, 0); shift.(0) };
			var sideLed = { |ce, led| var inst = ce.track.inst, was = inst[\shift], out;
				if(wheels) { inst[\shift] = true }; out = ce.instLeds[led]; inst[\shift] = was; out };
			var replies = { |events| events.select { |note| note[\tag] == "metal reply" } };
			check.("% normal start selects its voices and leaves all faders down".format(name), {
				var run = rig.(false), ce = run[0], track = run[1], variants = track.inst.columns.collect { |c| c[\variants] }.flatten;
				var playing = variants.select { |v| ce.instOn(v) }.collect { |v| v[\slot] }.asSet;
				playing == if(wheels) { ['1:1', '1:2', '1:3', '2:7', '1:6', 's:1', 's:2', '1:5', 's:3'] } { ['1:1', '1:4', '1:6'] }.asSet and: { (5..11).every { |cc| ce.val(cc) == 0 } }
					// 021: ghost and sub start at their volume knobs' 10 % and 20 %, low on its third pattern, tops on the fourth
					and: { variants.every { |v| v[\level] == if(wheels) { ce.instVolumeLevel(('1:2': 0.1, '1:3': 0.2)[v[\slot]] ? 0.5) } { 1 } } }
					and: { wheels.not or: { track.mix.muted.includes('1:7').not and: { [1, 2].collect { |n| ce.instUi[\rows][("foundation:" ++ n).asSymbol][0] } == ["4 straight", "16ths"] } } } });
			// Muting is applied at the mixer strip. The event log still records events scheduled on muted strips.
			check.("% score schedules a steady kick, generated hats, and two-pitch bass".format(name), {
				var kick = log.select { |line| line[1] == \s1_1 }.collect(_[0]);
				var bass = log.select { |line| line[1] == \s1_4 }.collect { |line| line[2][\midi] };
				kick.asSet.asArray.sort == (0..15) and: { log.any { |line| line[1] == \s1_6 } }
					and: { bass.every(_.isNumber) and: { bass.asSet.size == 2 } } });
			check.("% the Drums LC cues stem pads and picks up stem Volume without moving the Main mix".format(name), {
				var run = rig.(false), ce = run[0], track = run[1], main = 3101, drums = 3102;
				var cc = ce.slotCCs('1:1'), volume = 'slot.1:1.volume', results = List[], trim, on, labels, other;
				var gain = track.inst.bySlot['1:1'][\gain] ? 1;   // the kick's own trim (db in the instrument file)
				var port = { |n| (name: "LCXL3 % / MIDI Out".format(n), kind: \lc, driver: 'lcxl3-custom') };
				var drum = { |n, value| ce.midiCC(value, n, drums, 0) };
				var near = { |a, b| (a - b).abs < 1e-6 };
				ce.midiPorts[main] = port.(1);
				ce.midiPorts[drums] = port.(2);
				ce.setCC(5, 0.6, {});
				ce.setDrumController(drums);
				labels = ce.uiDevices.detect { |d| d.role == "drums" };
				results.add(labels.id == drums.asString and: { labels.drumBank.keep(3) == if(wheels) { ["kick", "closed hat", "open hat"] } { ["kick", "909 kick", "seq hats"] } });
				results.add(ce.val(5) == 0.6 and: { near.(ce.val(cc[\fader]), 0.6 * gain) });
				drum.(5, 0);
				results.add(ce.patchValues[volume] == 0.5);
				drum.(5, 64); drum.(5, 32);
				trim = ce.patchValues[volume];
				results.add(near.(trim, 32 / 127) and: { near.(ce.val(cc[\fader]), 0.6 * trim * 2 * gain) });
				results.add(ce.val(5) == 0.6 and: { ce.patchValues[if(wheels) { 'slot.1:6.volume' } { 'slot.1:7.volume' }] == 0.5 });
				drum.(13, 64); drum.(13, 120);
				results.add(ce.patchValues['slot.1:1.activity'] > 0.8);
				// the second drum column's button toggles its sound (021: the closed hat, else the 909 kick)
				other = if(wheels) { ce.instVariant(1, 2) } { ce.instVariant(2, 1) };
				on = ce.instOn(other);
				drum.(38, 127); drum.(38, 127); drum.(38, 0);
				results.add(ce.instOn(other) != on and: { ce.instLast(track.inst.columns[0]) === ce.instVariant(1, 1) });
				ce.midiGone(drums);
				results.add(ce.drumPorts.isEmpty and: { ce.patchValues[volume] == trim and: { ce.val(5) == 0.6 } });
				ce.midiPorts[drums] = port.(2); ce.uiPorts;
				results.add(ce.drumRole(drums));
				drum.(5, 127);
				results.add(ce.patchValues[volume] == trim);
				ce.midiGone(main);
				results.add(ce.drumRole(drums).not and: { ce.patchValues[volume] == trim and: { ce.val(5) == 0.6 } });
				drum.(5, 76); drum.(5, 100);
				results.add(near.(ce.val(5), 100 / 127) and: { ce.patchValues[volume] == trim });
				results.every(_.value) or: { results.postln; false }
			});
			check.("% the DAW Drums bank has its own display and feedback values".format(name), {
				var run = rig.(false), ce = run[0], uid = 882, sent = List[], names;
				var out = (noteOn: { }, control: { |o, chan, num, val| sent.add([chan, num, val]) }, sysex: { });
				ce.dawThrottle = 0; ce.dawSysexGap = 0;
				ce.midiPorts[881] = (name: "LCXL3 Main / MIDI Out", kind: \lc, driver: 'lcxl3-custom');
				ce.midiPorts[uid] = (name: "LCXL3 Drums / DAW Out", kind: \lc, driver: 'lcxl3-daw');
				ce.dawStart(uid, "LCXL3 Drums / DAW Out", out);
				ce.midiCC(1, 30, uid, 6);
				ce.setDrumController(uid);
				names = ce.lcDaw[uid][\names];
				(names[5] == "Volume") and: { names[13] == "Activity" } and: { ce.lcDaw[uid][\screen][1] == "drums" }
					and: { sent.includesEqual([15, 13, 64]) }
					and: { ce.midiCC(127, 13, uid, 15); ce.patchValues['slot.1:1.activity'] == 1 }
			});
			check.("% density adds events and preserves anchors in both lanes".format(name), {
				if(wheels) { [[3, '1:4']] } { [[2, '1:6'], [3, '1:4']] }.every { |lane|
					var sparse = pattern.(lane[0], lane[1], 0, 0)[0];
					var motif = pattern.(lane[0], lane[1], 0.5, 0)[0];
					var dense = pattern.(lane[0], lane[1], 1, 0)[0];
					sparse.notEmpty and: { sparse.size < motif.size } and: { motif.size < dense.size }
						and: { sparse.every { |hit| dense.collect(_[0]).includesEqual(hit[0]) } }
				} });
			check.("% kick Activity adds pickups around its anchors".format(name), {
				var run = rig.value, ce = run[0], track = run[1], kick = ce.lpNote(1, 1);
				var base = readBar.(ce, track, '1:1', 0), more, after;
				// 021: the kick's Pulses are the sequencer's, its Activity stays on the Drums LC (the parameter)
				ce.lpIn(\focus, kick, 127);
				if(wheels) { ce.setPatchParam('slot.1:1.activity', 1, {}) } { ce.setCC(14, 1, {}) };
				more = readBar.(ce, track, '1:1', 1);
				if(wheels) { ce.setPatchParam('slot.1:1.activity', 0, {}) } { ce.setCC(14, 0, {}) };
				after = readBar.(ce, track, '1:1', 2);
				(base == after) and: { more.select { |hit| [0, 4, 8, 12].includes(hit[0]) } == base }
					and: { more.collect(_[0]).asSet.asArray.sort == [0, 4, 7, 8, 12, 15] }
			});
			check.("% variation develops a phrase and repeats across identical runs".format(name), {
				var column = if(wheels) { 3 } { 2 }, slot = if(wheels) { '1:4' } { '1:6' };
				var steady = pattern.(column, slot, 0.5, 0, 4), first = pattern.(column, slot, 0.5, 1, 4);
				steady.every { |bar| bar == steady[0] } and: { first != steady }
					and: { first.any { |bar| bar != first[0] } } and: { first == pattern.(column, slot, 0.5, 1, 4) } });
			check.("% held stem uses fixed positions and separates stem Volume from the absolute faders".format(name), {
				var run = rig.(false), ce = run[0], track = run[1], send = {}, hats = ce.instVariant(1, 2);
				var hatCC = ce.slotCCs('1:6'), bassCC = ce.slotCCs('1:4'), pad = ce.lpNote(1, 2), shimmer = ce.lpNote(6, 5);
				var columnTone = ce.val(32), notes = List[], view = { ce.instUi }, originallyOn = ce.instOn(hats);
				var tone = if(wheels) { \k1 } { \k3 };
				ce.setCC(6, 0.6, send); ce.lpHoldSeconds = 0;
				notes.add([14, 22, 30].collect { |cc| view.()[\names][cc] } == topNames);
				ce.lpIn(\note, pad, 127);
				notes.add(view.()[\inst][\edit][\note] == pad and: { ce.instLeds[pad] == if(wheels) { [if(originallyOn) { 3 } { 2 }, 0] } { [ce.instLeds[pad][0], 2] } });
				notes.add(view.()[\inst][\edit][\columns] == (1..8) and: { view.()[\inst][\edit][\page] == "Stem" });
				notes.add([13, 14, 29, 32].collect { |cc| view.()[\names][cc] } == ["Steps", "Pulses", "Volume", "Tone"]);
				notes.add(ce.val(29) == 0.5 and: { ce.val(hatCC[\fader]) == 0.6 });
				ce.setCC(32, 0.21, send); ce.setCC(14, 0.86, send); ce.setCC(29, 0.25, send);
				notes.add(ce.val(hatCC[tone]) == 0.21 and: { ce.performSeqEditValue(track.columns['1:6'], \pulses) == 0.86 });
				notes.add(ce.val(6) == 0.6 and: { ce.val(hatCC[\fader]) == 0.3 });
				ce.setCC(7, 0.43, send); notes.add((ce.val(bassCC[\fader]) - (0.43 * track.inst.bySlot['1:4'][\gain])).abs < 1e-6);
				ce.lpIn(\note, pad, 0);
				notes.add(view.()[\inst][\edit].isNil and: { ce.val(32) == columnTone and: { ce.val(hatCC[tone]) == 0.21 } });
				// 021: the grid's target stays white, and waits with the edited Pulses
				notes.add(ce.instOn(hats) == originallyOn and: { ce.instLeds[pad][1] == if(wheels) { 2 } { 0 } });
				ce.lpIn(\note, shimmer, 127);
				notes.add([31, 34, 35, 29, 30].collect { |cc| view.()[\names][cc] } == ["Pan", "Pan Rate", "Pan Amt", "Volume", "Reverb"]);
				ce.setCC(31, 0.3, send); ce.setCC(34, 0.7, send); ce.setCC(35, 0.4, send);
				notes.add(ce.patchValue(\shimmer, \pan) == 0.3 and: { ce.patchValue(\shimmer, \speed) == 0.7 });
				notes.add(ce.patchValue(\shimmer, \strength) == 0.4 and: { ce.patchValue(\shimmer, \enabled) == 1 });
				ce.lpIn(\cancel, shimmer, 0); ce.lpIn(\note, shimmer, 0);
				notes.add(view.()[\inst][\edit].isNil and: { ce.instOn(ce.instVariant(6, 5)).not });
				ce.lpHoldSeconds = 10;
				ce.lpIn(\note, pad, 127); ce.lpIn(\note, pad, 0);
				notes.add(ce.instOn(hats) != originallyOn and: { view.()[\inst][\edit].isNil });
				notes.every(_.value) or: { notes.postln; false } });
			check.("% column controls keep their mix while right-click edits only the chosen stem".format(name), {
				var run = rig.(false), ce = run[0], tick = ce.lpNote(4, 6), metal = ce.lpNote(5, 6), results = List[];
				var tap = { |n| ce.lpIn(\note, n, 127); ce.lpIn(\note, n, 0) };
				// without the two pads' own gains (the instrument file's db)
				var gain = { |n| run[1].inst.byPad[n][\gain] };
				var trim = { ((ce.instPadGain(40) / gain.(40)) / (ce.instPadGain(41) / gain.(41))).round(1e-6) };
				ce.lpHoldSeconds = 10;
				ce.setCC(10, 0.4, {}); tap.(tick); tap.(metal);
				results.add(ce.instOn(ce.instVariant(4, 6)) and: { ce.instOn(ce.instVariant(5, 6)) });
				results.add(ce.val(10) == 0.4 and: { trim.() == 1 });
				results.add(ce.instUi[\names][18] == "Density");
				ce.setCC(18, 0.4, {});
				results.add(ce.lkPadValue(40, 2) == 0.4 and: { ce.lkPadValue(41, 2) == 0.4 });
				ce.lpIn(\focus, tick, 127);
				results.add(ce.instUi[\names][14] == "Activity" and: { ce.instUi[\names][29] == "Volume" });
				ce.setCC(14, 0.8, {}); ce.setCC(29, 0.25, {}); ce.lpIn(\focus, tick, 127);
				results.add(ce.lkPadValue(40, 2) == 0.8 and: { ce.lkPadValue(41, 2) == 0.4 });
				results.add(ce.val(18) == 0.4 and: { ce.val(10) == 0.4 and: { trim.() == 0.5 } });
				results.add(ce.snapshot[\start][\lkPads][40.asSymbol][2.asSymbol] == 0.8);
				results.add(ce.instOn(ce.instVariant(4, 6)) and: { ce.instOn(ce.instVariant(5, 6)) });
				results.every(_.value) or: { results.postln; false } });
			if(wheels.not) { check.("% Seq edits steps and recalls or captures a bar while leaving the stem pads playable and the knobs fixed".format(name), {
				var run = rig.value, ce = run[0], track = run[1], bass = track.columns['1:4'], slot = '1:4';
				var tap = { |kind, number| ce.lpIn(kind, number, 127); ce.lpIn(kind, number, 0) };
				var note = ce.lpNote(7, 1), stemNote = ce.lpNote(1, 3), hat = ce.lpNote(1, 2), kick = ce.lpNote(1, 1);
				var sound, seq, initial, changed, captured, fresh, saved;
				var results = List[];
				ce.lpHoldSeconds = 10;
				initial = readBar.(ce, track, slot, 0);
				ce.lpIn(\focus, stemNote, 127);
				sound = ce.instUi[\names].copy;
				tap.(\cc, 94); seq = ce.instUi[\names].copy;
				results.add(ce.instSeqMode and: { ce.instUi[\inst][\edit][\note] == stemNote });
				results.add(((13..36) ++ (5..11)).every { |cc| sound[cc] == seq[cc] });
				results.add(seq[18] == "Time" and: { seq[23] == "Gate" });
				results.add(ce.instLeds[stemNote][1] == 2 and: { ce.instLeds[hat][1] == 0 });
				tap.(\note, kick);
				results.add(ce.instOn(ce.instVariant(1, 1)).not and: { ce.instLeds[stemNote][1] == 2 });
				tap.(\note, note); ce.setCC(23, 0.25, {});
				results.add(ce.val(7) == 1);
				ce.lpIn(\cc, 95, 127);
				results.add(ce.instUi[\names][14] == "Rotate" and: { ce.instUi[\names][21] == "Chance" });
				ce.lpIn(\cc, 95, 0);
				results.add(ce.instUi[\names][14] == "Pulses");
				changed = readBar.(ce, track, slot, 1);
				results.add(changed.size > initial.size and: { changed[0][0] == 0 });
				results.add(changed.last[3] < initial.last[3]);
				ce.setCC(15, 1, {});
				results.add(ce.instSeqView[\pending] == 3);
				tap.(\cc, 96);
				captured = readBar.(ce, track, slot, 2);
				results.add(captured == changed and: { ce.instSeqView[\variation] == 3 });
				ce.setCC(29, 0.25, {});
				saved = ce.jsonEvent(ce.toJSON(ce.snapshot[\start]).parseJSON);
				fresh = rig.value;
				fresh[0].applyStart(saved, {});
				results.add(fresh[0].patchValues['slot.1:4.volume'] == 0.25);
				results.add(readBar.(fresh[0], fresh[1], slot, 0) == captured);
				ce.lpHoldSeconds = 0;
				tap.(\note, hat);
				results.add(ce.instSeqView[\name] == "seq hats" and: { ce.instLeds[hat][1] == 2 }
					and: { ce.instLeds[stemNote][1] == 0 });
				tap.(\cc, 94);
				results.add(ce.instSeqMode.not and: { ce.instUi[\inst][\edit][\page] == "Stem" });
				results.every(_.value) or: { results.postln; false } }) };
			check.("% borrowed column 8 keeps global controls and saves their real values".format(name), {
				var run = rig.(false), ce = run[0], saved, fresh;
				ce.setCC(20, 0.31, {});
				ce.lpIn(\focus, ce.lpNote(1, 3), 127);
				ce.setCC(20, 0.93, {});
				saved = ce.jsonEvent(ce.toJSON(ce.snapshot[\start]).parseJSON);
				fresh = rig.(false);
				fresh[0].applyStart(saved, {});
				ce.lpIn(\focus, ce.lpNote(1, 3), 127);
				(ce.val(20) == 0.31) and: { fresh[0].val(20) == 0.31 }
			});
			check.("% Pulses and Division shape the sequence while the transport stays put".format(name), {
				var run = rig.value, ce = run[0], track = run[1], quarter, eighth, firstHalf, secondHalf;
				// 021: an edit plays once it is sent
				var apply = { if(wheels) { [127, 0].do { |v| ce.lpIn(\cc, ce.lpCC(\side, 3), v) } } };
				ce.lpIn(\focus, ce.lpNote(1, 2), 127);
				ce.setCC(14, 0.25, {}); apply.value; // four pulses across sixteen steps
				quarter = readBar.(ce, track, '1:6', 0).collect { |hit| hit[0].floor.asInteger };
				ce.setCC(16, 0.75, {}); apply.value; // a thirty-second per logical step
				eighth = readBar.(ce, track, '1:6', 1).collect { |hit| hit[0].floor.asInteger };
				ce.setCC(14, 3 / 16, {}); ce.setCC(16, 0.25, {}); apply.value;
				firstHalf = readBar.(ce, track, '1:6', 2).collect { |hit| hit[0].floor.asInteger };
				ce.performSeqAction(track.columns['1:6'], \toggle);
				secondHalf = readBar.(ce, track, '1:6', 3).collect { |hit| hit[0].floor.asInteger };
				quarter == [0, 4, 8, 12] and: { eighth == [0, 2, 4, 6, 8, 10, 12, 14] }
					and: { firstHalf == [0, 12] and: { secondHalf == [6] } }
			});
			if(wheels.not) { check.("% row 7 queues freeze, release, and hold-to-reset at bar lines".format(name), {
				var run = rig.value, ce = run[0], track = run[1], slot = '1:4', bass = track.columns[slot];
				var pad = ce.lpNote(7, 3), live = ce.instLeds[pad], tap = { ce.lpIn(\note, pad, 127); ce.lpIn(\note, pad, 0) };
				var results = List[], base, frozen, changed, reset;
				// 021: Brightness, Complexity (the seq bass's Density); its Variation is on the held pad only
				var density = if(wheels) { 23 } { 15 }, variation = if(wheels) { ce.slotCCs(slot)[\k2] } { 23 }, tone = if(wheels) { 15 } { 31 };
				ce.lpHoldSeconds = 10;
				ce.lpIn(\note, pad, 127); ce.lpIn(\cancel, pad, 0); ce.lpIn(\note, pad, 0);
				results.add(ce.performSeqStatus(bass) == \live); results.add(ce.instLeds[pad] == live);
				ce.setCC(density, 0.5, {}); ce.setCC(variation, 0, {}); ce.setCC(tone, 0.7, {});
				base = readBar.(ce, track, slot, 0);
				tap.value; results.add(ce.performSeqStatus(bass) == \freezePending);
				results.add(ce.instLeds[pad] != live);
				ce.setCC(density, 1, {});
				frozen = readBar.(ce, track, slot, 1); results.add(ce.performSeqStatus(bass) == \frozen);
				results.add(frozen == base); results.add(readBar.(ce, track, slot, 2) == base);
				tap.value; results.add(ce.performSeqStatus(bass) == \releasePending);
				changed = readBar.(ce, track, slot, 3); results.add(ce.performSeqStatus(bass) == \live);
				results.add(changed.size > base.size);
				ce.lpHoldSeconds = -1; tap.value; results.add(ce.performSeqStatus(bass) == \resetPending);
				reset = readBar.(ce, track, slot, 4); results.add(ce.performSeqStatus(bass) == \live);
				results.add(reset == base); results.add((ce.val(tone) - 0.7).abs < 1e-6);
				results.add(ce.val(7) == 1); results.add(ce.instLeds[pad] == live);
				results.every(_.value) or: { "  row 7: %".format(results).postln; false } }) };
			if(wheels.not) { check.("% hats Shape page queues Euclidean steps, pulses, and rotation and preserves Freeze".format(name), {
				var run = rig.value, ce = run[0], track = run[1], slot = '1:6', hats = track.columns[slot];
				var tap = { |row| var pad = ce.lpNote(row, 2); ce.lpIn(\note, pad, 127); ce.lpIn(\note, pad, 0) };
				var results = List[], authored, five, steps, gaps, edited, released, kick;
				ce.lpHoldSeconds = 10;
				authored = readBar.(ce, track, slot, 0);
				tap.(8); results.add(ce.performSeqShapeStatus(hats) == \shapePending);
				five = readBar.(ce, track, slot, 1);
				steps = five.collect { |hit| hit[0].round.asInteger };
				gaps = steps.collect { |step, i| (steps.wrapAt(i + 1) - step) % 16 };
				results.add(steps.size == 5 and: { gaps.sort == [3, 3, 3, 3, 4] });
				results.add(ce.performSeqShapeStatus(hats) == \shape);
				results.add(ce.performSeqShapeValues(hats) == [16, 5, 0]);
				results.add([14, 22, 30].collect { |cc| ce.instUi[\names][cc] } == ["Steps", "Pulses", "Rotate"]);
				ce.setCC(14, 7/15, {}); ce.setCC(22, 4/16, {}); ce.setCC(30, 1/15, {});
				results.add(ce.performSeqShapeStatus(hats) == \shapeEditPending);
				edited = readBar.(ce, track, slot, 2);
				results.add(ce.performSeqShapeValues(hats) == [8, 4, 1]);
				results.add(edited.collect(_[0]) == [1, 3, 5, 7, 9, 11, 13, 15]);
				tap.(7); results.add(ce.performSeqStatus(hats) == \freezePending);
				results.add(readBar.(ce, track, slot, 3) == edited);
				ce.setCC(22, 2/16, {}); results.add(readBar.(ce, track, slot, 4) == edited);
				tap.(7); released = readBar.(ce, track, slot, 5);
				results.add(ce.performSeqStatus(hats) == \live); results.add(released.size == 4);
				kick = readBar.(ce, track, '1:1', 5);
				results.add(kick.collect(_[0]).asSet.asArray.sort == [0, 4, 8, 12]);
				tap.(8); results.add(ce.performSeqShapeStatus(hats) == \authoredPending);
				results.add(readBar.(ce, track, slot, 6) == authored);
				results.add([14, 22, 30].collect { |cc| ce.instUi[\names][cc] } == topNames);
				results.every(_.value) or: { "  Shape: %".format(results).postln; false } }) };
			check.("% Ticks schedule bounded Metal replies on the next 16th".format(name), {
				var events = { |depth, enabled, muteAt, level = 0.3, pattern = 1|
					var run = rig.(false), ce = run[0], track = run[1], lk = track.stems.detect { |s| s[\name] == \lk };
					ce.setCC(10, 0.5, {}); ce.lkPadTap(40, 1); ce.lkPadTap(41, 1); ce.setCC(406, depth, {});
					ce.setCC(414, level, {}); ce.setCC(415, pattern, {});
					if(enabled) { side.(ce, 3) };
					96.collect { |k|
						if(k == muteAt) { ce.lkToggle(40, false) };
						lk[\notes].(k).select { |note| note[\instrument].notNil }.asArray
					} };
				var signature = { |steps| steps.collect { |step| step.collect { |note|
					[note[\tag], note[\lane], note[\at], note[\amp], note[\post]] } } };
				var off = events.(1, false), dry = events.(0, true), coupled = events.(1, true), muted, loud;
				var steps = (0..95).select { |k| replies.(coupled[k]).notEmpty };
				var sources = (0..95).select { |k| off[k].any { |note| note[\lane] == \n40 } };
				muted = events.(1, true, steps.first);
				loud = events.(1, true, nil, 1, 0);
				sources.notEmpty and: { steps.size >= 2 } and: { signature.(off) == signature.(dry) }
					and: { off.every { |step| replies.(step).isEmpty } }
					and: { steps.every { |k| sources.includes(k - 1) and: { replies.(coupled[k]).size == 1 } } }
					and: { steps.drop(1).every { |k, i| (k - steps[i]) >= 4 } }
					and: { muted.drop(steps.first).every { |step| replies.(step).isEmpty } }
					and: { loud.every { |step| step.every { |note| note[\tag] != "metal" } } }
					and: { steps.every { |k| replies.(loud[k])[0][\post] > replies.(coupled[k])[0][\post] } } });
			check.("% offline score schedules the enabled Metal route".format(name), {
				var score = play.(file, 8, [[0, { var ce = ~lastCe;
					ce.lkPadTap(40, 1); ce.lkPadTap(41, 1); ce.setCC(406, 1, {}); side.(ce, 3) }]], true);
				var metal = score.select { |line| line[1] == \lk and: { line[2][\tag] == "metal reply" } };
				metal.notEmpty and: { metal.every { |line| (line[0] * 4).round == (line[0] * 4) } } });
			check.("% Sea Wind uses a continuous LFO bus local to the rehearsal patch".format(name), {
				var run = rig.(false), ce = run[0], track = run[1], bus = ce.mapBus[\textureSeaLfo];
				var init = run[2].detect { |m| m[0] == \s_new and: { m[1] == \ce_map_textureSeaLfo } };
				var def = SynthDescLib.global.at(\ce_map_textureSeaLfo).def, states = List[], wetEvents;
				var frame = track[\frame], state = { frame[\lpTexture].(frame, track) };
				var sea = { |k| track.slotStep('b:1', k).select { |n| [\sea, \gust].includes(n[\lane]) } };
				var target = ce.lpNote(2, 7);
				states.add(state.()[\lfo] == false); states.add(state.()[\couple] == false);
				ce.lpIn(\note, target, 127); ce.lpIn(\note, target, 0); ce.setCC(11, 0.8, {}); ce.setCC(35, 0.5, {});
				side.(ce, 7); states.add(state.()[\lfo] == true);
				ce.setCC(407, 0, {}); states.add(state.()[\lfoDepth] == 0);
				ce.setCC(407, 1, {}); ce.setCC(408, 1, {});
				states.add(state.()[\lfoDepth] == 1); states.add(state.()[\lfoRate] == 1);
				wetEvents = (0..31).collect(sea).flatten;
				side.(ce, 7); states.add(state.()[\lfo] == false);
				states.every(_.value) and: { bus.notNil and: { init[4] == ce.groups.ctl and: { init.last == bus } } }
					and: { def.children.any { |ugen| ugen.isKindOf(LFTri) and: { ugen.rate == \control } } }
					and: { wetEvents.collect { |n| n[\lane] }.asSet == Set[\sea, \gust] }
					and: { wetEvents.every { |n| n[\cutMod] == ("c" ++ bus).asSymbol
						and: { n[\tone] == ("c" ++ (ce.mapBus[\tone] ? ce.toneBus)).asSymbol } } } });
			check.("% Shimmer has an independent continuous pan control".format(name), {
				var run = rig.(false), ce = run[0], track = run[1], bus = ce.mapBus[\textureShimmerPan];
				var strip = { |lane| run[2].detect { |m| m[0] == \s_new and: { m[2] == ce.stripNode[\lk][lane] } } };
				var shimmer = strip.(\n46), drone = strip.(\n45), pan = shimmer.indexOf(\sPan);
				var def = SynthDescLib.global.at(\ce_map_textureShimmerPan).def;
				var view = { track[\lpView].(track) }, led = ce.lpCC(\side, 5), before = sideLed.(ce, led);
				var results = List[view.()[\side][4] == if(wheels) { "cancel" } { "pan" }, view.()[\texture][\pan] == false];
				side.(ce, 5); results.add(view.()[\texture][\pan] == true and: { sideLed.(ce, led) != before });
				ce.setCC(411, 0.25, {}); ce.setCC(412, 0.75, {});
				results.add(view.()[\texture][\panDepth] == 0.25 and: { view.()[\texture][\panRate] == 0.75 });
				results.add(view.()[\texture][\lfo] == false);
				side.(ce, 5); results.add(view.()[\texture][\pan] == false and: { sideLed.(ce, led) == before });
				results.every(_.value) and: { bus.notNil and: { pan.notNil and: { shimmer[pan + 1] == ("c" ++ bus).asSymbol } } }
					and: { drone.includes(\sPan).not }
					and: { def.children.any { |ugen| ugen.isKindOf(SinOsc) and: { ugen.rate == \control } } } });
			check.("% the Mod rows select an LFO and independently bypass signed routes".format(name), {
				var run = rig.(false), ce = run[0], track = run[1], led = ce.lpCC(\side, 4), off = sideLed.(ce, led);
				var wind = ce.stripNode[\lk][\n49], shimmer = ce.stripNode[\lk][\n46], sent = List[];
				var tap = { |row, col| var note = ce.lpNote(row, col);
					ce.lpIn(\note, note, 127); ce.lpIn(\note, note, 0) };
				var top = { |n| ce.lpIn(\cc, ce.lpCC(\top, n), 127); ce.lpIn(\cc, ce.lpCC(\top, n), 0) };
				var send = { |msg| sent.add(msg) }, checks = List[];
				var init = { |node| run[2].detect { |m| m[0] == \s_new and: { m[2] == node } } };
				checks.add(init.(wind)[1] == \ce_banked_strip and: { init.(shimmer)[1] == \ce_banked_strip });
				checks.add(init.(wind).last == init.(shimmer).last and: { init.(wind).last == ce.lfoBank[\bus] });
				top.(3); checks.add(track[\lpView].(track)[\mod] == true);
				tap.(7, 2); checks.add(ce.lfoBank[\selected] == 1);
				ce.setCC(13, 1, send); checks.add(ce.bankValue(1, \shape) == 1 and: { ce.bankValue(0, \shape) == 0 });
				tap.(7, 1); tap.(8, 1); tap.(8, 2);
				checks.add(ce.bankWeights(\wind, \pan) == [0.4, 0, 0, 0]);
				checks.add(ce.bankWeights(\shimmer, \pan) == [-0.25, 0, 0, 0]);
				checks.add(sideLed.(ce, led) != off);
				tap.(8, 1); checks.add(ce.bankWeights(\wind, \pan) == [0, 0, 0, 0]);
				checks.add(ce.bankWeights(\shimmer, \pan) == [-0.25, 0, 0, 0] and: { sideLed.(ce, led) == off });
				ce.act(\lforoute, [1, 0, "wind", "intensity", 0.75, 1], send);
				checks.add(sent.last == [\n_setn, wind, \bankIntensity, 4, 0, 0.5, 0, 0]);
				ce.act(\lforoute, [1, 0, "", "pan", 0.5, 0], send);
				checks.add(sent.last == [\n_setn, wind, \bankIntensity, 4, 0, 0, 0, 0]);
				ce.act(\param, ["lfo-1.clock", 1], send);
				ce.act(\param, ["lfo-1.speed", 2/6], send);
				checks.add((ce.bankHz(0) - (track.bpm / 240)).abs < 0.001);
				top.(3);
				ce.lpIn(\focus, ce.lpNote(1, 2), 127);
				if(wheels.not) {
					top.(2); checks.add(ce.performSeqStatus(track.columns['1:6']) == \freezePending);
					top.(2); checks.add(ce.performSeqStatus(track.columns['1:6']) == \live) };
				checks.every(_.value) or: { checks.postln; false } });

			check.("% an event-rate LFO changes texture onsets while the kick clock holds".format(name), {
				var events = { |modulate| play.(file, 8, [[0, {
					var ce = ~lastCe, send = {};
					ce.lkPadTap(49, 1);
					ce.setCC(11, 0.8, send);
					if(modulate) {
						ce.act(\lforoute, [0, 0, "wind", "events", 1, 1], send) }
				}]], true) };
				var dry = events.(false), wet = events.(true), kickTimes, texture;
				kickTimes = { |log| log.select { |line| line[1] == \s1_1 }.collect(_[0]) };
				texture = { |log| log.count { |line| line[1] == \lk } };
				(kickTimes.(dry).size >= 16) and: { kickTimes.(dry) == kickTimes.(wet) }
					and: { (texture.(wet) > 0) and: { texture.(wet) < texture.(dry) } } });

			check.("% free-running Drift can be patched to Ticks and Metal pan".format(name), {
				var run = rig.(false), ce = run[0], track = run[1], led = ce.lpCC(\side, 6), off = ce.instLeds[led];
				var strips = [\n40, \n41].collect { |lane| run[2].detect { |m| m[0] == \s_new and: { m[2] == ce.stripNode[\lk][lane] } } };
				var maps = [\textureTicksPan, \textureMetalPan].collect { |key| ce.mapBus[key] };
				var results = List[track[\lpView].(track)[\side][5] == "drift"];
				side.(ce, 6); results.add(ce.val(418) == 1 and: { ce.instLeds[led] != off });
				ce.setCC(418, 1/3, {}); results.add(ce.instLeds[led] != off);
				side.(ce, 6); results.add(ce.val(418) == 0 and: { ce.instLeds[led] == off });
				results.every(_.value) and: { strips.every { |m, i| m[m.indexOf(\sPan) + 1] == ("c" ++ maps[i]).asSymbol } } });
			// 021: the permanent step grid, its pattern bank, and the two drum columns' buttons
			if(wheels) {
				var tapPad = { |ce, row, col| var n = ce.lpNote(row, col); ce.lpIn(\note, n, 127); ce.lpIn(\note, n, 0) };
				var top = { |ce, n, v| ce.lpIn(\cc, ce.lpCC(\top, n), v) };
				var press = { |ce, n| top.(ce, n, 127); top.(ce, n, 0) };
				var sidePress = { |ce, n| [127, 0].do { |v| ce.lpIn(\cc, ce.lpCC(\side, n), v) } };
				// the side buttons: what the grid shows plays from the next bar; every active change; cancel; a new pattern
				var apply = { |ce| sidePress.(ce, 3) }, applyAll = { |ce| sidePress.(ce, 4) };
				var cancel = { |ce| sidePress.(ce, 5) }, store = { |ce| sidePress.(ce, 8) };
				var sideLight = { |ce, n| ce.instLeds[ce.lpCC(\side, n)][1] };
				// ▲ (1) or ▼ (2) shows a pattern, Send plays it
				var pick = { |ce, n| press.(ce, n); apply.(ce) };
				// Shift + tap: the grid's target without switching the sound
				var aim = { |ce, row, col| top.(ce, 5, 127); tapPad.(ce, row, col); top.(ce, 5, 0) };
				var steps = { |ce, track, slot, bar| readBar.(ce, track, slot, bar).collect { |h| h[0].floor.asInteger }.asSet.asArray.sort };
				var near = { |a, b| (a - b).abs < 1e-4 };
				var bankFile = PathName.tmp +/+ "ce-test-patterns-%.json".format(Date.getDate.rawSeconds.asInteger);
				var asStarted = { var ce = loadCe.value, track;
					ce[\seqBankFile] = bankFile; track = ce.loadTrack(file);
					ce.prepare(ScoreStreamPlayer.new, track); ce.patterns; ce.applyStart(track[\start], {});
					faders.(ce, nil, {}); ce.lpHoldSeconds = 10; [ce, track] };
				// the state most checks begin with, whatever the track's own start is: kick, hats, shaker and seq bass on, low and tops on their first patterns
				var banked = { var run = asStarted.value, ce = run[0], inst = run[1].inst;
					inst.columns.do { |c| c[\variants].do { |v|
						if(ce.instOn(v) != ['1:1', '1:4', '1:6', 's:1', 's:2'].includes(v[\slot])) { ce.instToggle(v) } } };
					inst.columns.keep(2).do { |c| c[\startSet] = 1 }; ce.instSetsStart;
					['1:2', '1:3'].do { |slot| ce.setPatchParam(("slot." ++ slot ++ ".volume").asSymbol, 0.8, {}) };
					run };
				check.("% the grid follows the pad tapped last and shows its steps on rows 7 and 8".format(name), {
					var run = banked.value, ce = run[0], track = run[1], results = List[], leds, on;
					var lit = { |want| var l = ce.instLeds; (0..15).select { |i|
						l[ce.lpNote((i div: 8) + 7, (i % 8) + 1)][0] == ce.instColours[want][1] } };
					results.add(ce.instTarget[\name] == "kick" and: { lit.(0) == [0, 4, 8, 12] });
					on = ce.instOn(ce.instVariant(1, 2));
					aim.(ce, 1, 2);
					results.add(ce.instTarget[\name] == "closed hat" and: { ce.instOn(ce.instVariant(1, 2)) == on });
					tapPad.(ce, 2, 2);
					results.add(ce.instTarget[\name] == "open hat" and: { lit.(1) == [2, 6, 10, 14] });
					results.add(ce.instLeds[ce.lpNote(2, 2)] == [if(ce.instOn(ce.instVariant(2, 2))) { 3 } { 2 }, 0]);
					// a sound without a sequencer shows what it last played; a tap on a step changes nothing
					aim.(ce, 4, 1); steps.(ce, track, '2:7', 0); tapPad.(ce, 7, 1);
					results.add(ce.instGridView[\editable] == false and: { ce.instGridView[\steps][1] == true });
					// the running light: on a connected Launchpad, one step further every 16th
					aim.(ce, 1, 1); ce.lpOuts = (1: (noteOn: { }, control: { }, sysex: { }));
					ce.instGridTick(track, 5); ce.lpPaint;
					on = ce.lpLit[ce.lpNote(7, 6)]; ce.instGridTick(track, 6); ce.lpPaint;
					results.add(on[0] == 2 and: { ce.lpLit[ce.lpNote(7, 7)][0] == 2 } and: { ce.lpLit[ce.lpNote(7, 6)] != on });
					ce.lpOuts = ();
					results.every(_.value) or: { "  grid: %".format(results).postln; false } });
				check.("% an edited pattern is stored as a new one, survives a reload and leaves the original".format(name), {
					var run, ce, track, results = List[], base, edited, again, capture, pattern;
					File.delete(bankFile);
					run = banked.value; ce = run[0]; track = run[1];
					capture = { store.(ce) };
					base = steps.(ce, track, '1:1', 0);
					tapPad.(ce, 7, 2); apply.(ce);
					edited = steps.(ce, track, '1:1', 1);
					results.add(base == [0, 4, 8, 12] and: { edited == [0, 1, 4, 8, 12] });
					results.add(ce.instGridView[\dirty] and: { sideLight.(ce, 8) == 1 });
					// the track's own pattern is never overwritten
					top.(ce, 5, 127); capture.value; top.(ce, 5, 0);
					results.add(ce.instGridView[\dirty] and: { File.exists(bankFile).not });
					capture.value;
					results.add(ce.instGridView[\variation] == 1 and: { ce.instGridView[\dirty].not } and: { File.exists(bankFile) });
					pick.(ce, 2);
					results.add(steps.(ce, track, '1:1', 2) == base);
					pick.(ce, 1);
					results.add(steps.(ce, track, '1:1', 3) == edited);
					// cancel drops an edit
					tapPad.(ce, 7, 4); cancel.(ce);
					results.add(ce.instGridView[\dirty].not and: { steps.(ce, track, '1:1', 4) == edited });
					// your own pattern: Shift + Store overwrites it
					tapPad.(ce, 7, 4); apply.(ce); top.(ce, 5, 127); capture.value; top.(ce, 5, 0);
					results.add(ce.instGridView[\variation] == 1 and: { ce.instGridView[\dirty].not });
					run = banked.value; ce = run[0]; track = run[1];
					results.add(steps.(ce, track, '1:1', 0) == base);
					pick.(ce, 1);
					again = steps.(ce, track, '1:1', 1);
					results.add(again == [0, 1, 3, 4, 8, 12]);
					File.delete(bankFile);
					results.every(_.value) or: { "  bank: % % %".format(results, edited, again).postln; false } });
				check.("% Suggest shows four patterns, Send plays one, Store keeps it".format(name), {
					var run, ce, track, results = List[], base, home, first, seen, kept, places;
					File.delete(bankFile);
					run = banked.value; ce = run[0]; track = run[1];
					aim.(ce, 4, 2); press.(ce, 7);   // the clap has no sequencer
					results.add(ce.instGridView[\pending].isNil and: { track[\lpView].(track)[\top][6] == "" });
					aim.(ce, 3, 2);
					results.add(track[\lpView].(track)[\top][6] == "suggest" and: { ce.instLeds[ce.lpCC(\top, 7)].notNil });
					base = steps.(ce, track, 's:2', 0); home = ce.instGridView[\variation];
					press.(ce, 7);
					// only shown: the old pattern plays on and nothing is stored
					results.add(ce.instGridView[\browsing] == 16 and: { steps.(ce, track, 's:2', 1) == base });
					seen = 4.collect { var shown = ce.suggestBar(ce.performSeqPreview(track.backing['s:2'], \shaker)); press.(ce, 1); shown };
					results.add(seen.every { |x, i| seen.every { |y, j| i == j or: { ce.suggestDistance(x, y) > 0 } } });
					results.add(seen.every { |x| x.count(_.notNil) >= 2 } and: { ce.instGridView[\browsing] == 16 });
					// Suggest again: back to the pattern that plays
					press.(ce, 7); results.add(ce.instGridView[\browsing].isNil and: { steps.(ce, track, 's:2', 2) == base });
					// Send plays it, from the next bar
					press.(ce, 7); apply.(ce);
					first = steps.(ce, track, 's:2', 3);
					results.add(ce.instGridView[\variation] == 16 and: { ce.instGridView[\browsing].isNil } and: { ce.instGridView[\dirty] });
					results.add(ce.seqBankUsed(track.backing['s:2']).size == 4 and: { File.exists(bankFile).not });
					// a saved track state names the stored pattern, not the suggestion
					results.add(ce.seqBankSnapshot(track.backing['s:2'])[\selected] == home);
					// four more while a suggestion plays: it plays on
					press.(ce, 7); results.add(ce.instGridView[\browsing] == home);
					press.(ce, 7); results.add(ce.instGridView[\browsing] == 20 and: { steps.(ce, track, 's:2', 4) == first });
					cancel.(ce);
					results.add(ce.instGridView[\browsing].isNil and: { steps.(ce, track, 's:2', 5) == first });
					// Store keeps what plays
					store.(ce); places = ce.seqBankUsed(track.backing['s:2']);
					results.add(places == [0, 1, 2, 3, 4] and: { ce.instGridView[\variation] == 4 } and: { ce.instGridView[\dirty].not });
					results.add(steps.(ce, track, 's:2', 6) == first);
					run = banked.value; ce = run[0]; track = run[1];
					aim.(ce, 3, 2); 2.do { pick.(ce, 1) }; kept = steps.(ce, track, 's:2', 1);
					results.add(kept == first);
					File.delete(bankFile);
					results.every(_.value) or: { "  suggest: % % % %".format(results, places, first, kept).postln; false } });
				check.("% pattern feedback: the column goes off, its pads play the dealt patterns alone or together, closing gives them back".format(name), {
					var rounds = File.readAllString(root +/+ "tools/sc-test/feedback-items.json").parseJSON, wrong = List[], bar = 0, stored;
					var run, ce, track, pad, view, deal, heard, tops, silent;
					File.delete(bankFile);
					run = banked.value; ce = run[0]; track = run[1]; ce.lcFeedback = false;
					view = { ce.feedbackView }; pad = { |v, i| tapPad.(ce, i + 1, v[\ci] + 1) };
					deal = { |r, id| ce.feedbackDeal("{\"round\":\"%\",\"slot\":\"%\",\"items\":%}".format(id, r["slot"], ce.toJSON(ce.jsonEvent(r["items"])))) };
					silent = { |n| track.inst.columns[n - 1][\variants].every { |x| ce.instOn(x).not } };
					// the steps heard in two bars from the next one on
					heard = { |v| var out = List[]; bar = bar + 2;
						32.do { |i| var k = (bar * 16) + i; if(k % 16 == 0) { ce.tickLatches((k / 16).floor) }; ce.instGridTick(track, k);
							if(track.slotStep(v[\slot], k).any { |n| n[\instrument].notNil and: { (n[\amp] ? 0) > 0.001 } }) { out.add(i) } };
						out };
					rounds.do { |r| var v = track.inst.bySlot[r["slot"].asSymbol], names, form = r["form"], played, both;
						var fits = { |want, what| var steps = want.asSet.asArray.sort;
							case
							{ form == "answer" } { steps = steps + 16; if(played.includesAll(steps).not) { wrong.add([v[\name], what, steps, played]) } }
							// a stab may leave a bar out (Vanish)
							{ form == "stab" } { if(played.isEmpty or: { steps.includesAll(played).not }) { wrong.add([v[\name], what, steps, played]) } }
							{ if(r["steps"].flatten.every { |x| x.asInteger < 16 }) { steps = steps ++ (steps + 16) };
								if(played.asArray != steps) { wrong.add([v[\name], what, steps, played]) } } };
						var steps = r["steps"].collect { |x| x.collect(_.asInteger) };
						// a bass at half Complexity, as the track starts it
						if(v[\ci] == 2) { ce.setCC(23, 0.5, {}, true) };
						names = track.lpView(track)[\columns][v[\ci]][\variants];
						if(ce.instOn(v).not) { ce.instToggle(v) };
						deal.(r, "r1");
						if(track.lpView(track)[\columns][v[\ci]][\variants] != ["take 0", "take 1"]) { wrong.add([v[\name], \names]) };
						if(silent.(v[\ci] + 1).not) { wrong.add([v[\name], \silent]) };
						// one at a time
						ce.feedbackMessage(\together, 0);
						2.do { |i| pad.(v, i); played = heard.(v); fits.(steps[i], i);
							if(view.value[\playing] != [i] or: { ce.instOn(v).not }) { wrong.add([v[\name], \playing, i, view.value]) } };
						// the column's Complexity knob: more hits towards the top, a bass fewer towards 0
						if([2, 3].includes(v[\ci])) { var cc = 21 + v[\ci], was = played.size, start = ce.val(cc);
							ce.setCC(cc, 1, {}, true); if(heard.(v).size <= was) { wrong.add([v[\name], \busier]) };
							if(v[\ci] == 2) { ce.setCC(cc, 0, {}, true); if(heard.(v).size >= was) { wrong.add([v[\name], \sparser]) } };
							ce.setCC(cc, start, {}, true) };
						// together: both patterns' steps, the new one from the next bar; taken out again
						ce.feedbackMessage(\together, 1); pad.(v, 0);
						if(view.value[\playing] != [1] or: { view.value[\next] != [0, 1] }) { wrong.add([v[\name], \next, view.value]) };
						played = heard.(v); fits.(steps.flatten, \both);
						if(view.value[\playing] != [0, 1]) { wrong.add([v[\name], \both, view.value]) };
						pad.(v, 1); played = heard.(v); fits.(steps[0], \out);
						// the last one taken out switches the sound off
						pad.(v, 0); if(ce.instOn(v) or: { view.value[\playing].notEmpty }) { wrong.add([v[\name], \off]) };
						ce.feedbackMessage(\play, 1); played = heard.(v); fits.(steps.flatten, \all);
						// the next six start silent
						deal.(r, "r2");
						if(ce.instOn(v) or: { view.value[\round] != "r2" } or: { view.value[\playing].notEmpty }) { wrong.add([v[\name], \round, view.value]) };
						ce.feedbackMessage(\play, 1); ce.feedbackMessage(\play, 0); if(ce.instOn(v)) { wrong.add([v[\name], \allOff]) };
						ce.feedbackStop;
						if(track.lpView(track)[\columns][v[\ci]][\variants] != names or: { view.value.notNil }) { wrong.add([v[\name], \closed]) } };
					// a whole column: each sound keeps its pad, and they play together
					tops = rounds.select { |r| ["1:6", "s:1", "s:2"].includesEqual(r["slot"]) };
					ce.feedbackDeal("{\"round\":\"c1\",\"items\":%}".format(ce.toJSON(tops.collect { |r| ce.jsonEvent(r["items"][0]).put(\slot, r["slot"]) })));
					if(silent.(2).not or: { view.value[\rows] != tops.collect { |r| var v = track.inst.bySlot[r["slot"].asSymbol]; track.inst.columns[1][\variants].indexOf(v) } }) {
						wrong.add([\column, view.value]) };
					tapPad.(ce, 1, 2); if(view.value[\playing].size != 1) { wrong.add([\columnPad, view.value]) };
					ce.feedbackMessage(\play, 1);
					if(view.value[\playing] != [0, 1, 2] or: { ce.instOn(track.inst.bySlot['b:3']) }) { wrong.add([\columnAll, view.value]) };
					tops.do { |r| var v = track.inst.bySlot[r["slot"].asSymbol], want = r["steps"][0].collect(_.asInteger), played = heard.(v).asArray;
						if(played != (want ++ (want + 16))) { wrong.add([v[\name], \inColumn, want, played]) } };
					ce.feedbackStop; if(ce.instOn(track.inst.bySlot['1:6']).not) { wrong.add(\goesOn) };
					// Record Arm keeps a sequenced one as the pad's own pattern
					ce.feedbackMessage(\together, 0);
					deal.(rounds.detect { |r| r["slot"] == "s:2" }, "r3"); pad.(track.inst.bySlot['s:2'], 1); heard.(track.inst.bySlot['s:2']);
					store.(ce); stored = ce.instGridView[\variation]; if(stored != 4 or: { File.exists(bankFile).not }) { wrong.add([\store, stored]) };
					File.delete(bankFile);
					wrong.isEmpty or: { "  feedback: %".format(wrong).postln; false } });
				check.("% new sounds: each pad of the column plays a sound of its own, the column's knobs work on it, closing gives the pads back".format(name), {
					var deals = File.readAllString(root +/+ "tools/sc-test/feedback-sounds.json").parseJSON, wrong = List[], bar = 0, run, ce, track;
					run = banked.value; ce = run[0]; track = run[1]; ce.lcFeedback = false;
					deals.do { |d|
						var vs = d["pads"].keep(2).collect { |slot| track.inst.bySlot[slot.asSymbol] }, v = vs[0], c = track.inst.columns[v[\ci]], n = c[\n];
						var names = track.lpView(track)[\columns][n - 1][\variants], heard, steps, at, bright, played;
						// the notes of two bars: [step, note]
						heard = { |x| var out = List[]; bar = bar + 2; 32.do { |i| var k = (bar * 16) + i; if(k % 16 == 0) { ce.tickLatches(bar + (i div: 16)) };
							track.slotStep(x[\slot], k).do { |e| if(e[\instrument].notNil) { out.add([i, e]) } } }; out };
						steps = { |i, x| d["items"][i]["hits"].select { |h| h[1].asFloat <= x }.collect { |h| h[0].asInteger } };
						at = { ce.feedbackStart(v, \complexity) };
						ce.feedbackMessage(\deal, ce.toJSON(ce.jsonEvent(d)));
						if(track.lpView(track)[\columns][n - 1][\variants] != ["stem 0", "stem 1"]) { wrong.add([c[\name], \names]) };
						if(c[\variants].any { |x| ce.instOn(x) } or: { heard.(v).notEmpty }) { wrong.add([c[\name], \silent]) };
						ce.feedbackMessage(\together, 0);
						2.do { |i| tapPad.(ce, i + 1, n); played = heard.(vs[i]);
							if(played.collect(_[0]).asSet.asArray.sort != steps.(i, at.value) or: { played.any { |x| x[1][\instrument].asString.contains("ce_feedback").not } }) { wrong.add([c[\name], i, played.collect(_[0])]) };
							if(ce.feedbackView[\playing] != [i] or: { ce.instGridView[\name] != ("stem " ++ i) } or: { ce.instGridView[\editable] }) { wrong.add([c[\name], \alone, ce.feedbackView]) } };
						// both at once, and neither is the other's sound
						ce.feedbackMessage(\together, 1); tapPad.(ce, 1, n);
						if(ce.feedbackView[\playing] != [0, 1] or: { vs[0][\guest][\params] == vs[1][\guest][\params] }
							or: { vs[0][\guest][\cut][\bus].isNumber.not } or: { vs[0][\guest][\cut][\bus] == vs[1][\guest][\cut][\bus] }) { wrong.add([c[\name], \both]) };
						// Brightness opens the filter, Complexity brings a hit in
						heard.(v); bright = v[\guest][\cutNow]; ce.setCC(12 + n, 1, {}, true); heard.(v);
						if(v[\guest][\cutNow] <= bright) { wrong.add([c[\name], \bright, bright, v[\guest][\cutNow]]) };
						if(n < 5) { ce.setCC([nil, 28, 20, 20][n - 1] + n, 1, {}, true);
							if(heard.(v).size <= d["items"][0]["hits"].size.min(3)) { wrong.add([c[\name], \complexity, at.value]) } };
						// closed: what plays goes on until its pad goes off, then the pad has its own sound again
						ce.instToggle(vs[1]); ce.feedbackStop;
						if(vs[1][\guest].notNil or: { heard.(v).isEmpty } or: { ce.instPadName(v) != "stem 0" }) { wrong.add([c[\name], \goesOn]) };
						ce.instToggle(v);
						if(v[\guest].notNil or: { track.lpView(track)[\columns][n - 1][\variants] != names }) { wrong.add([c[\name], \back]) } };
					wrong.isEmpty or: { "  new sounds: %".format(wrong).postln; false } });
				check.("% new sounds on picked pads: Shift + tap picks, only those change, the others play on".format(name), {
					var d = File.readAllString(root +/+ "tools/sc-test/feedback-sounds.json").parseJSON.detect { |x| x["setup"] == "synth" }, wrong = List[];
					var run = banked.value, ce = run[0], track = run[1], vs, n, deal, other, w, own = (own: true, name: "own");
					var item = { |i, id| ce.jsonEvent(d["items"][i]).put(\id, id).put(\gain, -6) };
					ce.lcFeedback = false;
					vs = d["pads"].keep(3).collect { |slot| track.inst.bySlot[slot.asSymbol] }; n = vs[0][\ci] + 1;
					deal = { |round, only, items| ce.feedbackMessage(\deal, ce.toJSON((round: round, slot: d["slot"], pads: d["pads"], setup: d["setup"], octave: d["octave"], chord: d["chord"], level: d["level"], only: only, items: items))) };
					// no pick without the drawer; with it the tap switches nothing
					ce.feedbackMessage(\picking, 1); track.lpButton(\top, 5, true);
					vs.do { |v| if(ce.instOn(v)) { ce.instToggle(v) } }; tapPad.(ce, 2, n); tapPad.(ce, 3, n); tapPad.(ce, 3, n);
					track.lpButton(\top, 5, false);
					if(ce.toJSON(ce.feedbackPicked[\pads]) != ce.toJSON([(col: n, rows: [1])]) or: { vs.any { |v| ce.instOn(v) } }) { wrong.add([\picked, ce.feedbackPicked]) };
					// the own sound of pad 1 plays on, pad 2 gets a new one
					ce.instToggle(vs[0]); deal.("p1", [1], [own, item.(0, "a"), own]);
					if(ce.instOn(vs[0]).not or: { vs.collect { |v| v[\guest].notNil } != [false, true, false] } or: { ce.instOn(vs[1]) }) { wrong.add(\first) };
					// then pad 1: the new one on pad 2 stays the same and plays on
					ce.instToggle(vs[1]); deal.("p2", [0], [item.(1, "b"), item.(0, "a"), own]);
					if(ce.instOn(vs[1]).not or: { ce.instOn(vs[0]) } or: { vs.collect { |v| v[\guest] !? { |g| g[\id] } } != ["b", "a", nil] }) { wrong.add(\second) };
					if(ce.feedbackView[\round] != "p2" or: { ce.feedbackView[\playing] != [1] }) { wrong.add([\view, ce.feedbackView]) };
					// a round in another column leaves this one open; both are tapped, and closing ends both
					other = File.readAllString(root +/+ "tools/sc-test/feedback-sounds.json").parseJSON.detect { |x| x["setup"] == "drum" };
					w = track.inst.bySlot[other["pads"][0].asSymbol]; ce.feedbackMessage(\together, 0);
					ce.feedbackMessage(\deal, ce.toJSON(ce.jsonEvent(other).put(\round, "o1")));
					tapPad.(ce, 1, w[\ci] + 1); tapPad.(ce, 1, n);
					if(ce.feedbackView[\rounds].collect { |x| x[\round] } != ["p2", "o1"] or: { [w, vs[0], vs[1]].collect { |v| ce.instOn(v) } != [true, true, false] } or: { w[\guest].isNil }) { wrong.add([\two, ce.feedbackView]) };
					ce.feedbackMessage(\current, n); if(ce.feedbackView[\round] != "p2") { wrong.add(\current) };
					ce.instToggle(w); ce.instToggle(vs[0]); ce.feedbackStop; ce.feedbackMessage(\picking, 0); if(w[\guest].notNil) { wrong.add(\otherBack) };
					if(vs.any { |v| v[\guest].notNil } or: { ce.feedbackPicked[\pads].notEmpty }) { wrong.add(\back) };
					wrong.isEmpty or: { "  picked pads: %".format(wrong).postln; false } });
				check.("% new sounds: a pressed pad brings its own knob values, the others keep their differences, closing gives the column's back".format(name), {
					var d = File.readAllString(root +/+ "tools/sc-test/feedback-sounds.json").parseJSON.detect { |x| x["setup"] == "synth" }, wrong = List[];
					var run = banked.value, ce = run[0], track = run[1], data, vs, c, n, k, before, value, near = { |a, b| (a - b).abs < 0.002 }, score;
					ce.lcFeedback = false;
					data = ce.jsonEvent(d); data[\items].do { |x, i| x[\knobs] = (brightness: [0.8, 0.2][i] ? 0.5); x[\gain] = -6; x[\slot] = d["pads"][i]; x[\id] = "stem" ++ i };
					vs = d["pads"].keep(2).collect { |slot| track.inst.bySlot[slot.asSymbol] }; c = track.inst.columns[vs[0][\ci]]; n = c[\n];
					k = ce.feedbackJobs(vs[0]).indexOf(\brightness) + 1; value = { ce.instColumnValue(c, k) }; before = value.value;
					// the mastering's file: every stem at every Brightness setting
					score = ce.feedbackScore(data);
					if(score[\score].select { |x| x[1][0] == \s_new }.collect { |x| "% %".format(x[1][x[1].indexOf(\out) + 1], (x[0] / score[\seconds]).floor) }.asSet.size
						!= (data[\items].size * (ce.feedbackSettings.size + 1))) { wrong.add(\score) };
					ce.feedbackMessage(\deal, ce.toJSON(data)); ce.feedbackMessage(\together, 0);
					tapPad.(ce, 2, n); if(near.(value.value, 0.2).not) { wrong.add([\second, value.value]) };
					tapPad.(ce, 1, n); if(near.(value.value, 0.8).not) { wrong.add([\first, value.value]) };
					// half of the way to 100 % for both, and only the one that plays is remembered
					ce.setCC(4 + (8 * k) + n, 0.9, {}, true);
					if(near.(vs[0][\guest][\knobs][\brightness], 0.9).not or: { near.(vs[1][\guest][\knobs][\brightness], 0.6).not }) { wrong.add([\turn, vs.collect { |v| v[\guest][\knobs] }]) };
					if(ce.feedbackTurned.collect { |x| x[\id] } != ["stem0"] or: { ce.feedbackTurned.notEmpty }) { wrong.add(\turned) };
					ce.instToggle(vs[0]); ce.feedbackStop;
					if(near.(value.value, before).not) { wrong.add([\back, before, value.value]) };
					wrong.isEmpty or: { "  knobs of new sounds: %".format(wrong).postln; false } });
				check.("% whole columns: new sounds and own patterns play together, a swap changes one pad at the bar line".format(name), {
					var deals = File.readAllString(root +/+ "tools/sc-test/feedback-sounds.json").parseJSON, own = File.readAllString(root +/+ "tools/sc-test/feedback-items.json").parseJSON;
					var wrong = List[], bar = 0, run, ce, track, d, item, guest, heard, pads, vs, names, send, setup, isGuest, starts;
					run = banked.value; ce = run[0]; track = run[1]; ce.lcFeedback = false;
					d = ce.jsonEvent(deals.detect { |x| x["slot"] == "new:bass" });
					setup = (setup: d[\setup], octave: d[\octave], chord: d[\chord], break: d[\break], level: d[\level]);
					guest = { |i, slot, name| d[\items][i].copy.putAll((slot: slot, name: name)) };
					item = { |slot, name| ce.jsonEvent(own.detect { |r| r["slot"] == slot }["items"][0]).putAll((slot: slot, name: name)) };
					pads = ["1:4", "b:5", "b:6"]; vs = pads.collect { |slot| track.inst.bySlot[slot.asSymbol] };
					names = { track.lpView(track)[\columns][2][\variants].keep(3) };
					// the instruments a pad plays, two bars on
					heard = { |v| var out = List[]; bar = bar + 2; 32.do { |i| var k = (bar * 16) + i; if(k % 16 == 0) { ce.tickLatches(bar + (i div: 16)) };
						track.slotStep(v[\slot], k).do { |e| if(e[\instrument].notNil) { out.add(e[\instrument].asString) } } }; out };
					isGuest = { |v| var x = heard.(v); x.notEmpty and: { x.every { |n| n.contains("ce_feedback") } } };
					send = { |x| ce.feedbackMessage(\swap, ce.toJSON((round: "m1", item: x, new: setup))) };
					ce.feedbackMessage(\deal, ce.toJSON((round: "m1", play: true, new: setup, items: [guest.(0, "1:4", "one"), guest.(1, "b:5", "two"), item.("b:6", "three")])));
					if(ce.feedbackView[\playing] != [0, 1, 2] or: { ce.feedbackView[\rows] != [0, 1, 2] }) { wrong.add([\playing, ce.feedbackView]) };
					if(vs.collect(isGuest) != [true, true, false] or: { heard.(vs[2]).isEmpty }) { wrong.add(\mixed) };
					// the bar that plays is not touched; from the next one on the new stem plays
					starts = vs[0][\guest]; send.(guest.(1, "1:4", "four"));
					if(vs[0][\guest] !== starts or: { ce.instOn(vs[0]).not }) { wrong.add(\tooEarly) };
					if(isGuest.(vs[0]).not or: { vs[0][\guest][\name] != "four" }) { wrong.add([\guestToGuest, names.value]) };
					send.(item.("b:5", "five")); if(isGuest.(vs[1]) or: { heard.(vs[1]).isEmpty } or: { vs[1][\guest].notNil }) { wrong.add(\guestToOwn) };
					send.(guest.(0, "b:6", "six")); if(isGuest.(vs[2]).not) { wrong.add(\ownToGuest) };
					// a pad that is off changes at once; another column's round is refused
					ce.instToggle(vs[2]); send.(guest.(1, "b:6", "seven")); if(vs[2][\guest][\name] != "seven") { wrong.add(\whileOff) };
					ce.feedbackMessage(\swap, ce.toJSON((round: "old", item: guest.(0, "1:4", "no"), new: setup))); heard.(vs[0]);
					if(vs[0][\guest][\name] != "four") { wrong.add(\oldRound) };
					// closed right after a swap: it still comes, and goes with its pad
					send.(guest.(0, "1:4", "eight")); ce.feedbackStop; heard.(vs[0]);
					if(vs[2][\guest].notNil or: { vs[0][\guest].isNil } or: { vs[0][\guest][\name] != "eight" }) { wrong.add(\closed) };
					ce.instToggle(vs[0]); if(vs[0][\guest].notNil or: { names.value != vs.collect { |v| v[\name] } }) { wrong.add([\back, names.value]) };
					wrong.isEmpty or: { "  whole columns: %".format(wrong).postln; false } });
				check.("% button 1 opens a column's patterns on column 8, Send B plays the picked one".format(name), {
					var run, ce, track, results = List[], tap, pickSet, waiting, names, light, hits, base, clap, seen, mood;
					File.delete(bankFile);
					run = banked.value; ce = run[0]; track = run[1]; clap = track.backing['b:3'];
					tap = { |n| ce.setCC(36 + n, 1, {}); ce.setCC(36 + n, 0, {}) };
					pickSet = { |row| tapPad.(ce, row, 8) };
					waiting = { |n| track.inst.columns[n - 1][\variants].select { |v| ce.instPending(v) }.collect { |v| v[\name] } };
					names = { track.lpView(track)[\columns][7][\variants].keep(6) };
					light = { |row| ce.instLeds[ce.lpNote(row, 8)] };
					hits = { |slot| var v = track.inst.bySlot[slot]; ce.suggestBar(ce.performSeqPreview(ce.instStem(v), v[\seqProfile])).collect { |x, i|
						if(x.notNil) { i } }.reject(_.isNil) };
					// every name in a set is a pattern of its sound, and every column but the global one has sets
					results.add(track.inst.columns.keep(7).every { |c| c[\sets].size.inclusivelyBetween(1, 6) and: { c[\sets].every { |set|
						set.keys.reject { |slot| [\name, \chords, \mood].includes(slot) }.every { |slot| var v = track.inst.bySlot[slot], pattern = set[slot].asString;
							v.notNil and: { if(v[\seqProfile].notNil) { ce.performSeqProfiles[pattern.asSymbol].notNil } {
								ce.instStem(v)[\stem][\patterns].any { |p| p[\label] == pattern } } } } } } });
					// the track starts on the first; button 1 only opens the list
					mood = names.value; base = steps.(ce, track, '1:2', 0);
					results.add(ce.instUi[\rows]['foundation:1'] == ["3 fifth", "3 fifth"] and: { base == [2, 6, 10, 14] });
					tap.(1); results.add(names.value[0] == "3 fifth" and: { names.value[5] == "3+4 groove" } and: { ce.instPendingAll.isEmpty });
					results.add(light.(1)[1] == 0 and: { light.(1) != light.(2) });
					// a pick is shown, pulses and plays only when it is sent; the kick never changes
					pickSet.(6); results.add(waiting.(1) == ["ghost", "sub"] and: { light.(6)[1] == 2 } and: { hits.('1:2').size == 8 }
						and: { hits.('1:3') == [1, 5, 7, 9, 14] } and: { hits.('1:1') == [0, 4, 8, 12] } and: { steps.(ce, track, '1:2', 1) == base });
					// the one that plays takes the pick back
					pickSet.(1); results.add(waiting.(1).isEmpty);
					pickSet.(6); applyAll.(ce);
					results.add(steps.(ce, track, '1:2', 2).size == 8 and: { waiting.(1).isEmpty } and: { light.(6)[1] == 0 }
						and: { ce.instUi[\rows]['foundation:1'] == ["3+4 groove", "3+4 groove"] });
					// ▲ leaves the set for the pad's own patterns
					aim.(ce, 3, 1); press.(ce, 1); results.add((ce.instGridView[\browsing] ? 0) < 16); cancel.(ce);
					// the tops, calm to busy; an empty place does nothing
					tap.(2); seen = 4.collect { |i| pickSet.(i + 1); ['1:6', 's:1', 's:2', '1:5', 's:3'].collect(hits)
						++ [track.inst.bySlot['b:3'][\browsing] ? clap[\patLatch].pending] };
					pickSet.(5); results.add(seen.asSet.size == 4 and: { seen.collect(_.last) == [4, 4, 1, 1] });
					results.add(seen[0][0] == (0, 2 .. 14) and: { seen[3][2] == (0..15) });
					// bass, melody and harmony: two progressions. Sent, every pad and the chords go there, the low column stays
					base = steps.(ce, track, '1:2', 4);
					[3, 4, 5].do { |n| tap.(n); pickSet.(2) };
					results.add([3, 4, 5].collect { |n| waiting.(n).size } == [6, 6, 3] and: { track.prog.pending == 0 });
					applyAll.(ce); results.add(ce.instPendingAll.isEmpty and: { track[\frame].chordRow(track)[1] == "1–7" });
					ce.tickLatches(8); seen = [0, 2, 4, 6].collect { |bar| track[\frame].rootAt(track, 8 + bar) };
					results.add(seen == [0, 0, 0, -1] and: { steps.(ce, track, '1:2', 8) == base });
					results.add([3, 4, 5].every { |n| ce.instUi[\rows][("foundation:" ++ n).asSymbol] == ["prog 2", "prog 2"] });
					// one column alone moves the chords for all of them
					tap.(3); pickSet.(1); applyAll.(ce); results.add(track.prog.pending == 0);
					// button 1 again gives column 8 back
					tap.(3); results.add(names.value == mood);
					File.delete(bankFile);
					results.every(_.value) or: { "  column patterns: % %".format(results, seen).postln; false } });
				check.("% a pattern's own level (db) sets how loud the pad plays it".format(name), {
					var run = banked.value, ce = run[0], track = run[1], v = track.inst.bySlot['b:5'];
					var c = track.inst.columns.detect { |x| x[\variants].includes(v) };
					var amp = { |p| var bar = 8 * (p + 1), note = (instrument: \x, amp: 0.5); ce.instShowNamed(v, c[\sets][p]['b:5']);
						applyAll.(ce); ce.tickLatches(bar); ce.instPatternShape(v, (bar * 16) + 2, [note])[0][\amp] };
					var first = amp.(0), second = amp.(1);
					File.delete(bankFile);
					first.equalWithPrecision(0.5) and: { second < first } });
				check.("% prog 2's basses go from sparse to rolling 16ths off the kick by one knob".format(name), {
					var run = banked.value, ce = run[0], track = run[1], c = track.inst.columns[2], bar = 0, wrong = List[];
					// the steps every bass plays in a bar, the knob turned to x as a device turns it
					var steps = { |x| var seen = c[\variants].collect { Set[] }; ce.setCC(23, x, {}, true); bar = bar + 8;
						16.do { |i| var k = (bar * 16) + i; if(i == 0) { ce.tickLatches(bar) }; ce.instGridTick(track, k);
							c[\variants].do { |v, n| if(track.slotStep(v[\slot], k).any { |note| note[\instrument].notNil }) { seen[n].add(i) } } };
						seen };
					c[\variants].do { |v| if(ce.instOn(v).not) { ce.instToggle(v) } };
					c[\picked] = c[\sets][1]; ce.instSetSounds(c[\sets][1], { |v, pattern| ce.instShowNamed(v, pattern) }); applyAll.(ce);
					if(ce.instColumnValue(c, 2) != 0.5) { wrong.add([\start, ce.instColumnValue(c, 2)]) };
					steps.(1).do { |s, i| if((s.size >= 10 and: { s.every { |x| x % 4 > 0 } }).not) { wrong.add([\rolling, c[\variants][i][\name], s]) } };
					steps.(0).do { |s, i| if((s.size >= 1 and: { s.size <= 3 }).not) { wrong.add([\sparse, c[\variants][i][\name], s]) } };
					File.delete(bankFile);
					wrong.isEmpty or: { "  basses: %".format(wrong).postln; false } });
				check.("% prog 2: no bass note starts a semitone beside another low note, at any Complexity".format(name), {
					var run = banked.value, ce = run[0], track = run[1], cols = track.inst.columns[2..4], bar = 0, wrong = Set[];
					cols.do { |c| c[\variants].do { |v| if(v[\slot].notNil and: { ce.instOn(v).not }) { ce.instToggle(v) } };
						c[\picked] = c[\sets][1]; ce.instSetSounds(c[\sets][1], { |v, pattern| ce.instShowNamed(v, pattern) }) };
					applyAll.(ce);
					[0, 0.5, 1].do { |x| ce.setCC(23, x, {}, true); bar = bar + 8;
						128.do { |i| var k = (bar * 16) + i, low = List[]; if(k % 16 == 0) { ce.tickLatches((k / 16).floor) }; ce.instGridTick(track, k);
							cols.do { |c| c[\variants].do { |v| if(v[\slot].notNil) { track.slotStep(v[\slot], k).do { |n|
								if(n[\instrument].notNil and: { n[\midi].notNil }) { low.add([c[\n], v[\name], n[\midi]]) } } } } };
							low.do { |a| if(a[0] == 3) { low.do { |b| if((a[2] - b[2]).abs.inclusivelyBetween(0.7, 1.5)) {
								wrong.add([x, i, a[1], b[1]]) } } } } } };
					File.delete(bankFile);
					wrong.isEmpty or: { "  clashes: %".format(wrong.asArray.keep(12)).postln; false } });
				check.("% Complexity adds hits to every bass and melody pad, in both progressions".format(name), {
					var run = banked.value, ce = run[0], track = run[1], bar = 0, flat = List[];
					// onsets in four bars of every pad of LC column n at Complexity x
					var count = { |n, x| var pads = track.inst.columns[n - 1][\variants], seen = pads.collect { Set[] };
						ce.setCC(20 + n, x, {}); bar = bar + 8;
						64.do { |i| var k = (bar * 16) + i; if(k % 16 == 0) { ce.tickLatches(bar + (i div: 16)) }; ce.instGridTick(track, k);
							pads.do { |v, vi| track.slotStep(v[\slot], k).do { |note| if(note[\instrument].notNil and: { (note[\amp] ? 0) > 0.001 }) {
								seen[vi].add((i + (note[\at] ? 0)).round(0.25)) } } } };
						seen.collect(_.size) };
					[3, 4].do { |n| track.inst.columns[n - 1][\variants].do { |v| if(ce.instOn(v).not) { ce.instToggle(v) } } };
					[0, 1].do { |p| [3, 4].do { |n| var c = track.inst.columns[n - 1], low, mid, high;
						c[\picked] = c[\sets][p]; ce.instSetSounds(c[\sets][p], { |v, pattern| ce.instShowNamed(v, pattern) }); applyAll.(ce);
						#low, mid, high = [0, 0.5, 1].collect { |x| count.(n, x) };
						c[\variants].do { |v, i| if((low[i] < mid[i] and: { mid[i] < high[i] }).not) {
							flat.add([p + 1, v[\name], low[i], mid[i], high[i]]) } } } };
					File.delete(bankFile);
					flat.isEmpty or: { "  Complexity: %".format(flat).postln; false } });
				check.("% Suggest keeps the kick's four and the ghost off the kick".format(name), {
					var run = banked.value, ce = run[0], track = run[1], results = List[], kick, ghost;
					aim.(ce, 1, 1); press.(ce, 7); kick = ce.instGridSteps;
					aim.(ce, 2, 1); press.(ce, 7); ghost = ce.instGridSteps;
					results.add([0, 4, 8, 12].every { |i| kick[i] } and: { kick.every { |on, i| (on and: { ghost[i] }).not } });
					// a suggestion can be stored before it is sent
					store.(ce); results.add(ce.instGridView[\browsing] == 4 and: { ce.seqBankQueued(track.columns['1:2']) == 2 });
					File.delete(bankFile);
					results.every(_.value) or: { "  suggest: % % %".format(results, kick, ghost).postln; false } });
				check.("% suggestions move the tops' energy towards the target, a small step at a time".format(name), {
					var run = banked.value, ce = run[0], track = run[1], v, now, others, parents, from;
					var walk = { |row, target|
						aim.(ce, row, 2); v = ce.instTarget; now = ce.instSuggestNow(v); parents = [now];
						others = ce.instSuggestOthers(v); from = ce.suggestEnergy([now] ++ others);
						6.do { now = ce.suggestMake(now, parents, others, target, 4)[0] };
						ce.suggestEnergy([now] ++ others) - from };
					// the open hat has room to grow, the shaker's 16ths (its first pattern) room to thin out
					aim.(ce, 3, 2); press.(ce, 2); pick.(ce, 2);
					(walk.(2, 10) > 0) and: { others.size == 2 } and: { walk.(3, 0) < 0 }
						and: { now.count(_.notNil) >= 3 } });
				check.("% only Store keeps an edit: another pattern drops it at the bar line".format(name), {
					var run = banked.value, ce = run[0], track = run[1], results = List[], base;
					aim.(ce, 1, 2); pick.(ce, 1);
					base = steps.(ce, track, '1:6', 0);
					tapPad.(ce, 7, 1); apply.(ce);
					results.add(ce.instGridView[\dirty]);
					// there and back within the bar: nothing is lost
					press.(ce, 1); press.(ce, 2);
					results.add(ce.instGridView[\dirty] and: { steps.(ce, track, '1:6', 1) != base });
					pick.(ce, 1); steps.(ce, track, '1:6', 2);
					pick.(ce, 2);
					results.add(steps.(ce, track, '1:6', 3) == base and: { ce.instGridView[\dirty].not });
					results.add(File.exists(bankFile).not);
					results.every(_.value) or: { "  drop: %".format(results).postln; false } });
				check.("% a pattern is only shown until Send applies it".format(name), {
					var run = banked.value, ce = run[0], track = run[1], results = List[], base, shown, open;
					var hat = { |bar| steps.(ce, track, '1:6', bar) };
					aim.(ce, 1, 2); pick.(ce, 1);   // from the first set's pattern to the pad's first
					base = hat.(0);
					// ▲ shows it: the steps and Send pulse, the old pattern plays on
					press.(ce, 1);
					shown = (0..15).select { |i| ce.instGridView[\steps][i] };
					results.add(shown != base and: { ce.instGridView[\browsing] == 1 } and: { sideLight.(ce, 3) == 2 });
					results.add(ce.instLeds[ce.lpNote((shown[0] div: 8) + 7, (shown[0] % 8) + 1)][1] == 2);
					results.add(hat.(1) == base);
					// a saved state holds the pattern that plays
					results.add(ce.seqBankSnapshot(track.columns['1:6'])[\selected] == 0);
					apply.(ce);
					results.add(ce.instGridView[\browsing].isNil and: { ce.instGridView[\pending] == 1 } and: { hat.(2) == shown });
					results.add(File.exists(bankFile).not);
					// cancelled: nothing changes, and an edit of the shown pattern is gone
					press.(ce, 1); tapPad.(ce, 7, 1); cancel.(ce);
					results.add(ce.instGridPending.not and: { hat.(3) == shown });
					press.(ce, 1); aim.(ce, 2, 2); aim.(ce, 1, 2);
					results.add(ce.instGridPending and: { hat.(4) == shown });
					cancel.(ce); results.add(ce.instGridPending.not);
					press.(ce, 1); results.add(ce.instGridView[\dirty].not); press.(ce, 2);
					results.add(ce.instGridPending.not);
					// an edited shown pattern is applied with its edit; Store keeps it
					press.(ce, 1); open = ce.instGridView[\steps][0]; tapPad.(ce, 7, 1); apply.(ce);
					results.add(ce.instGridView[\dirty] and: { hat.(5).includes(0) != open } and: { File.exists(bankFile).not });
					store.(ce);
					results.add(ce.instGridView[\dirty].not and: { File.exists(bankFile) });
					File.delete(bankFile);
					// the LC's Cycle knob shows patterns the same way
					press.(ce, 4); ce.setCC(15, 0, {});
					results.add(ce.instGridPending);
					results.every(_.value) or: { "  confirm: %".format(results).postln; false } });
				check.("% an edit is not heard until it is sent, and Cancel takes it back".format(name), {
					var run = banked.value, ce = run[0], track = run[1], results = List[], base, edited;
					var kick = { |bar| steps.(ce, track, '1:1', bar) };
					base = kick.(0); edited = [0, 1, 4, 8, 12];
					results.add(sideLight.(ce, 3) == 0 and: { track[\lpView].(track)[\side][2] == "send" });
					tapPad.(ce, 7, 2);
					results.add(sideLight.(ce, 3) == 2 and: { ce.instGridView[\apply] } and: { ce.instGridView[\steps][1] } and: { kick.(1) == base });
					// tapped back: nothing to send
					tapPad.(ce, 7, 2); results.add(sideLight.(ce, 3) == 0);
					tapPad.(ce, 7, 2); cancel.(ce); results.add(sideLight.(ce, 3) == 0 and: { ce.instGridView[\steps][1].not });
					tapPad.(ce, 7, 2); apply.(ce);
					results.add(sideLight.(ce, 3) == 0 and: { sideLight.(ce, 8) == 1 } and: { kick.(2) == edited });
					// Cancel, held with nothing to cancel: the edit that plays goes, too
					cancel.(ce); results.add(kick.(3) == edited);
					ce.lpHoldSeconds = -1; cancel.(ce); ce.lpHoldSeconds = 10;
					results.add(kick.(4) == base and: { sideLight.(ce, 8) == 0 });
					// stored before it is sent: a new pattern on the grid that does not play yet
					tapPad.(ce, 7, 2); store.(ce);
					results.add(ce.instGridView[\browsing] == 1 and: { sideLight.(ce, 8) == 0 } and: { kick.(5) == base });
					apply.(ce); results.add(kick.(6) == edited);
					File.delete(bankFile);
					// a pattern knob waits the same way
					press.(ce, 4); ce.setCC(14, 0.5, {});
					results.add(sideLight.(ce, 3) == 2 and: { kick.(7) == edited });
					results.every(_.value) or: { "  edit: %".format(results).postln; false } });
				check.("% Send all plays every active change at once, but not a cancelled one".format(name), {
					var run = banked.value, ce = run[0], track = run[1], results = List[], clap = track.backing['b:3'];
					var pad = { |row, col| ce.instLeds[ce.lpNote(row, col)][1] }, base, hat, open;
					var all = { |bar| ['1:1', '1:6', 's:1'].collect { |slot| steps.(ce, track, slot, bar) } };
					base = all.(0);
					tapPad.(ce, 7, 2);                      // an edit of the kick
					aim.(ce, 1, 2); press.(ce, 1);          // another pattern of the closed hat
					hat = (0..15).select { |i| ce.instGridView[\steps][i] };
					aim.(ce, 2, 2); press.(ce, 1);          // the open hat's, cancelled below
					aim.(ce, 4, 2); press.(ce, 1);          // the clap: its stem's pattern
					results.add([pad.(1, 1), pad.(1, 2), pad.(2, 2), pad.(4, 2)] == [2, 2, 2, 2]);
					aim.(ce, 2, 2); cancel.(ce);
					results.add(pad.(2, 2) == 0 and: { sideLight.(ce, 3) == 0 } and: { sideLight.(ce, 4) == 2 });
					results.add(all.(1) == base and: { clap[\patLatch].pending == 4 });
					applyAll.(ce);
					results.add(sideLight.(ce, 4) == 0 and: { ce.instPendingAll.isEmpty });
					results.add(all.(2) == [[0, 1, 4, 8, 12], hat, base[2]] and: { clap[\patLatch].pending == 0 });
					results.every(_.value) or: { "  all: %".format(results).postln; false } });
				check.("% the sub is a target: straight, fifth, third, syncopated, one note at a time".format(name), {
					var run = banked.value, ce = run[0], track = run[1], results = List[], notes, all;
					aim.(ce, 3, 1); pick.(ce, 2);
					results.add(ce.instGridView[\editable]);
					all = 4.collect { |bar| var heard = readBar.(ce, track, '1:3', bar); pick.(ce, 1); heard };
					results.add(all[0].collect(_[0]).asSet.asArray.sort == [1, 5, 9, 13] and: { all[0].collect(_[1]).asSet.size == 1 });
					results.add([1, 2].every { |i| all[i].collect(_[0]).asSet.asArray.sort == [1, 5, 9, 13] and: { all[i].collect(_[1]).asSet.size == 2 } });
					results.add(all[1].collect(_[1]).maxItem > all[2].collect(_[1]).maxItem);
					results.add(all[3].collect(_[0]).asSet.asArray.sort == [1, 5, 9, 13, 15]);
					// a step added inside a long note ends that note
					ce.tickLatches(4); steps.(ce, track, '1:3', 4); tapPad.(ce, 7, 3); apply.(ce);
					notes = readBar.(ce, track, '1:3', 5);
					results.add(notes.select { |n| n[0] == 1 }.every { |n| n[3] <= 1 } and: { notes.any { |n| n[0] == 2 } });
					results.every(_.value) or: { "  sub: % %".format(results, notes).postln; false } });
				check.("% Seq puts the target's pattern knobs on the LC".format(name), {
					var run = banked.value, ce = run[0], track = run[1], results = List[], before, after;
					aim.(ce, 1, 3); press.(ce, 4);
					results.add(ce.instSeqMode and: { ce.instUi[\names][13] == "Steps" } and: { ce.instUi[\names][14] == "Pulses" });
					aim.(ce, 1, 2);
					results.add(track.inst[\editing][\variant][\name] == "closed hat");
					before = steps.(ce, track, '1:6', 0);
					ce.setCC(14, 0.25, {}); apply.(ce);
					after = steps.(ce, track, '1:6', 1);
					results.add(before != after and: { after == [0, 4, 8, 12] } and: { ce.instGridView[\dirty] });
					press.(ce, 4);
					results.add(ce.instSeqMode.not);
					results.every(_.value) or: { "  seq: % % %".format(results, before, after).postln; false } });
				check.("% Seq always opens the pad whose steps the grid shows".format(name), {
					var run = banked.value, ce = run[0], track = run[1], results = List[], kick = ce.instVariant(1, 1);
					var same = { |want| ce.instSeqMode and: { track.inst[\editing][\variant] === ce.instTarget }
						and: { ce.instGridView[\name] == want } };
					// a pad tapped off is on the grid too
					if(ce.instOn(ce.instVariant(1, 2)).not) { tapPad.(ce, 1, 2) };
					if(ce.instOn(kick).not) { ce.instToggle(kick) };
					tapPad.(ce, 1, 1); results.add(ce.instOn(kick).not);
					press.(ce, 4); results.add(same.("kick")); press.(ce, 4);
					// right-click in the view
					ce.lpIn(\focus, ce.lpNote(2, 2), 127); results.add(ce.instGridView[\name] == "open hat");
					press.(ce, 4); results.add(same.("open hat"));
					// a pad without a sequencer plays; grid and knobs stay where they are
					tapPad.(ce, 4, 2); results.add(same.("open hat"));
					aim.(ce, 1, 2); results.add(same.("closed hat"));
					press.(ce, 4); results.add(ce.instSeqMode.not and: { ce.instGridView[\name] == "closed hat" });
					// such a pad on the grid: Seq stays off
					aim.(ce, 4, 2); press.(ce, 4); results.add(ce.instSeqMode.not);
					results.every(_.value) or: { "  target: %".format(results).postln; false } });
				check.("% low: knob 1 mixes the two kicks, button 1 held is double time, button 2 held mutes".format(name), {
					var run = banked.value, ce = run[0], track = run[1], results = List[], fresh;
					var levels = { ['1:1', '1:7', '1:2', '1:3'].collect { |slot| ce.val(ce.slotCCs(slot)[\fader]) } };
					// each sound's level × its gain (db, twinDb in the instrument file)
					var kick = track.inst.bySlot['1:1'], gains = [kick[\gain], kick[\twinGain], track.inst.bySlot['1:2'][\gain], track.inst.bySlot['1:3'][\gain]];
					var start = ce.instVolumeLevel(0.8);
					var is = { |want| levels.value.every { |x, i| near.(x, want[i] * gains[i]) } };
					var on = { |slot, bar| steps.(ce, track, slot, bar) };
					results.add([13, 21, 29].collect { |cc| ce.instUi[\names][cc] } == ["Kicks", "Ghost", "Sub"]);
					results.add(is.([1, 0.8, start, start]));
					ce.setCC(13, 0.25, {}); results.add(is.([1, 0.5, start, start]));
					ce.setCC(13, 1, {}); results.add(is.([0, 1, start, start]));
					// knobs 2 and 3 are the volumes of ghost and sub, the same as the held pads'
					ce.setCC(21, 0.5, {}); ce.setCC(29, 0.5, {}); results.add(is.([0, 1, 1, 1]));
					ce.setCC(13, 0.5, {}); ce.setPatchParam('slot.1:3.volume', 0.25, {}); results.add(is.([1, 1, 1, 0.5]));
					results.add(on.('1:1', 0) == [0, 4, 8, 12] and: { on.('1:7', 0) == [0, 4, 8, 12] });
					// the ghost's patterns: 4, 3+4, 3, off
					aim.(ce, 2, 1); 2.do { pick.(ce, 2) };
					[[3, 7, 11, 15], [2, 3, 6, 7, 10, 11, 14, 15], [2, 6, 10, 14], []].do { |want, i|
						results.add(on.('1:2', i) == want); if(i < 3) { pick.(ce, 1) } };
					pick.(ce, 2);   // 3: every hit sits where double time adds a kick
					ce.lpHoldSeconds = 0; ce.setCC(37, 1, {}); ce.lpHoldSeconds = 10;
					results.add(on.('1:1', 4) == [0, 2, 4, 6, 8, 10, 12, 14] and: { on.('1:7', 4) == on.('1:1', 4) });
					results.add(on.('1:2', 4).isEmpty);   // no ghost lands on an added kick
					ce.setCC(37, 0, {});
					results.add(on.('1:1', 5) == [0, 4, 8, 12]);
					ce.setCC(45, 1, {}); results.add(is.([0, 0, 0, 0]));
					ce.setCC(45, 0, {}); results.add(is.([1, 1, 1, 0.5]));
					// a saved state brings the levels back
					fresh = banked.value;
					fresh[0].applyStart(ce.jsonEvent(ce.toJSON(ce.snapshot[\start]).parseJSON), {});
					ce = fresh[0]; results.add(is.([1, 1, 1, 0.5]));
					results.every(_.value) or: { "  low: %".format(results).postln; false } });
				check.("% the kicks are short while a sub plays, and long again without it".format(name), {
					var run = banked.value, ce = run[0], track = run[1], sub = ce.instVariant(3, 1), results = List[];
					var tail = { |k| ce.tickLatches(k / 16);
						track.slotStep('1:1', k).select { |n| n[\instrument].notNil }.collect { |n| n[\d] }.maxItem };
					results.add(ce.instOn(sub).not and: { tail.(0) > 0.3 });
					ce.instToggle(sub); results.add(tail.(16) < 0.2);
					ce.setCC(29, 0, {}); results.add(tail.(32) > 0.3);
					results.every(_.value) or: { "  tail: %".format(results).postln; false } });
				check.("% tops: each pad plays its own patterns, button 1 held adds the fill, button 2 held mutes".format(name), {
					var run = banked.value, ce = run[0], track = run[1], results = List[], bar = 0, clap, sub;
					var fill = { ce.val(ce.slotCCs('b:4')[\fader]) };
					results.add([14, 22, 30].collect { |cc| ce.instUi[\names][cc] } == topNames);
					[[1, '1:6'], [2, 's:1'], [3, 's:2'], [5, '1:5'], [6, 's:3']].do { |pad|
						var seen = List[];
						aim.(ce, pad[0], 2);
						if(ce.instOn(ce.instVariant(pad[0], 2)).not) { ce.instToggle(ce.instVariant(pad[0], 2)) };
						4.do { seen.add(steps.(ce, track, pad[1], bar)); pick.(ce, 1); bar = bar + 1 };
						results.add(seen.every(_.notEmpty) and: { seen.asSet.size >= 3 }) };
					// the clap and the pump sub have no sequencer: ▲ steps its stem's patterns
					aim.(ce, 4, 2); clap = track.backing['b:3'];
					press.(ce, 1); results.add(clap[\patLatch].pending == 4 and: { ce.instGridPending });
					apply.(ce); results.add(clap[\patLatch].pending == 0 and: { ce.instGridPending.not });
					pick.(ce, 2); results.add(clap[\patLatch].pending == 4);
					aim.(ce, 4, 1); sub = track.columns['2:7'];
					pick.(ce, 2); results.add(sub[\patLatch].pending == 2);
					results.add(fill.value == 0);
					ce.lpHoldSeconds = 0; ce.setCC(38, 1, {}); ce.lpHoldSeconds = 10; results.add(fill.value > 0);
					ce.setCC(38, 0, {}); results.add(fill.value == 0);
					ce.setCC(46, 1, {}); results.add(ce.val(ce.slotCCs('1:6')[\fader]) == 0 and: { ce.val(ce.slotCCs('s:1')[\fader]) == 0 });
					ce.setCC(46, 0, {}); results.add(ce.val(ce.slotCCs('1:6')[\fader]) > 0);
					results.every(_.value) or: { "  tops: %".format(results).postln; false } });
				check.("% bass, melody and harmony: knob 3 sends every sound into the echo, a saved state keeps it".format(name), {
					var run = rig.value, ce = run[0], track = run[1], sent = List[], results = List[], fresh;
					[[31, 2], [32, 3], [33, 4]].do { |knob| track.inst.columns[knob[1]][\variants].do { |v| var stem = ce.instStem(v), state, strips;
						sent.clear; ce.setCC(knob[0], 0, { |m| sent.add(m) }); ce.setCC(knob[0], 0.5, { |m| sent.add(m) });
						state = stem !? { ce.stateBus[stem.stateName(\sEcho)] };
						if(state.notNil) { results.add(ce.stateVal[stem.stateName(\sEcho)] == 0.5) } {
							strips = ce.stripNode[if(stem.notNil) { stem[\stemName] } { \lk }];
							strips = if(stem.notNil) { strips.values } { [strips[("n" ++ v[\pad]).asSymbol]] };
							results.add(strips.notEmpty and: { strips.every { |id| sent.includesEqual([\n_set, id, \sEcho, 0.5]) } }) } } };
					fresh = rig.value;
					fresh[0].applyStart(ce.jsonEvent(ce.toJSON(ce.snapshot[\start]).parseJSON), {});
					results.add(fresh[0].patchValues['column.4.echo'] == 0.5 and: { fresh[0].val(32) == 0.5 });
					results.every(_.value) or: { "  echo: %".format(results).postln; false } });
				check.("% Brightness reaches every bass, melody and harmony sound, Complexity bass and melody".format(name), {
					var run = rig.value, ce = run[0], track = run[1], results = List[], near = { |a, b| (a - b).abs < 1e-6 };
					var notes = { |slot, from| 32.collect { |s| ce.tickLatches(((from + s) / 16).floor);
						track.slotStep(slot, from + s).count { |n| n[\instrument].notNil } }.sum };
					var bright = [['1:4', 'b:5', 'b:6', 'b:7', 'b:8', 'f:4'], ['2:5', 'f:5', 'f:7', 'f:8'], ['2:1', '2:3']], few, many;
					var fills = ['f:4', 'f:7', 'f:8'], harmony = ['2:1', '2:2', '2:3', '2:4'], still;
					results.add([15, 16, 17, 23, 24, 25, 31, 32, 33].collect { |cc| ce.instUi[\names][cc] }
						== ["Brightness", "Brightness", "Brightness", "Complexity", "Complexity", "-", "Echo", "Echo", "Echo"]);
					ce.setCC(20, 0.8, {});   // the strings enter with Tension
					// the fx stems are off at the start and make no notes then
					fills.do { |slot| var v = track.inst.bySlot[slot]; if(ce.instOn(v).not) { ce.instToggle(v) } };
					few = fills.collect { |slot| notes.(slot, 0) }; still = harmony.collect { |slot| notes.(slot, 0) };
					// down first: a shared knob moves every sound by the same step, so all of them stand at 0 and then at full
					[15, 16, 17, 23, 24, 25].do { |cc| ce.setCC(cc, 0.01, {}); ce.setCC(cc, 0, {}); ce.setCC(cc, 1, {}) };
					bright.flatten.do { |slot| results.add(near.(ce.val(ce.slotCCs(slot)[if(slot == '1:4') { \k3 } { \k1 }]), 1)) };
					['b:5', 'b:6', 'b:7', 'b:8', '2:5', '2:6', 'f:5'].do { |slot| results.add(near.(ce.val(ce.slotCCs(slot)[\k3]), 1)) };
					results.add(near.(ce.val(ce.slotCCs('1:4')[\k1]), 1));
					many = fills.collect { |slot| notes.(slot, 32) };
					results.add(many.every { |n, i| n > few[i] });
					// harmony plays as written, whatever knob 2 says
					results.add(harmony.collect { |slot| notes.(slot, 0) } == still);
					results.add((fills ++ harmony).every { |slot| (track.columns[slot] ?? { track.backing[slot] })[\failed].isNil });
					results.every(_.value) or: { "  shared knobs: % few % many %".format(results, few, many).postln; false } });
				check.("% an LC knob turns a wheel round past 0 and is put back in the middle".format(name), {
					var run = banked.value, ce = run[0], uid = 3201, sent = List[], results = List[], cc;
					var turn = { |v| ce.midiCC(v, cc, uid, 0) }, at = { |step| (ce.val(cc) - (step / 127)).abs < 1e-6 };
					ce.midiPorts[uid] = (name: "LCXL3 1 / MIDI Out", kind: \lc, driver: 'lcxl3-custom');
					ce.lcOuts[uid] = (control: { |o, chan, num, v| sent.add([num, v]) });
					// the low perc's Blend, on the held pad's page
					ce.lpIn(\focus, ce.lpNote(5, 2), 127);
					cc = ce.instUi[\endless].detect { |x| x.inclusivelyBetween(29, 36) };
					results.add(cc.notNil);
					ce.lcRaw[uid] = (); ce.setCC(cc, 25 / 127, {}); ce.lcRaw[uid][cc] = 64; sent.clear;
					turn.(44); results.add(at.(5));
					turn.(34); results.add(at.(122)); results.add(sent.isEmpty);
					turn.(5); results.add(at.(93)); results.add(sent.asArray == [[cc, 64]]);
					turn.(66); results.add(at.(95));
					turn.(4); results.add(at.(95));
					results.every(_.value) or: { "  round: % %".format(results, cc).postln; false } }) };
			// "lkFollow" (021, lp-grid.scd): the Launchkey knobs 1-7 follow the focused variant: their names are its jobs
			// (column mix: its three knobs first), knob 1 moves its first knob, a new focus shows the new stem's values
			if(File.readAllString(file).contains("\"lkFollow\": true")) {
				check.("% Launchkey knobs follow the focused Launchpad variant".format(name), {
					var run = rig.(false), ce = run[0], track = run[1], steps = List[];
					var stems = track.inst.columns.collect { |c| c[\variants] }.flatten
						.select { |x| ce.instStem(x).notNil and: { ce.lpJobs(track, ce.instStem(x)).size > 0 } };
					var v = stems[0], w = stems[1], jobs;
					ce.instSelect(v); jobs = ce.lpJobs(track, ce.instStem(v));
					steps.add(track[\lkKnobNames].(track)[0][0] == jobs[0][\name]);
					steps.add(track[\lkKnobNames].(track).size == 8);
					ce.setLkCC(21, 0.6, {}); steps.add((ce.lpJobValue(jobs[0]) - 0.6).abs < 1e-6);
					w !? { ce.instSelect(w); steps.add(ce.lkCC[21] == ce.lpJobValue(ce.lpJobs(track, ce.instStem(w))[0])) };
					steps.every(_.value) or: { "  steps: %".format(steps).postln; false } }) };
		};
		// Launchpad column 8 and the side buttons (a frame with lpPad8, 030's): mood / home at the next bar (Chapter steps
		// the same moods), a chord pad moves the root at the next bar and stays, the lit one again goes back to chord 1;
		// every mood (the 5-step one too) gives scale notes for any degree; build raises Tension (its own CC, the knob
		// untouched) and the release brings it back; echo throw and fog sweep likewise (column 8: knobs Tension 20, Echo
		// 28, fader Fog 12)
		if(~lastCe.track[\frame][\lpPad8].notNil) {
			check.("% Launchpad column 8: mood, home and Chapter switch at the next bar".format(name), {
				var ce = loadCe.value, t = ce.loadTrack(file), send = { |m| }, steps = List[], n = ce.readJSON(file)[\chapters].size;
				var tap = { |row| ce.lpIn(\note, ce.lpNote(row, 8), 100); ce.lpIn(\note, ce.lpNote(row, 8), 0) };
				ce.prepare(ScoreStreamPlayer.new, t); ce.patterns; ce.tickLatches(0);
				steps.add(t.chapter.now == 0); steps.add(n == 6);
				tap.(1); steps.add(t.chapter.now == 0); steps.add(t.chapter.pending == 1);
				steps.add(ce.instLeds[ce.lpNote(1, 8)][1] == 1);
				ce.tickLatches(1); steps.add(t.chapter.now == 1); steps.add(ce.instLeds[ce.lpNote(1, 8)][1] == 0);
				tap.(1); tap.(1); ce.tickLatches(2); steps.add(t.chapter.now == 3);
				// home: the first mood; 021's goes to the start mood (the second)
				tap.(2); steps.add(t.chapter.now == 3); ce.tickLatches(3); steps.add(t.chapter.now == (t[\frame][\homeMood] ? 0));
				if(t[\frame][\homeMood].notNil) { t.chapter.pending = 0; ce.tickLatches(3.5) };
				ce.tickLatches(3.9);
				ce.setCC(44, 1, send); ce.setCC(44, 0, send); ce.tickLatches(4); steps.add(t.chapter.now == 1);
				(n - 1).do { tap.(1) }; ce.tickLatches(5); steps.add(t.chapter.now == 0);
				steps.every(_.value) or: { "  steps: %".format(steps).postln; false } });
			check.("% Launchpad chord pads: the root moves at the next bar and stays; the lit pad again: chord 1".format(name), {
				var ce = loadCe.value, t = ce.loadTrack(file), steps = List[], fr;
				var tap = { |row| ce.lpIn(\note, ce.lpNote(row, 8), 100); ce.lpIn(\note, ce.lpNote(row, 8), 0) };
				ce.prepare(ScoreStreamPlayer.new, t); ce.patterns; fr = t[\frame]; ce.tickLatches(0);
				steps.add(fr.rootAt(t, 0) == 0);
				tap.(4); steps.add(fr.rootAt(t, 0) == 0); steps.add(ce.instLeds[ce.lpNote(4, 8)][1] == 1);
				steps.add(fr.rootAt(t, 1) == 3); steps.add(fr.rootAt(t, 9) == 3);
				steps.add(ce.instLeds[ce.lpNote(4, 8)] == [ce.instColours[7][1], 0]);
				tap.(6); steps.add(fr.rootAt(t, 9) == 3); steps.add(fr.rootAt(t, 10) == -2);
				tap.(6); steps.add(fr.rootAt(t, 10) == -2); steps.add(fr.rootAt(t, 11) == 0); steps.add(t.chordL.now == 1);
				steps.add((3..6).every { |r| ce.instLeds[ce.lpNote(r, 8)][0] == ce.instColours[7][0] });
				steps.every(_.value) or: { "  steps: %".format(steps).postln; false } });
			check.("% every mood gives scale notes for any degree; the 5-step mood plays".format(name), {
				var moods = ~lastCe.readJSON(file)[\chapters], bare = moods.indexOfEqual("Bare"), log, fr, ok;
				log = play.(file, 4, [[0, { var t = ~lastCe.track; t.chapter.pending = bare; t.chordL.pending = 4 }]]);
				fr = ~lastCe.track[\frame];
				ok = moods.size.collect { |m| (-12..24).collect { |d| fr.degMidi(d, 3, m) } }.every { |ns| ns.every(_.isNumber) };
				ok = ok and: { (-12..24).every { |d|
					[0, 3, 5, 7, 10].includesEqual((fr.degMidi(d, 3, bare) - fr.degMidi(0, 3, bare)).round.asInteger % 12) } };
				ok and: { ~lastCe.track.chapter.now == bare } and: { log.size > 0 }
					and: { (~lastCe.track.columns.values ++ ~lastCe.track.backing.values).every { |c| c[\failed].isNil } } });
			check.("% build raises Tension to full and the release brings it back; echo throw and fog sweep".format(name), {
				var ce = loadCe.value, t = ce.loadTrack(file), send = { |m| }, steps = List[], k = 0, fr, g = t[\global], mid;
				var near = { |a, b| (a - b).abs < 1e-6 }, run = { |n| n.do { fr.instStep(t, k); k = k + 1 } };
				var buildPad, build;
				var fog = if(isMade or: { name == "021-launchpad-awakening" }) { 36 } { 12 };   // 021: Fog on knob 3, Thin on the fader
				ce.prepare(ScoreStreamPlayer.new, t); ce.patterns; fr = t[\frame];
				steps.add(g[\tension] != 20);
				ce.setCC(20, 0.3, send); steps.add(near.(ce.val(g[\tension]), 0.3));
				// 021: build sits on top button 6, the pad is a step
				buildPad = if(fr[\topBuild] == true) { ce.lpCC(\top, 6) } { ce.lpNote(8, 8) };
				build = { |v| ce.lpIn(if(fr[\topBuild] == true) { \cc } { \note }, buildPad, v) };
				build.(100); steps.add(ce.instLeds[buildPad][0] == ce.instColours[7][1]);
				run.(64); mid = ce.val(g[\tension]); steps.add(mid > 0.4 and: { mid < 0.9 });
				run.(70); steps.add(near.(ce.val(g[\tension]), 1)); steps.add(near.(ce.val(20), 0.3));
				build.(0); run.(20); steps.add(near.(ce.val(g[\tension]), 0.3));
				ce.setCC(20, 0.6, send); steps.add(near.(ce.val(g[\tension]), 0.6));
				ce.setCC(28, 0.2, send); ce.lpIn(\cc, ce.lpCC(\side, 1), 127); steps.add(near.(ce.val(g[\delay]), 1));
				ce.lpIn(\cc, ce.lpCC(\side, 1), 0); steps.add(near.(ce.val(g[\delay]), 0.2));
				ce.setCC(fog, 0.1, send); ce.lpIn(\cc, ce.lpCC(\side, 2), 127); run.(1); steps.add(ce.val(g[\fog]) > 0.1);
				run.(10); steps.add(near.(ce.val(g[\fog]), 1));
				ce.lpIn(\cc, ce.lpCC(\side, 2), 0); run.(10); steps.add(near.(ce.val(g[\fog]), 0.1)); steps.add(near.(ce.val(fog), 0.1));
				steps.every(_.value) or: { "  steps: %".format(steps).postln; false } });
		};
	};

	"% passed, % failed".format(passes, fails).postln;
	(fails > 0).binaryValue.exit;
}.try { |err| err.reportError; "FAIL test run crashed".postln; 1.exit };
)
