// Column code of three preset voices of the perc synth (020; the congas' three are perc-voices-congas.scd): each knob
// is one voice's level (0 = out), each voice its own fixed sound and groove, all on degrees of the chord root in the
// mood's scale (frame.degMidi, rootAt; in a frame without them, the chord's own scale), so the global Tune moves them
// too. Low toms: deep root and fifth. Gong toms: metal, long, in echo and room. Space bongos: 008's soft tuned sine
// bongos and 909 rimshot (techno-perc.scd), their notes now degrees of the chord, panning slowly, in some room.
// Button 1 (grve 1-3): the groove, the bongos' Pillow, Gallop and 3-3-2, the toms' figures shifted. Button 2 (cplx 1-4,
// the stem's step mode, at the next bar): 1 the figures as written; 2 the toms one step busier and the bongos'
// fingertip ghost notes; 3 the toms busiest and the bongos' little rolls; 4 as 3 and a bongo run down over the last
// beat; each part only while its voice's knob is up.
// A tom figure is 16 steps, a digit the scale degree, "." a rest; a bongo note [degree, octave].
(
var voices = [
	(knob: \k1, lane: \low, oct: 2, decay: 0.6, metal: 0, grit: 0.2, gain: 1,
		figs: ["0.....4.....0...", "0..0..4...0..2..", "0.00..4.0..4.2.0"]),
	(knob: \k2, lane: \gong, oct: 3, decay: 0.9, metal: 0.8, grit: 0, gain: 0.7,
		figs: ["........4.......", "......7.......4.", "..4...7...2...4."])];
var shift = [0, 2, 3];
// 008's bongo lines (F, A flat, C, E flat over F) as [degree, octave] of the chord root
var nt = { |name| var d = (f: 0, ab: 2, c: 4, eb: 6)[name.drop(-1).asSymbol], o = name.last.digit;
	[d, if(d >= 4) { o - 1 } { o }] };
var steps = { |str| var l = str.split($ ).reject(_.isEmpty), d = Dictionary[], n = 16 / l.size;
	l.do { |x, i| if(x != "~") { d[(i * n).asInteger] = nt.(x) } }; d };
var low = ["f4 ~ ~ f4 ~ c5 ~ ~", "f4 ~ f4 ~ ~ f4 ~ c5", "f4 ~ ~ f4 ~ ~ f4 ~"].collect(steps);
var high = ["~ c6 ~ f5 ~ ~ c6 ~", "~ f5 ~ ~ c6 ~ f5 ~", "~ ~ c6 ~ ~ ~ ~ f5 ~ ~ c6 ~ ~ ~ f5 ~"].collect(steps);
var ghost1 = steps.("~ ~ eb5 ~ ~ ab5 ~ c5"), ghost2 = steps.("~ c6 ~ ab5 c6 ~ eb5 ~ c5 ~ ~ eb5 ~ c5 ab5 ~");
var run = steps.("f5 eb5 c5 ab4 f5 eb5 c5 ab4 c5 ab4 f4 eb4 f4 ~ f4 ~");
(
strip: (lanes: [(name: \low, orbit: 1, roomR: 0.12, echoSend: 0), (name: \gong, orbit: 2, roomR: 0.6, echoSend: 0.4),
	(name: \bongos, orbit: 2, roomR: 0.35, echoSend: 0.15)]),
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor, s = k % 16, out = List[];
	var grv = col[\patLatch].atBar(b), cx = col[\ce].cplxLift(col[\b2Latch] !? { |l| l.atBar(b) } ? 0);
	// a scale degree of the chord root: the frame's degMidi where it has one (019, 020), else the chord's own scale
	var note = { |deg, oct| if((fr !? { fr[\degMidi] }).notNil and: { fr[\rootAt].notNil }) { fr.degMidi(deg + fr.rootAt(tr, b), oct, tr.chapterAt(b)) } {
		var ch = col.chordAt(b), r = ch[\root] % 12, sc = ch[\scale] ? [5, 7, 8, 10, 0, 1, 3], d = (sc.indexOf(r) ? 0) + deg.round.asInteger;
		(12 * (oct + 1)) + r + ((sc.wrapAt(d) - r) % 12) + (12 * (d / sc.size).floor) } };
	var lvB = col.knob(\k3), pan = 0.15 + (0.7 * ce.sine((k / 16) / 13.3));
	var lp = (lpOn: 1, bright: 0.5, lo: 700, hi: 5000, tone: kit[\fog], pan: pan);
	var bongo = { |x, dec, g| out.add(kit[\syn].(\sine, note.(x[0], x[1]), g * 1.6 * lvB, lp ++ (hold: 1, lane: \bongos)
		++ kit[\adsr].(nil, dec, 0, dec / 2))) };
	voices.do { |v| var lv = col.knob(v[\knob]), c = v[\figs][cx.min(2)][(s - shift[grv]) % 16];
		if(lv > 0 and: { c != $. }) {
			var m = note.(c.digit, v[\oct]), p = ((m.midicps / 25).log / 64.log).clip(0, 1);
			var g = lv * v[\gain] * (if(s % 4 == 0) { 1 } { 0.7 }) * (0.9 + (0.2 * ce.rand((k * 0.37) + v[\oct])));
			out.add(ce.note(\softTom, (tonePitch: p, envDecay: 0.35 + (0.55 * v[\decay]), amp: g * (1 - (0.3 * v[\grit])), g: g,
				tag: "tom", thinF: kit[\thin], tone: kit[\fog], lane: v[\lane], noiseType: if(v[\metal] > 0.05) { 2 } { 0 },
				noiseLevel: 0.3 + (0.5 * v[\metal]), noiseColour: 0.45 + (0.4 * v[\metal]),
				driveOn: (v[\grit] > 0.02).asInteger, driveType: 0, driveAmount: 0.15 + (0.6 * v[\grit]),
				driveLevel: 0.3 + (0.6 * v[\grit]), driveTone: 0.45 - (0.25 * v[\grit]), driveBias: 0.35 * v[\grit])));
			if(v[\metal] > 0.05) { out.add(kit[\syn].(\sine, m + 12, 0.12 * v[\metal] * g, (fmi: 1 + (3 * v[\metal]), fmh: 1.41,
				hold: 1, lane: v[\lane], shape: 0.5 * v[\grit]) ++ kit[\adsr].(0.001, 0.08 + (0.5 * v[\decay]), 0, 0.05))) } } };
	if(lvB > 0) {
		low[grv][s] !? { |x| bongo.(x, 0.085, 0.55) };
		high[grv][s] !? { |x| bongo.(x, 0.045, 0.7) };
		if(s == 12) { out.add(kit[\smp].("tr909/rim-00.wav", "RolandTR909_rim:0", 0.45 * lvB, lp ++ (lane: \bongos), \sdSampleMod)) };
		if(cx >= 1) { ghost1[s] !? { |x| bongo.(x, 0.035, 0.25) } };
		if(cx >= 2) { ghost2[s] !? { |x| bongo.(x, 0.025, 0.45) } };
		if(cx >= 3 and: { s >= 12 }) { run[(s - 12) * 4] !? { |x| bongo.(x, 0.05, 0.6) } } };
	out
}
)
)
