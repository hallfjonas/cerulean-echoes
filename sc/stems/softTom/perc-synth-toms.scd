// Column code of the soft toms as one half of the perc synth (020; the six perc-synth jobs, ~ce.synthKnobs: Tune,
// Decay, Metal on the toms' knobs, Echo, Space, Grit on the congas'): every job acts on toms and congas alike. Tune
// moves both 7 semitones down or up, on top of the global Tune; Decay shortens or lengthens every hit; Metal turns the
// toms' noise into metal and adds an FM bell an octave over every hit; Echo and Space are the strip's echo send and room;
// Grit a soft drive with a dark tone after it and a lopsided bias: raw, grinding, never harsh. Three patterns of low, mid and high toms; button 2 held: a falling tom run.
(
var pats = [
	[[0, 0, 1], [6, -5, 0.6], [12, 3, 0.8]],
	[[0, 0, 1], [4, 3, 0.6], [8, -5, 0.7], [10, 0, 0.8], [12, 7, 1]],
	[[0, -5, 1], [10, 0, 0.5]]];
(
states: (room: 0.1, echo: 0),
strip: (lanes: [(name: \main, orbit: 1, roomR: \room, echoSend: \echo)]),
start: { |col, ce| ce.synthStart(col, "perc-synth") },
update: { |col, send| var j = col[\ce].synthKnobs(col[\track], "perc-synth");
	col.setState(\room, 0.1 + (0.75 * j[\space]), send); col.setState(\echo, 0.8 * j[\echo], send) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), tr = col[\track], b = (k / 16).floor, s = k % 16, out = List[];
	var j = ce.synthKnobs(tr, "perc-synth"), semis = ((j[\tune] - 0.5) * 14).round + ce.globalTune(tr);
	var metal = j[\metal], dec = j[\decay], grit = j[\grit];
	var hit = { |st, g| var p = 0.4 + ((semis + st) / 72), f = 25 * (64 ** p);
		out.add(ce.note(\softTom, (tonePitch: p, envDecay: (0.35 + (0.55 * dec)).clip(0, 1), amp: g, g: g, tag: "tom",
			thinF: kit[\thin], tone: kit[\fog], noiseType: if(metal > 0.05) { 2 } { 0 }, noiseLevel: 0.3 + (0.5 * metal),
			noiseColour: 0.45 + (0.4 * metal), lane: \main,
			driveOn: (grit > 0.02).asInteger, driveType: 0, driveAmount: 0.15 + (0.6 * grit), driveLevel: 0.3 + (0.6 * grit),
			driveTone: 0.45 - (0.25 * grit), driveBias: 0.35 * grit, amp: g * (1 - (0.3 * grit)))));
		if(metal > 0.05) { out.add(kit[\syn].(\sine, f.cpsmidi + 12, 0.12 * metal * g, (fmi: 1 + (3 * metal), fmh: 1.41,
			hold: 1, lane: \main, shape: 0.5 * grit) ++ kit[\adsr].(0.001, 0.08 + (0.5 * dec), 0, 0.05))) } };
	pats[col[\patLatch].atBar(b)].do { |x| if(x[0] == s) { hit.(x[1], x[2]) } };
	if(col.held(\b2) and: { s.even }) { hit.(12 - s, 0.5 + (0.03 * s)) };
	out
}
)
)
