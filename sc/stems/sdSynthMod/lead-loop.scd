// Column code of the lead synth's loop (from the lsd leads, 017-lsd-fx-2): the hypnotic FM mallet loop. Its knobs are
// three of the six shared lead-synth jobs (~ce.synthKnobs): every job acts on the loop and on the blips (lead-blips.scd).
// Button 1: the next of four loops at the next bar. Button 2 held: an octave up.
// The Launchkey keys (the frame's lkKeys): a key plays one mallet note at its own pitch.
(
states: (room: 0.9 * 0.3, echo: 0.3),
strip: (roomR: \room, echoSend: \echo),
start: { |col, ce| ce.synthStart(col, "lead-synth") },
update: { |col, send| var s = 0.3 + (0.7 * col[\ce].synthKnobs(col[\track], "lead-synth")[\space]);
	col.setState(\room, 0.9 * s, send); col.setState(\echo, s.min(0.9), send) },
notes: { |col, k|
	var ce = col[\ce], st = col[\st], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor, t = k / 16, s16 = k % 16;
	var j = ce.synthKnobs(tr, "lead-synth"), rg = j[\complexity], r = ce.rand(t), mood = tr.chapterAt(b), root = fr.rootAt(tr, b);
	var v = ([0, 2, 4, 6] ++ (8..15))[col[\patLatch].atBar(b)], l, d, degs = List[];
	st[\seqs] = st[\seqs] ?? { (["0 ~ 0 4 ~", "0 ~ 6 ~ 4 ~ 0", "0 4 ~", "0 ~ ~ 2 ~ 4 ~", "4 ~ 0 ~ 0", "0 ~ 3 ~ 0 4 ~", "6 ~ 4 ~ ~", "0 0 ~ 4 ~ 2 ~"] ++ col.ownLines.collect(_[0])).collect(kit[\line]) };
	st[\extras] = st[\extras] ?? { [
		[[0.12, 0, 11], [0.245, 0, 4], [0.37, 2, 9], [0.495, 6, 15], [0.62, -3, 3], [0.745, -3, 2], [0.87, -7, 1], [0.995, 11, 5]],
		[[0.12, 2, 14], [0.245, 2, 8], [0.37, 0, 0], [0.495, -3, 4], [0.62, 6, 13], [0.745, 7, 7], [0.87, 7, 5], [0.995, 11, 10]],
		[[0.12, 2, 14], [0.245, 4, 0], [0.37, 2, 1], [0.495, 4, 15], [0.62, 4, 10], [0.745, 6, 2], [0.87, 7, 3], [0.995, 11, 13]],
		[[0.12, 0, 0], [0.245, 2, 10], [0.37, 4, 1], [0.495, 4, 2], [0.62, -3, 3], [0.745, 4, 9], [0.87, -7, 14], [0.995, 7, 12]],
		[[0.12, 2, 13], [0.245, 0, 14], [0.37, 2, 15], [0.495, 6, 11], [0.62, 6, 7], [0.745, -3, 3], [0.87, -4, 8], [0.995, -4, 1]],
		[[0.12, 4, 4], [0.245, 0, 3], [0.37, 2, 2], [0.495, 4, 9], [0.62, -3, 10], [0.745, 4, 1], [0.87, 7, 13], [0.995, -4, 7]],
		[[0.12, 2, 11], [0.245, 0, 3], [0.37, 2, 0], [0.495, 6, 10], [0.62, 7, 15], [0.745, 7, 5], [0.87, -7, 13], [0.995, 7, 4]],
		[[0.12, 4, 0], [0.245, 4, 11], [0.37, 2, 12], [0.495, 4, 1], [0.62, 6, 7], [0.745, 6, 6], [0.87, 7, 4], [0.995, 7, 8]]] ++ col.ownLines.collect { |x| x[1].collect { |e| e.collect(_.asFloat) } } };
	l = st[\seqs][v]; d = l[k % l.size];
	// a track's own loop (col.ownLines) is a melody: no notes left out
	if(d.notNil and: { v >= 8 or: { r > (0.5 * (1 - rg)) } }) { degs.add([d + if(r < (0.25 * rg)) { [1, -1][b % 2] } { 0 }, 1]) };
	st[\extras][v].do { |x| if(rg > x[0] and: { s16 == x[2] }) { degs.add([x[1], 0.85]) } };
	degs.collect { |x|
		var m = fr.degMidi(x[0] + root, 4, mood) + if(col.held(\b2)) { 12 } { 0 } + (-0.06 + (0.12 * r));
		col[\colCode].mallet(col, j, m, 0.8 * (0.47 + (0.27 * ce.perlin(t))) * x[1],
			(modPhase: kit[\modPhase].(k, 0, m.midicps * 2, tr.bpm), pan: 0.35 + (0.3 * ce.sine(t / 3)))) }
},
keys: { |col, note, vel| var ce = col[\ce], t = TempoClock.default.beats / 4;
	[col[\colCode].mallet(col, ce.synthKnobs(col[\track], "lead-synth"), note + if(col.held(\b2)) { 12 } { 0 },
		0.8 * 0.6 * vel, (pan: 0.35 + (0.3 * ce.sine(t / 3))))] },
// one mallet note: FM sine through a low-pass (Brightness), FM depth (FM), length (Decay), drive (Drive)
mallet: { |code, col, j, m, g, args| var kit = col[\ce].kitOf(col);
	kit[\syn].(\sine, m, g, (fmi: 0.4 + (1.6 * j[\fm]), fmh: 2, hold: 1, lpOn: 1, bright: j[\brightness], lo: 1500,
		hi: 12000, tone: kit[\tone], shape: 0.7 * j[\drive]) ++ args
		++ kit[\adsr].(0.003, 0.28 * (2 ** ((j[\decay] - 0.5) * 2)), 0, 0.25)) }
)
