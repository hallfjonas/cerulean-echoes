// The bongos wheel of 021: four voices of 020's perc synth (perc-voices-congas.scd, and the space bongos of
// perc-voices-toms.scd) round one knob. Knob 1 (Bongos), points a fifth apart, straight lines between: off (0 = 100 %),
// congas (a warm tumbao), echo bongos (answers deep in echo and room), space bongos (soft tuned sine bongos and a 909
// rim, panning slowly), metal bells (agogo and cowbell with an FM bell). Each voice keeps its own groove, on degrees of
// the chord root in the mood's scale (frame.degMidi, rootAt; in a frame without them, the chord's own scale).
// Button 1: Straight; Groove, every figure moved its own way; Sparse, straight with one step less Complexity. Knob 2: every voice's room. Knob 3 (Complexity) in four
// steps: sparse; the groove figures and the bongos' fingertip ghosts; the busy ones and little rolls; and a run down
// over the last beat. Button 2 held: that run on every 16th.
// A figure is 16 steps, a digit the scale degree, "." a rest; a space bongo note [degree, octave].
(
var voices = [
	(lane: \congas, oct: 3, shift: [0, 3, 0], decay: 0.5, metal: 0, grit: 0.15, gain: 0.24, files: [["tr727/perc-04.wav", 60]],
		figs: ["0.......0..2....", "..2.0..4..2.0...", "0.20.4.20.20.4.2"]),
	(lane: \echo, oct: 4, shift: [0, 2, 0], decay: 0.3, metal: 0, grit: 0, gain: 0.3,
		files: [["tr727/perc-03.wav", 67], ["tr727/perc-02.wav", 72]],
		figs: ["...........4....", "...4.......2..0.", ".4..2..4..0..2.4"]),
	nil,   // the space bongos, below
	(lane: \bells, oct: 5, shift: [0, 4, 0], decay: 0.4, metal: 0.9, grit: 0.1, gain: 0.2,
		files: [["tr727/perc-00.wav", 84], ["tr727/perc-01.wav", 79], ["tr808/cb-00.wav", 79]],
		figs: ["0...............", "0..2..4...4.2...", "0.2.4..2.4.0.2.7"])];
// 008's bongo lines (F, A flat, C, E flat over F) as [degree, octave] of the chord root
var nt = { |name| var d = (f: 0, ab: 2, c: 4, eb: 6)[name.drop(-1).asSymbol], o = name.last.digit;
	[d, if(d >= 4) { o - 1 } { o }] };
var steps = { |str| var l = str.split($ ).reject(_.isEmpty), d = Dictionary[], n = 16 / l.size;
	l.do { |x, i| if(x != "~") { d[(i * n).asInteger] = nt.(x) } }; d };
var low = ["f4 ~ ~ f4 ~ c5 ~ ~", "f4 ~ f4 ~ ~ f4 ~ c5", "f4 ~ ~ ~ ~ c5 ~ ~"].collect(steps);
var high = ["~ c6 ~ f5 ~ ~ c6 ~", "~ f5 ~ ~ c6 ~ f5 ~", "~ ~ ~ f5 ~ ~ ~ ~"].collect(steps);
var ghost1 = steps.("~ ~ eb5 ~ ~ ab5 ~ c5"), ghost2 = steps.("~ c6 ~ ab5 c6 ~ eb5 ~ c5 ~ ~ eb5 ~ c5 ab5 ~");
var run = steps.("f5 eb5 c5 ab4");
// the rooms at Reverb's default (40 %) are 020's
var rooms = (congaRoom: 0.2, echoRoom: 0.65, spaceRoom: 0.35, bellRoom: 0.35);
var amount = { |v, start| if(v <= 0.4) { v.linlin(0, 0.4, 0, start) } { v.linlin(0.4, 1, start, 0.95) } };
(
states: rooms,
strip: (lanes: [(name: \congas, orbit: 1, roomR: \congaRoom, echoSend: 0), (name: \echo, orbit: 2, roomR: \echoRoom, echoSend: 0.6),
	(name: \space, orbit: 2, roomR: \spaceRoom, echoSend: 0.15), (name: \bells, orbit: 1, roomR: \bellRoom, echoSend: 0.15)]),
update: { |col, send| rooms.keysValuesDo { |name, start| col.setState(name, amount.(col.knob(\k2), start), send) } },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor, s = k % 16, out = List[];
	var grv = col[\patLatch].atBar(b), cx = ((col.knob(\k3) * 3).round.asInteger - (grv == 2).binaryValue).max(0), w = ce.wheelLevels(col.knob(\k1), 5);
	var fill = col.held(\b2) or: { cx >= 3 and: { s >= 12 } };
	var note = { |deg, oct| if((fr !? { fr[\degMidi] }).notNil and: { fr[\rootAt].notNil }) { fr.degMidi(deg + fr.rootAt(tr, b), oct, tr.chapterAt(b)) } {
		var ch = col.chordAt(b), r = ch[\root] % 12, sc = ch[\scale] ? [5, 7, 8, 10, 0, 1, 3], d = (sc.indexOf(r) ? 0) + deg.round.asInteger;
		(12 * (oct + 1)) + r + ((sc.wrapAt(d) - r) % 12) + (12 * (d / sc.size).floor) } };
	var pan = 0.15 + (0.7 * ce.sine((k / 16) / 13.3));
	var soft = (lpOn: 1, bright: 0.5, lo: 700, hi: 5000, tone: kit[\fog], pan: pan, lane: \space);
	var bongo = { |x, dec, g| out.add(kit[\syn].(\sine, note.(x[0], x[1]), g * 1.07 * w[2], soft ++ (hold: 1)
		++ kit[\adsr].(nil, dec, 0, dec / 2))) };
	voices.do { |v, i| if(v.notNil and: { w[i] > 0 }) { var c = v[\figs][cx.min(2)][(s - v[\shift][grv]) % 16];
		if(fill) { c = "7420"[s % 4] };
		if(c != $.) {
			var m = note.(c.digit, v[\oct]), f = v[\files].wrapAt(c.digit + (s div: 4));
			var g = w[i] * v[\gain] * (if(s % 4 == 0) { 1 } { 0.7 }) * (0.9 + (0.2 * ce.rand((k * 0.41) + v[\oct])));
			var x = kit[\smp].(f[0], "perc", g * (1 - (0.35 * v[\grit])), (lpOn: 1, bright: 0.5, lo: 1000 * (1 - (0.5 * v[\grit])),
				hi: 12000 * (1 - (0.5 * v[\grit])), tone: kit[\fog], rate: 2 ** ((m - f[1]) / 12), shape: 0.6 * v[\grit],
				pan: 0.5 + (0.3 * (ce.rand((k * 0.13) + v[\oct]) - 0.5)), hold: 0.5 + (3.5 * v[\decay]), lane: v[\lane])
				++ kit[\adsr].(0.001, nil, 1, 0.02 + (0.2 * v[\decay])), \sdSampleMod);
			out.add(x);
			if(v[\metal] > 0.05) { out.add(kit[\syn].(\sine, m + 12, 0.25 * v[\metal] * g, (fmi: 1 + (3 * v[\metal]), fmh: 1.41,
				hold: 1, lane: v[\lane], pan: x[\pan], shape: 0.5 * v[\grit]) ++ kit[\adsr].(0.001, 0.06 + (0.4 * v[\decay]), 0, 0.04))) } } } };
	if(w[2] > 0) {
		low[grv][s] !? { |x| bongo.(x, 0.085, 0.55) };
		high[grv][s] !? { |x| bongo.(x, 0.045, 0.7) };
		if(s == 12) { out.add(kit[\smp].("tr909/rim-00.wav", "RolandTR909_rim:0", 0.3 * w[2], soft, \clap909)) };
		if(cx >= 1) { ghost1[s] !? { |x| bongo.(x, 0.035, 0.25) } };
		if(cx >= 2) { ghost2[s] !? { |x| bongo.(x, 0.025, 0.45) } };
		if(fill) { run[(s % 4) * 4] !? { |x| bongo.(x, 0.05, 0.6) } } };
	out
}
)
)
