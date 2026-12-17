// Column code of three preset tom voices of the perc synth (020; the congas' three are perc-voices-congas.scd): each
// knob is one voice's level (0 = out), each voice its own fixed sound and groove, all on degrees of the chord root in
// the mood's scale (frame.degMidi, rootAt; in a frame without them, the chord's own scale), so the global Tune moves them too. Low toms: deep root and fifth. Gong toms:
// metal, long, in echo and room. Space bongos: cosmic bongos, the 727 bongos with a sci-fi synth on
// every hit (a zap that falls, every other one rising, an inharmonic FM ring), drifting across the stereo field deep in
// a hall and long echo, their degree moving from bar to bar; every fourth bar a long glide from above and a Visco space
// drum. Three patterns (Sparse, Groove, Busy); button 2
// held: every voice plays its busy figure. A figure is 16 steps, a digit the scale degree, "." a rest.
(
var voices = [
	(knob: \k1, lane: \low, oct: 2, decay: 0.6, metal: 0, grit: 0.2, gain: 1,
		figs: ["0.....4.....0...", "0..0..4...0..2..", "0.00..4.0..4.2.0"]),
	(knob: \k2, lane: \gong, oct: 3, decay: 0.9, metal: 0.8, grit: 0, gain: 0.7,
		figs: ["........4.......", "......7.......4.", "..4...7...2...4."]),
	(knob: \k3, lane: \space, oct: 4, gain: 0.3, bongo: true, files: [["tr727/perc-03.wav", 67], ["tr727/perc-02.wav", 72]],
		figs: ["...4.......2....", "......44......2.", "..2...42...4..24"])];
(
strip: (lanes: [(name: \low, orbit: 1, roomR: 0.12, echoSend: 0), (name: \gong, orbit: 2, roomR: 0.6, echoSend: 0.4),
	(name: \space, orbit: 2, roomR: 0.65, echoSend: 0.55)]),
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor, s = k % 16, out = List[];
	var pat = if(col.held(\b2)) { 2 } { col[\patLatch].atBar(b) };
	// a scale degree of the chord root: the frame's degMidi where it has one (019, 020), else the chord's own scale
	var note = { |deg, oct| if((fr !? { fr[\degMidi] }).notNil and: { fr[\rootAt].notNil }) { fr.degMidi(deg + fr.rootAt(tr, b), oct, tr.chapterAt(b)) } {
		var ch = col.chordAt(b), r = ch[\root] % 12, sc = ch[\scale] ? [5, 7, 8, 10, 0, 1, 3], d = (sc.indexOf(r) ? 0) + deg.round.asInteger;
		(12 * (oct + 1)) + r + ((sc.wrapAt(d) - r) % 12) + (12 * (d / sc.size).floor) } };
	voices.do { |v| var lv = col.knob(v[\knob]), c = v[\figs][pat][s];
		if(v[\bongo] == true and: { lv > 0 } and: { (b % 4) == 3 } and: { s == 12 }) {
			out.add(kit[\smp].("viscospacedrum/misc-00.wav", "space drum", 0.25 * lv, (lpOn: 1, bright: 0.5, lo: 2000, hi: 12000,
				tone: kit[\fog], pan: 0.5), \sdSampleMod).put(\lane, v[\lane])) };
		if(v[\bongo] == true and: { lv > 0 } and: { c != $. }) {
			var m = note.(c.digit + [0, 2, -1, 4][b % 4], v[\oct]), f = v[\files].wrapAt(s div: 4);
			var g = lv * v[\gain] * (0.9 + (0.2 * ce.rand((k * 0.37) + v[\oct])));
			var pan = 0.5 + (0.4 * sin(2pi * k / 24)), up = (s div: 2).odd;
			out.add(kit[\smp].(f[0], "bongo", g, (lpOn: 1, bright: 0.6, lo: 1500, hi: 14000, tone: kit[\fog],
				pan: pan, rate: 2 ** ((m - f[1]) / 12)), \sdSampleMod).put(\lane, v[\lane]));
			out.add(kit[\syn].(\sine, m, 0.35 * g, (penv: if(up) { -7 } { 12 }, pa: 0.001, pd: 0.06 + (0.12 * ce.rand(k * 0.23)),
				ps: 0.001, pr: 0.01, fmi: 0.6, fmh: 1.37, hold: 1, lane: v[\lane], pan: 1 - pan) ++ kit[\adsr].(0.001, 0.25, 0, 0.1))) };
		if(v[\bongo] == true and: { lv > 0 } and: { (b % 4) == 3 } and: { s == 0 }) {
			out.add(kit[\syn].(\sine, note.(4, v[\oct] + 1), 0.1 * lv, (penv: 24, pa: 0.001, pd: 2.5, ps: 0.001,
				pr: 0.01, fmi: 0.3, fmh: 1.37, hold: 12, lane: v[\lane], pan: 0.5) ++ kit[\adsr].(0.05, 2.5, 0, 0.5))) };
		if(v[\bongo] != true and: { lv > 0 } and: { c != $. }) {
			var m = note.(c.digit, v[\oct]), p = ((m.midicps / 25).log / 64.log).clip(0, 1);
			var g = lv * v[\gain] * (if(s % 4 == 0) { 1 } { 0.7 }) * (0.9 + (0.2 * ce.rand((k * 0.37) + v[\oct])));
			out.add(ce.note(\softTom, (tonePitch: p, envDecay: 0.35 + (0.55 * v[\decay]), amp: g * (1 - (0.3 * v[\grit])), g: g,
				tag: "tom", thinF: kit[\thin], tone: kit[\fog], lane: v[\lane], noiseType: if(v[\metal] > 0.05) { 2 } { 0 },
				noiseLevel: 0.3 + (0.5 * v[\metal]), noiseColour: 0.45 + (0.4 * v[\metal]),
				driveOn: (v[\grit] > 0.02).asInteger, driveType: 0, driveAmount: 0.15 + (0.6 * v[\grit]),
				driveLevel: 0.3 + (0.6 * v[\grit]), driveTone: 0.45 - (0.25 * v[\grit]), driveBias: 0.35 * v[\grit])));
			if(v[\metal] > 0.05) { out.add(kit[\syn].(\sine, m + 12, 0.12 * v[\metal] * g, (fmi: 1 + (3 * v[\metal]), fmh: 1.41,
				hold: 1, lane: v[\lane], shape: 0.5 * v[\grit]) ++ kit[\adsr].(0.001, 0.08 + (0.5 * v[\decay]), 0, 0.05))) } } };
	out
}
)
)
