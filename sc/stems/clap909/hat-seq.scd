// The sequenced hats of 021, one sound per stem: the closed 909 hat, the open 909 hat or a hand shaker (the stem's tags
// name which; the shaker is recorded strokes, down on the 8ths and up between them). The rhythm is the sequencer's
// (performseq.scd, seqbank.scd); in a frame without a pattern bank, button 1 picks one of the written patterns.
// Knob 1: dull ↔ bright. Knob 2: room. Knob 3: tune.
(
(
gate: false,
states: (room: 0.11),
strip: (roomR: \room),
update: { |col, send| col.setState(\room, 0.55 * col.knob(\k2), send) },
notes: { |col, k|
	var ce = col[\ce], kit = ce.kitOf(col), files = col[\kit], out = List[], tags = col[\stem][\meta][\tags];
	var sound = [\open, \shaker].detect { |name| tags.any { |t| t == name.asString } } ? \closed;
	var tone = 2 ** ((col.knob(\k1) - 0.5) * 2), tune = 2 ** (col.knob(\k3) - 0.5);
	var shape = { |hp, pan, at| (lpOn: 1, bright: (0.65 * tone).min(1), lo: 6000 * tone, hi: 20000, tone: kit[\fog],
		pan: pan, rate: 1.12 * tune, hp: hp * tone, at: at) };
	ce.performSeqHits(col, k, switch(sound, \open, { \openHat }, \shaker, { \shaker }, { \hat })).do { |hit| var g = hit[\vel];
		switch(sound,
			\closed, { out.add(kit[\smp].(files[\hat], "RolandTR909_hh:0", 0.75 * g, shape.(2500, 0.56, hit[\at]), \clap909)) },
			\open, { out.add(kit[\smp].(files[\open], "RolandTR909_oh:0", 0.55 * g,
				shape.(2200, 0.56, hit[\at]).putAll((hold: if(hit[\decay].notNil) { hit[\hold] } { 1 }))
					++ kit[\adsr].(nil, hit[\decay] ? 0.2, 0, 0.06), \clap909)) },
			// the recordings are quiet (peaks 0.02 to 0.05) and start with a handling noise: lifted, their start skipped
			\shaker, { var stroke = [[\down1, 24, 0.06], [\up1, 15, 0.12], [\down2, 20, 0.08], [\up2, 15, 0.18]][k % 4];
				out.add(kit[\smp].(files[stroke[0]], "shaker_small", stroke[1] * g,
					shape.(1500, [0.62, 0.42][k % 2], hit[\at]).putAll((bright: (0.8 * tone).min(1), hi: 18000, rate: tune,
						begin: stroke[2])) ++ kit[\adsr].(0.004, nil, 1, 0.01), \clap909)) }) };
	out
}
)
)
