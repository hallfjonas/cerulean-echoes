// Column code of the perc trio as one half of the perc synth (020; perc-trio.scd with shared knobs, the six perc-synth
// jobs as in perc-synth-toms.scd: Tune, Decay, Metal, Echo, Space, Grit): congas, space bongos and agogo at fixed levels.
// Tune moves every sample's pitch (7 semitones down or up, plus the global Tune), Decay cuts the hits short or lets them
// ring, Metal adds an FM bell on every conga hit, Echo and Space act on both lanes, Grit drives every hit through a
// waveshaper, darker and quieter as it grows, so it stays soft. Three patterns: Rolling,
// Latin, Pillow. Button 2 held: a conga run on every 16th.
(
states: (room: 0.2, echo: 0, spaceRoom: 0.65, spaceEcho: 0.55),
strip: (lanes: [(name: \main, orbit: 1, roomR: \room, echoSend: \echo),
	(name: \space, orbit: 2, roomR: \spaceRoom, echoSend: \spaceEcho)]),
start: { |col, ce| ce.synthStart(col, "perc-synth") },
update: { |col, send| var j = col[\ce].synthKnobs(col[\track], "perc-synth");
	col.setState(\room, 0.1 + (0.75 * j[\space]), send); col.setState(\echo, 0.8 * j[\echo], send);
	col.setState(\spaceRoom, 0.65 + (0.3 * j[\space]), send);
	col.setState(\spaceEcho, 0.55 + (0.35 * j[\echo]), send) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), b = (k / 16).floor, s = k % 16, out = List[];
	var j = ce.synthKnobs(col[\track], "perc-synth"), tune = 2 ** ((((j[\tune] - 0.5) * 14).round + ce.globalTune(col[\track])) / 12);
	var metal = j[\metal], dec = j[\decay], grit = j[\grit], cut = (hold: 0.5 + (3.5 * dec)) ++ kit[\adsr].(0.001, nil, 1, 0.02 + (0.2 * dec));
	var v = col[\patLatch].atBar(b), lvConga = 0.7, lvBongo = 0.4, lvBell = 0.3;
	var hit = { |rel, tag, g, args, lane = \main| var x = kit[\smp].(rel, tag, g * (1 - (0.35 * grit)), args ++ cut, \sdSampleMod).put(\lane, lane);
		x[\rate] = (x[\rate] ? 1) * tune; x[\shape] = 0.6 * grit;
		x[\lo] !? { x[\lo] = x[\lo] * (1 - (0.5 * grit)) }; x[\hi] !? { x[\hi] = x[\hi] * (1 - (0.5 * grit)) }; out.add(x);
		if(metal > 0.05 and: { lane == \main }) { out.add(kit[\syn].(\sine, 79 + (12 * (x[\rate].log2)), 0.25 * metal * g,
			(fmi: 1 + (3 * metal), fmh: 1.41, hold: 1, lane: lane, pan: x[\pan] ? 0.5, shape: 0.5 * grit) ++ kit[\adsr].(0.001, 0.06 + (0.4 * dec), 0, 0.04))) } };
	var tone = (lpOn: 1, bright: 0.5, lo: 1000, hi: 12000, tone: kit[\fog]);
	var conga = { |c, g| if(lvConga > 0) { var x = (l: [0.85, 0], m: [1, 0], h: [1.3, 0], s: [1.15, 1])[c];
		hit.("tr727/perc-04.wav", "RolandTR727_perc:4", g * lvConga * if(x[1] > 0) { 1.15 } { 1 },
			tone ++ (rate: x[0], hp: if(x[1] > 0) { 500 } { 0 }, pan: 0.42 + (0.16 * ce.sine(k / 64)))) } };
	var bongo = { |hi, g, pan| if(lvBongo > 0) { hit.(["tr727/perc-03.wav", "tr727/perc-02.wav"][hi.binaryValue],
		"RolandTR727_perc", g * lvBongo, (lpOn: 1, bright: 0.6, lo: 1500, hi: 14000, tone: kit[\fog], pan: pan,
			rate: [1, 1.12, 0.89, 1.26][b % 4]), \space) } };
	var bell = { |which, g| if(lvBell > 0) { hit.(["tr727/perc-00.wav", "tr727/perc-01.wav", "tr808/cb-00.wav"][which],
		"agogo", g * lvBell, tone ++ (bright: 0.6, hp: 400, pan: [0.62, 0.58, 0.38][which])) } };
	var figs = [
		[".. hm.. l.. m.h.. l.", [[3, true, 0.3], [11, false, 0.26]], "0.1.0..10.1.0..."],
		["..s. ..hh..s. .hl.", [[6, true, 0.26], [7, false, 0.2], [14, true, 0.3]], "2..2..2...2.2..."],
		["l.. m.. h.l.. m.h..", [[2, false, 0.28], [10, true, 0.26], [15, true, 0.2]], "0..1..0.1..0..1."]
	][v];
	var cs = figs[0].reject(_ == $ ), c = cs[s];
	if(c != $.) { conga.(c.asSymbol, [0.24, 0.18, 0.22, 0.2][s % 4]) } {
		if(ce.rand(k * 0.71) < 0.18) { conga.(\m, 0.07) } };
	figs[1].do { |x| if(x[0] == s) { bongo.(x[1], x[2], if(x[1]) { 0.25 } { 0.75 }) } };
	if((b % 4) == 3 and: { s == 12 } and: { lvBongo > 0 }) { hit.("viscospacedrum/misc-00.wav", "ViscoSpaceDrum_misc",
		0.25 * lvBongo, (lpOn: 1, bright: 0.5, lo: 2000, hi: 12000, tone: kit[\fog], pan: 0.5), \space) };
	if(figs[2][s] != $.) { var d = figs[2][s].digit; bell.(d, if(d == 2) { 0.22 } { [0.2, 0.14][s % 2] }) };
	if(col.held(\b2)) { conga.([\h, \m, \l, \m][s % 4], 0.12 + (0.008 * s)) };
	out
}
)
