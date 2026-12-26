// Column code of the lead synth's blips (from the lsd leads, 017-lsd-fx-2): the rubbery square answer blips, every
// second bar, and in the bars between where Complexity runs wild or the stab leaves a bar (frame.stabGap). Its knobs are
// three of the six shared lead-synth jobs (~ce.synthKnobs): every job acts on the blips and on the loop (lead-loop.scd).
// Button 1: the next of four rhythms at the next bar. Button 2 held: an octave up.
// The Launchkey keys (the frame's lkKeys): a key plays one blip, an octave up.
(
states: (room: 0.9 * 0.3, echo: 0.3),
strip: (roomR: \room, echoSend: \echo),
start: { |col, ce| ce.synthStart(col, "lead-synth") },
update: { |col, send| var s = 0.3 + (0.7 * col[\ce].synthKnobs(col[\track], "lead-synth")[\space]);
	col.setState(\room, 0.9 * s, send); col.setState(\echo, s.min(0.9), send) },
notes: { |col, k|
	var ce = col[\ce], st = col[\st], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor, t = k / 16, s16 = k % 16;
	var j = ce.synthKnobs(tr, "lead-synth"), rg = j[\complexity], r = ce.rand(t), mood = tr.chapterAt(b), root = fr.rootAt(tr, b);
	var v = ([0, 3, 1, 5] ++ (8..15))[col[\patLatch].atBar(b)], wild = kit[\ramp].(rg, 0.75, 1), tones = [0, 2, 4, 6, 7], n = 0, tn;
	var oct = if(col.held(\b2)) { 12 } { 0 }, out = List[];
	st[\rhythms] = st[\rhythms] ?? { (["~ ~ ~ ~ ~ ~ ~ ~ ~ ~ x ~ x ~ x ~", "~ ~ ~ ~ ~ ~ ~ ~ x ~ ~ x ~ ~ x ~", "~ ~ ~ ~ ~ ~ ~ ~ ~ ~ ~ x ~ x x ~",
		"~ ~ ~ ~ ~ ~ ~ ~ ~ x ~ x ~ x ~ x", "~ ~ ~ ~ ~ ~ x ~ ~ x ~ ~ x ~ ~ ~", "~ ~ ~ ~ ~ ~ ~ ~ x ~ x ~ ~ ~ ~ ~",
		"~ ~ ~ ~ ~ ~ ~ ~ ~ ~ x x ~ ~ x ~", "~ ~ ~ ~ x ~ ~ ~ ~ ~ x ~ ~ ~ x x"] ++ col.ownLines).collect { |x| x.split($ ).collect(_ != "~") } };
	// a track's own line (col.ownLines) has its notes in it: a degree per hit instead of "x"
	st[\own] = st[\own] ?? { col.ownLines.collect(kit[\line]) };
	if((b % 2) == 1) { if(st[\rhythms][v][s16]) { n = 1 } } {
		if(wild > 0 and: { st[\rhythms][v][s16] } and: { r >= (1 - (0.6 * wild)) }) { n = n + 1 };
		if(st[\rhythms][v][s16] and: { fr[\stabGap].notNil } and: { fr.stabGap(tr, b) }) { n = n + 1 } };
	tn = if(v >= 8) { st[\own][v - 8][s16] ? 0 } { tones[(5 * ce.rand(t + (1024 * v))).trunc.asInteger] };
	n.do { [[0, 0.54, 0], [2, kit[\ramp].(rg, 0, 0.375) * 0.42, 1], [4, kit[\ramp].(rg, 0.375, 0.75) * 0.36, 2], [6, wild * 0.3, 3]].do { |x|
		if(x[1] > 0) { out.addAll(col[\colCode].blip(col, j, fr.degMidi(tn + x[0] + root, 5, mood) + oct, x[1],
			(pan: [0.12, 0.88][s16 % 2], at: x[2] * wild / 4))) } } };
	out
},
keys: { |col, note, vel|
	col[\colCode].blip(col, col[\ce].synthKnobs(col[\track], "lead-synth"), note + 12 + if(col.held(\b2)) { 12 } { 0 },
		0.54 * vel, (pan: 0.5)) },
// one blip: a square and a sine an octave up through a low-pass (Brightness), FM depth (FM), length (Decay), drive (Drive)
blip: { |code, col, j, m, g, args| var kit = col[\ce].kitOf(col), dec = 2 ** ((j[\decay] - 0.5) * 2);
	var lp = (lpOn: 1, bright: j[\brightness], lo: 2000, hi: 12000, tone: kit[\tone], hold: 1, penv: 0.5, pd: 0.03,
		ps: 0.001, fmi: 2 * j[\fm], fmh: 2, shape: 0.7 * j[\drive]) ++ args;
	[kit[\syn].(\square, m, g, lp ++ kit[\adsr].(nil, 0.085 * dec, 0, 0.06)),
		kit[\syn].(\sine, m + 12, 0.35 * g, lp ++ kit[\adsr].(nil, 0.06 * dec, 0, 0.04))] }
)
