// The saw and triangle of 030's root bass. A frozen rhythm still follows the frame's current harmony.
(
gate: false,
strip: (roomR: 0.06),
update: { |col| col[\ce].performSeqButton(col) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), track = col[\track], frame = track[\frame], bar = (k / 16).floor;
	var hits = ce.performSeqHits(col, k, \bass), cutoff = 350 * ((2500 / 350) ** col.knob(\k3));
	var lp = (lpOn: 1, bright: 0, lo: cutoff, hi: cutoff, tone: kit[\tone], lpq: 4, lpenv: 1.8,
		la: 0.003, ld: 0.12, ls: 0, lr: 0.01, shape: 0.15) ++ kit[\adsr].(0.004, 0.14, 0.1, 0.08);
	if(track.breakAt(bar)) { [] } {
		hits.collect { |hit|
			var degree = hit[\degree], midi, args = lp ++ (hold: hit[\hold], at: hit[\at]);
			if(frame[\degMidi].notNil and: { frame[\rootAt].notNil }) {
				midi = frame.degMidi(degree + frame.rootAt(track, bar), 2, track.chapterAt(bar))
			} {
				var chord = col.chordAt(bar);
				midi = ce.scaleSteps(chord[\bass], chord[\scale], degree)
			};
			midi = midi + (hit[\transpose] ? 0);
			[kit[\syn].(\sawtooth, midi, 0.30 * hit[\vel], args), kit[\syn].(\triangle, midi, 0.24 * hit[\vel], args)]
		}.flatten(1)
	}
}
)
