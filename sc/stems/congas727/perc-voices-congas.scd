// Column code of three preset conga voices of the perc synth (020; the toms' three are perc-voices-toms.scd): each
// knob is one voice's level (0 = out), each voice its own fixed sound and groove, all on degrees of the chord root in
// the mood's scale (frame.degMidi, rootAt; in a frame without them, the chord's own scale): every sample is played at the rate that puts it on its note (base: the
// sample's own pitch, by ear). Congas: a warm tumbao. Echo bongos: answers deep in echo and room. Metal bells: agogo
// and cowbell with an FM bell on top, a clave. Button 1 (grve 1-3): the groove, every voice's figure moved its own way
// (congas 0, 3, 6 sixteenths; bongos 0, 2, 5; bells 0, 4, 2). Button 2 (cplx 1-4, step mode, at the next bar): 1 the
// sparse figures, 2 the groove figures, 3 the busy ones, 4 busy and a conga run down over the last beat; each part
// only while its voice's knob is up.
// A figure is 16 steps, a digit the scale degree, "." a rest.
(
var voices = [
	(knob: \k1, lane: \congas, oct: 3, shift: [0, 3, 6], decay: 0.5, metal: 0, grit: 0.15, gain: 0.24, files: [["tr727/perc-04.wav", 60]],
		figs: ["0.......0..2....", "..2.0..4..2.0...", "0.20.4.20.20.4.2"]),
	(knob: \k2, lane: \bongos, oct: 4, shift: [0, 2, 5], decay: 0.3, metal: 0, grit: 0, gain: 0.3,
		files: [["tr727/perc-03.wav", 67], ["tr727/perc-02.wav", 72]],
		figs: ["...........4....", "...4.......2..0.", ".4..2..4..0..2.4"]),
	(knob: \k3, lane: \bells, oct: 5, shift: [0, 4, 2], decay: 0.4, metal: 0.9, grit: 0.1, gain: 0.2,
		files: [["tr727/perc-00.wav", 84], ["tr727/perc-01.wav", 79], ["tr808/cb-00.wav", 79]],
		figs: ["0...............", "0..2..4...4.2...", "0.2.4..2.4.0.2.7"])];
(
strip: (lanes: [(name: \congas, orbit: 1, roomR: 0.2, echoSend: 0), (name: \bongos, orbit: 2, roomR: 0.65, echoSend: 0.6),
	(name: \bells, orbit: 1, roomR: 0.35, echoSend: 0.15)]),
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor, s = k % 16, out = List[];
	var grv = col[\patLatch].atBar(b), cx = col[\ce].cplxLift(col[\b2Latch] !? { |l| l.atBar(b) } ? 0);
	// a scale degree of the chord root: the frame's degMidi where it has one (019, 020), else the chord's own scale
	var note = { |deg, oct| if((fr !? { fr[\degMidi] }).notNil and: { fr[\rootAt].notNil }) { fr.degMidi(deg + fr.rootAt(tr, b), oct, tr.chapterAt(b)) } {
		var ch = col.chordAt(b), r = ch[\root] % 12, sc = ch[\scale] ? [5, 7, 8, 10, 0, 1, 3], d = (sc.indexOf(r) ? 0) + deg.round.asInteger;
		(12 * (oct + 1)) + r + ((sc.wrapAt(d) - r) % 12) + (12 * (d / sc.size).floor) } };
	voices.do { |v| var lv = col.knob(v[\knob]), c = v[\figs][cx.min(2)][(s - v[\shift][grv]) % 16];
		if(cx >= 3 and: { v[\knob] == \k1 } and: { s >= 12 }) { c = "7420"[s - 12] };
		if(lv > 0 and: { c != $. }) {
			var m = note.(c.digit, v[\oct]), f = v[\files].wrapAt(c.digit + (s div: 4));
			var g = lv * v[\gain] * (if(s % 4 == 0) { 1 } { 0.7 }) * (0.9 + (0.2 * ce.rand((k * 0.41) + v[\oct])));
			var x = kit[\smp].(f[0], "perc", g * (1 - (0.35 * v[\grit])), (lpOn: 1, bright: 0.5, lo: 1000 * (1 - (0.5 * v[\grit])),
				hi: 12000 * (1 - (0.5 * v[\grit])), tone: kit[\fog], rate: 2 ** ((m - f[1]) / 12), shape: 0.6 * v[\grit],
				pan: 0.5 + (0.3 * (ce.rand((k * 0.13) + v[\oct]) - 0.5)), hold: 0.5 + (3.5 * v[\decay]))
				++ kit[\adsr].(0.001, nil, 1, 0.02 + (0.2 * v[\decay])), \sdSampleMod).put(\lane, v[\lane]);
			out.add(x);
			if(v[\metal] > 0.05) { out.add(kit[\syn].(\sine, m + 12, 0.25 * v[\metal] * g, (fmi: 1 + (3 * v[\metal]), fmh: 1.41,
				hold: 1, lane: v[\lane], pan: x[\pan], shape: 0.5 * v[\grit]) ++ kit[\adsr].(0.001, 0.06 + (0.4 * v[\decay]), 0, 0.04))) } } };
	out
}
)
)
