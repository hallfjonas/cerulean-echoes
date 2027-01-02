// The tops (tops.scd) with the hat's hits from the step sequencer (performseq.scd, profile tops): button 1's pattern gives
// the groove, the steps change it. Shaker, clap, roll and the three level knobs are the same.
(
strip: (roomR: 0.18),
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), b = (k / 16).floor, q = k % 4, s = k % 16, out = List[];
	var v = col[\patLatch].atBar(b), mix = col.knob(\k1), lvShaker = col.knob(\k2), lvClap = col.knob(\k3);
	var hit = { |rel, tag, g, args| kit[\smp].(rel, tag, g, args, \clap909) };
	var open = { |g, len = 1, dec = 0.2, rel = 0.06, at = 0|
		out.add(hit.("tr909/oh-00.wav", "RolandTR909_oh:0", 0.85 * g * sin(0.5pi * mix), (lpOn: 1, bright: 0.85, lo: 12000,
			hi: 20000, tone: kit[\fog], hp: 2200, pan: 0.56, hold: len, at: at, rate: 1.12) ++ kit[\adsr].(nil, dec, 0, rel)));
		out.add(hit.("tr909/hh-00.wav", "RolandTR909_hh:0", 0.75 * g * cos(0.5pi * mix), (lpOn: 1, bright: 0.85, lo: 12000,
			hi: 20000, tone: kit[\fog], hp: 2500, pan: 0.56, at: at, rate: 1.12))) };
	var shaker = { |g, at = 0| if(lvShaker > 0) { out.add(hit.(["tr727/sh-01.wav", "tr727/sh-00.wav"][(q == 2).binaryValue],
		"RolandTR727_sh", 0.62 * g * lvShaker, (lpOn: 1, bright: 0.8, lo: 6000, hi: 18000, tone: kit[\fog], hp: 500,
		pan: [0.62, 0.42][k % 2], at: at))) } };
	var clap = { |g, at = 0, pan = 0.48| if(lvClap > 0) { out.add(hit.("tr909/cp-00.wav", "RolandTR909_cp:0", 1.0 * g * lvClap,
		(lpOn: 1, bright: 0.5, lo: 3500, hi: 14000, tone: kit[\fog], hp: 300, pan: pan, at: at))) } };
	// the hat's length and decay per pattern, as in tops.scd
	ce.performSeqHits(col, k, \tops).do { |hit|
		var long = q == 2, env = [[0.2, 0.06], [0.2, 0.06], if(long) { [0.17, 0.06] } { [0.1, 0.05] }, [if(long) { 0.17 } { 0.07 }, 0.05]][v];
		open.(hit[\vel] / 2, hit[\hold], env[0], env[1], hit[\at]) };
	switch(v,
		0, { shaker.([0.25, 0.12, 0.5, 0.15][q]); if(s == 4 or: { s == 12 }) { clap.(0.85) } },
		1, { shaker.([0.25, 0.12, 0.5, 0.15][q], if(k.odd) { 0.2 } { 0 });
			if(s == 4 or: { s == 12 }) { clap.(0.8) };
			[7, 11, 15].indexOf(s) !? { |i| clap.([0.3, 0.2, 0.35][i], 0.3, [0.42, 0.56, 0.42][i]) } },
		2, { [0.3, nil, 0.5, nil][q] !? { |g| shaker.(g) }; if(s == 4 or: { s == 12 }) { clap.(0.85) } },
		3, { if([3, 6, 10, 11, 14].includes(s)) { shaker.(if(s == 6 or: { s == 14 }) { 0.45 } { 0.25 }, if(k.odd) { 0.15 } { 0 }) };
			if(s == 4 or: { s == 12 }) { clap.(0.85) }; if(s == 15) { clap.(0.25, 0.25, 0.42) } });
	if(col.held(\b2)) { out.add(hit.("tr909/sd-00.wav", "RolandTR909_sd:0", 0.1 + (0.025 * s),
		(lpOn: 1, bright: 0.5, lo: 3500, hi: 14000, tone: kit[\fog], hp: 300, pan: 0.5))) };
	out.reject { |n| n.amp <= 0 }
}
)
