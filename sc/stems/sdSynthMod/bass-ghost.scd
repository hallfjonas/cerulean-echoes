// Column code of the ghost of 021's low column: the bass-synth rumble (bass-rumble.scd), the kick in a dark reverb, on
// the 16ths between the kicks its pattern names: off, the 4th of each beat, the 3rd and 4th, the 3rd.
// Its knobs are three of the nine shared bass-synth jobs (~ce.bassSynth): every job acts on the kick, the rumble
// and the sub. Wumms (column 8's fader): +3 dB per Wumms. Button 2 held: a noise riser over 2 bars. Out in the Break
// (the riser plays on).
(
states: (room: 0.9 * 0.35, echo: 0),
strip: (lanes: [(name: \pump, orbit: 3, roomR: \room, echoSend: \echo), (name: \riser, orbit: 2, roomR: 0.9 * 0.3, echoSend: 0)]),
start: { |col, ce| ce.bassStart(col) },
update: { |col, send| var j = col[\ce].bassSynth(col[\track]), s = 0.35 + (0.45 * j[\space]);
	col.setState(\room, 0.9 * s, send); col.setState(\echo, (0.4 * j[\motion] * 2 * s).min(0.9), send) },
notes: { |col, k|
	var ce = col[\ce], st = col[\st], kit = ce.kitOf(col), tr = col[\track], b = (k / 16).floor, t = k / 16, out = List[];
	var j, w, gw, lp, r, tn, pos = k % 4, adsr = kit[\adsr], hits = [[], [3], [2, 3], [2]];
	// 021: the sequencer says where; in double time nothing lands on an added kick
	var seq = col[\seqHits] !? { |f| f.(k) };
	var here = if(seq.isNil) { hits[col[\patLatch].atBar(b)].includes(pos) } {
		seq.notEmpty and: { (tr.inst[\double] == true and: { pos == 2 }).not } };
	if(col.held(\b2)) { st[\riserStart] = st[\riserStart] ? t.floor } { st[\riserStart] = nil };
	if(tr.breakAt(b).not and: { here }) {
		j = ce.bassSynth(tr); tn = ce.bassTune(tr); w = ce.sine(b / 2);
		gw = 0.67 * kit[\dB].(3 * ce.wumms(tr)) * (1 - (j[\pump] * [1, 0.6, 0.3, 0][pos]));
		if(seq.notNil) { gw = gw * seq[0][\vel] };
		lp = (lpOn: 1, bright: 0, lo: 100, hi: 100, tone: kit[\tone], lane: \pump,
			cutMul: (2 ** ((j[\filter] - 0.5) * 6)) * (1 - (0.6 * j[\motion] * w)),
			shape: 0.7 * j[\drive]);
		out.add(kit[\syn].(\sine, 36 + tn, 0.5 * gw, (hold: 1, penv: 24 * j[\sweep], pd: 0.05)
			++ adsr.(nil, 0.3 * (2 ** ((j[\decay] - 0.5) * 2)), 0, nil) ++ lp));
		out.add(kit[\smp].("tr909/bd-01.wav", "RolandTR909_bd:0", (0.2 + (0.3 * j[\punch])) * gw,
			lp ++ (rate: tn.midiratio), \sdSampleMod))
	};
	if(st[\riserStart].notNil) {
		r = ((t.floor - st[\riserStart]) / 2).clip(0, 1);
		if(r > 0) { out.add(ce.note(\sdNoise, (color: 0, amp: r * 1.4, hold: 1, lane: \riser, thinF: kit[\thin],
			bp: 300 * (20 ** r), bpq: 4, pan: ce.sine(t * 2), tag: "pink", g: r * 1.4) ++ adsr.(0.03, nil, 0.8, 0.15, [0.001, 0.05, 0.6, 0.01]))) }
	};
	out
}
)
