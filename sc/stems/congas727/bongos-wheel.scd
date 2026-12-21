// The bongos wheel of 021: congas and bongos after 020's perc synth (perc-voices-congas.scd, and the space bongos of
// perc-voices-toms.scd). Knob 1 (Bongos) goes round, points a quarter apart: off (0 = 100 %), then three blends of the
// same four layers (mix, below), from calm to busy: Tumbao, the open congas with a hint of slaps; Talk, the slaps up and
// echo bongos answering; Full, all layers with the space bongos in front. Every layer's level moves in a straight line
// from point to point, so the shared layers play on through a turn. Notes are degrees of the chord root in the mood's
// scale (frame.degMidi, rootAt; in a frame without them, the chord's own scale).
// Button 1: Straight; Groove (the open congas on 3, 6, 9, 10, 14: performseq.scd's hatGroove copies it); Sparse, straight
// with one step less Complexity; Off-beat. Knob 2: every layer's room. Knob 3 (Complexity) in four steps: sparse; the
// figures as meant; the busy ones and little rolls; and a run down over the last beat. Button 2 held: that run on every
// 16th. The odd 16ths come late (late, below), as a hand plays them.
// A figure is 16 steps, a digit the scale degree, "." a rest; a space bongo note [degree, octave].
(
// the layers' levels at the three points: open congas, slaps and finger taps, echo bongos, space bongos
var mix = [[1, 0.35, 0, 0], [0.85, 0.75, 0.9, 0], [0.7, 1, 0.4, 0.9]];
var late = [0.1, 0.16, 0.1, 0.12];   // of a 16th, by pattern
// the open congas by pattern, then by Complexity
var straight = ["0...........0.2.", "0.....2.4...0.2.", "0..2..2.4..20.2."];
var open = [straight, ["...0..2.......0.", "...0..2..04...0.", ".0.0..24.04..20."], straight,
	["..0.......2.....", "..0...2...0...4.", "..0..02...0..24."]];
// slaps on beats 2 and 4, finger taps between; where an open conga plays they rest
var taps = ["....4.......4...", ".4..4..4.4..4..4", "2424424242424242"];
var echo = ["...........4....", "...4.......2..0.", ".4..2..4..0..2.4"], echoShift = [0, 2, 0, 15];
// 008's bongo lines (F, A flat, C, E flat over F) as [degree, octave] of the chord root
var nt = { |name| var d = (f: 0, ab: 2, c: 4, eb: 6)[name.drop(-1).asSymbol], o = name.last.digit;
	[d, if(d >= 4) { o - 1 } { o }] };
var steps = { |str| var l = str.split($ ).reject(_.isEmpty), d = Dictionary[], n = 16 / l.size;
	l.do { |x, i| if(x != "~") { d[(i * n).asInteger] = nt.(x) } }; d };
var low = ["f4 ~ ~ f4 ~ c5 ~ ~", "~ ~ ~ f4 ~ ~ f4 ~ ~ ~ c5 ~ ~ ~ f4 ~", "f4 ~ ~ ~ ~ c5 ~ ~", "~ f4 ~ ~ ~ f4 ~ c5"].collect(steps);
var high = ["~ c6 ~ f5 ~ ~ c6 ~", "~ f5 ~ ~ ~ ~ ~ ~ ~ c6 ~ ~ ~ f5 ~ ~", "~ ~ ~ f5 ~ ~ ~ ~", "~ ~ ~ c6 ~ ~ ~ f5"].collect(steps);
var ghost1 = steps.("~ ~ eb5 ~ ~ ab5 ~ c5"), ghost2 = steps.("~ c6 ~ ab5 c6 ~ eb5 ~ c5 ~ ~ eb5 ~ c5 ab5 ~");
var run = steps.("f5 eb5 c5 ab4");
// the rooms at Reverb's default (40 %) are 020's
var rooms = (congaRoom: 0.2, echoRoom: 0.65, spaceRoom: 0.35);
var amount = { |v, start| if(v <= 0.4) { v.linlin(0, 0.4, 0, start) } { v.linlin(0.4, 1, start, 0.95) } };
(
states: rooms,
strip: (lanes: [(name: \congas, orbit: 1, roomR: \congaRoom, echoSend: 0), (name: \echo, orbit: 2, roomR: \echoRoom, echoSend: 0.6),
	(name: \space, orbit: 2, roomR: \spaceRoom, echoSend: 0.15)]),
update: { |col, send| rooms.keysValuesDo { |name, start| col.setState(name, amount.(col.knob(\k2), start), send) } },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor, s = (k % 16).asInteger, out = List[];
	var grv = col[\patLatch].atBar(b), cx = ((col.knob(\k3) * 3).round.asInteger - (grv == 2).binaryValue).max(0);
	var points = ce.wheelLevels(col.knob(\k1), 4), w = (0..3).collect { |i| points.collect { |p, n| p * mix[n][i] }.sum };
	var fill = col.held(\b2) or: { cx >= 3 and: { s >= 12 } }, busy = cx.min(2), at = if(s.odd) { late[grv] } { 0 };
	var note = { |deg, oct| if((fr !? { fr[\degMidi] }).notNil and: { fr[\rootAt].notNil }) { fr.degMidi(deg + fr.rootAt(tr, b), oct, tr.chapterAt(b)) } {
		var ch = col.chordAt(b), r = ch[\root] % 12, sc = ch[\scale] ? [5, 7, 8, 10, 0, 1, 3], d = (sc.indexOf(r) ? 0) + deg.round.asInteger;
		(12 * (oct + 1)) + r + ((sc.wrapAt(d) - r) % 12) + (12 * (d / sc.size).floor) } };
	var pan = 0.15 + (0.7 * ce.sine((k / 16) / 13.3));
	var soft = (lpOn: 1, bright: 0.5, lo: 700, hi: 5000, tone: kit[\fog], pan: pan, lane: \space, at: at);
	var bongo = { |x, dec, g| out.add(kit[\syn].(\sine, note.(x[0], x[1]), g * 1.07 * w[3], soft ++ (hold: 1)
		++ kit[\adsr].(nil, dec, 0, dec / 2))) };
	// one hand drum: a 727 sample tuned to the degree; decay 0 ... 1, a little different every time
	var drum = { |lane, file, root, deg, oct, g, decay, side|
		var human = 0.9 + (0.2 * ce.rand((k * 0.41) + oct));
		out.add(kit[\smp].(file, "perc", g * human, (lpOn: 1, bright: 0.5, lo: 950, hi: 11500, tone: kit[\fog],
			rate: 2 ** ((note.(deg, oct) - root) / 12), pan: side + (0.2 * (ce.rand((k * 0.13) + oct) - 0.5)), at: at,
			hold: 0.5 + (3.5 * decay), lane: lane) ++ kit[\adsr].(0.001, nil, 1, 0.02 + (0.2 * decay)), \sdSampleMod)) };
	var figure = { |f| if(fill) { "7420"[s % 4] } { f } };
	var main = open[grv][busy][s], tap = taps[busy][s], answer = figure.(echo[busy][(s - echoShift[grv]) % 16]);
	main = figure.(main);
	if(w[0] > 0 and: { main != $. }) { drum.(\congas, "tr727/perc-04.wav", 60, main.digit, 3, w[0] * if(s % 4 == 0) { 0.23 } { 0.19 }, 0.5, 0.45) };
	if(w[1] > 0 and: { main == $. } and: { tap != $. }) {
		drum.(\congas, "tr727/perc-03.wav", 67, tap.digit, 3, w[1] * if([4, 12].includes(s)) { 0.17 } { 0.08 }, 0.1, 0.6) };
	if(w[2] > 0 and: { answer != $. }) {
		drum.(\echo, ["tr727/perc-03.wav", "tr727/perc-02.wav"].wrapAt(answer.digit + (s div: 4)),
			[67, 72].wrapAt(answer.digit + (s div: 4)), answer.digit, 4, w[2] * if(s % 4 == 0) { 0.3 } { 0.21 }, 0.3, 0.5) };
	if(w[3] > 0) {
		low[grv][s] !? { |x| bongo.(x, 0.085, 0.55) };
		high[grv][s] !? { |x| bongo.(x, 0.045, 0.7) };
		if(s == 12) { out.add(kit[\smp].("tr909/rim-00.wav", "RolandTR909_rim:0", 0.3 * w[3], soft, \clap909)) };
		if(cx >= 1) { ghost1[s] !? { |x| bongo.(x, 0.035, 0.25) } };
		if(cx >= 2) { ghost2[s] !? { |x| bongo.(x, 0.025, 0.45) } };
		if(fill) { run[(s % 4) * 4] !? { |x| bongo.(x, 0.05, 0.6) } } };
	out
}
)
)
