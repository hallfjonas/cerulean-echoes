// Column code of the opus stab as one half of the stab synth (019; opus-stab.scd with shared knobs): root + fifth on detuned
// saws (+ a square below) through a resonant low-pass that snaps shut: eight figures, on the chord root. Its knobs are six
// stab-synth jobs (~ce.synthKnobs) shared with the lsd stab (lsd-stab-synth.scd): Brightness, Space (the room from 0.25),
// Vanish (the frame's stabHere: bars left out at random, up to 85 %; the answer plays in those bars), Decay (0.085 ...
// 0.34 s), Resonance (Q 4 ... 16), Drive. Button 2 throws an echo. Tension sends no echo to it.
(
states: (room: 0.9 * 0.25, echo: 0),
strip: (roomR: \room, echoSend: \echo),
start: { |col, ce| ce.synthStart(col, "stab-synth") },
update: { |col, send| col.setState(\room, 0.9 * (0.25 + (0.75 * col[\ce].synthKnobs(col[\track], "stab-synth")[\space])), send);
	col.setState(\echo, if(col.held(\b2)) { 0.85 } { 0 }, send) },
notes: { |col, k|
	var ce = col[\ce], st = col[\st], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor, s16 = k % 16;
	var j = ce.synthKnobs(tr, "stab-synth"), len = 0.17 * (2 ** ((j[\decay] - 0.5) * 2)), reso = 8 * (2 ** ((j[\resonance] - 0.5) * 2));
	var l, d, w, lp, out = List[];
	st[\stabs] = st[\stabs] ?? { ([
		["~ ~ 0 ~ ~ 0 ~ ~ 0 ~ ~ 0 ~ ~ 0 ~"],
		["~ ~ 0 ~ ~ ~ 0 ~ ~ ~ 0 ~ ~ 0 ~ ~"],
		["~ ~ 0 ~ ~ ~ ~ ~ ~ ~ 0 ~ ~ ~ ~ ~", "~ ~ 0 ~ ~ ~ ~ ~ ~ ~ 0 ~ ~ 7 ~ ~"],
		["~ 0 ~ 0 ~ ~ 0 ~ ~ 0 ~ ~ 0 ~ ~ ~"],
		["~ ~ 0 ~ 0 ~ ~ ~ ~ ~ 0 ~ ~ ~ ~ ~", "~ ~ 0 ~ 0 ~ ~ ~ ~ ~ -1 ~ ~ ~ ~ ~"],
		["~ ~ ~ 0 ~ ~ 0 ~ ~ ~ ~ 0 ~ ~ 0 ~"],
		["~ ~ 0 ~ ~ 0 ~ ~ ~ ~ 0 ~ ~ ~ ~ ~", "~ ~ 0 ~ ~ 0 ~ ~ ~ ~ 0 ~ ~ ~ -1 ~"],
		["~ ~ 0 0 ~ ~ 0 ~ ~ ~ 0 ~ ~ 0 ~ ~"],
	] ++ col.ownLines).collect { |p| p.collect(kit[\line]) } };
	l = st[\stabs][col[\patLatch].atBar(b)]; d = l[b % l.size][s16];
	if(d.isNil or: { fr.stabHere(tr, b).not }) { [] } {
		w = 0.75 + (0.6 * ce.sine(b / 12));
		lp = (lpOn: 1, bright: j[\brightness], lo: 400 * w, hi: 4000 * w, tone: kit[\tone], hp: 400,
			lpq: reso, lpenv: 3, la: 0.002, ld: len * 0.47, ls: 0, lr: 0.01, shape: 0.25 + (0.65 * j[\drive])) ++ kit[\adsr].(0.002, len, 0, 0.08);
		[[\sawtooth, 0], [\sawtooth, 0.15], [\sawtooth, 7], [\square, -12]].do { |x|
			out.add(kit[\syn].(x[0], fr.degMidi(d + fr.rootAt(tr, b), 3, tr.chapterAt(b)) + x[1], 0.3, lp ++ (at: 0, hold: 1))) };
		out
	}
}
)
