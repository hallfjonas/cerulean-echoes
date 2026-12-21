// The sequenced hats of 021: rehearsal-hat.scd's rhythm (performseq.scd) with a Hats wheel after 020's on knob 3:
// three blends of the same closed hat, open hat and shaker (mix, below), a third of a turn apart, straight lines between.
// All three sound at every place (a pattern may give the shaker its own hits, as Groove does) and the wheel is never silent: the pad, its Volume and the column fader set the level.
(
var mix = [[1, 0.2, 0.3], [0.45, 0.9, 0.25], [0.35, 0.25, 1]];   // closed, open, shaker at each point
(
gate: false,
strip: (roomR: 0.12),
update: { |col| col[\ce].performSeqButton(col) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), files = col[\kit], out = List[];
	var levels = ce.wheelMix(col.knob(\k3), mix), closed = levels[0], open = levels[1], shaker = levels[2];
	var hat = (lpOn: 1, bright: 0.65, lo: 6000, hi: 20000, tone: kit[\fog], pan: 0.56, rate: 1.12);
	ce.performSeqHits(col, k, \hat).do { |hit| var g = hit[\vel];
		out.add(kit[\smp].(files[\hat], "RolandTR909_hh:0", 0.75 * g * closed,
			hat ++ (hp: 2500, at: hit[\at]), \clap909));
		out.add(kit[\smp].(files[\open], "RolandTR909_oh:0", 0.85 * g * open,
			hat ++ (hp: 2200, hold: if(hit[\decay].notNil) { hit[\hold] } { 1 }, at: hit[\at])
				++ kit[\adsr].(nil, hit[\decay] ? 0.2, 0, 0.06), \clap909));
		if(hit[\shaker] != 0) { out.add(kit[\smp].(files[if(k % 4 == 2) { \shakeUp } { \shake }], "RolandTR727_sh", 0.9 * g * (hit[\shaker] ? 1) * shaker,
			(lpOn: 1, bright: 0.8, lo: 6000, hi: 18000, tone: kit[\fog], hp: 500, pan: [0.62, 0.42][k % 2], at: hit[\at]), \clap909)) } };
	out
}
)
)
