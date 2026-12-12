// Column code of the tops (019-lsd-opus): the 909 open hat, the 727 shakers and the 909 clap in one column. The three
// knobs are their levels (0 = that part is out), so turning one down and another up switches between them; brightness
// and room are fixed. Four patterns: Straight (open hat on the off-beat, 16th shaker, clap on 2 and 4), Swung (the
// shaker and ghost claps late), 8ths (the open hat on every eighth, the off-beats longer and louder) and Sparse.
// Button 2 held: a 909 snare roll that rises over the bar.
(
strip: (roomR: 0.18),
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), b = (k / 16).floor, q = k % 4, s = k % 16, out = List[];
	var v = col[\patLatch].atBar(b), lvOpen = col.knob(\k1), lvShaker = col.knob(\k2), lvClap = col.knob(\k3);
	var hit = { |rel, tag, g, args| kit[\smp].(rel, tag, g, args, \clap909) };
	var open = { |g, len = 1, dec = 0.2, rel = 0.06| if(lvOpen > 0) { out.add(hit.("tr909/oh-00.wav", "RolandTR909_oh:0",
		0.85 * g * lvOpen, (lpOn: 1, bright: 0.5, lo: 9000, hi: 18000, tone: kit[\fog], hp: 1800, pan: 0.56, hold: len)
		++ kit[\adsr].(nil, dec, 0, rel))) } };
	var shaker = { |g, at = 0| if(lvShaker > 0) { out.add(hit.(["tr727/sh-01.wav", "tr727/sh-00.wav"][(q == 2).binaryValue],
		"RolandTR727_sh", 0.62 * g * lvShaker, (lpOn: 1, bright: 0.6, lo: 3500, hi: 14000, tone: kit[\fog], hp: 300,
		pan: [0.62, 0.42][k % 2], at: at))) } };
	var clap = { |g, at = 0, pan = 0.48| if(lvClap > 0) { out.add(hit.("tr909/cp-00.wav", "RolandTR909_cp:0", 1.0 * g * lvClap,
		(lpOn: 1, bright: 0.5, lo: 3500, hi: 14000, tone: kit[\fog], hp: 300, pan: pan, at: at))) } };
	switch(v,
		0, { if(q == 2) { open.(0.33) }; shaker.([0.25, 0.12, 0.5, 0.15][q]); if(s == 4 or: { s == 12 }) { clap.(0.85) } },
		1, { if(q == 2) { open.(0.33) }; shaker.([0.25, 0.12, 0.5, 0.15][q], if(k.odd) { 0.2 } { 0 });
			if(s == 4 or: { s == 12 }) { clap.(0.8) };
			[7, 11, 15].indexOf(s) !? { |i| clap.([0.3, 0.2, 0.35][i], 0.3, [0.42, 0.56, 0.42][i]) } },
		2, { if(q == 0) { open.(0.22, 1, 0.1, 0.05) }; if(q == 2) { open.(0.32, 2, 0.17, 0.06) };
			[0.3, nil, 0.5, nil][q] !? { |g| shaker.(g) }; if(s == 4 or: { s == 12 }) { clap.(0.85) } },
		3, { if(s == 6 or: { s == 14 }) { open.(0.3, 2, 0.3, 0.08) }; if(q == 2) { shaker.(0.35) }; if(s == 12) { clap.(0.85) } });
	if(col.held(\b2)) { out.add(hit.("tr909/sd-00.wav", "RolandTR909_sd:0", 0.1 + (0.025 * s),
		(lpOn: 1, bright: 0.5, lo: 3500, hi: 14000, tone: kit[\fog], hp: 300, pan: 0.5))) };
	out.reject { |n| n.amp <= 0 }
}
)
