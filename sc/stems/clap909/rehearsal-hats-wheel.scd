// The sequenced hats of 021: rehearsal-hat.scd's rhythm (performseq.scd) with 020's Hats wheel on knob 3, one point
// longer. Points on the ring, a fifth apart, straight lines between: off (0 = 100 %), closed hat, closed and open half
// each, open hat, shaker. The closed hat at its point is rehearsal-hat.scd's at its default Tone.
(
gate: false,
strip: (roomR: 0.12),
update: { |col| col[\ce].performSeqButton(col) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), files = col[\kit], out = List[];
	var w = ce.wheelLevels(col.knob(\k3), 5), closed = w[0] + (0.5 * w[1]), open = (0.5 * w[1]) + w[2], shaker = w[3];
	var hat = (lpOn: 1, bright: 0.65, lo: 6000, hi: 20000, tone: kit[\fog], pan: 0.56, rate: 1.12);
	// asked in every state: the sequencer moves on while the wheel is off
	ce.performSeqHits(col, k, \hat).do { |hit| var g = hit[\vel];
		if(closed > 0) { out.add(kit[\smp].(files[\hat], "RolandTR909_hh:0", 0.75 * g * closed,
			hat ++ (hp: 2500, at: hit[\at]), \clap909)) };
		if(open > 0) { out.add(kit[\smp].(files[\open], "RolandTR909_oh:0", 0.85 * g * open,
			hat ++ (hp: 2200, hold: 1, at: hit[\at]) ++ kit[\adsr].(nil, 0.2, 0, 0.06), \clap909)) };
		if(shaker > 0) { out.add(kit[\smp].(files[if(k % 4 == 2) { \shakeUp } { \shake }], "RolandTR727_sh", 0.9 * g * shaker,
			(lpOn: 1, bright: 0.8, lo: 6000, hi: 18000, tone: kit[\fog], hp: 500, pan: [0.62, 0.42][k % 2], at: hit[\at]), \clap909)) } };
	out
}
)
