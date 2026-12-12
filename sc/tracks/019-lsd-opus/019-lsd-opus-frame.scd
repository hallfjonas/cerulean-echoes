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
// @lk pad.k1 Pitch | drum pads (bank B): natural ↔ an octave down.
// @lk pad.k2 Pad Fog | drum pads: clear ↔ muffled, like the global Fog.
// @lk pad.k3 Pad Thin | drum pads: full ↔ thin.
// @lk pad.k4 Pad Drive | drum pads: clean ↔ driven.
// @lk pad.k5 Pad Spread | drum pads: all in the middle ↔ pad 1 left, pad 16 right.
// @lk pad.k6 Pad Boost | drum pads: as played ↔ louder.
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
states: (lkLevel: 0, lkBright: 0.5),
samples: ["tr909/bd-01.wav", "tr909/oh-00.wav", "tr909/hh-00.wav",
	// the Launchkey's drum pads (as 008): drum-machine one-shots, Dirt-Samples (strudel.cc's default samples), the spoken samples
	"voice/brace.wav", "voice/piece_of_paper.flac", "voice/plaenterwald_wine_and_cheese.flac", "voice/plaenterwald.flac",
	"voice/lw.wav", "voice/the_creatures_have_begun_illumination.flac", "voice/the_evening_does_not_end.flac", "voice/in_the_vast.flac",
	"tr909/lt-00.wav", "tr909/rim-00.wav", "tr909/cr-00.wav", "tr808/sh-00.wav", "dirt/space-00.wav", "dirt/wind-00.wav"],

stems: [
	(name: \lk, sounds: [\sdSampleMod, \sdSynthMod], level: \lkLevel, tensionEcho: false, thin: false,
		lanes: [(name: \shots, orbit: 1, level: 1.0, roomR: 0.3), (name: \lt, orbit: 1, level: 1.0, roomR: 0.5),
			(name: \rim, orbit: 1, level: 1.0, roomR: 0.3, echoSend: 0.4), (name: \braaam, orbit: 1, level: 1.0, roomR: 0.9),
			(name: \space, orbit: 1, level: 1.0, roomR: 0.9), (name: \wind, orbit: 1, level: 1.0, roomR: 0.8)]),
],
// the Launchkey's start values: the mod wheel at a third, the key tone neutral
lkStart: (1: 0.34, 22: 0.5, 28: 1),
// LAUNCHKEY MK4 25 (optional; live: sc/lib/controls.scd calls these). The keys play one Mode 2 column (lkKeys,
// sc/lib/stemtrack.scd; every one has a keys hook in its code, the FM mallets loop, 2:5, at the start): a second player on the
// keys, the first one shaping the column on the Launch Control. Its knobs and buttons reach the keys, its fader does
// not (it keeps playing its own hits). Knob 1 (CC 21) picks the column, the mod wheel (CC 1) is the keys' level,
// knob 2 (CC 22) their tone (the filter range × 0.25 … 4, neutral at half), knob 8 (CC 28) the key pan spread; bank B
// (CC 31-38) = the drum pads: 1 pitch, 2 fog, 3 thin, 4 drive, 5 spread, 6 boost.
lkKeys: (slots: ['2:1', '2:2', '2:3', '2:4', '2:5', '2:6'], start: '2:5', cc: 21,
	level: \lkLevel, tone: \lkBright),
lkCtl: { |ce, num, v, send|
	switch(num,
		1, { ce.setState(\lkLevel, v, send) },
		22, { ce.setState(\lkBright, v, send) })
},
// the drum pads only: the keys play the column lkKeys picks
lkNote: { |ce, note, vel, chan|
	var k = { |n| ce.lkCC[20 + n] }, nl = 0.25 + (1.75 * k.(5));   // the Braaam's length in bars (knob 5)
	var thin = ("c" ++ ce.thinBus).asSymbol;
	if(chan != 9) { [] } {
		// drum pads 36-51 (Drum mode): the spoken samples (left half), drum one-shots, a synth drop hit, Dirt-Samples
		var shots = [
			(file: "voice/brace.wav", tag: "brace"),
			(file: "voice/piece_of_paper.flac", tag: "paper", gain: 0.99),
			(file: "voice/plaenterwald_wine_and_cheese.flac", tag: "wine", gain: 0.98, once: 5.33),
			(file: "voice/plaenterwald.flac", tag: "plaenterwald", gain: 1.45),
			(file: "voice/lw.wav", tag: "lw", gain: 0.56),
			(file: "voice/the_creatures_have_begun_illumination.flac", tag: "creatures", once: 4.52),
			(file: "voice/the_evening_does_not_end.flac", tag: "noend", gain: 0.76, once: 10.19),
			(file: "voice/in_the_vast.flac", tag: "vast", once: 14.6),
			(file: "tr909/lt-00.wav", tag: "rolandtr909_lt", rate: 0.7, lane: \lt, gain: 0.71),
			(file: "tr909/rim-00.wav", tag: "rolandtr909_rim", rate: 0.8, lane: \rim, gain: 1.19),
			(braaam: true, once: 3.5, lane: \braaam, cutoff: 1400, gain: 0.5),
			(file: "tr909/oh-00.wav", tag: "rolandtr909_oh", rate: 0.9, hp: 3000),
			(file: "tr909/cr-00.wav", tag: "rolandtr909_cr", rate: -0.6, gain: 0.54),
			(file: "tr808/sh-00.wav", tag: "rolandtr808_sh", rate: 0.8, gain: 1.58),
			(file: "dirt/space-00.wav", tag: "space", rate: 0.5, lane: \space, gain: 0.65),
			(file: "dirt/wind-00.wav", tag: "wind", rate: 0.5, lane: \wind, gain: 1.36),
		];
		// gain: the shot's own, else superdough's default 0.8 (the log keeps Strudel's notation: gain × velocity); the
		// Braaam's gain sits it near the other pads
		var i = (note - 36) % 16, sh = shots[i], pm = ce.lkPadMods(i),
			g = (sh[\gain] ? 0.8) * vel * pm[\gain], gl = (sh[\gain] ? 1) * vel, now = thisThread.seconds;
		// the low-pass: pad knob 2 (CC 32, 18 kHz → 800 Hz) × Fog / Tension at the hit, the shot's own at most
		var tv = (0.06 ** ce.val(fogCC)) * (1 + (1.5 * ce.val(tensionCC)));
		var cut = ((18000 * ((800 / 18000) ** ce.lkPad(2))) * tv).clip(80, 18000).min(sh[\cutoff] ? 18000);
		var base = (lpOn: 1, lo: cut, hi: cut, tone: 1, thinF: thin, lane: sh[\lane] ? \shots, tag: sh[\tag]) ++ pm[\base];
		// a shot with `once` ignores new hits until it has played out
		ce.lkOnce = ce.lkOnce ? ();
		if(sh[\once].notNil and: { (ce.lkOnce[i] ? -1) > now }) { [] } {
			sh[\once] !? { ce.lkOnce[i] = now + sh[\once] };
			if(sh[\braaam] == true) {
				// Braaam: a huge dark chord on F (F1, F2 detuned, C3, the tritone B2), the filter opening slowly (2 octaves),
				// driven (shape 0.5), over a sine boom that falls onto F1
				var env = ce.sdADSR(0.08, 1.2, 0.6, 2.5), fe = ce.sdADSR(0.3, 1.5, nil, nil, [0.005, 0.14, 0, 0.1]), bv = vel * sh[\gain];
				var common = base ++ (hold: nl * 16, lpenv: 2, la: fe[0], ld: fe[1], ls: fe[2], lr: fe[3], shape: 0.5);
				[[2, 29, 0.5, -1], [2, 41.15, 0.4, 0.3], [2, 40.85, 0.4, 0.7], [3, 48, 0.18, -1], [2, 47, 0.2, -1]].collect { |x|
					ce.note(\sdSynthMod, common ++ (wave: x[0], freq: x[1].midicps, amp: x[2] * bv, pan: x[3],
						a: env[0], d: env[1], s: env[2], r: env[3], tag: ["", "", "sawtooth", "square"][x[0]], g: x[2] * bv, midi: x[1])) }
				++ [ce.note(\sdSynthMod, common ++ (wave: 0, freq: 29.midicps, amp: 0.9 * bv, penv: 12, pa: 0.001, pd: 0.4, ps: 0.001, pr: 0.01,
					a: 0.005, d: 1.5, s: 0, r: 2.5, tag: "sine", g: 0.9 * bv, midi: 29))]
			} {
				// no clip or release: the whole sample
				[ce.note(\sdSampleMod, base ++ (buf: ce.sampleBuffers[sh[\file]], stereoIn: (ce.sampleMono[sh[\file]] != true).asInteger,
					rate: (sh[\rate] ? 1) * pm[\rate], hold: -1, amp: g, g: gl, hp: max(sh[\hp] ? 0, pm[\hp]), a: 0.001, d: 0.001, s: 1, r: 0.01))]
			}
		}
	}
},
// web UI: the names of the 16 drum pads (pads 1-8 = notes 36-43, 9-16 = 44-51)
lkPadNames: ["Brace", "Paper", "Wine", "Forest", "Meadow", "Creatures", "No end", "Vast", "Low tom", "Rim echo",
	"Braaam", "Open hat", "Crash reverse", "Shaker", "Space", "Wind"],
)
)
