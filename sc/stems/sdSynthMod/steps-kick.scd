// The bass-synth kick (bass-kick.scd) with its hits from the step sequencer (performseq.scd, profile kick) instead of a
// fixed four on the floor. Sound and knobs are the same. A quieter hit is also shorter. A kick stops where the next one
// starts, so close hits do not pile up in the low end. Button 1 held: double time; button 2 held: drop out.
(
states: (room: 0),
strip: (roomR: \room),
start: { |col, ce| ce.bassStart(col) },
update: { |col, send| col.setState(\room, 0.9 * 0.5 * col[\ce].bassSynth(col[\track])[\space], send) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), tr = col[\track], b = (k / 16).floor, hits, gap;
	var j, p, w, lp, tn, dec, sweep, br, adsr = kit[\adsr];
	var punch2 = { |p, soft, round| soft + ((round - soft) * p) };
	// always asked, so the pattern moves on through a break or a drop out
	hits = ce.performSeqHits(col, k, \kick);
	if(col.held(\b1) and: { k % 2 == 0 } and: { hits.isEmpty }) { hits = [ce.performSeqAnchor(\kick)] };
	if(tr.breakAt(b) or: { col.held(\b2) } or: { hits.isEmpty }) { [] } {
		j = ce.bassSynth(tr); p = j[\punch]; tn = ce.bassTune(tr);
		dec = 2 ** ((j[\decay] - 0.5) * 2); sweep = 2 * j[\sweep]; br = 2 ** ((j[\brightness] - 0.5) * 2);
		w = ce.wumms(tr);
		gap = if(col.held(\b1)) { 2 } { ce.performSeqGap(col, k, 4) };
		lp = (lpOn: 1, bright: 0, lo: 600, hi: 600, tone: kit[\tone],
			cutMul: (2 ** ((j[\filter] - 0.5) * 6)) * (1 - (0.6 * j[\motion] * ce.sine(b / 2))) * br.sqrt,
			shape: ((0.25 * w) + (0.7 * j[\drive])).min(0.95));
		hits.collect { |hit|
			var gw = 0.85 * kit[\dB].(1.5 * w) * kit[\dB].(3 * j[\pump]) * hit[\vel];
			var d = dec * hit[\vel].linlin(0.4, 1, 0.65, 1);
			var args = lp ++ (at: hit[\at], hold: hit[\hold].min(gap - hit[\at]));
			[
				kit[\syn].(\sine, 36 + tn, gw, args ++ (penv: (punch2.(p, 10, 20) + (6 * w)) * sweep, pd: punch2.(p, 0.1, 0.06))
					++ adsr.(punch2.(p, 0.014, 0.005), punch2.(p, 0.6, 0.45) * (1 + (0.4 * w)) * d, 0, 0.06)),
				kit[\smp].("tr909/bd-01.wav", "RolandTR909_bd:0", punch2.(p, 0, 0.15) * gw * (br - 0.5).max(0) * 2,
					args ++ (hold: -1, rate: tn.midiratio), \sdSampleMod),
				kit[\syn].(\sine, 24 + tn, (0.3 + (0.25 * w)) * gw, args ++ adsr.(0.01, 0.35 * d, 0, 0.1))
			]
		}.flatten(1).reject { |n| n.amp <= 0 }
	}
}
)
