// Column code of the tops (019-lsd-opus): the 909 hats, the 727 shakers and the 909 clap in one column. Knob 1 blends
// the hat from closed (0) to open (1), equal power in between; knobs 2 and 3 are the shaker and clap levels (0 = out).
// Brightness (bright: the hats a little higher, filters open) and room are fixed. Four patterns: Straight (hat on the off-beat, 16th shaker, clap on 2 and 4), Swung (the
// shaker and ghost claps late), 8ths (the hat on every eighth, the off-beats longer and louder) and Groove (16th hats
// with accents and pushed off-beats, a syncopated shaker, a ghost clap before the bar).
// Button 2 held: a 909 snare roll that rises over the bar.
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
	switch(v,
		0, { if(q == 2) { open.(0.33) }; shaker.([0.25, 0.12, 0.5, 0.15][q]); if(s == 4 or: { s == 12 }) { clap.(0.85) } },
		1, { if(q == 2) { open.(0.33) }; shaker.([0.25, 0.12, 0.5, 0.15][q], if(k.odd) { 0.2 } { 0 });
			if(s == 4 or: { s == 12 }) { clap.(0.8) };
			[7, 11, 15].indexOf(s) !? { |i| clap.([0.3, 0.2, 0.35][i], 0.3, [0.42, 0.56, 0.42][i]) } },
		2, { if(q == 0) { open.(0.22, 1, 0.1, 0.05) }; if(q == 2) { open.(0.32, 2, 0.17, 0.06) };
			[0.3, nil, 0.5, nil][q] !? { |g| shaker.(g) }; if(s == 4 or: { s == 12 }) { clap.(0.85) } },
		3, { open.([0.2, 0.1, 0.36, 0.13][q], if(q == 2) { 2 } { 1 }, if(q == 2) { 0.17 } { 0.07 }, 0.05, if(q == 3) { 0.12 } { 0 });
			if([3, 6, 10, 11, 14].includes(s)) { shaker.(if(s == 6 or: { s == 14 }) { 0.45 } { 0.25 }, if(k.odd) { 0.15 } { 0 }) };
			if(s == 4 or: { s == 12 }) { clap.(0.85) }; if(s == 15) { clap.(0.25, 0.25, 0.42) } });
	if(col.held(\b2)) { out.add(hit.("tr909/sd-00.wav", "RolandTR909_sd:0", 0.1 + (0.025 * s),
		(lpOn: 1, bright: 0.5, lo: 3500, hi: 14000, tone: kit[\fog], hp: 300, pan: 0.5))) };
	out.reject { |n| n.amp <= 0 }
}
)
