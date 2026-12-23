// Column code of the bass-synth sub (from the opus sub, 016): a pumping sine + triangle on the root, between the kicks.
// Its knobs are three of the nine shared bass-synth jobs (~ce.bassSynth): every job acts on the kick, the rumble and the
// sub. Wumms (column 8's fader): +4 dB per Wumms, the triangle brighter. Button 2 held: an octave up. Out in the Break.
(
states: (room: 0),
strip: (roomR: \room),
start: { |col, ce| ce.bassStart(col) },
update: { |col, send| col.setState(\room, 0.9 * 0.3 * col[\ce].bassSynth(col[\track])[\space], send) },
notes: { |col, k|
	var ce = col[\ce], st = col[\st], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor;
	var hits, j, w, gw, lp;
	var seq = col[\seqHits] !? { |f| f.(k) };   // 021: the sequencer's hits
	st[\pats] = st[\pats] ?? { [
		Dictionary[1 -> [0, 3], 5 -> [0, 3], 9 -> [0, 3], 13 -> [0, 3]],
		Dictionary[1 -> [0, 3], 5 -> [0, 3], 9 -> [0, 3], 13 -> [4, 3]],
		Dictionary[1 -> [0, 3], 5 -> [0, 3], 9 -> [0, 3], 13 -> [0, 1], 15 -> [0, 1]]] };
	hits = if(tr.breakAt(b)) { [] } { seq ?? {
		st[\pats][col[\patLatch].atBar(b)][k % 16] !? { |x| [(degree: x[0], hold: x[1], vel: 1)] } ? [] } };
	if(hits.isEmpty) { [] } {
		j = ce.bassSynth(tr);
		w = ce.wumms(tr); gw = kit[\dB].(4 * w) * (1 - (j[\pump] * [1, 0.6, 0.3, 0][k % 4]));
		lp = (lpOn: 1, bright: 0, lo: 1200, hi: 1200, tone: kit[\tone], shape: 0.7 * j[\drive],
			cutMul: (2 ** ((j[\filter] - 0.5) * 6)) * (1 - (0.8 * j[\motion] * ce.sine(b / 2))),
			penv: 24 * (j[\sweep] - 0.5).max(0), pd: 0.06);
		hits.collect { |hit| var g = gw * hit[\vel];
			var m = fr.degMidi(hit[\degree] + fr.rootAt(tr, b), 1, tr.chapterAt(b)) + (hit[\transpose] ? 0)
				+ if(col.held(\b2)) { 12 } { 0 };
			var len = (hit[\hold] * (2 ** ((j[\decay] - 0.5) * 2))).min(3.8).min(hit[\gap] ? 3.8), env;
			// 021: the note fades before the next kick or note, not into it
			if(seq.notNil) { len = (len - 0.4).max(0.3) };
			env = kit[\adsr].(0.015 - (0.012 * j[\punch]), nil, 1, 0.04) ++ (hold: len, len16: len, at: hit[\at] ? 0);
			[kit[\syn].(\sine, m, 0.9 * g, env ++ lp),
				kit[\syn].(\triangle, m, (0.18 + (0.15 * j[\punch]) + (0.15 * w)) * g, env ++ lp)]
		}.flatten(1)
	}
}
)
