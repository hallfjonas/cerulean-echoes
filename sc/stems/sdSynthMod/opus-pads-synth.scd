// Column code of the opus pads as one half of the pad synth (019; opus-pads.scd with shared knobs): one pad (two detuned
// saws + a triangle), held chords (Pump 0 ... 1) or chords pumped on every beat (Pump 0.5 ... 1) on the frame's chords and
// mood. Its knobs are six pad-synth jobs (~ce.synthKnobs) shared with the strings (opus-strings-synth.scd): Brightness,
// Space (the room from 0.3), Pump, Swell (attack), Width (detune and stereo drift), Release. Tension brings it in (30 % ->
// full: a map on the strip, at once). Button 1 is the progression for everybody (the frame), button 2 the chord colour.
(
states: (room: 0.9 * 0.3),
maps: (trim: (ccs: [\tension], fn: { |t| 1.2 * (0.3 + (0.7 * (t / 0.5).clip(0, 1))) })),
strip: (roomR: \room),
start: { |col, ce| ce.synthStart(col, "pad-synth") },
update: { |col, send| col.setState(\room, 0.9 * (0.3 + (0.7 * col[\ce].synthKnobs(col[\track], "pad-synth")[\space])), send) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor, t = k / 16, s16 = k % 16;
	var j = ce.synthKnobs(tr, "pad-synth"), wd = 2 ** ((j[\width] - 0.5) * 3), rel = 2 ** ((j[\release] - 0.5) * 2);
	var out = List[], p = j[\pump], fm = kit[\ramp].(p, 1, 0.5), fx = kit[\ramp].(p, 0, 0.5), adsr = kit[\adsr], syn = kit[\syn];
	var pin = 0.3 + (0.7 * kit[\ramp].(ce.val(tr.global.tension), 0, 0.5)), notes, lp, layer, sp, tp;
	if((s16 % 4) != 0) { [] } {
		notes = fr[\padColours][tr.colour.atBar(b)][1].collect { |d| fr.degMidi(d + fr.rootAt(tr, b), 3, tr.chapterAt(b)) };
		lp = (lpOn: 1, bright: j[\brightness], lo: 250, hi: 6000, tone: kit[\tone]);
		sp = 0.5 + ((ce.sine(t / 5) - 0.5) * 0.7 * wd.min(1.4)); tp = 1 - sp;
		layer = { |m, g, env| [0, 0.1 * wd].collect { |dm| syn.(\sawtooth, m + dm, 0.045 * g, lp ++ (pan: sp) ++ env) ++ (g: 0.045 * g * pin) }
			++ [syn.(\triangle, m, 0.08 * g, lp ++ (pan: tp) ++ env) ++ (g: 0.08 * g * pin)] };
		if(fm > 0 and: { s16 == 0 }) { notes.do { |m| out.addAll(layer.(m, fm, (hold: 16) ++ adsr.(0.9 + (2 * j[\swell]), nil, 0.8, 2 * rel))) } };
		if(fx > 0) { notes.do { |m| out.addAll(layer.(m, fx, (hold: 4) ++ adsr.(0.06 + (0.14 * p) + (0.3 * j[\swell]), nil, 1, 0.04 * rel))) } };
		out
	}
}
)
