// The sequenced percussion of 021: a low pad (open congas, low bongos) and a mid pad (slaps, echo bongos, high bongos),
// the stem's tags say which. The rhythm and the degrees are the sequencer's (performseq.scd, seqbank.scd). Knob 1:
// dull ↔ bright. Knob 2: room. Knob 3 (Blend, round): tumbao → talk → full, never silent. Degrees of the chord root in
// the mood's scale (frame.degMidi, rootAt; in a frame without them, the chord's own scale).
(
// the pad's three layers at the three points: low: congas, bongos, deep bongos; mid: slaps, echo bongos, high bongos
var mix = (low: [[1, 0, 0], [0.85, 0.8, 0], [0.75, 0.8, 0.9]], mid: [[1, 0, 0], [0.8, 0.9, 0], [0.7, 0.6, 0.9]]);
var rooms = (low: 0.2, mid: 0.45);
(
gate: false,
states: (room: 0.3),
strip: (roomR: \room),
update: { |col, send| var mid = col[\stem][\meta][\tags].any { |t| t == "mid" };
	col.setState(\room, rooms[if(mid) { \mid } { \low }] * (col.knob(\k2) / 0.4), send) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), tr = col[\track], fr = tr[\frame], b = (k / 16).floor, out = List[];
	var pad = if(col[\stem][\meta][\tags].any { |t| t == "mid" }) { \mid } { \low };
	var w = ce.wheelMix(col.knob(\k3), mix[pad]), tone = 2 ** ((col.knob(\k1) - 0.5) * 2);
	var note = { |deg, oct| if((fr !? { fr[\degMidi] }).notNil and: { fr[\rootAt].notNil }) { fr.degMidi(deg + fr.rootAt(tr, b), oct, tr.chapterAt(b)) } {
		var ch = col.chordAt(b), r = ch[\root] % 12, sc = ch[\scale] ? [5, 7, 8, 10, 0, 1, 3], d = (sc.indexOf(r) ? 0) + deg.round.asInteger;
		(12 * (oct + 1)) + r + ((sc.wrapAt(d) - r) % 12) + (12 * (d / sc.size).floor) } };
	var pan = 0.15 + (0.7 * ce.sine((k / 16) / 13.3));
	// one hand drum: a 727 sample tuned to the degree (root: the measured pitch of the recording, the echo bongo's an
	// octave down so that it plays near its own pitch); a little different every time
	var drum = { |file, root, deg, oct, g, decay, side, at|
		var human = 0.9 + (0.2 * ce.rand((k * 0.41) + oct));
		out.add(kit[\smp].(file, "perc", g * human, (lpOn: 1, bright: (0.5 * tone).min(1), lo: 950 * tone, hi: 11500,
			tone: kit[\fog], rate: 2 ** ((note.(deg, oct) - root) / 12), pan: side + (0.2 * (ce.rand((k * 0.13) + oct) - 0.5)),
			at: at, hold: 0.5 + (3.5 * decay)) ++ kit[\adsr].(0.001, nil, 1, 0.02 + (0.2 * decay)), \sdSampleMod)) };
	var bongo = { |deg, oct, g, dec, at| out.add(kit[\syn].(\sine, note.(deg, oct), g, (lpOn: 1, bright: (0.5 * tone).min(1),
		lo: 700 * tone, hi: 5000 * tone, tone: kit[\fog], pan: pan, at: at, hold: 1) ++ kit[\adsr].(nil, dec, 0, dec / 2))) };
	ce.performSeqHits(col, k, if(pad == \mid) { \percMid } { \percLow }).do { |hit|
		var g = hit[\vel], d = hit[\degree].round.asInteger, at = hit[\at];
		if(pad == \low) {
			if(w[0] > 0) { drum.("tr727/perc-04.wav", 56.4, d, 3, w[0] * g * 0.34, 0.5, 0.45, at) };
			if(w[1] > 0) { bongo.(d, 4, w[1] * g * 0.75, 0.085, at) };
			if(w[2] > 0) { bongo.(d, 3, w[2] * g * 0.9, 0.12, at) }
		} {
			if(w[0] > 0) { drum.("tr727/perc-03.wav", 59.9, d, 3, w[0] * g * 0.26, 0.1, 0.6, at) };
			if(w[1] > 0) { drum.("tr727/perc-02.wav", 65.7, d, 4, w[1] * g * 0.34, 0.3, 0.3, at) };
			if(w[2] > 0) { bongo.(d, 5, w[2] * g * 0.6, 0.045, at) }
		}
	};
	out
}
)
)
