// Column code of the tops of 020 (tops.scd of 019 with its buttons as grooves and complexity): the 909 hats, the 727
// shakers and the 909 clap in one column. Knob 1 (Hats) runs off → closed → closed and open half each → open → off
// (0, 25, 50, 75, 100 %, straight lines between); knobs 2 and 3 are the shaker and clap levels (0 = out). Brightness
// and room are fixed. Button 1 (grve 1-4): Straight (hat on the off-beat, clap on 2 and 4), Swung (shaker and ghost
// claps late), 8ths (the hat on every eighth, off-beats longer), Groove (16th hats with accents, a syncopated shaker).
// Button 2 (cplx 1-4, step mode, at the next bar): 1 the shaker on the eighths only, no ghost claps; 2 the grooves as
// written; 3 + soft 16th hat ticks and a ghost clap before the bar; 4 + ghost snares and, every fourth bar, a 909
// snare roll rising over the last beat. An added part plays only while its voice is up: ticks with the closed hat,
// ghost claps and snares with the clap.
(
var closed = Env([0, 1, 0.5, 0, 0], [0.25, 0.25, 0.25, 0.25]), opened = Env([0, 0, 0.5, 1, 0], [0.25, 0.25, 0.25, 0.25]);
(
strip: (roomR: 0.18),
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), b = (k / 16).floor, q = k % 4, s = k % 16, out = List[];
	var v = col[\patLatch].atBar(b), cx = col[\ce].cplxLift(col[\b2Latch] !? { |l| l.atBar(b) } ? 1);
	var mix = col.knob(\k1), lvC = closed.at(mix), lvO = opened.at(mix), lvShaker = col.knob(\k2), lvClap = col.knob(\k3);
	var hit = { |rel, tag, g, args| kit[\smp].(rel, tag, g, args, \clap909) };
	var open = { |g, len = 1, dec = 0.2, rel = 0.06, at = 0|
		if(lvO > 0) { out.add(hit.("tr909/oh-00.wav", "RolandTR909_oh:0", 0.85 * g * lvO, (lpOn: 1, bright: 0.85, lo: 12000,
			hi: 20000, tone: kit[\fog], hp: 2200, pan: 0.56, hold: len, at: at, rate: 1.12) ++ kit[\adsr].(nil, dec, 0, rel))) };
		if(lvC > 0) { out.add(hit.("tr909/hh-00.wav", "RolandTR909_hh:0", 0.75 * g * lvC, (lpOn: 1, bright: 0.85, lo: 12000,
			hi: 20000, tone: kit[\fog], hp: 2500, pan: 0.56, at: at, rate: 1.12))) } };
	var tick = { |g| if(lvC > 0) { out.add(hit.("tr909/hh-00.wav", "RolandTR909_hh:0", 0.75 * g * lvC, (lpOn: 1, bright: 0.85,
		lo: 12000, hi: 20000, tone: kit[\fog], hp: 3000, pan: 0.62, rate: 1.2))) } };
	var shaker = { |g, at = 0| if(lvShaker > 0 and: { cx > 0 or: { q.even } }) { out.add(hit.(["tr727/sh-01.wav",
		"tr727/sh-00.wav"][(q == 2).binaryValue], "RolandTR727_sh", 0.62 * g * lvShaker, (lpOn: 1, bright: 0.8, lo: 6000,
		hi: 18000, tone: kit[\fog], hp: 500, pan: [0.62, 0.42][k % 2], at: at))) } };
	var clap = { |g, at = 0, pan = 0.48| if(lvClap > 0) { out.add(hit.("tr909/cp-00.wav", "RolandTR909_cp:0", 1.0 * g * lvClap,
		(lpOn: 1, bright: 0.5, lo: 3500, hi: 14000, tone: kit[\fog], hp: 300, pan: pan, at: at))) } };
	var ghost = { |g, at = 0, pan = 0.42| if(cx > 0) { clap.(g, at, pan) } };
	var snare = { |g, at = 0| if(lvClap > 0) { out.add(hit.("tr909/sd-00.wav", "RolandTR909_sd:0", g * lvClap, (lpOn: 1,
		bright: 0.5, lo: 3500, hi: 14000, tone: kit[\fog], hp: 300, pan: 0.5, at: at))) } };
	switch(v,
		0, { if(q == 2) { open.(0.33) }; shaker.([0.25, 0.12, 0.5, 0.15][q]); if(s == 4 or: { s == 12 }) { clap.(0.85) } },
		1, { if(q == 2) { open.(0.33) }; shaker.([0.25, 0.12, 0.5, 0.15][q], if(k.odd) { 0.2 } { 0 });
			if(s == 4 or: { s == 12 }) { clap.(0.8) };
			[7, 11, 15].indexOf(s) !? { |i| ghost.([0.3, 0.2, 0.35][i], 0.3, [0.42, 0.56, 0.42][i]) } },
		2, { if(q == 0) { open.(0.22, 1, 0.1, 0.05) }; if(q == 2) { open.(0.32, 2, 0.17, 0.06) };
			[0.3, nil, 0.5, nil][q] !? { |g| shaker.(g) }; if(s == 4 or: { s == 12 }) { clap.(0.85) } },
		3, { open.([0.2, 0.1, 0.36, 0.13][q], if(q == 2) { 2 } { 1 }, if(q == 2) { 0.17 } { 0.07 }, 0.05, if(q == 3) { 0.12 } { 0 });
			if([3, 6, 10, 11, 14].includes(s)) { shaker.(if(s == 6 or: { s == 14 }) { 0.45 } { 0.25 }, if(k.odd) { 0.15 } { 0 }) };
			if(s == 4 or: { s == 12 }) { clap.(0.85) }; if(s == 15) { ghost.(0.25, 0.25) } });
	if(cx >= 2) { if(q.odd) { tick.(0.12 + (0.06 * ce.rand(k * 0.29))) }; if(s == 15 and: { v != 3 }) { clap.(0.22, 0.25, 0.42) } };
	if(cx >= 3) { if(s == 7 or: { s == 13 }) { snare.(0.08) };
		if((b % 4) == 3 and: { s >= 12 }) { snare.(0.1 + (0.05 * (s - 12))); snare.(0.08 + (0.04 * (s - 12)), 0.5) } };
	out.reject { |n| n.amp <= 0 }
}
)
)
