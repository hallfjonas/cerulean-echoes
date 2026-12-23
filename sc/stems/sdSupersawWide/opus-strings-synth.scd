// Column code of the opus strings as one half of the pad synth (019; opus-strings.scd with shared knobs): the JX-10 strings
// (wide supersaws) on an open F minor (F4 C5 F5 A flat 5), a new note every 2 bars; each move changes one voice (five moves,
// 8 bars). Its knobs are six pad-synth jobs (~ce.synthKnobs) shared with the pads (opus-pads-synth.scd): Brightness, Space
// (the room from 0.3), Pump (above half: the strings restruck on every beat), Swell (the attack, 0.35 ... 2.55 s), Width
// (detune and spread), Release. Tension brings them in (silent below 0.2, full from 0.7: a map on the strip, at once; below
// 0.2 the notes run silently and stay out of the log). Button 2 throws an echo.
(
states: (room: 0.9 * 0.3, echo: 0),
maps: (trim: (ccs: [\tension], fn: { |t| 0.7 * ((t - 0.2) / 0.5).clip(0, 1) })),
strip: (roomR: \room, echoSend: \echo),
start: { |col, ce| ce.synthStart(col, "pad-synth") },
update: { |col, send| col.setState(\room, 0.9 * (0.3 + (0.7 * col[\ce].synthKnobs(col[\track], "pad-synth")[\space])), send);
	col.setState(\echo, if(col.held(\b2)) { 0.85 } { 0 }, send) },
notes: { |col, k|
	var ce = col[\ce], st = col[\st], kit = ce.kitOf(col), tr = col[\track], b = (k / 16).floor, out = List[];
	var sIn = kit[\ramp].(ce.val(tr.global.tension), 0.2, 0.7), lp, env, adsr = kit[\adsr];
	var j = ce.synthKnobs(tr, "pad-synth"), wd = 2 ** ((j[\width] - 0.5) * 3), rel = 2 ** ((j[\release] - 0.5) * 2);
	var pumped = j[\pump] > 0.5, g = if(pumped) { [1, 0.6, 0.8, 0.6][(k % 16 / 4).floor] } { 1 };
	st[\moves] = st[\moves] ?? { var hold = { |m| [[m, 4]] };
		[
			[hold.(65), [[72, 3], [73, 1]], hold.(77), hold.(80)],
			[[[65, 3], [63, 1]], hold.(72), [[77, 3], [75, 1]], hold.(80)],
			[hold.(65), [[72, 1], [73, 1], [74, 1], [73, 1]], hold.(77), hold.(80)],
			[hold.(65), hold.(72), [[77, 1], [76, 1], [75, 1], [74, 1]], hold.(80)],
			[hold.(65), [[72, 1], [73, 2], [72, 1]], hold.(77), [[80, 2], [82, 1], [80, 1]]],
		].collect { |mv| mv.collect { |vo| vo.collect { |x| x[0] ! x[1] }.flatten } }
		// a track's own moves: per voice its four notes, two bars each
		++ col.ownLines.collect { |mv| mv.collect { |vo| vo.collect(_.asFloat) } } };
	if(k % if(pumped) { 4 } { 32 } != 0) { [] } {
		lp = (lpOn: 1, bright: j[\brightness], lo: 500, hi: 7000, tone: kit[\tone], hold: if(pumped) { 3 } { 32 });
		env = if(pumped) { adsr.(0.02 + (0.1 * j[\swell]), 0.1, 1, 0.15 * rel) } { adsr.(0.35 + (2.2 * j[\swell]), 0.1, 1, 0.8 * rel) };
		st[\moves][col[\patLatch].atBar(b)].do { |voice|
			var m = voice[(b % 8 / 2).floor];
			[[0, 0.08, 0.6, 0.5], [0.1, 0.05, 0.9, 0.3]].do { |x|
				out.add(ce.note(\sdSupersawWide, (freq: (m + x[0]).midicps, unison: 2, dtn: x[1] * wd, spread: (x[2] * (0.4 + (1.2 * j[\width]))).min(1),
					amp: x[3] * 0.24 * g, thinF: kit[\thin], tag: "supersaw", g: x[3] * 0.24 * g * sIn, midi: m + x[0], nolog: sIn <= 0) ++ lp ++ env)) };
		};
		out
	}
}
)
