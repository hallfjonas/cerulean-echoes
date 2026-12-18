// Column code of the lsd accents in families (017-lsd-fx-2; lsd-accents-more.scd grouped): rare, short, high one-shots
// on the 16th grid, with their own echo: about one hit in four bars (Rate 0), one in two at the middle, up to two per bar (Rate 1; chance (8 ** (rate ** 1.6)) / 64 per 16th), each at a
// random pitch (F minor pentatonic, F6 - A flat 7); one hit in six jumps an octave, the sines drift a little as they
// ring. Six families: chirp (a sine flicking up or falling), pluck (triangle), spark (real FM metal), laser (a falling
// saw), bleep (a three-note run), acid (a squelch). Button 1: one family at random each phrase, then the six in turn.
// Button 2 (Burst): a random scatter in 32nds: the chance per 32nd drifts with perlin noise (0.15 - 0.55), each hit's gain
// is random (0.1 - 0.25), one hit in four lands a 64th late. Space scales room (from 0.3) and echo (from 0.3).
// The Launchkey keys (keys, the frame's lkKeys): a key fires one shot of the family (a random one per press while
// Pattern is on Random) two octaves above its own pitch.
(
// [kind, wave, fm index, fm ratio, pitch env, pitch decay, decay, octave shift]
var shots = [[\syn, \sine, 0, 1, 12, 0.03, 0.06, 0], [\syn, \sine, 0, 1, -24, 0.04, 0.07, -12],
	[\syn, \triangle, 0, 1, 0, 0, 0.09, -12], [\syn, \sine, 6, 1.414, 0, 0, 0.03, 0], [\syn, \sawtooth, 0, 1, -36, 0.12, 0.15, -12],
	[\run, \square, 0, 1, 0, 0, 0.03, -12], [\squelch, \square, 0, 1, 0, 0, 0.12, -24]];
// a family: [shots, level]
var families = [[[0, 1], 2], [[2], 2.7], [[3], 3], [[4], 2.4], [[5], 1.5], [[6], 0.75]];
(
states: (room: 0.9 * 0.3, echo: 0.3),
strip: (roomR: \room, echoSend: \echo),
update: { |col, send| var s = col.knob(\k2);
	col.setState(\room, 0.9 * (0.3 + (0.7 * s)), send); col.setState(\echo, 0.3 + (0.5 * s), send) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), b = (k / 16).floor, t = k / 16, v = col[\patLatch].atBar(b), rate = col.knob(\k3), out = List[], lp;
	var accNotes = [89, 92, 94, 96, 99, 101, 104], adsr = kit[\adsr], syn = kit[\syn];
	var fam = families[if(v > 0) { v - 1 } { (ce.rand((b / 8).floor + 0.47) * families.size).trunc.asInteger }], pal = fam[0];
	var hit = { |u, gg, at, len| var rr = { |o| ce.rand(u + (1024 * v) + o) };
		var sh = shots[pal[(rr.(0.11) * pal.size).trunc.asInteger]], g = gg * fam[1];
		var m = accNotes[(rr.(0.23) * 7).trunc.asInteger] + sh[7] + if(rr.(0.37) < (1 / 6)) { [-12, 12][(rr.(0.41) * 2).trunc.asInteger] } { 0 };
		var args = lp ++ (pan: 0.05 + (0.9 * rr.(0.53)), at: at, hold: len) ++ adsr.(0.001, sh[6], 0, 0.04);
		if(sh[2] > 0) { args = args ++ (fmi: sh[2], fmh: sh[3]) };
		args = args ++ if(sh[4] != 0) { (penv: sh[4], pd: sh[5], ps: 0.001) } { (penv: 0.6 * (rr.(0.67) - 0.5), pd: 0.3, ps: 0.001) };
		switch(sh[0],
			\run, { 3.collect { |i| syn.(sh[1], m + [0, 7, 12][i], g * 0.7, args ++ (at: at + (len * i / 3), hold: len / 3)) } },
			\squelch, { [syn.(sh[1], m, g, args ++ (lo: 300, hi: 300, bright: 0, lpq: 16, lpenv: 5, la: 0.002, ld: 0.09, ls: 0, lr: 0.02))] },
			{ [syn.(sh[1], m, g, args)] }) };
	var r0 = ce.rand(t + (1024 * v));
	lp = (lpOn: 1, bright: col.knob(\k1), lo: 5000, hi: 18000, tone: kit[\tone]);
	if(r0 >= (1 - ((8 ** (rate ** 1.6)) / 64))) { out.addAll(hit.(t, 0.12 + (0.18 * ce.perlin(t / 7)), 0, 1)) };
	if(col.held(\b2)) { 2.do { |j| var u = t + (j / 32), ch = 0.15 + (0.4 * ce.perlin(u * 2 / 5));
		if(ce.rand(u + 0.013) < ch) { out.addAll(hit.(2 * u, 0.1 + (0.15 * ce.rand(u + 0.071)),
			(j / 2) + if(ce.rand(u + 0.157) < 0.25) { 0.25 } { 0 }, 0.5)) } } };
	out
},
keys: { |col, note, vel|
	var ce = col[\ce], kit = ce.kitOf(col), v = col[\patLatch].now, syn = kit[\syn];
	var fam = families[if(v > 0) { v - 1 } { families.size.rand }], sh = shots[fam[0].choose];
	var g = 0.25 * fam[1] * vel;
	var m = note + 24 + sh[7], args = (lpOn: 1, bright: col.knob(\k1), lo: 5000, hi: 18000, tone: kit[\tone], hold: 1)
		++ kit[\adsr].(0.001, sh[6], 0, 0.04);
	if(sh[2] > 0) { args = args ++ (fmi: sh[2], fmh: sh[3]) };
	args = args ++ if(sh[4] != 0) { (penv: sh[4], pd: sh[5], ps: 0.001) } {
		(penv: 0.3 * (1.0.rand - 0.5), pd: 0.3, ps: 0.001) };
	switch(sh[0],
		\run, { 3.collect { |i| syn.(sh[1], m + [0, 7, 12][i], g * 0.7, args ++ (at: i / 3, hold: 1 / 3)) } },
		\squelch, { [syn.(sh[1], m, g,
			args ++ (lo: 300, hi: 300, bright: 0, lpq: 16, lpenv: 5, la: 0.002, ld: 0.09, ls: 0, lr: 0.02))] },
		{ [syn.(sh[1], m, g, args)] })
}
)
)
