// Frame of the 019 LSD opus stem track (019-lsd-opus.track): 017-lsd-fx-2's foundation with 016-grroove-opus's colours.
// Mode 1: kick, rumble, sub (one bass synth: their nine knobs are nine jobs that act on all three, ~ce.bassSynth), the
// bass line, congas and hats. Mode 2: the pump pad (progressions and colours, opus) and the JX strings, the fifth stab
// (opus) and the acid dub stab (lsd-fx-2), the FM mallets loop (the lead synth) and the counter blips (opus).
// Columns 7 and 8 are global in both modes (Mode 2's CCs are aliases): column 7 Wumms, Delay, Tune, Tension (fader),
// Tempo reset; column 8 Fog, Space, BPM, Thin (fader), Chapter, Break.
// The track starts in F Tight (phrygian). Every column plays degrees of the chord root (progressions, button 1 of the
// pump pad, one chord per 2 bars) in the mood's scale, moved by the bass synth's Tune: frame.degMidi, rootAt.
// Format: sc/lib/stemtrack.scd.
// Wumms (column 7's knob 1) is not a volume: kick, rumble, sub and bass read it per note; no master fader. Chapter = the mood, all on F: Dark (minor), Tight (phrygian), Warm (dorian); it switches at the next bar.
// @col 16:7 7 Global
// @col 2:7 7 Global
// @col 16:8 8 Global
// @col 2:8 8 Global
// @ctl 16:7.k1 Wumms | more low end, punch and drive.
// @ctl 2:7.k1 Wumms | more low end, punch and drive.
// @ctl 16:7.k2 Delay | dry ↔ echo on everything, on the beat.
// @ctl 2:7.k2 Delay | dry ↔ echo on everything, on the beat.
// @ctl 16:7.k3 Tune | the root F: 4 semitones down ↔ 4 up.
// @ctl 2:7.k3 Tune | the root F: 4 semitones down ↔ 4 up.
// @ctl 16:7.fader Tension | density: strings up, echo, reverb, a snare roll.
// @ctl 2:7.fader Tension | density: strings up, echo, reverb, a snare roll.
// @ctl 16:7.b1 Tempo reset | BPM and Tune back to the start.
// @ctl 2:7.b1 Tempo reset | BPM and Tune back to the start.
// @ctl g.k1 Fog | clear ↔ muffled (all low-passes down).
// @ctl g.k2 Space | as it is ↔ reverb on everything.
// @ctl g.k3 BPM | 114 ↔ 154; the middle is 134.
// @ctl g.fader Thin | full ↔ thin (all high-passes up).
// @ctl g.b1 Chapter | mood: dark → tense → warm, at the next bar.
// @ctl g.b2 Break | 1st: low end out. 2nd: all back on the one.
// @lk level Keys Level | mod wheel: volume of the keys, apart from the column's fader.
// @lk k1 Keys Stem | keys: which Mode 2 column they play.
// @lk k2 Key Tone | keys: darker ↔ brighter, on top of the column's Brightness.
// @lk k8 Key Pan | keys: all in the middle ↔ low keys left, high keys right Starts at 100 %.
(
var ce = ~ce, bpm = 134, beat = 60 / bpm, fogCC = 20, tensionCC = 11, bpmCC = 36, tuneCC = 35;
var moods = [(name: "Dark", steps: [0, 2, 3, 5, 7, 8, 10]), (name: "Tight", steps: [0, 1, 3, 5, 7, 8, 10]),
	(name: "Warm", steps: [0, 2, 3, 5, 7, 9, 10])];
var beatNames = ["Beat on", "Beat off"];
var progs = [[0, 0, 0, 0], [0, 0, -2, -2], [0, 3, 0, 3], [0, -2, -3, -2], [0, 2, 3, 2], [0, 0, 4, 3], [3, 3, 0, 0], [0, 5, 3, 4]];
var progNames = ["1", "1–6", "1–4", "1–6–5–6", "1–3–4–3", "1–5–4", "4–1", "1–6–4–5"];
var padColours = [["7", [0, 2, 4, 6]], ["9", [0, 2, 4, 6, 8]], ["Fourths", [0, 3, 6, 9]], ["Fifths", [0, 4, 8]]];
var anyChord = ~ce.chordOf("Fm7", "f1", "c4 eb4 f4 ab4", "f g ab bb c db eb");
(
chapterBars: 1,
masterless: true,
global: (fog: fogCC, thin: 12, tension: tensionCC, wumms: 19, delay: 27, space: 28, tune: tuneCC, bpm: bpmCC),
aliases: (67: 19, 75: 27, 83: tuneCC, 59: tensionCC, 91: 43),
padColours: padColours,
build: { |frame, track, ce|
	frame[\track] = track;
	ce.onCC(bpmCC, { |v, send| ce.liveBpm(track, (bpm + ((v - 0.5) * 40)).round, send) });
	ce.onCC(43, { |v, send| if(v > 0.5) { ce.setCC(bpmCC, 0.5, send); ce.setCC(tuneCC, 0.5, send) } });
	track.prog = ce.latch(1, 0, { |i| ce.status("Pads", progNames[i]); ce.uiPush });
	ce.uiRows['colour:1'] = (latch: track.prog, names: progNames);
	track.colour = ce.latch(1, 0, { |i| ce.status("Colour", padColours[i][0]); ce.uiPush });
	ce.cycleButton(93, padColours.size, { |s| track.colour.pending = s });
},
// the degree in the mood's scale from F<oct>, moved by the bass synth's Tune; octaves wrap, also below
degMidi: { |frame, deg, oct, mood| var st = deg.ceil.asInteger;
	(12 * (oct + 1)) + 5 + (frame[\track] !? { |t| ce.bassTune(t) } ? 0) + moods[mood].steps[st % 7] + (12 * (st / 7).floor) },
// the stabs (2:3, 2:4) play in a bar unless Vanish (their row 3, CC 79 / 80, the higher) left it out: rand at the bar
// start, up to 85 % of the bars; the blips play in the bars they leave while a stab's fader (CC 55 / 56) is up
stabHere: { |frame, track, b| track.ce.rand(b) >= (0.85 * max(track.ce.val(79), track.ce.val(80))) },
stabGap: { |frame, track, b| frame.stabHere(track, b).not and: { max(track.ce.val(55), track.ce.val(56)) > 0 } },
rootAt: { |frame, track, b| progs[track.prog.atBar(b)][(b / 2).floor % 4] },
nextChords: { |frame, track| var l = track.prog;
	l.pending = (l.pending + 1) % progs.size; track.ce.status("Pads (next)", progNames[l.pending]) },
chordAt: { |frame, track, bar| anyChord },
uiHead: { |frame, track, ce|
	var pend = { |now, next| if(now == next) { [now] } { [now, next] } };
	[["Chapter"] ++ pend.("F " ++ moods[track.chapter.now].name, "F " ++ moods[track.chapter.pending].name),
	 ["Colour"] ++ pend.(padColours[track.colour.now][0], padColours[track.colour.pending][0]),
	 ["Break"] ++ pend.(beatNames[track.breakL.now], beatNames[track.breakL.pending]), ["Keys", ce.lkColumnLabel]]
},
uiGlobal: { |frame, track, ce| (b1: ["F " ++ moods[track.chapter.now].name, "F " ++ moods[track.chapter.pending].name],
	b2: [beatNames[track.breakL.now], beatNames[track.breakL.pending]], b2on: track.breakL.pending == 1) },
orbits: (1: (ir: "ir/orbit-1.6.wav", delay: [0.75 * beat, 0.3]), 2: (ir: "ir/orbit-4.wav", delay: [0.75 * beat, 0.58]),
	3: (ir: "ir/orbit-2.6.wav", delay: [0.25 * beat, 0.45])),
// state buses: room and echo amounts the language derives from knobs (columns whose Space is scaled, echo throws)
states: (lkLevel: 0, lkBright: 0.5, lkRoom: 0.3, lkEcho: 0, lkRoomB: 0.9),
samples: ["tr909/bd-01.wav", "tr909/oh-00.wav", "tr909/hh-00.wav",
	// the Launchkey's drum pads: the metal fx column, the crash and two spoken samples
	"dirt/metal-00.wav", "tr909/cr-00.wav", "voice/brace.wav", "voice/in_the_vast.flac"],

stems: [
	(name: \lk, sounds: [\sdSampleMod, \sdSynthMod], level: \lkLevel, tensionEcho: false, thin: false,
		lanes: [(name: \shots, orbit: 1, level: 1.0, roomR: \lkRoom, echoSend: \lkEcho),
			(name: \braaam, orbit: 1, level: 1.0, roomR: \lkRoomB, echoSend: \lkEcho)]),
],
// the Launchkey's start values: the mod wheel at a third, the key tone neutral
lkStart: (1: 0.34, 22: 0.5, 28: 1),
// LAUNCHKEY MK4 25 (optional; live: sc/lib/controls.scd calls these). The keys play one Mode 2 column (lkKeys,
// sc/lib/stemtrack.scd; every one has a keys hook in its code, the FM mallets loop, 2:5, at the start): a second player on the
// keys, the first one shaping the column on the Launch Control. Its knobs and buttons reach the keys, its fader does
// not (it keeps playing its own hits). Knob 1 (CC 21) picks the column, the mod wheel (CC 1) is the keys' level,
// knob 2 (CC 22) their tone (the filter range × 0.25 … 4, neutral at half), knob 8 (CC 28) the key pan spread; while
// a drum pad is held, knobs 1-8 shape that pad instead (lkNote).
lkKeys: (slots: ['2:1', '2:2', '2:3', '2:4', '2:5', '2:6'], start: '2:5', cc: 21,
	level: \lkLevel, tone: \lkBright),
lkCtl: { |ce, num, v, send|
	switch(num,
		1, { ce.setState(\lkLevel, v, send) },
		22, { ce.setState(\lkBright, v, send) })
},
// The drum pads: 8 FX, one per pad column, its two variants on the two rows (pads 1-8 = notes 36-43, 9-16 = 44-51).
// A pad sounds when it is let go; while it is held, the Launchkey knobs 1-8 set its own Pitch (±1 octave), Filter,
// Length, Space, Echo, Drive, Width and Level (±12 dB), kept per pad until the next load (~ce.lkPadKnob).
// Metal, radio, accents and the tails are lsd-fx-2's fx stems, played through their keys hooks into their own strips
// (the track's fx columns, ~ce.fxPad); the riser is that stem's riser as a one-shot; Braaam, crash and voices are
// 017-lsd-fx-2's pads. Pitched FX sit on the root (F, moved by Tune).
lkNote: { |ce, note, vel, chan|
	var i = (note - 36).asInteger, row = (i / 8).floor, fx = i % 8, tr = ce.track, fr = tr[\frame], thin = ("c" ++ ce.thinBus).asSymbol;
	var root = fr.degMidi(0, 3, tr.chapter !? { |c| c.now } ? 0);
	var k = { |n, default| ce.lkPadKnob(note.asInteger, n, default) }, now = thisThread.seconds;
	var pitch = 2 ** ((2 * k.(1, 0.5)) - 1), filter = 64 ** (k.(2, 1) - 1), len = 2 ** ((2 * k.(3, 0.5)) - 1);
	var space = k.(4, 0), echo = k.(5, 0), drive = 0.9 * k.(6, 0), width = 2 * k.(7, 0.5), level = (24 * (k.(8, 0.5) - 0.5)).dbamp;
	// the low-pass: Fog / Tension at the hit, the shot's own at most
	var cut = { |own| ((18000 * (0.06 ** ce.val(fogCC)) * (1 + (1.5 * ce.val(tensionCC))))).clip(80, 18000).min(own ? 18000) };
	var base = { |lane, own| (lpOn: 1, lo: cut.(own), hi: cut.(own), tone: 1, thinF: thin, lane: lane) };
	var sample = { |file, tag, gain, rate = 1, own|
		[ce.note(\sdSampleMod, base.(\shots, own) ++ (buf: ce.sampleBuffers[file], stereoIn: (ce.sampleMono[file] != true).asInteger,
			rate: rate, hold: -1, amp: gain * vel, g: gain * vel, tag: tag, a: 0.001, d: 0.001, s: 1, r: 0.01))] };
	// a shot with a length (seconds) ignores new hits until it has played out
	var once = { |secs, f| ce.lkOnce = ce.lkOnce ? (); if((ce.lkOnce[i] ? -1) > now) { [] } { ce.lkOnce[i] = now + secs; f.value } };
	var riser = { |bars, inF|
		var col = tr[\backing]['f:4'], kit = ce.kitOf(col), n = 16 * bars, off = if(inF) { 0 } { 1.0.rand2 }, out = List[];
		var lp = (lpOn: 1, bright: 0.5, lo: 2000, hi: 16000, tone: kit[\tone]);
		n.do { |s| var p = s / n, t = s / 16;
			out.add(kit[\noise].(0, vel * (0.1 + (0.9 * p * p)), lp ++ (at: s, hold: 1, bp: 300 * (25 ** (p + (0.15 * off))), bpq: 1.5,
				pan: 0.5 + ((0.2 + (0.25 * p)) * sin(2pi * t * (2 + (6 * p))))) ++ kit[\adsr].(0.03, nil, 1, 0.12)));
			out.add(kit[\noise].(0, vel * 0.5 * p, lp ++ (at: s, hold: 1, bp: 6000 * ((1 / 12) ** p), bpq: 7,
				pan: 0.5 - (0.3 * sin(2pi * t * 3))) ++ kit[\adsr].(0.03, nil, 1, 0.12)));
			if(inF) { out.add(kit[\syn].(\sawtooth, root + (12 * p), vel * 0.06 * p, lp ++ (at: s, hold: 1) ++ kit[\adsr].(0.01, nil, 1, 0.05))) } };
		(notes: out.reject { |x| x.amp <= 0 }, lanes: ce.stemBus[col[\stemName]], stem: \lkFx, col: col) };
	var braaam = { |bright| once.(3.5, {
		// Braaam: a huge chord on F (F1, F2 detuned, C3, the tritone B2), the filter opening slowly (2 octaves), driven,
		// over a sine boom that falls onto F1; bright: the filter starts higher and the top is a fifth up
		var bv = vel * 0.5, env = ce.sdADSR(0.08, 1.2, 0.6, 2.5), fe = ce.sdADSR(0.3, 1.5, nil, nil, [0.005, 0.14, 0, 0.1]);
		var t = root - 24 - 29, common = base.(\braaam, if(bright) { 4000 } { 1400 }) ++ (hold: 16, lpenv: 2, la: fe[0], ld: fe[1], ls: fe[2], lr: fe[3], shape: 0.5);
		[[2, 29, 0.5, -1], [2, 41.15, 0.4, 0.3], [2, 40.85, 0.4, 0.7], [3, if(bright) { 55 } { 48 }, 0.18, -1], [2, 47, 0.2, -1]].collect { |x|
			ce.note(\sdSynthMod, common ++ (wave: x[0], freq: (x[1] + t).midicps, amp: x[2] * bv, pan: x[3], a: env[0], d: env[1],
				s: env[2], r: env[3], tag: ["", "", "sawtooth", "square"][x[0]], g: x[2] * bv, midi: x[1] + t)) }
		++ [ce.note(\sdSynthMod, common ++ (wave: 0, freq: (29 + t).midicps, amp: 0.9 * bv, penv: 12, pa: 0.001, pd: 0.4, ps: 0.001,
			pr: 0.01, a: 0.005, d: 1.5, s: 0, r: 2.5, tag: "sine", g: 0.9 * bv, midi: 29 + t))] }) };
	// each pad's level (dB), so every shot peaks near the others (about −16 LUFS-M, Braaam and crash a little louder)
	var padDb = [24, 16.5, 0, 11, 8, 18.5, 0, 0, 26, 13, 0, 11, 9, 18.5, 15.5, 0], out;
	if(chan != 9) { [] } {
		out = switch(fx,
			0, { if(row == 0) { riser.(2, true) } { riser.(1, false) } },
			1, { ce.fxPad('f:4', [4, 7][row], root, vel) },
			2, { braaam.(row == 1) },
			3, { ce.fxPad('f:1', [1, 3][row], 60, vel) },
			4, { ce.fxPad('f:3', 0, root + [12, -12][row], vel) },
			5, { ce.fxPad('f:2', [7, 1][row], root, vel) },
			6, { if(row == 0) { sample.("tr909/cr-00.wav", "rolandtr909_cr", 0.54, -0.6) } { ce.fxPad('f:4', 5, root, vel) } },
			7, { if(row == 0) { sample.("voice/brace.wav", "brace", 0.8) }
				{ once.(14.6, { sample.("voice/in_the_vast.flac", "vast", 0.8) }) } });
		// the pad's own knobs; an fx column's shot follows the mod wheel as the other pads do, its column's room and
		// echo take Space and Echo
		(if(out.isKindOf(Event)) { out[\notes] } { out }).do { |n| if(n[\instrument].notNil) {
			n[\post] = (n[\post] ? 1) * padDb[i].dbamp * level * if(out.isKindOf(Event)) { ce.noteLevel(\lk, nil) } { 1 };
			n[\freq] !? { |f| n[\freq] = f * pitch }; n[\rate] !? { |r| n[\rate] = r * pitch };
			n[\lo] !? { |f| n[\lo] = (f * filter).max(60) }; n[\hi] !? { |f| n[\hi] = (f * filter).max(60) };
			if(filter < 1 and: { (n[\lpOn] ? 0) == 0 }) { n.putAll((lpOn: 1, bright: 0, lo: 18000 * filter, hi: 18000 * filter)) };
			if((n[\hold] ? 1) > 0) { n[\hold] = (n[\hold] ? 1) * len };
			n[\d] !? { |d| n[\d] = d * len }; n[\r] !? { |r| n[\r] = r * len };
			n[\shape] = (n[\shape] ? 0).max(drive);
			n[\pan] !? { |p| if(p >= 0) { n[\pan] = (0.5 + ((p - 0.5) * width)).clip(0, 1) } } } };
		if(out.isKindOf(Event)) { var col = out[\col], st = col[\colCode][\states] ? (), send = { |m| ce.server.sendMsg(*m) };
			st[\room] !? { |r| col.setState(\room, r + ((0.95 - r) * space), send) };
			st[\echo] !? { |e| col.setState(\echo, e + ((0.7 - e) * echo), send) } } {
			ce.setState(\lkRoom, 0.3 + (0.65 * space), { |m| ce.server.sendMsg(*m) });
			ce.setState(\lkRoomB, 0.9 + (0.05 * space), { |m| ce.server.sendMsg(*m) });
			ce.setState(\lkEcho, 0.7 * echo, { |m| ce.server.sendMsg(*m) }) };
		out
	}
},
// web UI: the names of the 16 drum pads (pads 1-8 = notes 36-43, 9-16 = 44-51)
lkPadRelease: true,
lkPadKnobNames: ["Pitch", "Filter", "Length", "Space", "Echo", "Drive", "Width", "Level"],
lkPadNames: ["Riser F", "Boom tail", "Braaam", "Clank", "Accent hi", "Deep space", "Crash rev", "Brace",
	"Riser", "Dive tail", "Braaam hi", "Gong", "Accent lo", "Morse", "Laser", "Vast"],
)
)
