// The clap wheel of 021, from the claps, ghosts and snares of 020's tops (tops-grve.scd). Knob 1 (Clap), points a fifth
// apart, straight lines between: off (0 = 100 %), 909 clap, clap and snare half each, 909 snare, rim shot; whatever
// sounds plays the same part. Button 1: Straight (2 and 4), Groove (late ghosts on 7, 11, 15), Sparse (only 4, no
// ghosts), Off-beat (as Straight: the hats and congas move). Knob 3 (Complexity) in four steps: no ghosts; as written; a ghost before every bar; ghost snares and, every
// fourth bar, a roll rising over the last beat. Button 2 held: a snare roll. Tension from the middle up: a snare roll
// that thickens. Added parts play only while the wheel is not off.
(
strip: (space: \k2),
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), b = (k / 16).floor, s = k % 16, out = List[];
	var v = col[\patLatch].atBar(b) % 3, cx = (col.knob(\k3) * 3).round.asInteger, tension = ce.val(col[\track].global.tension) ? 0;
	var w = ce.wheelLevels(col.knob(\k1), 5), up = w.sum;
	var hit = { |file, tag, g, lo, hi, at, pan| if(g > 0) { out.add(kit[\smp].(file, tag, g, (lpOn: 1, bright: 0.5, lo: lo,
		hi: hi, tone: kit[\fog], hp: 300, pan: pan, at: at), \clap909)) } };
	var snare = { |g, at = 0| hit.("tr909/sd-00.wav", "RolandTR909_sd:0", g, 3500, 14000, at, 0.5) };
	var clap = { |g, at = 0, pan = 0.48|
		hit.("tr909/cp-00.wav", "RolandTR909_cp:0", g * (w[0] + (0.5 * w[1])), 3500, 14000, at, pan);
		snare.(0.8 * g * ((0.5 * w[1]) + w[2]), at);
		hit.("tr909/rim-00.wav", "RolandTR909_rim:0", 0.7 * g * w[3], 3500, 14000, at, pan) };
	if(up > 0) {
		if(s == 12 or: { s == 4 and: { v != 2 } }) { clap.(0.85) };
		if(cx >= 1 and: { v == 1 }) { [7, 11, 15].indexOf(s) !? { |i| clap.([0.3, 0.2, 0.35][i], 0.3, [0.42, 0.56, 0.42][i]) } };
		if(cx >= 2 and: { v == 0 } and: { s == 15 }) { clap.(0.22, 0.25, 0.42) };
		if(cx >= 2 and: { v == 1 } and: { s == 9 }) { clap.(0.18, 0, 0.56) };
		if(cx >= 3 and: { v != 2 }) {
			if(s == 7 or: { s == 13 }) { snare.(0.08 * up) };
			if((b % 4) == 3 and: { s >= 12 }) { snare.((0.1 + (0.05 * (s - 12))) * up); snare.((0.08 + (0.04 * (s - 12))) * up, 0.5) } };
		if(col.held(\b2)) { snare.((0.1 + (0.025 * s)) * up) };
		if(tension > 0.5 and: { ce.rand(k * 0.37) < tension }) { snare.((0.1 + (0.7 * (tension - 0.5))) * up) } };
	out
}
)
