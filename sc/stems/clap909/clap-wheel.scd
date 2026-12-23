// The clap wheel of 021, after the claps, ghosts and snares of 020's tops (tops-grve.scd). Knob 3 (Clap) goes round three
// corners, a third of a turn apart and never silent (the pad, its Volume and the column fader set the level). It starts
// on the clap alone; at snare and rim the other two play along softer (mix, below), straight lines between. Each has its
// own rhythm: the 909 clap on 2 and 4; the 909 snare, a backbeat with ghost notes; the rim shot, syncopated. Button 1,
// for all three: Straight; Groove (late ghosts, the snare's second hit early); Sparse; Off-beat (the rim between the
// beats); Plain (all three on 2 and 4 only, ghosts with Complexity from the middle up). Complexity (021's column knob)
// in four steps: the main hits; with ghosts; more of them; and, every fourth bar, a snare roll rising over the last
// beat.
// Button 2 held: a snare roll. Knob 1: dull ↔ bright. Tension from the middle up: a snare roll that thickens.
// A figure is 16 steps, a digit the loudness (9 = full), "." a rest.
(
// the levels of clap, snare and rim at each corner
var mix = [[1, 0, 0], [0.3, 1, 0.2], [0.3, 0.15, 1]];
// each sound's figures by pattern, then by Complexity
var figs = [
	[["....9.......9...", "....9.......9...", "....9.......9..3"],
		["....9.......9...", "....9..3...29..4", "....9..3.2.29..4"],
		["............9...", "............9...", "............9..2"],
		["....9.......9...", "....9.....3.9...", "....9.3...3.9..."],
		["....9.......9...", "....9.......9...", "....9.......9..3"]],
	[["....8.......8...", "....8..2.2..8...", "....8..2.2..8.23"],
		["....8.....6.....", "..2.8..3..6..3..", "..2.8..3.26..3.2"],
		["............8...", "..........2.8...", "..........2.8..2"],
		["....8.......8.2.", "..2.8.2...2.8.2.", "..2.8.2...2.8.23"],
		["....8.......8...", "....8.......8...", "....8..2.2..8..."]],
	[["...7..7...7.....", "...7..7...7..3..", "3..7..7.3.7..3.7"],
		["...7..6..7....7.", "..37..6..7.3..7.", "..37.26..7.3.27."],
		["......7.........", "......7......5..", "...3..7......5.."],
		["..7...7...7...7.", "..7...7...7..37.", "3.7..37...7..37."],
		["....7.......7...", "....7.......7...", "....7..3....7..."]]];
var sounds = [["tr909/cp-00.wav", "RolandTR909_cp:0", 0.85, 0.48], ["tr909/sd-00.wav", "RolandTR909_sd:0", 0.7, 0.5],
	["tr909/rim-00.wav", "RolandTR909_rim:0", 0.6, 0.56]];   // file, tag, level, pan
(
strip: (space: \k2),
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), b = (k / 16).floor, s = (k % 16).asInteger, out = List[];
	var v = col[\patLatch].atBar(b), tension = ce.val(col[\track].global.tension) ? 0;
	var levels = ce.wheelMix(col.knob(\k3), mix), tone = 2 ** ((col.knob(\k1) - 0.5) * 2);
	// 021's column knob Complexity (the instrument's own parameter); elsewhere the default
	var cx = ((ce.patchValue(("slot." ++ col[\slot]).asSymbol, \complexity) ? 0.35) * 3).round.asInteger;
	var hit = { |i, g, at = 0| var x = sounds[i];
		out.add(kit[\smp].(x[0], x[1], g, (lpOn: 1, bright: (0.5 * tone).min(1), lo: 3500 * tone, hi: 14000, tone: kit[\fog], hp: 300 * tone,
			pan: x[3], at: at), \clap909)) };
	figs.do { |f, i| var c = f[v][cx.min(2)][s];
		// a soft hit on an odd 16th comes late
		if(c != $. and: { levels[i] > 0 }) { hit.(i, sounds[i][2] * levels[i] * c.digit / 9, if(s.odd and: { c.digit < 5 }) { 0.25 } { 0 }) } };
	if(cx >= 3 and: { v != 2 } and: { (b % 4) == 3 } and: { s >= 12 }) {
		hit.(1, 0.1 + (0.05 * (s - 12))); hit.(1, 0.08 + (0.04 * (s - 12)), 0.5) };
	if(col.held(\b2)) { hit.(1, 0.1 + (0.025 * s)) };
	if(tension > 0.5 and: { ce.rand(k * 0.37) < tension }) { hit.(1, 0.1 + (0.7 * (tension - 0.5))) };
	out
}
)
)
