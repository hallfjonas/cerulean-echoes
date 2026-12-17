// Column code of three preset tom voices of the perc synth (020; the congas' three are perc-voices-congas.scd): each
// knob is one voice's level (0 = out), each voice its own fixed sound and groove, all on degrees of the chord root in
// the mood's scale (frame.degMidi, rootAt), so the global Tune moves them too. Low toms: deep root and fifth. Gong toms:
// metal, long, in echo and room. Grind toms: short, driven ghost notes. Three patterns (Sparse, Groove, Busy); button 2
// held: every voice plays its busy figure. A figure is 16 steps, a digit the scale degree, "." a rest.
(
var voices = [
	(knob: \k1, lane: \low, oct: 2, decay: 0.6, metal: 0, grit: 0.2, gain: 1,
		figs: ["0.....4.....0...", "0..0..4...0..2..", "0.00..4.0..4.2.0"]),
	(knob: \k2, lane: \gong, oct: 3, decay: 0.9, metal: 0.8, grit: 0, gain: 0.7,
		figs: ["........4.......", "......7.......4.", "..4...7...2...4."]),
	(knob: \k3, lane: \grind, oct: 3, decay: 0.25, metal: 0.1, grit: 0.8, gain: 0.75,
		figs: ["..0.......0.....", "..0.2...0..2.4..", ".20.2.40.2.0.42."])];
(
strip: (lanes: [(name: \low, orbit: 1, roomR: 0.12, echoSend: 0), (name: \gong, orbit: 2, roomR: 0.6, echoSend: 0.4),
	(name: \grind, orbit: 1, roomR: 0.2, echoSend: 0.1)]),
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor, s = k % 16, out = List[];
	var pat = if(col.held(\b2)) { 2 } { col[\patLatch].atBar(b) }, root = fr.rootAt(tr, b), mood = tr.chapterAt(b);
	voices.do { |v| var lv = col.knob(v[\knob]), c = v[\figs][pat][s];
		if(lv > 0 and: { c != $. }) {
			var m = fr.degMidi(c.digit + root, v[\oct], mood), p = ((m.midicps / 25).log / 64.log).clip(0, 1);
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
